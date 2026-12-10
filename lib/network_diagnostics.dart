import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'network_scan_utils.dart';

class NetworkDiagnosticsPage extends StatefulWidget {
  const NetworkDiagnosticsPage({super.key});

  @override
  State<NetworkDiagnosticsPage> createState() => _NetworkDiagnosticsPageState();
}

class _NetworkDiagnosticsPageState extends State<NetworkDiagnosticsPage> {
  static const _secureStorage = FlutterSecureStorage();
  static const _ports = <int>[22, 53, 80, 443, 445, 554, 631, 8000, 8080, 8291, 9100];
  final _networkInfo = NetworkInfo();
  final _hostController = TextEditingController();
  final _portController = TextEditingController(text: '80');
  final _credentialController = TextEditingController();
  final _agentUrlController = TextEditingController();
  final _agentTokenController = TextEditingController();
  final _snmpHostController = TextEditingController();
  final _snmpCommunityController = TextEditingController();
  String? _ip;
  String? _gateway;
  String? _mask;
  String? _ssid;
  String? _bssid;
  String? _broadcast;
  String? _networkError;
  String? _savedCredentialKey;
  String? _savedCredential;
  bool _loadingInfo = true;
  bool _scanning = false;
  bool _showPassword = false;
  bool _agentBusy = false;
  bool _showAgentToken = false;
  bool _snmpBusy = false;
  bool _showSnmpCommunity = false;
  String _snmpStatus = 'SNMP ещё не проверялся.';
  String _agentStatus = 'Компьютерный агент не подключён.';
  int _completed = 0;
  List<_NetworkNode> _nodes = [];
  String _testResult = 'Укажите адрес и порт для отдельной проверки TCP.';
  DateTime? _lastScan;

  @override
  void initState() {
    super.initState();
    _loadNetworkInfo();
  }

  @override
  void dispose() {
    _hostController.dispose();
    _portController.dispose();
    _credentialController.dispose();
    _agentUrlController.dispose();
    _agentTokenController.dispose();
    _snmpHostController.dispose();
    _snmpCommunityController.dispose();
    super.dispose();
  }

  Future<void> _loadNetworkInfo() async {
    setState(() {
      _loadingInfo = true;
      _networkError = null;
    });
    try {
      await Permission.locationWhenInUse.request();
      final values = await Future.wait<String?>([
        _networkInfo.getWifiIP(),
        _networkInfo.getWifiGatewayIP(),
        _networkInfo.getWifiSubmask(),
        _networkInfo.getWifiName(),
        _networkInfo.getWifiBSSID(),
        _networkInfo.getWifiBroadcast(),
      ]);
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );
      final fallbackAddresses = interfaces.expand((i) => i.addresses).map((a) => a.address).toList();
      final fallback = fallbackAddresses.isEmpty ? null : fallbackAddresses.first;
      if (!mounted) return;
      setState(() {
        _ip = values[0] ?? fallback;
        _gateway = values[1];
        _mask = values[2];
        _ssid = _cleanWifiName(values[3]);
        _bssid = _cleanWifiName(values[4]);
        _broadcast = values[5];
        _loadingInfo = false;
        if (_ip != null && _ip!.isNotEmpty) {
          _hostController.text = _gateway ?? _ip!;
          _snmpHostController.text = _gateway ?? _ip!;
        }
      });
      await _loadSavedCredential();
      final savedAgentToken = await _secureStorage.read(key: 'network_agent_token');
      if (savedAgentToken != null && mounted) {\n        _agentTokenController.text = savedAgentToken;\n      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingInfo = false;
        _networkError = 'Не удалось полностью получить параметры Wi-Fi: $e';
      });
    }
  }

  String? _cleanWifiName(String? value) {
    if (value == null || value.isEmpty || value == '<unknown ssid>') return null;
    return value.replaceAll('"', '');
  }

  Future<void> _loadSavedCredential() async {
    final ssid = _ssid;
    if (ssid == null) return;
    final key = 'network_wifi_password_${base64Url.encode(utf8.encode(ssid))}';
    final value = await _secureStorage.read(key: key);
    if (!mounted) return;
    setState(() {
      _savedCredentialKey = key;
      _savedCredential = value;
      _credentialController.text = value ?? '';
    });
  }

  Future<void> _saveCredential() async {
    final ssid = _ssid;
    if (ssid == null || ssid.isEmpty) {
      _message('Название Wi-Fi недоступно. Разрешите приложению доступ к сведениям о Wi-Fi и обновите данные.');
      return;
    }
    final password = _credentialController.text;
    final key = _savedCredentialKey ?? 'network_wifi_password_${base64Url.encode(utf8.encode(ssid))}';
    if (password.isEmpty) {
      await _secureStorage.delete(key: key);
      if (mounted) setState(() => _savedCredential = null);
      _message('Сохранённый пароль удалён.');
      return;
    }
    await _secureStorage.write(key: key, value: password);
    if (mounted) setState(() {
      _savedCredentialKey = key;
      _savedCredential = password;
    });
    _message('Пароль текущей сети сохранён в защищённом хранилище телефона.');
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  List<int> _networkHosts(String ip, String mask) {
    final range = NetworkAddressRange.from(ip, mask, maxHosts: 1022);
    return range.hosts(ip).map((value) {
      final parts = value.split('.').map(int.parse).toList();
      return (parts[0] << 24) | (parts[1] << 16) | (parts[2] << 8) | parts[3];
    }).toList();
  }

  String _toIp(int value) => '${(value >> 24) & 255}.${(value >> 16) & 255}.${(value >> 8) & 255}.${value & 255}';

  Future<_NetworkNode?> _probe(String address) async {
    final openPorts = <int>[];
    final checks = await Future.wait(_ports.map((port) async {
      try {
        final socket = await Socket.connect(address, port, timeout: const Duration(milliseconds: 650));
        socket.destroy();
        return port;
      } catch (_) {
        // Closed or filtered ports do not prove that the host is offline.
        return null;
      }
    }));
    openPorts.addAll(checks.whereType<int>());
    if (openPorts.isEmpty) return null;
    String? name;
    try {
      name = (await InternetAddress(address).reverse()).host;
      if (name == address) name = null;
    } catch (_) {}
    return _NetworkNode(
      ip: address,
      name: name,
      ports: openPorts,
      kind: _guessKind(openPorts),
      isGateway: address == _gateway,
      isPhone: address == _ip,
    );
  }

  String _guessKind(List<int> ports) {
    if (ports.contains(8291)) return 'MikroTik / RouterOS?';
    if (ports.contains(9100) || ports.contains(631)) return 'Возможный принтер';
    if (ports.contains(445)) return 'Windows / файловый ресурс';
    if (ports.contains(554)) return 'IP-камера / видеоустройство';
    if (ports.contains(22) && (ports.contains(80) || ports.contains(443))) return 'Сетевое оборудование / Linux';
    if (ports.contains(80) || ports.contains(443)) return 'Веб-интерфейс / устройство';
    return 'Сетевой узел';
  }

  Future<void> _scan() async {
    if (_scanning) return;
    final ip = _ip;
    final mask = _mask;
    if (ip == null || mask == null) {
      _message('Не удалось определить IP и маску Wi-Fi. Проверьте разрешения Android и подключение к Wi-Fi.');
      return;
    }
    List<int> targets;
    try {
      targets = _networkHosts(ip, mask);
    } catch (e) {
      _message('Сканирование не запущено: $e');
      return;
    }
    setState(() {
      _scanning = true;
      _completed = 0;
      _nodes = [
        _NetworkNode(ip: ip, name: 'Этот телефон', ports: const [], kind: 'Телефон', isPhone: true),
        if (_gateway != null)
          _NetworkNode(ip: _gateway!, name: 'Шлюз сети', ports: const [], kind: 'Маршрутизатор / шлюз', isGateway: true),
      ];
    });

    final found = <_NetworkNode>[];
    const batchSize = 12;
    for (var i = 0; i < targets.length; i += batchSize) {
      final batch = targets.skip(i).take(batchSize).toList();
      final results = await Future.wait(batch.map((v) => _probe(_toIp(v))));
      found.addAll(results.whereType<_NetworkNode>());
      if (!mounted) return;
      setState(() {
        _completed = (i + batch.length).clamp(0, targets.length).toInt();
        _nodes = _mergeNodes(found);
      });
    }
    final arpEntries = await readSystemArpTable();
    if (!mounted) return;
    setState(() {
      _nodes = _mergeNodes(found, arpEntries);
      _scanning = false;
      _lastScan = DateTime.now();
    });
    _message('Проверено адресов: ${targets.length}. Устройств с доступными проверенными TCP-портами: ${found.length}.');
  }

  List<_NetworkNode> _mergeNodes(List<_NetworkNode> found, [List<ArpEntry> arpEntries = const []]) {
    final result = <String, _NetworkNode>{};
    for (final node in found) {
      result[node.ip] = node;
    }
    for (final entry in arpEntries) {
      final existing = result[entry.ip];
      result[entry.ip] = _NetworkNode(
        ip: entry.ip,
        name: existing?.name,
        ports: existing?.ports ?? const [],
        kind: existing?.kind ?? 'Устройство обнаружено по ARP',
        mac: entry.mac,
        vendor: guessVendorFromMac(entry.mac),
        isGateway: existing?.isGateway ?? entry.ip == _gateway,
        isPhone: existing?.isPhone ?? entry.ip == _ip,
      );
    }
    if (_ip != null) {
      result[_ip!] = _NetworkNode(ip: _ip!, name: 'Этот телефон', ports: const [], kind: 'Телефон', isPhone: true);
    }
    if (_gateway != null) {
      result[_gateway!] = _NetworkNode(ip: _gateway!, name: 'Шлюз сети', ports: const [], kind: 'Шлюз / маршрутизатор', isGateway: true);
    }
    return result.values.toList()..sort((a, b) {
      if (a.isGateway) return -1;
      if (b.isGateway) return 1;
      return a.ip.compareTo(b.ip);
    });
  }

  String _currentCidr() {
    final ip = _ip;
    final mask = _mask;
    if (ip == null || mask == null) throw const FormatException('Нет IP или маски подсети.');
    final range = NetworkAddressRange.from(ip, mask, maxHosts: 1022);
    final bits = mask.split('.').map(int.parse).map((v) => v.toRadixString(2).padLeft(8, '0')).join();
    return '${_toIp(range.network)}/${bits.split('0').first.length}';
  }

  bool _isPrivateIpv4(String host) {
    final p = host.split('.').map(int.tryParse).toList();
    if (p.length != 4 || p.any((v) => v == null || v < 0 || v > 255)) return false;
    return p[0] == 10 ||
        (p[0] == 172 && p[1]! >= 16 && p[1]! <= 31) ||
        (p[0] == 192 && p[1] == 168) ||
        (p[0] == 169 && p[1] == 254);
  }

  Future<void> _scanWithAgent() async {
    if (_agentBusy) return;
    final uri = Uri.tryParse(_agentUrlController.text.trim());
    final token = _agentTokenController.text.trim();
    if (uri == null || uri.scheme != 'http' || !_isPrivateIpv4(uri.host) || uri.port < 1 || uri.port > 65535) {
      _message('Укажите адрес агента в частной IPv4-сети, например http://192.168.1.20:8765.');
      return;
    }
    if (token.length < 24) {
      _message('Введите токен агента из его консоли.');
      return;
    }
    setState(() {
      _agentBusy = true;
      _agentStatus = 'Агент сканирует подсеть…';
    });
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      await _secureStorage.write(key: 'network_agent_token', value: token);
      final request = await client.postUrl(uri.resolve('/scan')).timeout(const Duration(seconds: 10));
      request.headers.set('Content-Type', 'application/json; charset=utf-8');
      request.headers.set('X-IT-Master-Token', token);
      request.write(jsonEncode({'network': _currentCidr()}));
      final response = await request.close().timeout(const Duration(minutes: 4));
      final body = await response.transform(utf8.decoder).join();
      final data = jsonDecode(body) as Map<String, dynamic>;
      if (response.statusCode != 200) {
        throw Exception(data['error'] ?? 'HTTP ${response.statusCode}');
      }
      final devices = (data['devices'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map((item) => _NetworkNode(
                ip: item['ip']?.toString() ?? '',
                name: item['hostname']?.toString(),
                ports: (item['ports'] as List<dynamic>? ?? const []).whereType<num>().map((v) => v.toInt()).toList(),
                kind: item['ping'] == true ? 'Узел отвечает на ping' : 'Обнаружен компьютерным агентом',
                mac: item['mac']?.toString(),
                vendor: guessVendorFromMac(item['mac']?.toString()),
                isGateway: item['ip']?.toString() == _gateway,
                isPhone: item['ip']?.toString() == _ip,
              ))
          .where((node) => node.ip.isNotEmpty)
          .toList();
      if (!mounted) return;
      setState(() {
        _nodes = _mergeNodes(devices);
        _agentStatus = 'Агент: ${data['agent_host'] ?? uri.host}. Проверено: ${data['checked'] ?? 0}; найдено: ${data['found'] ?? devices.length}. ARP-записей на ПК: ${data['arp_entries'] ?? 0}.';
      });
    } catch (e) {
      if (mounted) setState(() => _agentStatus = 'Ошибка агента: $e');
    } finally {
      client.close(force: true);
      if (mounted) setState(() => _agentBusy = false);
    }
  }

  Future<void> _runSnmp() async {
    if (_snmpBusy) return;
    final host = _snmpHostController.text.trim();
    final community = _snmpCommunityController.text;
    final uri = Uri.tryParse(_agentUrlController.text.trim());
    final token = _agentTokenController.text.trim();
    if (!_isPrivateIpv4(host)) {
      _message('Укажите частный IPv4-адрес маршрутизатора или коммутатора.');
      return;
    }
    if (uri == null || uri.scheme != 'http' || !_isPrivateIpv4(uri.host) || token.length < 24) {
      _message('Сначала настройте адрес и токен компьютерного агента.');
      return;
    }
    if (community.isEmpty) {
      _message('Введите read-only SNMP community, настроенную на устройстве.');
      return;
    }
    setState(() {
      _snmpBusy = true;
      _snmpStatus = 'Запрашиваем сведения SNMP, LLDP и таблицу MAC…';
    });
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final request = await client.postUrl(uri.resolve('/snmp')).timeout(const Duration(seconds: 10));
      request.headers.set('Content-Type', 'application/json; charset=utf-8');
      request.headers.set('X-IT-Master-Token', token);
      request.write(jsonEncode({'host': host, 'community': community}));
      final response = await request.close().timeout(const Duration(seconds: 25));
      final body = await response.transform(utf8.decoder).join();
      final data = jsonDecode(body) as Map<String, dynamic>;
      if (response.statusCode != 200) throw Exception(data['error'] ?? 'HTTP ${response.statusCode}');
      final output = <String>[
        'Устройство: ${data['sysName'] ?? host}',
        'Описание: ${data['sysDescr'] ?? 'не предоставлено'}',
        'Модель / OID: ${data['sysObjectID'] ?? 'не предоставлено'}',
        'Время работы (ticks): ${data['sysUpTime'] ?? 'не предоставлено'}',
        'Время ответа: ${data['response_ms'] ?? '?'} мс',
      ];
      final names = (data['lldp_remote_names'] as List<dynamic>? ?? const []);
      final ports = (data['lldp_remote_ports'] as List<dynamic>? ?? const []);
      final fdb = (data['bridge_fdb_ports'] as List<dynamic>? ?? const []);
      output.add('Соседи LLDP: ${names.length}');
      for (var i = 0; i < names.length && i < 32; i++) {
        final name = names[i] is Map ? (names[i] as Map)['value'] : names[i];
        final port = i < ports.length && ports[i] is Map ? (ports[i] as Map)['value'] : null;
        output.add('  • ${name ?? 'сосед'}${port == null ? '' : ' — порт $port'}');
      }
      output.add('Записей MAC/FDB: ${fdb.length}');
      final warnings = (data['warnings'] as List<dynamic>? ?? const []);
      if (warnings.isNotEmpty) output.add('Предупреждения: ${warnings.join('; ')}');
      if (mounted) setState(() => _snmpStatus = output.join('\n'));
    } catch (e) {
      if (mounted) setState(() => _snmpStatus = 'SNMP недоступен: $e');
    } finally {
      client.close(force: true);
      if (mounted) setState(() => _snmpBusy = false);
    }
  }

  Future<void> _checkHost() async {
    final address = _hostController.text.trim();
    final port = int.tryParse(_portController.text.trim());
    if (address.isEmpty || port == null || port < 1 || port > 65535) {
      setState(() => _testResult = 'Введите корректный адрес и TCP-порт от 1 до 65535.');
      return;
    }
    setState(() => _testResult = 'Проверка DNS и TCP…');
    final lines = <String>[];
    try {
      final resolved = await InternetAddress.lookup(address).timeout(const Duration(seconds: 5));
      lines.add('DNS: успешно — ${resolved.map((a) => a.address).join(', ')}');
    } catch (e) {
      lines.add('DNS: ошибка — $e');
    }
    final samples = <int?>[];
    for (var i = 0; i < 5; i++) {
      final watch = Stopwatch()..start();
      try {
        final socket = await Socket.connect(address, port, timeout: const Duration(seconds: 3));
        socket.destroy();
        samples.add(watch.elapsedMilliseconds);
      } catch (_) {
        samples.add(null);
      }
      await Future<void>.delayed(const Duration(milliseconds: 180));
    }
    final stats = LatencySummary.fromSamples(samples);
    lines.add('TCP/$port: успешно ${stats.successes}/${stats.attempts}, потери ${stats.lossPercent}%');
    if (stats.successes > 0) {
      lines.add('Задержка TCP: минимум ${stats.minMs} мс, средняя ${stats.averageMs} мс, максимум ${stats.maxMs} мс');
    }
    lines.add('Примечание: это время TCP-подключения, а не ICMP ping.');
    if (mounted) setState(() => _testResult = lines.join('\n'));
  }

  @override
  Widget build(BuildContext context) {
    final subnet = _ip != null && _mask != null ? '$_ip / $_mask' : 'Недоступна';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Сетевой тестер'),
        actions: [
          IconButton(
            tooltip: 'Обновить параметры',
            onPressed: _loadingInfo ? null : _loadNetworkInfo,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loadingInfo
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _sectionTitle(context, 'Текущее подключение', Icons.wifi),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _infoRow('Wi-Fi', _ssid ?? 'Имя сети недоступно'),
                      _infoRow('BSSID точки', _bssid ?? 'Недоступен'),
                      _infoRow('IP телефона', _ip ?? 'Не определён'),
                      _infoRow('Шлюз', _gateway ?? 'Не определён'),
                      _infoRow('Маска', _mask ?? 'Не определена'),
                      _infoRow('Broadcast', _broadcast ?? 'Недоступен'),
                      if (_networkError != null) Text(_networkError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    ]),
                  ),
                ),
                _sectionTitle(context, 'Карта локальной сети', Icons.hub_outlined),
                Text('Проверяемая подсеть: $subnet. Поиск выполняется только в локальной подсети текущего подключения.'),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: _scanning ? null : _scan,
                  icon: const Icon(Icons.radar),
                  label: Text(_scanning ? 'Сканирование $_completed…' : 'Начать полное сканирование'),
                ),
                if (_scanning) ...[
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(),
                  const SizedBox(height: 4),
                  Text('Проверено $_completed адресов', textAlign: TextAlign.center),
                ],
                if (_lastScan != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('Последнее сканирование: ${_lastScan!.toLocal()}', style: Theme.of(context).textTheme.bodySmall),
                  ),
                const SizedBox(height: 10),
                _topologyView(context),
                const SizedBox(height: 8),
                ..._nodes.map((node) => _nodeCard(context, node)),
                if (_nodes.isEmpty)
                  const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Сканирование ещё не выполнялось.'))),
                _sectionTitle(context, 'Проверка конкретного узла', Icons.network_check),
                TextField(controller: _hostController, decoration: const InputDecoration(labelText: 'IP-адрес или имя узла', border: OutlineInputBorder())),
                const SizedBox(height: 8),
                TextField(controller: _portController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'TCP-порт', border: OutlineInputBorder())),
                const SizedBox(height: 8),
                OutlinedButton.icon(onPressed: _checkHost, icon: const Icon(Icons.play_arrow), label: const Text('Проверить DNS и порт')),
                Card(child: Padding(padding: const EdgeInsets.all(12), child: SelectableText(_testResult))),
                _sectionTitle(context, 'Компьютерный агент Windows / Linux', Icons.computer),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Агент расширяет возможности телефона: системный ping, ARP-таблица компьютера, обратные имена и дополнительная проверка портов.'),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _agentUrlController,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(labelText: 'Адрес агента', hintText: 'http://192.168.1.20:8765', border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _agentTokenController,
                        obscureText: !_showAgentToken,
                        decoration: InputDecoration(
                          labelText: 'Токен из окна агента',
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _showAgentToken = !_showAgentToken),
                            icon: Icon(_showAgentToken ? Icons.visibility_off : Icons.visibility),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _agentBusy ? null : _scanWithAgent,
                          icon: _agentBusy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.radar),
                          label: Text(_agentBusy ? 'Получение карты…' : 'Сканировать с компьютера'),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const SizedBox(height: 8),\n                      SelectableText(_agentStatus, style: Theme.of(context).textTheme.bodySmall),\n                      const Divider(height: 24),\n                      const Text('Управляемый коммутатор / роутер (SNMP read-only)', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      TextField(controller: _snmpHostController, decoration: const InputDecoration(labelText: 'IP устройства', hintText: '192.168.1.1', border: OutlineInputBorder())),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _snmpCommunityController,
                        obscureText: !_showSnmpCommunity,
                        decoration: InputDecoration(
                          labelText: 'SNMP community (только чтение)',
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(onPressed: () => setState(() => _showSnmpCommunity = !_showSnmpCommunity), icon: Icon(_showSnmpCommunity ? Icons.visibility_off : Icons.visibility)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(width: double.infinity, child: OutlinedButton.icon(
                        onPressed: _snmpBusy ? null : _runSnmp,
                        icon: _snmpBusy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.account_tree_outlined),
                        label: Text(_snmpBusy ? 'Опрос SNMP…' : 'Получить модель, LLDP и FDB'),
                      )),
                      Card(child: Padding(padding: const EdgeInsets.all(10), child: SelectableText(_snmpStatus))),
                      const SizedBox(height: 6),
                      Text('SNMP должен быть заранее включён администратором оборудования с доступом только на чтение. Поддержка LLDP/FDB зависит от модели и настроек устройства.', style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 6),
                      Text('Агент работает только в частной IPv4-сети. Токен и SNMP community передаются по HTTP без шифрования — используйте только доверенную локальную сеть и ограничьте доступ брандмауэром.', style: Theme.of(context).textTheme.bodySmall),
                    ]),
                  ),
                ),
                _sectionTitle(context, 'Учётные данные Wi-Fi', Icons.key_outlined),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_ssid == null ? 'Текущая сеть не определена' : 'Сеть: $_ssid', style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _credentialController,
                        obscureText: !_showPassword,
                        decoration: InputDecoration(
                          labelText: 'Пароль текущей Wi-Fi сети',
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _showPassword = !_showPassword),
                            icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(child: FilledButton.icon(onPressed: _saveCredential, icon: const Icon(Icons.lock), label: const Text('Сохранить защищённо'))),
                        if (_savedCredential != null) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'Показать сохранённый пароль',
                            onPressed: () => setState(() => _showPassword = !_showPassword),
                            icon: const Icon(Icons.visibility),
                          ),
                        ],
                      ]),
                      const SizedBox(height: 6),
                      Text(
                        _savedCredential == null
                            ? 'Пароль можно добавить вручную после проверки в настройках своей точки доступа. Сканирование не извлекает чужие или неизвестные пароли.'
                            : 'Пароль сохранён в Android Secure Storage. Для резервного копирования он не экспортируется.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ]),
                  ),
                ),
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Ограничения обнаружения: Android может скрывать SSID/BSSID и MAC-адреса. Сканер видит только узлы, отвечающие на выбранные TCP-порты. Связи между коммутаторами и портами нельзя достоверно определить без доступа к управляемому оборудованию (например, SNMP/LLDP). Поэтому схема показывает подтверждённые узлы и отдельно отмечает неизвестную топологию.'),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title, IconData icon) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
    child: Row(children: [Icon(icon, color: Theme.of(context).colorScheme.primary), const SizedBox(width: 8), Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold))]),
  );

  Widget _infoRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 112, child: Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant))),
      Expanded(child: SelectableText(value)),
    ]),
  );

  Widget _topologyView(BuildContext context) {
    final gatewayNodes = _nodes.where((n) => n.isGateway).toList();
    final phoneNodes = _nodes.where((n) => n.isPhone).toList();
    final gateway = gatewayNodes.isEmpty ? null : gatewayNodes.first;
    final phone = phoneNodes.isEmpty ? null : phoneNodes.first;
    final others = _nodes.where((n) => !n.isGateway && !n.isPhone).toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          if (gateway != null) _topologyNode(context, gateway, Icons.router_outlined, 'Шлюз обнаружен'),
          if (gateway != null) const Icon(Icons.south, color: Colors.grey),
          if (phone != null) _topologyNode(context, phone, Icons.smartphone, 'Текущий клиент'),
          if (others.isNotEmpty) ...[
            const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Icon(Icons.device_hub, color: Colors.grey)),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: others.map((n) => Chip(avatar: Icon(_nodeIcon(n), size: 18), label: Text(n.ip))).toList(),
            ),
          ],
          if (gateway == null && phone == null && others.isEmpty)
            const Text('Запустите сканирование, чтобы заполнить карту.'),
          const SizedBox(height: 8),
          Text('Линии показывают логическую связь с локальным шлюзом, а не физическую трассу кабеля.', style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
        ]),
      ),
    );
  }

  Widget _topologyNode(BuildContext context, _NetworkNode node, IconData icon, String label) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(children: [
      Icon(icon, size: 28, color: Theme.of(context).colorScheme.primary),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(node.ip),
      ])),
      const Icon(Icons.check_circle_outline, color: Colors.green),
    ]),
  );

  Widget _nodeCard(BuildContext context, _NetworkNode node) => Card(
    child: ListTile(
      leading: CircleAvatar(child: Icon(_nodeIcon(node))),
      title: Text(node.name ?? node.kind, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text('${node.ip}\n${node.kind} · TCP: ${node.ports.isEmpty ? 'не обнаружены' : node.ports.join(', ')}' + (node.mac == null ? '' : '\nMAC: ${node.mac}') + (node.vendor == null ? '' : ' · ${node.vendor}')),
      isThreeLine: true,
      trailing: node.isGateway ? const Icon(Icons.router) : null,
    ),
  );

  IconData _nodeIcon(_NetworkNode node) {
    if (node.isPhone) return Icons.smartphone;
    if (node.isGateway || node.kind.toLowerCase().contains('router')) return Icons.router;
    if (node.kind.contains('принтер')) return Icons.print;
    if (node.kind.contains('Windows')) return Icons.computer;
    if (node.kind.contains('камера')) return Icons.videocam;
    return Icons.devices_other;
  }
}

class _NetworkNode {
  final String ip;
  final String? name;
  final List<int> ports;
  final String kind;
  final bool isGateway;
  final bool isPhone;
  final String? mac;
  final String? vendor;

  const _NetworkNode({
    required this.ip,
    required this.name,
    required this.ports,
    required this.kind,
    this.isGateway = false,
    this.isPhone = false,
    this.mac,
    this.vendor,
  });
}
