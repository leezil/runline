import 'package:flutter/material.dart';

import '../../shared/widgets/runline_icon.dart';

import '../../app/runline_tokens.dart';

import '../../shared/media/club_image_compose_screen.dart';
import '../../shared/media/runline_api.dart';
import '../../shared/media/runline_image.dart';
import '../feed/widgets/feed_avatar.dart';
import 'club_members_screen.dart';
import 'club_ui.dart';
import '../../app/app_strings.dart';

class ClubSettingsScreen extends StatefulWidget {
  const ClubSettingsScreen({super.key, required this.clubId, this.api});
  final String clubId;
  final RunlineApi? api;
  @override
  State<ClubSettingsScreen> createState() => _ClubSettingsScreenState();
}

class _ClubSettingsScreenState extends State<ClubSettingsScreen> {
  RunlineApi get _api => widget.api ?? RunlineApi.instance;
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(),
      _region = TextEditingController(),
      _description = TextEditingController();
  ClubMap? _home;
  Object? _error;
  bool _busy = false;
  int _generation = 0;
  bool get _owner => _home?['membership']?['role'] == 'owner';
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _generation++;
    _name.dispose();
    _region.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _load({bool resetFields = true}) async {
    final generation = ++_generation;
    setState(() => _error = null);
    try {
      final result = await _api.json('/clubs/${widget.clubId}/home');
      if (!mounted || generation != _generation) return;
      if (resetFields) {
        _name.text = result['club']['name'] as String;
        _region.text = result['club']['region'] as String;
        _description.text = result['club']['description'] as String;
      }
      setState(() => _home = result);
    } catch (error) {
      if (mounted && generation == _generation) {
        setState(() {
          _error = error;
          _home = null;
        });
      }
    }
  }

  Future<void> _mutate(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) clubMessage(context, clubError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await _mutate(() async {
      await _api.json(
        '/clubs/${widget.clubId}',
        method: 'PATCH',
        body: {
          'name': _name.text.trim(),
          'region': _region.text.trim(),
          'description': _description.text.trim(),
        },
      );
      if (!mounted) return;
      clubMessage(context, context.tr('클럽 정보를 저장했어요.'));
      await _load();
    });
  }

  Future<void> _exit() async {
    final close = _owner;
    if (!await confirmClubAction(
      context,
      close ? context.tr('클럽 폐쇄') : context.tr('클럽 탈퇴'),
      close
          ? context.tr('클럽을 폐쇄하면 모든 멤버의 접근이 종료되고 진행 예정인 러닝도 취소됩니다. 폐쇄할까요?')
          : context.tr('클럽에서 탈퇴할까요? 예정된 참가·주최 러닝은 취소되고, 재가입해도 이전 채팅은 볼 수 없어요.'),
    )) {
      return;
    }
    if (!mounted) return;
    await _mutate(() async {
      await _api.json(
        '/clubs/${widget.clubId}${close ? '' : '/leave'}',
        method: close ? 'DELETE' : 'POST',
      );
      if (mounted) Navigator.pop(context, true);
    });
  }

  Future<void> _cover() async {
    await openClubPage(
      context,
      _api,
      ClubImageComposeScreen(
        kind: ClubImageComposeKind.clubCover,
        clubId: widget.clubId,
        api: _api,
      ),
    );
    if (mounted) await _load(resetFields: false);
  }

  Future<void> _removeCover() async {
    if (!await confirmClubAction(
      context,
      context.tr('대표 사진 삭제'),
      context.tr('현재 클럽 대표 사진을 삭제할까요?'),
    )) {
      return;
    }
    if (!mounted) return;
    await _mutate(() async {
      await _api.json(
        '/clubs/${widget.clubId}',
        method: 'PATCH',
        body: {'imageUrl': null},
      );
      if (mounted) await _load(resetFields: false);
    });
  }

  Future<void> _members() async {
    await openClubPage(
      context,
      _api,
      ClubMembersScreen(
        clubId: widget.clubId,
        membership: _home!['membership'] as ClubMap,
        api: _api,
      ),
    );
    if (mounted) await _load(resetFields: false);
  }

  @override
  Widget build(BuildContext context) {
    final home = _home;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: Text(context.tr('클럽 설정'))),
        body: _error != null
            ? ClubLoadError(error: _error!, retry: () => _load())
            : home == null
            ? const Center(child: CircularProgressIndicator())
            : Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    if (home['club']['image_url'] != null)
                      SizedBox(
                        height: 180,
                        child: RunlineImage(
                          path: home['club']['image_url'] as String,
                          api: _api,
                          fit: BoxFit.contain,
                        ),
                      ),
                    if (_owner) ...[
                      Wrap(
                        spacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: _busy ? null : _cover,
                            child: Text(context.tr('대표 사진 변경')),
                          ),
                          if (home['club']['image_url'] != null)
                            TextButton(
                              onPressed: _busy ? null : _removeCover,
                              child: Text(context.tr('대표 사진 삭제')),
                            ),
                        ],
                      ),
                      TextFormField(
                        controller: _name,
                        enabled: !_busy,
                        maxLength: 50,
                        decoration: InputDecoration(
                          labelText: context.tr('클럽 이름'),
                        ),
                        validator: (value) => value?.trim().isNotEmpty == true
                            ? null
                            : context.tr('클럽 이름을 입력해주세요.'),
                      ),
                      TextFormField(
                        controller: _region,
                        enabled: !_busy,
                        maxLength: 100,
                        decoration: InputDecoration(
                          labelText: context.tr('활동 지역'),
                        ),
                        validator: (value) => value?.trim().isNotEmpty == true
                            ? null
                            : context.tr('활동 지역을 입력해주세요.'),
                      ),
                      TextFormField(
                        controller: _description,
                        enabled: !_busy,
                        maxLength: 2000,
                        maxLines: 4,
                        decoration: InputDecoration(
                          labelText: context.tr('클럽 소개'),
                        ),
                      ),
                      FilledButton(
                        onPressed: _busy ? null : _save,
                        child: Text(context.tr('클럽 정보 저장')),
                      ),
                      const Divider(height: 32),
                      OutlinedButton(
                        onPressed: _busy ? null : _members,
                        child: Text(context.tr('멤버 관리 · 클럽장 위임')),
                      ),
                      Text(context.tr('클럽장은 다른 멤버에게 권한을 위임한 뒤 탈퇴할 수 있어요.')),
                    ] else ...[
                      Text(
                        home['club']['name'] as String,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text(home['club']['region'] as String),
                      Text(home['club']['description'] as String),
                    ],
                    const SizedBox(height: 24),
                    OutlinedButton(
                      onPressed: _busy ? null : _exit,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                      ),
                      child: Text(
                        _owner ? context.tr('클럽 폐쇄') : context.tr('클럽 탈퇴'),
                      ),
                    ),
                    if (_busy) const LinearProgressIndicator(),
                  ],
                ),
              ),
      ),
    );
  }
}

class ClubProfileEditorScreen extends StatefulWidget {
  const ClubProfileEditorScreen({super.key, this.api});
  final RunlineApi? api;
  @override
  State<ClubProfileEditorScreen> createState() =>
      _ClubProfileEditorScreenState();
}

class _ClubProfileEditorScreenState extends State<ClubProfileEditorScreen> {
  RunlineApi get _api => widget.api ?? RunlineApi.instance;
  final _form = GlobalKey<FormState>();
  final _nickname = TextEditingController();
  ClubMap? _profile;
  Object? _error;
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  Future<void> _load({bool reset = true}) async {
    try {
      final result = await _api.json('/me/profile');
      if (!mounted) return;
      if (reset) _nickname.text = result['profile']['nickname'] as String;
      setState(() {
        _profile = result['profile'] as ClubMap;
        _error = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  Future<void> _save({bool removeAvatar = false}) async {
    if (_busy || (!removeAvatar && !_form.currentState!.validate())) return;
    setState(() => _busy = true);
    try {
      await _api.json(
        '/me/profile',
        method: 'PATCH',
        body: removeAvatar
            ? {'avatarUrl': null}
            : {'nickname': _nickname.text.trim()},
      );
      if (!mounted) return;
      if (removeAvatar) {
        await _load(reset: false);
      } else {
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (mounted) clubMessage(context, clubError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _avatar() async {
    await openClubPage(
      context,
      _api,
      ClubImageComposeScreen(kind: ClubImageComposeKind.avatar, api: _api),
    );
    if (mounted) await _load(reset: false);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final card = BoxDecoration(
      color: t.card,
      borderRadius: BorderRadius.circular(18),
    );
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: t.grouped,
        appBar: clubAppBar(context, context.tr('프로필 편집')),
        body: _error != null
            ? ClubLoadError(error: _error!, retry: _load)
            : _profile == null
            ? const Center(child: CircularProgressIndicator())
            : Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                  children: [
                    Center(
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: t.accent,
                              shape: BoxShape.circle,
                            ),
                            child: FeedAvatar(
                              name: _profile!['nickname'] as String,
                              avatarUrl: _profile!['avatar_url'] as String?,
                              api: _api,
                              radius: 48,
                            ),
                          ),
                          Positioned(
                            right: -4,
                            bottom: -4,
                            child: IconButton(
                              tooltip: context.tr('사진 고르기'),
                              onPressed: _busy ? null : _avatar,
                              style: IconButton.styleFrom(
                                backgroundColor: t.strong,
                                fixedSize: const Size(40, 40),
                                side: BorderSide(color: t.grouped, width: 3),
                              ),
                              icon: RunlineIcon(
                                RunlineIcons.camera,
                                size: 18,
                                strokeWidth: 1.8,
                                color: t.onStrong,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: _busy ? null : _avatar,
                          style: TextButton.styleFrom(foregroundColor: t.tint),
                          child: Text(context.tr('프로필 사진 변경')),
                        ),
                        if (_profile!['avatar_url'] != null)
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => _save(removeAvatar: true),
                            style: TextButton.styleFrom(
                              foregroundColor: t.secondary,
                            ),
                            child: Text(context.tr('프로필 사진 삭제')),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                      decoration: card,
                      child: TextFormField(
                        controller: _nickname,
                        enabled: !_busy,
                        maxLength: 30,
                        style: TextStyle(
                          color: t.label,
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: InputDecoration(
                          labelText: context.tr('닉네임'),
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                          labelStyle: TextStyle(
                            color: t.secondary,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                          helperText: context.tr('클럽과 피드 등 앱 전체에서 사용하는 이름이에요.'),
                          helperMaxLines: 2,
                          helperStyle: TextStyle(
                            color: t.secondary,
                            fontSize: 12,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          filled: false,
                          contentPadding: const EdgeInsets.only(top: 8),
                        ),
                        validator: (value) => value?.trim().isNotEmpty == true
                            ? null
                            : context.tr('닉네임을 입력해주세요.'),
                      ),
                    ),
                    if (_api.session.isSignedIn) ...[
                      const SizedBox(height: 16),
                      Container(
                        height: 60,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: card,
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: Color(0xFFFEE500),
                                shape: BoxShape.circle,
                              ),
                              child: const RunlineIcon(
                                RunlineIcons.kakaoBubble,
                                size: 18,
                                fill: true,
                                color: Color(0xD9000000),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                context.tr('카카오 계정'),
                                style: TextStyle(
                                  color: t.label,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              context.tr('연결됨'),
                              style: TextStyle(
                                color: t.tint,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    // TODO(profile): 한 줄 소개 (시안 프로필 편집, API 없음)
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _busy ? null : () => _save(),
                      style: FilledButton.styleFrom(
                        backgroundColor: t.accent,
                        foregroundColor: t.ink,
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: Text(context.tr('프로필 저장')),
                    ),
                    if (_busy)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: LinearProgressIndicator(),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}
