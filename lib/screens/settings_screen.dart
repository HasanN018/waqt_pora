import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/alarm_item.dart';
import '../services/alarm_scheduler.dart';
import '../services/bangla_utils.dart';
import '../services/prayer_calculator.dart';
import '../services/storage_service.dart';
import '../widgets/math_challenge_dialog.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.items,
    required this.prayerSettings,
    required this.darkMode,
    required this.onUpdatePrayerSettings,
    required this.onToggleDarkMode,
    required this.onRecalculatePrayers,
    required this.onResetDemo,
  });

  final List<AlarmItem> items;
  final PrayerSettings prayerSettings;
  final bool darkMode;
  final ValueChanged<PrayerSettings> onUpdatePrayerSettings;
  final ValueChanged<bool> onToggleDarkMode;
  final VoidCallback onRecalculatePrayers;
  final VoidCallback onResetDemo;

  void _showQrExport(BuildContext context) {
    final payload = StorageService.encodeSharePayload(items);
    final canRenderQr = payload.length <= 2400;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('রুটিন শেয়ার করুন (অফলাইন)'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (canRenderQr) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: QrImageView(
                    data: payload,
                    version: QrVersions.auto,
                    size: 200,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'বন্ধু বা ক্লাসের সবাইকে JSON কোডটি কপি করে দিন—স্ক্যান ট্যাবে পেস্ট করলেই ভুল ছাড়া একই এলার্ম সেট হয়ে যাবে!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12),
                ),
              ] else ...[
                const Text(
                  'রুটিনটি বড় হওয়ায় QR কোডে ধরেনি, নিচের বাটনে JSON কোডটি কপি করে শেয়ার করুন।',
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('বন্ধ করুন'),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: payload));
              if (ctx.mounted) {
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('রুটিনের JSON কোড কপি হয়েছে!'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: const Text('JSON কপি'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
      children: [
        Text(
          'অফলাইন নামাজের সময় গণনা',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.primary,
              ),
        ),
        const SizedBox(height: 8),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.7)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_city_rounded),
                    const SizedBox(width: 10),
                    const Text('জেলা / শহর'),
                    const Spacer(),
                    DropdownButton<String>(
                      value: prayerSettings.cityId,
                      items: PrayerCalculator.cities
                          .map(
                            (city) => DropdownMenuItem(
                              value: city.id,
                              child: Text(city.nameBn),
                            ),
                          )
                          .toList(),
                      onChanged: (id) {
                        if (id != null) {
                          onUpdatePrayerSettings(
                            prayerSettings.copyWith(cityId: id),
                          );
                        }
                      },
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('হানাফি মাজহাব (আসর)'),
                  subtitle: const Text('বাংলাদেশে সাধারণত হানাফি হিসাব প্রচলিত'),
                  value: prayerSettings.hanafiAsr,
                  onChanged: (v) => onUpdatePrayerSettings(
                    prayerSettings.copyWith(hanafiAsr: v),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('ডিফল্টভাবে জামাতের এলার্ম'),
                  subtitle: const Text('নতুন সময় তৈরিতে আজানের বদলে জামাত'),
                  value: prayerSettings.useJamatByDefault,
                  onChanged: (v) => onUpdatePrayerSettings(
                    prayerSettings.copyWith(useJamatByDefault: v),
                  ),
                ),
                Row(
                  children: [
                    const Text('আজান থেকে জামাতের ব্যবধান'),
                    const Spacer(),
                    DropdownButton<int>(
                      value: prayerSettings.defaultJamatOffset,
                      items: const [5, 10, 15, 20, 25, 30]
                          .map(
                            (m) => DropdownMenuItem(
                              value: m,
                              child: Text('${BanglaUtils.toBanglaDigits(m)} মি.'),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          onUpdatePrayerSettings(
                            prayerSettings.copyWith(defaultJamatOffset: v),
                          );
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: onRecalculatePrayers,
                    icon: const Icon(Icons.sync_rounded),
                    label: const Text('আজকের নামাজের সময় রিফ্রেশ করুন'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        Text(
          'এলার্ম ও অ্যাপ সেটিংস',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.primary,
              ),
        ),
        const SizedBox(height: 8),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.7)),
          ),
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: const Text('ডার্ক মোড'),
                value: darkMode,
                onChanged: onToggleDarkMode,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.notifications_active_outlined),
                title: const Text('টেস্ট এলার্ম বাজান'),
                subtitle: const Text('ফোনে নোটিফিকেশন ও সাউন্ড কাজ করছে কিনা দেখুন'),
                onTap: () async {
                  await AlarmScheduler.instance.requestPermissions();
                  await AlarmScheduler.instance.showTestNotification();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('টেস্ট নোটিফিকেশন পাঠানো হয়েছে!'),
                      ),
                    );
                  }
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.calculate_outlined),
                title: const Text('ফজর অংক চ্যালেঞ্জ টেস্ট করুন'),
                subtitle: const Text('ঘুমে এলার্ম বন্ধ না হওয়ার ফিচার ডেমো'),
                onTap: () => showMathChallengeDialog(context, alarmTitle: 'ফজর'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.qr_code_2_rounded),
                title: const Text('QR / JSON দিয়ে রুটিন শেয়ার'),
                subtitle: const Text('ইন্টারনেট ছাড়াই বন্ধুদের সাথে রুটিন ভাগ করুন'),
                onTap: () => _showQrExport(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.restart_alt_rounded, color: cs.error),
                title: const Text('নমুনা রুটিন রিসেট করুন'),
                onTap: onResetDemo,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        Text(
          'এলার্ম মিস না করার টিপস (Android)',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.primary,
              ),
        ),
        const SizedBox(height: 8),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.7)),
          ),
          child: const Padding(
            padding: EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '• Xiaomi / Redmi / Poco: App Info → Battery saver → “No restrictions” এবং Autostart চালু করুন।',
                  style: TextStyle(fontSize: 13),
                ),
                SizedBox(height: 6),
                Text(
                  '• Realme / Oppo / Vivo: Battery optimization থেকে “ওয়াক্ত ও পড়া” বাদ দিন এবং Background activity অনুমতি দিন।',
                  style: TextStyle(fontSize: 13),
                ),
                SizedBox(height: 6),
                Text(
                  '• Samsung: Battery → Unrestricted এবং Alarms & reminders পারমিশন চালু রাখুন।',
                  style: TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cs.primaryContainer.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ওপেন-সোর্স প্রতিশ্রুতি (Zero API)',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 4),
              Text(
                'এই অ্যাপে কোনো Gemini/OpenAI/ক্লাউড API কী নেই। Tesseract OCR (`ben+eng`), Adhan গণনা, এবং Local Notifications — সবকিছু সম্পূর্ণ ফ্রি ও অফলাইনে আপনার ফোনেই চলে।',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
