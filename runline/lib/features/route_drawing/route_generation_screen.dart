import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../app/app_spacing.dart';
import '../../app/runline_tokens.dart';
import '../../shared/widgets/runline_icon.dart';
import 'drawing_controller.dart';
import 'route_flow_header.dart';
import 'route_place_search.dart';
import 'start_place_sheet.dart';
import '../route_generation/route_api.dart';
import '../route_recommendation/recommended_route.dart';
import '../route_recommendation/route_recommendation_screen.dart';
import '../running/running_location.dart';
import '../../app/app_strings.dart';

class RouteGenerationScreen extends StatefulWidget {
  const RouteGenerationScreen({
    super.key,
    required this.drawing,
    this.minDistanceKm = 4,
    this.maxDistanceKm = 8,
    this.service,
    this.location,
    this.placeSearch,
    this.drawingControls,
    this.distanceControl,
    this.targetDistanceKm,
    this.onDrawingReady,
    this.config = const RouteApiConfig(),
  });

  final DrawingData drawing;
  final Widget? drawingControls;

  /// 루트 그리기(시안 07)에서 '달릴 거리' 자리에 들어갈 컨트롤.
  final Widget? distanceControl;
  final double? targetDistanceKm;
  final ValueChanged<DrawingData>? onDrawingReady;
  final double minDistanceKm;
  final double maxDistanceKm;
  final RouteService? service;
  final RunningLocation? location;
  final RoutePlaceSearch? placeSearch;
  final RouteApiConfig config;

  @override
  State<RouteGenerationScreen> createState() => _RouteGenerationScreenState();
}

enum _SearchRange {
  close('가까이', 500, .1, '500 m'),
  standard('보통', 1000, .2, '1 km'),
  wide('넓게', 1500, .3, '1.5 km');

  const _SearchRange(
    this._label,
    this.approachMeters,
    this.tolerance,
    this.approachLabel,
  );

  final String _label;
  String get label => tr(_label);
  final double approachMeters;
  final double tolerance;
  final String approachLabel;
}

class _RouteGenerationScreenState extends State<RouteGenerationScreen> {
  final _target = TextEditingController();
  final _longitude = TextEditingController();
  final _latitude = TextEditingController();
  final _query = TextEditingController();
  _SearchRange _range = _SearchRange.standard;
  late final RouteService _service =
      widget.service ?? RouteApi(config: widget.config);
  bool _busy = false;
  bool _locating = false;
  bool _searching = false;
  bool _otherPlace = false;
  RoutePlace? _place;
  List<RoutePlace> _places = const [];
  String? _searchMessage;
  String? _message;
  bool get _canSearch => widget.placeSearch != null || canSearchRoutePlaces;
  double get _minTarget => math.max(.3, widget.minDistanceKm);
  double get _maxTarget => math.min(8, widget.maxDistanceKm);
  RouteGenerationInput get _input => RouteGenerationInput(
    drawing: widget.drawing,
    minDistanceKm: widget.minDistanceKm,
    maxDistanceKm: widget.maxDistanceKm,
  );

  @override
  void initState() {
    super.initState();
    if (_minTarget <= _maxTarget) {
      _target.text = ((_minTarget + _maxTarget) / 2).toStringAsFixed(1);
    }
  }

  /// 출발 위치 시트(시안 08)가 이 화면의 검색 상태를 그대로 보여주도록 상태 변경을 알림.
  final _sheetRefresh = ValueNotifier<int>(0);

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _sheetRefresh.value++;
  }

  @override
  void dispose() {
    _sheetRefresh.dispose();
    _target.dispose();
    _longitude.dispose();
    _latitude.dispose();
    _query.dispose();
    if (widget.service == null) _service.close();
    super.dispose();
  }

  Future<void> _searchPlaces() async {
    final query = _query.text.trim();
    if (_searching || query.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _searching = true;
      _places = const [];
      _searchMessage = null;
    });
    try {
      final matches = await (widget.placeSearch ?? searchRoutePlaces)(query);
      if (!mounted) return;
      setState(() {
        _places = matches;
        if (matches.isEmpty) {
          _searchMessage = context.tr('검색 결과가 없어요. 지역명이나 주소를 바꿔보세요.');
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() => _searchMessage = context.tr('장소 검색에 실패했어요. 다시 시도해주세요.'));
      }
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _selectPlaceMode(bool otherPlace) {
    if (_otherPlace == otherPlace) return;
    setState(() {
      _otherPlace = otherPlace;
      _place = null;
      _longitude.clear();
      _latitude.clear();
      _message = null;
    });
  }

  Future<bool> _useCurrentLocation() async {
    if (_locating) return false;
    setState(() {
      _locating = true;
      _message = null;
    });
    try {
      final location = widget.location ?? GeolocatorRunningLocation();
      final status = await location.prepare();
      if (!mounted) return false;
      if (status != null) {
        throw const RouteApiException(
          '현재 위치를 가져올 수 없어요. 위치 권한을 확인하거나 다른 장소를 선택해주세요.',
        );
      }
      final fix = Completer<GpsPoint>();
      final subscription = location.positions().listen(
        (point) {
          if (!fix.isCompleted &&
              point.latitude.isFinite &&
              point.longitude.isFinite &&
              point.accuracy.isFinite &&
              point.accuracy >= 0 &&
              point.accuracy <= 100) {
            fix.complete(point);
          }
        },
        onError: (Object error, StackTrace stack) {
          if (!fix.isCompleted) fix.completeError(error, stack);
        },
        onDone: () {
          if (!fix.isCompleted) fix.completeError(StateError('No GPS fix'));
        },
      );
      late final GpsPoint point;
      try {
        point = await fix.future.timeout(const Duration(seconds: 12));
      } finally {
        await subscription.cancel();
      }
      if (!mounted) return false;
      setState(() {
        _longitude.text = point.longitude.toStringAsFixed(6);
        _latitude.text = point.latitude.toStringAsFixed(6);
      });
      return true;
    } on RouteApiException catch (error) {
      if (mounted) setState(() => _message = tr(error.message));
    } catch (_) {
      if (mounted) {
        setState(
          () => _message = context.tr(
            'GPS 위치를 확인하지 못했어요. 다시 시도하거나 다른 장소를 선택해주세요.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
    return false;
  }

  Future<void> _request() async {
    if (_busy) return;
    final target =
        widget.targetDistanceKm ?? double.tryParse(_target.text.trim());
    final input = _input;
    final range = _range;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      widget.onDrawingReady?.call(input.drawing);
      if (target == null) {
        throw const RouteApiException('범위 안에서 목표 거리(km)를 입력해주세요.');
      }
      if (!target.isFinite || target < _minTarget || target > _maxTarget) {
        throw const RouteApiException('화면에 표시된 범위 안에서 목표 거리를 선택해주세요.');
      }
      if (!_otherPlace && _longitude.text.isEmpty && _latitude.text.isEmpty) {
        if (!await _useCurrentLocation() || !mounted) return;
      }
      final lon = double.tryParse(_longitude.text.trim());
      final lat = double.tryParse(_latitude.text.trim());
      if (lon == null || lat == null) {
        throw const RouteApiException('검색 결과에서 출발 기준 장소를 선택해주세요.');
      }
      final request = RouteRequest(
        input: input,
        targetDistanceKm: target,
        longitude: lon,
        latitude: lat,
        options: RouteSearchOptions(
          approachMeters: range.approachMeters,
          tolerance: range.tolerance,
        ),
      );
      request.toJson();
      final routes = await _service.generate(request);
      if (!mounted) return;
      // Keep this request locked until the result screen is dismissed.
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => RouteRecommendationScreen(
            input: input,
            routes: routes,
            result: routes,
            searchRadiusLabel: range.approachLabel,
            targetDistanceKm: target,
          ),
        ),
      );
    } on RouteApiException catch (error) {
      if (mounted) {
        setState(
          () => _message =
              '${tr(error.message)}${error.retryAt == null ? '' : context.tr(' 재시도 가능 시각: {0}', {'0': error.retryAt!.toLocal()})}',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _message = context.tr('요청을 완료하지 못했습니다. 서버 상태와 설정을 확인해주세요.'),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => widget.drawingControls != null
      ? _buildDrawRoute(context)
      : _buildLegacy(context);

  /// 홈 → 루트 그리기 1단계 (시안 06·07). 상태와 요청 함수는 기존 그대로 사용한다.
  Widget _buildDrawRoute(BuildContext context) {
    final t = context.tokens;
    final enabled = !_busy && !_locating;
    final previewOnly = widget.service == null && !widget.config.hasToken;
    final strokes = widget.drawing.strokes.length;
    final canRequest =
        enabled &&
        !_searching &&
        _minTarget <= _maxTarget &&
        strokes == 1 &&
        !previewOnly;
    final hintStyle = TextStyle(color: t.secondary, fontSize: 13);
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            RouteFlowHeader(
              backLabel: context.tr('홈'),
              title: context.tr('루트 그리기'),
              step: '1 / 2',
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.lg,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppLayout.maxContentWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          context.tr('달리고 싶은 모양을\n그려보세요'),
                          style: TextStyle(
                            color: t.label,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            height: 28 / 22,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        widget.drawingControls!,
                        const SizedBox(height: 20),
                        _DistanceRangeCard(
                          distance: widget.distanceControl,
                          range: _range,
                          onRange: enabled
                              ? (range) => setState(() => _range = range)
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _StartPlaceCard(
                          current: !_otherPlace,
                          place: _place,
                          manualCoordinates:
                              _otherPlace &&
                              !_canSearch &&
                              _longitude.text.isNotEmpty &&
                              _latitude.text.isNotEmpty,
                          onTap: enabled ? _openPlaceSheet : null,
                        ),
                        if (strokes > 1) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            context.tr('경로를 찾으려면 한 획으로 그려주세요.'),
                            style: hintStyle,
                          ),
                        ],
                        if (previewOnly) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            context.tr(
                              'API_TOKEN 설정이 필요합니다. config/app.local.json에 공유 개발 토큰을 설정하고 다시 실행해주세요.',
                            ),
                            style: hintStyle,
                          ),
                        ],
                        if (_message != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            _message!,
                            key: const Key('api-message'),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: t.red, fontSize: 13),
                          ),
                        ],
                        if (previewOnly &&
                            widget.drawing.strokes.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.sm),
                          OutlinedButton(
                            onPressed: enabled
                                ? () => Navigator.of(context).push<void>(
                                    MaterialPageRoute(
                                      builder: (_) => RouteRecommendationScreen(
                                        input: _input,
                                      ),
                                    ),
                                  )
                                : null,
                            child: Text(context.tr('추천 화면 미리보기')),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            RouteBottomBar(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      onPressed: canRequest ? _request : null,
                      style: FilledButton.styleFrom(
                        disabledBackgroundColor: _busy || _locating
                            ? t.accent
                            : t.skeleton,
                        disabledForegroundColor: _busy || _locating
                            ? t.ink
                            : t.secondary,
                      ),
                      child: Text(
                        _locating
                            ? context.tr('현재 위치를 확인하고 있어요.')
                            : _busy
                            ? context.tr('지도에서 길을 찾는 중…')
                            : context.tr('이 모양으로 루트 찾기'),
                      ),
                    ),
                  ),
                  if (strokes == 0) ...[
                    const SizedBox(height: 6),
                    Text(context.tr('모양을 그리거나 추천 모양을 골라주세요'), style: hintStyle),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 출발 위치 시트 (시안 08). 검색·선택은 기존 함수를 그대로 호출한다.
  Future<void> _openPlaceSheet() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    // 시트 높이를 상태바를 포함한 화면 높이 기준으로 잡는다 (시안 08 위치)
    useSafeArea: false,
    backgroundColor: context.tokens.grouped,
    builder: (sheetContext) => ListenableBuilder(
      listenable: _sheetRefresh,
      builder: (context, _) {
        final enabled = !_busy && !_locating;
        return StartPlaceSheet(
          query: _query,
          searching: _searching,
          places: _places,
          searchMessage: _searchMessage,
          canSearch: _canSearch,
          current: !_otherPlace,
          selected: _place,
          enabled: enabled,
          onCurrent: () {
            _selectPlaceMode(false);
            Navigator.of(sheetContext).pop();
          },
          onSearch: () {
            _selectPlaceMode(true);
            _searchPlaces();
          },
          onPick: (place) {
            _setPlace(place);
            Navigator.of(sheetContext).pop();
          },
          manualEntry: _canSearch
              ? null
              : _otherPlace
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _coordinateField(
                      'test-longitude',
                      context.tr('기준 경도'),
                      _longitude,
                      enabled,
                    ),
                    _coordinateField(
                      'test-latitude',
                      context.tr('기준 위도'),
                      _latitude,
                      enabled,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    FilledButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      child: Text(context.tr('이 좌표로 출발')),
                    ),
                  ],
                )
              : OutlinedButton(
                  onPressed: enabled ? () => _selectPlaceMode(true) : null,
                  child: Text(context.tr('좌표로 직접 입력')),
                ),
        );
      },
    ),
  );

  // TODO: _buildLegacy 옛 경로 만들기 화면 정리 (팀 확인 후)
  Widget _buildLegacy(BuildContext context) {
    final combined = widget.drawingControls != null;
    final distanceLabel = widget.targetDistanceKm?.toStringAsFixed(1);
    final enabled = !_busy && !_locating;
    final previewOnly = widget.service == null && !widget.config.hasToken;
    return Scaffold(
      appBar: AppBar(
        title: Text(combined ? context.tr('루트 그리기') : context.tr('경로 만들기')),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: combined ? 460 : double.infinity,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (combined) ...[
                    widget.drawingControls!,
                    const SizedBox(height: AppSpacing.lg),
                  ] else
                    SizedBox(
                      height: 112,
                      child: DrawingPreview(drawing: widget.drawing),
                    ),
                  const SizedBox(height: AppSpacing.md),
                  if (widget.drawing.strokes.length > 1)
                    Text(context.tr('경로를 찾으려면 한 획으로 그려주세요.')),
                  Text(
                    combined ? context.tr('출발 위치') : context.tr('어디서 달릴까요?'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        avatar: const Icon(Icons.my_location, size: 18),
                        label: Text(context.tr('현재 위치')),
                        selected: !_otherPlace,
                        onSelected: enabled
                            ? (_) => _selectPlaceMode(false)
                            : null,
                      ),
                      ChoiceChip(
                        avatar: const Icon(Icons.search, size: 18),
                        label: Text(
                          combined ? context.tr('장소 검색') : context.tr('다른 장소'),
                        ),
                        selected: _otherPlace,
                        onSelected: enabled
                            ? (_) => _selectPlaceMode(true)
                            : null,
                      ),
                    ],
                  ),
                  if (!combined && !_otherPlace)
                    Text(
                      _longitude.text.isEmpty
                          ? context.tr('경로를 생성할 때 현재 위치를 확인해요.')
                          : context.tr('현재 위치를 코스 탐색 기준으로 설정했습니다.'),
                    )
                  else if (_otherPlace && _canSearch) ...[
                    const SizedBox(height: AppSpacing.xs),
                    TextField(
                      key: const Key('place-query'),
                      controller: _query,
                      enabled: enabled && !_searching,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _searchPlaces(),
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        labelText: context.tr('지역명, 장소 또는 주소'),
                        hintText: context.tr('예: 평촌중앙공원'),
                        suffixIcon: IconButton(
                          tooltip: context.tr('장소 검색'),
                          onPressed: enabled && !_searching
                              ? _searchPlaces
                              : null,
                          icon: const Icon(Icons.search),
                        ),
                      ),
                    ),
                    if (_searching) const LinearProgressIndicator(),
                    if (_searchMessage != null) Text(_searchMessage!),
                    for (final place in _places)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.place_outlined),
                        title: Text(place.name),
                        subtitle: place.address == place.name
                            ? null
                            : Text(place.address),
                        onTap: enabled ? () => _setPlace(place) : null,
                      ),
                    if (_place case final place?)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.check_circle_outline),
                        title: Text(place.name),
                        subtitle: place.address == place.name
                            ? null
                            : Text(place.address),
                      ),
                  ],
                  if (_otherPlace && !_canSearch) ...[
                    Text(context.tr('장소 검색을 사용할 수 없어요. 출발 위치의 좌표를 입력해주세요.')),
                    _coordinateField(
                      'test-longitude',
                      context.tr('기준 경도'),
                      _longitude,
                      enabled,
                    ),
                    _coordinateField(
                      'test-latitude',
                      context.tr('기준 위도'),
                      _latitude,
                      enabled,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  if (!combined)
                    TextField(
                      controller: _target,
                      key: const Key('target-distance'),
                      enabled: !_busy && !_locating,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        labelText: context.tr('목표 거리 (km)'),
                        helperText: _minTarget <= _maxTarget
                            ? context.tr('{0}~{1} km 사이에서 선택', {
                                '0': _minTarget.toStringAsFixed(1),
                                '1': _maxTarget.toStringAsFixed(1),
                              })
                            : context.tr('뒤로 돌아가 8 km 이하를 포함하는 범위를 선택해주세요.'),
                        helperMaxLines: 2,
                      ),
                    ),
                  const SizedBox(height: AppSpacing.md),
                  if (combined) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.tr('코스 검색 범위'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(_range.approachLabel),
                      ],
                    ),
                    Slider(
                      value: _range.index.toDouble(),
                      max: (_SearchRange.values.length - 1).toDouble(),
                      divisions: _SearchRange.values.length - 1,
                      label: _range.approachLabel,
                      semanticFormatterCallback: (value) =>
                          _SearchRange.values[value.round()].approachLabel,
                      onChanged: enabled
                          ? (value) => setState(
                              () => _range = _SearchRange.values[value.round()],
                            )
                          : null,
                    ),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [Text('500 m'), Text('1.5 km')],
                    ),
                    Text(
                      _otherPlace
                          ? context.tr('선택한 위치에서 검색 범위 안의 코스를 찾아요.')
                          : context.tr('현재 위치에서 검색 범위 안의 코스를 찾아요.'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ] else ...[
                    Text(
                      context.tr('어디까지 찾아볼까요?'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final range in _SearchRange.values)
                          ChoiceChip(
                            label: Text(range.label),
                            selected: _range == range,
                            onSelected: enabled
                                ? (_) => setState(() => _range = range)
                                : null,
                          ),
                      ],
                    ),
                    ValueListenableBuilder(
                      valueListenable: _target,
                      builder: (context, value, _) {
                        final target = double.tryParse(value.text.trim());
                        final percent = (_range.tolerance * 100).round();
                        final distance =
                            target != null &&
                                target.isFinite &&
                                target >= _minTarget &&
                                target <= _maxTarget
                            ? context.tr('약 {0}~{1} km', {
                                '0': (target * (1 - _range.tolerance))
                                    .toStringAsFixed(2),
                                '1': (target * (1 + _range.tolerance))
                                    .toStringAsFixed(2),
                              })
                            : context.tr('목표 거리의 ±{0}%', {'0': percent});
                        return Text(
                          context.tr(
                            '선택한 장소에서 {0} 이내에 시작하고, 길이가 {1}인 코스를 찾아요.',
                            {'0': _range.approachLabel, '1': distance},
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (previewOnly)
                    Text(
                      context.tr(
                        'API_TOKEN 설정이 필요합니다. config/app.local.json에 공유 개발 토큰을 설정하고 다시 실행해주세요.',
                      ),
                    ),
                  if (_message != null)
                    Text(
                      _message!,
                      key: const Key('api-message'),
                      textAlign: TextAlign.center,
                    ),
                  if (_busy || _locating) ...[
                    const LinearProgressIndicator(),
                    Text(
                      _locating
                          ? context.tr('현재 위치를 확인하고 있어요.')
                          : context.tr('그린 모양과 비슷한 코스를 찾고 있어요.'),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xs),
                  FilledButton(
                    onPressed:
                        !enabled ||
                            _searching ||
                            _minTarget > _maxTarget ||
                            widget.drawing.strokes.length != 1 ||
                            previewOnly
                        ? null
                        : () => _request(),
                    child: Text(
                      combined
                          ? context.tr('{0} km 코스 찾기 →', {'0': distanceLabel})
                          : context.tr('경로 생성'),
                    ),
                  ),
                  if (previewOnly && widget.drawing.strokes.isNotEmpty)
                    OutlinedButton(
                      onPressed: enabled
                          ? () => Navigator.of(context).push<void>(
                              MaterialPageRoute(
                                builder: (_) =>
                                    RouteRecommendationScreen(input: _input),
                              ),
                            )
                          : null,
                      child: Text(context.tr('추천 화면 미리보기')),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _setPlace(RoutePlace place) {
    setState(() {
      _place = place;
      _places = const [];
      _query.text = place.name;
      _longitude.text = place.longitude.toString();
      _latitude.text = place.latitude.toString();
      _message = null;
    });
  }

  Widget _coordinateField(
    String key,
    String label,
    TextEditingController controller,
    bool enabled,
  ) => TextField(
    key: Key(key),
    controller: controller,
    enabled: enabled,
    keyboardType: const TextInputType.numberWithOptions(
      decimal: true,
      signed: true,
    ),
    decoration: InputDecoration(labelText: label),
    onChanged: (_) {
      if (_place != null) setState(() => _place = null);
    },
  );
}

/// Fits the saved canvas without changing its aspect ratio or stroke data.
class DrawingPreview extends StatelessWidget {
  const DrawingPreview({super.key, required this.drawing});

  final DrawingData drawing;

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.tr('그린 모양 미리보기'),
    child: Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: context.tokens.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.tokens.separator),
      ),
      child: drawing.canvasSize.isEmpty || !drawing.canvasSize.isFinite
          ? const SizedBox.shrink()
          : FittedBox(
              fit: BoxFit.contain,
              child: RepaintBoundary(
                child: CustomPaint(
                  size: drawing.canvasSize,
                  painter: _DrawingPreviewPainter(
                    drawing,
                    background: context.tokens.card,
                    strokeColor: context.tokens.tint,
                  ),
                ),
              ),
            ),
    ),
  );
}

class _DrawingPreviewPainter extends CustomPainter {
  const _DrawingPreviewPainter(
    this.drawing, {
    required this.background,
    required this.strokeColor,
  });

  final DrawingData drawing;
  final Color background;
  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawColor(background, BlendMode.src);
    final paint = Paint()
      ..color = strokeColor
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final stroke in drawing.strokes) {
      if (stroke.isEmpty) continue;
      if (stroke.length == 1) {
        canvas.drawCircle(
          stroke.first,
          paint.strokeWidth / 2,
          Paint()..color = strokeColor,
        );
      } else {
        final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
        for (final point in stroke.skip(1)) {
          path.lineTo(point.dx, point.dy);
        }
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DrawingPreviewPainter oldDelegate) =>
      oldDelegate.drawing != drawing ||
      oldDelegate.background != background ||
      oldDelegate.strokeColor != strokeColor;
}

/// 달릴 거리 휠 + 코스 검색 범위 세 칸 (시안 07의 두 휠 자리).
class _DistanceRangeCard extends StatelessWidget {
  const _DistanceRangeCard({
    required this.distance,
    required this.range,
    required this.onRange,
  });

  final Widget? distance;
  final _SearchRange range;
  final ValueChanged<_SearchRange>? onRange;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final title = TextStyle(
      color: t.label,
      fontSize: 15,
      fontWeight: FontWeight.w600,
    );
    final sub = TextStyle(color: t.secondary, fontSize: 13);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: t.grouped,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr('달릴 거리'), style: title),
                      // TODO: 기능 연결 필요 (시안 07_draw_step1_wheels) - "약 N분 예상". 시간 추정 데이터 없음
                      Text('4~8 km', style: sub),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr('코스 검색 범위'), style: title),
                      Text(context.tr('출발지 반경'), style: sub),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _ScrollTrap(
                    child: distance ?? const SizedBox.shrink(),
                  ),
                ),
                VerticalDivider(width: 1, thickness: .5, color: t.separator),
                Expanded(
                  child: _ScrollTrap(
                    key: const Key('search-range-area'),
                    child: Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.xs),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (final option in _SearchRange.values) ...[
                            if (option != _SearchRange.values.first)
                              const SizedBox(height: AppSpacing.xs),
                            _RangeOption(
                              option: option,
                              selected: option == range,
                              onPressed: onRange == null
                                  ? null
                                  : () => onRange!(option),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            context.tr('거리는 위아래로 스크롤해서 고르세요'),
            textAlign: TextAlign.center,
            style: TextStyle(color: t.secondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// 휠·검색 범위 위에서 하는 스크롤이 바깥 페이지로 넘어가지 않게 막는다.
///
/// - 마우스 휠: 안쪽 휠이 먼저 처리하고, 처리하지 않은 이벤트(휠 끝, 버튼 위)는
///   여기서 받아 버려 페이지가 움직이지 않는다.
/// - 터치 드래그: 페이지보다 안쪽에서 세로 드래그를 먼저 받아 페이지가 끌리지 않는다.
///   휠 자체의 드래그와 버튼 탭은 더 안쪽이라 그대로 동작한다.
class _ScrollTrap extends StatelessWidget {
  const _ScrollTrap({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Listener(
    onPointerSignal: (event) {
      if (event is PointerScrollEvent) {
        GestureBinding.instance.pointerSignalResolver.register(event, (_) {});
      }
    },
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: (_) {},
      onVerticalDragUpdate: (_) {},
      onVerticalDragEnd: (_) {},
      child: child,
    ),
  );
}

class _RangeOption extends StatelessWidget {
  const _RangeOption({
    required this.option,
    required this.selected,
    required this.onPressed,
  });

  final _SearchRange option;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      selected: selected,
      child: SizedBox(
        width: double.infinity,
        height: 48,
        child: TextButton(
          key: ValueKey('search-range-${option.name}'),
          onPressed: onPressed,
          style: TextButton.styleFrom(
            backgroundColor: selected ? t.strong : t.card,
            foregroundColor: selected ? t.onStrong : t.label,
            disabledForegroundColor: selected ? t.onStrong : t.secondary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.sm + 1),
            ),
            textStyle: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          child: Text(option.approachLabel),
        ),
      ),
    );
  }
}

/// 1단계 하단의 '출발 위치 · 변경' 카드.
class _StartPlaceCard extends StatelessWidget {
  const _StartPlaceCard({
    required this.current,
    required this.place,
    required this.manualCoordinates,
    required this.onTap,
  });

  final bool current;
  final RoutePlace? place;
  final bool manualCoordinates;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final (title, detail) = current
        ? (context.tr('현재 위치'), context.tr('루트를 찾을 때 GPS로 확인해요'))
        : switch (place) {
            final RoutePlace p => (
              p.name,
              p.address == p.name ? null : p.address,
            ),
            null when manualCoordinates => (context.tr('직접 입력한 좌표'), null),
            null => (context.tr('장소를 선택해주세요'), null),
          };
    return Material(
      key: const Key('start-place-card'),
      color: t.grouped,
      borderRadius: BorderRadius.circular(AppRadius.md),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: t.soft,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: RunlineIcon(
                      current ? RunlineIcons.location : RunlineIcons.pin,
                      size: 18,
                      strokeWidth: 1.9,
                      color: t.tint,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('출발 위치'),
                        style: TextStyle(color: t.secondary, fontSize: 13),
                      ),
                      Text.rich(
                        TextSpan(
                          text: title,
                          style: TextStyle(
                            color: t.label,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                          children: [
                            if (detail != null)
                              TextSpan(
                                text: ' · $detail',
                                style: TextStyle(
                                  color: t.secondary,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Text(
                  context.tr('변경'),
                  style: TextStyle(
                    color: t.tint,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                RunlineIcon(
                  RunlineIcons.chevronRight,
                  size: 14,
                  strokeWidth: 2.4,
                  color: t.tertiary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
