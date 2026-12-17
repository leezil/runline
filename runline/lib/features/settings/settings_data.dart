import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import '../running/history/running_record.dart';

/// 알림 설정 (시안 23 설정 > 알림). 폰에만 저장한다.
///
/// 러닝 리마인더·주간 리포트는 폰 자체 알림으로 예약한다 ([LocalRunningReminders]).
/// 클럽·좋아요 알림은 서버 푸시가 필요해 값만 남겨 둔다.
// TODO(settings): 클럽 공지·좋아요 푸시 알림 서버 연동
class NotificationSettings {
  const NotificationSettings({
    this.all = true,
    this.remind = true,
    this.remindTime = '오후 7:00',
    this.report = true,
    this.club = true,
    this.social = false,
  });

  static const remindTimes = ['오전 6:30', '오후 12:00', '오후 7:00', '오후 9:00'];

  /// 리마인더 시간 글자 → (시, 분).
  static const remindClock = {
    '오전 6:30': (6, 30),
    '오후 12:00': (12, 0),
    '오후 7:00': (19, 0),
    '오후 9:00': (21, 0),
  };

  final bool all, remind, report, club, social;
  final String remindTime;

  NotificationSettings copyWith({
    bool? all,
    bool? remind,
    String? remindTime,
    bool? report,
    bool? club,
    bool? social,
  }) => NotificationSettings(
    all: all ?? this.all,
    remind: remind ?? this.remind,
    remindTime: remindTime ?? this.remindTime,
    report: report ?? this.report,
    club: club ?? this.club,
    social: social ?? this.social,
  );
}

abstract final class NotificationSettingsStore {
  static const _prefix = 'notification_';

  static Future<NotificationSettings> load() async {
    const fallback = NotificationSettings();
    try {
      final prefs = await SharedPreferences.getInstance();
      bool flag(String key, bool value) =>
          prefs.getBool('$_prefix$key') ?? value;
      final time = prefs.getString('${_prefix}remindTime');
      return NotificationSettings(
        all: flag('all', fallback.all),
        remind: flag('remind', fallback.remind),
        remindTime: NotificationSettings.remindTimes.contains(time)
            ? time!
            : fallback.remindTime,
        report: flag('report', fallback.report),
        club: flag('club', fallback.club),
        social: flag('social', fallback.social),
      );
    } catch (_) {
      return fallback;
    }
  }

  static Future<void> save(NotificationSettings value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('${_prefix}all', value.all);
    await prefs.setBool('${_prefix}remind', value.remind);
    await prefs.setString('${_prefix}remindTime', value.remindTime);
    await prefs.setBool('${_prefix}report', value.report);
    await prefs.setBool('${_prefix}club', value.club);
    await prefs.setBool('${_prefix}social', value.social);
  }
}

/// 도전 과제 하나. 진행 값은 폰에 저장된 완료 러닝 기록에서만 계산한다.
class Challenge {
  const Challenge({
    required this.title,
    required this.description,
    required this.value,
    required this.goal,
    this.unit = '',
  });

  final String title, description;

  /// 지금까지의 값 (러닝 횟수 또는 km).
  final double value;
  final double goal;

  /// 'km'이면 소수 한 자리로 보여준다. 횟수는 빈 문자열.
  final String unit;

  bool get done => value >= goal;
  double get ratio => goal <= 0 ? 0 : math.min(1, value / goal);
}

/// 완료 기록으로 계산할 수 있는 도전 과제만 만든다 (가짜 숫자 없음).
// TODO(settings): 모양별 완주(별·하트), 연속 주간 목표 달성, 클럽 러닝 참여는
// 기록에 모양·주간 목표 이력·클럽 참여 데이터가 없어 넣지 않았다.
List<Challenge> challengesFrom(Iterable<RunningRecord> records) {
  final finished = records.where((r) => r.isFinished).toList();
  final kms = finished.map((r) => r.distanceMeters / 1000);
  final longest = kms.fold<double>(0, math.max);
  final total = kms.fold<double>(0, (a, b) => a + b);
  final count = finished.length.toDouble();
  final drawings = finished.where((r) => r.courseCompleted == true).length;
  final early = finished.where((r) => r.startedAt.toLocal().hour < 6).length;
  return [
    Challenge(
      title: '첫 러닝',
      description: '러닝 1번 끝내기',
      value: math.min(count, 1),
      goal: 1,
    ),
    Challenge(
      title: '첫 그림 완성',
      description: '그림 러닝 1번 완주',
      value: math.min(drawings, 1).toDouble(),
      goal: 1,
    ),
    Challenge(
      title: '첫 5km',
      description: '한 번에 5km 달리기',
      value: longest,
      goal: 5,
      unit: 'km',
    ),
    Challenge(
      title: '10km 러너',
      description: '한 번에 10km 달리기',
      value: longest,
      goal: 10,
      unit: 'km',
    ),
    Challenge(
      title: '하프 마라토너',
      description: '한 번에 21km 달리기',
      value: longest,
      goal: 21,
      unit: 'km',
    ),
    Challenge(
      title: '꾸준한 러너',
      description: '러닝 10번 끝내기',
      value: count,
      goal: 10,
    ),
    Challenge(
      title: '누적 50km',
      description: '모든 러닝 거리 합 50km',
      value: total,
      goal: 50,
      unit: 'km',
    ),
    Challenge(
      title: '누적 100km',
      description: '모든 러닝 거리 합 100km',
      value: total,
      goal: 100,
      unit: 'km',
    ),
    Challenge(
      title: '새벽 러너',
      description: '오전 6시 전에 3번 달리기',
      value: early.toDouble(),
      goal: 3,
    ),
  ];
}
