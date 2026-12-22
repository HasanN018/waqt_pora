import 'package:material_ui/material_ui.dart';

import '../models/alarm_item.dart';
import '../services/bangla_utils.dart';
import '../widgets/alarm_edit_sheet.dart';

enum _AlarmFilter { all, prayer, study, enabledOnly }

/// Selective Alarm Control screen: users choose exactly which prayers
/// and which subjects should ring, toggle Azan vs Jamat, and switch profiles.
class AlarmsScreen extends StatefulWidget {
  const AlarmsScreen({
    super.key,
    required this.items,
    required this.onToggleEnabled,
    required this.onUpdateItem,
    required this.onDeleteItem,
    required this.onAddItem,
    required this.onBulkPreset,
  });

  final List<AlarmItem> items;
  final void Function(AlarmItem item, bool enabled) onToggleEnabled;
  final ValueChanged<AlarmItem> onUpdateItem;
  final ValueChanged<AlarmItem> onDeleteItem;
  final ValueChanged<AlarmItem> onAddItem;
  final ValueChanged<String> onBulkPreset;

  @override
  State<AlarmsScreen> createState() => _AlarmsScreenState();
}

class _AlarmsScreenState extends State<AlarmsScreen> {
  _AlarmFilter _filter = _AlarmFilter.all;

  List<AlarmItem> get _filtered {
    final list = widget.items.where((item) {
      switch (_filter) {
        case _AlarmFilter.all:
          return true;
        case _AlarmFilter.prayer:
          return item.category == AlarmCategory.prayer;
        case _AlarmFilter.study:
          return item.category == AlarmCategory.study;
        case _AlarmFilter.enabledOnly:
          return item.isEnabled;
      }
    }).toList();
    list.sort((a, b) {
      if (a.category != b.category) {
        return a.category == AlarmCategory.prayer ? -1 : 1;
      }
      return a.triggerMinutes.compareTo(b.triggerMinutes);
    });
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final enabledCount = widget.items.where((i) => i.isEnabled).length;
    final items = _filtered;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'চালু এলার্ম: ${BanglaUtils.toBanglaDigits(enabledCount)} / ${BanglaUtils.toBanglaDigits(widget.items.length)}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      final added = await showAlarmEditSheet(
                        context,
                        initialCategory: _filter == _AlarmFilter.prayer
                            ? AlarmCategory.prayer
                            : AlarmCategory.study,
                      );
                      if (added != null) widget.onAddItem(added);
                    },
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('নতুন'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _filterChip(_AlarmFilter.all, 'সব'),
                    _filterChip(_AlarmFilter.prayer, 'নামাজ'),
                    _filterChip(_AlarmFilter.study, 'পড়ার রুটিন'),
                    _filterChip(_AlarmFilter.enabledOnly, 'শুধু চালু'),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              // Quick selective presets
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _presetBtn('সব চালু', () => widget.onBulkPreset('all')),
                    _presetBtn('শুধু নামাজ', () => widget.onBulkPreset('prayer')),
                    _presetBtn('শুধু পড়া', () => widget.onBulkPreset('study')),
                    _presetBtn('সব বন্ধ', () => widget.onBulkPreset('none')),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Text(
                    'এই ফিল্টারে কোনো এলার্ম নেই।',
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  itemCount: items.length,
                  itemBuilder: (ctx, idx) {
                    final item = items[idx];
                    final isPrayer = item.category == AlarmCategory.prayer;
                    final accent =
                        isPrayer ? cs.primary : const Color(0xFFD97706);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          color: item.isEnabled
                              ? accent.withValues(alpha: 0.4)
                              : cs.outlineVariant.withValues(alpha: 0.6),
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () async {
                          final updated = await showAlarmEditSheet(
                            context,
                            existing: item,
                          );
                          if (updated != null) widget.onUpdateItem(updated);
                        },
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: accent.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    child: Icon(
                                      isPrayer
                                          ? Icons.mosque_rounded
                                          : Icons.menu_book_rounded,
                                      color: accent,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.title,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 16,
                                          ),
                                        ),
                                        Text(
                                          item.timeRangeLabelBn,
                                          style: TextStyle(
                                            color: cs.onSurfaceVariant,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Switch(
                                    value: item.isEnabled,
                                    onChanged: (v) =>
                                        widget.onToggleEnabled(item, v),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  _miniBadge(
                                    BanglaUtils.formatDaysSummaryBn(
                                      item.daysOfWeek,
                                    ),
                                    cs.surfaceContainerHighest,
                                    cs.onSurfaceVariant,
                                  ),
                                  if (item.preAlarmMinutes > 0)
                                    _miniBadge(
                                      '${BanglaUtils.toBanglaDigits(item.preAlarmMinutes)} মি. আগে',
                                      accent.withValues(alpha: 0.12),
                                      accent,
                                    ),
                                  if (item.mathChallenge)
                                    _miniBadge(
                                      'অংক চ্যালেঞ্জ',
                                      const Color(0xFFDBEAFE),
                                      const Color(0xFF1E40AF),
                                    ),
                                  if (isPrayer && item.jamatMinutes != null)
                                    InkWell(
                                      onTap: () {
                                        final nextTarget =
                                            item.alarmTarget ==
                                                    PrayerAlarmTarget.azan
                                                ? PrayerAlarmTarget.jamat
                                                : PrayerAlarmTarget.azan;
                                        widget.onUpdateItem(
                                          item.copyWith(
                                            alarmTarget: nextTarget,
                                          ),
                                        );
                                      },
                                      borderRadius: BorderRadius.circular(8),
                                      child: _miniBadge(
                                        item.alarmTarget ==
                                                PrayerAlarmTarget.jamat
                                            ? 'জামাত ✓'
                                            : 'আজান ✓',
                                        cs.primaryContainer,
                                        cs.onPrimaryContainer,
                                      ),
                                    ),
                                  IconButton(
                                    tooltip: 'মুছে ফেলুন',
                                    visualDensity: VisualDensity.compact,
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                      color: cs.error,
                                    ),
                                    onPressed: () => widget.onDeleteItem(item),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _filterChip(_AlarmFilter filter, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _filter == filter,
        onSelected: (_) => setState(() => _filter = filter),
      ),
    );
  }

  Widget _presetBtn(String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          visualDensity: VisualDensity.compact,
        ),
        child: Text(label),
      ),
    );
  }

  Widget _miniBadge(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
