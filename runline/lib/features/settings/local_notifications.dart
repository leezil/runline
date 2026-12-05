import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../app/app_preferences.dart';
import '../../app/app_strings.dart';
import 'settings_data.dart';

/// 러닝 리마인더·주간 리포트 폰 알림. 화면은 이 인터페이스만 쓰고, 테스트는 가짜로 바꾼다.
abstract class RunningReminders {
  /// 이 기기에서 폰 알림을 보낼 수 있는지 (Android만).
  bool get supported;

  /// 알림 권한을 묻는다. 허용됐거나 물을 필요가 없으면 true.
  Future<bool> requestPermission();

  /// [settings]대로 예약을 다시 맞춘다 (꺼진 알림은 지운다).
  Future<void> apply(NotificationSettings settings);
}

/// flutter_local_notifications로 폰 안에서 예약하는 알림 (서버 없음).
///
/// - 러닝 리마인더: 매일 고른 시간
/// - 주간 리포트: 매주 월요일 오전 9시
///
/// 정확한 시각 알람 권한을 따로 받지 않도록 inexact 예약을 쓴다 (몇 분 늦을 수 있음).
/// Android에서만 동작하고, 웹·테스트에서는 아무것도 하지 않는다.
class LocalRunningReminders implements RunningReminders {
  LocalRunningReminders({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static final instance = LocalRunningReminders();

  static const remindId = 1001, reportId = 1002;
  static const reportWeekday = DateTime.monday, reportHour = 9;

  final FlutterLocalNotificationsPlugin _plugin;
  Future<bool>? _ready;

  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  bool get supported => isAndroid;

  Future<bool> _init() => _ready ??= () async {
    if (!supported) return false;
    try {
      tz_data.initializeTimeZones();
      try {
        final zone = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(zone.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('Asia/Seoul'));
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      return true;
    } catch (_) {
      _ready = null;
      return false;
    }
  }();

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> requestPermission() async {
    if (!await _init()) return false;
    try {
      // Android 12 이하는 null (설치할 때 이미 허용).
      return await _android?.requestNotificationsPermission() ?? true;
    } catch (_) {
      return false;
    }
  }

  /// 앱을 켤 때 저장된 설정대로 예약을 다시 맞춘다.
  Future<void> restore() async {
    if (!supported) return;
    await apply(await NotificationSettingsStore.load());
  }

  @override
  Future<void> apply(NotificationSettings settings) async {
    if (!await _init()) return;
    final strings = AppStrings(
      AppPreferences.locale ??
          AppStrings.resolve(PlatformDispatcher.instance.locales),
    );
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'running_reminder',
        strings.tr('러닝 알림'),
        channelDescription: strings.tr('러닝 리마인더와 주간 리포트'),
      ),
    );
    try {
      await _plugin.cancel(id: remindId);
      await _plugin.cancel(id: reportId);
      final now = tz.TZDateTime.now(tz.local);
      if (settings.all && settings.remind) {
        final (hour, minute) =
            NotificationSettings.remindClock[settings.remindTime] ?? (19, 0);
        await _plugin.zonedSchedule(
          id: remindId,
          title: strings.tr('달리러 갈 시간이에요'),
          body: strings.tr('오늘도 가볍게 한 바퀴 달려볼까요?'),
          scheduledDate: nextTime(now, hour: hour, minute: minute),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }
      if (settings.all && settings.report) {
        await _plugin.zonedSchedule(
          id: reportId,
          title: strings.tr('주간 리포트'),
          body: strings.tr('지난주 러닝 기록을 확인해 보세요.'),
          scheduledDate: nextTime(
            now,
            hour: reportHour,
            minute: 0,
            weekday: reportWeekday,
          ),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      }
    } catch (_) {
      // 알림 예약 실패는 설정 저장을 막지 않는다.
    }
  }

  /// [now] 다음에 오는 hour:minute (weekday가 있으면 그 요일).
  @visibleForTesting
  static tz.TZDateTime nextTime(
    tz.TZDateTime now, {
    required int hour,
    required int minute,
    int? weekday,
  }) {
    var next = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    while (!next.isAfter(now) || (weekday != null && next.weekday != weekday)) {
      next = tz.TZDateTime(
        now.location,
        next.year,
        next.month,
        next.day + 1,
        hour,
        minute,
      );
    }
    return next;
  }
}
