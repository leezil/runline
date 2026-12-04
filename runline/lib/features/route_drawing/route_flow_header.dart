import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/app_spacing.dart';
import '../../app/runline_tokens.dart';
import '../../shared/widgets/runline_icon.dart';

/// 루트 그리기 흐름 상단 바: "‹ 홈 / 루트 그리기 / 1 / 2" (시안 06·09).
/// 넓은 창에서는 구분선은 전체 폭, 내용은 본문 최대 폭으로 가운데 정렬한다.
class RouteFlowHeader extends StatelessWidget {
  const RouteFlowHeader({
    super.key,
    required this.backLabel,
    required this.title,
    required this.step,
  });

  final String backLabel;
  final String title;
  final String step;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      height: 44,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: t.separator, width: .5)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppLayout.maxContentWidth,
          ),
          child: SizedBox.expand(child: _content(context, t)),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, RunlineTokens t) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          title,
          style: TextStyle(
            color: t.label,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => Navigator.of(context).maybePop(),
            style: TextButton.styleFrom(
              foregroundColor: t.tint,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              textStyle: const TextStyle(fontSize: 17),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RunlineIcon(
                  RunlineIcons.chevronLeft,
                  size: 22,
                  strokeWidth: 2.4,
                  color: t.tint,
                ),
                Text(backLabel),
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: Text(
              step,
              style: TextStyle(
                color: t.secondary,
                fontSize: 13,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 하단 고정 버튼 영역 (흰 배경 + 위쪽 구분선). 버튼은 본문 최대 폭까지.
class RouteBottomBar extends StatelessWidget {
  const RouteBottomBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        math.max(AppSpacing.md, MediaQuery.viewPaddingOf(context).bottom),
      ),
      decoration: BoxDecoration(
        color: t.card,
        border: Border(top: BorderSide(color: t.separator, width: .5)),
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppLayout.maxContentWidth,
          ),
          child: child,
        ),
      ),
    );
  }
}
