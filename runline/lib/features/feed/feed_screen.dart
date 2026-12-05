import 'package:flutter/material.dart';

import '../../app/app_spacing.dart';
import '../../shared/media/image_compose_screen.dart';
import '../../shared/media/runline_api.dart';
import '../../shared/media/runline_image.dart';
import '../../app/runline_tokens.dart';
import '../../shared/widgets/runline_icon.dart';
import 'feed_profile_screen.dart';
import 'feed_post_screen.dart';
import 'widgets/feed_avatar.dart';
import '../../app/app_strings.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key, this.api});

  final RunlineApi? api;

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final _posts = <Map<String, dynamic>>[];
  String _timeline = 'recommended';
  String? _cursor;
  String? _error;
  bool _loading = false;
  int _generation = 0;
  bool _failedReset = true;
  RunlineApi get _api => widget.api ?? RunlineApi.instance;

  @override
  void initState() {
    super.initState();
    _api.session.addListener(_sessionChanged);
    _api.profileChanges.addListener(_sessionChanged);
    _api.postsChanges.addListener(_sessionChanged);
    _api.followChanges.addListener(_followChanged);
    _load(reset: true);
  }

  @override
  void didUpdateWidget(FeedScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.api != widget.api) {
      (oldWidget.api ?? RunlineApi.instance).session.removeListener(
        _sessionChanged,
      );
      (oldWidget.api ?? RunlineApi.instance).profileChanges.removeListener(
        _sessionChanged,
      );
      (oldWidget.api ?? RunlineApi.instance).postsChanges.removeListener(
        _sessionChanged,
      );
      (oldWidget.api ?? RunlineApi.instance).followChanges.removeListener(
        _followChanged,
      );
      _api.session.addListener(_sessionChanged);
      _api.profileChanges.addListener(_sessionChanged);
      _api.postsChanges.addListener(_sessionChanged);
      _api.followChanges.addListener(_followChanged);
      _load(reset: true);
    }
  }

  @override
  void dispose() {
    _api.session.removeListener(_sessionChanged);
    _api.profileChanges.removeListener(_sessionChanged);
    _api.postsChanges.removeListener(_sessionChanged);
    _api.followChanges.removeListener(_followChanged);
    super.dispose();
  }

  void _sessionChanged() {
    _load(reset: true);
  }

  void _followChanged() {
    if (_api.followChanges.value != null && _timeline == 'following') {
      _load(reset: true);
    }
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading && !reset) return;
    if (!reset && _cursor == null) return;
    _failedReset = reset;
    final generation = reset ? ++_generation : _generation;
    if (reset) {
      _posts.clear();
      _cursor = null;
    }
    if (!_api.session.isSignedIn) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = null;
        });
      }
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final suffix = _cursor == null
          ? ''
          : '?cursor=${Uri.encodeQueryComponent(_cursor!)}';
      final data = await _api.json('/feed/$_timeline$suffix');
      if (!mounted || generation != _generation) return;
      setState(() {
        final existing = _posts.map((post) => post['id']).toSet();
        _posts.addAll(
          (data['posts'] as List).cast<Map<String, dynamic>>().where(
            (post) => !existing.contains(post['id']),
          ),
        );
        _cursor = data['nextCursor'] as String?;
      });
    } catch (error) {
      if (mounted && generation == _generation) {
        setState(
          () => _error = error is RunlineApiException
              ? tr(error.message)
              : context.tr('피드를 불러오지 못했어요.'),
        );
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openProfile([String? userId]) async {
    var changed = false;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => FeedProfileScreen(
          userId: userId,
          api: _api,
          onFollowChanged: () => changed = true,
        ),
      ),
    );
    if (mounted && changed && _timeline != 'following') {
      await _load(reset: true);
    }
  }

  Future<void> _openPost(String postId) async {
    var changed = false;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => FeedPostScreen(
          postId: postId,
          api: _api,
          onFollowChanged: () => changed = true,
        ),
      ),
    );
    if (mounted && changed && _timeline != 'following') {
      await _load(reset: true);
    }
  }

  Future<void> _compose() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            ImageComposeScreen(kind: ImageComposeKind.feed, api: _api),
      ),
    );
  }

  Widget _timelineChip(String key, String label) {
    final t = context.tokens;
    final selected = _timeline == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected ? t.strong : t.fill,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            if (selected) return;
            setState(() => _timeline = key);
            _load(reset: true);
          },
          child: SizedBox(
            height: 34,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    color: selected ? t.onStrong : t.secondary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _post(Map<String, dynamic> post) {
    final t = context.tokens;
    final nickname = (post['author']['nickname'] as String?)?.trim();
    final name = nickname != null && nickname.isNotEmpty
        ? nickname
        : context.tr('러너');
    final created = DateTime.tryParse(
      (post['createdAt'] ?? post['created_at'])?.toString() ?? '',
    )?.toLocal();
    final media = post['media'] as List;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: t.separator, width: .5)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: post['author']['id'] is String
                  ? () => _openProfile(post['author']['id'] as String)
                  : null,
              borderRadius: BorderRadius.circular(12),
              child: Row(
                children: [
                  FeedAvatar(
                    name:
                        post['author']['nickname'] as String? ??
                        context.tr('러너'),
                    avatarUrl: post['author']['avatarUrl'] as String?,
                    api: _api,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: t.label,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (created != null)
                          Text(
                            context.tr('{0}월 {1}일', {
                              '0': created.month,
                              '1': created.day,
                            }),
                            style: TextStyle(color: t.secondary, fontSize: 13),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if ((post['body'] as String? ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: InkWell(
                  onTap: () => _openPost(post['id'] as String),
                  child: Text(
                    post['body'] as String,
                    style: TextStyle(color: t.label, fontSize: 16, height: 1.4),
                  ),
                ),
              ),
            if (media.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: SizedBox(
                  height: 240,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: media.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final image = media[index] as Map<String, dynamic>;
                      return SizedBox(
                        width: media.length == 1 ? 340 : 240,
                        child: GestureDetector(
                          onTap: () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => Scaffold(
                                appBar: AppBar(),
                                body: InteractiveViewer(
                                  child: Center(
                                    child: RunlineImage(
                                      path: image['url'] as String,
                                      api: _api,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: RunlineImage(
                              path: image['url'] as String,
                              api: _api,
                              thumbnail: true,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final signedIn = _api.session.isSignedIn;
    final message = TextStyle(color: t.secondary, fontSize: 15);
    return ColoredBox(
      color: t.bg,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppLayout.maxContentWidth,
          ),
          child: RefreshIndicator(
            onRefresh: () => _load(reset: true),
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
                  child: SizedBox(
                    height: 52,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Text(
                            context.tr('피드'),
                            style: TextStyle(
                              color: t.label,
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -.4,
                              height: 41 / 34,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: signedIn ? () => _openProfile() : null,
                          icon: RunlineIcon(
                            RunlineIcons.person,
                            size: 24,
                            color: signedIn ? t.tint : t.tertiary,
                          ),
                          tooltip: context.tr('내 프로필'),
                        ),
                        IconButton(
                          onPressed: signedIn ? _compose : null,
                          icon: RunlineIcon(
                            RunlineIcons.plus,
                            size: 26,
                            color: signedIn ? t.tint : t.tertiary,
                          ),
                          tooltip: context.tr('게시글 작성'),
                        ),
                      ],
                    ),
                  ),
                ),
                if (signedIn)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Material(
                      color: t.grouped,
                      shape: const StadiumBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: _compose,
                        child: SizedBox(
                          height: 40,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                context.tr('러닝 일상을 공유해보세요'),
                                style: TextStyle(
                                  color: t.secondary,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Row(
                    children: [
                      _timelineChip('recommended', context.tr('추천')),
                      _timelineChip('following', context.tr('팔로잉')),
                    ],
                  ),
                ),
                Divider(height: .5, thickness: .5, color: t.separator),
                if (!signedIn)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      context.tr('로그인하면 러너들의 사진과 게시글을 볼 수 있어요.'),
                      textAlign: TextAlign.center,
                      style: message,
                    ),
                  ),
                if (_error != null)
                  TextButton(
                    onPressed: _loading
                        ? null
                        : () => _load(reset: _failedReset),
                    child: Text(context.tr('{0} 다시 시도', {'0': _error})),
                  ),
                if (!_loading && _error == null && _posts.isEmpty && signedIn)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      context.tr('첫 러닝 소식을 남겨보세요.'),
                      textAlign: TextAlign.center,
                      style: message,
                    ),
                  ),
                for (final post in _posts) _post(post),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                if (!_loading && _error == null && _cursor != null)
                  TextButton(onPressed: _load, child: Text(context.tr('더 보기'))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
