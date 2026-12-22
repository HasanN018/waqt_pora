import '../models/alarm_item.dart';

/// Detects overlaps between enabled study sessions and enabled prayer windows
/// so users don't miss prayer during study blocks.
class ConflictDetector {
  /// Default buffer: 5 min before prayer trigger through 20 min after.
  static const int prayerBufferBefore = 5;
  static const int prayerBufferAfter = 20;

  static List<ScheduleConflict> findConflicts(List<AlarmItem> items) {
    final prayers = items
        .where((i) =>
            i.isEnabled &&
            i.category == AlarmCategory.prayer &&
            i.prayerKey != 'sunrise')
        .toList();
    final studies = items
        .where((i) => i.isEnabled && i.category == AlarmCategory.study)
        .toList();

    final conflicts = <ScheduleConflict>[];

    for (final study in studies) {
      final studyStart = study.startMinutes;
      final studyEnd = studyStart + study.durationMinutes;

      for (final prayer in prayers) {
        final sharedDays = study.daysOfWeek
            .where((d) => prayer.isScheduledOn(d))
            .toList()
          ..sort();
        if (sharedDays.isEmpty) continue;

        final pStart = (prayer.triggerMinutes - prayerBufferBefore).clamp(0, 1440);
        final pEnd = (prayer.triggerMinutes + prayerBufferAfter).clamp(0, 1440);

        final overlaps = studyStart < pEnd && studyEnd > pStart;
        if (overlaps) {
          // Suggest moving study right after the prayer window (rounded to 5 min).
          final rawSuggested = pEnd;
          final rounded = ((rawSuggested + 4) ~/ 5) * 5;
          conflicts.add(
            ScheduleConflict(
              studyItem: study,
              prayerItem: prayer,
              suggestedStartMinutes: rounded % 1440,
              sharedDays: sharedDays,
            ),
          );
        }
      }
    }

    return conflicts;
  }

  static List<ScheduleConflict> conflictsForItem(
    AlarmItem studyItem,
    List<AlarmItem> allItems,
  ) {
    if (studyItem.category != AlarmCategory.study || !studyItem.isEnabled) {
      return const [];
    }
    return findConflicts(allItems)
        .where((c) => c.studyItem.id == studyItem.id)
        .toList();
  }
}
