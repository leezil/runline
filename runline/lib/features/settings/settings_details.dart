part of 'settings_screen.dart';

// 설정 상세 화면 (시안 23 · 프로토타입 Settings의 하위 페이지).
// 서버 없이 되는 것만 동작하고, 서버가 필요한 것은 "준비 중이에요"로 둔다.

/// 상세 화면 공통 틀: 둥근 뒤로 버튼 헤더 + 회색 바탕 + 가운데 최대 폭.
class _DetailScaffold extends StatelessWidget {
  const _DetailScaffold({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Scaffold(
      backgroundColor: t.grouped,
      appBar: clubAppBar(context, title),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppLayout.maxContentWidth,
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
            children: children,
          ),
        ),
      ),
    );
  }
}

/// 제목 + 흰 카드 묶음 (시안 Card).
class _DetailCard extends StatelessWidget {
  const _DetailCard({this.title, this.note, required this.children});

  final String? title;
  final String? note;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title case final title?)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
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
                for (final (index, child) in children.indexed) ...[
                  if (index > 0)
                    Padding(
                      padding: const EdgeInsets.only(left: 68),
                      child: Divider(
                        height: .5,
                        thickness: .5,
                        color: t.separator,
                      ),
                    ),
                  child,
                ],
              ],
            ),
          ),
          if (note case final note?)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
              child: Text(
                note,
                style: TextStyle(color: t.secondary, fontSize: 13, height: 1.4),
              ),
            ),
        ],
      ),
    );
  }
}

/// 카드 안의 한 줄 (시안 Item): 동그란 아이콘, 제목·설명, 값, 오른쪽 요소.
class _DetailItem extends StatelessWidget {
  const _DetailItem({
    super.key,
    required this.icon,
    required this.label,
    this.sub,
    this.value,
    this.trailing,
    this.onTap,
    this.enabled = true,
  });

  final String icon;
  final String label;
  final String? sub;
  final String? value;

  /// 없으면 [onTap]이 있을 때 › 표시.
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Opacity(
      opacity: enabled ? 1 : .4,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                    strokeWidth: 1.8,
                    color: t.tint,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          color: t.label,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (sub case final sub?)
                        Text(
                          sub,
                          style: TextStyle(color: t.secondary, fontSize: 13),
                        ),
                    ],
                  ),
                ),
                if (value case final value?) ...[
                  const SizedBox(width: 8),
                  Text(
                    value,
                    style: TextStyle(
                      color: t.secondary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                if (trailing case final trailing?) ...[
                  const SizedBox(width: 8),
                  trailing,
                ] else if (onTap != null) ...[
                  const SizedBox(width: 6),
                  RunlineIcon(
                    RunlineIcons.chevronRight,
                    size: 16,
                    strokeWidth: 2.2,
                    color: t.tertiary,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 핑크 켜기/끄기 스위치 (시안 Toggle).
class _DetailToggle extends StatelessWidget {
  const _DetailToggle({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.onAccent = false,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  /// 핑크 카드 위에 놓일 때는 켜진 색을 반대로(진한 트랙, 핑크 손잡이) 쓴다.
  final bool onAccent;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      label: label,
      child: Switch(
        value: value,
        onChanged: onChanged,
        activeTrackColor: onAccent ? t.ink : t.accent,
        activeThumbColor: onAccent ? t.accent : t.ink,
        inactiveTrackColor: t.fill,
        inactiveThumbColor: Colors.white,
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    );
  }
}

/// 하나만 고르는 줄 (시안 Choice).
class _DetailChoice extends StatelessWidget {
  const _DetailChoice({
    super.key,
    required this.label,
    this.sub,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String? sub;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: Material(
          color: selected ? t.soft : t.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: selected
                ? BorderSide(color: t.tint, width: 2)
                : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              color: t.label,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (sub case final sub?)
                            Text(
                              sub,
                              style: TextStyle(
                                color: t.secondary,
                                fontSize: 13,
                              ),
                            ),
                        ],
                      ),
                    ),
                    _CheckDot(selected: selected),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckDot extends StatelessWidget {
  const _CheckDot({required this.selected, this.size = 24});

  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? t.accent : null,
        border: selected ? null : Border.all(color: t.tertiary, width: 1.5),
      ),
      child: selected
          ? RunlineIcon(
              RunlineIcons.check,
              size: size * .58,
              strokeWidth: 3,
              color: t.ink,
            )
          : null,
    );
  }
}

/// 동그란 진행 링 (시안 Ring).
class _ProgressRing extends StatelessWidget {
  const _ProgressRing({
    required this.value,
    required this.done,
    this.size = 64,
    this.stroke = 6,
    this.child,
  });

  final double value;
  final bool done;
  final double size;
  final double stroke;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.square(
            dimension: size,
            child: CircularProgressIndicator(
              value: value.clamp(0, 1),
              strokeWidth: stroke,
              strokeCap: StrokeCap.round,
              backgroundColor: t.fill,
              color: done ? t.accent : t.tint,
            ),
          ),
          ?child,
        ],
      ),
    );
  }
}

// ─────────────────────────── 도전 과제 ───────────────────────────

/// 도전 과제. 폰에 저장된 완료 러닝 기록으로만 계산한다.
class SettingsChallengesScreen extends StatelessWidget {
  const SettingsChallengesScreen({super.key, required this.challenges});

  final Future<List<Challenge>> challenges;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Challenge>>(
    future: challenges,
    builder: (context, snapshot) {
      final t = context.tokens;
      final list = snapshot.data;
      if (list == null) {
        return _DetailScaffold(
          title: context.tr('도전 과제'),
          children: [
            const SizedBox(height: 80),
            Center(
              child: snapshot.hasError
                  ? Text(
                      context.tr('러닝 기록을 불러오지 못했어요.'),
                      style: TextStyle(color: t.secondary, fontSize: 15),
                    )
                  : const CircularProgressIndicator(),
            ),
          ],
        );
      }
      final done = list.where((c) => c.done).length;
      final ratio = list.isEmpty ? 0.0 : done / list.length;
      return _DetailScaffold(
        title: context.tr('도전 과제'),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: t.card,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                _ProgressRing(
                  value: ratio,
                  done: true,
                  size: 72,
                  stroke: 7,
                  child: Text(
                    '${(ratio * 100).round()}%',
                    style: TextStyle(
                      color: t.label,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('지금까지 모은 배지'),
                      style: TextStyle(color: t.secondary, fontSize: 13),
                    ),
                    Text.rich(
                      TextSpan(
                        text: '$done',
                        children: [
                          TextSpan(
                            text: ' / ${list.length}',
                            style: TextStyle(color: t.secondary, fontSize: 17),
                          ),
                        ],
                      ),
                      key: const Key('challenge-summary'),
                      style: TextStyle(
                        color: t.label,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          for (final (title, group) in [
            (context.tr('진행 중'), list.where((c) => !c.done).toList()),
            (context.tr('완료'), list.where((c) => c.done).toList()),
          ])
            if (group.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
                child: Text.rich(
                  TextSpan(
                    text: '$title ',
                    children: [
                      TextSpan(
                        text: '${group.length}',
                        style: TextStyle(color: t.secondary),
                      ),
                    ],
                  ),
                  style: TextStyle(
                    color: t.label,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                // 좁은 폰에서도 넘치지 않게 카드 높이를 고정한다.
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 188,
                ),
                children: [for (final c in group) _ChallengeCard(c)],
              ),
            ],
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 0),
            child: Text(
              context.tr('이 폰에 저장된 러닝 기록으로 계산해요.'),
              style: TextStyle(color: t.secondary, fontSize: 13),
            ),
          ),
        ],
      );
    },
  );
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard(this.challenge);

  final Challenge challenge;

  String _amount(double value) => challenge.unit == 'km'
      ? '${value.toStringAsFixed(1)}km'
      : value.toStringAsFixed(0);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = challenge;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          _ProgressRing(
            value: c.ratio,
            done: c.done,
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.done ? t.accent : t.soft,
                shape: BoxShape.circle,
              ),
              child: RunlineIcon(
                RunlineIcons.star,
                size: 22,
                strokeWidth: 1.8,
                color: c.done ? t.ink : t.tint,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            context.tr(c.title),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: t.label,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            context.tr(c.description),
            textAlign: TextAlign.center,
            maxLines: 2,
            style: TextStyle(color: t.secondary, fontSize: 12, height: 1.3),
          ),
          const Spacer(),
          Text(
            c.done
                ? context.tr('달성!')
                : '${_amount(c.value)} / ${_amount(c.goal)}',
            style: TextStyle(
              color: c.done ? t.tint : t.label,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────── 테마 ───────────────────────────

/// 테마. 지금 앱은 라이트만 있어 라이트가 선택된 상태로 둔다.
// TODO(settings): 다크 모드 (RunlineTokens.dark를 MaterialApp.darkTheme에 연결),
// 기기 설정 따라가기
class ThemeSettingsScreen extends StatelessWidget {
  const ThemeSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ValueListenableBuilder<AppThemeChoice>(
      valueListenable: AppPreferences.theme,
      builder: (context, current, _) => _DetailScaffold(
        title: context.tr('테마'),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, (value, label, colors)) in [
                (
                  AppThemeChoice.system,
                  context.tr('기기 설정'),
                  [Color(0xFFFFFFFF), Color(0xFF000000)],
                ),
                (AppThemeChoice.light, context.tr('라이트'), [Color(0xFFFFFFFF)]),
                (AppThemeChoice.dark, context.tr('다크'), [Color(0xFF000000)]),
              ].indexed) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(
                  child: _ThemeOption(
                    key: ValueKey('theme-${value.name}'),
                    label: label,
                    backgrounds: colors,
                    selected: current == value,
                    onTap: () => AppPreferences.setTheme(value),
                  ),
                ),
              ],
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
            child: Text(
              context.tr(
                '기기 설정을 고르면 휴대폰의 라이트·다크 모드를 따라가요. 지도는 테마와 관계없이 그대로예요.',
              ),
              style: TextStyle(color: t.secondary, fontSize: 13, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    super.key,
    required this.label,
    required this.backgrounds,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final List<Color> backgrounds;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: t.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: selected
              ? BorderSide(color: t.tint, width: 2)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: 3 / 4,
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: t.separator),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final bg in backgrounds)
                          Expanded(child: _ThemePreview(background: bg)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  style: TextStyle(
                    color: t.label,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                _CheckDot(selected: selected, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemePreview extends StatelessWidget {
  const _ThemePreview({required this.background});

  final Color background;

  @override
  Widget build(BuildContext context) {
    final light = background == const Color(0xFFFFFFFF);
    return ColoredBox(
      color: background,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FractionallySizedBox(
              widthFactor: .75,
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  color: light
                      ? const Color(0xFFE5E5EA)
                      : const Color(0xFF3A3A3C),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              height: 24,
              decoration: BoxDecoration(
                color: light
                    ? const Color(0xFFF2F2F7)
                    : const Color(0xFF1C1C1E),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const Spacer(),
            Center(
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: context.tokens.accent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────── 언어 ───────────────────────────

/// 언어. 기기 설정 따르기 · 한국어 · English. 고른 값은 폰에 저장한다.
class LanguageSettingsScreen extends StatelessWidget {
  const LanguageSettingsScreen({super.key});

  static const languages = [
    (AppLanguage.system, '기기 설정 따르기', '휴대폰 언어가 한국어면 한국어, 아니면 영어'),
    (AppLanguage.ko, '한국어', 'Korean'),
    (AppLanguage.en, 'English', '영어'),
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ValueListenableBuilder<AppLanguage>(
      valueListenable: AppPreferences.language,
      builder: (context, current, _) => _DetailScaffold(
        title: context.tr('언어'),
        children: [
          for (final (value, name, sub) in languages)
            _DetailChoice(
              key: ValueKey('language-${value.name}'),
              label: context.tr(name),
              sub: context.tr(sub),
              selected: current == value,
              onTap: () async {
                await AppPreferences.setLanguage(value);
                // 예약된 폰 알림 문구도 새 언어로 맞춘다.
                unawaited(LocalRunningReminders.instance.restore());
              },
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              context.tr('서버에서 받은 글(코스 이름·피드·클럽 글)과 지도 속 지명은 바뀌지 않아요.'),
              style: TextStyle(color: t.secondary, fontSize: 13, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────── 알림 ───────────────────────────

/// 알림. 값은 폰에 저장하고, 러닝 리마인더·주간 리포트는 폰 알림으로 예약한다.
/// 클럽·좋아요 알림은 서버 푸시가 필요해 준비 중이다.
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key, this.reminders});

  /// 폰 알림 예약. 없으면 [LocalRunningReminders.instance]. 테스트에서 바꿔 끼운다.
  final RunningReminders? reminders;

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  NotificationSettings? _value;

  @override
  void initState() {
    super.initState();
    NotificationSettingsStore.load().then((value) {
      if (mounted) setState(() => _value = value);
    });
  }

  RunningReminders get _reminders =>
      widget.reminders ?? LocalRunningReminders.instance;

  /// 폰 알림이 하나라도 켜지는지 (전체 + 리마인더 또는 주간 리포트).
  static bool _sends(NotificationSettings n) => n.all && (n.remind || n.report);

  Future<void> _update(NotificationSettings value) async {
    final before = _value;
    setState(() => _value = value);
    try {
      await NotificationSettingsStore.save(value);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('알림 설정을 저장하지 못했어요.'))),
        );
      }
      return;
    }
    final reminders = _reminders;
    if (reminders.supported &&
        _sends(value) &&
        (before == null || !_sends(before)) &&
        !await reminders.requestPermission() &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('휴대폰 설정에서 RUNLINE 알림을 허용해 주세요.'))),
      );
    }
    await reminders.apply(value);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final n = _value;
    if (n == null) {
      return _DetailScaffold(
        title: context.tr('알림'),
        children: [
          SizedBox(height: 80),
          Center(child: CircularProgressIndicator()),
        ],
      );
    }
    ValueChanged<bool>? when(ValueChanged<bool> change) =>
        n.all ? change : null;
    return _DetailScaffold(
      title: context.tr('알림'),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: n.all ? t.accent : t.card,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              RunlineIcon(
                RunlineIcons.flag,
                size: 28,
                strokeWidth: 1.8,
                color: n.all ? t.ink : t.label,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('알림 받기'),
                      style: TextStyle(
                        color: n.all ? t.ink : t.label,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      n.all
                          ? context.tr('필요한 알림만 골라서 받아요')
                          : context.tr('모든 알림이 꺼져 있어요'),
                      style: TextStyle(
                        color: (n.all ? t.ink : t.label).withValues(alpha: .75),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              _DetailToggle(
                key: const Key('notification-all'),
                label: context.tr('알림 받기'),
                onAccent: n.all,
                value: n.all,
                onChanged: (v) => _update(n.copyWith(all: v)),
              ),
            ],
          ),
        ),
        _DetailCard(
          title: context.tr('러닝'),
          children: [
            _DetailItem(
              icon: RunlineIcons.runner,
              label: context.tr('러닝 리마인더'),
              sub: context.tr('정한 시간에 달리러 가자고 알려줘요'),
              enabled: n.all,
              trailing: _DetailToggle(
                key: const Key('notification-remind'),
                label: context.tr('러닝 리마인더'),
                value: n.remind,
                onChanged: when((v) => _update(n.copyWith(remind: v))),
              ),
            ),
            if (n.all && n.remind)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    for (final time in NotificationSettings.remindTimes)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Semantics(
                          selected: n.remindTime == time,
                          child: TextButton(
                            key: ValueKey('remind-$time'),
                            onPressed: () =>
                                _update(n.copyWith(remindTime: time)),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(0, 36),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              backgroundColor: n.remindTime == time
                                  ? t.strong
                                  : t.fill,
                              foregroundColor: n.remindTime == time
                                  ? t.onStrong
                                  : t.label,
                              shape: const StadiumBorder(),
                              textStyle: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            child: Text(context.tr(time)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            _DetailItem(
              icon: RunlineIcons.calendar,
              label: context.tr('주간 리포트'),
              sub: context.tr('매주 월요일 지난주 기록 요약'),
              enabled: n.all,
              trailing: _DetailToggle(
                key: const Key('notification-report'),
                label: context.tr('주간 리포트'),
                value: n.report,
                onChanged: when((v) => _update(n.copyWith(report: v))),
              ),
            ),
          ],
        ),
        _DetailCard(
          title: context.tr('커뮤니티'),
          note: _reminders.supported
              ? context.tr(
                  '러닝 리마인더와 주간 리포트는 이 폰에서 알림으로 보내요. 휴대폰 설정에서 RUNLINE 알림이 꺼져 있으면 오지 않아요. 클럽·좋아요 알림은 준비 중이에요.',
                )
              : context.tr(
                  '이 기기에서는 폰 알림을 보낼 수 없어요. 설정만 저장돼요. 클럽·좋아요 알림은 준비 중이에요.',
                ),
          children: [
            _DetailItem(
              key: const Key('notification-club'),
              icon: RunlineIcons.megaphone,
              label: context.tr('클럽 공지 · 일정'),
              value: context.tr('준비 중'),
              onTap: () => showComingSoon(context),
            ),
            _DetailItem(
              key: const Key('notification-social'),
              icon: RunlineIcons.heart,
              label: context.tr('좋아요 · 댓글'),
              value: context.tr('준비 중'),
              onTap: () => showComingSoon(context),
            ),
          ],
        ),
      ],
    );
  }
}

// ─────────────────────────── 개인정보 관리 ───────────────────────────

/// 개인정보 관리. 위치 권한 확인·설정 열기, GPX 내보내기, 로그아웃은 동작하고,
/// 서버가 필요한 공개 범위·위치 가리기·동의 내역·계정 삭제는 준비 중이다.
// TODO(settings): 기록 공개 범위·집 주변 숨기기·정보 제공 동의 내역·
// 회원 탈퇴 API. 이용약관·개인정보 처리방침 본문(또는 주소)
class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({
    super.key,
    required this.api,
    this.checkPermission,
    this.openAppSettings,
    this.shareGpx,
  });

  final RunlineApi api;

  /// GPX 공유. 없으면 휴대폰 공유 시트. 테스트에서 바꿔 끼운다.
  final GpxSharer? shareGpx;

  /// 위치 권한 확인. 없으면 기기(geolocator)에서 읽는다. 테스트에서 바꿔 끼운다.
  final Future<LocationPermission> Function()? checkPermission;

  /// 휴대폰 앱 설정 열기. 없으면 geolocator로 연다.
  final Future<bool> Function()? openAppSettings;

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen>
    with WidgetsBindingObserver {
  LocationPermission? _permission;
  bool _permissionFailed = false;
  bool _signingOut = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// 휴대폰 설정에서 돌아오면 권한을 다시 읽는다.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadPermission();
  }

  Future<void> _loadPermission() async {
    try {
      final permission =
          await (widget.checkPermission ?? Geolocator.checkPermission)();
      if (mounted) {
        setState(() {
          _permission = permission;
          _permissionFailed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _permissionFailed = true);
    }
  }

  Future<void> _openSettings() async {
    var opened = false;
    try {
      opened = await (widget.openAppSettings ?? Geolocator.openAppSettings)();
    } catch (_) {
      opened = false;
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('휴대폰 설정을 열지 못했어요. 설정 앱에서 직접 바꿔주세요.')),
        ),
      );
    }
  }

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    try {
      await widget.api.session.signOut();
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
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

  String get _permissionLabel => _permissionFailed
      ? context.tr('확인할 수 없음')
      : switch (_permission) {
          null => context.tr('확인 중'),
          LocationPermission.always => context.tr('항상 허용'),
          LocationPermission.whileInUse => context.tr('앱 사용 중'),
          LocationPermission.denied ||
          LocationPermission.deniedForever => context.tr('허용 안 함'),
          LocationPermission.unableToDetermine => context.tr('확인할 수 없음'),
        };

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final signedIn = widget.api.session.isSignedIn;
    return _DetailScaffold(
      title: context.tr('개인정보 관리'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Text(
            context.tr('내 기록 공개 범위'),
            style: TextStyle(
              color: t.label,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Row(
          children: [
            for (final (i, (key, label, icon)) in [
              ('all', context.tr('전체 공개'), RunlineIcons.feed),
              ('followers', context.tr('팔로워만'), RunlineIcons.person),
              ('me', context.tr('나만 보기'), RunlineIcons.lock),
            ].indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: Material(
                  key: ValueKey('privacy-scope-$key'),
                  color: t.card,
                  borderRadius: BorderRadius.circular(18),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => showComingSoon(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Column(
                        children: [
                          RunlineIcon(
                            icon,
                            size: 22,
                            strokeWidth: 1.8,
                            color: t.tint,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            label,
                            style: TextStyle(
                              color: t.label,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Text(
            context.tr('기록 공개 범위 설정은 준비 중이에요.'),
            style: TextStyle(color: t.secondary, fontSize: 13),
          ),
        ),
        _DetailCard(
          title: context.tr('위치 보호'),
          note: context.tr('위치 권한은 휴대폰 설정에서 바꿀 수 있어요.'),
          children: [
            _DetailItem(
              icon: RunlineIcons.pin,
              label: context.tr('집 주변 지점 숨기기'),
              sub: context.tr('공유한 지도에서 출발·도착 200m를 가려요 · 준비 중'),
              onTap: () => showComingSoon(context),
            ),
            _DetailItem(
              key: const Key('privacy-location-permission'),
              icon: RunlineIcons.location,
              label: context.tr('위치 접근 권한'),
              value: _permissionLabel,
              onTap: _openSettings,
            ),
          ],
        ),
        _DetailCard(
          title: context.tr('내 데이터'),
          children: [
            _DetailItem(
              icon: RunlineIcons.list,
              label: context.tr('이용약관 · 개인정보 처리방침'),
              onTap: () => showComingSoon(context),
            ),
            _DetailItem(
              icon: RunlineIcons.check,
              label: context.tr('정보 제공 동의 내역'),
              onTap: () => showComingSoon(context),
            ),
            _DetailItem(
              key: const Key('privacy-export-gpx'),
              icon: RunlineIcons.share,
              label: context.tr('기록 내보내기'),
              sub: context.tr('GPX 파일로 저장해요'),
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => GpxExportScreen(
                    records: RunningHistory.open().then(
                      (repository) => repository.list(finished: true),
                    ),
                    share: widget.shareGpx,
                  ),
                ),
              ),
            ),
          ],
        ),
        if (signedIn) ...[
          const SizedBox(height: 24),
          Material(
            color: t.card,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: const Key('privacy-sign-out'),
              onTap: _signingOut ? null : _signOut,
              child: SizedBox(
                height: 52,
                child: Center(
                  child: Text(
                    _signingOut ? context.tr('로그아웃 중...') : context.tr('로그아웃'),
                    style: TextStyle(
                      color: t.label,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            key: const Key('privacy-delete-account'),
            onPressed: () => showComingSoon(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: t.red,
              side: BorderSide(color: t.red, width: 1.5),
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: Text(context.tr('계정 삭제')),
          ),
        ],
      ],
    );
  }
}

// ─────────────────────────── GPX 내보내기 ───────────────────────────

/// 기록 고르기 → GPX 파일로 만들어 휴대폰 공유 시트로 내보내기.
/// GPS 좌표가 저장된 완료 기록만 보여준다.
class GpxExportScreen extends StatefulWidget {
  const GpxExportScreen({super.key, required this.records, this.share});

  final Future<List<RunningRecord>> records;

  /// 없으면 [shareGpxFiles] (휴대폰 공유 시트).
  final GpxSharer? share;

  @override
  State<GpxExportScreen> createState() => _GpxExportScreenState();
}

class _GpxExportScreenState extends State<GpxExportScreen> {
  late final Future<List<RunningRecord>> _records = widget.records.then(
    (all) => all.where((r) => r.isFinished && r.points.isNotEmpty).toList(),
  );
  final _picked = <String>{};
  bool _sharing = false;

  Future<void> _export(List<RunningRecord> records) async {
    final picked = records.where((r) => _picked.contains(r.id));
    setState(() => _sharing = true);
    var ok = false;
    try {
      ok = await (widget.share ?? shareGpxFiles)(gpxFilesFor(picked));
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    setState(() => _sharing = false);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('파일을 내보내지 못했어요. 다시 시도해 주세요.'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return FutureBuilder<List<RunningRecord>>(
      future: _records,
      builder: (context, state) {
        if (state.hasError) {
          return _DetailScaffold(
            title: context.tr('기록 내보내기'),
            children: [
              const SizedBox(height: 80),
              Center(
                child: Text(
                  context.tr('기록을 불러오지 못했어요.'),
                  style: TextStyle(color: t.secondary, fontSize: 15),
                ),
              ),
            ],
          );
        }
        final records = state.data;
        if (records == null) {
          return _DetailScaffold(
            title: context.tr('기록 내보내기'),
            children: [
              SizedBox(height: 80),
              Center(child: CircularProgressIndicator()),
            ],
          );
        }
        if (records.isEmpty) {
          return _DetailScaffold(
            title: context.tr('기록 내보내기'),
            children: [
              const SizedBox(height: 64),
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: t.soft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Center(
                    child: RunlineIcon(
                      RunlineIcons.map,
                      size: 30,
                      color: t.tint,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                context.tr('내보낼 이동 기록이 없어요'),
                key: const Key('gpx-empty'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: t.label,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                context.tr('GPS 좌표가 저장된 러닝을 마치면 여기서 고를 수 있어요.'),
                textAlign: TextAlign.center,
                style: TextStyle(color: t.secondary, fontSize: 14),
              ),
            ],
          );
        }
        final all = _picked.length == records.length;
        return _DetailScaffold(
          title: context.tr('기록 내보내기'),
          children: [
            _DetailCard(
              title: context.tr('내보낼 기록 고르기'),
              note: context.tr('GPX 파일은 다른 운동 앱이나 지도 앱에서 열 수 있어요.'),
              children: [
                _DetailItem(
                  key: const Key('gpx-select-all'),
                  icon: RunlineIcons.check,
                  label: context.tr('모두 선택'),
                  value: context.tr('{n}개', {'n': records.length}),
                  trailing: _CheckDot(selected: all),
                  onTap: () => setState(() {
                    all
                        ? _picked.clear()
                        : _picked.addAll(records.map((r) => r.id));
                  }),
                ),
                for (final record in records)
                  Semantics(
                    selected: _picked.contains(record.id),
                    child: _DetailItem(
                      key: ValueKey('gpx-record-${record.id}'),
                      icon: record.route == null
                          ? RunlineIcons.runner
                          : RunlineIcons.pencil,
                      label: record.route?.name ?? context.tr('자유 러닝'),
                      sub: _gpxRecordSub(context, record),
                      trailing: _CheckDot(
                        selected: _picked.contains(record.id),
                      ),
                      onTap: () => setState(() {
                        _picked.remove(record.id) || _picked.add(record.id);
                      }),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('gpx-export'),
              onPressed: _picked.isEmpty || _sharing
                  ? null
                  : () => _export(records),
              child: Text(
                _sharing
                    ? context.tr('파일 만드는 중...')
                    : _picked.isEmpty
                    ? context.tr('기록을 골라주세요')
                    : context.tr('{n}개 기록 GPX로 내보내기', {'n': _picked.length}),
              ),
            ),
          ],
        );
      },
    );
  }
}

String _gpxRecordSub(BuildContext context, RunningRecord record) {
  final d = record.startedAt.toLocal();
  final km = (record.distanceMeters / 1000).toStringAsFixed(2);
  return context.tr('{y}.{m}.{d} · {km} km', {
    'y': d.year,
    'm': d.month,
    'd': d.day,
    'km': km,
  });
}
