abstract final class AppSpacing {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const xxl = 48.0;
}

/// 모서리 둥글기 (기준 시안: docs/design/RunlinePrototype.jsx).
abstract final class AppRadius {
  /// 세그먼트 선택 칸.
  static const xs = 7.0;

  /// 세그먼트 트랙·작은 배지.
  static const sm = 9.0;

  /// 버튼·입력창.
  static const button = 14.0;

  /// 메뉴·선택지 카드.
  static const md = 16.0;

  /// 카드·목록 그룹.
  static const card = 20.0;

  /// 빈 상태 아이콘 타일.
  static const tile = 22.0;

  /// 하단 시트 상단.
  static const sheet = 28.0;

  static const pill = 999.0;
}
