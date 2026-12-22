import 'package:flutter_test/flutter_test.dart';
import 'package:waqt_pora/models/alarm_item.dart';
import 'package:waqt_pora/services/bangla_utils.dart';
import 'package:waqt_pora/services/conflict_detector.dart';
import 'package:waqt_pora/services/prayer_calculator.dart';
import 'package:waqt_pora/services/storage_service.dart';
import 'package:waqt_pora/services/timetable_parser.dart';

void main() {
  group('BanglaUtils', () {
    test('converts Bangla and English digits accurately', () {
      expect(BanglaUtils.toEnglishDigits('০৫:৩০'), '05:30');
      expect(BanglaUtils.toBanglaDigits('12:45'), '১২:৪৫');
    });

    test('formats time in Bengali 12-hour format', () {
      expect(BanglaUtils.formatTimeBn(5 * 60 + 15), 'ভোর ৫:১৫');
      expect(BanglaUtils.formatTimeBn(13 * 60 + 5), 'দুপুর ১:০৫');
      expect(BanglaUtils.formatTimeBn(19 * 60 + 30), 'সন্ধ্যা ৭:৩০');
    });
  });

  group('TimetableParser', () {
    test('parses Bangla prayer timetable with Azan and Jamat times', () {
      const sample = '''
      ফজর ০৫:১০ ০৫:৩০
      যোহর ১২:১৫ ০১:১৫
      আসর ০৪:১০ ০৪:২৫
      মাগরিব ০৫:২৫ ০৫:৩০
      এশা ০৬:৪৫ ০৮:০০
      ''';
      final result = TimetableParser.parse(
        sample,
        preferredCategory: AlarmCategory.prayer,
      );

      expect(result.items.length, 5);
      final fajr = result.items.firstWhere((e) => e.prayerKey == 'fajr');
      expect(fajr.startMinutes, 5 * 60 + 10);
      expect(fajr.jamatMinutes, 5 * 60 + 30);

      final dhuhr = result.items.firstWhere((e) => e.prayerKey == 'dhuhr');
      expect(dhuhr.startMinutes, 12 * 60 + 15);
      expect(dhuhr.jamatMinutes, 13 * 60 + 15);

      final asr = result.items.firstWhere((e) => e.prayerKey == 'asr');
      expect(asr.startMinutes, 16 * 60 + 10);
      expect(asr.jamatMinutes, 16 * 60 + 25);
    });

    test('parses English OCR text with minor digit glitches', () {
      const sample = '''
      Fajr O5:12 AM
      Maghrib 5:28 PM
      ''';
      final result = TimetableParser.parse(sample);
      expect(result.items.length, 2);
      final fajr = result.items.firstWhere((e) => e.prayerKey == 'fajr');
      expect(fajr.startMinutes, 5 * 60 + 12);
      final maghrib = result.items.firstWhere((e) => e.prayerKey == 'maghrib');
      expect(maghrib.startMinutes, 17 * 60 + 28);
    });

    test('parses study routine lines with day heading and time ranges', () {
      const sample = '''
      রবিবার
      সকাল ০৭:০০ - ০৮:১৫ ইংরেজি
      মঙ্গল বিকাল ৪:০০ - ৫:১৫ পদার্থবিজ্ঞান
      ''';
      final result = TimetableParser.parse(
        sample,
        preferredCategory: AlarmCategory.study,
      );
      expect(result.items.length, 2);

      final english = result.items.firstWhere((e) => e.title.contains('ইংরেজি'));
      expect(english.daysOfWeek, [DateTime.sunday]);
      expect(english.startMinutes, 7 * 60);
      expect(english.endMinutes, 8 * 60 + 15);

      final physics =
          result.items.firstWhere((e) => e.title.contains('পদার্থবিজ্ঞান'));
      expect(physics.daysOfWeek, [DateTime.tuesday]);
      expect(physics.startMinutes, 16 * 60);
      expect(physics.endMinutes, 17 * 60 + 15);
    });
  });

  group('PrayerCalculator', () {
    test('generates ordered offline prayer times for Dhaka', () {
      final items = PrayerCalculator.generateForDate(
        DateTime(2026, 12, 22),
        const PrayerSettings(cityId: 'dhaka', hanafiAsr: true),
      );
      final byKey = {for (final i in items) i.prayerKey!: i};

      expect(byKey['fajr']!.startMinutes < byKey['sunrise']!.startMinutes, isTrue);
      expect(byKey['sunrise']!.startMinutes < byKey['dhuhr']!.startMinutes, isTrue);
      expect(byKey['dhuhr']!.startMinutes < byKey['asr']!.startMinutes, isTrue);
      expect(byKey['asr']!.startMinutes < byKey['maghrib']!.startMinutes, isTrue);
      expect(byKey['maghrib']!.startMinutes < byKey['isha']!.startMinutes, isTrue);
    });
  });

  group('ConflictDetector', () {
    test('detects overlap between study block and prayer window', () {
      const asr = AlarmItem(
        id: 'p_asr',
        title: 'আসর',
        category: AlarmCategory.prayer,
        prayerKey: 'asr',
        startMinutes: 16 * 60 + 15,
      );
      const physics = AlarmItem(
        id: 's_phy',
        title: 'পদার্থবিজ্ঞান',
        category: AlarmCategory.study,
        startMinutes: 16 * 60,
        endMinutes: 17 * 60,
      );

      final conflicts = ConflictDetector.findConflicts([asr, physics]);
      expect(conflicts.length, 1);
      expect(conflicts.first.prayerItem.id, 'p_asr');
      expect(conflicts.first.suggestedStartMinutes, 16 * 60 + 35);
    });
  });

  group('StorageService share codec', () {
    test('encodes and decodes compact JSON share payload', () {
      const items = [
        AlarmItem(
          id: '1',
          title: 'ফজর',
          category: AlarmCategory.prayer,
          prayerKey: 'fajr',
          startMinutes: 310,
          jamatMinutes: 330,
          mathChallenge: true,
        ),
        AlarmItem(
          id: '2',
          title: 'গণিত',
          category: AlarmCategory.study,
          startMinutes: 1170,
          endMinutes: 1260,
          daysOfWeek: [DateTime.sunday, DateTime.tuesday],
        ),
      ];

      final encoded = StorageService.encodeSharePayload(items);
      final decoded = StorageService.decodeSharePayload(encoded);
      expect(decoded.length, 2);
      expect(decoded.first.title, 'ফজর');
      expect(decoded.first.jamatMinutes, 330);
      expect(decoded.first.mathChallenge, isTrue);
      expect(decoded.last.title, 'গণিত');
      expect(decoded.last.daysOfWeek, [DateTime.sunday, DateTime.tuesday]);
    });
  });
}
