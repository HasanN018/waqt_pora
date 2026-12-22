import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/alarm_item.dart';
import 'bangla_utils.dart';

/// Offline local alarm scheduler using `flutter_local_notifications` with
/// exact allow-while-idle alarms on Android.
class AlarmScheduler {
  AlarmScheduler._();

  static final AlarmScheduler instance = AlarmScheduler._();
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  static const String _prayerChannelId = 'waqt_pora_prayer_alarms';
  static const String _studyChannelId = 'waqt_pora_study_alarms';
  static const String _preAlarmChannelId = 'waqt_pora_pre_alarms';

  Future<void> initialize() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    // Default safely to Bangladesh Standard Time when no platform tz plugin is used.
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Dhaka'));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidSettings);

    try {
      await _plugin.initialize(settings: settings);
    } catch (e) {
      debugPrint('Notification init skipped: $e');
    }

    _initialized = true;
  }

  Future<void> requestPermissions() async {
    await initialize();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;
    try {
      await android.requestNotificationsPermission();
      await android.requestExactAlarmsPermission();
      await android.requestFullScreenIntentPermission();
    } catch (e) {
      debugPrint('Permission request error: $e');
    }
  }

  /// Cancels old alarms and reschedules all enabled alarms for the week.
  Future<int> syncAlarms(List<AlarmItem> items) async {
    await initialize();
    if (kIsWeb) return 0;

    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('Cancel all alarms failed: $e');
      return 0;
    }

    int scheduledCount = 0;
    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      if (!item.isEnabled) continue;

      final isPrayer = item.category == AlarmCategory.prayer;
      final channelId = isPrayer ? _prayerChannelId : _studyChannelId;
      final channelName =
          isPrayer ? 'নামাজের এলার্ম' : 'পড়ার রুটিন এলার্ম';
      final channelDesc = isPrayer
          ? 'নামাজের ওয়াক্ত ও জামাতের সময় এলার্ম'
          : 'পড়ার রুটিন অনুযায়ী বিষয়ের এলার্ম';

      final mainDetails = NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: channelDesc,
          importance: Importance.max,
          priority: Priority.high,
          fullScreenIntent: isPrayer || item.mathChallenge,
          category: AndroidNotificationCategory.alarm,
          playSound: true,
          enableVibration: true,
          visibility: NotificationVisibility.public,
        ),
      );

      final preDetails = const NotificationDetails(
        android: AndroidNotificationDetails(
          _preAlarmChannelId,
          'প্রস্তুতি রিমাইন্ডার',
          channelDescription: 'নামাজ বা পড়া শুরুর আগের হালকা রিমাইন্ডার',
          importance: Importance.high,
          priority: Priority.defaultPriority,
          playSound: true,
        ),
      );

      final days = item.daysOfWeek.isEmpty
          ? const [1, 2, 3, 4, 5, 6, 7]
          : item.daysOfWeek;

      for (final weekday in days) {
        final baseId = 1000 + (i * 20) + weekday;
        final mainTime = _nextInstanceOfWeekdayTime(weekday, item.triggerMinutes);
        final body = isPrayer
            ? (item.alarmTarget == PrayerAlarmTarget.jamat
                ? 'এখন ${item.title}-এর জামাতের সময় হয়েছে।'
                : 'এখন ${item.title}-এর ওয়াক্ত শুরু হয়েছে।')
            : 'এখন “${item.title}” পড়ার সময় (${item.timeRangeLabelBn})।';

        try {
          await _plugin.zonedSchedule(
            id: baseId,
            title: isPrayer ? '🕌 ${item.title}' : '📚 ${item.title}',
            body: body,
            scheduledDate: mainTime,
            notificationDetails: mainDetails,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          );
          scheduledCount++;
        } catch (e) {
          debugPrint('Schedule failed for ${item.title}: $e');
        }

        if (item.preAlarmMinutes > 0) {
          final preMinutes =
              ((item.triggerMinutes - item.preAlarmMinutes) % 1440 + 1440) % 1440;
          final preWeekday =
              item.triggerMinutes - item.preAlarmMinutes < 0
                  ? (weekday == 1 ? 7 : weekday - 1)
                  : weekday;
          final preTime = _nextInstanceOfWeekdayTime(preWeekday, preMinutes);
          try {
            await _plugin.zonedSchedule(
              id: baseId + 10,
              title: 'প্রস্তুতি: ${item.title}',
              body:
                  '${BanglaUtils.toBanglaDigits(item.preAlarmMinutes)} মিনিট পর ${item.title} (${BanglaUtils.formatTimeBn(item.triggerMinutes)})।',
              scheduledDate: preTime,
              notificationDetails: preDetails,
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
              matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
            );
          } catch (e) {
            debugPrint('Pre-alarm schedule failed: $e');
          }
        }
      }
    }
    return scheduledCount;
  }

  Future<void> showTestNotification() async {
    await initialize();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _prayerChannelId,
        'নামাজের এলার্ম',
        channelDescription: 'টেস্ট এলার্ম নোটিফিকেশন',
        importance: Importance.max,
        priority: Priority.high,
        category: AndroidNotificationCategory.alarm,
      ),
    );
    await _plugin.show(
      id: 99999,
      title: '🔔 ওয়াক্ত ও পড়া — টেস্ট এলার্ম',
      body: 'আপনার ফোনে অফলাইন এলার্ম সিস্টেম সঠিকভাবে কাজ করছে।',
      notificationDetails: details,
    );
  }

  tz.TZDateTime _nextInstanceOfWeekdayTime(int weekday, int minutesFromMidnight) {
    final now = tz.TZDateTime.now(tz.local);
    final hour = minutesFromMidnight ~/ 60;
    final minute = minutesFromMidnight % 60;
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);

    while (scheduled.weekday != weekday || !scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
