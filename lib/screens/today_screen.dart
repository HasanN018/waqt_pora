import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/alarm_item.dart';
import '../services/bangla_utils.dart';
import '../services/conflict_detector.dart';
import '../widgets/focus_timer_sheet.dart';
import '../widgets/math_challenge_dialog.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({
    super.key,
    required this.items,
    required this.activeProfile,
    required this.completedTodayIds,
    required this.onToggleCompleted,
    required this.onToggleEnabled,
    required this.onChangeProfile,
    required this.onResolveConflict,
    required this.onOpenScan,
  });

  final List<AlarmItem> items;
  final AlarmProfile activeProfile;
  final Set<String> completedTodayIds;
  final ValueChanged<String> onToggleCompleted;
  final void Function(AlarmItem item, bool enabled) onToggleEnabled;
  final ValueChanged<AlarmProfile> onChangeProfile;
  final ValueChanged<ScheduleConflict> onResolveConflict;
  final VoidCallback onOpenScan;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  Timer? _clockTimer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  _NextAlarmInfo? _findNextAlarm(List<AlarmItem> todayItems) {
    final nowSeconds = _now.hour * 3600 + _now.minute * 60 + _now.second;
    final active = todayItems.where((i) => i.isEnabled).toList()
      ..sort((a, b) => a.triggerMinutes.compareTo(b.triggerMinutes));
    if (active.isEmpty) return null;

    for (final item in active) {
      final targetSeconds = item.triggerMinutes * 60;
      if (targetSeconds > nowSeconds) {
        return _NextAlarmInfo(
          item: item,
          remaining: Duration(seconds: targetSeconds - nowSeconds),
          isTomorrow: false,
        );
      }
    }
    final first = active.first;
    final tomorrowSeconds = (86400 - nowSeconds) + first.triggerMinutes * 60;
    return _NextAlarmInfo(
      item: first,
      remaining: Duration(seconds: tomorrowSeconds),
      isTomorrow: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final todayItems = widget.items
        .where((i) => i.isScheduledOn(_now.weekday))
        .toList()
      ..sort((a, b) => a.triggerMinutes.compareTo(b.triggerMinutes));

    final prayersToday = todayItems
        .where((i) =>
            i.category == AlarmCategory.prayer && i.prayerKey != 'sunrise')
        .toList();
    final studiesToday =
        todayItems.where((i) => i.category == AlarmCategory.study).toList();

    final prayerDone = prayersToday
        .where((i) => widget.completedTodayIds.contains(i.id))
        .length;
    final studyDone = studiesToday
        .where((i) => widget.completedTodayIds.contains(i.id))
        .length;

    final nextInfo = _findNextAlarm(todayItems);
    final conflicts = ConflictDetector.findConflicts(widget.items)
        .where((c) => c.sharedDays.contains(_now.weekday))
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // Date & Offline badge header
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    BanglaUtils.formatDateBn(_now),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  Text(
                    '১০০% অফলাইন • কোনো API বা ইন্টারনেট লাগবে না',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
            ActionChip(
              avatar: const Icon(Icons.document_scanner_rounded, size: 16),
              label: const Text('স্ক্যান'),
              onPressed: widget.onOpenScan,
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Hero Next Alarm Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                cs.primary,
                Color.lerp(cs.primary, const Color(0xFF064E3B), 0.55)!,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: cs.primary.withValues(alpha: 0.24),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: nextInfo == null
              ? const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'আজ কোনো চালু এলার্ম নেই',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      '“এলার্ম” ট্যাব থেকে আপনার পছন্দের ওয়াক্ত বা বিষয় চালু করুন।',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            nextInfo.isTomorrow ? 'আগামীকালের প্রথম এলার্ম' : 'পরবর্তী এলার্ম',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          nextInfo.item.category == AlarmCategory.prayer
                              ? Icons.mosque_rounded
                              : Icons.menu_book_rounded,
                          color: Colors.white,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Text(
                            nextInfo.item.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          BanglaUtils.formatTimeBn(nextInfo.item.triggerMinutes),
                          style: const TextStyle(
                            color: Color(0xFFFDE68A),
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'বাকি আছে: ${BanglaUtils.formatDurationBn(nextInfo.remaining)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (nextInfo.item.category == AlarmCategory.prayer &&
                        nextInfo.item.mathChallenge) ...[
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () => showMathChallengeDialog(
                          context,
                          alarmTitle: nextInfo.item.title,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.calculate_outlined,
                                  color: Colors.white, size: 16),
                              SizedBox(width: 6),
                              Text(
                                'ফজর চ্যালেঞ্জ ডেমো দেখুন',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 14),

        // Progress tracker cards
        Row(
          children: [
            Expanded(
              child: _ProgressCard(
                title: 'আজকের নামাজ',
                done: prayerDone,
                total: prayersToday.length,
                icon: Icons.mosque_outlined,
                color: cs.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ProgressCard(
                title: 'আজকের পড়া',
                done: studyDone,
                total: studiesToday.length,
                icon: Icons.auto_stories_outlined,
                color: const Color(0xFFD97706),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Profile mode switcher
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: AlarmProfile.values.map((profile) {
              final selected = profile == widget.activeProfile;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(profile.titleBn),
                  selected: selected,
                  onSelected: (_) => widget.onChangeProfile(profile),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),

        // Conflict Alert Banners
        if (conflicts.isNotEmpty) ...[
          for (final conflict in conflicts)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF59E0B)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Color(0xFFB45309),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'সময়ের সংঘর্ষ পাওয়া গেছে',
                          style: TextStyle(
                            color: Color(0xFF78350F),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          conflict.messageBn,
                          style: const TextStyle(
                            color: Color(0xFF92400E),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 8),
                        FilledButton.tonalIcon(
                          onPressed: () => widget.onResolveConflict(conflict),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFFDE68A),
                            foregroundColor: const Color(0xFF78350F),
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(Icons.schedule_send_rounded, size: 16),
                          label: Text(
                            '${BanglaUtils.formatTimeBn(conflict.suggestedStartMinutes)}-এ সরান',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],

        const SizedBox(height: 4),
        Text(
          'আজকের সময়সূচি',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 8),

        if (todayItems.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'আজকের জন্য কোনো এলার্ম বা পড়ার রুটিন সেট করা নেই।',
                textAlign: TextAlign.center,
                style: TextStyle(color: cs.onSurfaceVariant),
              ),
            ),
          )
        else
          ...todayItems.map((item) {
            final isPrayer = item.category == AlarmCategory.prayer;
            final completed = widget.completedTodayIds.contains(item.id);
            final accent = isPrayer ? cs.primary : const Color(0xFFD97706);
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.7)),
              ),
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                leading: InkWell(
                  onTap: () => widget.onToggleCompleted(item.id),
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: completed
                          ? accent
                          : accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      completed
                          ? Icons.check_rounded
                          : (isPrayer
                              ? Icons.mosque_rounded
                              : Icons.menu_book_rounded),
                      color: completed ? Colors.white : accent,
                    ),
                  ),
                ),
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.title,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          decoration:
                              completed ? TextDecoration.lineThrough : null,
                          color: item.isEnabled ? null : cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                    if (isPrayer &&
                        item.alarmTarget == PrayerAlarmTarget.jamat) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: cs.primaryContainer,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'জামাত',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: cs.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                subtitle: Text(item.timeRangeLabelBn),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!isPrayer)
                      IconButton(
                        tooltip: 'ফোকাস টাইমার',
                        icon: const Icon(Icons.timer_outlined),
                        onPressed: () => showFocusTimerSheet(
                          context,
                          subjectTitle: item.title,
                          defaultMinutes: item.durationMinutes.clamp(15, 60),
                        ),
                      ),
                    Switch(
                      value: item.isEnabled,
                      onChanged: (v) => widget.onToggleEnabled(item, v),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _NextAlarmInfo {
  const _NextAlarmInfo({
    required this.item,
    required this.remaining,
    required this.isTomorrow,
  });

  final AlarmItem item;
  final Duration remaining;
  final bool isTomorrow;
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.title,
    required this.done,
    required this.total,
    required this.icon,
    required this.color,
  });

  final String title;
  final int done;
  final int total;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : done / total;
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${BanglaUtils.toBanglaDigits(done)} / ${BanglaUtils.toBanglaDigits(total)}',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0),
              minHeight: 7,
              color: color,
              backgroundColor: color.withValues(alpha: 0.14),
            ),
          ),
        ],
      ),
    );
  }
}
