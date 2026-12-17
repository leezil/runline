import 'package:flutter/material.dart';

import '../../app/app_spacing.dart';
import '../../app/runline_tokens.dart';

/// 설정식 그룹 목록 카드. 시안의 Card(title, note) + Item.
///
/// ```dart
/// AppListGroup(
///   title: '계정',
///   children: [
///     AppListItem(icon: Icons.person_outline, label: '프로필', onTap: ...),
///     AppListItem(label: '로그아웃', onTap: ..., last: true),
///   ],
/// )
/// ```
class AppListGroup extends StatelessWidget {
  const AppListGroup({
    super.key,
    required this.children,
    this.title,
    this.note,
    this.margin = const EdgeInsets.fromLTRB(AppSpacing.md, 20, AppSpacing.md, 0),
  });

  final List<Widget> children;
  final String? title;
  final String? note;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title case final String text)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xxs, 0, AppSpacing.xxs, AppSpacing.xs),
              child: Text(
                text,
                style: TextStyle(color: t.label, fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          Material(
            color: t.card,
            borderRadius: BorderRadius.circular(AppRadius.card),
            clipBehavior: Clip.antiAlias,
            child: Column(mainAxisSize: MainAxisSize.min, children: children),
          ),
          if (note case final String text)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xxs, AppSpacing.xs, AppSpacing.xxs, 0),
              child: Text(
                text,
                style: TextStyle(color: t.secondary, fontSize: 13, height: 18 / 13),
              ),
            ),
        ],
      ),
    );
  }
}

/// [AppListGroup] 안의 한 줄. [onTap]이 있으면 chevron을 표시합니다.
class AppListItem extends StatelessWidget {
  const AppListItem({
    super.key,
    required this.label,
    this.icon,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
    this.last = false,
    this.enabled = true,
  });

  final String label;
  final IconData? icon;
  final String? subtitle;
  final String? value;

  /// 지정하면 기본 chevron 대신 표시 (예: Switch).
  final Widget? trailing;
  final VoidCallback? onTap;

  /// 마지막 줄이면 아래 구분선을 숨깁니다.
  final bool last;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final trailingWidget =
        trailing ?? (onTap != null ? Icon(Icons.chevron_right_rounded, size: 22, color: t.tertiary) : null);

    final row = Row(
      children: [
        if (icon case final IconData iconData) ...[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: t.soft, shape: BoxShape.circle),
            child: Icon(iconData, size: 20, color: t.tint),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        Expanded(
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.only(right: AppSpacing.md),
            decoration: BoxDecoration(
              border: last ? null : Border(bottom: BorderSide(color: t.separator, width: 0.5)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          label,
                          style: TextStyle(color: t.label, fontSize: 16, fontWeight: FontWeight.w500),
                        ),
                        if (subtitle case final String text) ...[
                          const SizedBox(height: 2),
                          Text(text, style: TextStyle(color: t.secondary, fontSize: 13)),
                        ],
                      ],
                    ),
                  ),
                ),
                if (value case final String text) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    text,
                    style: TextStyle(color: t.secondary, fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                ],
                if (trailingWidget != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  trailingWidget,
                ],
              ],
            ),
          ),
        ),
      ],
    );

    final content = Padding(
      padding: const EdgeInsets.only(left: AppSpacing.md),
      child: row,
    );

    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: onTap == null
          ? content
          : InkWell(onTap: enabled ? onTap : null, child: content),
    );
  }
}
