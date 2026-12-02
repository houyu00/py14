import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// 每日提醒。安卓用系统的本地定时通知，不依赖服务端推送。
/// Windows 端暂不注册通知（通知中心接入见 docs/BUILD.md）。
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// Windows / Web 上不接本地通知，设置页据此置灰开关。
  bool get supported => _ready;

  static const _channelId = 'daily_reminder';
  static const _channelName = '每日学习提醒';

  Future<void> init() async {
    if (kIsWeb || !Platform.isAndroid) return;
    tzdata.initializeTimeZones();
    // 应用面向国内用户；如需按系统时区，可加 flutter_timezone 后换成 tz.local
    tz.setLocalLocation(tz.getLocation('Asia/Shanghai'));
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(settings);
    _ready = true;
  }

  Future<void> requestPermission() async {
    if (!_ready) return;
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
  }

  Future<void> scheduleDaily(int hour, int minute) async {
    if (!_ready) return;
    await cancel();
    final now = tz.TZDateTime.now(tz.local);
    var next = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      1001,
      '今天的 Python 任务还没打卡',
      '花 40 分钟过一遍，别断了连续天数。',
      next,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: '每天固定时间提醒学习',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancel() async {
    if (!_ready) return;
    await _plugin.cancel(1001);
  }
}
