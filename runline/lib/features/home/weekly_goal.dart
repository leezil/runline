import 'package:shared_preferences/shared_preferences.dart';

/// 이번 주 목표 (시안 05_weekly_goal). 폰에만 저장하고 서버로 보내지 않는다.
class WeeklyGoal {
  const WeeklyGoal({required this.km, this.days});

  /// 저장한 값이 없을 때 쓰는 기본 목표 거리.
  static const defaultKm = 20;

  /// 시트를 처음 열 때 보여줄 횟수 (시안 기본값).
  static const defaultDays = 4;

  static const minKm = 3, maxKm = 100, minDays = 1, maxDays = 7;

  static const fallback = WeeklyGoal(km: defaultKm);

  final int km;

  /// 일주일에 달릴 횟수. 한 번도 저장하지 않았으면 null.
  final int? days;

  @override
  bool operator ==(Object other) =>
      other is WeeklyGoal && other.km == km && other.days == days;

  @override
  int get hashCode => Object.hash(km, days);
}

/// 이번 주 목표를 폰(shared_preferences)에 읽고 쓴다.
abstract final class WeeklyGoalStore {
  static const kmKey = 'weekly_goal_km';
  static const daysKey = 'weekly_goal_days';

  /// 저장한 값이 없거나 읽지 못하면 기본값(20 km)을 돌려준다.
  static Future<WeeklyGoal> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final km = prefs.getInt(kmKey);
      final days = prefs.getInt(daysKey);
      return WeeklyGoal(
        km: km != null && km >= WeeklyGoal.minKm && km <= WeeklyGoal.maxKm
            ? km
            : WeeklyGoal.defaultKm,
        days:
            days != null &&
                days >= WeeklyGoal.minDays &&
                days <= WeeklyGoal.maxDays
            ? days
            : null,
      );
    } catch (_) {
      return WeeklyGoal.fallback;
    }
  }

  /// 사용자가 목표를 한 번이라도 저장했는지. 저장 전에는 기본값(20 km)을
  /// 진행 카드로 보여주지 않고 "목표를 정해볼까요?" 안내를 보여준다.
  static Future<bool> isSaved() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.containsKey(kmKey);
    } catch (_) {
      return false;
    }
  }

  static Future<void> save(WeeklyGoal goal) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(kmKey, goal.km);
    if (goal.days case final days?) await prefs.setInt(daysKey, days);
  }
}
