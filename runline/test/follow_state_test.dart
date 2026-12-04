import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:runline/features/auth/runline_auth.dart';
import 'package:runline/features/feed/feed_profile_screen.dart';
import 'package:runline/shared/media/runline_api.dart';

class FollowSession extends RunlineAuth {
  String? account = 'me';
  @override
  bool get isSignedIn => account != null;
  @override
  String? get userId => account;
  @override
  String? get accessToken => account == null ? null : 'token-$account';
  @override
  Future<bool> hasSession() async => isSignedIn;
  void switchAccount(String? value) {
    account = value;
    notifyListeners();
  }
}

Map<String, dynamic> profile(String id, {bool following = false}) => {
  'id': id,
  'nickname': id == 'me' ? '내 이름' : '함께 달리는 러너',
  'avatarUrl': null,
  'followerCount': id == 'me'
      ? 0
      : following
      ? 8
      : 7,
  'followingCount': id == 'me'
      ? following
            ? 4
            : 3
      : 0,
  'isFollowing': id != 'me' && following,
};

http.Response json(Object data, {int status = 200}) => http.Response.bytes(
  utf8.encode(jsonEncode(data)),
  status,
  headers: {'content-type': 'application/json'},
);

Map<String, dynamic> saved(bool following) => {
  'isFollowing': following,
  'profile': profile('other', following: following),
  'viewerProfile': profile('me', following: following),
};

RunlineApi apiFor(
  Future<http.Response> Function(http.Request) handler, {
  FollowSession? session,
}) => RunlineApi(
  session: session ?? FollowSession(),
  baseUri: Uri.parse('https://api.example.com'),
  client: MockClient(handler),
);

void main() {
  testWidgets(
    'confirmed counts and button do not get replaced by a stale follow-up GET',
    (tester) async {
      var reads = 0;
      final api = apiFor((request) async {
        if (request.url.path == '/api/v1/me') {
          return json({'profile': profile('me')});
        }
        if (request.url.path == '/api/v1/users/other/posts') {
          return json({'posts': [], 'nextCursor': null});
        }
        if (request.url.path.endsWith('/follow')) {
          return json(saved(request.method == 'PUT'));
        }
        reads++;
        // Deliberately keep returning the pre-mutation snapshot.
        return json({'profile': profile('other')});
      });
      await tester.pumpWidget(
        MaterialApp(
          home: FeedProfileScreen(userId: 'other', api: api),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('팔로우'));
      await tester.pumpAndSettle();
      expect(find.text('언팔로우'), findsOneWidget);
      expect(find.text('팔로워 8'), findsOneWidget);
      expect(reads, 1);
      await tester.tap(find.text('언팔로우'));
      await tester.pumpAndSettle();
      expect(find.text('팔로우'), findsOneWidget);
      expect(find.text('팔로워 7'), findsOneWidget);
      expect(reads, 1);
    },
  );

  testWidgets('a GET already in flight cannot undo a confirmed follow', (
    tester,
  ) async {
    final pending = Completer<http.Response>();
    var reads = 0;
    final api = apiFor((request) async {
      if (request.url.path == '/api/v1/me') {
        return json({'profile': profile('me')});
      }
      if (request.url.path == '/api/v1/users/other/posts') {
        return json({'posts': [], 'nextCursor': null});
      }
      if (request.method == 'PUT') return json(saved(true));
      reads++;
      return reads == 1 ? json({'profile': profile('other')}) : pending.future;
    });
    await tester.pumpWidget(
      MaterialApp(
        home: FeedProfileScreen(userId: 'other', api: api),
      ),
    );
    await tester.pumpAndSettle();
    final refresh = tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    await tester.pump();
    await api.json('/users/other/follow', method: 'PUT');
    pending.complete(json({'profile': profile('other')}));
    await refresh;
    await tester.pumpAndSettle();
    expect(find.text('언팔로우'), findsOneWidget);
    expect(find.text('팔로워 8'), findsOneWidget);
  });

  testWidgets(
    'following a runner updates the own profile below the open routes',
    (tester) async {
      var meReads = 0;
      final api = apiFor((request) async {
        switch (request.url.path) {
          case '/api/v1/me':
            meReads++;
            return json({'profile': profile('me')});
          case '/api/v1/me/posts':
            return json({'posts': [], 'nextCursor': null});
          case '/api/v1/users/me/followers':
            return json({
              'users': [profile('other')],
              'nextCursor': null,
            });
          case '/api/v1/users/other':
            return json({'profile': profile('other')});
          case '/api/v1/users/other/posts':
            return json({'posts': [], 'nextCursor': null});
          case '/api/v1/users/other/follow':
            return json(saved(true));
          default:
            throw StateError('Unexpected request ${request.url}');
        }
      });
      await tester.pumpWidget(MaterialApp(home: FeedProfileScreen(api: api)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('팔로워 0'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('함께 달리는 러너'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('팔로우'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('팔로잉 4'), findsOneWidget);
      expect(meReads, 2);
    },
  );

  test(
    'failed requests and old account responses do not publish follow changes',
    () async {
      final session = FollowSession();
      final pending = Completer<http.Response>();
      var fail = true;
      final api = apiFor(
        (request) async => fail
            ? json({
                'error': {'message': '실패'},
              }, status: 500)
            : pending.future,
        session: session,
      );
      var changes = 0;
      api.followChanges.addListener(() {
        if (api.followChanges.value != null) changes++;
      });
      await expectLater(
        api.json('/users/other/follow', method: 'PUT'),
        throwsA(isA<RunlineApiException>()),
      );
      expect(changes, 0);
      fail = false;
      final operation = api.json('/users/other/follow', method: 'PUT');
      await Future<void>.delayed(Duration.zero);
      session.switchAccount('another');
      pending.complete(json(saved(true)));
      await operation;
      expect(changes, 0);
    },
  );

  test(
    'authoritative idempotent snapshots do not increment counts twice',
    () async {
      final api = apiFor(
        (request) async => request.method == 'GET'
            ? json({'profile': profile('other')})
            : json(saved(true)),
      );
      await api.json('/users/other');
      var current = profile('other');
      api.followChanges.addListener(() {
        final change = api.followChanges.value;
        if (change != null) current = change.applyToProfile(current);
      });
      await api.json('/users/other/follow', method: 'PUT');
      await api.json('/users/other/follow', method: 'PUT');
      expect(current['isFollowing'], isTrue);
      expect(current['followerCount'], 8);
      expect(api.followChanges.value!.delta, 0);
    },
  );
}
