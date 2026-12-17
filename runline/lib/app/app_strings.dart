import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'strings_en.dart';

/// 앱 문구 번역. 한국어 원문을 키로 쓰고, 영어 사전([stringsEn])에 없으면 원문을 그대로 쓴다.
///
/// 화면에서는 `context.tr('한국어 원문')`으로 쓴다. 값이 들어가는 문구는
/// `{이름}` 자리를 두고 `context.tr('주 {n}회', {'n': days})`처럼 넘긴다.
/// 번역 위젯이 없는 곳(일부 위젯 테스트)에서는 한국어가 나온다.
class AppStrings {
  const AppStrings(this.locale);

  final Locale locale;

  static const ko = Locale('ko');
  static const en = Locale('en');
  static const supportedLocales = [ko, en];
  static const delegate = _AppStringsDelegate();

  /// 지금 앱 언어. [BuildContext]가 없는 도움 함수(오류 문구 등)에서 [tr]로 쓴다.
  /// 앱 언어가 바뀌면 번역 위젯이 불러올 때 함께 바뀐다.
  static AppStrings current = const AppStrings(ko);

  bool get isEnglish => locale.languageCode == 'en';

  /// 같은 한국어가 뜻에 따라 다르게 번역돼야 하면 `'기록|history'`처럼 `|` 뒤에
  /// 구분 이름을 붙인다. 한국어로는 `|` 앞만 나온다.
  String tr(String source, [Map<String, Object?> args = const {}]) {
    final english = isEnglish ? stringsEn[source] : null;
    final bar = source.indexOf('|');
    return format(
      english ?? (bar < 0 ? source : source.substring(0, bar)),
      args,
    );
  }

  /// `{이름}`을 값으로 바꾼다. 영어 사전의 `{이름:month}`는 1~12를 Jan~Dec로 바꾼다.
  static String format(String text, Map<String, Object?> args) {
    var out = text;
    args.forEach((key, value) {
      out = out.replaceAll('{$key}', '$value');
      if (value is int && value >= 1 && value <= 12) {
        out = out.replaceAll('{$key:month}', _months[value - 1]);
      }
    });
    return out;
  }

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static AppStrings of(BuildContext context) =>
      Localizations.of<AppStrings>(context, AppStrings) ?? const AppStrings(ko);

  /// 기기 언어 목록에서 앱 언어를 고른다. 한국어면 한국어, 그 밖에는 영어.
  static Locale resolve(List<Locale>? device) {
    for (final locale in device ?? const <Locale>[]) {
      if (locale.languageCode == 'ko') return ko;
      if (locale.languageCode == 'en') return en;
    }
    return device == null || device.isEmpty ? ko : en;
  }
}

class _AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const _AppStringsDelegate();

  @override
  bool isSupported(Locale locale) => AppStrings.supportedLocales.any(
    (l) => l.languageCode == locale.languageCode,
  );

  @override
  Future<AppStrings> load(Locale locale) =>
      SynchronousFuture(AppStrings.current = AppStrings(locale));

  @override
  bool shouldReload(_AppStringsDelegate old) => false;
}

/// [BuildContext] 없이 지금 앱 언어로 바꾼다 ([AppStrings.current]).
/// 화면 안에서는 `context.tr`을 쓴다 (언어가 바뀌면 다시 그려진다).
String tr(String source, [Map<String, Object?> args = const {}]) =>
    AppStrings.current.tr(source, args);

extension AppStringsContext on BuildContext {
  /// 한국어 원문 [source]를 지금 앱 언어로 바꾼다.
  String tr(String source, [Map<String, Object?> args = const {}]) =>
      AppStrings.of(this).tr(source, args);

  bool get isEnglish => AppStrings.of(this).isEnglish;
}
