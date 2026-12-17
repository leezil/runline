import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../app/app_spacing.dart';
import '../../app/runline_tokens.dart';
import '../../shared/widgets/runline_icon.dart';
import 'runline_auth.dart';
import 'web_test_login.dart';
import '../../app/app_strings.dart';

/// 카카오 로그인 바텀시트를 띄우고, 로그인에 성공하면 true.
/// 기준 시안: docs/design/RUNLINE_screens/01_login_kakao.png (jsx LoginSheet 인트로)
///
/// 정보 제공 동의(시안 02_login_consent)는 카카오 SDK가 직접 띄우므로 앱에서 만들지 않는다.
Future<bool> showLoginSheet(
  BuildContext context, {
  required TabAuthentication authentication,
}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => LoginSheet(authentication: authentication),
    ) ??
    false;

class LoginSheet extends StatefulWidget {
  const LoginSheet({super.key, required this.authentication});

  final TabAuthentication authentication;

  @override
  State<LoginSheet> createState() => _LoginSheetState();
}

class _LoginSheetState extends State<LoginSheet> {
  static const _kakaoYellow = Color(0xFFFEE500);
  static const _kakaoLabel = Color(0xD9000000); // rgba(0,0,0,0.85)

  bool _loading = false;
  String? _error;
  bool _termsNotice = false;

  bool get _webLoginUnavailable => kIsWeb && !webTestLoginEnabled;

  // 기존 LoginScreen과 같은 로그인 흐름 (웹은 테스트 로그인으로 이동, 그 외는 signIn)
  Future<void> _login() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (kIsWeb) {
        startWebTestLogin();
        return;
      }
      await widget.authentication.signIn();
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() => _error = context.tr('로그인에 실패했습니다. 서버 설정과 네트워크를 확인하고 다시 시도해주세요.'));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return PopScope(
      canPop: !_loading,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          6,
          AppSpacing.lg,
          math.max(34, MediaQuery.viewPaddingOf(context).bottom),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 드래그 핸들
            Container(
              width: 36,
              height: 5,
              decoration: BoxDecoration(
                color: t.tertiary,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Transform.translate(
                offset: const Offset(12, 0),
                child: IconButton(
                  tooltip: context.tr('닫기'),
                  onPressed: _loading ? null : () => Navigator.of(context).pop(false),
                  style: IconButton.styleFrom(
                    fixedSize: const Size.square(44),
                    padding: EdgeInsets.zero,
                  ),
                  icon: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: t.fill, shape: BoxShape.circle),
                    child: Center(
                      child: RunlineIcon(RunlineIcons.close, size: 18, strokeWidth: 2.4, color: t.label),
                    ),
                  ),
                ),
              ),
            ),
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: t.accent,
                borderRadius: BorderRadius.circular(AppRadius.tile),
              ),
              child: Center(
                child: RunlineIcon(
                  RunlineIcons.heartShape,
                  size: 40,
                  viewBox: const Size(390, 300),
                  strokeWidth: 26,
                  color: t.ink,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              context.tr('카카오로 3초 만에\nRUNLINE 시작하기'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: t.label,
                fontSize: 24,
                fontWeight: FontWeight.w700,
                height: 31 / 24,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              context.tr('로그인하면 달린 기록이 자동으로 저장돼요'),
              textAlign: TextAlign.center,
              style: TextStyle(color: t.secondary, fontSize: 15),
            ),
            if (_webLoginUnavailable) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                context.tr('웹 로그인은 테스트 빌드에서만 사용할 수 있습니다.'),
                textAlign: TextAlign.center,
                style: TextStyle(color: t.secondary, fontSize: 13),
              ),
            ],
            if (_error case final String message) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(color: t.red, fontSize: 13),
              ),
            ],
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton(
                onPressed: _loading || _webLoginUnavailable ? null : _login,
                style: FilledButton.styleFrom(
                  backgroundColor: _kakaoYellow,
                  foregroundColor: _kakaoLabel,
                  disabledBackgroundColor: _kakaoYellow.withValues(alpha: _loading ? 1 : 0.5),
                  disabledForegroundColor: _kakaoLabel,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
                  textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_loading)
                      const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xB3000000)),
                      )
                    else
                      const RunlineIcon(RunlineIcons.kakaoBubble, size: 20, fill: true, color: Colors.black),
                    const SizedBox(width: AppSpacing.xs),
                    Text(_loading ? context.tr('카카오 계정 확인 중…') : context.tr('카카오로 로그인')),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _TermsNotice(onTapTerms: () => setState(() => _termsNotice = true)),
            if (_termsNotice) ...[
              const SizedBox(height: AppSpacing.xxs),
              Text(context.tr('준비 중이에요'), style: TextStyle(color: t.tint, fontSize: 12, fontWeight: FontWeight.w600)),
            ],
          ],
        ),
      ),
    );
  }
}

/// "계속하면 이용약관과 개인정보 처리방침에 동의하게 돼요"
class _TermsNotice extends StatelessWidget {
  const _TermsNotice({required this.onTapTerms});

  final VoidCallback onTapTerms;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final base = TextStyle(color: t.secondary, fontSize: 12, height: 17 / 12);
    // TODO: 기능 연결 필요 (시안 01_login_kakao) - 이용약관·개인정보 처리방침 화면. 지금은 "준비 중이에요" 안내만 표시
    Widget link(String text) => GestureDetector(
      onTap: onTapTerms,
      child: Text(text, style: base.copyWith(decoration: TextDecoration.underline)),
    );
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        Text(context.tr('계속하면 '), style: base),
        link(context.tr('이용약관')),
        Text(context.tr('과 '), style: base),
        link(context.tr('개인정보 처리방침')),
        Text(context.tr('에 동의하게 돼요'), style: base),
      ],
    );
  }
}
