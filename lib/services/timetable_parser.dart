import '../models/alarm_item.dart';
import 'bangla_utils.dart';

/// Result of parsing raw OCR or pasted text into structured alarms.
class ParsedTimetableResult {
  const ParsedTimetableResult({
    required this.items,
    required this.rawText,
    required this.unmatchedLines,
  });

  final List<AlarmItem> items;
  final String rawText;
  final List<String> unmatchedLines;
}

class _PrayerSpec {
  const _PrayerSpec({
    required this.key,
    required this.titleBn,
    required this.keywords,
    required this.defaultPm,
    required this.isMidday,
    required this.mathDefault,
    required this.defaultJamatOffset,
  });

  final String key;
  final String titleBn;
  final List<String> keywords;
  final bool defaultPm;
  final bool isMidday;
  final bool mathDefault;
  final int defaultJamatOffset;
}

/// 100% offline, zero-API rule-based parser for Bangla & English prayer
/// timetables and study routines extracted via Tesseract OCR or user paste.
class TimetableParser {
  static const List<_PrayerSpec> _prayerSpecs = [
    _PrayerSpec(
      key: 'sehri',
      titleBn: 'সেহরি শেষ',
      keywords: ['সেহরি', 'সাহরি', 'সাহরী', 'সেহরী', 'sehri', 'suhur', 'suhoor'],
      defaultPm: false,
      isMidday: false,
      mathDefault: true,
      defaultJamatOffset: 0,
    ),
    _PrayerSpec(
      key: 'tahajjud',
      titleBn: 'তাহাজ্জুদ',
      keywords: ['তাহাজ্জুদ', 'তাহাজ্জত', 'tahajjud', 'tahajud'],
      defaultPm: false,
      isMidday: false,
      mathDefault: true,
      defaultJamatOffset: 0,
    ),
    _PrayerSpec(
      key: 'fajr',
      titleBn: 'ফজর',
      keywords: ['ফজর', 'ফযর', 'fajr', 'fazar', 'fazr', 'fojor', 'ফজরের'],
      defaultPm: false,
      isMidday: false,
      mathDefault: true,
      defaultJamatOffset: 20,
    ),
    _PrayerSpec(
      key: 'sunrise',
      titleBn: 'সূর্যোদয়',
      keywords: ['সূর্যোদয়', 'সূর্যোদয়', 'sunrise', 'sun rise', 'ইশরাক', 'ishraq'],
      defaultPm: false,
      isMidday: false,
      mathDefault: false,
      defaultJamatOffset: 0,
    ),
    _PrayerSpec(
      key: 'jummah',
      titleBn: 'জুমআ',
      keywords: ['জুমআ', 'জুমা', 'জুম্মা', 'জুম\'আ', 'jummah', 'jumuah', 'jumma'],
      defaultPm: true,
      isMidday: true,
      mathDefault: false,
      defaultJamatOffset: 30,
    ),
    _PrayerSpec(
      key: 'dhuhr',
      titleBn: 'যোহর',
      keywords: ['যোহর', 'জোহর', 'জহর', 'যুহর', 'dhuhr', 'zuhr', 'zohar', 'johar', 'johor', 'যোহরের'],
      defaultPm: true,
      isMidday: true,
      mathDefault: false,
      defaultJamatOffset: 15,
    ),
    _PrayerSpec(
      key: 'asr',
      titleBn: 'আসর',
      keywords: ['আসর', 'আছর', 'asr', 'asor', 'asor', 'আসরের'],
      defaultPm: true,
      isMidday: false,
      mathDefault: false,
      defaultJamatOffset: 15,
    ),
    _PrayerSpec(
      key: 'iftar',
      titleBn: 'ইফতার',
      keywords: ['ইফতার', 'ইফতারি', 'ইফতারী', 'iftar', 'iftari'],
      defaultPm: true,
      isMidday: false,
      mathDefault: false,
      defaultJamatOffset: 0,
    ),
    _PrayerSpec(
      key: 'maghrib',
      titleBn: 'মাগরিব',
      keywords: ['মাগরিব', 'মাগরীব', 'মগরিব', 'maghrib', 'magrib', 'মাগরিবের'],
      defaultPm: true,
      isMidday: false,
      mathDefault: false,
      defaultJamatOffset: 5,
    ),
    _PrayerSpec(
      key: 'isha',
      titleBn: 'এশা',
      keywords: ['এশা', 'ইশা', 'ঈশা', 'isha', 'esha', 'এশার', 'ইশার'],
      defaultPm: true,
      isMidday: false,
      mathDefault: false,
      defaultJamatOffset: 15,
    ),
  ];

  static const Map<String, int> _dayKeywords = {
    'শনিবার': DateTime.saturday,
    'শনি': DateTime.saturday,
    'saturday': DateTime.saturday,
    'sat': DateTime.saturday,
    'রবিবার': DateTime.sunday,
    'রবি': DateTime.sunday,
    'sunday': DateTime.sunday,
    'sun': DateTime.sunday,
    'সোমবার': DateTime.monday,
    'সোম': DateTime.monday,
    'monday': DateTime.monday,
    'mon': DateTime.monday,
    'মঙ্গলবার': DateTime.tuesday,
    'মঙ্গল': DateTime.tuesday,
    'tuesday': DateTime.tuesday,
    'tue': DateTime.tuesday,
    'বুধবার': DateTime.wednesday,
    'বুধ': DateTime.wednesday,
    'wednesday': DateTime.wednesday,
    'wed': DateTime.wednesday,
    'বৃহস্পতিবার': DateTime.thursday,
    'বৃহস্পতি': DateTime.thursday,
    'বৃহঃ': DateTime.thursday,
    'বৃহ': DateTime.thursday,
    'thursday': DateTime.thursday,
    'thu': DateTime.thursday,
    'শুক্রবার': DateTime.friday,
    'শুক্র': DateTime.friday,
    'friday': DateTime.friday,
    'fri': DateTime.friday,
  };

  static const List<String> _knownSubjects = [
    'গণিত',
    'উচ্চতর গণিত',
    'পদার্থবিজ্ঞান',
    'পদার্থ',
    'রসায়ন',
    'রসায়ন',
    'জীববিজ্ঞান',
    'ইংরেজি',
    'বাংলা',
    'আইসিটি',
    'বিজ্ঞান',
    'ইতিহাস',
    'ভূগোল',
    'অর্থনীতি',
    'ইসলাম',
    'কুরআন',
    'আরবি',
    'হিসাববিজ্ঞান',
    'সমাজ',
    'ধর্ম',
    'math',
    'higher math',
    'mathematics',
    'physics',
    'chemistry',
    'biology',
    'english',
    'bangla',
    'bengali',
    'ict',
    'computer',
    'science',
    'history',
    'geography',
    'economics',
    'accounting',
    'quran',
    'arabic',
    'islam',
    'revision',
    'রিভিশন',
    'মডেল টেস্ট',
    'প্র্যাকটিস',
  ];

  static final RegExp _timeRegex = RegExp(
    r'(?:(ভোর|সকাল|দুপুর|বিকাল|বিকেল|সন্ধ্যা|রাত)\s*)?'
    r'(\d{1,2})\s*[:.;]\s*(\d{2})'
    r'(?:\s*(am|pm|a\.m\.|p\.m\.))?',
    caseSensitive: false,
  );

  /// Cleans common OCR glitches and converts Bangla numerals to ASCII digits.
  static String normalizeLine(String raw) {
    var line = BanglaUtils.toEnglishDigits(raw);
    line = line
        .replaceAll('—', '-')
        .replaceAll('–', '-')
        .replaceAll('−', '-')
        .replaceAll('|', ' ')
        .replaceAll('\t', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    // Fix frequent OCR digit confusions only inside time-like tokens.
    line = line.replaceAllMapped(
      RegExp(r'\b([0-2OoIlS])([0-9OoIlSB])?[:.;]([0-5OoS])([0-9OoIlSB])\b'),
      (m) => m.group(0)!
          .replaceAll('O', '0')
          .replaceAll('o', '0')
          .replaceAll('I', '1')
          .replaceAll('l', '1')
          .replaceAll('S', '5')
          .replaceAll('B', '8')
          .replaceAll(';', ':')
          .replaceAll('.', ':'),
    );
    return line;
  }

  /// Parses raw text in either [preferredMode] (`prayer`, `study`, or `null` for auto).
  static ParsedTimetableResult parse(
    String rawText, {
    AlarmCategory? preferredCategory,
  }) {
    final lines = rawText
        .split(RegExp(r'[\r\n]+'))
        .map(normalizeLine)
        .where((l) => l.isNotEmpty)
        .toList();

    final items = <AlarmItem>[];
    final unmatched = <String>[];
    final seenIds = <String>{};
    var activeDays = const [1, 2, 3, 4, 5, 6, 7];

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final lower = line.toLowerCase();

      // Update active day context if a heading line is found (e.g., "রবিবার").
      final detectedDays = _extractDays(lower);
      final times = _extractTimes(line);

      if (detectedDays.isNotEmpty && times.isEmpty) {
        activeDays = detectedDays;
        continue;
      }

      if (times.isEmpty) {
        // Keep short non-noise lines as unmatched hints for the user.
        if (line.length >= 4 && !RegExp(r'^[-_=*\s]+$').hasMatch(line)) {
          unmatched.add(line);
        }
        continue;
      }

      final prayerSpec = preferredCategory == AlarmCategory.study
          ? null
          : _matchPrayer(lower);

      if (prayerSpec != null) {
        final start = _applyPrayerAmPm(times.first, prayerSpec);
        int? jamat;
        if (times.length >= 2) {
          jamat = _applyPrayerAmPm(times[1], prayerSpec);
          if (jamat < start) {
            jamat = (jamat + 720) % 1440;
          }
        } else if (prayerSpec.defaultJamatOffset > 0 &&
            prayerSpec.key != 'sunrise' &&
            prayerSpec.key != 'iftar' &&
            prayerSpec.key != 'sehri') {
          jamat = (start + prayerSpec.defaultJamatOffset) % 1440;
        }

        final isFridayOnly = prayerSpec.key == 'jummah';
        final days = isFridayOnly
            ? const [DateTime.friday]
            : (detectedDays.isNotEmpty ? detectedDays : const [1, 2, 3, 4, 5, 6, 7]);

        final key = 'p_${prayerSpec.key}_${start}_${days.join()}';
        if (seenIds.add(key)) {
          items.add(
            AlarmItem(
              id: 'scan_${prayerSpec.key}_${DateTime.now().microsecondsSinceEpoch}_$i',
              title: prayerSpec.titleBn,
              category: AlarmCategory.prayer,
              startMinutes: start,
              jamatMinutes: jamat,
              prayerKey: prayerSpec.key,
              daysOfWeek: days,
              preAlarmMinutes: 10,
              mathChallenge: prayerSpec.mathDefault,
            ),
          );
        }
        continue;
      }

      // Study routine fallback / primary path.
      if (preferredCategory != AlarmCategory.prayer || _looksLikeStudy(lower)) {
        final subjectTitle = _extractSubjectTitle(line);
        if (subjectTitle.isEmpty) {
          unmatched.add(line);
          continue;
        }

        final start = _inferStudyMinutes(times.first, prevMinutes: null);
        int? end;
        if (times.length >= 2) {
          end = _inferStudyMinutes(times[1], prevMinutes: start);
          if (end <= start) {
            end = (start + 60) % 1440;
          }
        } else {
          end = (start + 60) % 1440;
        }

        final days = detectedDays.isNotEmpty ? detectedDays : activeDays;
        final dedup = 's_${subjectTitle}_${start}_${days.join()}';
        if (seenIds.add(dedup)) {
          items.add(
            AlarmItem(
              id: 'scan_study_${DateTime.now().microsecondsSinceEpoch}_$i',
              title: subjectTitle,
              category: AlarmCategory.study,
              startMinutes: start,
              endMinutes: end,
              daysOfWeek: days,
              preAlarmMinutes: 10,
            ),
          );
        }
      } else {
        unmatched.add(line);
      }
    }

    // Sort prayer items chronologically, then study items chronologically.
    items.sort((a, b) {
      if (a.category != b.category) {
        return a.category == AlarmCategory.prayer ? -1 : 1;
      }
      return a.startMinutes.compareTo(b.startMinutes);
    });

    return ParsedTimetableResult(
      items: items,
      rawText: rawText,
      unmatchedLines: unmatched,
    );
  }

  static _PrayerSpec? _matchPrayer(String lowerLine) {
    for (final spec in _prayerSpecs) {
      for (final kw in spec.keywords) {
        if (lowerLine.contains(kw.toLowerCase())) {
          return spec;
        }
      }
    }
    return null;
  }

  static bool _looksLikeStudy(String lowerLine) {
    return _knownSubjects.any((s) => lowerLine.contains(s.toLowerCase()));
  }

  static List<int> _extractDays(String lowerLine) {
    final days = <int>{};
    for (final entry in _dayKeywords.entries) {
      final kw = entry.key.toLowerCase();
      if (RegExp('[a-z]').hasMatch(kw)) {
        if (RegExp('\\b$kw\\b').hasMatch(lowerLine)) {
          days.add(entry.value);
        }
      } else if (lowerLine.contains(kw)) {
        days.add(entry.value);
      }
    }
    return days.toList()..sort();
  }

  static List<_ParsedTimeToken> _extractTimes(String line) {
    final tokens = <_ParsedTimeToken>[];
    for (final match in _timeRegex.allMatches(line)) {
      final bnPeriod = match.group(1);
      final hour = int.tryParse(match.group(2) ?? '');
      final minute = int.tryParse(match.group(3) ?? '');
      final meridiem = match.group(4)?.toLowerCase().replaceAll('.', '');

      if (hour == null || minute == null) continue;
      if (hour > 23 || minute > 59) continue;

      tokens.add(
        _ParsedTimeToken(
          hour: hour,
          minute: minute,
          meridiem: meridiem,
          bnPeriod: bnPeriod,
        ),
      );
    }
    return tokens;
  }

  static int _applyPrayerAmPm(_ParsedTimeToken token, _PrayerSpec spec) {
    var hour = token.hour;
    final minute = token.minute;

    if (token.meridiem == 'pm' && hour < 12) hour += 12;
    if (token.meridiem == 'am' && hour == 12) hour = 0;

    if (token.meridiem == null && hour <= 12) {
      if (token.bnPeriod != null) {
        hour = _applyBanglaPeriod(hour, token.bnPeriod!);
      } else if (spec.isMidday) {
        if (hour < 11) hour += 12; // 1:15 -> 13:15, 12:30 -> 12:30
      } else if (spec.defaultPm) {
        if (hour < 12) hour += 12; // 4:15 -> 16:15, 7:30 -> 19:30
      } else {
        if (hour == 12) hour = 0;
      }
    }

    return (hour * 60 + minute) % 1440;
  }

  static int _inferStudyMinutes(
    _ParsedTimeToken token, {
    required int? prevMinutes,
  }) {
    var hour = token.hour;
    final minute = token.minute;

    if (token.meridiem == 'pm' && hour < 12) hour += 12;
    if (token.meridiem == 'am' && hour == 12) hour = 0;

    if (token.meridiem == null && hour <= 12) {
      if (token.bnPeriod != null) {
        hour = _applyBanglaPeriod(hour, token.bnPeriod!);
      } else if (prevMinutes != null) {
        // Align end time naturally after start time (e.g. 11:30 - 1:00 -> 13:00).
        final candidateAm = (hour % 12) * 60 + minute;
        final candidatePm = ((hour % 12) + 12) * 60 + minute;
        if (candidateAm > prevMinutes && candidateAm - prevMinutes <= 360) {
          return candidateAm;
        }
        if (candidatePm > prevMinutes && candidatePm - prevMinutes <= 360) {
          return candidatePm;
        }
      }
    }

    return (hour * 60 + minute) % 1440;
  }

  static int _applyBanglaPeriod(int hour, String period) {
    switch (period) {
      case 'ভোর':
      case 'সকাল':
        return hour == 12 ? 0 : hour;
      case 'দুপুর':
        if (hour < 11) return hour + 12;
        return hour;
      case 'বিকাল':
      case 'বিকেল':
      case 'সন্ধ্যা':
        return hour < 12 ? hour + 12 : hour;
      case 'রাত':
        if (hour == 12) return 0;
        if (hour >= 6) return hour + 12;
        return hour;
      default:
        return hour;
    }
  }

  static String _extractSubjectTitle(String line) {
    var cleaned = line.replaceAll(_timeRegex, ' ');
    // Remove day names and common separators/labels.
    for (final kw in _dayKeywords.keys) {
      if (RegExp('[a-z]').hasMatch(kw)) {
        cleaned = cleaned.replaceAll(RegExp('\\b$kw\\b', caseSensitive: false), ' ');
      } else {
        cleaned = cleaned.replaceAll(kw, ' ');
      }
    }
    cleaned = cleaned
        .replaceAll(RegExp(r'\b(to|from|subject|time|class|study|routine|am|pm)\b', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'(বিষয়|বিষয়|সময়|সময়|রুটিন|থেকে|পর্যন্ত|টা|টায়|টায়)'), ' ')
        .replaceAll(RegExp(r'[-–—:,;/\\()\[\]]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (cleaned.length < 2) {
      // Fallback: match known subject explicitly.
      final lower = line.toLowerCase();
      for (final subj in _knownSubjects) {
        if (lower.contains(subj.toLowerCase())) {
          return subj;
        }
      }
      return '';
    }
    // Trim overly long noisy OCR lines.
    if (cleaned.length > 36) {
      return cleaned.substring(0, 36).trim();
    }
    return cleaned;
  }
}

class _ParsedTimeToken {
  const _ParsedTimeToken({
    required this.hour,
    required this.minute,
    required this.meridiem,
    required this.bnPeriod,
  });

  final int hour;
  final int minute;
  final String? meridiem;
  final String? bnPeriod;
}
