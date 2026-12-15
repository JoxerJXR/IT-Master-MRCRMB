import 'cartridges.dart';
import 'revision.dart';
import 'requests.dart';
import 'equipment.dart';
import 'knowledge_hub.dart';
import 'private_notes.dart';
import 'app_info.dart';
import 'tools_pages.dart';
import 'global_search.dart';
import 'work_center.dart';
import 'advanced_tools.dart';
import 'network_diagnostics.dart';
import 'biometric_auth.dart';

import 'package:flutter/material.dart';
import 'app_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ITMasterApp());
}

class ITMasterApp extends StatefulWidget {
  const ITMasterApp({super.key});

  @override
  State<ITMasterApp> createState() => _ITMasterAppState();
}

class _ITMasterAppState extends State<ITMasterApp> {
  static const _themePreferenceKey = 'it_master_theme';
  String _selectedTheme = 'light';
  bool _themeLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _selectedTheme = preferences.getString(_themePreferenceKey) ?? 'light';
      _themeLoaded = true;
    });
  }

  Future<void> _changeTheme(String themeId) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_themePreferenceKey, themeId);
    if (mounted) setState(() => _selectedTheme = themeId);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IT-Мастер',
      debugShowCheckedModeBanner: false,
      theme: AppThemes.build(_selectedTheme),
      home: _themeLoaded
          ? MainScreen(
              selectedTheme: _selectedTheme,
              onThemeChanged: _changeTheme,
            )
          : const Scaffold(body: Center(child: CircularProgressIndicator())),
    );
  }
}

class AppThemeOption {
  final String id;
  final String name;
  final String description;
  final Color seed;
  final Color background;
  final Color surface;
  final Brightness brightness;

  const AppThemeOption({
    required this.id,
    required this.name,
    required this.description,
    required this.seed,
    required this.background,
    required this.surface,
    this.brightness = Brightness.light,
  });
}

class AppThemes {
  static const options = <AppThemeOption>[
    AppThemeOption(id: 'light', name: 'Светлый', description: 'Чистый светлый интерфейс с синими акцентами', seed: Color(0xFF176B9A), background: Color(0xFFF4F6F9), surface: Color(0xFFFFFFFF)),
    AppThemeOption(id: 'dark', name: 'Тёмный', description: 'Графитовый фон и мягкие контрасты', seed: Color(0xFF65B5E8), background: Color(0xFF111820), surface: Color(0xFF1D2935), brightness: Brightness.dark),
    AppThemeOption(id: 'anime', name: 'Анимэшный', description: 'Сакура, нежно-розовые и лавандовые оттенки', seed: Color(0xFFD65C9F), background: Color(0xFFFFF1F7), surface: Color(0xFFFFFAFD)),
    AppThemeOption(id: 'cyberpunk', name: 'Киберпанк', description: 'Тёмная основа, неон и цифровые акценты', seed: Color(0xFF00D9E8), background: Color(0xFF090D18), surface: Color(0xFF17162A), brightness: Brightness.dark),
    AppThemeOption(id: 'it', name: 'Айтишный', description: 'Терминал, графит и зелёные системные акценты', seed: Color(0xFF36C879), background: Color(0xFF101813), surface: Color(0xFF1B2921), brightness: Brightness.dark),
    AppThemeOption(id: 'steampunk', name: 'Стимпанк', description: 'Бронза, латунь и тёплая механическая мастерская', seed: Color(0xFFB87937), background: Color(0xFF211A14), surface: Color(0xFF33271D), brightness: Brightness.dark),
    AppThemeOption(id: 'disney', name: 'Дисней', description: 'Сказочная палитра: голубой, золотой и розовый', seed: Color(0xFF5588D8), background: Color(0xFFF0F6FF), surface: Color(0xFFFFFFFF)),
    AppThemeOption(id: 'skyrim', name: 'Скайрим', description: 'Северная сталь, морозный синий и драконье золото', seed: Color(0xFFB58B45), background: Color(0xFF151B22), surface: Color(0xFF252F3A), brightness: Brightness.dark),
    AppThemeOption(id: 'gta6', name: 'GTA 6', description: 'Неон Майами: бирюзовый, розовый и ночной город', seed: Color(0xFFFF4F9A), background: Color(0xFF171323), surface: Color(0xFF282039), brightness: Brightness.dark),
    AppThemeOption(id: 'daysgone', name: 'Days Gone', description: 'Мрачная постапокалиптическая палитра с оливковыми акцентами', seed: Color(0xFFA6A36A), background: Color(0xFF171A16), surface: Color(0xFF292D25), brightness: Brightness.dark),
  ];

  static AppThemeOption option(String id) =>
      options.firstWhere((item) => item.id == id, orElse: () => options.first);

  static ThemeData build(String id) {
    final selected = option(id);
    final scheme = ColorScheme.fromSeed(
      seedColor: selected.seed,
      brightness: selected.brightness,
    ).copyWith(
      surface: selected.surface,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: selected.brightness,
      colorScheme: scheme,
      extensions: <ThemeExtension<dynamic>>[AppIconTheme(id)],
      scaffoldBackgroundColor: selected.background,
      appBarTheme: AppBarTheme(
        backgroundColor: selected.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        centerTitle: false,
      ),
      dividerColor: scheme.outlineVariant,
      snackBarTheme: SnackBarThemeData(
        backgroundColor: selected.brightness == Brightness.dark
            ? const Color(0xFF303943)
            : const Color(0xFF263746),
        contentTextStyle: const TextStyle(color: Colors.white),
      ),
    );
  }
}

class MainScreen extends StatefulWidget {
  final String selectedTheme;
  final Future<void> Function(String) onThemeChanged;

  const MainScreen({
    super.key,
    required this.selectedTheme,
    required this.onThemeChanged,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  static const _organizationKey = 'organization_name';
  static const _defaultOrganization = 'ГБУЗ «МРЦРМБ» ЛНР';

  int selectedIndex = 0;
  String organizationName = '';
  bool _loadingOrganization = true;
  bool _pinLoading = true;
  bool _pinUnlocked = false;
  bool _biometricEnabled = false;
  bool _biometricPromptInProgress = false;
  static const _secureStorage = FlutterSecureStorage();
  static const _pinKey = 'it_master_app_pin';

  @override
  void initState() {
    super.initState();
    _loadOrganization();
  }

  Future<void> _loadOrganization() async {
    final savedPin = await _secureStorage.read(key: _pinKey);
    final preferences = await SharedPreferences.getInstance();
    final biometricEnabled = preferences.getBool('it_master_biometric_enabled') ?? false;
    final savedName = preferences.getString(_organizationKey)?.trim() ?? '';
    if (!mounted) return;
    setState(() {
      organizationName = savedName;
      _loadingOrganization = false;
      _pinLoading = false;
      _pinUnlocked = savedPin == null || savedPin.isEmpty;
      _biometricEnabled = biometricEnabled;
    });
    if (savedPin != null && savedPin.isNotEmpty && biometricEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometricUnlock());
    }
    if (savedName.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showOrganizationSetup();
      });
    }
  }

  Future<bool> _checkPin(String value) async { final saved = await _secureStorage.read(key: _pinKey); return saved != null && saved == value; }

  Future<bool> _tryBiometricUnlock() async {
    if (!_biometricEnabled || _pinUnlocked || _biometricPromptInProgress) return false;
    _biometricPromptInProgress = true;
    try {
      final ok = await BiometricAuth.authenticate();
      if (ok && mounted) setState(() => _pinUnlocked = true);
      return ok;
    } finally {
      _biometricPromptInProgress = false;
    }
  }

  Future<void> _saveOrganization(String value) async {
    final normalized = value.trim();
    if (normalized.isEmpty) return;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_organizationKey, normalized);
    if (mounted) setState(() => organizationName = normalized);
  }

  Future<void> _showOrganizationSetup() async {
    final controller = TextEditingController(text: organizationName);
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Настройка приложения'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Укажите название вашей организации. Оно будет отображаться на главном экране.'),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Название организации',
                hintText: 'Например, ГБУЗ «МРЦРМБ» ЛНР',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (value) {
                if (value.trim().isNotEmpty) Navigator.pop(dialogContext, value.trim());
              },
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                Navigator.pop(dialogContext, controller.text.trim());
              }
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null) {
      await _saveOrganization(result);
    } else if (mounted && organizationName.isEmpty) {
      await _showOrganizationSetup();
    }
  }

  List<Widget> get pages => [
    DashboardPage(onNavigate: (index) => setState(() => selectedIndex = index), organizationName: organizationName.isEmpty ? _defaultOrganization : organizationName),
    const CartridgesPage(),
    const RequestsPage(),
    const EquipmentPage(),
    const MorePage(),
    const RevisionPage(),
  ];

  final List<String> titles = [
    'Главная',
    'Картриджи',
    'Заявки',
    'Оборудование',
    'Ещё',
    'Ревизия',
  ];

  @override
  Widget build(BuildContext context) {
    if (_pinLoading || _loadingOrganization) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (!_pinUnlocked) return PinUnlockPage(
      onUnlock: (pin) async { final ok = await _checkPin(pin); if (ok && mounted) setState(() => _pinUnlocked = true); return ok; },
      onBiometricUnlock: _biometricEnabled ? _tryBiometricUnlock : null,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(
          selectedIndex == 0 ? 'IT-Мастер' : titles[selectedIndex],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: 'Поиск по приложению',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GlobalSearchPage())),
            icon: const AppIcon(Icons.search),
          ),
          IconButton(
            tooltip: 'Настройки',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SettingsPage(
                    organizationName: organizationName.isEmpty ? _defaultOrganization : organizationName,
                    onOrganizationChanged: _saveOrganization,
                    selectedTheme: widget.selectedTheme,
                    onThemeChanged: widget.onThemeChanged,
                  ),
                ),
              );
            },
            icon: const AppIcon(Icons.settings_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _loadingOrganization
          ? const Center(child: CircularProgressIndicator())
          : IndexedStack(
              index: selectedIndex,
              children: pages,
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() => selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: AppIcon(Icons.home_outlined),
            selectedIcon: AppIcon(Icons.home_rounded),
            label: 'Главная',
          ),
          NavigationDestination(
            icon: AppIcon(Icons.print_outlined),
            selectedIcon: AppIcon(Icons.print_rounded),
            label: 'Картриджи',
          ),
          NavigationDestination(
            icon: AppIcon(Icons.assignment_outlined),
            selectedIcon: AppIcon(Icons.assignment_rounded),
            label: 'Заявки',
          ),
          NavigationDestination(
            icon: AppIcon(Icons.computer_outlined),
            selectedIcon: AppIcon(Icons.computer_rounded),
            label: 'Техника',
          ),
          NavigationDestination(
            icon: AppIcon(Icons.grid_view_rounded),
            selectedIcon: AppIcon(Icons.grid_view_rounded),
            label: 'Ещё',
          ),
          NavigationDestination(
            icon: AppIcon(Icons.assignment_ind_outlined),
            selectedIcon: AppIcon(Icons.assignment_ind),
            label: 'Ревизия',
          ),
        ],
      ),
    );
  }
}

class DashboardPage extends StatelessWidget {
  final ValueChanged<int> onNavigate;
  final String organizationName;
  const DashboardPage({
    super.key,
    required this.onNavigate,
    this.organizationName = 'ГБУЗ «МРЦРМБ» ЛНР',
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF176B9A),
                Color(0xFF24436D),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(
                Icons.computer_rounded,
                color: Colors.white,
                size: 38,
              ),
              SizedBox(height: 18),
              Text(
                'Добро пожаловать!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Ваш персональный рабочий помощник',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
              SizedBox(height: 14),
              Text(
                organizationName,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          child: ListTile(
            leading: const AppIcon(Icons.qr_code_scanner, size: 30),
            title: const Text('Сканировать QR-код'),
            subtitle: const Text('Быстро открыть карточку картриджа'),
            trailing: const AppIcon(Icons.chevron_right_rounded),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CartridgeScannerPage()),
            ),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Рабочие разделы',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: DashboardCard(title: 'Картриджи', subtitle: 'Приём и возврат', icon: Icons.print_rounded, color: const Color(0xFF247CB5), onTap: () => onNavigate(1))),
          const SizedBox(width: 12),
          Expanded(child: DashboardCard(title: 'Заявки', subtitle: 'Неисправности', icon: Icons.assignment_rounded, color: const Color(0xFF168B73), onTap: () => onNavigate(2))),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: DashboardCard(title: 'Оборудование', subtitle: 'Учёт техники', icon: Icons.devices_rounded, color: const Color(0xFF805CB4), onTap: () => onNavigate(3))),
          const SizedBox(width: 12),
          Expanded(child: DashboardCard(title: 'Расходники', subtitle: 'Запасы и детали', icon: Icons.inventory_2_rounded, color: const Color(0xFFC18435), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ConsumablesPage())))),
        ]),
        const SizedBox(height: 12),
        DashboardCard(title: 'Ревизия', subtitle: 'Имущество сотрудников', icon: Icons.assignment_ind_rounded, color: const Color(0xFF287A62), onTap: () => onNavigate(5)),
        const SizedBox(height: 12),
        Card(elevation: 0, child: ListTile(
          leading: const AppIcon(Icons.dashboard_customize_outlined, size: 30),
          title: const Text('Расширенный IT-учёт'),
          subtitle: const Text('Сеть, лицензии, проверки ПК, ремонты и напоминания'),
          trailing: const AppIcon(Icons.chevron_right_rounded),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdvancedToolsPage())),
        )),
        const SizedBox(height: 18),
        const _DashboardSummary(),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                AppIcon(
                  Icons.info_outline_rounded,
                  color: Theme.of(context).colorScheme.primary,
                  size: 30,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'IT-Мастер готов к работе',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Добавляйте заявки, оборудование и ведите учёт картриджей.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class DashboardCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const DashboardCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: color.withAlpha(30),
              child: AppIcon(icon, color: color),
            ),
            const SizedBox(height: 15),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 11,
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class PlaceholderPage extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const PlaceholderPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(
              icon,
              size: 76,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            const Chip(label: Text('Раздел в разработке')),
          ],
        ),
      ),
    );
  }
}

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  void _open(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  Widget _tile(BuildContext context, {required IconData icon, required String title, required String subtitle, required Widget page}) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: AppIcon(icon, color: Theme.of(context).colorScheme.primary, size: 28),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const AppIcon(Icons.chevron_right_rounded),
        onTap: () => _open(context, page),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _tile(context, icon: Icons.assignment_turned_in_outlined, title: 'Рабочий центр IT',
          subtitle: 'Журнал работ, обслуживание, напоминания, история и корзина', page: const WorkCenterPage()),
        _tile(context, icon: Icons.menu_book_outlined, title: 'Инструкции и частые ошибки',
          subtitle: 'Canon, Pantum, Windows, Office, RJ45 и диагностика', page: const KnowledgeHubPage()),
        _tile(context, icon: Icons.lock_outline, title: 'Личные заметки',
          subtitle: 'Защищённые заметки на этом телефоне', page: const PrivateNotesPage()),
        _tile(context, icon: Icons.inventory_2_outlined, title: 'Расходные материалы',
          subtitle: 'Остатки, поступление, выдача и история', page: const ConsumablesPage()),
        _tile(context, icon: Icons.dashboard_customize_outlined, title: 'Расширенный IT-учёт',
          subtitle: 'Сетевое оборудование, лицензии, проверки ПК, ремонты и напоминания', page: const AdvancedToolsPage()),
        _tile(context, icon: Icons.network_check_rounded, title: 'Проверка сети',
          subtitle: 'Поиск устройств, карта сети, компьютерный агент и SNMP', page: const NetworkDiagnosticsPage()),
        _tile(context, icon: Icons.bar_chart_rounded, title: 'Отчёты',
          subtitle: 'Статистика и экспорт в Excel, PDF и CSV', page: const ReportsPage()),
        _tile(context, icon: Icons.backup_outlined, title: 'Резервная копия',
          subtitle: 'Создание и восстановление базы данных', page: const BackupPage()),
      ],
    );
  }
}

class SettingsPage extends StatefulWidget {
  final String organizationName;
  final Future<void> Function(String) onOrganizationChanged;
  final String selectedTheme;
  final Future<void> Function(String) onThemeChanged;

  const SettingsPage({
    super.key,
    required this.organizationName,
    required this.onOrganizationChanged,
    required this.selectedTheme,
    required this.onThemeChanged,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _organizationController;
  static const _secureStorage = FlutterSecureStorage();
  static const _pinKey = 'it_master_app_pin';
  bool _pinEnabled = false;
  bool _notesPinEnabled = false;
  bool _biometricEnabled = false;
  bool _pinReady = false;
  late String _selectedTheme;

  @override
  void initState() {
    super.initState();
    _organizationController = TextEditingController(text: widget.organizationName);
    _selectedTheme = widget.selectedTheme;
    _loadPinState();
  }


  Future<void> _loadPinState() async {
    final pin = await _secureStorage.read(key: _pinKey);
    final notesPin = await _secureStorage.read(key: 'it_master_notes_pin');
    final preferences = await SharedPreferences.getInstance();
    final biometric = preferences.getBool('it_master_biometric_enabled') ?? false;
    if (mounted) setState(() {
      _pinEnabled = pin != null && pin.isNotEmpty;
      _notesPinEnabled = notesPin != null && notesPin.isNotEmpty;
      _biometricEnabled = biometric;
      _pinReady = true;
    });
  }

  Future<void> _setBiometric(bool enabled) async {
    if (enabled) {
      final available = await BiometricAuth.isAvailable();
      if (!available) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('На телефоне не настроен отпечаток пальца или распознавание лица. Сначала добавьте биометрию в настройках Android.')));
        return;
      }
      final verified = await BiometricAuth.authenticate(reason: 'Проверьте биометрию для включения входа в IT-Мастер');
      if (!verified) return;
    }
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('it_master_biometric_enabled', enabled);
    if (mounted) setState(() => _biometricEnabled = enabled);
  }

  Future<String?> _askPin(String title) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(controller: controller, autofocus: true, obscureText: true, keyboardType: TextInputType.number, maxLength: 8,
        decoration: const InputDecoration(labelText: 'PIN-код (4–8 цифр)', border: OutlineInputBorder())),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
        FilledButton(onPressed: () {
          final value = controller.text;
          if (value.length >= 4 && value.length <= 8 && int.tryParse(value) != null) {
            Navigator.pop(ctx, value);
          }
        }, child: const Text('Продолжить')),
      ],
    ));
    controller.dispose();
    return result;
  }

  Future<void> _enablePin() async {
    final pin = await _askPin('Установить PIN-код');
    if (pin == null) return;
    final confirm = await _askPin('Повторите PIN-код');
    if (confirm == null) return;
    if (pin != confirm) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PIN-коды не совпадают'))); return; }
    await _secureStorage.write(key: _pinKey, value: pin);
    if (mounted) setState(() => _pinEnabled = true);
  }

  Future<bool> _verifyCurrentPin() async {
    final current = await _askPin('Введите действующий PIN');
    if (current == null) return false;
    final saved = await _secureStorage.read(key: _pinKey);
    if (current != saved) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Неверный PIN-код'))); return false; }
    return true;
  }

  Future<void> _changePin() async {
    if (!await _verifyCurrentPin()) return;
    final pin = await _askPin('Новый PIN-код');
    if (pin == null) return;
    final confirm = await _askPin('Подтвердите новый PIN');
    if (confirm == null) return;
    if (pin != confirm) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PIN-коды не совпадают'))); return; }
    await _secureStorage.write(key: _pinKey, value: pin);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PIN-код изменён')));
  }

  Future<void> _disablePin() async {
    if (!await _verifyCurrentPin()) return;
    await _secureStorage.delete(key: _pinKey);
    if (mounted) setState(() => _pinEnabled = false);
  }

  Future<bool> _verifyNotesPin() async {
    final current = await _askPin('Введите действующий PIN заметок');
    if (current == null) return false;
    final saved = await _secureStorage.read(key: 'it_master_notes_pin');
    if (current != saved) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Неверный PIN заметок')));
      return false;
    }
    return true;
  }

  Future<void> _enableNotesPin() async {
    final pin = await _askPin('Установить отдельный PIN заметок');
    if (pin == null) return;
    final confirm = await _askPin('Повторите PIN заметок');
    if (confirm == null) return;
    if (pin != confirm) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PIN-коды не совпадают')));
      return;
    }
    await _secureStorage.write(key: 'it_master_notes_pin', value: pin);
    if (mounted) setState(() => _notesPinEnabled = true);
  }

  Future<void> _changeNotesPin() async {
    if (!await _verifyNotesPin()) return;
    final pin = await _askPin('Новый PIN заметок');
    if (pin == null) return;
    final confirm = await _askPin('Подтвердите новый PIN заметок');
    if (confirm == null) return;
    if (pin != confirm) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PIN-коды не совпадают')));
      return;
    }
    await _secureStorage.write(key: 'it_master_notes_pin', value: pin);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PIN заметок изменён')));
  }

  Future<void> _disableNotesPin() async {
    if (!await _verifyNotesPin()) return;
    await _secureStorage.delete(key: 'it_master_notes_pin');
    if (mounted) setState(() => _notesPinEnabled = false);
  }

  @override
  void dispose() {
    _organizationController.dispose();
    super.dispose();
  }

  Future<void> _saveOrganization() async {
    final value = _organizationController.text.trim();
    if (value.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите название организации')),
      );
      return;
    }
    await widget.onOrganizationChanged(value);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Название организации сохранено')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Организация',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _organizationController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Название организации',
              hintText: 'Введите название организации',
              prefixIcon: AppIcon(Icons.business_outlined),
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _saveOrganization(),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _saveOrganization,
            icon: const AppIcon(Icons.save_outlined),
            label: const Text('Сохранить название'),
          ),
          const SizedBox(height: 12),
          if (!_pinReady)
            const ListTile(
              leading: AppIcon(Icons.lock_outline),
              title: Text('Проверка защиты PIN-кодом…'),
            )
          else
            SwitchListTile(
              secondary: const AppIcon(Icons.lock_outline),
              title: const Text('Запрашивать PIN при запуске'),
              subtitle: Text(_pinEnabled
                  ? 'Защита включена'
                  : 'Защита выключена'),
              value: _pinEnabled,
              onChanged: (enabled) {
                if (enabled) {
                  _enablePin();
                } else {
                  _disablePin();
                }
              },
            ),
          if (_pinEnabled)
            ListTile(
              leading: const AppIcon(Icons.password),
              title: const Text('Изменить PIN-код'),
              onTap: _changePin,
            ),
          if (_pinEnabled || _notesPinEnabled)
            SwitchListTile(
              secondary: const AppIcon(Icons.fingerprint),
              title: const Text('Разблокировка по биометрии'),
              subtitle: const Text('Отпечаток пальца или лицо вместо PIN-кода, где он установлен'),
              value: _biometricEnabled,
              onChanged: _setBiometric,
            ),
          const Divider(height: 28),
          const Text('Защита личных заметок', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          SwitchListTile(
            secondary: const AppIcon(Icons.note_alt_outlined),
            title: const Text('Отдельный PIN для заметок'),
            subtitle: Text(_notesPinEnabled
                ? 'При каждом показе текста потребуется PIN заметок'
                : 'Включите, чтобы скрыть пароли от посторонних'),
            value: _notesPinEnabled,
            onChanged: (enabled) {
              if (enabled) {
                _enableNotesPin();
              } else {
                _disableNotesPin();
              }
            },
          ),
          if (_notesPinEnabled)
            ListTile(
              leading: const AppIcon(Icons.password_outlined),
              title: const Text('Изменить PIN заметок'),
              onTap: _changeNotesPin,
            ),
          const SizedBox(height: 16),
          const Text('Оформление приложения', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _selectedTheme,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Выберите тему',
              prefixIcon: AppIcon(Icons.palette_outlined),
              border: OutlineInputBorder(),
            ),
            items: AppThemes.options.map((option) => DropdownMenuItem<String>(
              value: option.id,
              child: Text(option.name),
            )).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _selectedTheme = value);
                widget.onThemeChanged(value);
              }
            },
          ),
          const SizedBox(height: 6),
          Text(
            AppThemes.option(_selectedTheme).description,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          ListTile(
            leading: const AppIcon(Icons.backup_outlined),
            title: const Text('Резервное копирование'),
            subtitle: const Text('Создание и восстановление копии базы'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BackupPage())),
          ),
          ListTile(
            leading: const AppIcon(Icons.info_outline),
            title: const Text('О программе'),
            subtitle: Text('IT-Мастер · Версия $appVersion'),
          ),
          const SizedBox(height: 12),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'IT-Мастер · ГБУЗ «МРЦРМБ» ЛНР\nДанные приложения хранятся локально на устройстве. '
                'Перед переносом на другой телефон создавайте резервную копию.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardSummary extends StatefulWidget {
  const _DashboardSummary();

  @override
  State<_DashboardSummary> createState() => _DashboardSummaryState();
}

class _DashboardSummaryState extends State<_DashboardSummary> {
  late Future<Map<String, int>> _summary;

  @override
  void initState() {
    super.initState();
    _summary = _loadSummary();
  }

  Future<Map<String, int>> _loadSummary() async {
    final db = await CartridgeDatabase.instance.database;
    // Create tables if necessary so the first app launch is safe.
    await db.execute("""CREATE TABLE IF NOT EXISTS service_requests (
      id INTEGER PRIMARY KEY AUTOINCREMENT, created_at TEXT NOT NULL DEFAULT '',
      updated_at TEXT NOT NULL DEFAULT '', department TEXT NOT NULL DEFAULT '',
      requester TEXT NOT NULL DEFAULT '', room TEXT NOT NULL DEFAULT '',
      category TEXT NOT NULL DEFAULT 'Другое', equipment TEXT NOT NULL DEFAULT '',
      inventory_number TEXT NOT NULL DEFAULT '', description TEXT NOT NULL DEFAULT '',
      priority TEXT NOT NULL DEFAULT 'Обычный', executor TEXT NOT NULL DEFAULT '',
      status TEXT NOT NULL DEFAULT 'Новая', resolution TEXT NOT NULL DEFAULT '')""");
    await db.execute("""CREATE TABLE IF NOT EXISTS it_equipment (
      id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL,
      category TEXT NOT NULL DEFAULT 'Другое', model TEXT NOT NULL DEFAULT '',
      inventory_number TEXT NOT NULL DEFAULT '', serial_number TEXT NOT NULL DEFAULT '',
      location TEXT NOT NULL DEFAULT '', status TEXT NOT NULL DEFAULT 'Исправно',
      fault_reason TEXT NOT NULL DEFAULT '', note TEXT NOT NULL DEFAULT '',
      updated_at TEXT NOT NULL DEFAULT '')""");
    await db.execute("""CREATE TABLE IF NOT EXISTS revision_employees (
      id INTEGER PRIMARY KEY AUTOINCREMENT, full_name TEXT NOT NULL,
      department TEXT NOT NULL DEFAULT '', position TEXT NOT NULL DEFAULT '',
      active INTEGER NOT NULL DEFAULT 1, created_at TEXT NOT NULL DEFAULT '')""");
    await db.execute("""CREATE TABLE IF NOT EXISTS revision_assets (
      id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL,
      category TEXT NOT NULL DEFAULT 'Другое', model TEXT NOT NULL DEFAULT '',
      inventory_number TEXT NOT NULL DEFAULT '', serial_number TEXT NOT NULL DEFAULT '',
      note TEXT NOT NULL DEFAULT '', employee_id INTEGER,
      status TEXT NOT NULL DEFAULT 'На руках', created_at TEXT NOT NULL DEFAULT '')""");
    await db.execute("""CREATE TABLE IF NOT EXISTS it_consumables (
      id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL,
      category TEXT NOT NULL DEFAULT 'Другое', quantity INTEGER NOT NULL DEFAULT 0,
      unit TEXT NOT NULL DEFAULT 'шт.', minimum INTEGER NOT NULL DEFAULT 0,
      location TEXT NOT NULL DEFAULT '', note TEXT NOT NULL DEFAULT '',
      updated_at TEXT NOT NULL DEFAULT '')""");

    Future<int> count(String sql, [List<Object?> args = const []]) async {
      final rows = await db.rawQuery(sql, args);
      return (rows.first['n'] as num?)?.toInt() ?? 0;
    }

    final values = await Future.wait<int>([
      count("SELECT COUNT(*) AS n FROM service_requests WHERE status IN ('Новая','В работе','Ожидает')"),
      count("SELECT COUNT(*) AS n FROM it_equipment WHERE status='Неисправно'"),
      count("SELECT COUNT(*) AS n FROM cartridges WHERE status='Готов к выдаче'"),
      count("SELECT COUNT(*) AS n FROM revision_assets WHERE status='На руках'"),
      count("SELECT COUNT(*) AS n FROM it_consumables WHERE quantity <= minimum"),
    ]);
    return {
      'requests': values[0],
      'faulty': values[1],
      'cartridges': values[2],
      'assets': values[3],
      'lowStock': values[4],
    };
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Сводка по работе', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        FutureBuilder<Map<String, int>>(
          future: _summary,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(18),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return Card(
                child: ListTile(
                  leading: const AppIcon(Icons.info_outline),
                  title: const Text('Сводка пока недоступна'),
                  subtitle: const Text('Попробуйте обновить данные.'),
                  trailing: IconButton(
                    tooltip: 'Повторить',
                    onPressed: () => setState(() => _summary = _loadSummary()),
                    icon: const AppIcon(Icons.refresh),
                  ),
                ),
              );
            }
            final data = snapshot.data!;
            return Column(
              children: [
                Row(children: [
                  Expanded(child: _SummaryTile(label: 'Активные заявки', value: data['requests']!, icon: Icons.assignment_outlined)),
                  const SizedBox(width: 8),
                  Expanded(child: _SummaryTile(label: 'Неисправная техника', value: data['faulty']!, icon: Icons.warning_amber_rounded)),
                ]),
                Row(children: [
                  Expanded(child: _SummaryTile(label: 'Готовые картриджи', value: data['cartridges']!, icon: Icons.print_outlined)),
                  const SizedBox(width: 8),
                  Expanded(child: _SummaryTile(label: 'Имущество на руках', value: data['assets']!, icon: Icons.devices_other)),
                ]),
                Row(children: [
                  Expanded(child: _SummaryTile(label: 'Низкий остаток', value: data['lowStock']!, icon: Icons.inventory_2_outlined)),
                  const SizedBox(width: 8),
                  const Expanded(child: SizedBox.shrink()),
                ]),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;

  const _SummaryTile({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
        child: Row(
          children: [
            AppIcon(icon, color: Theme.of(context).colorScheme.primary, size: 25),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$value', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                  Text(label, style: Theme.of(context).textTheme.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class PinUnlockPage extends StatefulWidget {
  final Future<bool> Function(String) onUnlock;
  final Future<bool> Function()? onBiometricUnlock;
  const PinUnlockPage({super.key, required this.onUnlock, this.onBiometricUnlock});
  @override
  State<PinUnlockPage> createState() => _PinUnlockPageState();
}
class _PinUnlockPageState extends State<PinUnlockPage> {
  final _controller = TextEditingController();
  bool _checking = false;
  String? _error;
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  Future<void> _unlock() async {
    if (_checking) return;
    setState(() { _checking = true; _error = null; });
    final valid = await widget.onUnlock(_controller.text);
    if (!mounted) return;
    setState(() { _checking = false; if (!valid) { _error = 'Неверный PIN-код'; _controller.clear(); } });
  }
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 340), child: Padding(padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        AppIcon(Icons.lock_rounded, size: 64, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 18),
        const Text('IT-Мастер заблокирован', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8), const Text('Введите PIN-код для продолжения'),
        const SizedBox(height: 20),
        TextField(controller: _controller, autofocus: true, obscureText: true, keyboardType: TextInputType.number,
          maxLength: 8, decoration: InputDecoration(labelText: 'PIN-код', errorText: _error, border: const OutlineInputBorder()),
          onSubmitted: (_) => _unlock()),
        if (widget.onBiometricUnlock != null) ...[
          SizedBox(width: double.infinity, child: OutlinedButton.icon(
            onPressed: _checking ? null : () async { setState(() => _checking = true); await widget.onBiometricUnlock!(); if (mounted) setState(() => _checking = false); },
            icon: const AppIcon(Icons.fingerprint),
            label: const Text('Войти по биометрии'),
          )),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: _checking ? null : _unlock,
          child: _checking ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Разблокировать'))),
      ])))));
}
