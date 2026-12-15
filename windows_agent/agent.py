#!/usr/bin/env python3
"""IT-Master Windows Agent. Read-only diagnostics; no remote command execution."""
from __future__ import annotations
import argparse, json, os, platform, secrets, socket, ssl, subprocess, time
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

VERSION = "1.0.0"
ROOT = Path(__file__).resolve().parent
CONFIG = ROOT / "agent_config.json"
ALLOWED_SERVICES = ("Spooler", "LanmanServer", "LanmanWorkstation", "Dnscache", "Dhcp", "W32Time", "Winmgmt", "EventLog", "MpsSvc")

def run_readonly(args: list[str], timeout: int = 8) -> str:
    try:
        p = subprocess.run(args, capture_output=True, text=True, timeout=timeout, encoding="utf-8", errors="replace", shell=False)
        return (p.stdout or p.stderr).strip()[:12000]
    except Exception as exc:
        return "Не удалось выполнить диагностику: " + str(exc)

def load_config() -> dict:
    if not CONFIG.exists():
        cfg = {"token": secrets.token_urlsafe(32), "host": "127.0.0.1", "port": 8765, "certfile": "", "keyfile": ""}
        CONFIG.write_text(json.dumps(cfg, ensure_ascii=False, indent=2), encoding="utf-8")
        try: os.chmod(CONFIG, 0o600)
        except OSError: pass
        print("Создан agent_config.json. Ключ доступа (сохраните его в IT-Мастер): " + cfg["token"])
        return cfg
    return json.loads(CONFIG.read_text(encoding="utf-8"))

def ps_boot_time() -> float:
    if platform.system() == "Windows":
        output = run_readonly(["powershell.exe", "-NoProfile", "-NonInteractive", "-Command",
            "(Get-CimInstance Win32_OperatingSystem).LastBootUpTime.ToFileTimeUtc()"], timeout=6)
        try:
            ticks = int(output) / 10000000 - 11644473600
            if ticks > 0: return ticks
        except ValueError: pass
    return time.time()

def collect_diagnostics() -> dict:
    hostname = socket.gethostname()
    addresses = []
    try:
        for info in socket.getaddrinfo(hostname, None, family=socket.AF_INET):
            ip = info[4][0]
            if not ip.startswith("127.") and ip not in addresses: addresses.append(ip)
    except OSError: pass
    if platform.system() == "Windows":
        ipconfig = run_readonly(["ipconfig", "/all"])
        route = run_readonly(["route", "print", "-4"])
        ping = run_readonly(["ping", "-n", "4", "-w", "1200", "1.1.1.1"], timeout=8)
        service_results = {}
        for name in ALLOWED_SERVICES:
            output = run_readonly(["sc.exe", "query", name], timeout=4)
            service_results[name] = "RUNNING" if "RUNNING" in output else ("STOPPED" if "STOPPED" in output else "UNKNOWN")
        printers = run_readonly(["powershell.exe", "-NoProfile", "-NonInteractive", "-Command",
            "Get-Printer | Select-Object Name,PrinterStatus,PortName,DriverName | ConvertTo-Json -Compress"], timeout=12)
        os_caption = run_readonly(["powershell.exe", "-NoProfile", "-NonInteractive", "-Command",
            "(Get-CimInstance Win32_OperatingSystem).Caption"], timeout=8)
    else:
        ipconfig = route = ping = "Доступно только на Windows."
        service_results, printers = {}, "Доступно только на Windows."
        os_caption = platform.platform()
    return {
        "ok": True, "agent_version": VERSION, "computer_name": hostname,
        "operating_system": os_caption or platform.platform(), "system": platform.system(),
        "release": platform.release(), "architecture": platform.machine(),
        "local_ipv4": addresses, "collected_at_utc": datetime.now(timezone.utc).isoformat(),
        "uptime_seconds": int(time.time() - ps_boot_time()), "ipconfig_all": ipconfig,
        "ipv4_routes": route, "icmp_ping_1_1_1_1": ping, "services": service_results,
        "printers": printers,
        "notes": "Только чтение. Агент не запускает команды, переданные клиентом, и не изменяет настройки ПК."
    }

class Handler(BaseHTTPRequestHandler):
    server_version = "ITMasterAgent/" + VERSION
    def send_json(self, status: int, payload: dict):
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)
    def do_GET(self):
        if self.path == "/health":
            self.send_json(200, {"ok": True, "agent_version": VERSION}); return
        if self.path != "/v1/diagnostics":
            self.send_json(404, {"ok": False, "error": "Not found"}); return
        expected = "Bearer " + self.server.agent_token
        if not secrets.compare_digest(self.headers.get("Authorization", ""), expected):
            self.send_json(401, {"ok": False, "error": "Unauthorized"}); return
        self.send_json(200, collect_diagnostics())
    def log_message(self, fmt, *args):
        print("[%s] %s" % (self.log_date_time_string(), fmt % args))

def main():
    global CONFIG
    parser = argparse.ArgumentParser(description="IT-Master Windows diagnostics agent")
    parser.add_argument("--lan", action="store_true", help="Listen on all interfaces; TLS is mandatory")
    parser.add_argument("--config", default=str(CONFIG))
    args = parser.parse_args()
    CONFIG = Path(args.config).resolve()
    cfg = load_config()
    host, port = ("0.0.0.0" if args.lan else "127.0.0.1"), int(cfg.get("port", 8765))
    server = ThreadingHTTPServer((host, port), Handler)
    server.agent_token = str(cfg["token"])
    if args.lan:
        certfile, keyfile = cfg.get("certfile"), cfg.get("keyfile")
        if not certfile or not keyfile or not Path(certfile).is_file() or not Path(keyfile).is_file():
            raise SystemExit("Для режима --lan обязательны certfile и keyfile. HTTP без TLS запрещён.")
        context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        context.minimum_version = ssl.TLSVersion.TLSv1_2
        context.load_cert_chain(certfile, keyfile)
        server.socket = context.wrap_socket(server.socket, server_side=True)
    print("IT-Master Agent %s listening on %s:%s" % (VERSION, host, port))
    print("Режим: " + ("HTTPS/TLS" if args.lan else "только локальный компьютер"))
    print("Ключ доступа находится в agent_config.json. Ctrl+C для остановки.")
    try: server.serve_forever()
    except KeyboardInterrupt: print("\nОстановка агента…")
    finally: server.server_close()

if __name__ == "__main__": main()
