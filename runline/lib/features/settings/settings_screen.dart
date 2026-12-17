import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../app/app_preferences.dart';
import '../../app/app_spacing.dart';
import '../../app/app_strings.dart';
import '../../shared/media/runline_api.dart';
import '../../app/runline_tokens.dart';
import '../../shared/widgets/coming_soon.dart';
import '../../shared/widgets/runline_icon.dart';
import '../club/club_settings_screen.dart';
import '../club/club_ui.dart';
import '../feed/widgets/feed_avatar.dart';
import '../running/history/running_history_repository.dart';
import '../running/history/running_record.dart';
import 'gpx_export.dart';
import 'local_notifications.dart';
import 'settings_data.dart';

part 'settings_details.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.api});

  final RunlineApi? api;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  RunlineApi get _api => widget.api ?? RunlineApi.instance;
  bool _signingOut = false;
  Map<String, dynamic>? _profile;
  String? _profileError;
  int _generation = 0;

  /// 도전 과제는 폰에 저장된 완료 기록으로 계산한다.
  late Future<List<Challenge>> _challenges;
  NotificationSettings? _notifications;

  @override
  void initState() {
    super.initState();
    _api.session.addListener(_loadProfile);
    _api.profileChanges.addListener(_loadProfile);
    _loadProfile();
    _loadLocal();
  }

  void _loadLocal() {
    _challenges = RunningHistory.open()
        .then((repository) => repository.list(finished: true))
        .then(challengesFrom);
    NotificationSettingsStore.load().then((value) {
      if (mounted) setState(() => _notifications = value);
    });
  }

  Future<void> _openDetail(Widget screen) async {
    await Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: (_) => screen));
    // 알림 값·도전 과제가 바뀌었을 수 있어 다시 읽는다.
    if (mounted) setState(_loadLocal);
  }

  @override
  void didUpdateWidget(SettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.api != widget.api) {
      final oldApi = oldWidget.api ?? RunlineApi.instance;
      oldApi.session.removeListener(_loadProfile);
      oldApi.profileChanges.removeListener(_loadProfile);
      _api.session.addListener(_loadProfile);
      _api.profileChanges.addListener(_loadProfile);
      _loadProfile();
    }
  }

  @override
  void dispose() {
    _api.session.removeListener(_loadProfile);
    _api.profileChanges.removeListener(_loadProfile);
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final generation = ++_generation;
    setState(() {
      _profile = null;
      _profileError = null;
    });
    if (!_api.session.isSignedIn) return;
    try {
      final result = await _api.json('/me');
      if (mounted && generation == _generation) {
        setState(() => _profile = result['profile'] as Map<String, dynamic>);
      }
    } catch (error) {
      if (mounted && generation == _generation) {
        setState(
          () => _profileError = error is RunlineApiException
              ? tr(error.message)
              : context.tr('프로필을 불러오지 못했어요.'),
        );
      }
    }
  }

  Future<void> _editProfile() async {
    if (!_api.session.isSignedIn) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.tr('로그인 후 프로필을 편집해주세요.'))));
      return;
    }
    await openClubPage<bool>(context, _api, ClubProfileEditorScreen(api: _api));
    if (mounted) await _loadProfile();
  }

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    try {
      await _api.session.signOut();
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('로그아웃하지 못했습니다. 연결을 확인하고 다시 시도해주세요.')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  Widget _section(String title, List<Widget> rows) {
    final t = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
          child: Text(
            title,
            style: TextStyle(
              color: t.label,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Material(
          color: t.card,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final (index, row) in rows.indexed) ...[
                if (index > 0)
                  Padding(
                    padding: const EdgeInsets.only(left: 68),
                    child: Divider(
                      height: .5,
                      thickness: .5,
                      color: t.separator,
                    ),
                  ),
                row,
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(
    String label,
    String icon, {
    String? value,
    VoidCallback? onTap,
    Color? color,
    Key? key,
  }) {
    final t = context.tokens;
    return InkWell(
      key: key,
      onTap: onTap ?? () => showComingSoon(context),
      child: SizedBox(
        height: 60,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: t.soft,
                  shape: BoxShape.circle,
                ),
                child: RunlineIcon(
                  icon,
                  size: 20,
                  color: color ?? t.tint,
                  strokeWidth: 1.8,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(color: color ?? t.label, fontSize: 17),
                ),
              ),
              if (value != null)
                Text(value, style: TextStyle(color: t.secondary, fontSize: 15)),
              const SizedBox(width: 6),
              RunlineIcon(
                RunlineIcons.chevronRight,
                size: 16,
                strokeWidth: 2.2,
                color: t.tertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final name = _profile?['nickname'] as String? ?? context.tr('러너');
    return Scaffold(
      backgroundColor: t.grouped,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.maxContentWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                SizedBox(
                  height: 52,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        context.tr('설정'),
                        style: TextStyle(
                          color: t.label,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          onPressed: () => Navigator.of(context).pop(),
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
                          tooltip: context.tr('닫기'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: t.card,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: t.accent, width: 3),
                            ),
                            child: FeedAvatar(
                              name: name,
                              avatarUrl: _profile?['avatarUrl'] as String?,
                              api: _api,
                              radius: 30,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: t.label,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                // 로그인은 카카오만 지원하므로 로그인 상태면 연결됨으로 표시
                                if (_api.session.isSignedIn) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    height: 28,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEE500),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        RunlineIcon(
                                          RunlineIcons.kakaoBubble,
                                          size: 14,
                                          fill: true,
                                          color: Color(0xD9000000),
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          context.tr('카카오 연결됨'),
                                          style: TextStyle(
                                            color: Color(0xD9000000),
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (!_api.session.isSignedIn)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            context.tr('로그인 후 프로필을 편집해주세요.'),
                            style: TextStyle(color: t.secondary, fontSize: 15),
                          ),
                        ),
                      if (_profileError != null)
                        TextButton(
                          onPressed: _loadProfile,
                          child: Text(
                            context.tr('{0} 다시 시도', {'0': _profileError}),
                          ),
                        ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _signingOut ? null : _editProfile,
                        style: FilledButton.styleFrom(
                          backgroundColor: t.accent,
                          foregroundColor: t.ink,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: Text(context.tr('프로필 편집')),
                      ),
                    ],
                  ),
                ),
                // TODO(settings): 그린 루트 수·누적 거리·도전 과제 진행 요약 (시안 23 프로필 카드)
                _section(context.tr('내 활동'), [
                  FutureBuilder<List<Challenge>>(
                    future: _challenges,
                    builder: (context, snapshot) => _row(
                      context.tr('도전 과제'),
                      RunlineIcons.star,
                      key: const Key('settings-challenges'),
                      value: switch (snapshot.data) {
                        final list? =>
                          '${list.where((c) => c.done).length}/${list.length}',
                        null => null,
                      },
                      onTap: () => _openDetail(
                        SettingsChallengesScreen(challenges: _challenges),
                      ),
                    ),
                  ),
                ]),
                _section(context.tr('앱 설정'), [
                  _row(
                    context.tr('테마'),
                    RunlineIcons.moon,
                    value: switch (AppPreferences.theme.value) {
                      AppThemeChoice.system => context.tr('기기 설정'),
                      AppThemeChoice.light => context.tr('라이트'),
                      AppThemeChoice.dark => context.tr('다크'),
                    },
                    onTap: () => _openDetail(const ThemeSettingsScreen()),
                  ),
                  _row(
                    context.tr('언어'),
                    RunlineIcons.feed,
                    value: switch (AppPreferences.language.value) {
                      AppLanguage.system => context.tr('기기 설정'),
                      AppLanguage.ko => context.tr('한국어'),
                      AppLanguage.en => 'English',
                    },
                    onTap: () => _openDetail(const LanguageSettingsScreen()),
                  ),
                  _row(
                    context.tr('알림'),
                    RunlineIcons.flag,
                    key: const Key('settings-notifications'),
                    value: switch (_notifications?.all) {
                      true => context.tr('켜짐'),
                      false => context.tr('꺼짐'),
                      null => null,
                    },
                    onTap: () =>
                        _openDetail(const NotificationSettingsScreen()),
                  ),
                ]),
                _section(context.tr('보안'), [
                  _row(
                    context.tr('개인정보 관리'),
                    RunlineIcons.lock,
                    onTap: () => _openDetail(PrivacySettingsScreen(api: _api)),
                  ),
                ]),
                ListenableBuilder(
                  listenable: _api.session,
                  builder: (context, _) => _api.session.isSignedIn
                      ? Padding(
                          padding: const EdgeInsets.only(top: 24),
                          child: Material(
                            color: t.card,
                            borderRadius: BorderRadius.circular(20),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: _signingOut ? null : _signOut,
                              child: SizedBox(
                                height: 56,
                                child: Center(
                                  child: Text(
                                    _signingOut
                                        ? context.tr('로그아웃 중...')
                                        : context.tr('로그아웃'),
                                    style: TextStyle(
                                      color: t.red,
                                      fontSize: 17,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
