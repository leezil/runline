import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:runline/features/running/history/running_history_repository.dart';

import 'fake_running_history.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(() {
    // Explicit test dependency: no device storage or generated GPS positions.
    final repository = FakeRunningHistory();
    RunningHistory.open = () async => repository;
    // 폰 저장값(이번 주 목표·알림 설정 등)도 테스트마다 비운다.
    SharedPreferences.setMockInitialValues({});
  });
  await testMain();
}
