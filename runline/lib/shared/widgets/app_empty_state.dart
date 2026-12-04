import 'package:flutter/material.dart';

import '../../app/app_spacing.dart';
import '../../app/runline_tokens.dart';
import 'app_button.dart';

/// 빈 화면 안내. 시안의 EmptyState.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 64, 40, AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: t.grouped,
              borderRadius: BorderRadius.circular(AppRadius.tile),
            ),
            child: Icon(icon, size: 34, color: t.tint),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(color: t.label, fontSize: 20, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TextStyle(color: t.secondary, fontSize: 15, height: 21 / 15),
          ),
          if (actionLabel case final String label) ...[
            const SizedBox(height: AppSpacing.lg),
            AppButton(label: label, onPressed: onAction),
          ],
          if (secondaryLabel case final String label) ...[
            const SizedBox(height: AppSpacing.xs),
            AppButton(
              label: label,
              onPressed: onSecondary,
              variant: AppButtonVariant.text,
            ),
          ],
        ],
      ),
    );
  }
}
