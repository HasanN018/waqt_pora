import 'package:material_ui/material_ui.dart';

import '../models/alarm_item.dart';
import '../services/bangla_utils.dart';

/// Reusable bottom sheet for adding or editing a prayer or study alarm.
Future<AlarmItem?> showAlarmEditSheet(
  BuildContext context, {
  AlarmItem? existing,
  AlarmCategory initialCategory = AlarmCategory.study,
}) {
  return showModalBottomSheet<AlarmItem>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _AlarmEditSheet(
      existing: existing,
      initialCategory: initialCategory,
    ),
  );
}

class _AlarmEditSheet extends StatefulWidget {
  const _AlarmEditSheet({
    this.existing,
    required this.initialCategory,
  });

  final AlarmItem? existing;
  final AlarmCategory initialCategory;

  @override
  State<_AlarmEditSheet> createState() => _AlarmEditSheetState();
}

class _AlarmEditSheetState extends State<_AlarmEditSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;
  late AlarmCategory _category;
  late int _startMinutes;
  late int? _endMinutes;
  late int? _jamatMinutes;
  late Set<int> _days;
  late int _preAlarm;
  late PrayerAlarmTarget _alarmTarget;
  late bool _mathChallenge;
  late bool _isEnabled;
  late Set<String> _profiles;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _titleController = TextEditingController(text: item?.title ?? '');
    _noteController = TextEditingController(text: item?.note ?? '');
    _category = item?.category ?? widget.initialCategory;
    _startMinutes = item?.startMinutes ??
        (_category == AlarmCategory.prayer ? 5 * 60 : 19 * 60);
    _endMinutes = item?.endMinutes ??
        (_category == AlarmCategory.study ? 20 * 60 : null);
    _jamatMinutes = item?.jamatMinutes ??
        (_category == AlarmCategory.prayer ? _startMinutes + 15 : null);
    _days = (item?.daysOfWeek ?? const [1, 2, 3, 4, 5, 6, 7]).toSet();
    _preAlarm = item?.preAlarmMinutes ?? 10;
    _alarmTarget = item?.alarmTarget ?? PrayerAlarmTarget.azan;
    _mathChallenge = item?.mathChallenge ?? false;
    _isEnabled = item?.isEnabled ?? true;
    _profiles = (item?.profiles ?? const ['normal', 'exam', 'friday', 'ramadan']).toSet();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required String field}) async {
    int initial = _startMinutes;
    if (field == 'end') initial = _endMinutes ?? ((_startMinutes + 60) % 1440);
    if (field == 'jamat') initial = _jamatMinutes ?? ((_startMinutes + 15) % 1440);

    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
    );
    if (picked == null) return;
    final mins = picked.hour * 60 + picked.minute;
    setState(() {
      if (field == 'start') _startMinutes = mins;
      if (field == 'end') _endMinutes = mins;
      if (field == 'jamat') _jamatMinutes = mins;
    });
  }

  void _save() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('অনুগ্রহ করে নামাজ বা বিষয়ের নাম লিখুন।')),
      );
      return;
    }

    final result = AlarmItem(
      id: widget.existing?.id ??
          'custom_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      category: _category,
      startMinutes: _startMinutes,
      endMinutes: _category == AlarmCategory.study ? _endMinutes : null,
      jamatMinutes: _category == AlarmCategory.prayer ? _jamatMinutes : null,
      prayerKey: widget.existing?.prayerKey,
      daysOfWeek: (_days.isEmpty ? {1, 2, 3, 4, 5, 6, 7} : _days).toList()
        ..sort(),
      isEnabled: _isEnabled,
      preAlarmMinutes: _preAlarm,
      alarmTarget: _alarmTarget,
      mathChallenge: _mathChallenge,
      note: _noteController.text.trim(),
      profiles: _profiles.isEmpty
          ? const ['normal', 'exam', 'friday', 'ramadan']
          : _profiles.toList(),
    );
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, bottomInset + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null ? 'নতুন এলার্ম যোগ করুন' : 'এলার্ম সম্পাদনা',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 16),
            SegmentedButton<AlarmCategory>(
              segments: const [
                ButtonSegment(
                  value: AlarmCategory.prayer,
                  icon: Icon(Icons.mosque_outlined),
                  label: Text('নামাজ'),
                ),
                ButtonSegment(
                  value: AlarmCategory.study,
                  icon: Icon(Icons.menu_book_outlined),
                  label: Text('পড়ার রুটিন'),
                ),
              ],
              selected: {_category},
              onSelectionChanged: (sel) {
                setState(() {
                  _category = sel.first;
                  if (_category == AlarmCategory.study && _endMinutes == null) {
                    _endMinutes = (_startMinutes + 60) % 1440;
                  }
                  if (_category == AlarmCategory.prayer && _jamatMinutes == null) {
                    _jamatMinutes = (_startMinutes + 15) % 1440;
                  }
                });
              },
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: _category == AlarmCategory.prayer
                    ? 'ওয়াক্তের নাম (যেমন: ফজর, আসর)'
                    : 'বিষয়ের নাম (যেমন: গণিত, ইংরেজি)',
                border: const OutlineInputBorder(),
                prefixIcon: Icon(
                  _category == AlarmCategory.prayer
                      ? Icons.mosque_rounded
                      : Icons.auto_stories_rounded,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _TimePickerCard(
                    label: _category == AlarmCategory.prayer
                        ? 'আজান / শুরু'
                        : 'শুরুর সময়',
                    value: BanglaUtils.formatTimeBn(_startMinutes),
                    onTap: () => _pickTime(field: 'start'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _category == AlarmCategory.prayer
                      ? _TimePickerCard(
                          label: 'জামাত সময়',
                          value: _jamatMinutes == null
                              ? 'সেট করুন'
                              : BanglaUtils.formatTimeBn(_jamatMinutes!),
                          onTap: () => _pickTime(field: 'jamat'),
                        )
                      : _TimePickerCard(
                          label: 'শেষের সময়',
                          value: _endMinutes == null
                              ? 'সেট করুন'
                              : BanglaUtils.formatTimeBn(_endMinutes!),
                          onTap: () => _pickTime(field: 'end'),
                        ),
                ),
              ],
            ),
            if (_category == AlarmCategory.prayer) ...[
              const SizedBox(height: 12),
              Text(
                'কোন সময়ে এলার্ম বাজবে?',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 6),
              SegmentedButton<PrayerAlarmTarget>(
                segments: const [
                  ButtonSegment(
                    value: PrayerAlarmTarget.azan,
                    label: Text('আজানের সময়'),
                  ),
                  ButtonSegment(
                    value: PrayerAlarmTarget.jamat,
                    label: Text('জামাতের সময়'),
                  ),
                ],
                selected: {_alarmTarget},
                onSelectionChanged: (sel) =>
                    setState(() => _alarmTarget = sel.first),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              'সপ্তাহের কোন দিনগুলোতে বাজবে?',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: BanglaUtils.bdWeekOrder.map((day) {
                final selected = _days.contains(day);
                return FilterChip(
                  label: Text(BanglaUtils.dayShortBn(day)),
                  selected: selected,
                  onSelected: (val) {
                    setState(() {
                      if (val) {
                        _days.add(day);
                      } else if (_days.length > 1) {
                        _days.remove(day);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  'প্রস্তুতি এলার্ম (আগে):',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const Spacer(),
                DropdownButton<int>(
                  value: _preAlarm,
                  items: const [0, 5, 10, 15, 20, 30]
                      .map(
                        (m) => DropdownMenuItem(
                          value: m,
                          child: Text(
                            m == 0
                                ? 'বন্ধ'
                                : '${BanglaUtils.toBanglaDigits(m)} মিনিট আগে',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _preAlarm = v);
                  },
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('অংক সমাধান করে এলার্ম বন্ধ করুন'),
              subtitle: const Text('ফজর বা গুরুত্বপূর্ণ পড়ায় ঘুম ভাঙাতে দারুণ'),
              value: _mathChallenge,
              onChanged: (v) => setState(() => _mathChallenge = v),
            ),
            const SizedBox(height: 6),
            Text(
              'কোন প্রোফাইল মোডে চালু থাকবে?',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: AlarmProfile.values.map((profile) {
                final selected = _profiles.contains(profile.id);
                return FilterChip(
                  label: Text(profile.titleBn),
                  selected: selected,
                  onSelected: (v) {
                    setState(() {
                      if (v) {
                        _profiles.add(profile.id);
                      } else {
                        _profiles.remove(profile.id);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: 'নোট (ঐচ্ছিক)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _save,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                backgroundColor: cs.primary,
              ),
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('এলার্ম সংরক্ষণ করুন'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimePickerCard extends StatelessWidget {
  const _TimePickerCard({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cs.outlineVariant),
          color: cs.surfaceContainerLowest,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.access_time_rounded, size: 18, color: cs.primary),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    value,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
