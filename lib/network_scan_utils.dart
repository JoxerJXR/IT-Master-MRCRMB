import 'dart:io';

class NetworkAddressRange {
  final int network;
  final int broadcast;
  final int hostCount;

  const NetworkAddressRange(this.network, this.broadcast, this.hostCount);

  static NetworkAddressRange from(String ip, String mask, {int maxHosts = 4094}) {
    final ipValue = _parseIpv4(ip);
    final maskValue = _parseIpv4(mask);
    final inverse = (~maskValue) & 0xFFFFFFFF;
    // Reject non-contiguous masks.
    if (((inverse + 1) & inverse) != 0) {
      throw const FormatException('Маска подсети должна содержать непрерывную последовательность единиц.');
    }
    final network = ipValue & maskValue;
    final broadcast = network | inverse;
    final count = broadcast - network - 1;
    if (count < 1 || count > maxHosts) {
      throw FormatException('В подсети $count адресов. Лимит сканирования: $maxHosts.');
    }
    return NetworkAddressRange(network, broadcast, count);
  }

  List<String> hosts(String localIp) {
    final local = _parseIpv4(localIp);
    return List<String>.generate(hostCount, (i) => _formatIpv4(network + i + 1))
        .where((ip) => _parseIpv4(ip) != local)
        .toList(growable: false);
  }
}

int _parseIpv4(String value) {
  final parts = value.split('.').map(int.tryParse).toList();
  if (parts.length != 4 || parts.any((v) => v == null || v < 0 || v > 255)) {
    throw FormatException('Некорректный IPv4-адрес: $value');
  }
  return (parts[0]! << 24) | (parts[1]! << 16) | (parts[2]! << 8) | parts[3]!;
}

String _formatIpv4(int value) =>
    '${(value >> 24) & 255}.${(value >> 16) & 255}.${(value >> 8) & 255}.${value & 255}';

class ArpEntry {
  final String ip;
  final String mac;
  const ArpEntry(this.ip, this.mac);
}

List<ArpEntry> parseArpTable(Iterable<String> lines) {
  final result = <ArpEntry>[];
  for (final line in lines.skip(1)) {
    final columns = line.trim().split(RegExp(r'\s+'));
    if (columns.length < 6) continue;
    final ip = columns[0];
    final mac = columns[3].toLowerCase();
    if (!RegExp(r'^\\d{1,3}(?:\\.\\d{1,3}){3}$').hasMatch(ip) ||
        !RegExp(r'^(?:[0-9a-f]{2}:){5}[0-9a-f]{2}$').hasMatch(mac) ||
        mac == '00:00:00:00:00:00') continue;
    result.add(ArpEntry(ip, mac));
  }
  return result;
}

String? guessVendorFromMac(String? mac) {
  if (mac == null) return null;
  final prefix = mac.toLowerCase().replaceAll(':', '').replaceAll('-', '');
  if (prefix.length < 6) return null;
  const vendors = <String, String>{
    '001b63': 'Apple',
    '3c5a37': 'Apple',
    '001e58': 'TP-Link',
    '50c7bf': 'TP-Link',
    'ec086b': 'TP-Link',
    '4c5e0c': 'MikroTik',
    '6c3b6b': 'MikroTik',
    'd4ca6d': 'MikroTik',
    '0022a1': 'Cisco',
    '001b54': 'Cisco',
    '001c42': 'Parallels',
    '00155d': 'Microsoft Hyper-V',
    '001a11': 'Google',
    'f4f5d8': 'Huawei',
    '00259e': 'Huawei',
    '000c29': 'VMware',
    '005056': 'VMware',
    '001c14': 'Dell',
    '001e4f': 'Dell',
    '001b21': 'Intel',
    '3c970e': 'Intel',
    '001a4b': 'Samsung',
    '002454': 'Samsung',
    '001d7e': 'Canon',
    '0030f2': 'Canon',
    '0001b1': 'Pantum (возможное совпадение)',
  };
  return vendors[prefix.substring(0, 6)];
}

class LatencySummary {
  final int attempts;
  final int successes;
  final int minMs;
  final int averageMs;
  final int maxMs;

  const LatencySummary({
    required this.attempts,
    required this.successes,
    required this.minMs,
    required this.averageMs,
    required this.maxMs,
  });

  int get lossPercent => attempts == 0 ? 100 : ((attempts - successes) * 100 / attempts).round();

  static LatencySummary fromSamples(List<int?> samples) {
    final values = samples.whereType<int>().toList()..sort();
    if (values.isEmpty) {
      return LatencySummary(attempts: samples.length, successes: 0, minMs: 0, averageMs: 0, maxMs: 0);
    }
    return LatencySummary(
      attempts: samples.length,
      successes: values.length,
      minMs: values.first,
      averageMs: (values.reduce((a, b) => a + b) / values.length).round(),
      maxMs: values.last,
    );
  }
}

Future<List<ArpEntry>> readSystemArpTable() async {
  try {
    final file = File('/proc/net/arp');
    if (!await file.exists()) return const [];
    return parseArpTable(await file.readAsLines());
  } catch (_) {
    return const [];
  }
}
).hasMatch(ip) ||
        !RegExp(r'^(?:[0-9a-f]{2}:){5}[0-9a-f]{2}$').hasMatch(mac) ||
        mac == '00:00:00:00:00:00') continue;
    result.add(ArpEntry(ip, mac));
  }
  return result;
}

String? guessVendorFromMac(String? mac) {
  if (mac == null) return null;
  final prefix = mac.toLowerCase().replaceAll(':', '').replaceAll('-', '');
  if (prefix.length < 6) return null;
  const vendors = <String, String>{
    '001b63': 'Apple',
    '3c5a37': 'Apple',
    '001e58': 'TP-Link',
    '50c7bf': 'TP-Link',
    'ec086b': 'TP-Link',
    '4c5e0c': 'MikroTik',
    '6c3b6b': 'MikroTik',
    'd4ca6d': 'MikroTik',
    '001e58': 'TP-Link',
    '0022a1': 'Cisco',
    '001b54': 'Cisco',
    '001c42': 'Parallels',
    '00155d': 'Microsoft Hyper-V',
    '001a11': 'Google',
    'f4f5d8': 'Huawei',
    '00259e': 'Huawei',
    'b4fb e4': 'Huawei',
    '000c29': 'VMware',
    '005056': 'VMware',
    '001c14': 'Dell',
    '001e4f': 'Dell',
    '001b21': 'Intel',
    '3c970e': 'Intel',
    '001a4b': 'Samsung',
    '002454': 'Samsung',
    '001d7e': 'Canon',
    '0030f2': 'Canon',
    '0001b1': 'Pantum (возможное совпадение)',
  };
  return vendors[prefix.substring(0, 6)];
}

class LatencySummary {
  final int attempts;
  final int successes;
  final int minMs;
  final int averageMs;
  final int maxMs;

  const LatencySummary({
    required this.attempts,
    required this.successes,
    required this.minMs,
    required this.averageMs,
    required this.maxMs,
  });

  int get lossPercent => attempts == 0 ? 100 : ((attempts - successes) * 100 / attempts).round();

  static LatencySummary fromSamples(List<int?> samples) {
    final values = samples.whereType<int>().toList()..sort();
    if (values.isEmpty) {
      return LatencySummary(attempts: samples.length, successes: 0, minMs: 0, averageMs: 0, maxMs: 0);
    }
    return LatencySummary(
      attempts: samples.length,
      successes: values.length,
      minMs: values.first,
      averageMs: (values.reduce((a, b) => a + b) / values.length).round(),
      maxMs: values.last,
    );
  }
}

Future<List<ArpEntry>> readSystemArpTable() async {
  try {
    final file = File('/proc/net/arp');
    if (!await file.exists()) return const [];
    return parseArpTable(await file.readAsLines());
  } catch (_) {
    return const [];
  }
}
).hasMatch(mac) ||
        mac == '00:00:00:00:00:00') continue;
    result.add(ArpEntry(ip, mac));
  }
  return result;
}

String? guessVendorFromMac(String? mac) {
  if (mac == null) return null;
  final prefix = mac.toLowerCase().replaceAll(':', '').replaceAll('-', '');
  if (prefix.length < 6) return null;
  const vendors = <String, String>{
    '001b63': 'Apple',
    '3c5a37': 'Apple',
    '001e58': 'TP-Link',
    '50c7bf': 'TP-Link',
    'ec086b': 'TP-Link',
    '4c5e0c': 'MikroTik',
    '6c3b6b': 'MikroTik',
    'd4ca6d': 'MikroTik',
    '001e58': 'TP-Link',
    '0022a1': 'Cisco',
    '001b54': 'Cisco',
    '001c42': 'Parallels',
    '00155d': 'Microsoft Hyper-V',
    '001a11': 'Google',
    'f4f5d8': 'Huawei',
    '00259e': 'Huawei',
    'b4fb e4': 'Huawei',
    '000c29': 'VMware',
    '005056': 'VMware',
    '001c14': 'Dell',
    '001e4f': 'Dell',
    '001b21': 'Intel',
    '3c970e': 'Intel',
    '001a4b': 'Samsung',
    '002454': 'Samsung',
    '001d7e': 'Canon',
    '0030f2': 'Canon',
    '0001b1': 'Pantum (возможное совпадение)',
  };
  return vendors[prefix.substring(0, 6)];
}

class LatencySummary {
  final int attempts;
  final int successes;
  final int minMs;
  final int averageMs;
  final int maxMs;

  const LatencySummary({
    required this.attempts,
    required this.successes,
    required this.minMs,
    required this.averageMs,
    required this.maxMs,
  });

  int get lossPercent => attempts == 0 ? 100 : ((attempts - successes) * 100 / attempts).round();

  static LatencySummary fromSamples(List<int?> samples) {
    final values = samples.whereType<int>().toList()..sort();
    if (values.isEmpty) {
      return LatencySummary(attempts: samples.length, successes: 0, minMs: 0, averageMs: 0, maxMs: 0);
    }
    return LatencySummary(
      attempts: samples.length,
      successes: values.length,
      minMs: values.first,
      averageMs: (values.reduce((a, b) => a + b) / values.length).round(),
      maxMs: values.last,
    );
  }
}

Future<List<ArpEntry>> readSystemArpTable() async {
  try {
    final file = File('/proc/net/arp');
    if (!await file.exists()) return const [];
    return parseArpTable(await file.readAsLines());
  } catch (_) {
    return const [];
  }
}
).hasMatch(ip) ||
        !RegExp(r'^(?:[0-9a-f]{2}:){5}[0-9a-f]{2}$').hasMatch(mac) ||
        mac == '00:00:00:00:00:00') continue;
    result.add(ArpEntry(ip, mac));
  }
  return result;
}

String? guessVendorFromMac(String? mac) {
  if (mac == null) return null;
  final prefix = mac.toLowerCase().replaceAll(':', '').replaceAll('-', '');
  if (prefix.length < 6) return null;
  const vendors = <String, String>{
    '001b63': 'Apple',
    '3c5a37': 'Apple',
    '001e58': 'TP-Link',
    '50c7bf': 'TP-Link',
    'ec086b': 'TP-Link',
    '4c5e0c': 'MikroTik',
    '6c3b6b': 'MikroTik',
    'd4ca6d': 'MikroTik',
    '001e58': 'TP-Link',
    '0022a1': 'Cisco',
    '001b54': 'Cisco',
    '001c42': 'Parallels',
    '00155d': 'Microsoft Hyper-V',
    '001a11': 'Google',
    'f4f5d8': 'Huawei',
    '00259e': 'Huawei',
    'b4fb e4': 'Huawei',
    '000c29': 'VMware',
    '005056': 'VMware',
    '001c14': 'Dell',
    '001e4f': 'Dell',
    '001b21': 'Intel',
    '3c970e': 'Intel',
    '001a4b': 'Samsung',
    '002454': 'Samsung',
    '001d7e': 'Canon',
    '0030f2': 'Canon',
    '0001b1': 'Pantum (возможное совпадение)',
  };
  return vendors[prefix.substring(0, 6)];
}

class LatencySummary {
  final int attempts;
  final int successes;
  final int minMs;
  final int averageMs;
  final int maxMs;

  const LatencySummary({
    required this.attempts,
    required this.successes,
    required this.minMs,
    required this.averageMs,
    required this.maxMs,
  });

  int get lossPercent => attempts == 0 ? 100 : ((attempts - successes) * 100 / attempts).round();

  static LatencySummary fromSamples(List<int?> samples) {
    final values = samples.whereType<int>().toList()..sort();
    if (values.isEmpty) {
      return LatencySummary(attempts: samples.length, successes: 0, minMs: 0, averageMs: 0, maxMs: 0);
    }
    return LatencySummary(
      attempts: samples.length,
      successes: values.length,
      minMs: values.first,
      averageMs: (values.reduce((a, b) => a + b) / values.length).round(),
      maxMs: values.last,
    );
  }
}

Future<List<ArpEntry>> readSystemArpTable() async {
  try {
    final file = File('/proc/net/arp');
    if (!await file.exists()) return const [];
    return parseArpTable(await file.readAsLines());
  } catch (_) {
    return const [];
  }
}
).hasMatch(mac) ||
        mac == '00:00:00:00:00:00') continue;
    result.add(ArpEntry(ip, mac));
  }
  return result;
}

String? guessVendorFromMac(String? mac) {
  if (mac == null) return null;
  final prefix = mac.toLowerCase().replaceAll(':', '').replaceAll('-', '');
  if (prefix.length < 6) return null;
  const vendors = <String, String>{
    '001b63': 'Apple',
    '3c5a37': 'Apple',
    '001e58': 'TP-Link',
    '50c7bf': 'TP-Link',
    'ec086b': 'TP-Link',
    '4c5e0c': 'MikroTik',
    '6c3b6b': 'MikroTik',
    'd4ca6d': 'MikroTik',
    '001e58': 'TP-Link',
    '0022a1': 'Cisco',
    '001b54': 'Cisco',
    '001c42': 'Parallels',
    '00155d': 'Microsoft Hyper-V',
    '001a11': 'Google',
    'f4f5d8': 'Huawei',
    '00259e': 'Huawei',
    'b4fb e4': 'Huawei',
    '000c29': 'VMware',
    '005056': 'VMware',
    '001c14': 'Dell',
    '001e4f': 'Dell',
    '001b21': 'Intel',
    '3c970e': 'Intel',
    '001a4b': 'Samsung',
    '002454': 'Samsung',
    '001d7e': 'Canon',
    '0030f2': 'Canon',
    '0001b1': 'Pantum (возможное совпадение)',
  };
  return vendors[prefix.substring(0, 6)];
}

class LatencySummary {
  final int attempts;
  final int successes;
  final int minMs;
  final int averageMs;
  final int maxMs;

  const LatencySummary({
    required this.attempts,
    required this.successes,
    required this.minMs,
    required this.averageMs,
    required this.maxMs,
  });

  int get lossPercent => attempts == 0 ? 100 : ((attempts - successes) * 100 / attempts).round();

  static LatencySummary fromSamples(List<int?> samples) {
    final values = samples.whereType<int>().toList()..sort();
    if (values.isEmpty) {
      return LatencySummary(attempts: samples.length, successes: 0, minMs: 0, averageMs: 0, maxMs: 0);
    }
    return LatencySummary(
      attempts: samples.length,
      successes: values.length,
      minMs: values.first,
      averageMs: (values.reduce((a, b) => a + b) / values.length).round(),
      maxMs: values.last,
    );
  }
}

Future<List<ArpEntry>> readSystemArpTable() async {
  try {
    final file = File('/proc/net/arp');
    if (!await file.exists()) return const [];
    return parseArpTable(await file.readAsLines());
  } catch (_) {
    return const [];
  }
}
