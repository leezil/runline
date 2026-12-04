import 'package:flutter/material.dart';

import '../../app/app_spacing.dart';
import '../../app/runline_tokens.dart';

/// 필터 칩. 선택: strong 채움 + onStrong 글자 / 미선택: card + 얇은 테두리.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.icon,
    this.selected = false,
    this.onTap,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final foreground = selected ? t.onStrong : t.label;
    final radius = BorderRadius.circular(AppRadius.pill);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? t.strong : t.card,
            border: Border.all(color: selected ? t.strong : t.separator),
            borderRadius: radius,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon case final IconData chipIcon) ...[
                Icon(chipIcon, size: 16, color: foreground),
                const SizedBox(width: AppSpacing.xxs),
              ],
              Text(
                label,
                style: TextStyle(
                  color: foreground,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
