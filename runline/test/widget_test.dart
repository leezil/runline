// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:runline/features/auth/runline_auth.dart';
import 'package:runline/features/navigation/main_shell.dart';
import 'package:runline/features/running/history/running_history_repository.dart';
import 'package:runline/features/running/history/running_record.dart';
import 'package:runline/features/running/running_timer.dart';

import 'running_history_test.dart' show historyFixture;

import 'package:flutter_test/flutter_test.dart';

import 'running_navigation_integration_test.dart' show course, epoch, point;

import 'package:runline/shared/widgets/record_thumbnail.dart';
import 'package:runline/app/app_theme.dart';

import 'package:runline/app/app_preferences.dart';
import 'package:runline/main.dart';
import 'package:runline/shared/widgets/app_segmented.dart';

void main() {
  FlutterSecureStorage.setMockInitialValues({});
  testWidgets('shows the home tab by default', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const RunlineApp());
    await tester.pumpAndSettle();

    expect(find.text('로그인하기'), findsOneWidget);
    expect(find.text('이번 주 목표를 정해볼까요?'), findsOneWidget);
  });

  testWidgets('English language setting translates the app', (tester) async {
    await AppPreferences.setLanguage(AppLanguage.en);
    await tester.pumpWidget(const RunlineApp());
    await tester.pumpAndSettle();

    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Set a goal for this week?'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('로그인하기'), findsNothing);
  });

  testWidgets('theme setting switches light, dark and device brightness', (
    tester,
  ) async {
    Brightness brightness() =>
        Theme.of(tester.element(find.byType(MainShell))).brightness;

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(const RunlineApp());
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.dark);

    await AppPreferences.setTheme(AppThemeChoice.light);
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.light);

    await AppPreferences.setTheme(AppThemeChoice.dark);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.dark);
  });

  testWidgets('following the device picks Korean only for Korean phones', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('fr', 'FR')];
    await tester.pumpWidget(const RunlineApp());
    await tester.pumpAndSettle();
    expect(find.text('Log in'), findsOneWidget);

    tester.platformDispatcher.localesTestValue = const [Locale('ko', 'KR')];
    await tester.pumpAndSettle();
    expect(find.text('로그인하기'), findsOneWidget);
  });

  for (final tab in ['피드', '클럽']) {
    testWidgets('requires login before opening $tab', (tester) async {
      await tester.pumpWidget(const RunlineApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();

      expect(find.text('로그인이 필요합니다'), findsOneWidget);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        2,
      );
      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        2,
      );
    });
  }

  testWidgets('opens the selected tab after login succeeds', (tester) async {
    final auth = _TestAuthentication();
    await tester.pumpWidget(MaterialApp(home: MainShell(authentication: auth)));
    await tester.tap(find.text('피드'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('카카오 로그인'));
    await tester.pumpAndSettle();

    expect(find.text('로그인'), findsOneWidget);
    await tester.tap(find.text('카카오로 계속하기'));
    await tester.pumpAndSettle();

    expect(auth.signedIn, isTrue);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      4,
    );
    expect(find.text('로그인이 필요합니다'), findsNothing);
  });

  testWidgets('activity groups completed runs and opens their details', (
    tester,
  ) async {
    final repository = await RunningHistory.open();
    final record = historyFixture(status: RunningStatus.finished).toJson();
    record['startedAt'] = DateTime.now().toUtc().toIso8601String();
    await repository.save(RunningRecord.fromJson(record));

    await tester.pumpWidget(const RunlineApp());
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('활동'),
      ),
    );
    await tester.pumpAndSettle();
    // 기간 선택 (시안 15: 주/월/년 세그먼트, 기본 월)
    final segments = find.byWidgetPredicate((w) => w is AppSegmented);
    expect(
      find.descendant(of: segments, matching: find.text('주')),
      findsOneWidget,
    );
    await tester.tap(find.descendant(of: segments, matching: find.text('월')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('목표 러닝 · 미달성'),
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('activity-list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    // scrollUntilVisible은 항목이 빌드될 때까지만 스크롤하므로 탭바 뒤에 가려질 수 있다.
    await tester.ensureVisible(find.text('목표 러닝 · 미달성'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('목표 러닝 · 미달성'));
    await tester.pumpAndSettle();
    expect(find.text('러닝 기록 상세'), findsOneWidget);
  });

  testWidgets('activity stats skip runs shorter than 0.1km', (tester) async {
    final repository = await RunningHistory.open();
    final now = DateTime.now();
    final otherDay = now.day > 1
        ? now.subtract(const Duration(days: 1))
        : now.add(const Duration(days: 1));
    for (final (id, meters, date) in [
      ('long', 1500.0, now),
      ('short', 50.0, otherDay),
    ]) {
      final record = historyFixture(status: RunningStatus.finished).toJson();
      record['id'] = id;
      record['distanceMeters'] = meters;
      record['startedAt'] = date.toUtc().toIso8601String();
      await repository.save(RunningRecord.fromJson(record));
    }

    await tester.pumpWidget(const RunlineApp());
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('활동'),
      ),
    );
    await tester.pumpAndSettle();
    final segments = find.byWidgetPredicate((w) => w is AppSegmented);
    await tester.tap(find.descendant(of: segments, matching: find.text('월')));
    await tester.pumpAndSettle();

    // 50m 기록은 총 거리·횟수·달력에서 빠진다.
    expect(find.textContaining('1.5 km', findRichText: true), findsOneWidget);
    expect(find.text('1회'), findsOneWidget);
    expect(find.text('1일 달렸어요'), findsOneWidget);
    // 기록 자체는 지우지 않는다.
    expect(await repository.list(finished: true), hasLength(2));
  });

  // ── 러닝 기록 썸네일 ──
  Future<void> pumpThumb(
    WidgetTester tester,
    RunningRecord r,
    ThemeData theme,
  ) => tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Center(
        child: SizedBox(
          width: 120,
          height: 90,
          child: RecordThumbnail(record: r),
        ),
      ),
    ),
  );

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets('thumbnail draws map backdrop and paths '
        '(${theme.brightness.name})', (tester) async {
      for (final r in [
        _thumbRecord(withRoute: true),
        _thumbRecord(withRoute: true, withTrack: false),
        _thumbRecord(),
      ]) {
        await pumpThumb(tester, r, theme);
        expect(find.byKey(const Key('record-thumbnail-empty')), findsNothing);
        expect(find.byType(CustomPaint), findsWidgets);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('thumbnail without GPS shows the empty running label '
        '(${theme.brightness.name})', (tester) async {
      await pumpThumb(tester, _thumbRecord(withTrack: false), theme);
      expect(find.byKey(const Key('record-thumbnail-empty')), findsOneWidget);
      expect(find.text('이동 기록 없음'), findsOneWidget);
    });
  }

  test('thumbnail map backdrop is fixed per record id', () {
    final a = MapBackdrop.forId('record-a');
    final again = MapBackdrop.forId('record-a');
    expect(a, again);
    expect(again.roads, a.roads);
    expect(again.parks, a.parks);
    expect(again.river, a.river);
    expect(again.mirrored, a.mirrored);

    // 다른 기록은 도로·공원·강 배치가 다르다.
    final others = [for (var i = 0; i < 8; i++) MapBackdrop.forId('record-$i')];
    expect(others.map((b) => b.seed).toSet(), hasLength(others.length));
    for (final other in others) {
      expect(other.roads, isNot(a.roads));
      expect(other.parks, isNot(a.parks));
      expect(other.river, isNot(a.river));
    }
  });
}

class _TestAuthentication implements TabAuthentication {
  bool signedIn = false;

  @override
  Future<bool> hasSession() async => signedIn;

  @override
  Future<void> signIn() async {
    signedIn = true;
  }
}

RunningRecord _thumbRecord({bool withRoute = false, bool withTrack = true}) =>
    RunningRecord(
      id: 'thumb',
      startedAt: epoch,
      updatedAt: epoch,
      revision: 1,
      status: RunningStatus.finished,
      activeTime: const Duration(minutes: 1),
      distanceMeters: withTrack ? 60 : 0,
      points: withTrack ? [point(0, 0), point(30, 10), point(60, 20)] : [],
      segmentStarts: withTrack ? [0] : [],
      route: withRoute ? course() : null,
    );
