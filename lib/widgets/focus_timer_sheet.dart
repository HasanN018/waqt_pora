import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/bangla_utils.dart';

/// Shows an offline Pomodoro / study focus countdown sheet for a subject.
Future<void> showFocusTimerSheet(
  BuildContext context, {
  required String subjectTitle,
  int defaultMinutes = 25,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => _FocusTimerSheet(
      subjectTitle: subjectTitle,
      defaultMinutes: defaultMinutes,
    ),
  );
}

class _FocusTimerSheet extends StatefulWidget {
  const _FocusTimerSheet({
    required this.subjectTitle,
    required this.defaultMinutes,
  });

  final String subjectTitle;
  final int defaultMinutes;

  @override
  State<_FocusTimerSheet> createState() => _FocusTimerSheetState();
}

class _FocusTimerSheetState extends State<_FocusTimerSheet> {
  Timer? _timer;
  late int _selectedMinutes;
  late int _remainingSeconds;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    _selectedMinutes = widget.defaultMinutes;
    _remainingSeconds = _selectedMinutes * 60;
  }

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_remainingSeconds <= 1) {
        t.cancel();
        if (mounted) {
          setState(() {
            _remainingSeconds = 0;
            _running = false;
          });
        }
      } else if (mounted) {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _selectDuration(int minutes) {
    _timer?.cancel();
    setState(() {
      _running = false;
      _selectedMinutes = minutes;
      _remainingSeconds = minutes * 60;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final progress = _selectedMinutes == 0
        ? 0.0
        : 1.0 - (_remainingSeconds / (_selectedMinutes * 60));
    final mm = _remainingSeconds ~/ 60;
    final ss = _remainingSeconds % 60;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'ফোকাস টাইমার • ${widget.subjectTitle}',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 170,
            height: 170,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  strokeWidth: 10,
                  backgroundColor: cs.surfaceContainerHighest,
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${BanglaUtils.toBanglaDigits(BanglaUtils.pad2(mm))}:${BanglaUtils.toBanglaDigits(BanglaUtils.pad2(ss))}',
                        style:
                            Theme.of(context).textTheme.headlineLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                      ),
                      Text(
                        _remainingSeconds == 0
                            ? 'সময় শেষ! বিরতি নিন'
                            : (_running ? 'মনোযোগ দিয়ে পড়ুন' : 'শুরু করতে ট্যাপ করুন'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: [15, 25, 45, 60].map((m) {
              return ChoiceChip(
                label: Text('${BanglaUtils.toBanglaDigits(m)} মি.'),
                selected: _selectedMinutes == m,
                onSelected: (_) => _selectDuration(m),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: () => _selectDuration(_selectedMinutes),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('রিসেট'),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: _toggle,
                icon: Icon(_running ? Icons.pause_rounded : Icons.play_arrow_rounded),
                label: Text(_running ? 'বিরতি' : 'শুরু করুন'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
