import 'package:material_ui/material_ui.dart';

import 'models/alarm_item.dart';
import 'screens/alarms_screen.dart';
import 'screens/routine_screen.dart';
import 'screens/scan_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/today_screen.dart';
import 'services/alarm_scheduler.dart';
import 'services/bangla_utils.dart';
import 'services/prayer_calculator.dart';
import 'services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const WaqtPoraApp());
}

class WaqtPoraApp extends StatefulWidget {
  const WaqtPoraApp({super.key, this.skipPlatformInit = false});

  /// Useful in widget tests so platform notification channels aren't invoked.
  final bool skipPlatformInit;

  @override
  State<WaqtPoraApp> createState() => _WaqtPoraAppState();
}

class _WaqtPoraAppState extends State<WaqtPoraApp> {
  final _storage = StorageService();
  bool _loaded = false;
  bool _darkMode = false;
  AlarmProfile _activeProfile = AlarmProfile.normal;
  PrayerSettings _prayerSettings = const PrayerSettings();
  List<AlarmItem> _items = [];
  Set<String> _completedTodayIds = {};

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final snapshot = await _storage.load();
    if (!widget.skipPlatformInit) {
      await AlarmScheduler.instance.initialize();
      await AlarmScheduler.instance.syncAlarms(snapshot.items);
    }
    if (!mounted) return;
    setState(() {
      _items = snapshot.items;
      _activeProfile = snapshot.activeProfile;
      _prayerSettings = snapshot.prayerSettings;
      _completedTodayIds = snapshot.completedTodayIds;
      _darkMode = snapshot.darkMode;
      _loaded = true;
    });
  }

  Future<void> _persistAndReschedule(List<AlarmItem> nextItems) async {
    setState(() => _items = nextItems);
    await _storage.saveItems(nextItems);
    if (!widget.skipPlatformInit) {
      await AlarmScheduler.instance.syncAlarms(nextItems);
    }
  }

  Future<void> _toggleEnabled(AlarmItem item, bool enabled) async {
    final next = _items
        .map((e) => e.id == item.id ? e.copyWith(isEnabled: enabled) : e)
        .toList();
    await _persistAndReschedule(next);
  }

  Future<void> _updateItem(AlarmItem updated) async {
    final next =
        _items.map((e) => e.id == updated.id ? updated : e).toList();
    await _persistAndReschedule(next);
  }

  Future<void> _addItem(AlarmItem item) async {
    await _persistAndReschedule([..._items, item]);
  }

  Future<void> _deleteItem(AlarmItem item) async {
    final next = _items.where((e) => e.id != item.id).toList();
    await _persistAndReschedule(next);
  }

  Future<void> _bulkPreset(String preset) async {
    final next = _items.map((item) {
      switch (preset) {
        case 'all':
          return item.copyWith(isEnabled: true);
        case 'prayer':
          return item.copyWith(isEnabled: item.category == AlarmCategory.prayer);
        case 'study':
          return item.copyWith(isEnabled: item.category == AlarmCategory.study);
        case 'none':
          return item.copyWith(isEnabled: false);
        default:
          return item;
      }
    }).toList();
    await _persistAndReschedule(next);
  }

  Future<void> _changeProfile(AlarmProfile profile) async {
    final next = _items.map((item) {
      final enabledInProfile = item.profiles.contains(profile.id);
      return item.copyWith(isEnabled: enabledInProfile);
    }).toList();
    setState(() => _activeProfile = profile);
    await _storage.saveProfile(profile);
    await _persistAndReschedule(next);
  }

  Future<void> _resolveConflict(ScheduleConflict conflict) async {
    final study = conflict.studyItem;
    final dur = study.durationMinutes;
    final newStart = conflict.suggestedStartMinutes;
    final newEnd = (newStart + dur) % 1440;
    await _updateItem(
      study.copyWith(startMinutes: newStart, endMinutes: newEnd),
    );
  }

  Future<void> _toggleCompleted(String id) async {
    final next = {..._completedTodayIds};
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    setState(() => _completedTodayIds = next);
    await _storage.saveTracker(next);
  }

  Future<void> _importAlarms(List<AlarmItem> incoming) async {
    // Replace matching prayerKey entries cleanly; append study routines.
    final incomingPrayerKeys = incoming
        .where((i) => i.category == AlarmCategory.prayer && i.prayerKey != null)
        .map((i) => i.prayerKey!)
        .toSet();

    final kept = _items.where((existing) {
      if (existing.category == AlarmCategory.prayer &&
          existing.prayerKey != null &&
          incomingPrayerKeys.contains(existing.prayerKey)) {
        return false;
      }
      return true;
    }).toList();

    await _persistAndReschedule([...kept, ...incoming]);
  }

  Future<void> _updatePrayerSettings(PrayerSettings settings) async {
    setState(() => _prayerSettings = settings);
    await _storage.savePrayerSettings(settings);
  }

  Future<void> _recalculatePrayers() async {
    final merged = PrayerCalculator.mergeWithExisting(
      _items,
      DateTime.now(),
      _prayerSettings,
    );
    await _persistAndReschedule(merged);
  }

  Future<void> _toggleDarkMode(bool value) async {
    setState(() => _darkMode = value);
    await _storage.saveDarkMode(value);
  }

  Future<void> _resetDemo() async {
    final fresh = StorageService.defaultStarterItems(_prayerSettings);
    await _persistAndReschedule(fresh);
  }

  @override
  Widget build(BuildContext context) {
    final lightScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF0F766E),
      brightness: Brightness.light,
      surface: const Color(0xFFF6F8F7),
    );
    final darkScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF14B8A6),
      brightness: Brightness.dark,
      surface: const Color(0xFF0D1715),
    );

    return MaterialApp(
      title: 'ওয়াক্ত ও পড়া',
      debugShowCheckedModeBanner: false,
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        colorScheme: lightScheme,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF6F8F7),
      ),
      darkTheme: ThemeData(
        colorScheme: darkScheme,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF0D1715),
      ),
      home: _loaded
          ? _HomeShell(
              items: _items,
              activeProfile: _activeProfile,
              prayerSettings: _prayerSettings,
              completedTodayIds: _completedTodayIds,
              darkMode: _darkMode,
              onToggleCompleted: _toggleCompleted,
              onToggleEnabled: _toggleEnabled,
              onUpdateItem: _updateItem,
              onDeleteItem: _deleteItem,
              onAddItem: _addItem,
              onBulkPreset: _bulkPreset,
              onChangeProfile: _changeProfile,
              onResolveConflict: _resolveConflict,
              onImportAlarms: _importAlarms,
              onUpdatePrayerSettings: _updatePrayerSettings,
              onRecalculatePrayers: _recalculatePrayers,
              onToggleDarkMode: _toggleDarkMode,
              onResetDemo: _resetDemo,
            )
          : const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
    );
  }
}

class _HomeShell extends StatefulWidget {
  const _HomeShell({
    required this.items,
    required this.activeProfile,
    required this.prayerSettings,
    required this.completedTodayIds,
    required this.darkMode,
    required this.onToggleCompleted,
    required this.onToggleEnabled,
    required this.onUpdateItem,
    required this.onDeleteItem,
    required this.onAddItem,
    required this.onBulkPreset,
    required this.onChangeProfile,
    required this.onResolveConflict,
    required this.onImportAlarms,
    required this.onUpdatePrayerSettings,
    required this.onRecalculatePrayers,
    required this.onToggleDarkMode,
    required this.onResetDemo,
  });

  final List<AlarmItem> items;
  final AlarmProfile activeProfile;
  final PrayerSettings prayerSettings;
  final Set<String> completedTodayIds;
  final bool darkMode;
  final ValueChanged<String> onToggleCompleted;
  final void Function(AlarmItem item, bool enabled) onToggleEnabled;
  final ValueChanged<AlarmItem> onUpdateItem;
  final ValueChanged<AlarmItem> onDeleteItem;
  final ValueChanged<AlarmItem> onAddItem;
  final ValueChanged<String> onBulkPreset;
  final ValueChanged<AlarmProfile> onChangeProfile;
  final ValueChanged<ScheduleConflict> onResolveConflict;
  final ValueChanged<List<AlarmItem>> onImportAlarms;
  final ValueChanged<PrayerSettings> onUpdatePrayerSettings;
  final VoidCallback onRecalculatePrayers;
  final ValueChanged<bool> onToggleDarkMode;
  final VoidCallback onResetDemo;

  @override
  State<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<_HomeShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final titles = [
      'ওয়াক্ত ও পড়া',
      'ছবি স্ক্যান (অফলাইন)',
      'আমার এলার্মসমূহ',
      'পড়ার রুটিন',
      'সেটিংস ও শেয়ার',
    ];

    final screens = [
      TodayScreen(
        items: widget.items,
        activeProfile: widget.activeProfile,
        completedTodayIds: widget.completedTodayIds,
        onToggleCompleted: widget.onToggleCompleted,
        onToggleEnabled: widget.onToggleEnabled,
        onChangeProfile: widget.onChangeProfile,
        onResolveConflict: (conflict) {
          widget.onResolveConflict(conflict);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '“${conflict.studyItem.title}” সরিয়ে ${BanglaUtils.formatTimeBn(conflict.suggestedStartMinutes)}-এ রাখা হয়েছে।',
              ),
            ),
          );
        },
        onOpenScan: () => setState(() => _tabIndex = 1),
      ),
      ScanScreen(
        prayerSettings: widget.prayerSettings,
        onImportAlarms: (imported) {
          widget.onImportAlarms(imported);
          setState(() => _tabIndex = 2);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${BanglaUtils.toBanglaDigits(imported.length)}টি এলার্ম সফলভাবে সেভ ও শিডিউল হয়েছে!',
              ),
            ),
          );
        },
      ),
      AlarmsScreen(
        items: widget.items,
        onToggleEnabled: widget.onToggleEnabled,
        onUpdateItem: widget.onUpdateItem,
        onDeleteItem: widget.onDeleteItem,
        onAddItem: widget.onAddItem,
        onBulkPreset: widget.onBulkPreset,
      ),
      RoutineScreen(
        items: widget.items,
        onToggleEnabled: widget.onToggleEnabled,
        onUpdateItem: widget.onUpdateItem,
        onAddItem: widget.onAddItem,
        onResolveConflict: (conflict) {
          widget.onResolveConflict(conflict);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '“${conflict.studyItem.title}” নামাজের পর ${BanglaUtils.formatTimeBn(conflict.suggestedStartMinutes)}-এ সরানো হয়েছে।',
              ),
            ),
          );
        },
      ),
      SettingsScreen(
        items: widget.items,
        prayerSettings: widget.prayerSettings,
        darkMode: widget.darkMode,
        onUpdatePrayerSettings: widget.onUpdatePrayerSettings,
        onToggleDarkMode: widget.onToggleDarkMode,
        onRecalculatePrayers: () {
          widget.onRecalculatePrayers();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('অফলাইন নামাজের সময় আপডেট হয়েছে।'),
            ),
          );
        },
        onResetDemo: () {
          widget.onResetDemo();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('নমুনা রুটিন রিসেট করা হয়েছে।')),
          );
        },
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          titles[_tabIndex],
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _tabIndex,
          children: screens,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today_rounded),
            label: 'আজ',
          ),
          NavigationDestination(
            icon: Icon(Icons.document_scanner_outlined),
            selectedIcon: Icon(Icons.document_scanner_rounded),
            label: 'স্ক্যান',
          ),
          NavigationDestination(
            icon: Icon(Icons.alarm_outlined),
            selectedIcon: Icon(Icons.alarm_rounded),
            label: 'এলার্ম',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'রুটিন',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'সেটিংস',
          ),
        ],
      ),
    );
  }
}
