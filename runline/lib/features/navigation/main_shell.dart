import 'package:flutter/material.dart';

import '../../app/app_spacing.dart';
import '../../app/runline_tokens.dart';
import '../activity/activity_screen.dart';
import '../auth/runline_auth.dart';
import '../auth/login_screen.dart';
import '../auth/login_sheet.dart';
import '../auth/web_test_login.dart';
import '../club/club_screen.dart';
import '../feed/feed_screen.dart';
import '../home/home_screen.dart';
import '../route/route_screen.dart';
import '../running/history/running_history_repository.dart';
import '../../shared/widgets/runline_icon.dart';
import 'login_required_dialog.dart';
import '../../app/app_strings.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, this.authentication});

  final TabAuthentication? authentication;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 2;
  bool _checkingLogin = false;
  Future<void>? _restoring;
  bool _hasSession = false;
  late final _auth = widget.authentication ?? RunlineAuth.instance;

  @override
  void initState() {
    super.initState();
    if (_auth case final RunlineAuth auth) {
      auth.addListener(_sessionChanged);
    }
    if (!hasWebLoginCallback) _restoring = _restoreSession();
    if (hasWebLoginCallback) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final success = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) =>
                LoginScreen(authentication: _auth, completeWebLogin: true),
          ),
        );
        if (mounted && success == true) {
          RunningHistory.notifyRunCompleted();
          setState(() {
            _hasSession = true;
            _currentIndex = 4;
          });
        }
      });
    }
  }

  Future<void> _restoreSession() async {
    try {
      final active = await _auth.hasSession();
      if (mounted) {
        setState(() => _hasSession = active);
        if (active) RunningHistory.notifyRunCompleted();
      }
    } catch (_) {
      // Network failures retain credentials; protected tabs retry validation.
    }
  }

  void _sessionChanged() {
    if (!mounted) return;
    final active = (_auth as RunlineAuth).isSignedIn;
    setState(() {
      _hasSession = active;
      if (!active && _requiresLogin(_currentIndex)) _currentIndex = 2;
    });
    RunningHistory.notifyRunCompleted();
  }

  @override
  void dispose() {
    if (_auth case final RunlineAuth auth) {
      auth.removeListener(_sessionChanged);
    }
    super.dispose();
  }

  bool _requiresLogin(int index) => index == 3 || index == 4;

  Future<void> _selectTab(int index) async {
    await _restoring;
    if (!mounted || _checkingLogin) return;
    if (!_requiresLogin(index)) {
      setState(() => _currentIndex = index);
      return;
    }

    _checkingLogin = true;
    try {
      final signedIn = await _auth.hasSession();
      if (!mounted) return;
      if (!signedIn) {
        setState(() {
          _hasSession = false;
          if (_requiresLogin(_currentIndex)) _currentIndex = 2;
        });
        // TODO: 기능 연결 필요 (시안 01_login_kakao) - 클럽·피드의 "로그인이 필요합니다" 대화상자와
        // 로그인 화면도 홈과 같은 로그인 시트(showLoginSheet)로 통일하기
        final login = await showLoginRequiredDialog(context);
        if (!mounted || !login) return;
        final success = await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => LoginScreen(authentication: _auth)),
        );
        if (success != true) return;
        RunningHistory.notifyRunCompleted();
      }
      if (mounted) {
        setState(() {
          _hasSession = true;
          _currentIndex = index;
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('로그인에 연결할 수 없습니다. 다시 시도해 주세요.'))),
        );
      }
    } finally {
      _checkingLogin = false;
    }
  }

  /// 홈 상단 "로그인하기" → 로그인 시트. 성공 처리는 클럽·피드 로그인 성공과 같다.
  Future<void> _openLoginSheet() async {
    final success = await showLoginSheet(context, authentication: _auth);
    if (!mounted || !success) return;
    RunningHistory.notifyRunCompleted();
    setState(() => _hasSession = true);
    ScaffoldMessenger.of(context).showSnackBar(
      // 닉네임은 홈에 없어서 시안의 "OO님," 없이 안내 (TODO 03_home 닉네임과 같은 이유)
      SnackBar(content: Text(context.tr('카카오 계정으로 로그인했어요'))),
    );
  }

  List<Widget> get _screens => [
    const RouteScreen(),
    const ActivityScreen(),
    HomeScreen(signedIn: _hasSession, onLoginRequested: _openLoginSheet),
    const ClubScreen(),
    const FeedScreen(),
  ];

  // 시안 03_home 탭바: 윤곽선 아이콘, 선택 시 굵게 + tint 색 (색은 테마의 navigationBarTheme)
  static NavigationDestination _destination(String icon, String label) =>
      NavigationDestination(
        icon: RunlineIcon(icon, strokeWidth: 1.8),
        selectedIcon: RunlineIcon(icon, strokeWidth: 2.3),
        label: label,
      );

  static List<NavigationDestination> _destinations(BuildContext context) => [
    _destination(RunlineIcons.map, context.tr('루트')),
    _destination(RunlineIcons.chart, context.tr('활동')),
    _destination(RunlineIcons.home, context.tr('홈')),
    _destination(RunlineIcons.club, context.tr('클럽')),
    _destination(RunlineIcons.feed, context.tr('피드')),
  ];

  /// 상태바 영역까지 이어지는 배경. 리디자인된 탭은 흰 배경(bg), 나머지는 기존 회색(grouped).
  /// 화면을 리디자인할 때마다 여기에 추가하고, 모두 끝나면 bg 하나로 정리한다.
  Color _backgroundFor(int index, RunlineTokens t) => switch (index) {
    0 || 1 || 2 || 3 || 4 => t.bg,
    _ => t.grouped,
  };

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Scaffold(
      backgroundColor: _backgroundFor(_currentIndex, t),
      body: SafeArea(
        bottom: false,
        // 웹·데스크톱처럼 상단 시스템 여백이 없는 환경에서도 맨 위 줄이 붙지 않게 최소 여백
        minimum: const EdgeInsets.only(top: 12),
        child: IndexedStack(
          index: _currentIndex,
          children: [
            for (var index = 0; index < _screens.length; index++)
              if (index == 0 && _currentIndex != index)
                const SizedBox.shrink()
              else if (!_requiresLogin(index) || _hasSession)
                _screens[index]
              else
                const SizedBox.shrink(),
          ],
        ),
      ),
      // 넓은 창에서는 배경은 전체 폭, 탭 항목은 본문과 같은 최대 폭으로 가운데 정렬
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: t.bar,
          border: Border(top: BorderSide(color: t.separator, width: 0.5)),
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.maxContentWidth,
            ),
            child: NavigationBar(
              // 시안 탭바 83pt = 49 + 홈 인디케이터 34. 탭 항목은 49 높이 전체가 터치 영역이다.
              height: 49,
              backgroundColor: Colors.transparent,
              selectedIndex: _currentIndex,
              onDestinationSelected: _selectTab,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: _destinations(context),
            ),
          ),
        ),
      ),
    );
  }
}
