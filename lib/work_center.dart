import 'package:flutter/material.dart';
import 'app_icons.dart';
import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';
import 'cartridges.dart';

class WorkCenterPage extends StatefulWidget {
  final String? initialEquipment;
  const WorkCenterPage({super.key, this.initialEquipment});
  @override
  State<WorkCenterPage> createState() => _WorkCenterPageState();
}

class _WorkCenterPageState extends State<WorkCenterPage> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  List<Map<String, Object?>> works = [];
  List<Map<String, Object?>> maintenance = [];
  List<Map<String, Object?>> history = [];
  List<Map<String, Object?>> trash = [];
  bool loading = true;
  String search = '';
  final searchController = TextEditingController();
  Future<Database> get db => CartridgeDatabase.instance.database;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this)..addListener(() { if (mounted) setState(() {}); });
    search = widget.initialEquipment ?? '';
    searchController.text = search;
    _load();
  }

  @override
  void dispose() { _tabs.dispose(); searchController.dispose(); super.dispose(); }

  Future<void> _prepare(Database d) async {
    await d.execute('''CREATE TABLE IF NOT EXISTS it_work_log (
      id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL,
      equipment TEXT NOT NULL DEFAULT '', location TEXT NOT NULL DEFAULT '',
      description TEXT NOT NULL DEFAULT '', result TEXT NOT NULL DEFAULT '',
      executor TEXT NOT NULL DEFAULT '', duration_minutes INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL, deleted_at TEXT)''');
    await d.execute('''CREATE TABLE IF NOT EXISTS it_maintenance (
      id INTEGER PRIMARY KEY AUTOINCREMENT, equipment TEXT NOT NULL,
      inventory_number TEXT NOT NULL DEFAULT '', location TEXT NOT NULL DEFAULT '',
      maintenance_type TEXT NOT NULL DEFAULT 'Плановое обслуживание',
      due_date TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'Запланировано',
      note TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL, deleted_at TEXT)''');
    await d.execute('''CREATE TABLE IF NOT EXISTS it_activity_log (
      id INTEGER PRIMARY KEY AUTOINCREMENT, entity TEXT NOT NULL,
      entity_id INTEGER, action TEXT NOT NULL, details TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL)''');
  }

  Future<void> _audit(String entity, int? id, String action, String details) async {
    await (await db).insert('it_activity_log', {
      'entity': entity, 'entity_id': id, 'action': action,
      'details': details, 'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> _load() async {
    final d = await db;
    await _prepare(d);
    final result = await Future.wait([
      d.query('it_work_log', where: 'deleted_at IS NULL', orderBy: 'created_at DESC'),
      d.query('it_maintenance', where: 'deleted_at IS NULL', orderBy: 'due_date ASC'),
      d.query('it_activity_log', orderBy: 'created_at DESC', limit: 150),
      Future.wait([
        d.query('it_work_log', where: 'deleted_at IS NOT NULL', orderBy: 'deleted_at DESC'),
        d.query('it_maintenance', where: 'deleted_at IS NOT NULL', orderBy: 'deleted_at DESC'),
      ]),
    ]);
    if (!mounted) return;
    setState(() {
      works = result[0] as List<Map<String, Object?>>;
      maintenance = result[1] as List<Map<String, Object?>>;
      history = result[2] as List<Map<String, Object?>>;
      final deleted = result[3] as List<List<Map<String, Object?>>>;
      trash = [
        ...deleted[0].map((e) => {...e, '_entity': 'work'}),
        ...deleted[1].map((e) => {...e, '_entity': 'maintenance'}),
      ];
      loading = false;
    });
  }

  String _date(Object? value) {
    try { return DateFormat('dd.MM.yyyy HH:mm').format(DateTime.parse(value.toString()).toLocal()); }
    catch (_) { return value?.toString() ?? ''; }
  }

  String _day(Object? value) {
    try { return DateFormat('dd.MM.yyyy').format(DateTime.parse(value.toString()).toLocal()); }
    catch (_) { return value?.toString() ?? ''; }
  }

  Future<void> _addWork([Map<String, Object?>? item]) async {
    final title = TextEditingController(text: item?['title']?.toString() ?? '');
    final equipment = TextEditingController(text: item?['equipment']?.toString() ?? '');
    final location = TextEditingController(text: item?['location']?.toString() ?? '');
    final description = TextEditingController(text: item?['description']?.toString() ?? '');
    final result = TextEditingController(text: item?['result']?.toString() ?? '');
    final executor = TextEditingController(text: item?['executor']?.toString() ?? '');
    final duration = TextEditingController(text: item?['duration_minutes']?.toString() ?? '0');
    final form = GlobalKey<FormState>();
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: Text(item == null ? 'Новая выполненная работа' : 'Изменить запись'),
      content: SizedBox(width: 440, child: Form(key: form, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: title, decoration: const InputDecoration(labelText: 'Что сделано *'), validator: (v) => v == null || v.trim().isEmpty ? 'Укажите работу' : null),
        TextField(controller: equipment, decoration: const InputDecoration(labelText: 'Компьютер / принтер / оборудование')),
        TextField(controller: location, decoration: const InputDecoration(labelText: 'Кабинет / отделение')),
        TextField(controller: description, maxLines: 2, decoration: const InputDecoration(labelText: 'Описание проблемы / задачи')),
        TextField(controller: result, maxLines: 2, decoration: const InputDecoration(labelText: 'Результат выполнения')),
        TextField(controller: executor, decoration: const InputDecoration(labelText: 'Исполнитель')),
        TextFormField(controller: duration, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Затрачено минут'), validator: (v) => int.tryParse(v ?? '') == null || int.parse(v!) < 0 ? 'Введите минуты' : null),
      ])))),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
        FilledButton(onPressed: () { if (form.currentState!.validate()) Navigator.pop(c, true); }, child: const Text('Сохранить'))],
    ));
    if (ok == true) {
      final now = DateTime.now().toIso8601String();
      final values = <String, Object?>{'title': title.text.trim(), 'equipment': equipment.text.trim(),
        'location': location.text.trim(), 'description': description.text.trim(), 'result': result.text.trim(),
        'executor': executor.text.trim(), 'duration_minutes': int.parse(duration.text),
        if (item == null) 'created_at': now};
      final d = await db;
      final id = item == null ? await d.insert('it_work_log', values) :
        await d.update('it_work_log', values, where: 'id=?', whereArgs: [item['id']]).then((_) => item['id'] as int);
      await _audit('Работа', id, item == null ? 'Создано' : 'Изменено', title.text.trim());
      await _load();
    }
    for (final c in [title,equipment,location,description,result,executor,duration]) { c.dispose(); }
  }

  Future<void> _addMaintenance([Map<String, Object?>? item]) async {
    final equipment = TextEditingController(text: item?['equipment']?.toString() ?? '');
    final inventory = TextEditingController(text: item?['inventory_number']?.toString() ?? '');
    final location = TextEditingController(text: item?['location']?.toString() ?? '');
    final note = TextEditingController(text: item?['note']?.toString() ?? '');
    String type = item?['maintenance_type']?.toString() ?? 'Плановое обслуживание';
    String status = item?['status']?.toString() ?? 'Запланировано';
    DateTime due = DateTime.tryParse(item?['due_date']?.toString() ?? '') ?? DateTime.now().add(const Duration(days: 30));
    final form = GlobalKey<FormState>();
    final ok = await showDialog<bool>(context: context, builder: (c) => StatefulBuilder(builder: (c, setD) => AlertDialog(
      title: Text(item == null ? 'Запланировать обслуживание' : 'Изменить обслуживание'),
      content: SizedBox(width: 440, child: Form(key: form, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: equipment, decoration: const InputDecoration(labelText: 'Оборудование *'), validator: (v) => v == null || v.trim().isEmpty ? 'Укажите оборудование' : null),
        TextField(controller: inventory, decoration: const InputDecoration(labelText: 'Инвентарный номер')),
        TextField(controller: location, decoration: const InputDecoration(labelText: 'Местонахождение')),
        DropdownButtonFormField<String>(initialValue: type, decoration: const InputDecoration(labelText: 'Вид обслуживания'),
          items: ['Плановое обслуживание','Профилактика','Замена расходников','Ремонт','Диагностика'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setD(() => type = v ?? type)),
        ListTile(contentPadding: EdgeInsets.zero, leading: const AppIcon(Icons.calendar_month), title: const Text('Дата обслуживания'), subtitle: Text(_day(due)),
          onTap: () async { final selected = await showDatePicker(context: c, initialDate: due, firstDate: DateTime(2020), lastDate: DateTime(2100)); if (selected != null) setD(() => due = selected); }),
        DropdownButtonFormField<String>(initialValue: status, decoration: const InputDecoration(labelText: 'Статус'),
          items: ['Запланировано','Выполнено','Отложено'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setD(() => status = v ?? status)),
        TextField(controller: note, maxLines: 2, decoration: const InputDecoration(labelText: 'Примечание')),
      ])))),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
        FilledButton(onPressed: () { if (form.currentState!.validate()) Navigator.pop(c, true); }, child: const Text('Сохранить'))],
    )));
    if (ok == true) {
      final now = DateTime.now().toIso8601String();
      final values = <String, Object?>{'equipment': equipment.text.trim(), 'inventory_number': inventory.text.trim(),
        'location': location.text.trim(), 'maintenance_type': type, 'due_date': due.toIso8601String(),
        'status': status, 'note': note.text.trim(), if (item == null) 'created_at': now};
      final d = await db;
      final id = item == null ? await d.insert('it_maintenance', values) :
        await d.update('it_maintenance', values, where: 'id=?', whereArgs: [item['id']]).then((_) => item['id'] as int);
      await _audit('Обслуживание', id, item == null ? 'Запланировано' : 'Изменено', equipment.text.trim());
      await _load();
    }
    for (final c in [equipment,inventory,location,note]) { c.dispose(); }
  }

  Future<void> _trashItem(Map<String, Object?> item, String entity) async {
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('Переместить в корзину?'),
      content: Text(item['title']?.toString() ?? item['equipment']?.toString() ?? ''),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('В корзину'))],
    ));
    if (ok != true) return;
    final table = entity == 'work' ? 'it_work_log' : 'it_maintenance';
    await (await db).update(table, {'deleted_at': DateTime.now().toIso8601String()}, where: 'id=?', whereArgs: [item['id']]);
    await _audit(entity == 'work' ? 'Работа' : 'Обслуживание', item['id'] as int, 'В корзину', '');
    await _load();
  }

  Future<void> _restore(Map<String, Object?> item) async {
    final entity = item['_entity'] as String;
    final table = entity == 'work' ? 'it_work_log' : 'it_maintenance';
    await (await db).update(table, {'deleted_at': null}, where: 'id=?', whereArgs: [item['id']]);
    await _audit(entity == 'work' ? 'Работа' : 'Обслуживание', item['id'] as int, 'Восстановлено', '');
    await _load();
  }

  Future<void> _permanentlyDelete(Map<String, Object?> item) async {
    final entity = item['_entity'] as String;
    final title = item['title']?.toString() ?? item['equipment']?.toString() ?? 'Запись';
    final confirmed = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('Удалить навсегда?'),
      content: Text('Запись «$title» будет удалена без возможности восстановления.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Удалить навсегда')),
      ],
    ));
    if (confirmed != true) return;
    final table = entity == 'work' ? 'it_work_log' : 'it_maintenance';
    await (await db).delete(table, where: 'id=?', whereArgs: [item['id']]);
    await _audit(entity == 'work' ? 'Работа' : 'Обслуживание', item['id'] as int, 'Удалено окончательно', '');
    await _load();
  }

  Widget _empty(String text) => Center(child: Padding(padding: const EdgeInsets.all(28), child: Text(text, textAlign: TextAlign.center)));
  bool _matches(Map<String, Object?> item, List<String> keys) {
    final q = search.trim().toLowerCase();
    if (q.isEmpty) return true;
    return keys.any((key) => (item[key] ?? '').toString().toLowerCase().contains(q));
  }

  Widget _workList() {
    final filtered = works.where((w) => _matches(w, ['title','equipment','location','description','result','executor'])).toList();
    return filtered.isEmpty ? _empty(search.isEmpty ? 'Записей пока нет. Нажмите «Добавить работу».' : 'По запросу ничего не найдено.') : ListView.builder(
    padding: const EdgeInsets.all(12), itemCount: filtered.length, itemBuilder: (c, i) {
      final w = filtered[i];
      return Card(elevation: 0, child: ListTile(leading: const CircleAvatar(child: AppIcon(Icons.build_circle_outlined)),
        title: Text(w['title'].toString()), subtitle: Text([w['equipment'],w['location'],_date(w['created_at']),if ((w['result'] ?? '').toString().isNotEmpty) 'Результат: ${w['result']}'].where((v) => v != null && v.toString().isNotEmpty).join(' • ')),
        onTap: () => _addWork(w), trailing: PopupMenuButton<String>(onSelected: (v) { if (v == 'edit') _addWork(w); if (v == 'trash') _trashItem(w,'work'); },
          itemBuilder: (_) => const [PopupMenuItem(value:'edit',child:Text('Изменить')),PopupMenuItem(value:'trash',child:Text('В корзину'))])));
    });
  }

  Widget _maintenanceList() {
    final filtered = maintenance.where((m) => _matches(m, ['equipment','inventory_number','location','maintenance_type','note','status'])).toList();
    return filtered.isEmpty ? _empty(search.isEmpty ? 'Обслуживание ещё не запланировано.' : 'По запросу ничего не найдено.') : ListView.builder(
    padding: const EdgeInsets.all(12), itemCount: filtered.length, itemBuilder: (c, i) {
      final m = filtered[i];
      final date = DateTime.tryParse(m['due_date'].toString()) ?? DateTime.now();
      final overdue = m['status'] != 'Выполнено' && date.isBefore(DateTime.now());
      return Card(elevation: 0, child: ListTile(leading: CircleAvatar(child: AppIcon(overdue ? Icons.warning_amber : Icons.event_available, color: overdue ? Colors.deepOrange : null)),
        title: Text(m['equipment'].toString()), subtitle: Text('${m['maintenance_type']} • ${_day(m['due_date'])} • ${m['status']}${(m['location'] ?? '').toString().isEmpty ? '' : ' • ${m['location']}'}'),
        onTap: () => _addMaintenance(m), trailing: PopupMenuButton<String>(onSelected: (v) { if (v == 'edit') _addMaintenance(m); if (v == 'trash') _trashItem(m,'maintenance'); },
          itemBuilder: (_) => const [PopupMenuItem(value:'edit',child:Text('Изменить')),PopupMenuItem(value:'trash',child:Text('В корзину'))])));
    });
  }

  Widget _historyList() => history.isEmpty ? _empty('История изменений появится после добавления записей в этом разделе.') : ListView.builder(
    padding: const EdgeInsets.all(12), itemCount: history.length, itemBuilder: (c, i) {
      final h = history[i];
      return ListTile(leading: const AppIcon(Icons.history), title: Text('${h['entity']} · ${h['action']}'),
        subtitle: Text('${h['details']} • ${_date(h['created_at'])}'));
    });

  Widget _trashList() => trash.isEmpty ? _empty('Корзина пуста.') : ListView.builder(
    padding: const EdgeInsets.all(12), itemCount: trash.length, itemBuilder: (c, i) {
      final t = trash[i]; final title = t['title']?.toString() ?? t['equipment']?.toString() ?? 'Запись';
      return ListTile(leading: const AppIcon(Icons.delete_outline), title: Text(title), subtitle: Text('Удалено: ${_date(t['deleted_at'])}'),
        trailing: PopupMenuButton<String>(onSelected: (v) { if (v == 'restore') _restore(t); if (v == 'delete') _permanentlyDelete(t); },
          itemBuilder: (_) => const [PopupMenuItem(value:'restore',child:Text('Восстановить')),PopupMenuItem(value:'delete',child:Text('Удалить навсегда'))]));
    });

  @override
  Widget build(BuildContext context) {
    final overdue = maintenance.where((m) => m['status'] != 'Выполнено' && DateTime.tryParse(m['due_date'].toString())?.isBefore(DateTime.now()) == true).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Рабочий центр IT'), bottom: TabBar(controller: _tabs, isScrollable: true, tabs: const [
        Tab(text: 'Журнал работ'), Tab(text: 'Обслуживание'), Tab(text: 'История'), Tab(text: 'Корзина'),
      ])),
      floatingActionButton: _tabs.index == 0 ? FloatingActionButton.extended(onPressed: () => _addWork(), icon: const AppIcon(Icons.add), label: const Text('Добавить работу'))
        : _tabs.index == 1 ? FloatingActionButton.extended(onPressed: () => _addMaintenance(), icon: const AppIcon(Icons.add), label: const Text('Запланировать'))
        : null,
      body: loading ? const Center(child: CircularProgressIndicator()) : Column(children: [
        if (overdue > 0) MaterialBanner(content: Text('Просрочено обслуживаний: $overdue'), leading: const AppIcon(Icons.warning_amber, color: Colors.deepOrange), actions: [TextButton(onPressed: () => _tabs.animateTo(1), child: const Text('Открыть'))]),
        if (_tabs.index < 2) Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: TextField(controller: searchController, decoration: const InputDecoration(
            prefixIcon: AppIcon(Icons.search), hintText: 'Поиск по оборудованию, кабинету, работе…',
            border: OutlineInputBorder(), isDense: true),
            onChanged: (value) => setState(() => search = value)),
        ),
        Expanded(child: TabBarView(controller: _tabs, children: [_workList(),_maintenanceList(),_historyList(),_trashList()])),
      ]),
    );
  }
}
