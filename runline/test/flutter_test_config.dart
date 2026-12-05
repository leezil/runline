import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:runline/app/app_preferences.dart';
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
    // 앱 언어는 기기 설정을 따르므로 테스트 기기 언어를 한국어로 둔다.
    AppPreferences.reset();
    TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .localesTestValue = const [Locale('ko', 'KR')];
  });
  await testMain();
}
