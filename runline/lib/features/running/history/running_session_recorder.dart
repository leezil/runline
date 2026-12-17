import 'package:flutter/foundation.dart';

import '../../route_recommendation/recommended_route.dart';
import '../running_controller.dart';
import '../running_timer.dart';
import 'running_history_repository.dart';
import 'running_record.dart';

class RunningSessionRecorder extends ChangeNotifier {
  RunningSessionRecorder({
    required this.run,
    required this.repository,
    this.route,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    run.addListener(_onChange);
    _onChange();
  }
  final RunningController run;
  final RunningHistoryRepository repository;
  final RecommendedRoute? route;
  final String id = RunningRecord.newId();
  final DateTime Function() _now;
  int _revision = 0;
  Future<void> _pending = Future.value();
  bool _closed = false;
  bool _hasRecordedFinish = false;
  bool hasSaveError = false;
  RunningRecord? savedRecord;

  void _onChange() {
    if (run.timer.status == RunningStatus.finished && !_hasRecordedFinish) {
      _saveFinished();
    }
  }

  void retrySave() {
    if (run.timer.status == RunningStatus.finished) _saveFinished();
  }

  void _saveFinished() {
    if (_closed || !run.hasStarted || (_hasRecordedFinish && !hasSaveError)) {
      return;
    }
    if (run.navigation?.completed == false) return;
    _hasRecordedFinish = true;
    hasSaveError = false;
    final record = RunningRecord(
      id: id,
      startedAt: run.startedAt!,
      updatedAt: _now(),
      revision: ++_revision,
      status: RunningStatus.finished,
      activeTime: run.timer.elapsed,
      distanceMeters: run.measurement.distanceMeters,
      points: run.measurement.points,
      segmentStarts: run.measurement.segmentStarts,
      goal: run.goal,
      route: route?.canRun == true ? route : null,
      passage: run.navigation?.snapshot,
    );
    _pending = _pending
        .then((_) => repository.save(record))
        .then(
          (_) {
            RunningHistory.notifyRunCompleted();
            savedRecord = record;
            hasSaveError = false;
            if (!_closed) notifyListeners();
          },
          onError: (Object _, StackTrace stack) {
            hasSaveError = true;
            if (!_closed) notifyListeners();
          },
        );
  }

  Future<void> flush() => _pending;

  @override
  void dispose() {
    if (_closed) return;
    _saveFinished();
    _closed = true;
    run.removeListener(_onChange);
    super.dispose();
  }
}
