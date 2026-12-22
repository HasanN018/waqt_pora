import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../services/bangla_utils.dart';

/// Shows a gentle math challenge dialog used to dismiss Fajr/important alarms.
Future<bool> showMathChallengeDialog(
  BuildContext context, {
  String alarmTitle = 'ফজর',
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _MathChallengeDialog(alarmTitle: alarmTitle),
  );
  return result ?? false;
}

class _MathChallengeDialog extends StatefulWidget {
  const _MathChallengeDialog({required this.alarmTitle});

  final String alarmTitle;

  @override
  State<_MathChallengeDialog> createState() => _MathChallengeDialogState();
}

class _MathChallengeDialogState extends State<_MathChallengeDialog> {
  final _random = Random();
  final _controller = TextEditingController();
  late int _a;
  late int _b;
  late bool _isAdd;
  String? _error;

  @override
  void initState() {
    super.initState();
    _generate();
  }

  void _generate() {
    _isAdd = _random.nextBool();
    if (_isAdd) {
      _a = 12 + _random.nextInt(35);
      _b = 7 + _random.nextInt(28);
    } else {
      _a = 25 + _random.nextInt(40);
      _b = 6 + _random.nextInt(18);
    }
    _controller.clear();
    _error = null;
  }

  int get _expected => _isAdd ? _a + _b : _a - _b;

  void _submit() {
    final normalized = BanglaUtils.toEnglishDigits(_controller.text.trim());
    final value = int.tryParse(normalized);
    if (value == _expected) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _error = 'সঠিক উত্তর হয়নি, আবার চেষ্টা করুন!';
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final op = _isAdd ? '+' : '−';
    return AlertDialog(
      icon: Icon(Icons.alarm_on_rounded, color: cs.primary, size: 36),
      title: Text('${widget.alarmTitle} এলার্ম বন্ধ করুন'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'ঘুম কাটাতে নিচের সহজ হিসাবটির উত্তর দিন:',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
            decoration: BoxDecoration(
              color: cs.primaryContainer.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              '${BanglaUtils.toBanglaDigits(_a)} $op ${BanglaUtils.toBanglaDigits(_b)} = ?',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: cs.onPrimaryContainer,
                  ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            textAlign: TextAlign.center,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              hintText: 'উত্তর লিখুন (বাংলা বা ইংরেজি)',
              errorText: _error,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => setState(_generate),
          child: const Text('নতুন প্রশ্ন'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('এলার্ম বন্ধ করুন'),
        ),
      ],
    );
  }
}
