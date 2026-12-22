import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/alarm_item.dart';
import 'prayer_calculator.dart';

class AppSnapshot {
  const AppSnapshot({
    required this.items,
    required this.activeProfile,
    required this.prayerSettings,
    required this.completedTodayIds,
    required this.darkMode,
  });

  final List<AlarmItem> items;
  final AlarmProfile activeProfile;
  final PrayerSettings prayerSettings;
  final Set<String> completedTodayIds;
  final bool darkMode;
}

/// 100% local, offline persistence using SharedPreferences (no cloud or login).
class StorageService {
  static const String _itemsKey = 'wp_items_v1';
  static const String _profileKey = 'wp_active_profile_v1';
  static const String _settingsKey = 'wp_prayer_settings_v1';
  static const String _trackerKey = 'wp_tracker_v1';
  static const String _trackerDateKey = 'wp_tracker_date_v1';
  static const String _darkModeKey = 'wp_dark_mode_v1';

  Future<AppSnapshot> load() async {
    final prefs = await SharedPreferences.getInstance();
    final settingsRaw = prefs.getString(_settingsKey);
    final prayerSettings = settingsRaw != null
        ? PrayerSettings.fromJson(jsonDecode(settingsRaw) as Map<String, dynamic>)
        : const PrayerSettings();

    final itemsRaw = prefs.getString(_itemsKey);
    List<AlarmItem> items;
    if (itemsRaw != null) {
      final decoded = jsonDecode(itemsRaw) as List;
      items = decoded
          .map((e) => AlarmItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      items = defaultStarterItems(prayerSettings);
    }

    final activeProfile = AlarmProfile.fromId(prefs.getString(_profileKey));

    final todayKey = _todayKey();
    final savedDate = prefs.getString(_trackerDateKey);
    final completed = savedDate == todayKey
        ? (prefs.getStringList(_trackerKey)?.toSet() ?? <String>{})
        : <String>{};

    final darkMode = prefs.getBool(_darkModeKey) ?? false;

    return AppSnapshot(
      items: items,
      activeProfile: activeProfile,
      prayerSettings: prayerSettings,
      completedTodayIds: completed,
      darkMode: darkMode,
    );
  }

  Future<void> saveItems(List<AlarmItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await prefs.setString(_itemsKey, encoded);
  }

  Future<void> saveProfile(AlarmProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, profile.id);
  }

  Future<void> savePrayerSettings(PrayerSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  Future<void> saveTracker(Set<String> completedIds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_trackerDateKey, _todayKey());
    await prefs.setStringList(_trackerKey, completedIds.toList());
  }

  Future<void> saveDarkMode(bool darkMode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkModeKey, darkMode);
  }

  /// Compact JSON payload suitable for QR codes or text sharing.
  static String encodeSharePayload(List<AlarmItem> items) {
    return jsonEncode({
      'app': 'waqt_pora',
      'v': 1,
      'items': items.map((e) => e.toCompactJson()).toList(),
    });
  }

  /// Decodes either compact QR share JSON or full backup JSON.
  static List<AlarmItem> decodeSharePayload(String raw) {
    final decoded = jsonDecode(raw.trim());
    if (decoded is Map<String, dynamic> && decoded['items'] is List) {
      final list = decoded['items'] as List;
      return [
        for (var i = 0; i < list.length; i++)
          if (list[i] is Map<String, dynamic>)
            (list[i] as Map<String, dynamic>).containsKey('t')
                ? AlarmItem.fromCompactJson(list[i] as Map<String, dynamic>, i)
                : AlarmItem.fromJson(list[i] as Map<String, dynamic>),
      ];
    }
    if (decoded is List) {
      return [
        for (var i = 0; i < decoded.length; i++)
          if (decoded[i] is Map<String, dynamic>)
            AlarmItem.fromJson(decoded[i] as Map<String, dynamic>),
      ];
    }
    throw const FormatException('অবৈধ রুটিন JSON ফরম্যাট।');
  }

  static List<AlarmItem> defaultStarterItems(PrayerSettings settings) {
    final prayers = PrayerCalculator.generateForDate(DateTime.now(), settings);
    final studies = <AlarmItem>[
      const AlarmItem(
        id: 'study_math',
        title: 'গণিত',
        category: AlarmCategory.study,
        startMinutes: 19 * 60 + 30,
        endMinutes: 21 * 60,
        daysOfWeek: [
          DateTime.saturday,
          DateTime.sunday,
          DateTime.monday,
          DateTime.tuesday,
          DateTime.wednesday,
          DateTime.thursday,
        ],
        preAlarmMinutes: 10,
        note: 'অধ্যায়ভিত্তিক অনুশীলন',
        profiles: ['normal', 'exam'],
      ),
      const AlarmItem(
        id: 'study_english',
        title: 'ইংরেজি',
        category: AlarmCategory.study,
        startMinutes: 7 * 60,
        endMinutes: 8 * 60,
        daysOfWeek: [
          DateTime.sunday,
          DateTime.tuesday,
          DateTime.thursday,
        ],
        preAlarmMinutes: 10,
        note: 'ভোকাবুলারি ও রাইটিং',
        profiles: ['normal', 'exam', 'ramadan'],
      ),
      const AlarmItem(
        id: 'study_physics',
        title: 'পদার্থবিজ্ঞান',
        category: AlarmCategory.study,
        startMinutes: 16 * 60,
        endMinutes: 17 * 60 + 15,
        daysOfWeek: [
          DateTime.saturday,
          DateTime.monday,
          DateTime.wednesday,
        ],
        preAlarmMinutes: 10,
        note: 'ম্যাথ ও সূত্র রিভিশন',
        profiles: ['normal', 'exam'],
      ),
      const AlarmItem(
        id: 'study_revision',
        title: 'সাপ্তাহিক রিভিশন',
        category: AlarmCategory.study,
        startMinutes: 10 * 60,
        endMinutes: 11 * 60 + 30,
        daysOfWeek: [DateTime.friday],
        preAlarmMinutes: 10,
        note: 'শুক্রবারের হালকা রিভিশন',
        profiles: ['friday', 'exam'],
      ),
    ];
    return [...prayers, ...studies];
  }

  static String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }
}
