import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models/alarm_item.dart';
import '../services/bangla_utils.dart';
import '../services/ocr_service.dart';
import '../services/prayer_calculator.dart';
import '../services/storage_service.dart';
import '../services/timetable_parser.dart';
import '../widgets/alarm_edit_sheet.dart';

/// 100% Zero-API, Offline Image Scanner (Tesseract OCR `ben+eng`),
/// Text/JSON Importer, and Offline District Prayer Time Generator.
class ScanScreen extends StatefulWidget {
  const ScanScreen({
    super.key,
    required this.prayerSettings,
    required this.onImportAlarms,
  });

  final PrayerSettings prayerSettings;
  final ValueChanged<List<AlarmItem>> onImportAlarms;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _picker = ImagePicker();
  final _pasteController = TextEditingController();

  AlarmCategory? _mode; // null = auto detect
  OcrLanguageOption _ocrLanguage = OcrLanguageOption.banglaAndEnglish;
  bool _enhanceImage = true;
  bool _binarize = false;
  bool _isScanning = false;

  String? _selectedImagePath;
  String _rawOcrText = '';
  String? _errorText;
  List<AlarmItem> _candidates = [];
  Set<String> _selectedIds = {};

  @override
  void dispose() {
    _pasteController.dispose();
    super.dispose();
  }

  Future<void> _pickAndScan(ImageSource source) async {
    try {
      final file = await _picker.pickImage(source: source, imageQuality: 92);
      if (file == null) return;
      setState(() {
        _selectedImagePath = file.path;
        _isScanning = true;
        _errorText = null;
        _rawOcrText = '';
        _candidates = [];
      });

      final text = await OcrService.extractTextFromImage(
        file.path,
        language: _ocrLanguage,
        enhanceImage: _enhanceImage,
        highContrastBinarize: _binarize,
      );

      final parsed = TimetableParser.parse(text, preferredCategory: _mode);
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _rawOcrText = text;
        _pasteController.text = text;
        _candidates = parsed.items;
        _selectedIds = parsed.items.map((e) => e.id).toSet();
        if (parsed.items.isEmpty) {
          _errorText =
              'ছবি থেকে সরাসরি সময় পড়া যায়নি। নিচের টেক্সট বক্সে OCR লেখা দেখে একটু ঠিক করে আবার “টেক্সট থেকে বের করুন” চাপুন।';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _errorText =
            'অফলাইন OCR চালাতে সমস্যা হয়েছে। চাইলে ছবিটির লেখা নিচে পেস্ট করেও বা জেলা বেছে নিয়ে এলার্ম তৈরি করতে পারেন। ($e)';
      });
    }
  }

  void _parseFromTextBox() {
    final text = _pasteController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('আগে রুটিন লেখা বা শেয়ার করা JSON কোড পেস্ট করুন।'),
        ),
      );
      return;
    }

    // Try JSON share import first (zero OCR errors!).
    if (text.startsWith('{') || text.startsWith('[')) {
      try {
        final imported = StorageService.decodeSharePayload(text);
        setState(() {
          _errorText = null;
          _candidates = imported;
          _selectedIds = imported.map((e) => e.id).toSet();
        });
        return;
      } catch (_) {
        // Fall through to natural text parsing.
      }
    }

    final parsed = TimetableParser.parse(text, preferredCategory: _mode);
    setState(() {
      _rawOcrText = text;
      _errorText = parsed.items.isEmpty
          ? 'কোনো নামাজ বা পড়ার সময় পাওয়া যায়নি। উদাহরণ: “ফজর ৫:১০ ৫:৩০” বা “রবিবার ৭:৩০-৯:০০ গণিত”।'
          : null;
      _candidates = parsed.items;
      _selectedIds = parsed.items.map((e) => e.id).toSet();
    });
  }

  void _generateOfflineCityPrayers() {
    final generated = PrayerCalculator.generateForDate(
      DateTime.now(),
      widget.prayerSettings,
    );
    final city = PrayerCalculator.cityById(widget.prayerSettings.cityId);
    setState(() {
      _errorText = null;
      _candidates = generated;
      _selectedIds = generated
          .where((e) => e.prayerKey != 'sunrise')
          .map((e) => e.id)
          .toSet();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${city.nameBn}-এর আজকের অফলাইন নামাজের সময় তৈরি হয়েছে!'),
      ),
    );
  }

  void _loadDemoSample() {
    const sample = '''ফজর ০৫:১০ ০৫:৩০
যোহর ১২:১৫ ০১:১৫
আসর ০৪:১০ ০৪:২৫
মাগরিব ০৫:২৫ ০৫:৩০
এশা ০৬:৪৫ ০৮:০০
রবিবার ০৭:০০ - ০৮:১৫ ইংরেজি
সোম ০৭:৩০ - ০৯:০০ গণিত
মঙ্গল বিকাল ৪:০০ - ৫:১৫ পদার্থবিজ্ঞান''';
    _pasteController.text = sample;
    _parseFromTextBox();
  }

  Future<void> _editCandidate(AlarmItem item) async {
    final updated = await showAlarmEditSheet(context, existing: item);
    if (updated == null) return;
    setState(() {
      _candidates = _candidates
          .map((e) => e.id == item.id ? updated : e)
          .toList();
    });
  }

  void _saveSelected() {
    final chosen =
        _candidates.where((e) => _selectedIds.contains(e.id)).toList();
    if (chosen.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('অন্তত একটি এলার্ম টিক দিন।')),
      );
      return;
    }
    widget.onImportAlarms(chosen);
    setState(() {
      _candidates = [];
      _selectedIds = {};
      _selectedImagePath = null;
      _rawOcrText = '';
      _pasteController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final city = PrayerCalculator.cityById(widget.prayerSettings.cityId);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
      children: [
        // Zero-API Banner
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cs.primaryContainer.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: cs.primary.withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              Icon(Icons.verified_user_outlined, color: cs.primary, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '১০০% অফলাইন OCR • কোনো API নেই',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: cs.onPrimaryContainer,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Tesseract (`ben+eng`) সরাসরি আপনার ফোনেই কাজ করে। কোনো খরচ বা ইন্টারনেট ছাড়াই ওপেন-সোর্স ব্যবহার।',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: cs.onPrimaryContainer.withValues(alpha: 0.85),
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        Text(
          'কী স্ক্যান করতে চান?',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 8),
        SegmentedButton<AlarmCategory?>(
          segments: const [
            ButtonSegment(value: null, label: Text('স্বয়ংক্রিয়')),
            ButtonSegment(value: AlarmCategory.prayer, label: Text('নামাজ')),
            ButtonSegment(value: AlarmCategory.study, label: Text('রুটিন')),
          ],
          selected: {_mode},
          onSelectionChanged: (sel) => setState(() => _mode = sel.first),
        ),
        const SizedBox(height: 12),

        // OCR options card
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.7)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'OCR ভাষা:',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<OcrLanguageOption>(
                          value: _ocrLanguage,
                          isExpanded: true,
                          items: OcrLanguageOption.values
                              .map(
                                (lang) => DropdownMenuItem(
                                  value: lang,
                                  child: Text(lang.labelBn),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _ocrLanguage = v);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: const Text('ছবি পরিষ্কার করে পড়ুন (Enhance)'),
                  subtitle: const Text('অস্পষ্ট বা অন্ধকার ছবিতে নির্ভুলতা বাড়ায়'),
                  value: _enhanceImage,
                  onChanged: (v) => setState(() => _enhanceImage = v),
                ),
                if (_enhanceImage)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text('হাই-কনট্রাস্ট সাদা-কালো মোড'),
                    subtitle: const Text('প্রিন্ট করা টেবিল/ক্যালেন্ডারের জন্য সেরা'),
                    value: _binarize,
                    onChanged: (v) => setState(() => _binarize = v),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _isScanning
                            ? null
                            : () => _pickAndScan(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_rounded),
                        label: const Text('ছবি তুলুন'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: _isScanning
                            ? null
                            : () => _pickAndScan(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_rounded),
                        label: const Text('গ্যালারি'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Quick zero-OCR alternatives
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _generateOfflineCityPrayers,
                icon: const Icon(Icons.location_on_outlined),
                label: Text('${city.nameBn} অটো সময়'),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: _loadDemoSample,
              icon: const Icon(Icons.auto_awesome_outlined),
              label: const Text('ডেমো টেস্ট'),
            ),
          ],
        ),

        if (_isScanning) ...[
          const SizedBox(height: 20),
          const Center(
            child: Column(
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 10),
                Text('অফলাইনে ছবি পড়া হচ্ছে...'),
              ],
            ),
          ),
        ],

        if (_selectedImagePath != null && !_isScanning) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.file(
              File(_selectedImagePath!),
              height: 150,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ],

        if (_errorText != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.errorContainer.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              _errorText!,
              style: TextStyle(color: cs.onErrorContainer, fontSize: 13),
            ),
          ),
        ],

        // Review extracted items BEFORE saving
        if (_candidates.isNotEmpty) ...[
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'যাচাই করে বাছাই করুন (${BanglaUtils.toBanglaDigits(_selectedIds.length)}/${BanglaUtils.toBanglaDigits(_candidates.length)})',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    if (_selectedIds.length == _candidates.length) {
                      _selectedIds.clear();
                    } else {
                      _selectedIds = _candidates.map((e) => e.id).toSet();
                    }
                  });
                },
                child: Text(
                  _selectedIds.length == _candidates.length
                      ? 'সব আনচেক'
                      : 'সব সিলেক্ট',
                ),
              ),
            ],
          ),
          ..._candidates.map((item) {
            final checked = _selectedIds.contains(item.id);
            final isPrayer = item.category == AlarmCategory.prayer;
            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: checked ? cs.primary : cs.outlineVariant,
                ),
              ),
              child: CheckboxListTile(
                value: checked,
                onChanged: (v) {
                  setState(() {
                    if (v == true) {
                      _selectedIds.add(item.id);
                    } else {
                      _selectedIds.remove(item.id);
                    }
                  });
                },
                title: Text(
                  '${isPrayer ? '🕌' : '📚'} ${item.title}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${item.timeRangeLabelBn} • ${BanglaUtils.formatDaysSummaryBn(item.daysOfWeek)}',
                ),
                secondary: IconButton(
                  tooltip: 'সময় ঠিক করুন',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _editCandidate(item),
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _saveSelected,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.alarm_add_rounded),
            label: Text(
              'বাছাই করা ${BanglaUtils.toBanglaDigits(_selectedIds.length)}টি এলার্ম সেভ করুন',
            ),
          ),
        ],

        const SizedBox(height: 18),
        Text(
          'টেক্সট বা শেয়ার করা JSON কোড পেস্ট করুন',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _pasteController,
          maxLines: 5,
          decoration: InputDecoration(
            hintText:
                'উদাহরণ:\nফজর ০৫:১০ ০৫:৩০\nরবিবার ০৭:০০ - ০৮:১৫ ইংরেজি\n(অথবা বন্ধুর পাঠানো JSON কোড)',
            border: const OutlineInputBorder(),
            helperText: _rawOcrText.isEmpty
                ? 'ছবি ছাড়াই লেখা বা JSON পেস্ট করে ১০০% নির্ভুল এলার্ম বানানো যায়।'
                : 'OCR থেকে পাওয়া লেখা — ভুল থাকলে এখানেই ঠিক করে আবার পার্স করুন।',
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.tonalIcon(
          onPressed: _parseFromTextBox,
          icon: const Icon(Icons.rule_rounded),
          label: const Text('টেক্সট / JSON থেকে সময় বের করুন'),
        ),
      ],
    );
  }
}
