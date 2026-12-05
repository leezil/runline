import 'running_record.dart';

/// 통계(홈 주간 목표, 활동 요약·달력)에 넣는 최소 거리 (0.1km).
///
/// 이보다 짧은 기록은 지우지 않고 목록에는 그대로 보이지만,
/// 거리·횟수·평균·달력 색 계산에서는 뺀다.
const minStatsRunMeters = 100.0;

/// [record]를 통계 계산에 넣을지.
bool countsInStats(RunningRecord record) =>
    record.distanceMeters >= minStatsRunMeters;
