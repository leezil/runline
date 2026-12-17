import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_strings.dart';

/// 앱 언어 선택. [system]은 기기 언어를 따른다.
enum AppLanguage { system, ko, en }

/// 앱 테마 선택. [system]은 기기의 라이트·다크 설정을 따른다.
enum AppThemeChoice { system, light, dark }

/// 폰에 저장하는 앱 전체 설정 (언어·테마). 앱 맨 위 [MaterialApp]이 듣는다.
abstract final class AppPreferences {
  static const languageKey = 'app_language';
  static const themeKey = 'app_theme';

  static final language = ValueNotifier<AppLanguage>(AppLanguage.system);

  /// 라이트·다크·기기 설정 따르기.
  static final theme = ValueNotifier<AppThemeChoice>(AppThemeChoice.system);

  /// 언어·테마 중 하나가 바뀌면 알린다.
  static final changes = Listenable.merge([language, theme]);

  /// 고른 언어. 기기 설정 따르기면 null.
  static Locale? get locale => switch (language.value) {
    AppLanguage.system => null,
    AppLanguage.ko => AppStrings.ko,
    AppLanguage.en => AppStrings.en,
  };

  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      language.value =
          AppLanguage.values.asNameMap()[prefs.getString(languageKey)] ??
          AppLanguage.system;
      theme.value =
          AppThemeChoice.values.asNameMap()[prefs.getString(themeKey)] ??
          AppThemeChoice.system;
    } catch (_) {
      language.value = AppLanguage.system;
      theme.value = AppThemeChoice.system;
    }
  }

  static Future<void> setTheme(AppThemeChoice value) async {
    theme.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(themeKey, value.name);
  }

  static Future<void> setLanguage(AppLanguage value) async {
    language.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(languageKey, value.name);
  }

  /// 테스트마다 처음 값으로 돌린다.
  @visibleForTesting
  static void reset() {
    language.value = AppLanguage.system;
    theme.value = AppThemeChoice.system;
    AppStrings.current = const AppStrings(AppStrings.ko);
  }
}
