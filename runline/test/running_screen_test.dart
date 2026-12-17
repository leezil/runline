import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:runline/features/running/running_tabs.dart';
import 'package:kakao_map_sdk/kakao_map_sdk.dart';
import 'package:runline/app/kakao_map_bootstrap.dart';
import 'package:runline/features/running/running_screen.dart';
import 'package:runline/features/running/running_timer.dart';
import 'package:runline/features/running/running_goal.dart';
import 'package:runline/main.dart';
import 'package:runline/shared/widgets/runline_map_view.dart';

import 'fake_running_location.dart';
import 'fake_running_history.dart';

import 'package:runline/features/running/running_location.dart';

void main() {
  for (final (goal, title, headline, detail) in [
    (null, '자유 러닝', null, null),
    (
      const RunningGoal.duration(Duration(minutes: 5)),
      '시간 목표 러닝 · 5분',
      '목표 달성!',
      '5분 목표를 채웠어요',
    ),
    (
      const RunningGoal.distance(7),
      '거리 목표 러닝 · 7km',
      '0.0 / 7km',
      '다음엔 조금만 더 달려봐요',
    ),
  ]) {
    testWidgets('result shows run type and message for $goal', (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var now = Duration.zero;
      final history = FakeRunningHistory();
      await tester.pumpWidget(
        MaterialApp(
          home: RunningScreen(
            location: FakeRunningLocation(),
            history: history,
            goal: goal,
            createTimer: () => RunningTimer(now: () => now),
          ),
        ),
      );
      await tester.pump();
      now = const Duration(minutes: 6);
      await tester.pump(const Duration(minutes: 6));
      await tester.tap(find.byTooltip('종료'));
      await tester.pump();
      if (find.text('러닝 결과').evaluate().isEmpty) {
        await tester.longPress(find.byTooltip('종료'));
      }
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();

      expect(find.text('러닝 결과'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('running-mode'))).data,
        title,
      );
      final message = find.byKey(const Key('running-result-message'));
      if (headline == null) {
        // 자유 러닝은 문구 없이 기록만 보여준다.
        expect(message, findsNothing);
        expect(find.byKey(const Key('running-goal-progress')), findsNothing);
      } else {
        expect(tester.widget<Text>(message).data, headline);
        expect(find.text(detail!), findsOneWidget);
        expect(find.byKey(const Key('running-goal-progress')), findsOneWidget);
      }
      expect(find.byKey(const Key('running-result-stats')), findsOneWidget);
      // 버튼 동작은 그대로: 저장된 기록이면 기록 상세, 확인은 홈으로.
      expect(find.byKey(const Key('open-running-record')), findsOneWidget);
      expect(find.widgetWithText(FilledButton, '확인'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets(
    'Android keeps one GPS stream across screen lock and saves background points',
    (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final history = FakeRunningHistory();
      final gps = FakeRunningLocation();
      var elapsed = Duration.zero;
      late RunningTimer timer;
      await tester.pumpWidget(
        MaterialApp(
          home: RunningScreen(
            location: gps,
            history: history,
            createTimer: () => timer = RunningTimer(now: () => elapsed),
          ),
        ),
      );
      await tester.pump();
      expect(gps.subscriptions, 1);
      final now = DateTime.now();
      gps.controller.add(
        GpsPoint(37.28, 127.01, 3, now.subtract(const Duration(seconds: 5))),
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      elapsed = const Duration(seconds: 5);
      gps.controller.add(GpsPoint(37.2801, 127.01, 3, now));
      await tester.pump(const Duration(seconds: 5));
      expect(timer.status, RunningStatus.running);
      expect(history.records, isEmpty);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(gps.subscriptions, 1);
      expect(gps.cancellations, 0);
      // 러닝 중 화면(시안 10): 조작 버튼은 한 줄로 고정, 기록 페이지에 거리·시간·평균 페이스
      final finish = find.byTooltip('종료');
      expect(finish.hitTestable(), findsOneWidget);
      expect(
        tester.getCenter(find.byTooltip('일시정지')).dy,
        tester.getCenter(finish).dy,
      );
      for (final label in ['킬로미터', '시간', '평균 페이스']) {
        expect(find.text(label).hitTestable(), findsOneWidget);
      }
      await tester.tap(finish);
      await tester.pumpAndSettle();
      expect(gps.cancellations, 1);
      expect(history.records.values.single.isFinished, true);
      expect(history.records.values.single.points.length, 2);
      expect(history.records.values.single.activeTime, elapsed);
      await tester.pumpWidget(const SizedBox.shrink());
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  for (final goal in [
    const RunningGoal.distance(7),
    const RunningGoal.duration(Duration(minutes: 5)),
  ]) {
    testWidgets('$goal displays on 320px and never auto-finishes the timer', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var now = Duration.zero;
      late RunningTimer timer;
      await tester.pumpWidget(
        MaterialApp(
          home: RunningScreen(
            location: FakeRunningLocation(),
            goal: goal,
            createTimer: () => timer = RunningTimer(now: () => now),
          ),
        ),
      );
      expect(
        find.text(goal is DistanceGoal ? '오늘 목표 · 7km' : '오늘 목표 · 5분'),
        findsOneWidget,
      );
      now = const Duration(minutes: 6);
      await tester.pump(const Duration(minutes: 6));
      expect(
        timer.status,
        RunningStatus.running,
        reason: tester.widget<Text>(find.byKey(const Key('gps-status'))).data,
      );
      for (final label in ['킬로미터', '시간', '평균 페이스']) {
        expect(find.text(label).hitTestable(), findsOneWidget);
      }
      // 측정하지 않는 값은 가짜 숫자 없이 숨긴다.
      for (final label in ['칼로리', '심박수', '고도', 'BPM']) {
        expect(find.text(label), findsNothing);
      }
      // 5분 목표는 6분이 지나 달성했지만 타이머는 계속 돈다.
      expect(
        find.text(goal is DistanceGoal ? '남은 거리 7.00km' : '목표 달성! 계속 달려도 기록돼요'),
        findsOneWidget,
      );
      // 옆으로 넘겨 지도 → 구간 페이스
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await tester.pumpAndSettle();
      final map = find.byType(RunlineMapView);
      expect(map.hitTestable(), findsOneWidget);
      expect(tester.getSize(map).width, 320 - 40);
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(find.text('1km를 달리면 첫 구간 기록이 생겨요'), findsOneWidget);
      await tester.tap(find.text('기록'));
      await tester.pumpAndSettle();
      expect(find.text('06:00'), findsOneWidget);
      expect(find.text('0.00'), findsOneWidget);
      expect(find.text("--'--\""), findsOneWidget);
      await tester.tap(find.byTooltip('일시정지'));
      await tester.pump();
      expect(timer.status, RunningStatus.paused);
      await tester.tap(find.byTooltip('재개'));
      await tester.runAsync(() async {
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pumpAndSettle();
      expect(
        timer.status,
        RunningStatus.running,
        reason: tester.widget<Text>(find.byKey(const Key('gps-status'))).data,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('START pushes running UI and finish returns to the home tab', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await KakaoMapBootstrap.initialize(
      nativeAppKey: 'unit-test-input',
      abiProvider: () => 'android_x64',
    );
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    await tester.pumpWidget(const RunlineApp());
    await tester.tap(find.text('START'));
    await tester.pumpAndSettle();

    expect(find.byType(RunningScreen), findsOneWidget);
    expect(find.text('러닝 시작 준비'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('자유 러닝'), findsOneWidget);
    expect(find.text('0.00'), findsOneWidget);
    expect(find.text('00:00'), findsOneWidget);
    expect(find.text("--'--\""), findsOneWidget);
    for (final label in ['칼로리', '고도', 'BPM']) {
      expect(find.text(label), findsNothing);
    }
    expect(find.byKey(const Key('running-goal-label')), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('지도'));
    await tester.pumpAndSettle();
    final map = find.byType(RunlineMapView);
    expect(map.hitTestable(), findsOneWidget);
    expect(find.text('카카오맵은 ARM64 기기에서 확인할 수 있습니다'), findsOneWidget);
    expect(find.byType(KakaoMap, skipOffstage: false), findsNothing);
    await tester.tap(find.text('구간 페이스'));
    await tester.pumpAndSettle();
    expect(find.text('1km를 달리면 첫 구간 기록이 생겨요').hitTestable(), findsOneWidget);
    // 자유 러닝의 구간 페이스는 지금처럼 어두운 화면 색이다.
    expect(
      tester.widget<Text>(find.text('1km를 달리면 첫 구간 기록이 생겨요')).style!.color,
      RunningColors.sub,
    );
    await tester.tap(find.text('기록'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gps-status')).hitTestable(), findsOneWidget);

    await tester.tap(find.byTooltip('종료'));
    await tester.runAsync(() async {
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pumpAndSettle();
    expect(find.text('러닝 결과'), findsOneWidget);
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    expect(find.byType(RunningScreen), findsNothing);
    expect(find.byKey(const Key('home-start-button')), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );

    await tester.tap(find.text('START'));
    await tester.pumpAndSettle();
    // 러닝 중 화면에는 뒤로 버튼이 없다 (시안). 시스템 뒤로가기는 확인 시트를 띄운다.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('러닝을 그만할까요?'), findsOneWidget);
    // "계속 달리기"는 시트만 닫고 러닝 화면에 남는다.
    await tester.tap(find.text('계속 달리기'));
    await tester.pumpAndSettle();
    expect(find.text('러닝을 그만할까요?'), findsNothing);
    expect(find.byType(RunningScreen), findsOneWidget);
    // "나가기"를 누르면 홈으로 간다.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('나가기'));
    await tester.pumpAndSettle();
    expect(find.byType(RunningScreen), findsNothing);
    expect(find.byKey(const Key('home-start-button')), findsOneWidget);
    expect(tester.takeException(), isNull);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('active time advances, excludes pauses, and restarts fresh', (
    tester,
  ) async {
    var now = Duration.zero;
    late RunningTimer timer;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => RunningScreen(
                    location: FakeRunningLocation(),
                    createTimer: () {
                      timer = RunningTimer(now: () => now);
                      return timer;
                    },
                  ),
                ),
              ),
              child: const Text('START'),
            ),
          ),
        ),
      ),
    );

    Future<void> advance(Duration duration) async {
      now += duration;
      await tester.pump(duration);
    }

    await tester.tap(find.text('START'));
    await tester.pumpAndSettle();
    expect(
      timer.status,
      RunningStatus.running,
      reason: tester.widget<Text>(find.byKey(const Key('gps-status'))).data,
    );
    expect(find.text('00:00'), findsOneWidget);
    await advance(const Duration(milliseconds: 2500));
    expect(find.text('00:02'), findsOneWidget);

    await tester.tap(find.byTooltip('일시정지'));
    await tester.pump();
    expect(timer.status, RunningStatus.paused);
    expect(find.text('일시정지'), findsOneWidget);
    expect(find.byTooltip('재개'), findsOneWidget);
    await advance(const Duration(minutes: 3));
    expect(find.text('00:02'), findsOneWidget);
    expect(timer.elapsed, const Duration(milliseconds: 2500));

    await tester.tap(find.byTooltip('재개'));
    await tester.runAsync(() async {
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pumpAndSettle();
    expect(find.byTooltip('일시정지'), findsOneWidget);
    expect(find.text('러닝 중'), findsOneWidget);
    await advance(const Duration(milliseconds: 500));
    expect(find.text('00:03'), findsOneWidget);
    await advance(const Duration(seconds: 58));
    expect(find.text('01:01'), findsOneWidget);
    expect(find.text('0.00'), findsOneWidget);
    expect(find.text("--'--\""), findsOneWidget);

    await tester.tap(find.byTooltip('종료'));
    await tester.runAsync(() async {
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pumpAndSettle();
    expect(find.text('러닝 결과'), findsOneWidget);
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    expect(timer.status, RunningStatus.finished);
    expect(find.byType(RunningScreen), findsNothing);
    await advance(const Duration(seconds: 5));
    expect(timer.elapsed, const Duration(seconds: 61));

    await tester.tap(find.text('START'));
    await tester.pumpAndSettle();
    expect(find.text('00:00'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('나가기'));
    await tester.pumpAndSettle();
    await advance(const Duration(seconds: 2));
    expect(timer.status, RunningStatus.finished);
    expect(timer.elapsed, Duration.zero);
    expect(find.byType(RunningScreen), findsNothing);
    expect(tester.takeException(), isNull);
    // flutter_test also fails this test if dispose leaves a periodic timer.
  });
}
