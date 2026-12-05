import 'package:flutter/material.dart';

import '../../shared/media/club_image_compose_screen.dart';
import '../../shared/media/runline_api.dart';
import '../../shared/media/runline_image.dart';
import '../../app/app_spacing.dart';
import '../../app/runline_tokens.dart';
import '../../shared/widgets/runline_icon.dart';
import 'club_ui.dart';
import 'club_members_screen.dart';
import 'club_notices_screen.dart';
import 'club_running_screen.dart';
import 'club_run_detail_screen.dart';
import 'club_settings_screen.dart';
import 'chat/club_chat_screen.dart';
import '../../app/app_strings.dart';

class ClubScreen extends StatelessWidget {
  const ClubScreen({super.key, this.api});
  final RunlineApi? api;
  @override
  Widget build(BuildContext context) {
    final client = api ?? RunlineApi.instance;
    return ClubSessionGate(
      api: client,
      allowAccountSwitch: true,
      child: _ClubHome(key: ObjectKey(client), api: client),
    );
  }
}

class _ClubHome extends StatefulWidget {
  const _ClubHome({super.key, required this.api});
  final RunlineApi api;
  @override
  State<_ClubHome> createState() => _ClubHomeState();
}

class _ClubHomeState extends State<_ClubHome> {
  RunlineApi get _api => widget.api;
  late final ClubPageController _list;
  ClubMap? _club, _membership;
  String _query = '', _region = '';
  bool _loading = true, _busy = false;
  int _unread = 0, _generation = 0;
  Object? _error;
  bool _chatUnavailable = false;
  bool get _owner => _membership?['role'] == 'owner';
  @override
  void initState() {
    super.initState();
    _list = ClubPageController(_api, '/clubs/recommended');
    _api.profileChanges.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _generation++;
    _api.profileChanges.removeListener(_load);
    _list.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final mine = await _api.json('/me/club');
      if (!mounted || generation != _generation) return;
      final club = mine['club'] as ClubMap?;
      final path = club != null
          ? '/clubs/${club['id']}/feed'
          : _query.isEmpty
          ? '/clubs/recommended'
          : '/clubs';
      final params = <String, String>{
        if (club == null && _query.isNotEmpty) 'query': _query,
        if (club == null && _region.isNotEmpty) 'region': _region,
      };
      _list.path = Uri(
        path: path,
        queryParameters: params.isEmpty ? null : params,
      ).toString();
      setState(() {
        _club = club;
        _membership = mine['membership'] as ClubMap?;
        _loading = false;
        _unread = 0;
        _chatUnavailable = false;
      });
      await Future.wait([
        _list.load(),
        if (club != null) _loadChat(club['id'] as String, generation),
      ]);
    } catch (error) {
      if (mounted && generation == _generation) {
        setState(() {
          _error = error;
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadChat(String id, int generation) async {
    try {
      final result = await _api.json('/clubs/$id/chat');
      if (mounted && generation == _generation) {
        setState(
          () => _unread = (result['state']['unread_count'] as num).toInt(),
        );
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _chatUnavailable = true);
      }
    }
  }

  Future<void> _view(Widget screen) async {
    await openClubPage(context, _api, screen);
    if (mounted) await _load();
  }

  Future<void> _join(String id) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _api.json('/clubs/$id/join', method: 'POST');
      if (mounted) await _load();
    } catch (error) {
      if (mounted) clubMessage(context, clubError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _search() async {
    final query = TextEditingController(text: _query),
        region = TextEditingController(text: _region);
    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('클럽 검색')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: query,
                maxLength: 50,
                decoration: InputDecoration(labelText: context.tr('클럽 이름')),
              ),
              TextField(
                controller: region,
                maxLength: 100,
                decoration: InputDecoration(
                  labelText: context.tr('활동 지역 (선택)'),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('취소')),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, [query.text.trim(), region.text.trim()]),
            child: Text(context.tr('검색')),
          ),
        ],
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      query.dispose();
      region.dispose();
    });
    if (!mounted || result == null) return;
    _query = result[0];
    _region = result[1];
    await _load();
  }

  Widget _image(ClubMap club, double size) {
    final t = context.tokens;
    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: club['image_url'] == null
            ? ColoredBox(
                color: t.soft,
                child: Center(
                  child: RunlineIcon(
                    RunlineIcons.club,
                    size: size * .45,
                    color: t.tint,
                    strokeWidth: 1.8,
                  ),
                ),
              )
            : RunlineImage(
                path: club['image_url'] as String,
                thumbnail: true,
                api: _api,
              ),
      ),
    );
  }

  Widget _entry(ClubMap item) {
    final t = context.tokens;
    final club = _club;
    if (club == null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: ClubGroup(
          padding: const EdgeInsets.all(14),
          onTap: _busy
              ? null
              : () => _view(
                  ClubPublicDetailScreen(
                    clubId: item['id'] as String,
                    api: _api,
                  ),
                ),
          child: Row(
            children: [
              _image(item, 56),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['name'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.label,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr('{0} · {1}명', {
                        '0': item['region'],
                        '1': item['member_count'],
                      }),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: t.secondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _busy ? null : () => _join(item['id'] as String),
                style: FilledButton.styleFrom(
                  backgroundColor: t.accent,
                  foregroundColor: t.ink,
                  minimumSize: const Size(64, 40),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(context.tr('가입')),
              ),
            ],
          ),
        ),
      );
    }
    final notice = item['target_type'] == 'notice';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ClubGroup(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        onTap: () => _view(
          notice
              ? ClubNoticeDetailScreen(
                  clubId: club['id'] as String,
                  noticeId: item['target_id'] as String,
                  api: _api,
                )
              : ClubRunDetailScreen(
                  clubId: club['id'] as String,
                  runId: item['target_id'] as String,
                  api: _api,
                ),
        ),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 44,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: item['thumbnail_url'] == null
                    ? ColoredBox(
                        color: t.soft,
                        child: Center(
                          child: RunlineIcon(
                            notice
                                ? RunlineIcons.megaphone
                                : RunlineIcons.runner,
                            size: 22,
                            color: t.tint,
                            strokeWidth: 1.8,
                          ),
                        ),
                      )
                    : RunlineImage(
                        path: item['thumbnail_url'] as String,
                        api: _api,
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (item['current_notice_title'] ??
                            item['current_run_title'] ??
                            item['title'])
                        as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: t.label,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${{'notice_created': context.tr('공지'), 'run_created': context.tr('러닝 모집'), 'run_updated': context.tr('러닝 변경'), 'run_cancelled': context.tr('러닝 취소')}[item['type']] ?? ''} · ${clubDate(item['created_at'])}',
                    style: TextStyle(color: t.secondary, fontSize: 13),
                  ),
                ],
              ),
            ),
            RunlineIcon(
              RunlineIcons.chevronRight,
              size: 16,
              strokeWidth: 2.2,
              color: t.tertiary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _headerButton(String tooltip, String icon, VoidCallback? onPressed) =>
      IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: RunlineIcon(icon, size: 24, color: context.tokens.tint),
      );

  Widget _action(
    String label,
    String icon,
    VoidCallback onPressed, {
    int badge = 0,
  }) {
    final t = context.tokens;
    final tile = Material(
      color: t.grouped,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          height: 76,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              RunlineIcon(icon, size: 24, color: t.tint, strokeWidth: 1.8),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  color: t.label,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (badge <= 0) return tile;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        SizedBox(width: double.infinity, child: tile),
        Positioned(right: 6, top: 6, child: Badge.count(count: badge)),
      ],
    );
  }

  List<Widget> _clubHeader(ClubMap club) {
    final t = context.tokens;
    final description = club['description'] as String;
    final actions = [
      _action(
        context.tr('공지'),
        RunlineIcons.megaphone,
        () => _view(
          ClubNoticesScreen(
            clubId: club['id'] as String,
            owner: _owner,
            api: _api,
          ),
        ),
      ),
      _action(
        context.tr('멤버'),
        RunlineIcons.people,
        () => _view(
          ClubMembersScreen(
            clubId: club['id'] as String,
            membership: _membership!,
            api: _api,
          ),
        ),
      ),
      _action(
        context.tr('클럽 러닝'),
        RunlineIcons.runner,
        () => _view(ClubRunningScreen(clubId: club['id'] as String, api: _api)),
      ),
      _action(
        context.tr('채팅'),
        RunlineIcons.feed,
        () => _view(
          ClubChatScreen(
            clubId: club['id'] as String,
            clubName: club['name'] as String,
            api: _api,
          ),
        ),
        badge: _unread,
      ),
    ];
    return [
      ClubGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  _image(club, 56),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          club['name'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: t.label,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          context.tr('멤버 {0}명 · {1}', {
                            '0': club['member_count'],
                            '1': club['region'],
                          }),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: t.secondary, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (description.isNotEmpty)
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: t.separator, width: .5),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Text(
                    description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: t.label,
                      fontSize: 15,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      Row(
        children: [
          for (final (index, action) in actions.indexed) ...[
            if (index > 0) const SizedBox(width: 8),
            Expanded(child: action),
          ],
        ],
      ),
      if (_chatUnavailable)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            context.tr('채팅 미확인 수를 불러오지 못했어요. 채팅에서 다시 연결할 수 있어요.'),
            style: TextStyle(color: t.secondary, fontSize: 13),
          ),
        ),
      const SizedBox(height: 28),
      Text(
        context.tr('클럽 소식'),
        style: TextStyle(
          color: t.label,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 12),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final club = _club;
    return ColoredBox(
      color: t.bg,
      child: Column(
        children: [
          // 제목도 본문과 같은 최대 폭 안에 둬서 넓은 창에서 카드와 왼쪽 줄을 맞춘다
          // (피드·내 루트·활동과 같은 방식).
          Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppLayout.maxContentWidth,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
                child: SizedBox(
                  height: 52,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Text(
                          context.tr('클럽'),
                          style: TextStyle(
                            color: t.label,
                            fontSize: 34,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -.4,
                            height: 41 / 34,
                          ),
                        ),
                      ),
                      _headerButton(
                        context.tr('내 프로필 편집'),
                        RunlineIcons.person,
                        _busy
                            ? null
                            : () => _view(ClubProfileEditorScreen(api: _api)),
                      ),
                      if (!_loading && _error == null && club == null) ...[
                        _headerButton(
                          context.tr('클럽 검색'),
                          RunlineIcons.search,
                          _busy ? null : _search,
                        ),
                        _headerButton(
                          context.tr('클럽 만들기'),
                          RunlineIcons.plus,
                          _busy
                              ? null
                              : () => _view(
                                  ClubImageComposeScreen(
                                    kind: ClubImageComposeKind.clubCreate,
                                    api: _api,
                                  ),
                                ),
                        ),
                      ],
                      if (!_loading && _error == null && club != null)
                        IconButton(
                          tooltip: context.tr('클럽 설정'),
                          onPressed: _busy
                              ? null
                              : () => _view(
                                  ClubSettingsScreen(
                                    clubId: club['id'] as String,
                                    api: _api,
                                  ),
                                ),
                          icon: RunlineIcon(
                            RunlineIcons.gear,
                            size: 24,
                            color: t.tint,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_busy) const LinearProgressIndicator(),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? ClubLoadError(error: _error!, retry: _load)
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppLayout.maxContentWidth,
                      ),
                      child: ClubPagedList(
                        controller: _list,
                        onRefresh: _load,
                        emptyText: club == null
                            ? context.tr('검색된 클럽이 없어요.')
                            : context.tr('아직 등록된 클럽 소식이 없어요.'),
                        itemBuilder: _entry,
                        header: [
                          if (club == null) ...[
                            Text(
                              _query.isEmpty && _region.isEmpty
                                  ? context.tr('클럽에 가입하고 함께 달려보세요.')
                                  : context.tr('검색 결과 · {0} {1}', {
                                      '0': _query,
                                      '1': _region,
                                    }),
                              style: TextStyle(
                                color: t.secondary,
                                fontSize: 15,
                              ),
                            ),
                            if (_query.isNotEmpty || _region.isNotEmpty)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton(
                                  onPressed: () {
                                    _query = '';
                                    _region = '';
                                    _load();
                                  },
                                  child: Text(context.tr('추천 클럽 보기')),
                                ),
                              ),
                            if (_query.isEmpty && _region.isEmpty) ...[
                              const SizedBox(height: 20),
                              Text(
                                context.tr('추천 클럽'),
                                style: TextStyle(
                                  color: t.label,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                          ] else
                            ..._clubHeader(club),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class ClubPublicDetailScreen extends StatefulWidget {
  const ClubPublicDetailScreen({super.key, required this.clubId, this.api});
  final String clubId;
  final RunlineApi? api;
  @override
  State<ClubPublicDetailScreen> createState() => _ClubPublicDetailScreenState();
}

class _ClubPublicDetailScreenState extends State<ClubPublicDetailScreen> {
  RunlineApi get _api => widget.api ?? RunlineApi.instance;
  late Future<ClubMap> _club;
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    _club = _api.json('/clubs/${widget.clubId}');
  }

  Future<void> _join() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _api.json('/clubs/${widget.clubId}/join', method: 'POST');
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) clubMessage(context, clubError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr('클럽 소개'))),
    body: FutureBuilder<ClubMap>(
      future: _club,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ClubLoadError(
            error: snapshot.error!,
            retry: () =>
                setState(() => _club = _api.json('/clubs/${widget.clubId}')),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final club = snapshot.data!['club'] as ClubMap;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (club['image_url'] != null)
              SizedBox(
                height: 220,
                child: RunlineImage(
                  path: club['image_url'] as String,
                  api: _api,
                  fit: BoxFit.contain,
                ),
              ),
            Text(
              club['name'] as String,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text(
              context.tr('{0} · {1}명', {
                '0': club['region'],
                '1': club['member_count'],
              }),
            ),
            const SizedBox(height: 16),
            Text(club['description'] as String),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _busy ? null : _join,
              child: Text(_busy ? context.tr('가입 중…') : context.tr('즉시 가입')),
            ),
          ],
        );
      },
    ),
  );
}
