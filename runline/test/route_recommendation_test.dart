import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kakao_map_sdk/kakao_map_sdk.dart';
import 'package:runline/app/app_colors.dart';
import 'package:runline/features/route_drawing/drawing_controller.dart';
import 'package:runline/features/route_drawing/route_generation_screen.dart';
import 'package:runline/features/route_recommendation/recommended_route.dart';
import 'package:runline/features/route_recommendation/route_recommendation_screen.dart';
import 'package:runline/features/running/running_goal.dart';
import 'package:runline/features/running/running_screen.dart';
import 'package:runline/shared/widgets/runline_icon.dart';
import 'package:runline/shared/widgets/runline_map_view.dart';

void main() {
  final drawing = DrawingData(
    canvasSize: const Size(300, 300),
    strokes: [
      [const Offset(10, 20), const Offset(100, 120)],
    ],
  );
  final input = RouteGenerationInput(
    drawing: drawing,
    minDistanceKm: 5,
    maxDistanceKm: 10,
  );

  test(
    'mock routes have distinct IDs, immutable coordinates and explicit source',
    () {
      expect(mockRecommendedRoutes, hasLength(3));
      expect(mockRecommendedRoutes.map((r) => r.id).toSet(), hasLength(3));
      for (final route in mockRecommendedRoutes) {
        expect(route.isMock, isTrue);
        expect(route.distanceKm, greaterThan(0));
        expect(route.estimatedDuration.inMinutes, greaterThan(0));
        expect(route.coordinates.length, greaterThanOrEqualTo(2));
        expect(() => route.coordinates.clear(), throwsUnsupportedError);
      }
      expect(() => mockRecommendedRoutes.clear(), throwsUnsupportedError);
      final coordinates = [
        const LatLng(37.4, 127.1),
        const LatLng(37.41, 127.11),
      ];
      final route = RecommendedRoute(
        id: 'domain-route',
        name: 'API domain example',
        distanceKm: 5.5,
        estimatedDuration: const Duration(minutes: 40),
        coordinates: coordinates,
        source: RouteDataSource.api,
      );
      coordinates.clear();
      expect(route.coordinates, hasLength(2));
      expect(route.isMock, isFalse);
      expect(route.source, RouteDataSource.api);
      expect(input.drawing, same(drawing));
      expect(input.minDistanceKm, 5);
      expect(input.maxDistanceKm, 10);
      expect(RunningScreen(selectedRoute: route).selectedRoute, same(route));
    },
  );

  testWidgets(
    'three cards select, highlight and update the map input without starting a run',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: RouteRecommendationScreen(input: input)),
      );
      for (var i = 1; i <= 3; i++) {
        expect(find.text('추천 $i'), findsOneWidget);
      }
      Material card(int index) =>
          tester.widget<Material>(find.byKey(ValueKey('mock-route-$index')));
      Color border(int index) =>
          (card(index).shape! as RoundedRectangleBorder).side.color;
      expect(border(1), AppColors.primary);
      expect(
        tester
            .widget<RunlineMapView>(find.byType(RunlineMapView))
            .routeCoordinates,
        same(mockRecommendedRoutes.first.coordinates),
      );
      for (final i in [2, 3, 1]) {
        await tester.ensureVisible(find.byKey(ValueKey('mock-route-$i')));
        await tester.tap(find.byKey(ValueKey('mock-route-$i')));
        await tester.pumpAndSettle();
        expect(border(i), AppColors.primary);
        for (var other = 1; other <= 3; other++) {
          if (other != i) expect(border(other), Colors.transparent);
        }
        for (var card = 1; card <= 3; card++) {
          expect(
            find.descendant(
              of: find.byKey(ValueKey('mock-route-$card')),
              matching: find.byType(RunlineIcon),
            ),
            card == i ? findsOneWidget : findsNothing,
          );
        }
        expect(
          tester
              .widget<RunlineMapView>(find.byType(RunlineMapView))
              .routeCoordinates,
          same(mockRecommendedRoutes[i - 1].coordinates),
        );
      }
      expect(find.textContaining('지도 예시:'), findsOneWidget);
      final start = find.byKey(const Key('route-running-start'));
      expect(tester.widget<FilledButton>(start).onPressed, isNull);
      await tester.ensureVisible(start);
      await tester.tap(start);
      await tester.pump();
      expect(find.byType(RunningScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'preview preserves drawing and distance range through recommendation and back',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: RouteGenerationScreen(
            drawing: drawing,
            minDistanceKm: 5,
            maxDistanceKm: 10,
          ),
        ),
      );
      expect(
        tester.widget<DrawingPreview>(find.byType(DrawingPreview)).drawing,
        same(drawing),
      );
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, '경로 생성'))
            .onPressed,
        isNull,
      );
      final entry = find.text('추천 화면 미리보기');
      await tester.ensureVisible(entry);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      final screen = tester.widget<RouteRecommendationScreen>(
        find.byType(RouteRecommendationScreen),
      );
      expect(screen.input.drawing, same(drawing));
      expect(screen.input.minDistanceKm, 5);
      expect(screen.input.maxDistanceKm, 10);
      await tester.tap(find.text('다시 그리기'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<DrawingPreview>(find.byType(DrawingPreview)).drawing,
        same(drawing),
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'preview and recommendation scroll without overflow at 280x480, text scale $scale',
      (tester) async {
        tester.view.physicalSize = const Size(280, 480);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: RouteGenerationScreen(drawing: drawing),
          ),
        );
        await tester.ensureVisible(find.text('추천 화면 미리보기'));
        await tester.tap(find.text('추천 화면 미리보기'));
        await tester.pumpAndSettle();
        final button = find.byKey(const Key('route-running-start'));
        final buttonRect = tester.getRect(button);
        expect(buttonRect.bottom, closeTo(480 - 16, 1));
        await tester.ensureVisible(find.text('추천 3'));
        await tester.tap(find.text('추천 3'));
        await tester.pump();
        expect(tester.getRect(button), buttonRect);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'step 2 subtitle shows step 1 radius and target; wide window keeps max width',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final route = RecommendedRoute(
        id: 'api-1',
        name: '추천 1',
        distanceKm: 6.1,
        estimatedDuration: const Duration(minutes: 40),
        coordinates: const [LatLng(37.4, 127.1), LatLng(37.41, 127.11)],
        source: RouteDataSource.api,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: RouteRecommendationScreen(
            input: input,
            routes: [route],
            searchRadiusLabel: '1.5 km',
            targetDistanceKm: 6.5,
          ),
        ),
      );
      expect(
        find.text('출발지 반경 1.5 km 안에서 6.5 km에 가까운 길 1개를 찾았어요'),
        findsOneWidget,
      );
      // 하단 버튼 줄(루트 저장 + 러닝 시작)이 최대 폭을 유지한다.
      final actions = tester.getRect(find.byKey(const Key('route-actions')));
      expect(actions.width, 600);
      expect(actions.center.dx, 700);
      expect(
        tester.getRect(find.byKey(const Key('route-running-start'))).right,
        actions.right,
      );
      expect(find.text('루트 저장'), findsOneWidget);
      expect(tester.getRect(find.text('다시 그리기')).left, greaterThan(400));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'route start screen shows the course full screen and starts on tap',
    (tester) async {
      final route = RecommendedRoute(
        id: 'start-screen',
        name: '서울숲 하트',
        distanceKm: 6.2,
        estimatedDuration: const Duration(minutes: 40),
        coordinates: const [LatLng(37.5, 127.1), LatLng(37.51, 127.11)],
        source: RouteDataSource.api,
      );
      var located = 0;
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          home: const Scaffold(body: Text('추천')),
        ),
      );
      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => RouteStartScreen(
            route: route,
            goal: RunningGoal.distance(route.distanceKm),
            locate: () async {
              located++;
              return const LatLng(37.505, 127.105);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      RunlineMapView map() =>
          tester.widget<RunlineMapView>(find.byType(RunlineMapView));
      expect(map().routeCoordinates, same(route.coordinates));
      expect(map().currentPosition, isNull);
      expect(find.text('코스 준비 완료'), findsOneWidget);
      expect(find.text('서울숲 하트 · 6.2km'), findsOneWidget);
      // 시작점에서 출발해야 진행되므로 "어디서 시작해도 돼요"는 보여주지 않는다.
      expect(find.textContaining('어디서 시작해도'), findsNothing);
      expect(find.byType(RunningScreen), findsNothing);

      // 내 위치: 누를 때만 위치를 한 번 읽고 지도를 그 위치로 옮긴다.
      expect(located, 0);
      await tester.tap(find.byKey(const Key('route-start-locate')));
      await tester.pumpAndSettle();
      expect(located, 1);
      expect(map().currentPosition, const LatLng(37.505, 127.105));
      expect(map().followLocation, isTrue);
      expect(map().recenterToken, 1);
      map().onUserGesture!();
      await tester.pump();
      expect(map().followLocation, isFalse);

      // 뒤로 버튼은 추천 화면으로 돌아간다.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('추천'), findsOneWidget);

      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => RouteStartScreen(
            route: route,
            goal: RunningGoal.distance(route.distanceKm),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('route-start-run')));
      await tester.pumpAndSettle();
      final running = tester.widget<RunningScreen>(find.byType(RunningScreen));
      expect(running.selectedRoute, same(route));
      expect(running.goal, isA<DistanceGoal>());
      expect(find.byType(RouteStartScreen), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
