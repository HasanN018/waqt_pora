import '../services/bangla_utils.dart';

enum AlarmCategory { prayer, study }

enum PrayerAlarmTarget { azan, jamat }

enum AlarmProfile {
  normal('normal', 'সাধারণ দিন', 'দৈনিক নামাজ ও নিয়মিত পড়ার রুটিন'),
  exam('exam', 'পরীক্ষা মোড', 'পড়াশোনায় বাড়তি ফোকাস ও জরুরি ওয়াক্ত'),
  friday('friday', 'শুক্রবার মোড', 'জুমআ ও সাপ্তাহিক হালকা রিভিশন'),
  ramadan('ramadan', 'রমজান মোড', 'সেহরি, ইফতার ও তারাবিহসহ সময়সূচি');

  const AlarmProfile(this.id, this.titleBn, this.subtitleBn);

  final String id;
  final String titleBn;
  final String subtitleBn;

  static AlarmProfile fromId(String? id) {
    return AlarmProfile.values.firstWhere(
      (p) => p.id == id,
      orElse: () => AlarmProfile.normal,
    );
  }
}

/// Represents a single prayer or study alarm item.
class AlarmItem {
  const AlarmItem({
    required this.id,
    required this.title,
    required this.category,
    required this.startMinutes,
    this.endMinutes,
    this.jamatMinutes,
    this.prayerKey,
    this.daysOfWeek = const [1, 2, 3, 4, 5, 6, 7],
    this.isEnabled = true,
    this.preAlarmMinutes = 10,
    this.alarmTarget = PrayerAlarmTarget.azan,
    this.mathChallenge = false,
    this.note = '',
    this.profiles = const ['normal', 'exam', 'friday', 'ramadan'],
  });

  final String id;
  final String title;
  final AlarmCategory category;

  /// Minutes from midnight (0..1439) for Azan / Study start.
  final int startMinutes;

  /// Optional end time in minutes from midnight (primarily for study sessions).
  final int? endMinutes;

  /// Optional Jamat time in minutes from midnight (primarily for prayers).
  final int? jamatMinutes;

  /// Canonical key for prayers (e.g., fajr, dhuhr, asr, maghrib, isha, jummah, sehri, iftar).
  final String? prayerKey;

  /// ISO weekday numbers (1 = Monday .. 7 = Sunday).
  final List<int> daysOfWeek;

  final bool isEnabled;

  /// Optional reminder minutes before the main alarm (0 disables pre-alarm).
  final int preAlarmMinutes;

  /// For prayer items: trigger on Azan/Start or Jamat.
  final PrayerAlarmTarget alarmTarget;

  /// Require solving a simple math challenge to dismiss (great for Fajr!).
  final bool mathChallenge;

  final String note;

  /// Profile IDs where this alarm should stay active when switching modes.
  final List<String> profiles;

  /// Effective alarm trigger time in minutes from midnight.
  int get triggerMinutes {
    if (category == AlarmCategory.prayer &&
        alarmTarget == PrayerAlarmTarget.jamat &&
        jamatMinutes != null) {
      return jamatMinutes!;
    }
    return startMinutes;
  }

  /// Duration in minutes for study sessions or prayer window estimate.
  int get durationMinutes {
    if (endMinutes != null && endMinutes! > startMinutes) {
      return endMinutes! - startMinutes;
    }
    return category == AlarmCategory.study ? 60 : 25;
  }

  bool isScheduledOn(int weekday) =>
      daysOfWeek.isEmpty || daysOfWeek.contains(weekday);

  String get timeRangeLabelBn {
    if (category == AlarmCategory.prayer) {
      final base = BanglaUtils.formatTimeBn(startMinutes);
      if (jamatMinutes != null && jamatMinutes != startMinutes) {
        return '$base • জামাত ${BanglaUtils.formatTimeBn(jamatMinutes!, includePeriod: false)}';
      }
      return base;
    }
    if (endMinutes != null) {
      return '${BanglaUtils.formatTimeBn(startMinutes)} – ${BanglaUtils.formatTimeBn(endMinutes!, includePeriod: false)}';
    }
    return BanglaUtils.formatTimeBn(startMinutes);
  }

  AlarmItem copyWith({
    String? id,
    String? title,
    AlarmCategory? category,
    int? startMinutes,
    int? endMinutes,
    bool clearEndMinutes = false,
    int? jamatMinutes,
    bool clearJamatMinutes = false,
    String? prayerKey,
    List<int>? daysOfWeek,
    bool? isEnabled,
    int? preAlarmMinutes,
    PrayerAlarmTarget? alarmTarget,
    bool? mathChallenge,
    String? note,
    List<String>? profiles,
  }) {
    return AlarmItem(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: clearEndMinutes ? null : (endMinutes ?? this.endMinutes),
      jamatMinutes: clearJamatMinutes ? null : (jamatMinutes ?? this.jamatMinutes),
      prayerKey: prayerKey ?? this.prayerKey,
      daysOfWeek: daysOfWeek ?? this.daysOfWeek,
      isEnabled: isEnabled ?? this.isEnabled,
      preAlarmMinutes: preAlarmMinutes ?? this.preAlarmMinutes,
      alarmTarget: alarmTarget ?? this.alarmTarget,
      mathChallenge: mathChallenge ?? this.mathChallenge,
      note: note ?? this.note,
      profiles: profiles ?? this.profiles,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category.name,
      'startMinutes': startMinutes,
      'endMinutes': endMinutes,
      'jamatMinutes': jamatMinutes,
      'prayerKey': prayerKey,
      'daysOfWeek': daysOfWeek,
      'isEnabled': isEnabled,
      'preAlarmMinutes': preAlarmMinutes,
      'alarmTarget': alarmTarget.name,
      'mathChallenge': mathChallenge,
      'note': note,
      'profiles': profiles,
    };
  }

  factory AlarmItem.fromJson(Map<String, dynamic> json) {
    final categoryName = json['category']?.toString() ?? 'study';
    final targetName = json['alarmTarget']?.toString() ?? 'azan';
    final rawDays = (json['daysOfWeek'] as List?)
            ?.map((e) => (e as num).toInt())
            .where((d) => d >= 1 && d <= 7)
            .toList() ??
        const [1, 2, 3, 4, 5, 6, 7];
    final rawProfiles = (json['profiles'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        const ['normal', 'exam', 'friday', 'ramadan'];

    return AlarmItem(
      id: json['id']?.toString() ??
          'item_${DateTime.now().microsecondsSinceEpoch}',
      title: json['title']?.toString() ?? 'নতুন এলার্ম',
      category: categoryName == 'prayer'
          ? AlarmCategory.prayer
          : AlarmCategory.study,
      startMinutes: ((json['startMinutes'] as num?)?.toInt() ?? 360) % 1440,
      endMinutes: (json['endMinutes'] as num?)?.toInt(),
      jamatMinutes: (json['jamatMinutes'] as num?)?.toInt(),
      prayerKey: json['prayerKey']?.toString(),
      daysOfWeek: rawDays.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : rawDays,
      isEnabled: json['isEnabled'] as bool? ?? true,
      preAlarmMinutes: (json['preAlarmMinutes'] as num?)?.toInt() ?? 10,
      alarmTarget: targetName == 'jamat'
          ? PrayerAlarmTarget.jamat
          : PrayerAlarmTarget.azan,
      mathChallenge: json['mathChallenge'] as bool? ?? false,
      note: json['note']?.toString() ?? '',
      profiles: rawProfiles,
    );
  }

  /// Compact JSON for QR sharing (keeps payload small and QR-scannable).
  Map<String, dynamic> toCompactJson() {
    return {
      't': title,
      'c': category == AlarmCategory.prayer ? 'p' : 's',
      'm': startMinutes,
      if (endMinutes != null) 'e': endMinutes,
      if (jamatMinutes != null) 'j': jamatMinutes,
      if (prayerKey != null) 'k': prayerKey,
      if (daysOfWeek.length < 7) 'd': daysOfWeek,
      if (!isEnabled) 'on': 0,
      if (preAlarmMinutes != 10) 'pre': preAlarmMinutes,
      if (mathChallenge) 'mc': 1,
    };
  }

  factory AlarmItem.fromCompactJson(Map<String, dynamic> json, int index) {
    final isPrayer = json['c'] == 'p';
    final rawDays = (json['d'] as List?)
            ?.map((e) => (e as num).toInt())
            .where((d) => d >= 1 && d <= 7)
            .toList() ??
        const [1, 2, 3, 4, 5, 6, 7];
    return AlarmItem(
      id: 'imp_${DateTime.now().millisecondsSinceEpoch}_$index',
      title: json['t']?.toString() ?? 'ইমপোর্ট করা এলার্ম',
      category: isPrayer ? AlarmCategory.prayer : AlarmCategory.study,
      startMinutes: ((json['m'] as num?)?.toInt() ?? 360) % 1440,
      endMinutes: (json['e'] as num?)?.toInt(),
      jamatMinutes: (json['j'] as num?)?.toInt(),
      prayerKey: json['k']?.toString(),
      daysOfWeek: rawDays,
      isEnabled: json['on'] != 0,
      preAlarmMinutes: (json['pre'] as num?)?.toInt() ?? 10,
      mathChallenge: json['mc'] == 1,
    );
  }
}

/// Represents a detected overlap between a study session and a prayer window.
class ScheduleConflict {
  const ScheduleConflict({
    required this.studyItem,
    required this.prayerItem,
    required this.suggestedStartMinutes,
    required this.sharedDays,
  });

  final AlarmItem studyItem;
  final AlarmItem prayerItem;
  final int suggestedStartMinutes;
  final List<int> sharedDays;

  String get messageBn {
    final daysText = BanglaUtils.formatDaysSummaryBn(sharedDays);
    return '“${studyItem.title}” (${BanglaUtils.formatTimeBn(studyItem.startMinutes)}) '
        '“${prayerItem.title}”-এর (${BanglaUtils.formatTimeBn(prayerItem.triggerMinutes)}) '
        'সাথে মিলে যাচ্ছে ($daysText)।';
  }
}

/// Saved offline prayer calculation settings.
class PrayerSettings {
  const PrayerSettings({
    this.cityId = 'dhaka',
    this.hanafiAsr = true,
    this.useJamatByDefault = false,
    this.defaultJamatOffset = 15,
    this.prayerMinuteOffsets = const {},
  });

  final String cityId;
  final bool hanafiAsr;
  final bool useJamatByDefault;
  final int defaultJamatOffset;
  final Map<String, int> prayerMinuteOffsets;

  PrayerSettings copyWith({
    String? cityId,
    bool? hanafiAsr,
    bool? useJamatByDefault,
    int? defaultJamatOffset,
    Map<String, int>? prayerMinuteOffsets,
  }) {
    return PrayerSettings(
      cityId: cityId ?? this.cityId,
      hanafiAsr: hanafiAsr ?? this.hanafiAsr,
      useJamatByDefault: useJamatByDefault ?? this.useJamatByDefault,
      defaultJamatOffset: defaultJamatOffset ?? this.defaultJamatOffset,
      prayerMinuteOffsets: prayerMinuteOffsets ?? this.prayerMinuteOffsets,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'cityId': cityId,
      'hanafiAsr': hanafiAsr,
      'useJamatByDefault': useJamatByDefault,
      'defaultJamatOffset': defaultJamatOffset,
      'prayerMinuteOffsets': prayerMinuteOffsets,
    };
  }

  factory PrayerSettings.fromJson(Map<String, dynamic> json) {
    final rawOffsets = (json['prayerMinuteOffsets'] as Map?)?.map(
          (key, value) => MapEntry(key.toString(), (value as num).toInt()),
        ) ??
        const <String, int>{};
    return PrayerSettings(
      cityId: json['cityId']?.toString() ?? 'dhaka',
      hanafiAsr: json['hanafiAsr'] as bool? ?? true,
      useJamatByDefault: json['useJamatByDefault'] as bool? ?? false,
      defaultJamatOffset: (json['defaultJamatOffset'] as num?)?.toInt() ?? 15,
      prayerMinuteOffsets: rawOffsets,
    );
  }
}
