import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:network_info_plus/network_info_plus.dart';

class NetworkTesterPage extends StatefulWidget {
  const NetworkTesterPage({super.key});
  @override
  State<NetworkTesterPage> createState() => _NetworkTesterPageState();
}

class _NetworkTesterPageState extends State<NetworkTesterPage> {
  final host = TextEditingController(text: '192.168.1.1');
  final port = TextEditingController(text: '80');
  final agentHost = TextEditingController(text: '192.168.1.10:8765');
  final agentToken = TextEditingController();
  bool agentBusy = false;
  String agentStatus = 'Агент не подключён';
  Map<String, dynamic>? agentData;
  String advancedStatus = 'Дополнительные проверки ещё не запускались';
  bool busy = false;
  bool scanning = false;
  int progress = 0;
  final List<_Check> checks = [];
  List<_IfAddress> interfaces = [];
  List<_Host> devices = [];
  List<String> history = [];
  String status = 'Проверка ещё не запускалась';
  String summary = 'Запустите полную проверку, чтобы проверить сеть телефона, DNS и интернет.';
  String? subnet;
  String wifiGateway = 'Не определён';
  String wifiMask = 'Не определена';
  String wifiDns1 = 'Не определён';
  String wifiDns2 = 'Не определён';
  static const ports = [80, 443, 445, 3389, 515, 631, 9100, 8765];
  static const historyKey = 'it_master_network_history_v1';

  @override
  void initState() {
    super.initState();
    loadInterfaces();
    loadWifiDetails();
    loadHistory();
  }

  @override
  void dispose() {
    host.dispose();
    port.dispose();
    agentHost.dispose();
    agentToken.dispose();
    super.dispose();
  }


  Future<void> loadWifiDetails() async {
    try {
      final info = NetworkInfo();
      final values = await Future.wait([
        info.getWifiGatewayIP(),
        info.getWifiSubmask(),
      ]);
      if (!mounted) return;
      setState(() {
        wifiGateway = values[0] ?? 'Недоступен в Android';
        wifiMask = values[1] ?? 'Недоступна в Android';
        // network_info_plus does not expose DNS server addresses.
        wifiDns1 = 'Не предоставляется Android API';
        wifiDns2 = 'Не предоставляется Android API';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        wifiGateway = 'Ошибка чтения';
        wifiMask = 'Ошибка чтения';
        wifiDns1 = 'Не предоставляется Android API';
        wifiDns2 = 'Не предоставляется Android API';
      });
    }
  }

  Future<void> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => history = prefs.getStringList(historyKey) ?? []);
  }

  Future<void> saveHistory(String value) async {
    final prefs = await SharedPreferences.getInstance();
    final items = prefs.getStringList(historyKey) ?? [];
    items.insert(0, DateTime.now().toIso8601String() + ' | ' + value);
    if (items.length > 20) items.removeRange(20, items.length);
    await prefs.setStringList(historyKey, items);
    if (mounted) setState(() => history = items);
  }

  Future<void> loadInterfaces() async {
    try {
      final list = await NetworkInterface.list(includeLoopback: false, type: InternetAddressType.any);
      final result = <_IfAddress>[];
      for (final item in list) {
        for (final address in item.addresses) {
          result.add(_IfAddress(item.name, address.address, address.type == InternetAddressType.IPv4));
        }
      }
      if (mounted) setState(() => interfaces = result);
    } catch (e) {
      if (mounted) setState(() => interfaces = [_IfAddress('Ошибка', e.toString(), false)]);
    }
  }

  Future<_Check> dnsCheck() async {
    final sw = Stopwatch()..start();
    try {
      final result = await InternetAddress.lookup('example.com').timeout(const Duration(seconds: 6));
      sw.stop();
      if (result.isEmpty) throw const SocketException('DNS не вернул адрес');
      return _Check('DNS', true, 'example.com → ' + result.map((e) => e.address).join(', '),
        'DNS преобразует доменное имя в IP-адрес. Успешный ответ означает, что телефон смог найти адрес example.com.', sw.elapsed);
    } catch (e) {
      sw.stop();
      return _Check('DNS', false, 'Не удалось разрешить example.com: ' + e.toString(),
        'Возможны отсутствие подключения, недоступный DNS-сервер, ошибочные настройки DNS или фильтрация запросов.', sw.elapsed);
    }
  }

  Future<_Check> internetCheck() async {
    final sw = Stopwatch()..start();
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 7);
    try {
      final request = await client.getUrl(Uri.parse('https://connectivitycheck.gstatic.com/generate_204')).timeout(const Duration(seconds: 8));
      request.followRedirects = false;
      final response = await request.close().timeout(const Duration(seconds: 8));
      await response.drain<void>();
      sw.stop();
      final ok = response.statusCode == 204 || response.statusCode == 200;
      return _Check('Доступ в интернет (HTTPS)', ok, 'Ответ сервера: HTTP ' + response.statusCode.toString(),
        ok ? 'Контрольный сервер ответил по защищённому HTTPS-соединению. Доступ в интернет подтверждён.'
           : 'Получен неожиданный HTTP-код. Возможны авторизация в Wi-Fi, прокси, фильтрация или ограничение доступа.', sw.elapsed);
    } catch (e) {
      sw.stop();
      return _Check('Доступ в интернет (HTTPS)', false, 'Нет ответа: ' + e.toString(),
        'Не удалось установить HTTPS-соединение. Проверьте подключение, авторизацию в Wi-Fi, прокси, сертификаты и ограничения сети.', sw.elapsed);
    } finally {
      client.close(force: true);
    }
  }

  Future<_Check> tcpCheck(String address, int number, {String? title}) async {
    final sw = Stopwatch()..start();
    Socket? socket;
    try {
      socket = await Socket.connect(address, number, timeout: const Duration(seconds: 3));
      sw.stop();
      return _Check(title ?? 'TCP ' + address + ':' + number.toString(), true,
        'Порт доступен · ' + sw.elapsedMilliseconds.toString() + ' мс',
        'Удалённый узел принял TCP-соединение. Это подтверждает доступность конкретной службы, но не всех служб компьютера.', sw.elapsed);
    } catch (e) {
      sw.stop();
      return _Check(title ?? 'TCP ' + address + ':' + number.toString(), false, 'Нет соединения: ' + e.toString(),
        'Порт не ответил или соединение отклонено. Компьютер при этом может быть включён: служба может быть выключена, порт закрыт или доступ ограничен брандмауэром.', sw.elapsed);
    } finally {
      socket?.destroy();
    }
  }

  Future<void> runFullTest() async {
    if (busy || scanning) return;
    setState(() {
      busy = true;
      status = 'Выполняется диагностика…';
      summary = 'Проверяем интерфейсы, DNS и доступ к контрольному HTTPS-серверу.';
      checks.clear();
    });
    await loadInterfaces();
    final result = <_Check>[];
    final valid = interfaces.where((e) => e.address != '0.0.0.0').toList();
    result.add(_Check('Сетевые интерфейсы', valid.isNotEmpty,
      valid.isEmpty ? 'IP-адреса не обнаружены' : valid.map((e) => e.name + ': ' + e.address).join('\n'),
      'IP-адрес — адрес телефона внутри сети. Его наличие само по себе ещё не означает, что интернет работает.', Duration.zero));
    final dns = await dnsCheck();
    if (mounted) setState(() => checks.add(dns));
    result.add(dns);
    final internet = await internetCheck();
    result.add(internet);
    if (!mounted) return;
    setState(() {
      checks
        ..clear()
        ..addAll(result);
      busy = false;
      final failed = result.where((e) => !e.ok).length;
      status = failed == 0 ? 'Основные проверки пройдены' : 'Проверка завершена: есть замечания';
      summary = 'Успешно: ' + (result.length - failed).toString() + ' из ' + result.length.toString() +
        '. С замечаниями: ' + failed.toString() + '. Раскройте пункты для объяснения.';
    });
    await saveHistory(summary);
  }

  Future<_Check> tcpStability(String address, int number) async {
    final samples = <int>[];
    var failed = 0;
    for (var i = 0; i < 5; i++) {
      Socket? socket;
      final sw = Stopwatch()..start();
      try {
        socket = await Socket.connect(address, number, timeout: const Duration(milliseconds: 1500));
        sw.stop();
        samples.add(sw.elapsedMilliseconds);
      } catch (_) {
        sw.stop();
        failed++;
      } finally {
        socket?.destroy();
      }
      await Future<void>.delayed(const Duration(milliseconds: 180));
    }
    if (samples.isEmpty) {
      return _Check('Стабильность TCP', false, '0 из 5 соединений успешно',
        'Ни одна из пяти попыток не установила TCP-соединение. Проверьте адрес, порт, службу и сетевые ограничения.', Duration.zero);
    }
    final sorted = List<int>.from(samples)..sort();
    final average = (samples.reduce((a, b) => a + b) / samples.length).round();
    final spread = sorted.last - sorted.first;
    final ok = failed == 0 && spread <= 150;
    return _Check('Стабильность TCP', ok,
      'Успешно: ' + samples.length.toString() + '/5 · среднее: ' + average.toString() +
      ' мс · разброс: ' + spread.toString() + ' мс · неудач: ' + failed.toString(),
      'Выполнено пять отдельных попыток установить TCP-соединение. Среднее показывает время установки соединения, разброс — разницу между самым быстрым и медленным ответом. Неудачные попытки отражены отдельно. Это прикладная TCP-проверка, а не ICMP ping и не измерение потери IP-пакетов. Большой разброс может указывать на нестабильный канал, загруженный сервер или фильтрацию.',
      Duration(milliseconds: samples.reduce((a, b) => a + b)));
  }


  Future<void> runIcmpPing() async {
    if (busy || scanning) return;
    final address = host.text.trim();
    if (address.isEmpty) { message('Сначала укажите IP-адрес или имя узла.'); return; }
    setState(() { busy = true; advancedStatus = 'Выполняется ICMP Ping…'; });
    try {
      final result = await Process.run('ping', ['-c', '5', '-W', '2', address]).timeout(const Duration(seconds: 15));
      final output = (result.stdout.toString() + '\n' + result.stderr.toString()).trim();
      final ok = result.exitCode == 0;
      final check = _Check('ICMP Ping: ' + address, ok, output.isEmpty ? 'Код завершения: ' + result.exitCode.toString() : output,
        'Системная команда ping использует ICMP Echo Request/Reply. Если узел блокирует ICMP, отсутствие ответа не доказывает, что устройство выключено.', Duration.zero);
      if (!mounted) return;
      setState(() { checks.insert(0, check); advancedStatus = ok ? 'ICMP Ping: ответы получены' : 'ICMP Ping: ответов нет или команда недоступна'; busy = false; });
      await saveHistory(advancedStatus);
    } catch (e) {
      if (!mounted) return;
      setState(() { advancedStatus = 'ICMP Ping не выполнен: ' + e.toString(); busy = false; });
      message('Не удалось запустить системный ping. Проверьте доступность команды в Android.');
    }
  }

  Future<void> runTraceroute() async {
    if (busy || scanning) return;
    final address = host.text.trim();
    if (address.isEmpty) { message('Укажите адрес назначения.'); return; }
    setState(() { busy = true; advancedStatus = 'Строим маршрут до ' + address + '…'; });
    try {
      final result = await Process.run('traceroute', ['-m', '12', '-w', '1', address]).timeout(const Duration(seconds: 25));
      final output = (result.stdout.toString() + '\n' + result.stderr.toString()).trim();
      final ok = result.exitCode == 0 && output.isNotEmpty;
      final check = _Check('Маршрут Traceroute: ' + address, ok,
        output.isEmpty ? 'Код завершения: ' + result.exitCode.toString() : output,
        'Traceroute показывает промежуточные маршрутизаторы. Звёздочки или пропущенные узлы часто означают фильтрацию или ограничение ответов, а не обязательно обрыв маршрута.', Duration.zero);
      if (!mounted) return;
      setState(() { checks.insert(0, check); advancedStatus = ok ? 'Маршрут получен' : 'Маршрут не удалось полностью определить'; busy = false; });
      await saveHistory(advancedStatus);
    } catch (e) {
      if (!mounted) return;
      setState(() { advancedStatus = 'Traceroute не выполнен: ' + e.toString(); busy = false; });
      message('Traceroute недоступен или не завершился по тайм-ауту.');
    }
  }

  Future<void> runSpeedTest() async {
    if (busy || scanning) return;
    setState(() { busy = true; advancedStatus = 'Измеряем скорость загрузки…'; });
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
    try {
      const bytes = 8000000;
      final downWatch = Stopwatch()..start();
      final request = await client.getUrl(Uri.parse('https://speed.cloudflare.com/__down?bytes=' + bytes.toString()));
      final response = await request.close().timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) throw HttpException('HTTP ' + response.statusCode.toString());
      var received = 0;
      await for (final chunk in response.timeout(const Duration(seconds: 15))) { received += chunk.length; }
      downWatch.stop();
      if (received == 0 || downWatch.elapsedMilliseconds == 0) throw const HttpException('Пустой ответ сервера');
      final downMbps = received * 8 / downWatch.elapsedMilliseconds / 1000;
      if (mounted) setState(() => advancedStatus = 'Загрузка: ' + downMbps.toStringAsFixed(2) + ' Мбит/с. Проверяем отдачу…');
      const uploadBytes = 2000000;
      final data = Uint8List(uploadBytes);
      final uploadWatch = Stopwatch()..start();
      final uploadRequest = await client.postUrl(Uri.parse('https://speed.cloudflare.com/__up'));
      uploadRequest.headers.contentType = ContentType.binary;
      uploadRequest.contentLength = data.length;
      uploadRequest.add(data);
      final uploadResponse = await uploadRequest.close().timeout(const Duration(seconds: 20));
      await uploadResponse.drain<void>();
      uploadWatch.stop();
      if (uploadResponse.statusCode < 200 || uploadResponse.statusCode >= 300) throw HttpException('HTTP ' + uploadResponse.statusCode.toString());
      final upMbps = uploadBytes * 8 / uploadWatch.elapsedMilliseconds / 1000;
      final summary = 'Загрузка: ' + downMbps.toStringAsFixed(2) + ' Мбит/с · отдача: ' + upMbps.toStringAsFixed(2) + ' Мбит/с';
      final check = _Check('Скорость интернет-соединения', true, summary,
        'Тест Cloudflare передал около 8 МБ для загрузки и 2 МБ для отдачи. Результат зависит от маршрута, нагрузки сервера, VPN и фонового трафика. Это ориентировочная оценка, а не гарантия скорости тарифа.',
        downWatch.elapsed + uploadWatch.elapsed);
      if (!mounted) return;
      setState(() { checks.insert(0, check); advancedStatus = summary; busy = false; });
      await saveHistory(summary);
    } catch (e) {
      if (!mounted) return;
      setState(() { advancedStatus = 'Тест скорости не выполнен: ' + e.toString(); busy = false; });
      message('Не удалось измерить скорость. Проверьте доступ к тестовому серверу.');
    } finally {
      client.close(force: true);
    }
  }

  Future<void> queryAgent() async {
    if (agentBusy) return;
    final raw = agentHost.text.trim();
    final uri = Uri.tryParse(raw.contains('://') ? raw : 'https://' + raw);
    if (uri == null || uri.host.isEmpty) { message('Введите адрес Windows-агента.'); return; }
    final token = agentToken.text.trim();
    if (token.isEmpty) { message('Введите ключ доступа агента.'); return; }
    setState(() { agentBusy = true; agentStatus = 'Подключаемся к Windows-агенту…'; agentData = null; });
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final request = await client.getUrl(uri.replace(path: '/v1/diagnostics', query: null, fragment: null)).timeout(const Duration(seconds: 7));
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer ' + token);
      final response = await request.close().timeout(const Duration(seconds: 10));
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode != 200) throw HttpException('HTTP ' + response.statusCode.toString() + ': ' + body);
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) throw const FormatException('Неверный формат ответа агента');
      if (!mounted) return;
      setState(() { agentData = decoded; agentStatus = 'Windows-агент подключён'; agentBusy = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { agentStatus = 'Ошибка подключения: ' + e.toString(); agentBusy = false; });
    } finally {
      client.close(force: true);
    }
  }

  Future<void> checkTarget() async {
    final address = host.text.trim();
    final number = int.tryParse(port.text.trim());
    if (address.isEmpty || number == null || number < 1 || number > 65535) {
      message('Введите адрес и TCP-порт от 1 до 65535.');
      return;
    }
    if (busy || scanning) return;
    setState(() { busy = true; status = 'Проверяем ' + address + ':' + number.toString(); checks.clear(); });
    final result = <_Check>[];
    try {
      final sw = Stopwatch()..start();
      final resolved = InternetAddress.tryParse(address) != null
        ? [InternetAddress(address)]
        : await InternetAddress.lookup(address).timeout(const Duration(seconds: 6));
      sw.stop();
      result.add(_Check('DNS / IP', true, 'Адрес: ' + resolved.map((e) => e.address).join(', '),
        'Имя узла успешно преобразовано в IP-адрес. При вводе IP этап DNS не требуется.', sw.elapsed));
    } catch (e) {
      result.add(_Check('DNS / IP', false, 'Адрес не найден: ' + e.toString(),
        'Проверьте написание имени или IP. Для компьютера попробуйте его IP-адрес или полное DNS-имя.', Duration.zero));
    }
    result.add(await tcpCheck(address, number));
    result.add(await tcpStability(address, number));
    if (!mounted) return;
    setState(() {
      checks.addAll(result);
      busy = false;
      status = result.last.ok ? 'Узел отвечает на выбранном TCP-порту' : 'TCP-порт недоступен';
      summary = result.map((e) => e.title + ': ' + e.shortResult).join('\n');
    });
    await saveHistory(summary);
  }

  String? guessSubnet() {
    for (final item in interfaces) {
      if (!item.ipv4) continue;
      final p = item.address.split('.');
      if (p.length != 4) continue;
      final first = int.tryParse(p[0]);
      if (first == null || first == 127 || first == 169) continue;
      return p[0] + '.' + p[1] + '.' + p[2];
    }
    return null;
  }

  Future<_Host?> probeHost(String ip) async {
    final open = <int>[];
    for (final number in ports) {
      Socket? socket;
      try {
        socket = await Socket.connect(ip, number, timeout: const Duration(milliseconds: 450));
        open.add(number);
      } catch (_) {
        // Проверяем следующий порт.
      } finally {
        socket?.destroy();
      }
    }
    return open.isEmpty ? null : _Host(ip, open);
  }

  Future<void> scanNetwork() async {
    if (busy || scanning) return;
    await loadInterfaces();
    final network = guessSubnet();
    if (network == null) {
      message('Не удалось определить IPv4-подсеть. Подключитесь к локальной сети и повторите.');
      return;
    }
    final own = interfaces.map((e) => e.address).toSet();
    setState(() {
      scanning = true;
      progress = 0;
      devices.clear();
      subnet = network + '.0/24 (предположение)';
      status = 'Поиск устройств в локальной сети…';
    });
    final targets = List<int>.generate(254, (i) => i + 1)
      .map((i) => network + '.' + i.toString())
      .where((ip) => !own.contains(ip)).toList();
    final found = <_Host>[];
    var done = 0;
    for (var start = 0; start < targets.length; start += 16) {
      if (!scanning || !mounted) break;
      final batch = targets.skip(start).take(16);
      final answers = await Future.wait(batch.map(probeHost));
      for (final item in answers) {
        if (item != null) found.add(item);
      }
      done += batch.length;
      if (mounted) setState(() { progress = done; devices = List<_Host>.from(found); });
    }
    if (!mounted) return;
    setState(() {
      scanning = false;
      status = 'Поиск завершён · найдено устройств: ' + found.length.toString();
      summary = 'Проверено адресов: ' + done.toString() + '. Найдены устройства, ответившие на один или несколько выбранных TCP-портов.';
    });
    await saveHistory(summary);
  }

  void stopScan() {
    setState(() { scanning = false; status = 'Останавливаем поиск…'; });
  }

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String report() {
    final b = StringBuffer()
      ..writeln('IT-Мастер — отчёт сетевой диагностики')
      ..writeln(DateTime.now().toString())
      ..writeln(status)
      ..writeln(summary)
      ..writeln('\nСетевые интерфейсы:');
    for (final i in interfaces) { b.writeln(i.name + ': ' + i.address); }
    b.writeln('\nПроверки:');
    for (final c in checks) {
      b.writeln((c.ok ? 'OK · ' : 'ПРОБЛЕМА · ') + c.title + ': ' + c.shortResult);
      b.writeln(c.explanation);
    }
    b.writeln('\nУстройства:');
    for (final d in devices) { b.writeln(d.ip + ' · TCP: ' + d.ports.join(', ')); }
    b.writeln('\nВажно: TCP-проверка не является классическим ICMP ping.');
    return b.toString();
  }

  Future<void> shareReport() async {
    await SharePlus.instance.share(ShareParams(text: report(), subject: 'Отчёт сетевой диагностики IT-Мастер'));
  }

  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(historyKey);
    if (mounted) setState(() => history.clear());
  }

  void help(String title, String body) {
    showDialog<void>(context: context, builder: (c) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(child: Text(body)),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Понятно'))],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Сетевой диагностический центр'), actions: [
        IconButton(tooltip: 'Обновить', onPressed: busy || scanning ? null : () { loadInterfaces(); loadWifiDetails(); }, icon: const Icon(Icons.refresh)),
        IconButton(tooltip: 'Поделиться отчётом', onPressed: checks.isEmpty && devices.isEmpty ? null : shareReport, icon: const Icon(Icons.ios_share)),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(elevation: 0, clipBehavior: Clip.antiAlias, child: Container(
          padding: const EdgeInsets.all(18),
          decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF123B68), Color(0xFF176B9A), Color(0xFF168B91)])),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.hub_rounded, color: Colors.white, size: 34),
            SizedBox(height: 10),
            Text('Диагностика сети', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
            SizedBox(height: 6),
            Text('Подключение, DNS, интернет, компьютеры, серверы и сетевые службы — в одном месте.',
              style: TextStyle(color: Colors.white, height: 1.35)),
          ]),
        )),
        const SizedBox(height: 14),
        section('Быстрая диагностика', 'Проверка сетевых интерфейсов, DNS и интернета'),
        FilledButton.icon(onPressed: busy || scanning ? null : runFullTest,
          icon: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.play_arrow),
          label: Text(busy ? 'Проверка…' : 'Полная проверка сети')),
        Card(elevation: 0, child: ListTile(leading: const Icon(Icons.monitor_heart_outlined),
          title: Text(status, style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Text(summary))),
        ...checks.map(checkCard),
        const SizedBox(height: 16),
        section('Сведения о подключении', 'IP-адреса сетевых интерфейсов телефона'),
        Card(elevation: 0, child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [
          if (interfaces.isEmpty) const Text('Сведения пока не получены.')
          else ...interfaces.map((i) => ListTile(dense: true, contentPadding: EdgeInsets.zero,
            leading: Icon(i.ipv4 ? Icons.lan_outlined : Icons.language),
            title: SelectableText(i.address), subtitle: Text(i.name + (i.ipv4 ? ' · IPv4' : ' · IPv6')))),
          const Divider(),
          ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: const Icon(Icons.router_outlined), title: const Text('Шлюз по умолчанию'), subtitle: SelectableText(wifiGateway)),
          ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: const Icon(Icons.settings_ethernet), title: const Text('Маска подсети'), subtitle: SelectableText(wifiMask)),
          ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: const Icon(Icons.dns_outlined), title: const Text('DNS 1'), subtitle: SelectableText(wifiDns1)),
          ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: const Icon(Icons.dns_outlined), title: const Text('DNS 2'), subtitle: SelectableText(wifiDns2)),
          Text('Android может скрывать отдельные параметры сети в зависимости от версии ОС и производителя. Пароль Wi-Fi приложение не читает.', style: theme.textTheme.bodySmall),
        ]))),
        const SizedBox(height: 16),
        section('Проверка компьютера или сервера', 'Проверка IP/имени и выбранного TCP-порта'),
        Card(elevation: 0, child: Padding(padding: const EdgeInsets.all(14), child: Column(children: [
          TextField(controller: host, decoration: const InputDecoration(labelText: 'IP-адрес или имя компьютера',
            hintText: '192.168.1.25 или server.local', prefixIcon: Icon(Icons.computer), border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(controller: port, keyboardType: TextInputType.number, decoration: const InputDecoration(
            labelText: 'TCP-порт', hintText: 'Например, 445 / 443 / 9100',
            prefixIcon: Icon(Icons.settings_ethernet), border: OutlineInputBorder())),
          const SizedBox(height: 8),
          Wrap(spacing: 6, children: [
            for (final item in const [(80, 'HTTP'), (443, 'HTTPS'), (445, 'SMB'), (3389, 'RDP'), (9100, 'Печать')])
              ActionChip(label: Text(item.$2 + ' ' + item.$1.toString()),
                onPressed: busy || scanning ? null : () => setState(() => port.text = item.$1.toString())),
          ]),
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: OutlinedButton.icon(
            onPressed: busy || scanning ? null : checkTarget,
            icon: const Icon(Icons.travel_explore), label: const Text('Проверить узел и порт'))),
          Text('445 — общий доступ к файлам Windows (SMB); 3389 — удалённый рабочий стол; 9100 — распространённая служба сетевой печати. Закрытый порт не означает, что ПК выключен.',
            style: theme.textTheme.bodySmall),
        ]))),

        const SizedBox(height: 16),
        section('Расширенные проверки', 'ICMP Ping, маршрут и скорость интернета'),
        Card(elevation: 0, child: Padding(padding: const EdgeInsets.all(14), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(advancedStatus),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton.icon(onPressed: busy || scanning ? null : runIcmpPing, icon: const Icon(Icons.network_ping), label: const Text('ICMP Ping')),
              OutlinedButton.icon(onPressed: busy || scanning ? null : runTraceroute, icon: const Icon(Icons.route), label: const Text('Traceroute')),
              FilledButton.tonalIcon(onPressed: busy || scanning ? null : runSpeedTest, icon: const Icon(Icons.speed), label: const Text('Тест скорости')),
            ]),
            const SizedBox(height: 6),
            Text('Тест скорости передаёт около 10 МБ на сервер Cloudflare. Учитывайте мобильный трафик. Ping и Traceroute зависят от наличия системных утилит Android и сетевых ограничений.',
              style: theme.textTheme.bodySmall),
          ],
        ))),
        const SizedBox(height: 16),
        section('Компьютерный агент Windows', 'Получение диагностики с рабочего компьютера'),
        Card(elevation: 0, child: Padding(padding: const EdgeInsets.all(14), child: Column(children: [
          TextField(controller: agentHost, decoration: const InputDecoration(labelText: 'Адрес Windows-агента', hintText: '192.168.1.10:8765', prefixIcon: Icon(Icons.computer), border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(controller: agentToken, obscureText: true, decoration: const InputDecoration(labelText: 'Ключ доступа', prefixIcon: Icon(Icons.key), border: OutlineInputBorder())),
          const SizedBox(height: 10),
          SizedBox(width: double.infinity, child: FilledButton.tonalIcon(
            onPressed: agentBusy ? null : queryAgent,
            icon: agentBusy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.link),
            label: Text(agentBusy ? 'Подключение…' : 'Получить диагностику ПК'))),
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerLeft, child: Text(agentStatus, style: const TextStyle(fontWeight: FontWeight.w600))),
          if (agentData != null) ...[
            const Divider(),
            for (final entry in agentData!.entries)
              if (entry.key != 'ok') ListTile(dense: true, contentPadding: EdgeInsets.zero,
                title: Text(entry.key), subtitle: SelectableText(entry.value is String ? entry.value as String : const JsonEncoder.withIndent('  ').convert(entry.value))),
          ],
          Text('Агент должен быть установлен на ПК и настроен с TLS-сертификатом и ключом доступа. Не отключайте проверку сертификатов и не передавайте ключ через публичные сети.',
            style: theme.textTheme.bodySmall),
        ]))),
        const SizedBox(height: 16),
        section('Поиск устройств в локальной сети', 'Ограниченный поиск по распространённым службам'),
        Card(elevation: 0, child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(subnet ?? 'Подсеть будет определена по IPv4-адресу телефона.'),
          const SizedBox(height: 6),
          const Text('Проверяются адреса предполагаемой сети /24 и TCP-порты 80, 443, 445, 3389, 515, 631, 9100 и 8765. 515/631/9100 — распространённые службы печати; 8765 — порт IT-Мастер Windows-агента. Устройства с другими службами могут не отображаться.'),
          if (scanning) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(value: progress / 254),
            Text('Проверено адресов: ' + progress.toString() + ' из 254'),
          ],
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: FilledButton.tonalIcon(
            onPressed: busy ? null : (scanning ? stopScan : scanNetwork),
            icon: Icon(scanning ? Icons.stop_circle_outlined : Icons.radar),
            label: Text(scanning ? 'Остановить поиск' : 'Найти устройства'))),
          Text('Сканируйте только сети, которые принадлежат вашей организации или для которых у вас есть разрешение.',
            style: theme.textTheme.bodySmall),
        ]))),
        ...devices.map((d) => Card(elevation: 0, child: ListTile(
          leading: const Icon(Icons.devices_other), title: SelectableText(d.ip),
          subtitle: Text((d.ports.any((p) => p == 515 || p == 631 || p == 9100) ? 'Сетевой принтер (предположительно) · ' : '') + (d.ports.contains(8765) ? 'IT-Мастер агент · ' : '') + 'Порты: ' + d.ports.join(', ')),
          trailing: IconButton(icon: const Icon(Icons.arrow_forward), tooltip: 'Проверить устройство',
            onPressed: () => setState(() { host.text = d.ip; port.text = d.ports.first.toString(); })),
        ))),
        const SizedBox(height: 16),
        section('История проверок', 'Последние 20 результатов хранятся на телефоне'),
        Card(elevation: 0, child: Column(children: [
          if (history.isEmpty) const Padding(padding: EdgeInsets.all(14), child: Text('История пока пуста.'))
          else ...history.take(8).map((h) => ListTile(dense: true, leading: const Icon(Icons.history), title: Text(h, maxLines: 2, overflow: TextOverflow.ellipsis))),
          if (history.isNotEmpty) TextButton.icon(onPressed: clearHistory, icon: const Icon(Icons.delete_outline), label: const Text('Очистить историю')),
        ])),
        const SizedBox(height: 16),
        section('Справка и объяснения', 'Нажмите на тему, чтобы прочитать подробнее'),
        Card(elevation: 0, child: Column(children: [
          helpTile('Что такое IP-адрес?', 'IP-адрес — сетевой адрес устройства. Локальный адрес используется внутри учреждения, чтобы компьютеры и принтеры могли обмениваться данными.'),
          helpTile('Что такое DNS?', 'DNS находит IP-адрес по имени сайта или сервера. Если IP доступен, а имя не открывается, возможна проблема DNS.'),
          helpTile('Что такое задержка?', 'Задержка — время ответа удалённого узла. Чем меньше и стабильнее время, тем быстрее отклик. Большая задержка мешает удалённой работе и сетевым приложениям.'),
          helpTile('Почему это не обычный Ping?', 'Классический ping использует ICMP. Универсального ICMP ping в обычном Flutter-коде Android нет. Здесь измеряется время установки TCP-соединения с конкретной службой. Это не подменяется названием ping.'),
          helpTile('Почему сканер может не найти компьютер?', 'Сканер ищет только ответы на пяти выбранных TCP-портах в предполагаемой подсети /24. Компьютер может быть включён, но не иметь этих открытых служб. Изоляция Wi-Fi, VLAN, VPN и брандмауэр также могут скрывать устройства.'),
          helpTile('Что такое компьютерный агент?', 'Это отдельная программа для Windows, устанавливаемая на обслуживаемые компьютеры с разрешения организации. Она сможет передавать имя ПК, версию ОС, состояние служб и результаты проверок. Агент не установлен автоматически и не нужен для базовой диагностики телефона. Для него нужен отдельный защищённый Windows-компонент и серверная часть.'),
          helpTile('Можно ли прочитать пароль Wi-Fi?', 'Android не разрешает обычным приложениям читать сохранённый пароль подключённой сети Wi-Fi. Тестер не обходит это ограничение и не извлекает пароль скрытым способом.'),
        ])),
        const SizedBox(height: 24),
        OutlinedButton.icon(onPressed: checks.isEmpty && devices.isEmpty ? null : shareReport,
          icon: const Icon(Icons.ios_share), label: const Text('Поделиться полным отчётом')),
      ]),
    );
  }

  Widget section(String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      const SizedBox(height: 3),
      Text(subtitle, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
    ]),
  );

  Widget checkCard(_Check item) => Card(elevation: 0, child: ExpansionTile(
    leading: Icon(item.ok ? Icons.check_circle : Icons.warning_amber, color: item.ok ? Colors.green : Colors.orange),
    title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w600)),
    subtitle: Text(item.shortResult, maxLines: 3, overflow: TextOverflow.ellipsis),
    children: [Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 14), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(item.explanation),
        if (item.duration > Duration.zero) Text('Время проверки: ' + item.duration.inMilliseconds.toString() + ' мс',
          style: Theme.of(context).textTheme.labelSmall),
      ],
    ))],
  ));

  Widget helpTile(String title, String body) => ExpansionTile(
    title: Text(title),
    children: [Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Align(alignment: Alignment.centerLeft, child: Text(body)))],
  );
}

class _Check {
  final String title;
  final bool ok;
  final String shortResult;
  final String explanation;
  final Duration duration;
  const _Check(this.title, this.ok, this.shortResult, this.explanation, this.duration);
}

class _IfAddress {
  final String name;
  final String address;
  final bool ipv4;
  const _IfAddress(this.name, this.address, this.ipv4);
}

class _Host {
  final String ip;
  final List<int> ports;
  const _Host(this.ip, this.ports);
}
