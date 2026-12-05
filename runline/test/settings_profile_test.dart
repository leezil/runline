import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:runline/features/club/club_settings_screen.dart';
import 'package:runline/features/feed/widgets/feed_avatar.dart';
import 'package:geolocator/geolocator.dart';
import 'package:runline/features/running/history/running_history_repository.dart';
import 'package:runline/features/running/history/running_record.dart';
import 'package:runline/features/running/running_timer.dart';
import 'package:runline/features/settings/settings_data.dart';
import 'package:runline/features/settings/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:runline/shared/media/image_optimizer.dart';
import 'package:runline/shared/media/image_picker_field.dart';
import 'package:runline/shared/media/runline_api.dart';

import 'running_history_test.dart' show historyFixture;
import 'support/test_runline_auth.dart';

class SignOutAuth extends TestRunlineAuth {
  int signOuts = 0;
  @override
  Future<void> signOut() async {
    signOuts++;
    setAccessToken(null);
  }
}

RunningRecord finishedRun(String id, double km, DateTime startedAt) {
  final json = historyFixture(status: RunningStatus.finished).toJson();
  json['id'] = id;
  json['startedAt'] = startedAt.toUtc().toIso8601String();
  json['distanceMeters'] = km * 1000;
  return RunningRecord.fromJson(json);
}

http.Response json(Object data, {int status = 200}) => http.Response.bytes(
  utf8.encode(jsonEncode(data)),
  status,
  headers: {'content-type': 'application/json'},
);

class ProfileServer {
  final session = TestRunlineAuth()..setAccessToken('token');
  final photo = img.encodePng(img.Image(width: 2, height: 2));
  String name = '기존 러너';
  String? avatar;
  bool failSave = false;
  int saves = 0, uploads = 0;

  late final api = RunlineApi(
    session: session,
    baseUri: Uri.parse('https://api.example.com'),
    client: MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer token');
      switch (request.url.path) {
        case '/api/v1/me':
          return json({
            'profile': {
              'id': 'test-user',
              'nickname': name,
              'avatarUrl': avatar,
            },
          });
        case '/api/v1/me/profile':
          if (request.method == 'PATCH') {
            saves++;
            if (failSave) {
              return json({
                'error': {'message': '저장을 다시 시도해주세요.'},
              }, status: 500);
            }
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            name = body['nickname'] as String? ?? name;
            if (body.containsKey('avatarUrl')) avatar = null;
          }
          return json({
            'profile': {
              'id': 'test-user',
              'nickname': name,
              'avatar_url': avatar,
            },
          });
        case '/api/v1/me/avatar':
          expect(request.method, 'POST');
          expect(
            request.headers['content-type'],
            startsWith('multipart/form-data;'),
          );
          uploads++;
          avatar = '/api/v1/media/images/new-avatar';
          return json({
            'ok': true,
            'image': {'url': avatar},
          }, status: 201);
        case '/api/v1/media/images/new-avatar':
          return http.Response.bytes(
            photo,
            200,
            headers: {'content-type': 'image/png'},
          );
        default:
          fail('Unexpected request: ${request.method} ${request.url}');
      }
    }),
  );
}

Future<void> launch(WidgetTester tester, RunlineApi api) async {
  await tester.pumpWidget(MaterialApp(home: SettingsScreen(api: api)));
  await tester.pumpAndSettle();
}

Future<void> edit(WidgetTester tester) async {
  await tester.ensureVisible(find.text('프로필 편집'));
  await tester.tap(find.text('프로필 편집'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'settings edits the actual shared name and rejects a blank name',
    (tester) async {
      final server = ProfileServer();
      await launch(tester, server.api);
      expect(find.text('기존 러너'), findsOneWidget);
      expect(find.text('민지 러너'), findsNothing);
      expect(find.text('runline@runner.com'), findsNothing);
      await edit(tester);
      expect(find.byType(ClubProfileEditorScreen), findsOneWidget);
      final name = find.widgetWithText(TextFormField, '닉네임');
      await tester.enterText(name, '   ');
      await tester.tap(find.text('프로필 저장'));
      await tester.pumpAndSettle();
      expect(find.text('닉네임을 입력해주세요.'), findsOneWidget);
      expect(server.saves, 0);
      await tester.enterText(name, '  새 러너  ');
      await tester.tap(find.text('프로필 저장'));
      await tester.pumpAndSettle();
      expect(server.name, '새 러너');
      expect(server.saves, 1);
      expect(find.byType(ClubProfileEditorScreen), findsNothing);
      expect(find.text('새 러너'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('photo upload preserves the name draft and refreshes settings', (
    tester,
  ) async {
    final server = ProfileServer();
    await launch(tester, server.api);
    await edit(tester);
    await tester.enterText(find.widgetWithText(TextFormField, '닉네임'), '사진과 이름');
    await tester.tap(find.text('프로필 사진 변경'));
    await tester.pumpAndSettle();
    tester.widget<UploadImagePicker>(find.byType(UploadImagePicker)).onChanged([
      OptimizedUploadImage(
        bytes: server.photo,
        contentType: 'image/png',
        filename: 'profile.png',
        width: 2,
        height: 2,
      ),
    ]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(server.uploads, 1);
    expect(find.text('사진과 이름'), findsOneWidget);
    expect(
      tester.widget<FeedAvatar>(find.byType(FeedAvatar).last).avatarUrl,
      server.avatar,
    );
    await tester.tap(find.text('프로필 저장'));
    await tester.pumpAndSettle();
    expect(find.text('사진과 이름'), findsOneWidget);
    expect(
      tester.widget<FeedAvatar>(find.byType(FeedAvatar)).avatarUrl,
      server.avatar,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed save retains the entered name and can be retried', (
    tester,
  ) async {
    final server = ProfileServer()..failSave = true;
    await launch(tester, server.api);
    await edit(tester);
    await tester.enterText(find.widgetWithText(TextFormField, '닉네임'), '다시 달리기');
    await tester.tap(find.text('프로필 저장'));
    await tester.pumpAndSettle();
    expect(find.byType(ClubProfileEditorScreen), findsOneWidget);
    expect(find.text('다시 달리기'), findsOneWidget);
    expect(server.name, '기존 러너');
    expect(find.text('저장을 다시 시도해주세요.'), findsOneWidget);
    server.failSave = false;
    await tester.tap(find.text('프로필 저장'));
    await tester.pumpAndSettle();
    expect(server.name, '다시 달리기');
    expect(find.byType(ClubProfileEditorScreen), findsNothing);
  });

  testWidgets('logout discards a late profile response', (tester) async {
    final session = TestRunlineAuth()..setAccessToken('token');
    final pending = Completer<http.Response>();
    final api = RunlineApi(
      session: session,
      baseUri: Uri.parse('https://api.example.com'),
      client: MockClient((_) => pending.future),
    );
    await tester.pumpWidget(MaterialApp(home: SettingsScreen(api: api)));
    await tester.pump();
    session.setAccessToken(null);
    pending.complete(
      json({
        'profile': {'nickname': '이전 계정', 'avatarUrl': null},
      }),
    );
    await tester.pumpAndSettle();
    expect(find.text('이전 계정'), findsNothing);
    expect(find.text('로그인 후 프로필을 편집해주세요.'), findsOneWidget);
  });

  testWidgets(
    'signed-out profile editing prompts for login without a request',
    (tester) async {
      var requests = 0;
      final api = RunlineApi(
        session: TestRunlineAuth(),
        baseUri: Uri.parse('https://api.example.com'),
        client: MockClient((_) async {
          requests++;
          return json({});
        }),
      );
      await launch(tester, api);
      await edit(tester);
      expect(find.byType(ClubProfileEditorScreen), findsNothing);
      expect(requests, 0);
      expect(find.text('로그인 후 프로필을 편집해주세요.'), findsNWidgets(2));
    },
  );

  test('challenges come only from finished local records', () {
    final early = DateTime(2026, 3, 2, 5, 30);
    final noon = DateTime(2026, 3, 3, 12);
    final list = challengesFrom([
      finishedRun('a', 6, early),
      finishedRun('b', 3.5, noon),
      historyFixture(), // 끝나지 않은 기록은 세지 않는다.
    ]);
    Challenge named(String title) => list.firstWhere((c) => c.title == title);
    expect(named('첫 러닝').done, isTrue);
    expect(named('첫 5km').done, isTrue);
    expect(named('10km 러너').value, 6);
    expect(named('10km 러너').done, isFalse);
    expect(named('누적 50km').value, closeTo(9.5, 1e-9));
    expect(named('꾸준한 러너').value, 2);
    expect(named('새벽 러너').value, 1);
    expect(named('첫 그림 완성').done, isFalse);
    expect(challengesFrom(const []).where((c) => c.done), isEmpty);
  });

  testWidgets('settings opens challenge, theme and language details', (
    tester,
  ) async {
    final repository = await RunningHistory.open();
    await repository.save(finishedRun('long', 6, DateTime(2026, 3, 2, 8)));
    await launch(tester, ProfileServer().api);
    // 기록 1개(6km): 첫 러닝·첫 5km 달성
    expect(find.text('2/9'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('settings-challenges')));
    await tester.tap(find.byKey(const Key('settings-challenges')));
    await tester.pumpAndSettle();
    expect(find.text('지금까지 모은 배지'), findsOneWidget);
    expect(find.text('2 / 9', findRichText: true), findsOneWidget);
    final list = find
        .descendant(
          of: find.byType(SettingsChallengesScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('6.0km / 10.0km'),
      200,
      scrollable: list,
    );
    expect(find.text('6.0km / 10.0km'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('첫 5km'), 200, scrollable: list);
    expect(find.text('달성!'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('테마'));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.byKey(const ValueKey('theme-light'))),
      isSemantics(isSelected: true),
    );
    await tester.tap(find.byKey(const ValueKey('theme-dark')));
    await tester.pump();
    expect(find.text('준비 중이에요'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('언어'));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('language-en')));
    await tester.pump();
    expect(find.text('준비 중이에요'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('notification switches are saved on the phone', (tester) async {
    await launch(tester, ProfileServer().api);
    expect(find.text('켜짐'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('settings-notifications')));
    await tester.tap(find.byKey(const Key('settings-notifications')));
    await tester.pumpAndSettle();

    Switch toggle(String key) => tester.widget<Switch>(
      find.descendant(of: find.byKey(Key(key)), matching: find.byType(Switch)),
    );
    expect(toggle('notification-social').value, isFalse);
    await tester.tap(find.byKey(const Key('notification-social')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('remind-오전 6:30')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('notification-all')));
    await tester.pumpAndSettle();
    // 전체를 끄면 나머지 스위치는 막히고 시간 고르기는 숨는다.
    expect(toggle('notification-remind').onChanged, isNull);
    expect(find.byKey(const ValueKey('remind-오전 6:30')), findsNothing);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('notification_all'), isFalse);
    expect(prefs.getBool('notification_social'), isTrue);
    expect(prefs.getString('notification_remindTime'), '오전 6:30');

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('꺼짐'), findsOneWidget);
    final saved = await NotificationSettingsStore.load();
    expect(saved.all, isFalse);
    expect(saved.social, isTrue);
    expect(saved.remindTime, '오전 6:30');
  });

  testWidgets(
    'privacy shows location permission, signs out, server items wait',
    (tester) async {
      final session = SignOutAuth()..setAccessToken('token');
      final api = RunlineApi(
        session: session,
        baseUri: Uri.parse('https://api.example.com'),
        client: MockClient((_) async => json({})),
      );
      var opened = 0;
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          home: const Scaffold(body: Text('홈')),
        ),
      );
      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => PrivacySettingsScreen(
            api: api,
            checkPermission: () async => LocationPermission.whileInUse,
            openAppSettings: () async {
              opened++;
              return true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('앱 사용 중'), findsOneWidget);
      await tester.tap(find.byKey(const Key('privacy-location-permission')));
      await tester.pump();
      expect(opened, 1);

      await tester.tap(find.byKey(const ValueKey('privacy-scope-me')));
      await tester.pump();
      expect(find.text('준비 중이에요'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('privacy-delete-account')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('privacy-delete-account')));
      await tester.pump();
      expect(find.text('준비 중이에요'), findsOneWidget);
      expect(session.signOuts, 0);

      await tester.tap(find.byKey(const Key('privacy-sign-out')));
      await tester.pumpAndSettle();
      expect(session.signOuts, 1);
      expect(find.text('홈'), findsOneWidget);
    },
  );
}
