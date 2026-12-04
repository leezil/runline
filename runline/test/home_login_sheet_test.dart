import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:runline/app/app_theme.dart';
import 'package:runline/features/auth/login_sheet.dart';
import 'package:runline/features/auth/runline_auth.dart';
import 'package:runline/features/navigation/main_shell.dart';
import 'package:runline/features/settings/settings_screen.dart';

class _FakeAuthentication implements TabAuthentication {
  _FakeAuthentication({this.signedIn = false, this.fail = false});

  bool signedIn;
  bool fail;
  int signInCalls = 0;

  @override
  Future<bool> hasSession() async => signedIn;

  @override
  Future<void> signIn() async {
    signInCalls++;
    if (fail) throw StateError('rejected');
    signedIn = true;
  }
}

Future<void> _pumpShell(WidgetTester tester, _FakeAuthentication auth) async {
  await tester.pumpWidget(
    MaterialApp(theme: AppTheme.light, home: MainShell(authentication: auth)),
  );
  await tester.pumpAndSettle();
}

void main() {
  FlutterSecureStorage.setMockInitialValues({});

  testWidgets('signed-out profile opens the Kakao login sheet and signs in', (
    tester,
  ) async {
    final auth = _FakeAuthentication();
    await _pumpShell(tester, auth);

    await tester.tap(find.text('로그인하기'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginSheet), findsOneWidget);
    expect(find.text('카카오로 3초 만에\nRUNLINE 시작하기'), findsOneWidget);
    expect(find.text('로그인하면 달린 기록이 자동으로 저장돼요'), findsOneWidget);
    expect(find.byType(SettingsScreen), findsNothing);

    await tester.tap(find.text('카카오로 로그인'));
    await tester.pumpAndSettle();

    expect(auth.signInCalls, 1);
    expect(find.byType(LoginSheet), findsNothing);
    expect(find.text('카카오 계정으로 로그인했어요'), findsOneWidget);
    expect(find.text('오늘도 좋은 하루예요'), findsOneWidget);
    expect(find.text('로그인하기'), findsNothing);
  });

  testWidgets('login failure keeps the sheet open with the existing message', (
    tester,
  ) async {
    final auth = _FakeAuthentication(fail: true);
    await _pumpShell(tester, auth);

    await tester.tap(find.text('로그인하기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('카카오로 로그인'));
    await tester.pumpAndSettle();

    expect(auth.signInCalls, 1);
    expect(find.byType(LoginSheet), findsOneWidget);
    expect(find.textContaining('로그인에 실패했습니다'), findsOneWidget);
    expect(find.text('로그인하기'), findsOneWidget);
  });

  testWidgets('close button and terms links do not sign in', (tester) async {
    final auth = _FakeAuthentication();
    await _pumpShell(tester, auth);

    await tester.tap(find.text('로그인하기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('이용약관'));
    await tester.pump();
    expect(find.text('준비 중이에요'), findsOneWidget);

    await tester.tap(find.byTooltip('닫기'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginSheet), findsNothing);
    expect(auth.signInCalls, 0);
    expect(find.text('로그인하기'), findsOneWidget);
  });

  testWidgets('signed-in profile still opens settings', (tester) async {
    final auth = _FakeAuthentication(signedIn: true);
    await _pumpShell(tester, auth);

    await tester.tap(find.text('오늘도 좋은 하루예요'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginSheet), findsNothing);
    expect(find.byType(SettingsScreen), findsOneWidget);
  });
}
