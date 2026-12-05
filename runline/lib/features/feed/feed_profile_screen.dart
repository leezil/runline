import 'package:flutter/material.dart';

import '../../shared/media/runline_api.dart';
import '../../shared/media/runline_image.dart';
import 'feed_follow_list_screen.dart';
import 'feed_post_screen.dart';
import 'widgets/feed_avatar.dart';
import '../../app/app_strings.dart';
import '../../app/runline_tokens.dart';

class FeedProfileScreen extends StatefulWidget {
  const FeedProfileScreen({
    super.key,
    this.userId,
    this.api,
    this.onFollowChanged,
  });

  /// Omit userId to open the signed-in user's profile.
  final String? userId;
  final RunlineApi? api;
  final VoidCallback? onFollowChanged;

  @override
  State<FeedProfileScreen> createState() => _FeedProfileScreenState();
}

class _FeedProfileScreenState extends State<FeedProfileScreen> {
  RunlineApi get _api => widget.api ?? RunlineApi.instance;
  Map<String, dynamic>? _profile;
  bool _ownProfile = false;
  bool _loading = false;
  bool _loadingPosts = false;
  bool _changingFollow = false;
  Object? _followOperation;
  String? _followAccount;
  String? _error;
  String? _postsError;
  String? _followError;
  String? _cursor;
  final _posts = <Map<String, dynamic>>[];
  int _generation = 0;
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _followAccount = _api.session.userId;
    _api.session.addListener(_sessionChanged);
    _api.profileChanges.addListener(_profileChanged);
    _api.postsChanges.addListener(_profileChanged);
    _api.followChanges.addListener(_followChanged);
    _load();
  }

  @override
  void didUpdateWidget(FeedProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.api != widget.api) {
      (oldWidget.api ?? RunlineApi.instance).session.removeListener(
        _sessionChanged,
      );
      (oldWidget.api ?? RunlineApi.instance).profileChanges.removeListener(
        _profileChanged,
      );
      (oldWidget.api ?? RunlineApi.instance).postsChanges.removeListener(
        _profileChanged,
      );
      (oldWidget.api ?? RunlineApi.instance).followChanges.removeListener(
        _followChanged,
      );
      _api.session.addListener(_sessionChanged);
      _api.profileChanges.addListener(_profileChanged);
      _api.postsChanges.addListener(_profileChanged);
      _api.followChanges.addListener(_followChanged);
    }
    if (oldWidget.api != widget.api || oldWidget.userId != widget.userId) {
      _changingFollow = false;
      _followOperation = null;
      _followAccount = _api.session.userId;
      _load();
    }
  }

  @override
  void dispose() {
    _api.session.removeListener(_sessionChanged);
    _api.profileChanges.removeListener(_profileChanged);
    _api.postsChanges.removeListener(_profileChanged);
    _api.followChanges.removeListener(_followChanged);
    super.dispose();
  }

  void _sessionChanged() {
    if (_followAccount != _api.session.userId || !_api.session.isSignedIn) {
      _followAccount = _api.session.userId;
      _followOperation = null;
      _changingFollow = false;
    }
    _load();
  }

  void _profileChanged() => _load();

  void _followChanged() {
    final change = _api.followChanges.value;
    if (change == null || _profile == null) return;
    setState(() => _profile = change.applyToProfile(_profile!));
  }

  bool _current(int generation) => mounted && generation == _generation;
  String _message(Object error) => error is RunlineApiException
      ? tr(error.message)
      : context.tr('정보를 불러오지 못했어요. 다시 시도해주세요.');

  Future<void> _load() async {
    if (_changingFollow) return;
    final generation = ++_generation;
    setState(() {
      _profile = null;
      _posts.clear();
      _cursor = null;
      _ownProfile = false;
      _loading = _api.session.isSignedIn;
      _loadingPosts = false;
      _changingFollow = false;
      _error = _postsError = _followError = null;
    });
    if (!_api.session.isSignedIn) return;
    try {
      // /me also provides the current user's ID, so self-follow is never offered.
      final me = (await _api.json('/me'))['profile'] as Map<String, dynamic>;
      if (!_current(generation)) return;
      final own = widget.userId == null || me['id'] == widget.userId;
      final profile = own
          ? me
          : (await _api.json(
                  '/users/${Uri.encodeComponent(widget.userId!)}',
                ))['profile']
                as Map<String, dynamic>;
      if (!_current(generation)) return;
      setState(() {
        _ownProfile = own;
        _profile = profile;
        _loading = false;
      });
      if (own) await _loadPosts(generation: generation);
    } catch (error) {
      if (_current(generation)) {
        setState(() {
          _error = _message(error);
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadPosts({int? generation, bool more = false}) async {
    final requestGeneration = generation ?? _generation;
    if (_loadingPosts || !_ownProfile || (more && _cursor == null)) return;
    setState(() {
      _loadingPosts = true;
      _postsError = null;
    });
    try {
      final suffix = more
          ? '?cursor=${Uri.encodeQueryComponent(_cursor!)}'
          : '';
      final data = await _api.json('/me/posts$suffix');
      if (!_current(requestGeneration)) return;
      setState(() {
        final ids = _posts.map((post) => post['id']).toSet();
        _posts.addAll(
          (data['posts'] as List).cast<Map<String, dynamic>>().where(
            (post) => ids.add(post['id']),
          ),
        );
        _cursor = data['nextCursor'] as String?;
      });
    } catch (error) {
      if (_current(requestGeneration)) {
        setState(() => _postsError = _message(error));
      }
    } finally {
      if (_current(requestGeneration)) setState(() => _loadingPosts = false);
    }
  }

  Future<void> _toggleFollow() async {
    if (_profile == null || _ownProfile || _changingFollow) return;
    final api = _api;
    final owner = api.session.userId;
    final operation = Object();
    _followOperation = operation;
    final wasFollowing = _profile!['isFollowing'] == true;
    final path = '/users/${Uri.encodeComponent(_profile!['id'] as String)}';
    setState(() {
      _changingFollow = true;
      _followError = null;
    });
    try {
      await api.json('$path/follow', method: wasFollowing ? 'DELETE' : 'PUT');
      if (!mounted ||
          !identical(api, _api) ||
          !identical(_followOperation, operation) ||
          !api.session.isSignedIn ||
          owner != api.session.userId) {
        return;
      }
      widget.onFollowChanged?.call();
    } catch (error) {
      if (mounted && identical(_followOperation, operation)) {
        setState(() => _followError = _message(error));
      }
    } finally {
      if (mounted && identical(_followOperation, operation)) {
        setState(() {
          _followOperation = null;
          _changingFollow = false;
        });
      }
    }
  }

  Future<void> _openPost(Map<String, dynamic> post) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => FeedPostScreen(
          postId: post['id'] as String,
          api: _api,
          onFollowChanged: widget.onFollowChanged,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _openFollowList({required bool following}) async {
    final profile = _profile;
    if (profile == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => FeedFollowListScreen(
          userId: profile['id'] as String,
          following: following,
          ownProfile: _ownProfile,
          api: _api,
          onFollowChanged: () {
            widget.onFollowChanged?.call();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    final name = (profile?['nickname'] as String?)?.trim();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _ownProfile || widget.userId == null
              ? context.tr('내 프로필')
              : context.tr('프로필'),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    if (!_api.session.isSignedIn)
                      Text(context.tr('로그인 후 프로필을 확인해주세요.')),
                    if (_loading) const CircularProgressIndicator(),
                    if (_error != null)
                      TextButton(
                        onPressed: _load,
                        child: Text(context.tr('{0} 다시 시도', {'0': _error})),
                      ),
                    if (profile != null) ...[
                      FeedAvatar(
                        name: name == null || name.isEmpty
                            ? context.tr('러너')
                            : name,
                        avatarUrl: profile['avatarUrl'] as String?,
                        api: _api,
                        radius: 42,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        name == null || name.isEmpty ? context.tr('러너') : name,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      if ((profile['bio'] as String? ?? '').trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(profile['bio'] as String),
                        ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          TextButton(
                            onPressed: () => _openFollowList(following: false),
                            child: Text(
                              context.tr('팔로워 {0}', {
                                '0': profile['followerCount'],
                              }),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _openFollowList(following: true),
                            child: Text(
                              context.tr('팔로잉 {0}', {
                                '0': profile['followingCount'],
                              }),
                            ),
                          ),
                        ],
                      ),
                      if (!_ownProfile) ...[
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _changingFollow ? null : _toggleFollow,
                          child: Text(
                            _changingFollow
                                ? context.tr('처리 중…')
                                : profile['isFollowing'] == true
                                ? context.tr('언팔로우')
                                : context.tr('팔로우'),
                          ),
                        ),
                        if (_followError != null)
                          Text(
                            _followError!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                      ],
                      const Divider(height: 32),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          IconButton(
                            onPressed: () => setState(() => _selectedTab = 0),
                            tooltip: context.tr('게시물'),
                            icon: Icon(
                              Icons.grid_view_outlined,
                              color: _selectedTab == 0
                                  ? context.tokens.tint
                                  : context.tokens.label,
                            ),
                          ),
                          IconButton(
                            onPressed: () => setState(() => _selectedTab = 1),
                            tooltip: context.tr('루트'),
                            icon: Icon(
                              Icons.map_outlined,
                              color: _selectedTab == 1
                                  ? context.tokens.tint
                                  : context.tokens.label,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (profile != null && _selectedTab == 1)
              SliverToBoxAdapter(
                child: Center(child: Text(context.tr('프로필 루트 보기는 준비 중이에요.'))),
              ),
            if (profile != null && _selectedTab == 0) ...[
              if (!_ownProfile)
                SliverToBoxAdapter(
                  child: Center(
                    child: Text(context.tr('이 사용자의 게시물 보기는 준비 중이에요.')),
                  ),
                )
              else ...[
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 2,
                          mainAxisSpacing: 2,
                        ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final post = _posts[index];
                      final media = post['media'] as List;
                      return Material(
                        color: context.tokens.skeleton,
                        child: InkWell(
                          key: ValueKey('profile-post-${post['id']}'),
                          onTap: () => _openPost(post),
                          child: media.isNotEmpty
                              ? RunlineImage(
                                  path: media.first['url'] as String,
                                  api: _api,
                                  thumbnail: true,
                                )
                              : Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Text(
                                    post['body'] as String,
                                    maxLines: 4,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                        ),
                      );
                    }, childCount: _posts.length),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        if (_loadingPosts) const CircularProgressIndicator(),
                        if (_postsError != null)
                          TextButton(
                            onPressed: () =>
                                _loadPosts(more: _posts.isNotEmpty),
                            child: Text(
                              context.tr('{0} 다시 시도', {'0': _postsError}),
                            ),
                          ),
                        if (!_loadingPosts &&
                            _postsError == null &&
                            _posts.isEmpty)
                          Text(context.tr('아직 작성한 게시물이 없어요.')),
                        if (!_loadingPosts &&
                            _postsError == null &&
                            _cursor != null)
                          TextButton(
                            onPressed: () => _loadPosts(more: true),
                            child: Text(context.tr('더 보기')),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
