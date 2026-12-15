import 'package:flutter/material.dart';
import 'app_icons.dart';
import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';
import 'cartridges.dart';

class AdvancedToolsPage extends StatefulWidget {
  const AdvancedToolsPage({super.key});
  @override
  State<AdvancedToolsPage> createState() => _AdvancedToolsPageState();
}

class _AdvancedToolsPageState extends State<AdvancedToolsPage> with SingleTickerProviderStateMixin {
  late final TabController tabs;
  final Future<Database> dbFuture = CartridgeDatabase.instance.database;
  bool loading = true;
  List<Map<String, Object?>> network = [], software = [], checks = [], repairs = [];
  List<_Alert> alerts = [];

  static const networkFields = <_Field>[
    _Field('name', 'Название устройства', required: true), _Field('kind', 'Тип устройства'),
    _Field('model', 'Модель'), _Field('ip', 'IP-адрес'), _Field('mac', 'MAC-адрес'),
    _Field('location', 'Кабинет / место'), _Field('parent_device', 'Подключено к устройству'),
    _Field('port', 'Порт коммутатора'), _Field('note', 'Примечание', multiline: true),
  ];
  static const softwareFields = <_Field>[
    _Field('product', 'Программа / лицензия', required: true), _Field('version', 'Версия'),
    _Field('license_type', 'Тип лицензии'), _Field('license_ref', 'Номер лицензии (без секретного ключа)'),
    _Field('device', 'Компьютер / инвентарный номер'), _Field('assigned_to', 'Подразделение / пользователь'),
    _Field('expires_at', 'Действует до (ГГГГ-ММ-ДД)'), _Field('seats', 'Количество рабочих мест'),
    _Field('note', 'Примечание', multiline: true),
  ];
  static const checkFields = <_Field>[
    _Field('device', 'Компьютер / инвентарный номер', required: true), _Field('location', 'Кабинет / отделение'),
    _Field('checked_at', 'Дата проверки (ГГГГ-ММ-ДД)'), _Field('smart', 'Состояние диска SMART'),
    _Field('antivirus', 'Антивирус'), _Field('updates', 'Обновления ОС'),
    _Field('disk_space', 'Свободное место на диске'), _Field('network', 'Сеть и доступность'),
    _Field('printer', 'Печать / периферия'), _Field('result', 'Итог проверки', multiline: true),
    _Field('next_check', 'Следующая проверка (ГГГГ-ММ-ДД)'),
  ];
  static const repairFields = <_Field>[
    _Field('device', 'Оборудование / инвентарный номер', required: true),
    _Field('fault', 'Неисправность', required: true, multiline: true),
    _Field('service_center', 'Сервисный центр'), _Field('sent_at', 'Дата отправки (ГГГГ-ММ-ДД)'),
    _Field('returned_at', 'Дата возврата (ГГГГ-ММ-ДД)'), _Field('cost', 'Стоимость ремонта'),
    _Field('warranty_until', 'Гарантия до (ГГГГ-ММ-ДД)'),
    _Field('status', 'Статус ремонта'), _Field('note', 'Примечание', multiline: true),
  ];

  @override
  void initState() {
    super.initState();
    tabs = TabController(length: 5, vsync: this)..addListener(() { if (mounted) setState(() {}); });
    prepare();
  }
  @override
  void dispose() { tabs.dispose(); super.dispose(); }

  Future<void> prepare() async {
    final db = await dbFuture;
    await db.execute('''CREATE TABLE IF NOT EXISTS it_network_devices (
      id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, kind TEXT NOT NULL DEFAULT '',
      model TEXT NOT NULL DEFAULT '', ip TEXT NOT NULL DEFAULT '', mac TEXT NOT NULL DEFAULT '',
      location TEXT NOT NULL DEFAULT '', parent_device TEXT NOT NULL DEFAULT '', port TEXT NOT NULL DEFAULT '',
      note TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL, updated_at TEXT NOT NULL)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS it_software_licenses (
      id INTEGER PRIMARY KEY AUTOINCREMENT, product TEXT NOT NULL, version TEXT NOT NULL DEFAULT '',
      license_type TEXT NOT NULL DEFAULT '', license_ref TEXT NOT NULL DEFAULT '', device TEXT NOT NULL DEFAULT '',
      assigned_to TEXT NOT NULL DEFAULT '', expires_at TEXT NOT NULL DEFAULT '', seats TEXT NOT NULL DEFAULT '',
      note TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL, updated_at TEXT NOT NULL)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS it_pc_checks (
      id INTEGER PRIMARY KEY AUTOINCREMENT, device TEXT NOT NULL, location TEXT NOT NULL DEFAULT '',
      checked_at TEXT NOT NULL DEFAULT '', smart TEXT NOT NULL DEFAULT '', antivirus TEXT NOT NULL DEFAULT '',
      updates TEXT NOT NULL DEFAULT '', disk_space TEXT NOT NULL DEFAULT '', network TEXT NOT NULL DEFAULT '',
      printer TEXT NOT NULL DEFAULT '', result TEXT NOT NULL DEFAULT '', next_check TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS it_repairs (
      id INTEGER PRIMARY KEY AUTOINCREMENT, device TEXT NOT NULL, fault TEXT NOT NULL,
      service_center TEXT NOT NULL DEFAULT '', sent_at TEXT NOT NULL DEFAULT '', returned_at TEXT NOT NULL DEFAULT '',
      cost TEXT NOT NULL DEFAULT '', warranty_until TEXT NOT NULL DEFAULT '', status TEXT NOT NULL DEFAULT 'Подготовка',
      note TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL, updated_at TEXT NOT NULL)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS it_maintenance (
      id INTEGER PRIMARY KEY AUTOINCREMENT, equipment TEXT NOT NULL, inventory_number TEXT NOT NULL DEFAULT '',
      location TEXT NOT NULL DEFAULT '', maintenance_type TEXT NOT NULL DEFAULT 'Плановое обслуживание',
      due_date TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'Запланировано', note TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL, deleted_at TEXT)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS it_consumables (
      id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, category TEXT NOT NULL DEFAULT 'Другое',
      quantity INTEGER NOT NULL DEFAULT 0, unit TEXT NOT NULL DEFAULT 'шт.', minimum INTEGER NOT NULL DEFAULT 0,
      location TEXT NOT NULL DEFAULT '', note TEXT NOT NULL DEFAULT '', updated_at TEXT NOT NULL)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS service_requests (
      id INTEGER PRIMARY KEY AUTOINCREMENT, created_at TEXT NOT NULL, updated_at TEXT NOT NULL,
      department TEXT NOT NULL DEFAULT '', requester TEXT NOT NULL DEFAULT '', room TEXT NOT NULL DEFAULT '',
      category TEXT NOT NULL DEFAULT 'Другое', equipment TEXT NOT NULL DEFAULT '', inventory_number TEXT NOT NULL DEFAULT '',
      description TEXT NOT NULL, priority TEXT NOT NULL DEFAULT 'Обычный', executor TEXT NOT NULL DEFAULT '',
      status TEXT NOT NULL DEFAULT 'Новая', resolution TEXT NOT NULL DEFAULT '')''');
    await loadData();
  }

  Future<void> loadData() async {
    final db = await dbFuture;
    final values = await Future.wait([
      db.query('it_network_devices', orderBy: 'name COLLATE NOCASE'),
      db.query('it_software_licenses', orderBy: 'product COLLATE NOCASE'),
      db.query('it_pc_checks', orderBy: 'checked_at DESC'),
      db.query('it_repairs', orderBy: 'updated_at DESC'),
      loadAlerts(db),
    ]);
    if (!mounted) return;
    setState(() {
      network = values[0] as List<Map<String, Object?>>;
      software = values[1] as List<Map<String, Object?>>;
      checks = values[2] as List<Map<String, Object?>>;
      repairs = values[3] as List<Map<String, Object?>>;
      alerts = values[4] as List<_Alert>;
      loading = false;
    });
  }

  Future<List<_Alert>> loadAlerts(Database db) async {
    final result = <_Alert>[];
    final now = DateTime.now();
    final horizon = now.add(const Duration(days: 30));
    bool dueSoon(Object? raw) {
      final date = DateTime.tryParse(raw?.toString() ?? '');
      return date != null && !date.isAfter(horizon);
    }
    bool overdue(Object? raw) {
      final date = DateTime.tryParse(raw?.toString() ?? '');
      return date != null && date.isBefore(DateTime(now.year, now.month, now.day));
    }
    String dateText(Object? raw) {
      final date = DateTime.tryParse(raw?.toString() ?? '');
      return date == null ? (raw?.toString() ?? '') : DateFormat('dd.MM.yyyy').format(date);
    }
    for (final row in await db.query('it_maintenance', where: 'deleted_at IS NULL AND status != ?', whereArgs: ['Выполнено'])) {
      final date = row['due_date'];
      if (dueSoon(date)) result.add(_Alert(
        overdue(date) ? 'Просрочено обслуживание' : 'Скоро обслуживание',
        (row['equipment'] ?? '').toString() + ' · ' + dateText(date), Icons.build_outlined, overdue(date)));
    }
    for (final row in await db.query('it_software_licenses')) {
      final date = row['expires_at'];
      if (dueSoon(date)) result.add(_Alert(
        overdue(date) ? 'Истекла лицензия' : 'Скоро истекает лицензия',
        (row['product'] ?? '').toString() + ' · ' + dateText(date), Icons.vpn_key_outlined, overdue(date)));
    }
    for (final row in await db.query('it_repairs')) {
      final date = row['warranty_until'];
      if (dueSoon(date)) result.add(_Alert(
        overdue(date) ? 'Гарантия истекла' : 'Скоро заканчивается гарантия',
        (row['device'] ?? '').toString() + ' · ' + dateText(date), Icons.verified_user_outlined, overdue(date)));
    }
    for (final row in await db.query('it_consumables')) {
      final qty = int.tryParse(row['quantity']?.toString() ?? '') ?? 0;
      final min = int.tryParse(row['minimum']?.toString() ?? '') ?? 0;
      if (min > 0 && qty <= min) result.add(_Alert('Малый остаток расходника',
        (row['name'] ?? '').toString() + ' · Осталось: ' + qty.toString() + ' ' + (row['unit'] ?? 'шт.').toString(),
        Icons.inventory_2_outlined, true));
    }
    for (final row in await db.query('service_requests', where: 'status IN (?, ?, ?)', whereArgs: ['Новая', 'В работе', 'Ожидает'])) {
      result.add(_Alert('Незакрытая заявка №' + row['id'].toString(),
        (row['equipment'] ?? row['category'] ?? '').toString() + ' · ' + (row['status'] ?? '').toString(),
        Icons.assignment_outlined, row['priority'] == 'Срочный' || row['priority'] == 'Высокий'));
    }
    result.sort((a, b) => (b.important ? 1 : 0).compareTo(a.important ? 1 : 0));
    return result;
  }

  Future<void> editRecord(String table, String title, List<_Field> fields, [Map<String, Object?>? row]) async {
    final controllers = <String, TextEditingController>{
      for (final field in fields) field.key: TextEditingController(text: row?[field.key]?.toString() ?? ''),
    };
    final form = GlobalKey<FormState>();
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: Text((row == null ? 'Добавить: ' : 'Изменить: ') + title),
      content: SizedBox(width: 460, child: Form(key: form, child: SingleChildScrollView(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: fields.map((field) => Padding(padding: const EdgeInsets.only(bottom: 8), child: TextFormField(
          controller: controllers[field.key], maxLines: field.multiline ? 3 : 1,
          decoration: InputDecoration(labelText: field.required ? field.label + ' *' : field.label,
            border: const OutlineInputBorder(),
            helperText: field.key.contains('date') || field.key.endsWith('_at') || field.key == 'expires_at' || field.key == 'next_check' ? 'Формат даты: ГГГГ-ММ-ДД' : null),
          validator: field.required ? (v) => v == null || v.trim().isEmpty ? 'Заполните поле' : null : null,
        ))).toList(),
      )))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
        FilledButton(onPressed: () { if (form.currentState!.validate()) Navigator.pop(c, true); }, child: const Text('Сохранить')),
      ],
    ));
    if (ok == true) {
      final db = await dbFuture;
      final stamp = DateTime.now().toIso8601String();
      final data = <String, Object?>{
        for (final field in fields) field.key: controllers[field.key]!.text.trim(),
        if (row == null) 'created_at': stamp,
        if (table != 'it_pc_checks') 'updated_at': stamp,
      };
      if (row == null) {
        await db.insert(table, data);
      } else {
        await db.update(table, data, where: 'id=?', whereArgs: [row['id']]);
      }
      await loadData();
    }
    for (final controller in controllers.values) { controller.dispose(); }
  }

  Future<void> deleteRecord(String table, Map<String, Object?> row) async {
    final yes = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('Удалить запись?'),
      content: const Text('Запись будет удалена без возможности восстановления.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Удалить')),
      ],
    ));
    if (yes == true) { await (await dbFuture).delete(table, where: 'id=?', whereArgs: [row['id']]); await loadData(); }
  }

  Widget recordList(List<Map<String, Object?>> rows, String table, String title, List<_Field> fields,
      String primary, String secondary, IconData icon) {
    if (rows.isEmpty) return const Center(child: Text('Пока нет записей. Нажмите «Добавить».'));
    return ListView.builder(padding: const EdgeInsets.fromLTRB(12, 12, 12, 88), itemCount: rows.length, itemBuilder: (c, i) {
      final row = rows[i];
      return Card(child: ListTile(
        leading: CircleAvatar(child: AppIcon(icon)), title: Text((row[primary] ?? '').toString()),
        subtitle: Text((row[secondary] ?? '').toString()),
        onTap: () => editRecord(table, title, fields, row),
        trailing: PopupMenuButton<String>(
          onSelected: (v) { if (v == 'edit') editRecord(table, title, fields, row); if (v == 'delete') deleteRecord(table, row); },
          itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Изменить')), PopupMenuItem(value: 'delete', child: Text('Удалить'))],
        ),
      ));
    });
  }

  Widget alertsView() {
    if (alerts.isEmpty) return const Center(child: Text('Актуальных напоминаний нет'));
    return ListView(padding: const EdgeInsets.all(12), children: alerts.map((a) => Card(child: ListTile(
      leading: AppIcon(a.icon, color: a.important ? Theme.of(context).colorScheme.error : null),
      title: Text(a.title), subtitle: Text(a.subtitle),
      trailing: a.important ? const AppIcon(Icons.priority_high, color: Colors.red) : null,
    ))).toList());
  }

  @override
  Widget build(BuildContext context) {
    final addActions = <VoidCallback>[
      () => editRecord('it_network_devices', 'сетевое устройство', networkFields),
      () => editRecord('it_software_licenses', 'программу / лицензию', softwareFields),
      () => editRecord('it_pc_checks', 'проверку компьютера', checkFields),
      () => editRecord('it_repairs', 'ремонт', repairFields),
      loadData,
    ];
    final pages = <Widget>[
      recordList(network, 'it_network_devices', 'сетевое устройство', networkFields, 'name', 'ip', Icons.router_outlined),
      recordList(software, 'it_software_licenses', 'программу / лицензию', softwareFields, 'product', 'version', Icons.apps_outlined),
      recordList(checks, 'it_pc_checks', 'проверку компьютера', checkFields, 'device', 'checked_at', Icons.fact_check_outlined),
      recordList(repairs, 'it_repairs', 'ремонт', repairFields, 'device', 'status', Icons.handyman_outlined),
      alertsView(),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Дополнительный учёт IT'),
        bottom: TabBar(controller: tabs, isScrollable: true, tabs: const [
          Tab(icon: AppIcon(Icons.router_outlined), text: 'Сеть'),
          Tab(icon: AppIcon(Icons.apps_outlined), text: 'ПО и лицензии'),
          Tab(icon: AppIcon(Icons.fact_check_outlined), text: 'Проверки ПК'),
          Tab(icon: AppIcon(Icons.handyman_outlined), text: 'Ремонты'),
          Tab(icon: AppIcon(Icons.notifications_active_outlined), text: 'События'),
        ]),
        actions: [
          IconButton(tooltip: 'Обновить', onPressed: loadData, icon: const AppIcon(Icons.refresh)),
          if (tabs.index < 4) IconButton(tooltip: 'Добавить', onPressed: addActions[tabs.index], icon: const AppIcon(Icons.add)),
        ]),
      body: loading ? const Center(child: CircularProgressIndicator()) : TabBarView(controller: tabs, children: pages),
      floatingActionButton: !loading && tabs.index < 4
        ? FloatingActionButton.extended(onPressed: addActions[tabs.index], icon: const AppIcon(Icons.add), label: const Text('Добавить')) : null,
    );
  }
}

class _Field {
  final String key, label;
  final bool required, multiline;
  const _Field(this.key, this.label, {this.required = false, this.multiline = false});
}
class _Alert {
  final String title, subtitle;
  final IconData icon;
  final bool important;
  const _Alert(this.title, this.subtitle, this.icon, this.important);
}
