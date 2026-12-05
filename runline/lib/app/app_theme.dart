import 'package:flutter/material.dart';

import 'app_spacing.dart';
import 'runline_tokens.dart';

/// RUNLINE 테마. 기준 시안: docs/design/RunlinePrototype.jsx
///
/// [light]는 `MaterialApp.theme`, [dark]는 `MaterialApp.darkTheme`에 연결되어 있고
/// 설정 > 테마(라이트·다크·기기 설정 따르기)로 고릅니다.
abstract final class AppTheme {
  static final light = _build(RunlineTokens.light, Brightness.light);
  static final dark = _build(RunlineTokens.dark, Brightness.dark);

  /// 핑크(accent) 채움 버튼의 덧칠 색. Material 기본값은 글자색(ink)을 hover 8%·focus 10%
  /// 덧칠해 핑크가 보라빛으로 보이므로, hover·focus는 덧칠하지 않고 누를 때만 살짝 밝게 한다.
  static final accentOverlay = WidgetStateProperty.resolveWith<Color?>(
    (states) => states.contains(WidgetState.pressed)
        ? Colors.white.withValues(alpha: .24)
        : Colors.transparent,
  );

  /// 상태와 관계없이 그림자 없음 (styleFrom의 elevation은 hover +2, press +6이 붙음).
  static const flatElevation = WidgetStatePropertyAll<double>(0);

  /// 시안 FONT 스택 중 기기에 있는 것을 순서대로 사용.
  static const _fontFallback = [
    'SF Pro Text',
    'Apple SD Gothic Neo',
    'Pretendard',
    'Noto Sans KR',
  ];

  static ThemeData _build(RunlineTokens t, Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final onTint = isLight ? Colors.white : Colors.black;

    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: t.accent,
          brightness: brightness,
        ).copyWith(
          primary: t.tint,
          onPrimary: onTint,
          primaryContainer: t.soft,
          onPrimaryContainer: t.tint,
          secondary: t.strong,
          onSecondary: t.onStrong,
          tertiary: t.accent,
          onTertiary: t.ink,
          surface: t.card,
          onSurface: t.label,
          onSurfaceVariant: t.secondary,
          surfaceContainerLowest: t.card,
          surfaceContainerLow: t.card,
          surfaceContainer: t.grouped,
          surfaceContainerHigh: t.grouped,
          surfaceContainerHighest: t.grouped,
          outline: t.separator,
          outlineVariant: t.separator,
          error: t.red,
          onError: Colors.white,
          surfaceTint: Colors.transparent,
        );

    // iOS 텍스트 스타일 기준 (Large Title 34 / Headline 17 / Body 17 / Subhead 15 / Footnote 13)
    final textTheme = TextTheme(
      headlineLarge: TextStyle(
        color: t.label,
        fontSize: 34,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        height: 41 / 34,
      ),
      headlineMedium: TextStyle(
        color: t.label,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      headlineSmall: TextStyle(
        color: t.label,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
      titleLarge: TextStyle(
        color: t.label,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
      titleMedium: TextStyle(
        color: t.label,
        fontSize: 17,
        fontWeight: FontWeight.w600,
      ),
      titleSmall: TextStyle(
        color: t.label,
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: TextStyle(color: t.label, fontSize: 17),
      bodyMedium: TextStyle(color: t.label, fontSize: 15),
      bodySmall: TextStyle(color: t.secondary, fontSize: 13),
      labelLarge: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      labelMedium: TextStyle(
        color: t.secondary,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      labelSmall: TextStyle(
        color: t.secondary,
        fontSize: 11,
        fontWeight: FontWeight.w500,
      ),
    ).apply(fontFamilyFallback: _fontFallback);

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.button),
    );
    const buttonText = TextStyle(fontSize: 17, fontWeight: FontWeight.w600);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: t.grouped,
      canvasColor: t.grouped,
      dividerColor: t.separator,
      splashFactory: NoSplash.splashFactory,
      extensions: [t],
      appBarTheme: AppBarTheme(
        backgroundColor: t.grouped,
        foregroundColor: t.label,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: textTheme.titleMedium,
        iconTheme: IconThemeData(color: t.tint),
        actionsIconTheme: IconThemeData(color: t.tint),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: t.bar,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 25,
            color: states.contains(WidgetState.selected)
                ? t.tint
                : t.tabInactive,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? t.tint
                : t.tabInactive,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: t.accent,
          foregroundColor: t.ink,
          disabledBackgroundColor: t.fill,
          disabledForegroundColor: t.tertiary,
          minimumSize: const Size(64, 50),
          shape: buttonShape,
          textStyle: buttonText,
        ).copyWith(overlayColor: accentOverlay, elevation: flatElevation),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: t.accent,
          foregroundColor: t.ink,
          disabledBackgroundColor: t.fill,
          disabledForegroundColor: t.tertiary,
          minimumSize: const Size(64, 50),
          shape: buttonShape,
          textStyle: buttonText,
        ).copyWith(overlayColor: accentOverlay, elevation: flatElevation),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: t.tint,
          disabledForegroundColor: t.tertiary,
          side: BorderSide(color: t.separator),
          minimumSize: const Size(64, 50),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: t.tint,
          disabledForegroundColor: t.tertiary,
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: t.label),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? t.ink : Colors.white,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? t.accent : t.fill,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      cardTheme: CardThemeData(
        color: t.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        titleTextStyle: textTheme.headlineSmall,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: t.secondary),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.card,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: Colors.black.withValues(alpha: 0.3),
        dragHandleColor: t.tertiary,
        dragHandleSize: const Size(36, 5),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.fill,
        hintStyle: TextStyle(color: t.tertiary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          borderSide: BorderSide(color: t.tint, width: 1.5),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: t.separator,
        thickness: 0.5,
        space: 0.5,
      ),
      // 앱 전체 스낵바: 떠 있는(floating) 형태라 Scaffold가 탭바(bottomNavigationBar)
      // 위에 놓는다. 아래 여백을 따로 줘서 탭바 경계에 붙어 보이지 않게 한다.
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        insetPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        backgroundColor: const Color(0xEB111113), // rgba(17,17,19,0.92)
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 15),
        actionTextColor: t.accent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: t.tint,
        linearTrackColor: t.skeleton,
        circularTrackColor: Colors.transparent,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: t.tint,
        textColor: t.label,
        tileColor: Colors.transparent,
      ),
    );
  }
}
