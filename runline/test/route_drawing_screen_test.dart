import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kakao_map_sdk/kakao_map_sdk.dart';
import 'package:runline/app/kakao_map_bootstrap.dart';
import 'package:runline/features/route_drawing/route_drawing_screen.dart';
import 'package:runline/features/route_drawing/drawing_canvas.dart';
import 'package:runline/features/route_drawing/route_generation_screen.dart';
import 'package:runline/app/runline_tokens.dart';
import 'package:runline/features/running/running_screen.dart';
import 'package:runline/main.dart';
import 'package:runline/shared/widgets/app_wheel_picker.dart';
import 'package:runline/shared/widgets/runline_map_view.dart';

IconButton clearButton(WidgetTester tester) => tester.widget<IconButton>(
  find.ancestor(
    of: find.byTooltip('모두 지우기'),
    matching: find.byType(IconButton),
  ),
);

AppWheelPicker<double> distanceWheel(WidgetTester tester) =>
    tester.widget<AppWheelPicker<double>>(
      find.byKey(const Key('target-distance-wheel')),
    );

Finder pageScroll() => find
    .descendant(
      of: find.byType(SingleChildScrollView),
      matching: find.byType(Scrollable),
    )
    .first;

void main() {
  for (final abi in ['android_x64', 'android_arm64']) {
    testWidgets('route drawing is a blank canvas and returns home on $abi', (
      tester,
    ) async {
      await KakaoMapBootstrap.initialize(
        nativeAppKey: '',
        abiProvider: () => abi,
      );
      await tester.pumpWidget(const RunlineApp());
      await tester.ensureVisible(find.text('루트 그리기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('루트 그리기'));
      await tester.pumpAndSettle();

      expect(find.byType(RouteDrawingScreen), findsOneWidget);
      expect(find.text('루트 그리기'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byType(RunlineMapView), findsNothing);
      expect(find.byType(KakaoMap, skipOffstage: false), findsNothing);
      expect(
        find.text(
          abi == 'android_x64'
              ? '카카오맵은 ARM64 기기에서 확인할 수 있습니다'
              : '지도를 사용하려면 앱 키 설정이 필요합니다.',
        ),
        findsNothing,
      );
      final canvas = find.byType(DrawingCanvas);
      expect(tester.getSize(canvas).height, greaterThanOrEqualTo(240));
      expect(tester.getSize(canvas).width, greaterThan(0));
      expect(find.text('달리고 싶은 모양을 그려보세요'), findsNothing);
      expect(find.text('직접 그리거나 모양을 골라요'), findsNothing);
      expect(find.text('경로를 생성할 때 현재 위치를 확인해요.'), findsNothing);
      expect(find.text('달릴 거리'), findsOneWidget);
      expect(find.text('6 km'), findsOneWidget);
      expect(find.byTooltip('모두 지우기'), findsOneWidget);
      expect(find.text('경로 조절'), findsNothing);
      expect(find.text('코스 검색 범위'), findsOneWidget);
      expect(find.text('출발 위치'), findsOneWidget);
      expect(
        find.text('현재 위치 · 루트를 찾을 때 GPS로 확인해요', findRichText: true),
        findsOneWidget,
      );
      expect(clearButton(tester).onPressed, isNull);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );

      await tester.tap(find.text('홈'));
      await tester.pumpAndSettle();
      expect(find.byType(RouteDrawingScreen), findsNothing);
      expect(find.byKey(const Key('home-start-button')), findsOneWidget);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        2,
      );

      await tester.ensureVisible(find.text('START'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('START'));
      await tester.pumpAndSettle();
      expect(find.byType(RunningScreen), findsOneWidget);
      expect(find.text('러닝 시작 준비'), findsOneWidget);
      await tester.tap(find.byTooltip('종료'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('확인'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-start-button')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'route distance and start radius are independent controls on one scroll page',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: RouteDrawingScreen()));
      Color? rangeBackground(String name) => tester
          .widget<TextButton>(find.byKey(ValueKey('search-range-$name')))
          .style!
          .backgroundColor!
          .resolve({});
      expect(distanceWheel(tester).value, 6);
      distanceWheel(tester).onChanged(7);
      await tester.pump();
      expect(rangeBackground('standard'), RunlineTokens.light.strong);
      final radius = find.byKey(const ValueKey('search-range-wide'));
      await tester.ensureVisible(radius);
      await tester.tap(radius);
      await tester.pump();
      expect(find.text('선택한 위치에서 1.5 km 이내에 있는 출발점을 찾아요.'), findsNothing);
      expect(rangeBackground('wide'), RunlineTokens.light.strong);
      expect(rangeBackground('standard'), RunlineTokens.light.card);
      expect(find.text('이 모양으로 루트 찾기'), findsOneWidget);
      expect(distanceWheel(tester).value, 7);
      expect(
        tester
            .widget<RouteGenerationScreen>(find.byType(RouteGenerationScreen))
            .targetDistanceKm,
        7,
      );
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      for (final name in ['star', 'heart', 'crescent']) {
        final button = find.byKey(ValueKey('preset-$name'));
        expect(tester.widget<TextButton>(button).onPressed, isNotNull);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('vertical drawing keeps a short screen still', (tester) async {
    tester.view.physicalSize = const Size(390, 420);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: RouteDrawingScreen()));

    final canvas = find.byType(DrawingCanvas);
    final controller = tester.widget<DrawingCanvas>(canvas).controller;
    final scroll = tester.state<ScrollableState>(pageScroll());
    expect(scroll.position.maxScrollExtent, greaterThan(0));

    final center = tester.getCenter(canvas);
    await tester.dragFrom(center, const Offset(0, -80));
    await tester.dragFrom(center, const Offset(0, 80));
    await tester.pumpAndSettle();
    expect(scroll.position.pixels, 0);
    final strokes = controller.snapshot()!.strokes;
    expect(strokes, hasLength(2));
    expect(strokes.first.last.dy - strokes.first.first.dy, -80);
    expect(strokes.last.last.dy - strokes.last.first.dy, 80);

    // 캔버스 밖(위쪽 제목 영역)을 드래그하면 페이지가 스크롤된다. 아래쪽은 고정 버튼 영역.
    final outside = tester.getTopLeft(canvas) + const Offset(8, -8);
    await tester.dragFrom(outside, const Offset(0, -100));
    await tester.pumpAndSettle();
    expect(scroll.position.pixels, greaterThan(0));
    expect(controller.snapshot()!.strokes, strokes);
  });

  testWidgets('distance wheel and search range keep scrolls off the page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: RouteDrawingScreen()));

    final wheel = find.byKey(const Key('target-distance-wheel'));
    final range = find.byKey(const Key('search-range-area'));
    await tester.ensureVisible(wheel);
    await tester.pumpAndSettle();
    final scroll = tester.state<ScrollableState>(pageScroll());
    // 페이지가 위아래 어느 쪽으로도 움직일 수 있는 중간 위치에 둔다.
    scroll.position.jumpTo(scroll.position.maxScrollExtent / 2);
    await tester.pumpAndSettle();
    final page = scroll.position.pixels;
    expect(page, greaterThan(0));
    expect(page, lessThan(scroll.position.maxScrollExtent));

    Future<void> mouseScroll(Offset at, double dy) async {
      final mouse = TestPointer(1, ui.PointerDeviceKind.mouse);
      mouse.hover(at);
      await tester.sendEventToBinding(mouse.scroll(Offset(0, dy)));
      await tester.pumpAndSettle();
    }

    // 휠 위: 터치 드래그는 휠만 돌린다.
    final start = distanceWheel(tester).value;
    await tester.dragFrom(tester.getCenter(wheel), const Offset(0, -72));
    await tester.pumpAndSettle();
    expect(distanceWheel(tester).value, greaterThan(start));
    expect(scroll.position.pixels, page);

    // 휠 끝까지 돌린 뒤에 더 끌어도 페이지는 그대로다.
    for (var i = 0; i < 6; i++) {
      await tester.dragFrom(tester.getCenter(wheel), const Offset(0, 300));
      await tester.pumpAndSettle();
    }
    expect(distanceWheel(tester).value, distanceWheel(tester).items.first);
    expect(scroll.position.pixels, page);

    // 휠 위: 마우스 휠도 휠만 돌린다. 끝에서 더 굴려도 페이지는 그대로다.
    await mouseScroll(tester.getCenter(wheel), 72);
    expect(
      distanceWheel(tester).value,
      isNot(distanceWheel(tester).items.first),
    );
    expect(scroll.position.pixels, page);
    await mouseScroll(tester.getCenter(wheel), -2000);
    await mouseScroll(tester.getCenter(wheel), -200);
    expect(scroll.position.pixels, page);

    // 검색 범위 버튼 위: 드래그·마우스 휠 모두 페이지를 움직이지 않고, 탭은 그대로 된다.
    final wide = find.byKey(const ValueKey('search-range-wide'));
    await tester.dragFrom(tester.getCenter(wide), const Offset(0, -100));
    await tester.pumpAndSettle();
    await tester.dragFrom(tester.getCenter(range), const Offset(0, 100));
    await tester.pumpAndSettle();
    await mouseScroll(tester.getCenter(range), 100);
    await mouseScroll(tester.getCenter(range), -100);
    expect(scroll.position.pixels, page);
    await tester.tap(wide);
    await tester.pump();
    expect(
      tester.widget<TextButton>(wide).style!.backgroundColor!.resolve({}),
      RunlineTokens.light.strong,
    );

    // 휠 밖(카드 제목)에서는 지금처럼 페이지가 스크롤된다.
    final outside = tester.getCenter(find.text('달릴 거리').first);
    await tester.dragFrom(outside, const Offset(0, -40));
    await tester.pumpAndSettle();
    expect(scroll.position.pixels, greaterThan(page));
    final dragged = scroll.position.pixels;
    await mouseScroll(tester.getCenter(find.text('달릴 거리').first), -40);
    expect(scroll.position.pixels, lessThan(dragged));
    expect(tester.takeException(), isNull);
  });

  for (final kind in [ui.PointerDeviceKind.mouse, ui.PointerDeviceKind.touch]) {
    testWidgets('$kind paints live blue strokes, exports points and clears', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MaterialApp(home: RouteDrawingScreen()));
      final canvasFinder = find.byType(DrawingCanvas);
      final controller = tester.widget<DrawingCanvas>(canvasFinder).controller;
      final input = find.byKey(const Key('drawing-canvas-input'));
      final origin = tester.getTopLeft(input);

      Future<Color> pixelAt(int x, int y) async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.descendant(
            of: canvasFinder,
            matching: find.byType(RepaintBoundary),
          ),
        );
        return (await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1);
          try {
            final bytes = (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            final index = (y * image.width + x) * 4;
            return Color.fromARGB(
              bytes.getUint8(index + 3),
              bytes.getUint8(index),
              bytes.getUint8(index + 1),
              bytes.getUint8(index + 2),
            );
          } finally {
            image.dispose();
          }
        }))!;
      }

      expect(await pixelAt(100, 100), DrawingCanvas.paperColor);
      expect(controller.hasDrawing, isFalse);
      final gesture = await tester.startGesture(
        origin + const Offset(40, 40),
        kind: kind,
      );
      await gesture.moveTo(origin + const Offset(75, 75));
      await gesture.moveTo(origin + const Offset(100, 100));
      await gesture.moveTo(origin + const Offset(150, 100));
      await tester.pump();
      // Assert actual painted pixels while the pointer is still held down.
      expect(await pixelAt(100, 100), DrawingCanvas.strokeColor);
      expect(controller.snapshot()!.points.length, greaterThan(1));
      expect(clearButton(tester).onPressed, isNotNull);
      await gesture.up();
      await tester.pump();
      final secondStroke = await tester.startGesture(
        origin + const Offset(220, 180),
        kind: kind,
      );
      await secondStroke.up();
      await tester.pump();
      final original = controller.snapshot()!;
      final count = controller.snapshot()!.points.length;
      if (kind == ui.PointerDeviceKind.mouse) {
        await tester.sendEventToBinding(
          PointerHoverEvent(
            position: origin + const Offset(200, 200),
            kind: kind,
          ),
        );
      }
      await tester.pump();
      expect(controller.snapshot()!.points.length, count);

      distanceWheel(tester).onChanged(7);
      await tester.pump();
      await tester.ensureVisible(find.text('출발 위치'));
      await tester.pumpAndSettle();
      expect(find.byType(DrawingPreview), findsNothing);
      final shown = tester
          .widget<RouteGenerationScreen>(find.byType(RouteGenerationScreen))
          .drawing;
      expect(shown.canvasSize, original.canvasSize);
      expect(shown.strokes, original.strokes);
      expect(shown.points, original.points);
      expect(find.text('이 모양으로 루트 찾기'), findsOneWidget);
      expect(find.text('경로를 찾으려면 한 획으로 그려주세요.'), findsOneWidget);
      expect(find.text('출발 위치'), findsOneWidget);
      expect(find.text('경로 조절'), findsNothing);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      await tester.ensureVisible(canvasFinder);
      await tester.pumpAndSettle();
      expect(await pixelAt(100, 100), DrawingCanvas.strokeColor);
      expect(await pixelAt(220, 180), DrawingCanvas.strokeColor);
      await tester.ensureVisible(find.byTooltip('모두 지우기'));
      await tester.tap(find.byTooltip('모두 지우기'));
      await tester.pump();
      expect(controller.snapshot(), isNull);
      expect(await pixelAt(100, 100), DrawingCanvas.paperColor);
      expect(clearButton(tester).onPressed, isNull);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      expect(shown.points.length, count);
      expect(tester.takeException(), isNull);
    });
  }
}
