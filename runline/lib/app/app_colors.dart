import 'runline_tokens.dart';

/// 기존 화면 호환용 색상 별칭 (라이트 테마 고정값).
///
/// 이름은 그대로 두고 값만 리디자인 라이트 팔레트로 연결했습니다.
/// 리디자인하는 화면은 이 클래스 대신 `context.tokens`([RunlineTokens])로
/// 옮겨 주세요. 모든 화면이 옮겨진 뒤 다크 모드를 켭니다.
abstract final class AppColors {
  /// 배경 위 강조 글자·아이콘, 흰 글자를 올리는 강조 면 모두에 쓰이므로
  /// 대비가 충분한 진한 핑크(tint)를 가리킵니다. 채움용 밝은 핑크는 [accent].
  static const primary = RunlinePalette.lightTint;
  static const background = RunlinePalette.lightGrouped;
  static const surface = RunlinePalette.lightCard;
  static const text = RunlinePalette.lightLabel;
  static const subText = RunlinePalette.lightSecondary;
  static const border = RunlinePalette.lightSeparator;

  /// 브랜드 핑크 채움. 위 글자는 [onAccent].
  static const accent = RunlinePalette.accent;
  static const onAccent = RunlinePalette.ink;
}
