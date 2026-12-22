import 'package:material_ui/material_ui.dart';

import '../models/alarm_item.dart';
import '../services/bangla_utils.dart';
import '../services/conflict_detector.dart';
import '../widgets/alarm_edit_sheet.dart';
import '../widgets/focus_timer_sheet.dart';

/// Weekly Study Routine screen with day chips (শনি–শুক্র),
/// conflict detection badges, and built-in Pomodoro focus timer.
class RoutineScreen extends StatefulWidget {
  const RoutineScreen({
    super.key,
    required this.items,
    required this.onToggleEnabled,
    required this.onUpdateItem,
    required this.onAddItem,
    required this.onResolveConflict,
  });

  final List<AlarmItem> items;
  final void Function(AlarmItem item, bool enabled) onToggleEnabled;
  final ValueChanged<AlarmItem> onUpdateItem;
  final ValueChanged<AlarmItem> onAddItem;
  final ValueChanged<ScheduleConflict> onResolveConflict;

  @override
  State<RoutineScreen> createState() => _RoutineScreenState();
}

class _RoutineScreenState extends State<RoutineScreen> {
  int _selectedDay = DateTime.now().weekday;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dayStudies = widget.items
        .where((i) =>
            i.category == AlarmCategory.study && i.isScheduledOn(_selectedDay))
        .toList()
      ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));

    final dayPrayers = widget.items
        .where((i) =>
            i.category == AlarmCategory.prayer &&
            i.isEnabled &&
            i.prayerKey != 'sunrise' &&
            i.isScheduledOn(_selectedDay))
        .toList()
      ..sort((a, b) => a.triggerMinutes.compareTo(b.triggerMinutes));

    final totalMinutes =
        dayStudies.fold<int>(0, (sum, i) => sum + (i.isEnabled ? i.durationMinutes : 0));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'সাপ্তাহিক পড়ার রুটিন',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  Text(
                    '${BanglaUtils.dayFullBn(_selectedDay)} • মোট ${BanglaUtils.toBanglaDigits((totalMinutes / 60).toStringAsFixed(1))} ঘণ্টা সক্রিয় পড়া',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: () async {
                final added = await showAlarmEditSheet(
                  context,
                  initialCategory: AlarmCategory.study,
                );
                if (added != null) widget.onAddItem(added);
              },
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('বিষয়'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Day Selector Row (শনি -> শুক্র)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: BanglaUtils.bdWeekOrder.map((day) {
              final selected = day == _selectedDay;
              final isToday = day == DateTime.now().weekday;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(
                    isToday
                        ? '${BanglaUtils.dayShortBn(day)} •'
                        : BanglaUtils.dayShortBn(day),
                  ),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedDay = day),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),

        if (dayStudies.isEmpty)
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: cs.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.auto_stories_outlined,
                      size: 42, color: cs.onSurfaceVariant),
                  const SizedBox(height: 10),
                  Text(
                    '${BanglaUtils.dayFullBn(_selectedDay)}-এ কোনো পড়ার বিষয় নেই।',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'উপরের “বিষয়” বাটন দিয়ে বা “স্ক্যান” ট্যাব থেকে রুটিনের ছবি দিয়ে যোগ করুন।',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
                  ),
                ],
              ),
            ),
          )
        else
          ...dayStudies.map((study) {
            final conflicts = ConflictDetector.conflictsForItem(
              study,
              widget.items,
            ).where((c) => c.sharedDays.contains(_selectedDay)).toList();

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: conflicts.isNotEmpty
                      ? const Color(0xFFF59E0B)
                      : cs.outlineVariant.withValues(alpha: 0.7),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: const Color(0xFFD97706).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.menu_book_rounded,
                            color: Color(0xFFD97706),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                study.title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${study.timeRangeLabelBn} (${BanglaUtils.toBanglaDigits(study.durationMinutes)} মি.)',
                                style: TextStyle(
                                  color: cs.onSurfaceVariant,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: study.isEnabled,
                          onChanged: (v) => widget.onToggleEnabled(study, v),
                        ),
                      ],
                    ),
                    if (study.note.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        study.note,
                        style: TextStyle(
                          color: cs.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    if (conflicts.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.warning_amber_rounded,
                                size: 18, color: Color(0xFFB45309)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${conflicts.first.prayerItem.title}-এর সময়ের সাথে মিলে যাচ্ছে!',
                                style: const TextStyle(
                                  color: Color(0xFF92400E),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () =>
                                  widget.onResolveConflict(conflicts.first),
                              child: const Text('সময় সরান'),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => showFocusTimerSheet(
                            context,
                            subjectTitle: study.title,
                            defaultMinutes: study.durationMinutes.clamp(15, 60),
                          ),
                          icon: const Icon(Icons.timer_outlined, size: 16),
                          label: const Text('ফোকাস টাইমার'),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: () async {
                            final updated = await showAlarmEditSheet(
                              context,
                              existing: study,
                            );
                            if (updated != null) widget.onUpdateItem(updated);
                          },
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('এডিট'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),

        const SizedBox(height: 12),
        Text(
          'এই দিনের নামাজের সময় (সংঘর্ষ এড়াতে)',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: cs.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: dayPrayers.map((p) {
            return Chip(
              avatar: Icon(Icons.mosque_rounded, size: 15, color: cs.primary),
              label: Text(
                '${p.title}: ${BanglaUtils.formatTimeBn(p.triggerMinutes, includePeriod: false)}',
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
