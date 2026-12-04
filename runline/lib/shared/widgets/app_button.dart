import 'package:flutter/material.dart';

import '../../app/app_spacing.dart';
import '../../app/app_theme.dart';
import '../../app/runline_tokens.dart';

enum AppButtonVariant { primary, outlined, text, danger }

enum AppButtonSize { medium, large }

/// Shared button for primary actions, secondary outline actions, and text links.
///
/// primary: 핑크(accent) 채움 + ink 글자. 시안의 PrimaryButton.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.medium,
    this.icon,
    this.expand = true,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final IconData? icon;
  final bool expand;
  final bool isLoading;

  double get _height => switch (size) {
    AppButtonSize.medium => 50,
    AppButtonSize.large => 56,
  };

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isEnabled = onPressed != null && !isLoading;
    final foregroundColor = switch (variant) {
      AppButtonVariant.primary => t.ink,
      AppButtonVariant.outlined || AppButtonVariant.text => t.tint,
      AppButtonVariant.danger => Colors.white,
    };
    const textStyle = TextStyle(fontSize: 17, fontWeight: FontWeight.w600);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.button),
    );

    final child = isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: foregroundColor,
            ),
          )
        : icon == null
        ? Text(label)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20),
              const SizedBox(width: AppSpacing.xs),
              Text(label),
            ],
          );

    final button = switch (variant) {
      AppButtonVariant.primary => FilledButton(
        onPressed: isEnabled ? onPressed : null,
        style: FilledButton.styleFrom(
          backgroundColor: t.accent,
          foregroundColor: foregroundColor,
          disabledBackgroundColor: t.fill,
          disabledForegroundColor: t.tertiary,
          textStyle: textStyle,
          shape: shape,
        ).copyWith(overlayColor: AppTheme.accentOverlay),
        child: child,
      ),
      AppButtonVariant.outlined => OutlinedButton(
        onPressed: isEnabled ? onPressed : null,
        style: OutlinedButton.styleFrom(
          backgroundColor: t.card,
          foregroundColor: foregroundColor,
          disabledForegroundColor: t.tertiary,
          side: BorderSide(color: t.separator),
          textStyle: textStyle,
          shape: shape,
        ),
        child: child,
      ),
      AppButtonVariant.text => TextButton(
        onPressed: isEnabled ? onPressed : null,
        style: TextButton.styleFrom(
          foregroundColor: foregroundColor,
          disabledForegroundColor: t.tertiary,
          textStyle: textStyle.copyWith(fontWeight: FontWeight.w500),
        ),
        child: child,
      ),
      AppButtonVariant.danger => FilledButton(
        onPressed: isEnabled ? onPressed : null,
        style: FilledButton.styleFrom(
          backgroundColor: t.red,
          foregroundColor: foregroundColor,
          disabledBackgroundColor: t.fill,
          disabledForegroundColor: t.tertiary,
          textStyle: textStyle,
          shape: shape,
        ),
        child: child,
      ),
    };

    final constrainedButton = SizedBox(height: _height, child: button);
    return expand
        ? SizedBox(width: double.infinity, child: constrainedButton)
        : constrainedButton;
  }
}
