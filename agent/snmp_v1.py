"""Minimal SNMPv1 read-only GET/GETNEXT client using Python standard library."""
from __future__ import annotations

import random
import socket
import time


def _length(n: int) -> bytes:
    if n < 128:
        return bytes([n])
    raw = n.to_bytes((n.bit_length() + 7) // 8, "big")
    return bytes([0x80 | len(raw)]) + raw


def _tlv(tag: int, value: bytes) -> bytes:
    return bytes([tag]) + _length(len(value)) + value


def _integer(value: int) -> bytes:
    if value == 0:
        raw = b"\x00"
    else:
        size = max(1, (value.bit_length() + 8) // 8)
        raw = value.to_bytes(size, "big", signed=True)
        while len(raw) > 1 and raw[0] == 0 and not (raw[1] & 0x80):
            raw = raw[1:]
    return _tlv(0x02, raw)


def _base128(value: int) -> bytes:
    parts = [value & 0x7f]
    value >>= 7
    while value:
        parts.append(0x80 | (value & 0x7f))
        value >>= 7
    return bytes(reversed(parts))


def _oid(oid: str) -> bytes:
    arcs = [int(x) for x in oid.strip(".").split(".")]
    if len(arcs) < 2 or arcs[0] > 2 or (arcs[0] < 2 and arcs[1] > 39):
        raise ValueError("Invalid OID")
    encoded = _base128(40 * arcs[0] + arcs[1])
    encoded += b"".join(_base128(x) for x in arcs[2:])
    return _tlv(0x06, encoded)


def _read_tlv(data: bytes, offset: int = 0):
    if offset + 2 > len(data):
        raise ValueError("Truncated BER")
    tag = data[offset]
    first = data[offset + 1]
    pos = offset + 2
    if first & 0x80:
        count = first & 0x7f
        if count == 0 or count > 4 or pos + count > len(data):
            raise ValueError("Invalid BER length")
        length = int.from_bytes(data[pos:pos + count], "big")
        pos += count
    else:
        length = first
    end = pos + length
    if end > len(data):
        raise ValueError("Truncated BER value")
    return tag, data[pos:end], end


def _children(data: bytes):
    offset = 0
    while offset < len(data):
        tag, value, offset = _read_tlv(data, offset)
        yield tag, value


def _decode_oid(value: bytes) -> str:
    values = []
    current = 0
    for byte in value:
        current = (current << 7) | (byte & 0x7f)
        if not (byte & 0x80):
            values.append(current)
            current = 0
    if not values:
        return ""
    first = min(values[0] // 40, 2)
    second = values[0] - first * 40
    return ".".join(map(str, [first, second, *values[1:]]))


def _decode_value(tag: int, value: bytes):
    if tag == 0x02:
        return int.from_bytes(value, "big", signed=True)
    if tag == 0x04:
        return value.decode("utf-8", errors="replace")
    if tag == 0x06:
        return _decode_oid(value)
    if tag == 0x40:
        return ".".join(str(x) for x in value)
    if tag in (0x41, 0x42, 0x43, 0x46):
        return int.from_bytes(value, "big", signed=False)
    if tag == 0x05:
        return None
    return value.hex()


def _request(community: str, oid: str, pdu_tag: int, version: int = 1) -> bytes:
    request_id = random.randint(1, 0x7fffffff)
    varbind = _tlv(0x30, _oid(oid) + _tlv(0x05, b""))
    varbinds = _tlv(0x30, varbind)
    pdu = _tlv(pdu_tag, _integer(request_id) + _integer(0) + _integer(0) + varbinds)
    return _tlv(0x30, _integer(version) + _tlv(0x04, community.encode("utf-8")) + pdu)


def _exchange(host: str, community: str, oid: str, pdu_tag: int, timeout: float, version: int = 1):
    packet = _request(community, oid, pdu_tag, version)
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
        sock.settimeout(timeout)
        sock.sendto(packet, (host, 161))
        data, _ = sock.recvfrom(65535)
    tag, message, _ = _read_tlv(data)
    if tag != 0x30:
        raise ValueError("SNMP response is not a sequence")
    top = list(_children(message))
    if len(top) < 3 or top[2][0] != 0xA2:
        raise ValueError("SNMP response PDU is invalid")
    pdu = list(_children(top[2][1]))
    if len(pdu) < 4:
        raise ValueError("SNMP response is incomplete")
    error_status = _decode_value(*pdu[1])
    if error_status:
        # SNMPv1 noSuchName at the end of a GETNEXT walk means end-of-MIB.
        if pdu_tag == 0xA1 and error_status == 2:
            return None, None
        raise ValueError(f"SNMP agent returned error status {error_status}")
    varbind_list = list(_children(pdu[3][1]))
    if not varbind_list:
        return None, None
    pairs = list(_children(varbind_list[0][1]))
    if len(pairs) < 2:
        return None, None
    return _decode_oid(pairs[0][1]), _decode_value(*pairs[1])


def get(host: str, community: str, oid: str, timeout: float = 0.8, version: int = 1):
    return _exchange(host, community, oid, 0xA0, timeout, version)


def walk(host: str, community: str, base_oid: str, limit: int = 32, timeout: float = 0.8, version: int = 1):
    current = base_oid.strip(".")
    rows = []
    for _ in range(limit):
        returned_oid, value = _exchange(host, community, current, 0xA1, timeout, version)
        if not returned_oid or not (returned_oid == current or returned_oid.startswith(current + ".")):
            break
        rows.append({"oid": returned_oid, "value": value})
        current = returned_oid
    return rows


def inspect_device(host: str, community: str) -> dict:
    started = time.perf_counter()
    objects = {
        "sysDescr": "1.3.6.1.2.1.1.1.0",
        "sysObjectID": "1.3.6.1.2.1.1.2.0",
        "sysName": "1.3.6.1.2.1.1.5.0",
        "sysUpTime": "1.3.6.1.2.1.1.3.0",
    }
    selected_version = None
    description = None
    for version in (1, 0):  # Prefer SNMPv2c, then fall back to SNMPv1.
        try:
            returned_oid, description = get(host, community, objects["sysDescr"], version=version)
            if returned_oid and description is not None:
                selected_version = version
                break
        except (socket.timeout, OSError, ValueError):
            continue
    if selected_version is None:
        raise TimeoutError("SNMPv1/v2c не ответил. Проверьте адрес, UDP/161, SNMP и read-only community.")
    result = {"host": host, "snmp_version": "v2c" if selected_version == 1 else "v1",
              "sysDescr": description}
    for name, oid in objects.items():
        if name == "sysDescr":
            continue
        try:
            returned_oid, value = get(host, community, oid, version=selected_version)
            result[name] = value if returned_oid else None
        except (socket.timeout, OSError) as exc:
            result[name] = None
            result.setdefault("warnings", []).append(f"{name}: {exc}")
    for name, oid in (
        ("lldp_remote_names", "1.0.8802.1.1.2.1.4.1.1.9"),
        ("lldp_remote_ports", "1.0.8802.1.1.2.1.4.1.1.8"),
        ("bridge_fdb_ports", "1.3.6.1.2.1.17.4.3.1.2"),
    ):
        try:
            result[name] = walk(host, community, oid, limit=32, timeout=0.8, version=selected_version)
        except (OSError, ValueError) as exc:
            result[name] = []
            result.setdefault("warnings", []).append(f"{name}: {exc}")
    result["response_ms"] = round((time.perf_counter() - started) * 1000, 1)
    return result
