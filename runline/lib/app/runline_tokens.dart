import 'package:flutter/material.dart';

/// RUNLINE 리디자인 원시 색상값.
///
/// 기준 시안: `docs/design/RunlinePrototype.jsx`의 `T` / `THEMES`.
/// 화면 코드에서는 이 값을 직접 쓰지 말고 [RunlineTokens]를 쓰세요
/// (`context.tokens.tint` 등). [AppColors] 호환 별칭만 이 값을 직접 참조합니다.
abstract final class RunlinePalette {
  // 테마와 무관한 고정 색
  /// 브랜드 핑크. 채움(버튼·경로·배지)에만 쓰고, 위 글자는 항상 [ink].
  static const accent = Color(0xFFFF6EF0);

  /// 핑크 채움 위 글자색.
  static const ink = Color(0xFF111113);
  static const green = Color(0xFF34C759);
  static const red = Color(0xFFFF3B30);

  // 라이트
  static const lightTint = Color(0xFFB0139A);
  static const lightStrong = Color(0xFF111113);
  static const lightOnStrong = Color(0xFFFFFFFF);
  static const lightLabel = Color(0xFF000000);
  static const lightSecondary = Color(0x993C3C43); // rgba(60,60,67,0.6)
  static const lightTertiary = Color(0x4D3C3C43); // rgba(60,60,67,0.3)
  static const lightBg = Color(0xFFFFFFFF);
  static const lightCard = Color(0xFFFFFFFF);
  static const lightGrouped = Color(0xFFF2F2F7);
  static const lightFill = Color(0x1F767680); // rgba(118,118,128,0.12)
  static const lightSeparator = Color(0x4A3C3C43); // rgba(60,60,67,0.29)
  static const lightTabInactive = Color(0xFF6E6E73);
  static const lightSkeleton = Color(0xFFE5E5EA);
  static const lightSoft = Color(0xFFFFF2FD);
  static const lightSoftStrong = Color(0xFFF9C9F2);
  static const lightSegment = Color(0xFFFFFFFF);
  static const lightBar = Color(0xE0FFFFFF); // rgba(255,255,255,0.88)
  static const lightAvatar = Color(0xFF111113);
  static const lightAvatarSoft = Color(0xFFEDE7F6);
  static const lightWarnBg = Color(0xFFFFF4E5);
  static const lightWarnText = Color(0xFF5C4300);
  static const lightMapBg = Color(0xFFEEF0F3);
  static const lightMapRoad = Color(0xFFFFFFFF);
  static const lightMapPark = Color(0xFFDCEFDF);
  static const lightMapRiver = Color(0xFFD3E4F7);
  static const lightCanvas = Color(0xFFFAFAFC);
  static const lightDots = Color(0xFFD1D1D6);

  // 다크
  static const darkTint = Color(0xFFFF8AF3);
  static const darkStrong = Color(0xFFF2F2F7);
  static const darkOnStrong = Color(0xFF000000);
  static const darkLabel = Color(0xFFFFFFFF);
  static const darkSecondary = Color(0x99EBEBF5); // rgba(235,235,245,0.6)
  static const darkTertiary = Color(0x4DEBEBF5); // rgba(235,235,245,0.3)
  static const darkBg = Color(0xFF000000);
  static const darkCard = Color(0xFF1C1C1E);
  static const darkGrouped = Color(0xFF1C1C1E);
  static const darkFill = Color(0x3D767680); // rgba(118,118,128,0.24)
  static const darkSeparator = Color(0xA6545458); // rgba(84,84,88,0.65)
  static const darkTabInactive = Color(0xFF8E8E93);
  static const darkSkeleton = Color(0xFF2C2C2E);
  static const darkSoft = Color(0x24FF6EF0); // rgba(255,110,240,0.14)
  static const darkSoftStrong = Color(0xFF6B2A63);
  static const darkSegment = Color(0xFF636366);
  static const darkBar = Color(0xE0161618); // rgba(22,22,24,0.88)
  static const darkAvatar = Color(0xFF2C2C2E);
  static const darkAvatarSoft = Color(0xFF3A3354);
  static const darkWarnBg = Color(0xFF3A2A0E);
  static const darkWarnText = Color(0xFFFFD8A0);
  static const darkMapBg = Color(0xFF1E2026);
  static const darkMapRoad = Color(0xFF30333C);
  static const darkMapPark = Color(0xFF1F3326);
  static const darkMapRiver = Color(0xFF1C2B40);
  static const darkCanvas = Color(0xFF1C1C1E);
  static const darkDots = Color(0xFF3A3A3C);
}

/// 라이트/다크에 따라 달라지는 RUNLINE 디자인 토큰.
///
/// `ThemeData.extensions`에 등록되어 있으며 [RunlineTokensContext.tokens]로 읽습니다.
/// 리디자인하는 화면은 [AppColors] 대신 이 토큰을 쓰세요.
@immutable
class RunlineTokens extends ThemeExtension<RunlineTokens> {
  const RunlineTokens({
    required this.accent,
    required this.ink,
    required this.tint,
    required this.strong,
    required this.onStrong,
    required this.label,
    required this.secondary,
    required this.tertiary,
    required this.bg,
    required this.card,
    required this.grouped,
    required this.fill,
    required this.separator,
    required this.tabInactive,
    required this.skeleton,
    required this.soft,
    required this.softStrong,
    required this.segment,
    required this.bar,
    required this.avatar,
    required this.avatarSoft,
    required this.warnBg,
    required this.warnText,
    required this.mapBg,
    required this.mapRoad,
    required this.mapPark,
    required this.mapRiver,
    required this.canvas,
    required this.dots,
    required this.green,
    required this.red,
  });

  /// 브랜드 핑크 채움. 위 글자는 [ink].
  final Color accent;

  /// [accent] 위 글자색 (테마 무관 고정).
  final Color ink;

  /// 배경 위 텍스트·아이콘용 핑크.
  final Color tint;

  /// 강조 면 (라이트 검정 / 다크 흰색). 위 글자는 [onStrong].
  final Color strong;
  final Color onStrong;

  /// 본문 글자.
  final Color label;

  /// 보조 글자.
  final Color secondary;

  /// 3차 글자·비활성 아이콘·chevron.
  final Color tertiary;

  /// 화면 기본 배경.
  final Color bg;

  /// 카드·시트 면.
  final Color card;

  /// 그룹 목록 배경 (카드 아래 깔리는 회색).
  final Color grouped;

  /// 입력창·세그먼트 트랙·원형 버튼 채움.
  final Color fill;

  /// 구분선·얇은 테두리.
  final Color separator;

  /// 탭바 비활성 아이콘.
  final Color tabInactive;

  /// 스켈레톤·진행바 트랙.
  final Color skeleton;

  /// 연한 핑크 면 (아이콘 배경·선택 상태).
  final Color soft;
  final Color softStrong;

  /// 세그먼트 컨트롤 선택 칸.
  final Color segment;

  /// 탭바·내비게이션 바 반투명 배경.
  final Color bar;
  final Color avatar;
  final Color avatarSoft;
  final Color warnBg;
  final Color warnText;
  final Color mapBg;
  final Color mapRoad;
  final Color mapPark;
  final Color mapRiver;

  /// 루트 그리기 캔버스 종이 / 점무늬.
  final Color canvas;
  final Color dots;
  final Color green;
  final Color red;

  static const light = RunlineTokens(
    accent: RunlinePalette.accent,
    ink: RunlinePalette.ink,
    tint: RunlinePalette.lightTint,
    strong: RunlinePalette.lightStrong,
    onStrong: RunlinePalette.lightOnStrong,
    label: RunlinePalette.lightLabel,
    secondary: RunlinePalette.lightSecondary,
    tertiary: RunlinePalette.lightTertiary,
    bg: RunlinePalette.lightBg,
    card: RunlinePalette.lightCard,
    grouped: RunlinePalette.lightGrouped,
    fill: RunlinePalette.lightFill,
    separator: RunlinePalette.lightSeparator,
    tabInactive: RunlinePalette.lightTabInactive,
    skeleton: RunlinePalette.lightSkeleton,
    soft: RunlinePalette.lightSoft,
    softStrong: RunlinePalette.lightSoftStrong,
    segment: RunlinePalette.lightSegment,
    bar: RunlinePalette.lightBar,
    avatar: RunlinePalette.lightAvatar,
    avatarSoft: RunlinePalette.lightAvatarSoft,
    warnBg: RunlinePalette.lightWarnBg,
    warnText: RunlinePalette.lightWarnText,
    mapBg: RunlinePalette.lightMapBg,
    mapRoad: RunlinePalette.lightMapRoad,
    mapPark: RunlinePalette.lightMapPark,
    mapRiver: RunlinePalette.lightMapRiver,
    canvas: RunlinePalette.lightCanvas,
    dots: RunlinePalette.lightDots,
    green: RunlinePalette.green,
    red: RunlinePalette.red,
  );

  static const dark = RunlineTokens(
    accent: RunlinePalette.accent,
    ink: RunlinePalette.ink,
    tint: RunlinePalette.darkTint,
    strong: RunlinePalette.darkStrong,
    onStrong: RunlinePalette.darkOnStrong,
    label: RunlinePalette.darkLabel,
    secondary: RunlinePalette.darkSecondary,
    tertiary: RunlinePalette.darkTertiary,
    bg: RunlinePalette.darkBg,
    card: RunlinePalette.darkCard,
    grouped: RunlinePalette.darkGrouped,
    fill: RunlinePalette.darkFill,
    separator: RunlinePalette.darkSeparator,
    tabInactive: RunlinePalette.darkTabInactive,
    skeleton: RunlinePalette.darkSkeleton,
    soft: RunlinePalette.darkSoft,
    softStrong: RunlinePalette.darkSoftStrong,
    segment: RunlinePalette.darkSegment,
    bar: RunlinePalette.darkBar,
    avatar: RunlinePalette.darkAvatar,
    avatarSoft: RunlinePalette.darkAvatarSoft,
    warnBg: RunlinePalette.darkWarnBg,
    warnText: RunlinePalette.darkWarnText,
    mapBg: RunlinePalette.darkMapBg,
    mapRoad: RunlinePalette.darkMapRoad,
    mapPark: RunlinePalette.darkMapPark,
    mapRiver: RunlinePalette.darkMapRiver,
    canvas: RunlinePalette.darkCanvas,
    dots: RunlinePalette.darkDots,
    green: RunlinePalette.green,
    red: RunlinePalette.red,
  );

  @override
  RunlineTokens copyWith({
    Color? accent,
    Color? ink,
    Color? tint,
    Color? strong,
    Color? onStrong,
    Color? label,
    Color? secondary,
    Color? tertiary,
    Color? bg,
    Color? card,
    Color? grouped,
    Color? fill,
    Color? separator,
    Color? tabInactive,
    Color? skeleton,
    Color? soft,
    Color? softStrong,
    Color? segment,
    Color? bar,
    Color? avatar,
    Color? avatarSoft,
    Color? warnBg,
    Color? warnText,
    Color? mapBg,
    Color? mapRoad,
    Color? mapPark,
    Color? mapRiver,
    Color? canvas,
    Color? dots,
    Color? green,
    Color? red,
  }) => RunlineTokens(
    accent: accent ?? this.accent,
    ink: ink ?? this.ink,
    tint: tint ?? this.tint,
    strong: strong ?? this.strong,
    onStrong: onStrong ?? this.onStrong,
    label: label ?? this.label,
    secondary: secondary ?? this.secondary,
    tertiary: tertiary ?? this.tertiary,
    bg: bg ?? this.bg,
    card: card ?? this.card,
    grouped: grouped ?? this.grouped,
    fill: fill ?? this.fill,
    separator: separator ?? this.separator,
    tabInactive: tabInactive ?? this.tabInactive,
    skeleton: skeleton ?? this.skeleton,
    soft: soft ?? this.soft,
    softStrong: softStrong ?? this.softStrong,
    segment: segment ?? this.segment,
    bar: bar ?? this.bar,
    avatar: avatar ?? this.avatar,
    avatarSoft: avatarSoft ?? this.avatarSoft,
    warnBg: warnBg ?? this.warnBg,
    warnText: warnText ?? this.warnText,
    mapBg: mapBg ?? this.mapBg,
    mapRoad: mapRoad ?? this.mapRoad,
    mapPark: mapPark ?? this.mapPark,
    mapRiver: mapRiver ?? this.mapRiver,
    canvas: canvas ?? this.canvas,
    dots: dots ?? this.dots,
    green: green ?? this.green,
    red: red ?? this.red,
  );

  @override
  RunlineTokens lerp(covariant ThemeExtension<RunlineTokens>? other, double t) {
    if (other is! RunlineTokens) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return RunlineTokens(
      accent: l(accent, other.accent),
      ink: l(ink, other.ink),
      tint: l(tint, other.tint),
      strong: l(strong, other.strong),
      onStrong: l(onStrong, other.onStrong),
      label: l(label, other.label),
      secondary: l(secondary, other.secondary),
      tertiary: l(tertiary, other.tertiary),
      bg: l(bg, other.bg),
      card: l(card, other.card),
      grouped: l(grouped, other.grouped),
      fill: l(fill, other.fill),
      separator: l(separator, other.separator),
      tabInactive: l(tabInactive, other.tabInactive),
      skeleton: l(skeleton, other.skeleton),
      soft: l(soft, other.soft),
      softStrong: l(softStrong, other.softStrong),
      segment: l(segment, other.segment),
      bar: l(bar, other.bar),
      avatar: l(avatar, other.avatar),
      avatarSoft: l(avatarSoft, other.avatarSoft),
      warnBg: l(warnBg, other.warnBg),
      warnText: l(warnText, other.warnText),
      mapBg: l(mapBg, other.mapBg),
      mapRoad: l(mapRoad, other.mapRoad),
      mapPark: l(mapPark, other.mapPark),
      mapRiver: l(mapRiver, other.mapRiver),
      canvas: l(canvas, other.canvas),
      dots: l(dots, other.dots),
      green: l(green, other.green),
      red: l(red, other.red),
    );
  }
}

extension RunlineTokensContext on BuildContext {
  /// 현재 테마의 RUNLINE 토큰. 테마에 등록되지 않은 경우(위젯 테스트 등) 라이트 값.
  RunlineTokens get tokens =>
      Theme.of(this).extension<RunlineTokens>() ?? RunlineTokens.light;
}
