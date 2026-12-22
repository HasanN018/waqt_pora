/// Utility helpers for Bengali numerals, day labels, and time formatting.
class BanglaUtils {
  static const Map<String, String> _bnToEnDigits = {
    '০': '0',
    '১': '1',
    '২': '2',
    '৩': '3',
    '৪': '4',
    '৫': '5',
    '৬': '6',
    '৭': '7',
    '৮': '8',
    '৯': '9',
  };

  static const Map<String, String> _enToBnDigits = {
    '0': '০',
    '1': '১',
    '2': '২',
    '3': '৩',
    '4': '৪',
    '5': '৫',
    '6': '৬',
    '7': '৭',
    '8': '৮',
    '9': '৯',
  };

  /// Standard Dart weekday index: 1 = Monday ... 7 = Sunday.
  static const List<int> bdWeekOrder = [
    DateTime.saturday,
    DateTime.sunday,
    DateTime.monday,
    DateTime.tuesday,
    DateTime.wednesday,
    DateTime.thursday,
    DateTime.friday,
  ];

  static String toEnglishDigits(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      buffer.write(_bnToEnDigits[ch] ?? ch);
    }
    return buffer.toString();
  }

  static String toBanglaDigits(Object input) {
    final text = input.toString();
    final buffer = StringBuffer();
    for (final rune in text.runes) {
      final ch = String.fromCharCode(rune);
      buffer.write(_enToBnDigits[ch] ?? ch);
    }
    return buffer.toString();
  }

  static String pad2(int value) => value.toString().padLeft(2, '0');

  /// Formats minutes from midnight (0..1439) as Bengali 12-hour clock text.
  static String formatTimeBn(int totalMinutes, {bool includePeriod = true}) {
    final normalized = ((totalMinutes % 1440) + 1440) % 1440;
    final hour24 = normalized ~/ 60;
    final minute = normalized % 60;
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final timeStr = '${toBanglaDigits(hour12)}:${toBanglaDigits(pad2(minute))}';
    if (!includePeriod) return timeStr;
    return '${periodLabelBn(hour24)} $timeStr';
  }

  static String formatTime24(int totalMinutes) {
    final normalized = ((totalMinutes % 1440) + 1440) % 1440;
    final hour24 = normalized ~/ 60;
    final minute = normalized % 60;
    return '${pad2(hour24)}:${pad2(minute)}';
  }

  static String formatDurationBn(Duration duration) {
    final totalSeconds = duration.inSeconds.clamp(0, 86400 * 7);
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    if (hours > 0) {
      return '${toBanglaDigits(hours)} ঘ. ${toBanglaDigits(minutes)} মি.';
    }
    if (minutes > 0) {
      return '${toBanglaDigits(minutes)} মি. ${toBanglaDigits(pad2(seconds))} সে.';
    }
    return '${toBanglaDigits(seconds)} সে.';
  }

  static String periodLabelBn(int hour24) {
    if (hour24 < 4) return 'রাত';
    if (hour24 < 6) return 'ভোর';
    if (hour24 < 12) return 'সকাল';
    if (hour24 < 15) return 'দুপুর';
    if (hour24 < 18) return 'বিকাল';
    if (hour24 < 20) return 'সন্ধ্যা';
    return 'রাত';
  }

  static String dayShortBn(int weekday) {
    switch (weekday) {
      case DateTime.saturday:
        return 'শনি';
      case DateTime.sunday:
        return 'রবি';
      case DateTime.monday:
        return 'সোম';
      case DateTime.tuesday:
        return 'মঙ্গল';
      case DateTime.wednesday:
        return 'বুধ';
      case DateTime.thursday:
        return 'বৃহঃ';
      case DateTime.friday:
        return 'শুক্র';
      default:
        return '';
    }
  }

  static String dayFullBn(int weekday) {
    switch (weekday) {
      case DateTime.saturday:
        return 'শনিবার';
      case DateTime.sunday:
        return 'রবিবার';
      case DateTime.monday:
        return 'সোমবার';
      case DateTime.tuesday:
        return 'মঙ্গলবার';
      case DateTime.wednesday:
        return 'বুধবার';
      case DateTime.thursday:
        return 'বৃহস্পতিবার';
      case DateTime.friday:
        return 'শুক্রবার';
      default:
        return '';
    }
  }

  static String formatDaysSummaryBn(List<int> days) {
    if (days.isEmpty || days.length == 7) return 'প্রতিদিন';
    final sorted = bdWeekOrder.where(days.contains).toList();
    if (sorted.length == 5 &&
        !sorted.contains(DateTime.friday) &&
        !sorted.contains(DateTime.saturday)) {
      return 'রবি–বৃহঃ';
    }
    if (sorted.length == 6 && !sorted.contains(DateTime.friday)) {
      return 'শনি–বৃহঃ';
    }
    return sorted.map(dayShortBn).join(', ');
  }

  static String formatDateBn(DateTime date) {
    const months = [
      'জানুয়ারি',
      'ফেব্রুয়ারি',
      'মার্চ',
      'এপ্রিল',
      'মে',
      'জুন',
      'জুলাই',
      'আগস্ট',
      'সেপ্টেম্বর',
      'অক্টোবর',
      'নভেম্বর',
      'ডিসেম্বর',
    ];
    final month = months[date.month - 1];
    return '${dayFullBn(date.weekday)}, ${toBanglaDigits(date.day)} $month';
  }
}
