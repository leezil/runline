import 'package:flutter/material.dart';

import 'package:kakao_map_sdk/kakao_map_sdk.dart' show LatLng;

import '../../app/runline_tokens.dart';
import '../../features/feed/widgets/feed_avatar.dart';
import '../../features/route/route_screen.dart' show recordTitle;
import '../../features/running/history/running_history_repository.dart';
import '../../features/running/history/running_record.dart';
import '../widgets/coming_soon.dart';
import '../widgets/route_thumbnail.dart';
import '../widgets/runline_icon.dart';

import 'image_optimizer.dart';
import 'image_picker_field.dart';
import 'runline_api.dart';
import 'runline_image.dart';
import '../../app/app_strings.dart';

enum ImageComposeKind { feed }

class ImageComposeScreen extends StatefulWidget {
  const ImageComposeScreen({
    super.key,
    required this.kind,
    this.api,
    this.post,
  });

  final ImageComposeKind kind;
  final RunlineApi? api;
  final Map<String, dynamic>? post;

  @override
  State<ImageComposeScreen> createState() => _ImageComposeScreenState();
}

class _ImageComposeScreenState extends State<ImageComposeScreen> {
  RunlineApi get _api => widget.api ?? RunlineApi.instance;
  final _body = TextEditingController();
  List<OptimizedUploadImage> _images = [];
  final _mediaIds = <String>[];
  final _existingMedia = <Map<String, dynamic>>[];
  late final String? _account;
  bool _accountChanged = false;
  bool _saving = false;
  bool _preparing = false;
  String? _error;

  bool get _editing => widget.post != null;
  bool get _canEdit =>
      !_editing ||
      (_account != null && widget.post!['author']?['id'] == _account);

  @override
  void initState() {
    super.initState();
    _account = _api.session.userId;
    _body.text = widget.post?['body'] as String? ?? '';
    _existingMedia.addAll(
      ((widget.post?['media'] as List?) ?? const [])
          .cast<Map<String, dynamic>>()
          .map((media) => Map<String, dynamic>.of(media)),
    );
    _api.session.addListener(_sessionChanged);
  }

  @override
  void didUpdateWidget(ImageComposeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.api != widget.api) {
      (oldWidget.api ?? RunlineApi.instance).session.removeListener(
        _sessionChanged,
      );
      _api.session.addListener(_sessionChanged);
      _clearDraft();
    }
  }

  void _clearDraft() {
    _accountChanged = true;
    _body.clear();
    _images = [];
    _mediaIds.clear();
    _existingMedia.clear();
  }

  void _sessionChanged() {
    if (!_api.session.isSignedIn || _api.session.userId != _account) {
      setState(_clearDraft);
    }
  }

  bool _current(RunlineApi api) =>
      mounted &&
      identical(api, _api) &&
      !_accountChanged &&
      api.session.isSignedIn &&
      api.session.userId == _account;

  @override
  void dispose() {
    _api.session.removeListener(_sessionChanged);
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || _preparing || _accountChanged || !_canEdit) return;
    final body = _body.text.trim();
    if (body.runes.length > 2000 ||
        body.contains('\u0000') ||
        (body.isEmpty && _images.isEmpty && _existingMedia.isEmpty)) {
      setState(() => _error = context.tr('내용(최대 2,000자) 또는 사진을 추가해주세요.'));
      return;
    }
    if (_images.length + _existingMedia.length > 4) {
      setState(() => _error = context.tr('사진은 최대 4장까지 첨부할 수 있어요.'));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final api = _api;
    try {
      if (!_current(api)) {
        throw const RunlineApiException('로그인 후 다시 시도해주세요.');
      }
      // Upload first, then atomically attach the returned IDs when saving the post.
      // Keep successful uploads when retrying a partially failed submission.
      while (_mediaIds.length < _images.length) {
        final result = await api.upload(
          '/feed/media',
          _images[_mediaIds.length],
        );
        if (!_current(api)) return;
        setState(() => _mediaIds.add(result['media']['id'] as String));
      }
      if (!_current(api)) return;
      await api.json(
        _editing
            ? '/feed/posts/${Uri.encodeComponent(widget.post!['id'] as String)}'
            : '/feed/posts',
        method: _editing ? 'PATCH' : 'POST',
        body: {
          'body': body,
          'mediaIds': [
            ..._existingMedia.map((media) => media['id'] as String),
            ..._mediaIds,
          ],
        },
      );
      if (!mounted || !_current(api)) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (_current(api)) {
        setState(
          () => _error = error is RunlineApiException
              ? tr(error.message)
              : context.tr('저장하지 못했어요. 다시 시도해주세요.'),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static List<String> get _tags => [
    tr('#그림러닝'),
    tr('#서울숲'),
    tr('#하트챌린지'),
    tr('#오운완'),
  ];

  final _picker = GlobalKey<UploadImagePickerState>();
  late final Future<List<RunningRecord>> _records = RunningHistory.open()
      .then((repository) => repository.list(finished: true))
      .then((records) => records.take(10).toList());
  String? _myName;

  /// 작성자 이름: 수정할 땐 글의 작성자, 새 글이면 내 프로필(읽기 전용 요청).
  String get _authorName {
    final name = _editing
        ? (widget.post!['author']?['nickname'] as String?)
        : _myName;
    return name == null || name.trim().isEmpty ? context.tr('나') : name;
  }

  Future<void> _loadMyName() async {
    if (_editing || !_api.session.isSignedIn) return;
    try {
      final result = await _api.json('/me');
      final name = (result['profile'] as Map?)?['nickname'];
      if (mounted && name is String) setState(() => _myName = name);
    } catch (_) {
      // 이름을 못 불러와도 글쓰기는 그대로 한다.
    }
  }

  bool _loadedName = false;

  void _addTag(String tag) {
    final text = _body.text;
    final spaced = text.isEmpty || text.endsWith(' ') || text.endsWith('\n')
        ? text
        : '$text ';
    final next = '$spaced$tag ';
    _body.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
  }

  Widget _pill(String label, String icon, VoidCallback? onTap) {
    final t = context.tokens;
    return Material(
      color: t.grouped,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RunlineIcon(icon, size: 18, color: t.tint, strokeWidth: 1.8),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    color: t.label,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _scopeChip(String label, {required bool selected}) {
    final t = context.tokens;
    return Material(
      color: selected ? t.strong : t.fill,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // TODO(feed): 게시글 공개 범위 API가 생기면 팔로워·클럽 멤버 선택 연결 (시안 22)
        onTap: selected ? null : () => showComingSoon(context),
        child: SizedBox(
          height: 28,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: TextStyle(
                  color: selected ? t.onStrong : t.secondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _recordCard(RunningRecord record) {
    final t = context.tokens;
    final route = record.route?.coordinates;
    final path = route != null && route.length > 1
        ? route
        : [for (final p in record.points) LatLng(p.latitude, p.longitude)];
    final date = record.startedAt.toLocal();
    return SizedBox(
      width: 132,
      child: Material(
        color: t.grouped,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          // TODO(feed): 러닝 기록을 글에 첨부하는 API가 생기면 선택 연결 (시안 22)
          onTap: () => showComingSoon(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 84,
                width: double.infinity,
                child: RouteThumbnail(
                  coordinates: path,
                  background: t.mapBg,
                  line: t.accent,
                  outline: t.tint,
                  strokeWidth: 3,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recordTitle(record),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.label,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      context.tr('{0}월 {1}일 · {2}km', {
                        '0': date.month,
                        '1': date.day,
                        '2': (record.distanceMeters / 1000).toStringAsFixed(1),
                      }),
                      maxLines: 1,
                      style: TextStyle(color: t.secondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _recordsSection() => FutureBuilder<List<RunningRecord>>(
    future: _records,
    builder: (context, snapshot) {
      final records = snapshot.data;
      // 불러오는 중·실패·기록 없음이면 칸을 숨긴다 (가짜 기록 없음).
      if (records == null || records.isEmpty) return const SizedBox.shrink();
      final t = context.tokens;
      return Padding(
        padding: const EdgeInsets.only(top: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                context.tr('러닝 기록 붙이기'),
                style: TextStyle(
                  color: t.label,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 144,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: records.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) => _recordCard(records[index]),
              ),
            ),
          ],
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    if (!_loadedName) {
      _loadedName = true;
      _loadMyName();
    }
    final t = context.tokens;
    return PopScope(
      canPop: !_saving || _accountChanged,
      child: ListenableBuilder(
        listenable: _body,
        builder: (context, _) {
          final dirty =
              _body.text.trim().isNotEmpty ||
              _images.isNotEmpty ||
              _existingMedia.isNotEmpty;
          final ready = !_saving && !_preparing;
          return Scaffold(
            backgroundColor: t.bg,
            appBar: AppBar(
              backgroundColor: t.bg,
              surfaceTintColor: Colors.transparent,
              scrolledUnderElevation: 0,
              centerTitle: true,
              automaticallyImplyLeading: false,
              leadingWidth: 60,
              leading: Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Center(
                  widthFactor: 1,
                  child: IconButton(
                    tooltip: context.tr('작성 취소'),
                    onPressed: () => Navigator.of(context).maybePop(),
                    style: IconButton.styleFrom(
                      backgroundColor: t.fill,
                      fixedSize: const Size(44, 44),
                    ),
                    icon: RunlineIcon(
                      RunlineIcons.close,
                      size: 20,
                      strokeWidth: 2.4,
                      color: t.label,
                    ),
                  ),
                ),
              ),
              title: Text(
                _editing ? context.tr('게시글 수정') : context.tr('새 글'),
                style: TextStyle(
                  color: t.label,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilledButton(
                    // 글이 없을 땐 연한 색. 눌렀을 때 안내 문구는 기존 검사 그대로 보여준다.
                    onPressed: ready ? _save : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: dirty
                          ? t.accent
                          : t.accent.withValues(alpha: .35),
                      foregroundColor: dirty
                          ? t.ink
                          : t.ink.withValues(alpha: .45),
                      disabledBackgroundColor: t.accent.withValues(alpha: .35),
                      disabledForegroundColor: t.ink.withValues(alpha: .45),
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: Text(
                      _editing ? context.tr('저장') : context.tr('올리기'),
                    ),
                  ),
                ),
              ],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(.5),
                child: Divider(height: .5, thickness: .5, color: t.separator),
              ),
            ),
            body: _accountChanged || !_api.session.isSignedIn
                ? Center(
                    child: Text(context.tr('계정이 변경되었어요. 돌아간 뒤 다시 시도해주세요.')),
                  )
                : !_canEdit
                ? Center(child: Text(context.tr('본인의 게시글만 수정할 수 있어요.')))
                : SingleChildScrollView(
                    padding: const EdgeInsets.only(top: 16, bottom: 40),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: [
                              FeedAvatar(
                                name: _authorName,
                                avatarUrl: _editing
                                    ? (widget.post!['author']?['avatarUrl']
                                          as String?)
                                    : null,
                                api: _api,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _authorName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: t.label,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        _scopeChip(
                                          context.tr('전체 공개'),
                                          selected: true,
                                        ),
                                        _scopeChip(
                                          context.tr('팔로워'),
                                          selected: false,
                                        ),
                                        _scopeChip(
                                          context.tr('클럽 멤버'),
                                          selected: false,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                          child: TextField(
                            controller: _body,
                            enabled: !_saving,
                            minLines: 5,
                            maxLines: 10,
                            maxLength: 2000,
                            style: TextStyle(color: t.label, fontSize: 17),
                            decoration: InputDecoration(
                              hintText: context.tr('오늘 달린 길은 어땠나요?'),
                              hintStyle: TextStyle(
                                color: t.secondary,
                                fontSize: 17,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              disabledBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                              counterText: '',
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final tag in _tags)
                                      Material(
                                        color: t.soft,
                                        shape: const StadiumBorder(),
                                        clipBehavior: Clip.antiAlias,
                                        child: InkWell(
                                          onTap: _saving
                                              ? null
                                              : () => _addTag(tag),
                                          child: SizedBox(
                                            height: 32,
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                  ),
                                              child: Center(
                                                widthFactor: 1,
                                                child: Text(
                                                  tag,
                                                  style: TextStyle(
                                                    color: t.tint,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${_body.text.runes.length}/2000',
                                style: TextStyle(
                                  color: _body.text.runes.length > 1800
                                      ? t.red
                                      : t.secondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _recordsSection(),
                        if (_existingMedia.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final media in _existingMedia)
                                  SizedBox(
                                    key: ValueKey(
                                      'existing-media-${media['id']}',
                                    ),
                                    width: 100,
                                    height: 110,
                                    child: Stack(
                                      children: [
                                        Positioned.fill(
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            child: RunlineImage(
                                              path: media['url'] as String,
                                              api: _api,
                                              thumbnail: true,
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          top: 0,
                                          right: 0,
                                          child: IconButton.filledTonal(
                                            tooltip: context.tr('첨부 사진 삭제'),
                                            onPressed: _saving || _preparing
                                                ? null
                                                : () => setState(
                                                    () => _existingMedia.remove(
                                                      media,
                                                    ),
                                                  ),
                                            icon: const Icon(
                                              Icons.close,
                                              size: 16,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                          child: UploadImagePicker(
                            key: _picker,
                            purpose: UploadImagePurpose.feed,
                            images: _images,
                            maxImages: 4 - _existingMedia.length,
                            lockedCount: _mediaIds.length,
                            enabled: !_saving,
                            showAddTile: false,
                            onBusyChanged: (busy) {
                              if (mounted) setState(() => _preparing = busy);
                            },
                            onChanged: (images) {
                              if (!_saving && !_accountChanged) {
                                setState(() => _images = images);
                              }
                            },
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _pill(
                                context.tr('사진 추가'),
                                RunlineIcons.camera,
                                _saving || _preparing
                                    ? null
                                    : () => _picker.currentState?.pick(),
                              ),
                              // TODO(feed): 장소 태그 (시안 22)
                              _pill(
                                context.tr('장소'),
                                RunlineIcons.pin,
                                () => showComingSoon(context),
                              ),
                            ],
                          ),
                        ),
                        if (_saving)
                          const Padding(
                            padding: EdgeInsets.only(top: 16),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                            child: Text(
                              _error!,
                              style: TextStyle(color: t.red, fontSize: 14),
                            ),
                          ),
                      ],
                    ),
                  ),
          );
        },
      ),
    );
  }
}
