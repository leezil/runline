import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:runline/app/runline_tokens.dart';
import 'package:runline/app/app_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:runline/features/home/running_goal_dialog.dart';
import 'package:runline/features/home/weekly_goal.dart';
import 'package:runline/features/route_recommendation/recommended_route.dart';
import 'package:runline/features/route_recommendation/route_recommendation_screen.dart';
import 'package:runline/features/running/running_screen.dart';
import 'package:runline/features/running/running_goal.dart';
import 'package:runline/features/running/history/running_history_repository.dart';
import 'package:runline/features/running/history/running_record.dart';
import 'package:runline/features/running/history/running_record_detail_screen.dart';
import 'package:runline/features/running/running_timer.dart';
import 'package:runline/main.dart';

import 'running_history_test.dart' show historyFixture;
import 'running_navigation_integration_test.dart' show course;

void main() {
  testWidgets('empty weekly card hides the history link without any record', (
    tester,
  ) async {
    await tester.pumpWidget(const RunlineApp());
    await tester.pumpAndSettle();

    expect(find.text('이번 주 목표를 정해볼까요?'), findsOneWidget);
    expect(find.byKey(const Key('home-running-history')), findsNothing);
  });

  testWidgets('empty weekly card links to history when older runs exist', (
    tester,
  ) async {
    final repository = await RunningHistory.open();
    final record = historyFixture(status: RunningStatus.finished).toJson();
    record['startedAt'] = DateTime.now()
        .subtract(const Duration(days: 14))
        .toUtc()
        .toIso8601String();
    await repository.save(RunningRecord.fromJson(record));

    await tester.pumpWidget(const RunlineApp());
    await tester.pumpAndSettle();

    expect(find.text('이번 주 목표를 정해볼까요?'), findsOneWidget);
    final link = find.byKey(const Key('home-running-history'));
    expect(link, findsOneWidget);
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(find.byType(RunningHistoryListScreen), findsOneWidget);
  });

  Future<void> saveRunThisWeek({
    double meters = 3000,
    String id = 'this-week',
  }) async {
    final repository = await RunningHistory.open();
    final record = historyFixture(status: RunningStatus.finished).toJson();
    record['id'] = id;
    record['startedAt'] = DateTime.now().toUtc().toIso8601String();
    record['distanceMeters'] = meters;
    await repository.save(RunningRecord.fromJson(record));
  }

  Finder goalText(int km) =>
      find.textContaining('/ $km km', findRichText: true);

  testWidgets('weekly goal sheet saves to the phone and survives a restart', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await saveRunThisWeek();
    await tester.pumpWidget(const RunlineApp());
    await tester.pumpAndSettle();
    // 저장한 목표가 없으면 이번 주 기록이 있어도 기본 20 km 진행 카드 대신 안내 카드.
    expect(goalText(20), findsNothing);
    expect(find.text('이번 주 목표를 정해볼까요?'), findsOneWidget);

    await tester.tap(find.text('이번 주 목표를 정해볼까요?'));
    await tester.pumpAndSettle();
    expect(find.text('일주일에 달릴 거리'), findsOneWidget);
    expect(find.text('한 번에 '), findsNothing);
    expect(find.textContaining('약 5.0km', findRichText: true), findsOneWidget);
    expect(find.textContaining('이번 주 기록 3.0km 기준 15% 달성'), findsOneWidget);

    // 취소하면 바뀌지 않는다.
    await tester.tap(find.byKey(const Key('weekly-goal-preset-30')));
    await tester.pump();
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(find.text('이번 주 목표를 정해볼까요?'), findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).getInt(WeeklyGoalStore.kmKey),
      isNull,
    );

    await tester.tap(find.text('이번 주 목표를 정해볼까요?'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('weekly-goal-preset-30')));
    await tester.pump();
    await tester.tap(find.byTooltip('러닝 횟수 늘리기'));
    await tester.pump();
    await tester.tap(find.byTooltip('목표 거리 늘리기'));
    await tester.pump();
    expect(find.textContaining('약 6.2km', findRichText: true), findsOneWidget);
    await tester.tap(find.byKey(const Key('weekly-goal-save')));
    await tester.pumpAndSettle();
    expect(goalText(31), findsOneWidget);
    // 이번 주 실제 기록(1회)으로 횟수 진행을 보여준다.
    expect(find.textContaining('1 / 5회', findRichText: true), findsOneWidget);
    expect(find.text('주 5회 · 31km로 저장했어요'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt(WeeklyGoalStore.kmKey), 31);
    expect(prefs.getInt(WeeklyGoalStore.daysKey), 5);

    // 앱을 껐다 켜도 저장한 목표가 남는다.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const RunlineApp());
    await tester.pumpAndSettle();
    expect(goalText(31), findsOneWidget);
    expect(find.textContaining('1 / 5회', findRichText: true), findsOneWidget);
  });

  testWidgets('empty weekly card opens the goal sheet too', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const RunlineApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('이번 주 목표를 정해볼까요?'));
    await tester.pumpAndSettle();
    expect(find.text('일주일에 달릴 거리'), findsOneWidget);
    // 거리 하한에서는 줄이기 버튼이 꺼진다.
    for (var i = 0; i < 20; i++) {
      await tester.tap(find.byTooltip('목표 거리 줄이기'), warnIfMissed: false);
      await tester.pump();
    }
    await tester.pump();
    expect(
      find.textContaining('${WeeklyGoal.minKm} km', findRichText: true),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('weekly-goal-save-top')));
    await tester.pumpAndSettle();
    expect(
      (await SharedPreferences.getInstance()).getInt(WeeklyGoalStore.kmKey),
      WeeklyGoal.minKm,
    );
    // 이번 주 기록이 0이어도 목표를 저장하면 진행 카드로 바뀐다.
    expect(find.text('이번 주 목표를 정해볼까요?'), findsNothing);
    expect(
      find.textContaining('0.0 / ${WeeklyGoal.minKm} km', findRichText: true),
      findsOneWidget,
    );
    expect(find.textContaining('0 / 4회', findRichText: true), findsOneWidget);
    // 진행률(%)은 거리 기준이라 거리 옆에 붙는다.
    expect(
      find.textContaining(
        '0.0 / ${WeeklyGoal.minKm} km · 0%',
        findRichText: true,
      ),
      findsOneWidget,
    );
    final bar = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(bar.value, 0);
  });

  testWidgets('snack bars float above the tab bar', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const RunlineApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('이번 주 목표를 정해볼까요?'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('weekly-goal-save')));
    await tester.pumpAndSettle();

    final snack = find.descendant(
      of: find.byType(SnackBar),
      matching: find.byType(Material),
    );
    final tabBar = tester.getRect(find.byType(NavigationBar));
    expect(
      tester.getRect(snack.first).bottom,
      lessThanOrEqualTo(tabBar.top - 16),
    );
  });

  testWidgets('short runs are skipped and progress stops at the goal', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      WeeklyGoalStore.kmKey: 3,
      WeeklyGoalStore.daysKey: 2,
    });
    // 0.1km 미만 기록 5개는 계산에서 빠지고, 1.5km 3개만 센다.
    for (var i = 0; i < 5; i++) {
      await saveRunThisWeek(meters: 99, id: 'short-$i');
    }
    for (var i = 0; i < 3; i++) {
      await saveRunThisWeek(meters: 1500, id: 'long-$i');
    }
    await tester.pumpWidget(const RunlineApp());
    await tester.pumpAndSettle();

    // 4.5km · 3회지만 목표 3km · 2회에서 멈추고 달성 체크를 보여준다.
    expect(
      find.textContaining('3.0 / 3 km · 100%', findRichText: true),
      findsOneWidget,
    );
    expect(find.textContaining('2 / 2회', findRichText: true), findsOneWidget);
    expect(find.byKey(const Key('weekly-goal-distance-done')), findsOneWidget);
    expect(find.byKey(const Key('weekly-goal-runs-done')), findsOneWidget);
    // 기록 자체는 지우지 않는다.
    final repository = await RunningHistory.open();
    expect(await repository.list(finished: true), hasLength(8));
  });

  testWidgets('weekly card shows no check before the goal', (tester) async {
    SharedPreferences.setMockInitialValues({
      WeeklyGoalStore.kmKey: 20,
      WeeklyGoalStore.daysKey: 4,
    });
    await saveRunThisWeek(meters: 50);
    await tester.pumpWidget(const RunlineApp());
    await tester.pumpAndSettle();
    expect(
      find.textContaining('0.0 / 20 km · 0%', findRichText: true),
      findsOneWidget,
    );
    expect(find.textContaining('0 / 4회', findRichText: true), findsOneWidget);
    expect(find.byKey(const Key('weekly-goal-distance-done')), findsNothing);
    expect(find.byKey(const Key('weekly-goal-runs-done')), findsNothing);
  });

  testWidgets('saved goal shows progress after a restart with no runs', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      WeeklyGoalStore.kmKey: 20,
      WeeklyGoalStore.daysKey: 4,
    });
    await tester.pumpWidget(const RunlineApp());
    await tester.pumpAndSettle();
    expect(find.text('이번 주 목표를 정해볼까요?'), findsNothing);
    expect(goalText(20), findsOneWidget);
    expect(find.textContaining('0 / 4회', findRichText: true), findsOneWidget);
  });

  Future<void> saveRouteRun(RecommendedRoute route) async {
    final repository = await RunningHistory.open();
    final record = historyFixture(status: RunningStatus.finished);
    await repository.save(
      RunningRecord(
        id: 'route-run',
        startedAt: record.startedAt,
        updatedAt: record.updatedAt,
        revision: 1,
        status: RunningStatus.finished,
        activeTime: record.activeTime,
        distanceMeters: record.distanceMeters,
        points: record.points,
        segmentStarts: record.segmentStarts,
        route: route,
      ),
    );
  }

  testWidgets('START is centered between the recent route and bottom actions', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await saveRouteRun(course());

    final recentRoute = find.byKey(const Key('home-recent-route-card'));
    final start = find.byKey(const Key('home-start-button'));
    final actions = find.widgetWithText(TextButton, '루트 그리기');

    for (final height in [740.0, 1080.0]) {
      tester.view.physicalSize = Size(390, height);
      await tester.pumpWidget(const RunlineApp());
      await tester.pumpAndSettle();

      final above =
          tester.getTopLeft(start).dy - tester.getBottomLeft(recentRoute).dy;
      final below =
          tester.getTopLeft(actions).dy - tester.getBottomLeft(start).dy;
      expect(above, greaterThan(0));
      expect(above, closeTo(below, 0.1), reason: 'At height $height');
    }
  });

  testWidgets('run again opens the route start screen with the saved course', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await saveRouteRun(course());
    await tester.pumpWidget(const RunlineApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('home-run-again')));
    await tester.pumpAndSettle();
    final start = tester.widget<RouteStartScreen>(
      find.byType(RouteStartScreen),
    );
    expect(start.route.id, course().id);
    expect(start.route.coordinates, course().coordinates);
    expect((start.goal as DistanceGoal).distanceKm, course().distanceKm);
    expect(find.text('준비 중이에요'), findsNothing);
  });

  testWidgets('dark home uses a gray run-again button and visible bar track', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await AppPreferences.setTheme(AppThemeChoice.dark);
    SharedPreferences.setMockInitialValues({
      WeeklyGoalStore.kmKey: 20,
      WeeklyGoalStore.daysKey: 4,
    });
    await saveRouteRun(course());
    await tester.pumpWidget(const RunlineApp());
    await tester.pumpAndSettle();

    final dark = RunlineTokens.dark;
    final button = tester.widget<FilledButton>(
      find.byKey(const Key('home-run-again')),
    );
    expect(button.style!.backgroundColor!.resolve({}), dark.dots);
    expect(button.style!.foregroundColor!.resolve({}), dark.label);
    final bar = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(bar.backgroundColor, dark.dots);
  });

  testWidgets('run again explains when the saved course cannot run', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final mock = course();
    await saveRouteRun(
      RecommendedRoute(
        id: mock.id,
        name: mock.name,
        distanceKm: mock.distanceKm,
        estimatedDuration: mock.estimatedDuration,
        coordinates: mock.coordinates,
        source: RouteDataSource.mock,
      ),
    );
    await tester.pumpWidget(const RunlineApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('home-run-again')));
    await tester.pump();
    expect(find.byType(RouteStartScreen), findsNothing);
    expect(find.text('이 기록의 코스 정보로는 다시 달릴 수 없어요.'), findsOneWidget);
  });

  test(
    'weekly goal store falls back to 20 km for missing or broken values',
    () async {
      expect(await WeeklyGoalStore.load(), WeeklyGoal.fallback);
      SharedPreferences.setMockInitialValues({
        WeeklyGoalStore.kmKey: 0,
        WeeklyGoalStore.daysKey: 9,
      });
      expect(await WeeklyGoalStore.load(), const WeeklyGoal(km: 20));
      SharedPreferences.setMockInitialValues({
        WeeklyGoalStore.kmKey: 42,
        WeeklyGoalStore.daysKey: 3,
      });
      expect(await WeeklyGoalStore.load(), const WeeklyGoal(km: 42, days: 3));
    },
  );

  Future<void> selectType(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  for (final size in [
    const Size(320, 740),
    const Size(390, 844),
    const Size(1920, 1080),
  ]) {
    testWidgets('home actions fit at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const RunlineApp());
      await tester.pumpAndSettle();

      expect(find.text('로그인하기'), findsOneWidget);
      expect(find.byType(CircleAvatar), findsOneWidget);
      expect(find.text('이번 주 목표를 정해볼까요?'), findsOneWidget);
      // 넓은 창에서는 탭바 항목을 본문 최대 폭(600)으로 가운데 정렬
      final navigation = find.byType(NavigationBar);
      expect(
        tester.getSize(navigation).width,
        size.width < 600 ? size.width : 600,
      );
      expect(tester.getCenter(navigation).dx, closeTo(size.width / 2, 0.1));
      final start = find.byKey(const Key('home-start-button'));
      await tester.ensureVisible(start);
      await tester.pumpAndSettle();
      final startButton = tester.widget<ElevatedButton>(start);
      expect(startButton.onPressed, isNotNull);
      expect(startButton.style?.shape?.resolve({}), isA<CircleBorder>());
      expect(tester.getSize(start), const Size.square(176));
      expect(tester.getCenter(start).dx, closeTo(size.width / 2, 0.1));

      await tester.ensureVisible(find.text('오늘 목표'));
      await tester.pumpAndSettle();
      expect(find.text('루트 그리기'), findsOneWidget);
      expect(find.text('오늘 목표'), findsOneWidget);
      final routeRect = tester.getRect(find.text('루트 그리기'));
      final goalRect = tester.getRect(find.text('오늘 목표'));
      expect(routeRect.center.dx, lessThan(goalRect.center.dx));
      expect(routeRect.center.dy, closeTo(goalRect.center.dy, 0.1));
      expect(tester.getRect(start).bottom, lessThan(routeRect.top));
      await tester.tap(find.text('오늘 목표'));
      await tester.pumpAndSettle();
      expect(find.byType(RunningGoalDialog), findsOneWidget);
      expect(find.text('7.00'), findsOneWidget);
      expect(find.text('거리'), findsOneWidget);
      expect(find.text('오늘의 목표'), findsOneWidget);
      await selectType(tester, '시간');
      expect(find.text('00:30'), findsOneWidget);
      final rect = tester.getRect(find.byType(Slider));
      await tester.tapAt(Offset(rect.right - 24, rect.center.dy));
      await tester.pumpAndSettle();
      expect(find.text('05:00'), findsOneWidget);
      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
      expect(find.byType(RunningGoalDialog), findsNothing);
      expect(find.text('로그인하기'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'cancel discards distance edits and reopens with the default goal',
    (tester) async {
      await tester.pumpWidget(const RunlineApp());
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('오늘 목표'));
      await tester.tap(find.text('오늘 목표'));
      await tester.pumpAndSettle();
      expect(find.text('7.00'), findsOneWidget);
      await tester.tap(find.byTooltip('목표 거리 늘리기'));
      await tester.pump();
      expect(find.text('7.50'), findsOneWidget);
      await tester.tap(find.byTooltip('목표 거리 줄이기'));
      await tester.pump();
      expect(find.text('7.00'), findsOneWidget);

      final sliderFinder = find.byType(Slider);
      final sliderRect = tester.getRect(sliderFinder);
      await tester.tapAt(Offset(sliderRect.right - 24, sliderRect.center.dy));
      await tester.pumpAndSettle();
      final edited = tester.widget<Slider>(sliderFinder).value;
      expect(edited, greaterThan(7));
      expect(edited * 2, (edited * 2).roundToDouble());
      expect(find.text('${edited.toStringAsFixed(2)}'), findsOneWidget);
      await selectType(tester, '시간');
      await tester.tap(find.byTooltip('목표 시간 늘리기'));
      await tester.pump();
      expect(find.text('00:35'), findsOneWidget);
      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
      expect(find.byType(RunningGoalDialog), findsNothing);
      expect(find.byType(RunningScreen), findsNothing);
      await tester.tap(find.text('오늘 목표'));
      await tester.pumpAndSettle();
      expect(find.text('7.00'), findsOneWidget);
      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'goal START passes selected distance and direct START stays usable',
    (tester) async {
      await tester.pumpWidget(const RunlineApp());
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('오늘 목표'));
      await tester.tap(find.text('오늘 목표'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('목표 거리 늘리기'));
      await tester.pump();
      expect(find.text('7.50'), findsOneWidget);
      await tester.tap(find.byKey(const Key('target-start-button')));
      await tester.pumpAndSettle();
      expect(find.byType(RunningGoalDialog), findsNothing);
      expect(find.byType(RunningScreen), findsOneWidget);
      expect(
        tester.widget<RunningScreen>(find.byType(RunningScreen)).goal,
        isA<DistanceGoal>().having(
          (goal) => goal.distanceKm,
          'distanceKm',
          7.5,
        ),
      );
      expect(find.text('오늘 목표 · 7.5km'), findsOneWidget);
      expect(find.text('러닝 시작 준비'), findsOneWidget);
      await tester.longPress(find.byTooltip('종료'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('확인'));
      await tester.pumpAndSettle();
      expect(find.byType(RunningGoalDialog), findsNothing);
      final homeStart = find.byKey(const Key('home-start-button'));
      await tester.ensureVisible(homeStart);
      await tester.tap(homeStart);
      await tester.pumpAndSettle();
      expect(
        tester.widget<RunningScreen>(find.byType(RunningScreen)).goal,
        isNull,
      );
      expect(find.byKey(const Key('running-goal-label')), findsNothing);
      await tester.tap(find.byTooltip('종료'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('확인'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'goal types keep drafts and duration controls use five-minute steps',
    (tester) async {
      await tester.pumpWidget(const RunlineApp());
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('오늘 목표'));
      await tester.tap(find.text('오늘 목표'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('목표 거리 늘리기'));
      await tester.pump();
      expect(find.text('7.50'), findsOneWidget);
      await selectType(tester, '시간');
      expect(find.text('00:30'), findsOneWidget);
      final sliderFinder = find.byType(Slider);
      var slider = tester.widget<Slider>(sliderFinder);
      expect(slider.min, 5);
      expect(slider.max, 300);
      expect(slider.divisions, 59);
      await tester.tap(find.byTooltip('목표 시간 늘리기'));
      await tester.pump();
      expect(find.text('00:35'), findsOneWidget);
      await tester.tap(find.byTooltip('목표 시간 줄이기'));
      await tester.pump();
      expect(find.text('00:30'), findsOneWidget);
      final rect = tester.getRect(sliderFinder);
      await tester.tapAt(Offset(rect.left + 24, rect.center.dy));
      await tester.pumpAndSettle();
      expect(find.text('00:05'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is IconButton && widget.tooltip == '목표 시간 줄이기',
              ),
            )
            .onPressed,
        isNull,
      );
      await tester.tapAt(Offset(rect.right - 24, rect.center.dy));
      await tester.pumpAndSettle();
      expect(find.text('05:00'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is IconButton && widget.tooltip == '목표 시간 늘리기',
              ),
            )
            .onPressed,
        isNull,
      );
      await tester.dragFrom(rect.center, const Offset(10, 0));
      await tester.pumpAndSettle();
      slider = tester.widget<Slider>(sliderFinder);
      final minutes = slider.value.toInt();
      expect(minutes, inInclusiveRange(5, 300));
      expect(minutes % 5, 0);
      await selectType(tester, '거리');
      expect(find.text('7.50'), findsOneWidget);
      await selectType(tester, '시간');
      final hoursText = (minutes ~/ 60).toString().padLeft(2, '0');
      final minutesText = (minutes % 60).toString().padLeft(2, '0');
      expect(find.text('$hoursText:$minutesText'), findsOneWidget);
      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
      expect(find.byType(RunningScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'duration START passes a Duration goal and displays it in running',
    (tester) async {
      await tester.pumpWidget(const RunlineApp());
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('오늘 목표'));
      await tester.tap(find.text('오늘 목표'));
      await tester.pumpAndSettle();
      await selectType(tester, '시간');
      await tester.tap(find.byTooltip('목표 시간 늘리기'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('target-start-button')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<RunningScreen>(find.byType(RunningScreen)).goal,
        isA<DurationGoal>().having(
          (goal) => goal.duration,
          'duration',
          const Duration(minutes: 35),
        ),
      );
      expect(find.text('오늘 목표 · 35분'), findsOneWidget);
      expect(find.text('0.00'), findsOneWidget);
      expect(find.text('00:00'), findsOneWidget);
      expect(find.text("--'--\""), findsOneWidget);
      await tester.longPress(find.byTooltip('종료'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('확인'));
      await tester.pumpAndSettle();
      expect(find.byType(RunningGoalDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
