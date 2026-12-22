import 'package:adhan/adhan.dart';

import '../models/alarm_item.dart';

class BdCity {
  const BdCity({
    required this.id,
    required this.nameBn,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final String nameBn;
  final double latitude;
  final double longitude;
}

/// 100% offline astronomical prayer time generator using the open-source
/// `adhan` package with Karachi (Islamic Foundation BD-compatible) angles.
class PrayerCalculator {
  static const List<BdCity> cities = [
    BdCity(id: 'dhaka', nameBn: 'ঢাকা', latitude: 23.8103, longitude: 90.4125),
    BdCity(id: 'chattogram', nameBn: 'চট্টগ্রাম', latitude: 22.3569, longitude: 91.7832),
    BdCity(id: 'rajshahi', nameBn: 'রাজশাহী', latitude: 24.3745, longitude: 88.6042),
    BdCity(id: 'khulna', nameBn: 'খুলনা', latitude: 22.8456, longitude: 89.5403),
    BdCity(id: 'sylhet', nameBn: 'সিলেট', latitude: 24.8949, longitude: 91.8687),
    BdCity(id: 'barishal', nameBn: 'বরিশাল', latitude: 22.7010, longitude: 90.3535),
    BdCity(id: 'rangpur', nameBn: 'রংপুর', latitude: 25.7439, longitude: 89.2752),
    BdCity(id: 'mymensingh', nameBn: 'ময়মনসিংহ', latitude: 24.7471, longitude: 90.4203),
    BdCity(id: 'cumilla', nameBn: 'কুমিল্লা', latitude: 23.4607, longitude: 91.1809),
    BdCity(id: 'bogura', nameBn: 'বগুড়া', latitude: 24.8465, longitude: 89.3773),
    BdCity(id: 'cox', nameBn: 'কক্সবাজার', latitude: 21.4272, longitude: 92.0058),
    BdCity(id: 'noakhali', nameBn: 'নোয়াখালী', latitude: 22.8696, longitude: 91.0994),
  ];

  static BdCity cityById(String id) {
    return cities.firstWhere(
      (c) => c.id == id,
      orElse: () => cities.first,
    );
  }

  /// Generates daily prayer alarms for [date] completely offline.
  static List<AlarmItem> generateForDate(
    DateTime date,
    PrayerSettings settings,
  ) {
    final city = cityById(settings.cityId);
    final coordinates = Coordinates(city.latitude, city.longitude);
    final params = CalculationMethod.karachi.getParameters();
    params.madhab = settings.hanafiAsr ? Madhab.hanafi : Madhab.shafi;

    final dateComponents = DateComponents(date.year, date.month, date.day);
    final times = PrayerTimes(coordinates, dateComponents, params);

    int minutesWithOffset(DateTime dt, String key) {
      // `adhan` returns UTC/local DateTime matching host timezone. Convert to
      // Bangladesh Standard Time (UTC+6) so calculations stay accurate even if
      // the device runs in a different test timezone.
      final bdTime = dt.toUtc().add(const Duration(hours: 6));
      final offset = settings.prayerMinuteOffsets[key] ?? 0;
      return ((bdTime.hour * 60 + bdTime.minute) + offset) % 1440;
    }

    final defaultTarget = settings.useJamatByDefault
        ? PrayerAlarmTarget.jamat
        : PrayerAlarmTarget.azan;

    final fajr = minutesWithOffset(times.fajr, 'fajr');
    final sunrise = minutesWithOffset(times.sunrise, 'sunrise');
    final dhuhr = minutesWithOffset(times.dhuhr, 'dhuhr');
    final asr = minutesWithOffset(times.asr, 'asr');
    final maghrib = minutesWithOffset(times.maghrib, 'maghrib');
    final isha = minutesWithOffset(times.isha, 'isha');
    final jamatGap = settings.defaultJamatOffset;

    return [
      AlarmItem(
        id: 'prayer_fajr',
        title: 'ফজর',
        category: AlarmCategory.prayer,
        prayerKey: 'fajr',
        startMinutes: fajr,
        jamatMinutes: (fajr + jamatGap + 5) % 1440,
        preAlarmMinutes: 10,
        alarmTarget: defaultTarget,
        mathChallenge: true,
        note: '${city.nameBn} • অফলাইন গণনা',
      ),
      AlarmItem(
        id: 'prayer_sunrise',
        title: 'সূর্যোদয়',
        category: AlarmCategory.prayer,
        prayerKey: 'sunrise',
        startMinutes: sunrise,
        isEnabled: false,
        preAlarmMinutes: 0,
        note: 'ইশরাকের সময় শুরু হয় এর ~১৫ মিনিট পর',
        profiles: const ['ramadan', 'normal'],
      ),
      AlarmItem(
        id: 'prayer_dhuhr',
        title: 'যোহর',
        category: AlarmCategory.prayer,
        prayerKey: 'dhuhr',
        startMinutes: dhuhr,
        jamatMinutes: (dhuhr + jamatGap) % 1440,
        daysOfWeek: const [
          DateTime.saturday,
          DateTime.sunday,
          DateTime.monday,
          DateTime.tuesday,
          DateTime.wednesday,
          DateTime.thursday,
        ],
        preAlarmMinutes: 10,
        alarmTarget: defaultTarget,
        note: '${city.nameBn} • অফলাইন গণনা',
      ),
      AlarmItem(
        id: 'prayer_jummah',
        title: 'জুমআ',
        category: AlarmCategory.prayer,
        prayerKey: 'jummah',
        startMinutes: dhuhr,
        jamatMinutes: (dhuhr + 45) % 1440,
        daysOfWeek: const [DateTime.friday],
        preAlarmMinutes: 20,
        alarmTarget: defaultTarget,
        note: 'শুক্রবার জুমআর বিশেষ প্রস্তুতি',
        profiles: const ['normal', 'friday', 'exam', 'ramadan'],
      ),
      AlarmItem(
        id: 'prayer_asr',
        title: 'আসর',
        category: AlarmCategory.prayer,
        prayerKey: 'asr',
        startMinutes: asr,
        jamatMinutes: (asr + jamatGap) % 1440,
        preAlarmMinutes: 10,
        alarmTarget: defaultTarget,
        note: settings.hanafiAsr ? 'হানাফি মাজহাব' : 'শাফি মাজহাব',
      ),
      AlarmItem(
        id: 'prayer_maghrib',
        title: 'মাগরিব',
        category: AlarmCategory.prayer,
        prayerKey: 'maghrib',
        startMinutes: maghrib,
        jamatMinutes: (maghrib + 5) % 1440,
        preAlarmMinutes: 5,
        alarmTarget: defaultTarget,
        note: '${city.nameBn} • অফলাইন গণনা',
      ),
      AlarmItem(
        id: 'prayer_isha',
        title: 'এশা',
        category: AlarmCategory.prayer,
        prayerKey: 'isha',
        startMinutes: isha,
        jamatMinutes: (isha + jamatGap) % 1440,
        preAlarmMinutes: 10,
        alarmTarget: defaultTarget,
        note: '${city.nameBn} • অফলাইন গণনা',
      ),
    ];
  }

  /// Refreshes existing prayer items' calculated times while preserving user toggles.
  static List<AlarmItem> mergeWithExisting(
    List<AlarmItem> existing,
    DateTime date,
    PrayerSettings settings,
  ) {
    final generated = generateForDate(date, settings);
    final byKey = {
      for (final item in generated)
        if (item.prayerKey != null) item.prayerKey!: item,
    };

    final updated = <AlarmItem>[];
    final seenKeys = <String>{};

    for (final item in existing) {
      if (item.category == AlarmCategory.prayer &&
          item.prayerKey != null &&
          byKey.containsKey(item.prayerKey)) {
        final fresh = byKey[item.prayerKey]!;
        seenKeys.add(item.prayerKey!);
        updated.add(
          item.copyWith(
            startMinutes: fresh.startMinutes,
            jamatMinutes: fresh.jamatMinutes,
            note: fresh.note,
          ),
        );
      } else {
        updated.add(item);
      }
    }

    for (final fresh in generated) {
      if (fresh.prayerKey != null && !seenKeys.contains(fresh.prayerKey)) {
        updated.add(fresh);
      }
    }
    return updated;
  }
}
