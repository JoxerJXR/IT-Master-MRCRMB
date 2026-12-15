#!/usr/bin/env python3
"""IT-Мастер: локальный сетевой агент. Только для сетей, которыми вы управляете."""
from __future__ import annotations

import concurrent.futures
import ipaddress
import json
import os
import platform
import secrets
import socket
import subprocess
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

from snmp_v1 import inspect_device

HOST = "0.0.0.0"
PORT = 8765
CONFIG = Path(__file__).with_name("agent_config.json")
PORTS = (22, 53, 80, 135, 139, 443, 445, 515, 554, 631, 3389, 5000, 8000, 8080, 8291, 9100)
MAX_HOSTS = 1022
_lock = threading.Lock()


def load_token() -> str:
    if os.environ.get("IT_MASTER_AGENT_TOKEN"):
        return os.environ["IT_MASTER_AGENT_TOKEN"]
    if CONFIG.exists():
        data = json.loads(CONFIG.read_text(encoding="utf-8"))
        token = data.get("token")
        if isinstance(token, str) and len(token) >= 32:
            return token
    token = secrets.token_urlsafe(36)
    CONFIG.write_text(json.dumps({"token": token}, ensure_ascii=False, indent=2), encoding="utf-8")
    try:
        CONFIG.chmod(0o600)
    except OSError:
        pass
    return token


TOKEN = load_token()


def private_network(value: str) -> ipaddress.IPv4Network:
    network = ipaddress.ip_network(value, strict=False)
    if not isinstance(network, ipaddress.IPv4Network) or not network.is_private:
        raise ValueError("Разрешены только частные IPv4-подсети.")
    if network.num_addresses <= 2:
        raise ValueError("Укажите подсеть минимум с двумя адресами узлов.")
    if network.num_addresses - 2 > MAX_HOSTS:
        raise ValueError(f"Слишком большая сеть: максимум {MAX_HOSTS} проверяемых адресов.")
    return network


def ping(ip: str) -> tuple[bool, float | None]:
    windows = platform.system().lower() == "windows"
    cmd = ["ping", "-n", "1", "-w", "700", ip] if windows else ["ping", "-c", "1", "-W", "1", ip]
    started = time.perf_counter()
    try:
        result = subprocess.run(cmd, capture_output=True, timeout=2.5, check=False)
        if result.returncode == 0:
            return True, round((time.perf_counter() - started) * 1000, 1)
    except (OSError, subprocess.TimeoutExpired):
        pass
    return False, None


def check_ports(ip: str) -> list[int]:
    opened: list[int] = []
    def check(port: int) -> int | None:
        try:
            with socket.create_connection((ip, port), timeout=0.35):
                return port
        except OSError:
            return None
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        for port in pool.map(check, PORTS):
            if port is not None:
                opened.append(port)
    return opened


def arp_table() -> dict[str, str]:
    commands = [["arp", "-a"]] if platform.system().lower() == "windows" else [["ip", "neigh"], ["arp", "-an"]]
    for command in commands:
        try:
            result = subprocess.run(command, capture_output=True, text=True, timeout=3, check=False)
            found: dict[str, str] = {}
            for line in result.stdout.splitlines():
                ip_match = __import__("re").search(r"(?<![\d.])(\d{1,3}(?:\.\d{1,3}){3})(?![\d.])", line)
                mac_match = __import__("re").search(r"(?i)(?:[0-9a-f]{2}[:-]){5}[0-9a-f]{2}", line)
                if ip_match and mac_match:
                    found[ip_match.group(1)] = mac_match.group(0).lower().replace("-", ":")
            if found:
                return found
        except (OSError, subprocess.TimeoutExpired):
            continue
    return {}


def scan(network: ipaddress.IPv4Network) -> dict:
    arp = arp_table()
    hosts = [str(ip) for ip in network.hosts()]
    def inspect(ip: str) -> dict | None:
        alive, latency = ping(ip)
        ports = check_ports(ip)
        mac = arp.get(ip)
        if not (alive or ports or mac):
            return None
        try:
            hostname = socket.gethostbyaddr(ip)[0]
        except OSError:
            hostname = None
        return {"ip": ip, "hostname": hostname, "mac": mac, "ports": ports,
                "ping": alive, "latency_ms": latency}
    with concurrent.futures.ThreadPoolExecutor(max_workers=32) as pool:
        devices = [item for item in pool.map(inspect, hosts) if item]
    arp.update(arp_table())
    by_ip = {item["ip"]: item for item in devices}
    for ip, mac in arp.items():
        try:
            if ipaddress.ip_address(ip) in network:
                by_ip.setdefault(ip, {"ip": ip, "hostname": None, "mac": mac, "ports": [], "ping": False, "latency_ms": None})
                by_ip[ip]["mac"] = mac
        except ValueError:
            continue
    devices = sorted(by_ip.values(), key=lambda item: tuple(int(x) for x in item["ip"].split(".")))
    return {"network": str(network), "checked": len(hosts), "found": len(devices),
            "devices": devices, "arp_entries": len(arp), "agent_host": socket.gethostname()}


class Handler(BaseHTTPRequestHandler):
    server_version = "ITMasterNetworkAgent/1.0"

    def log_message(self, fmt, *args):
        print("[HTTP]", self.address_string(), fmt % args)

    def _json(self, status: int, payload: dict):
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def _authorized(self) -> bool:
        supplied = self.headers.get("X-IT-Master-Token", "")
        return secrets.compare_digest(supplied, TOKEN)

    def do_GET(self):
        if self.path != "/health":
            self._json(404, {"error": "Not found"})
            return
        if not self._authorized():
            self._json(401, {"error": "Unauthorized"})
            return
        self._json(200, {"ok": True, "agent": "IT-Мастер", "version": "1.0",
                         "host": socket.gethostname(), "platform": platform.platform()})

    def do_POST(self):
        if self.path not in ("/scan", "/snmp"):
            self._json(404, {"error": "Not found"})
            return
        if not self._authorized():
            self._json(401, {"error": "Unauthorized"})
            return
        try:
            length = int(self.headers.get("Content-Length", "0"))
            if length < 2 or length > 4096:
                raise ValueError("Некорректный размер запроса.")
            payload = json.loads(self.rfile.read(length).decode("utf-8"))
            if self.path == "/scan":
                network = private_network(str(payload.get("network", "")))
                with _lock:
                    result = scan(network)
                self._json(200, result)
                return
            host = str(payload.get("host", ""))
            address = ipaddress.ip_address(host)
            if not isinstance(address, ipaddress.IPv4Address) or not address.is_private:
                raise ValueError("SNMP разрешён только для частного IPv4-адреса.")
            community = str(payload.get("community", ""))
            if not community or len(community) > 128:
                raise ValueError("Укажите read-only SNMP community (до 128 символов).")
            result = inspect_device(host, community)
            self._json(200, result)
        except socket.timeout:
            self._json(504, {"error": "SNMP-устройство не ответило в отведённое время."})
        except (ValueError, json.JSONDecodeError) as exc:
            self._json(400, {"error": str(exc)})
        except TimeoutError as exc:
            self._json(504, {"error": str(exc)})
        except Exception as exc:
            self._json(500, {"error": f"Ошибка диагностики: {exc}"})


def main():
    server = ThreadingHTTPServer((HOST, PORT), Handler)
    print("\nIT-Мастер — сетевой агент")
    print(f"Компьютер: {socket.gethostname()} ({platform.system()})")
    print(f"Порт: {PORT}")
    print(f"Токен доступа: {TOKEN}")
    print("В приложении укажите http://IP_ЭТОГО_КОМПЬЮТЕРА:8765 и токен выше.")
    print("Используйте только в доверенной локальной сети. HTTP не шифрует токен.")
    print("Для остановки нажмите Ctrl+C.\n")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nАгент остановлен.")
    finally:
        server.server_close()


if __name__ == "__main__":
    main()
