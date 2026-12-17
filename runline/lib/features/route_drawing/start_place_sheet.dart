import 'package:flutter/material.dart';

import '../../app/app_spacing.dart';
import '../../app/runline_tokens.dart';
import '../../shared/widgets/runline_icon.dart';
import 'route_place_search.dart';
import '../../app/app_strings.dart';

/// 출발 위치 시트. 기준 시안: docs/design/RUNLINE_screens/08_start_place.png
///
/// 상태와 검색은 루트 그리기 화면(RouteGenerationScreen)이 갖고 있고, 이 시트는 보여주기만 한다.
class StartPlaceSheet extends StatelessWidget {
  const StartPlaceSheet({
    super.key,
    required this.query,
    required this.searching,
    required this.places,
    required this.searchMessage,
    required this.canSearch,
    required this.current,
    required this.selected,
    required this.enabled,
    required this.onCurrent,
    required this.onSearch,
    required this.onPick,
    this.manualEntry,
  });

  final TextEditingController query;
  final bool searching;
  final List<RoutePlace> places;
  final String? searchMessage;
  final bool canSearch;

  /// 현재 위치에서 출발이 선택된 상태인지.
  final bool current;
  final RoutePlace? selected;
  final bool enabled;
  final VoidCallback onCurrent;
  final VoidCallback onSearch;
  final ValueChanged<RoutePlace> onPick;

  /// 장소 검색을 쓸 수 없을 때의 좌표 직접 입력 (기존 기능).
  final Widget? manualEntry;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final sectionTitle = TextStyle(
      color: t.label,
      fontSize: 15,
      fontWeight: FontWeight.w700,
    );
    return FractionallySizedBox(
      // 시안 08: 화면 맨 위에서 54pt 아래부터 시작 (852 기준 798pt). 상태바를 포함한 전체 높이 기준.
      heightFactor: 798 / 852,
      child: Column(
        children: [
          const SizedBox(height: 6),
          Container(
            width: 36,
            height: 5,
            decoration: BoxDecoration(
              color: t.tertiary,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
          SizedBox(
            height: 56,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  context.tr('출발 위치'),
                  style: TextStyle(
                    color: t.label,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    tooltip: context.tr('닫기'),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: t.fill,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: RunlineIcon(
                          RunlineIcons.close,
                          size: 18,
                          strokeWidth: 2.4,
                          color: t.label,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.xxl,
              ),
              children: [
                if (canSearch) ...[
                  _SearchField(
                    query: query,
                    enabled: enabled && !searching,
                    onSearch: onSearch,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                _CurrentLocationTile(
                  selected: current,
                  onTap: enabled ? onCurrent : null,
                ),
                if (searching) ...[
                  const SizedBox(height: AppSpacing.md),
                  const LinearProgressIndicator(),
                ],
                if (searchMessage case final String message) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: t.secondary, fontSize: 14),
                  ),
                ],
                if (places.isNotEmpty || selected != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    decoration: BoxDecoration(
                      color: t.card,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (final (index, place) in [
                          if (places.isEmpty && selected != null) selected!,
                          ...places,
                        ].indexed)
                          _PlaceRow(
                            place: place,
                            first: index == 0,
                            selected: !current && place == selected,
                            onTap: enabled ? () => onPick(place) : null,
                          ),
                      ],
                    ),
                  ),
                ],
                if (!canSearch) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    context.tr('장소 검색을 사용할 수 없어요. 출발 위치의 좌표를 입력해주세요.'),
                    style: TextStyle(color: t.secondary, fontSize: 14),
                  ),
                  if (manualEntry case final Widget entry) ...[
                    const SizedBox(height: AppSpacing.sm),
                    entry,
                  ],
                ],
                // TODO: 기능 연결 필요 (시안 08_start_place) - "최근 출발 장소" 목록. 저장된 출발 장소 데이터 없음
                // TODO: 기능 연결 필요 (시안 08_start_place) - "러너들이 많이 출발해요" 추천 장소. 데이터 없음
                if (places.isEmpty && selected == null && !searching)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.lg),
                    child: Text(
                      canSearch ? context.tr('공원 이름이나 역 이름으로 찾아보세요') : '',
                      textAlign: TextAlign.center,
                      style: sectionTitle.copyWith(
                        color: t.secondary,
                        fontWeight: FontWeight.w400,
                        fontSize: 14,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.query,
    required this.enabled,
    required this.onSearch,
  });

  final TextEditingController query;
  final bool enabled;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return TextField(
      key: const Key('place-query'),
      controller: query,
      enabled: enabled,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => onSearch(),
      style: TextStyle(color: t.label, fontSize: 16),
      decoration: InputDecoration(
        filled: true,
        fillColor: t.card,
        hintText: context.tr('공원, 역, 주소로 검색'),
        hintStyle: TextStyle(color: t.secondary, fontSize: 16),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 14, right: AppSpacing.xs),
          child: RunlineIcon(RunlineIcons.search, size: 18, color: t.secondary),
        ),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 40,
          minHeight: 18,
        ),
        suffixIcon: IconButton(
          tooltip: context.tr('장소 검색'),
          onPressed: enabled ? onSearch : null,
          icon: Text(
            context.tr('검색'),
            style: TextStyle(
              color: t.tint,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class _CurrentLocationTile extends StatelessWidget {
  const _CurrentLocationTile({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      key: const Key('start-place-current'),
      color: selected ? t.soft : t.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: selected ? BorderSide(color: t.tint, width: 2) : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 10,
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: t.accent,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: RunlineIcon(
                      RunlineIcons.location,
                      size: 20,
                      strokeWidth: 1.9,
                      color: t.ink,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('현재 위치에서 출발'),
                        style: TextStyle(
                          color: t.label,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      // TODO: 기능 연결 필요 (시안 08_start_place) - 현재 위치 주소 표시. 좌표→주소 변환 없음
                      Text(
                        context.tr('GPS · 루트를 찾을 때 위치를 확인해요'),
                        style: TextStyle(color: t.secondary, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  RunlineIcon(
                    RunlineIcons.check,
                    size: 18,
                    strokeWidth: 2.6,
                    color: t.tint,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({
    required this.place,
    required this.first,
    required this.selected,
    required this.onTap,
  });

  final RoutePlace place;
  final bool first;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        decoration: BoxDecoration(
          border: first
              ? null
              : Border(top: BorderSide(color: t.separator, width: .5)),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: t.soft, shape: BoxShape.circle),
              child: Center(
                child: RunlineIcon(RunlineIcons.pin, size: 17, color: t.tint),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.label,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (place.address != place.name)
                      Text(
                        place.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: t.secondary, fontSize: 13),
                      ),
                  ],
                ),
              ),
            ),
            if (selected)
              RunlineIcon(
                RunlineIcons.check,
                size: 18,
                strokeWidth: 2.6,
                color: t.tint,
              ),
          ],
        ),
      ),
    );
  }
}
