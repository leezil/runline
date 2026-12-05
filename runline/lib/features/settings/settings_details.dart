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
          title: '도전 과제',
          children: [
            const SizedBox(height: 80),
            Center(
              child: snapshot.hasError
                  ? Text(
                      '러닝 기록을 불러오지 못했어요.',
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
        title: '도전 과제',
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
                      '지금까지 모은 배지',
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
            ('진행 중', list.where((c) => !c.done).toList()),
            ('완료', list.where((c) => c.done).toList()),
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
              '이 폰에 저장된 러닝 기록으로 계산해요.',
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
            c.title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: t.label,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            c.description,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: TextStyle(color: t.secondary, fontSize: 12, height: 1.3),
          ),
          const Spacer(),
          Text(
            c.done ? '달성!' : '${_amount(c.value)} / ${_amount(c.goal)}',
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
    return _DetailScaffold(
      title: '테마',
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, (key, label, colors)) in const [
              ('system', '기기 설정', [Color(0xFFFFFFFF), Color(0xFF000000)]),
              ('light', '라이트', [Color(0xFFFFFFFF)]),
              ('dark', '다크', [Color(0xFF000000)]),
            ].indexed) ...[
              if (i > 0) const SizedBox(width: 12),
              Expanded(
                child: _ThemeOption(
                  key: ValueKey('theme-$key'),
                  label: label,
                  backgrounds: colors,
                  selected: key == 'light',
                  onTap: key == 'light' ? () {} : () => showComingSoon(context),
                ),
              ),
            ],
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
          child: Text(
            '지금은 라이트 테마만 쓸 수 있어요. 다크 모드와 기기 설정 따라가기는 준비 중이에요.',
            style: TextStyle(color: t.secondary, fontSize: 13, height: 1.4),
          ),
        ),
      ],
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

/// 언어. 앱 문구가 한국어뿐이라 한국어만 고를 수 있다.
// TODO(settings): 다국어 문구(l10n) 추가 후 언어 바꾸기
class LanguageSettingsScreen extends StatelessWidget {
  const LanguageSettingsScreen({super.key});

  static const languages = [
    ('ko', '한국어', 'Korean'),
    ('en', 'English', '영어'),
    ('ja', '日本語', '일본어'),
    ('zh', '简体中文', '중국어(간체)'),
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return _DetailScaffold(
      title: '언어',
      children: [
        for (final (code, name, sub) in languages)
          _DetailChoice(
            key: ValueKey('language-$code'),
            label: name,
            sub: sub,
            selected: code == 'ko',
            onTap: code == 'ko' ? () {} : () => showComingSoon(context),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Text(
            '다른 언어는 준비 중이에요. 지도 속 지명은 휴대폰의 지역 설정을 따라요.',
            style: TextStyle(color: t.secondary, fontSize: 13, height: 1.4),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────── 알림 ───────────────────────────

/// 알림. 켜기/끄기 값은 폰에 저장하고, 실제 알림 보내기는 준비 중이다.
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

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

  Future<void> _update(NotificationSettings value) async {
    setState(() => _value = value);
    try {
      await NotificationSettingsStore.save(value);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('알림 설정을 저장하지 못했어요.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final n = _value;
    if (n == null) {
      return const _DetailScaffold(
        title: '알림',
        children: [
          SizedBox(height: 80),
          Center(child: CircularProgressIndicator()),
        ],
      );
    }
    ValueChanged<bool>? when(ValueChanged<bool> change) =>
        n.all ? change : null;
    return _DetailScaffold(
      title: '알림',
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
                      '알림 받기',
                      style: TextStyle(
                        color: n.all ? t.ink : t.label,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      n.all ? '필요한 알림만 골라서 받아요' : '모든 알림이 꺼져 있어요',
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
                label: '알림 받기',
                onAccent: n.all,
                value: n.all,
                onChanged: (v) => _update(n.copyWith(all: v)),
              ),
            ],
          ),
        ),
        _DetailCard(
          title: '러닝',
          children: [
            _DetailItem(
              icon: RunlineIcons.runner,
              label: '러닝 리마인더',
              sub: '정한 시간에 달리러 가자고 알려줘요',
              enabled: n.all,
              trailing: _DetailToggle(
                key: const Key('notification-remind'),
                label: '러닝 리마인더',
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
                            child: Text(time),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            _DetailItem(
              icon: RunlineIcons.calendar,
              label: '주간 리포트',
              sub: '매주 월요일 지난주 기록 요약',
              enabled: n.all,
              trailing: _DetailToggle(
                key: const Key('notification-report'),
                label: '주간 리포트',
                value: n.report,
                onChanged: when((v) => _update(n.copyWith(report: v))),
              ),
            ),
          ],
        ),
        _DetailCard(
          title: '커뮤니티',
          note: '설정은 이 폰에 저장돼요. 실제 알림 보내기는 준비 중이에요. 휴대폰 설정에서 RUNLINE 알림이 꺼져 있으면 여기서 켜도 알림이 오지 않아요.',
          children: [
            _DetailItem(
              icon: RunlineIcons.megaphone,
              label: '클럽 공지 · 일정',
              enabled: n.all,
              trailing: _DetailToggle(
                key: const Key('notification-club'),
                label: '클럽 공지 · 일정',
                value: n.club,
                onChanged: when((v) => _update(n.copyWith(club: v))),
              ),
            ),
            _DetailItem(
              icon: RunlineIcons.heart,
              label: '좋아요 · 댓글',
              enabled: n.all,
              trailing: _DetailToggle(
                key: const Key('notification-social'),
                label: '좋아요 · 댓글',
                value: n.social,
                onChanged: when((v) => _update(n.copyWith(social: v))),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ─────────────────────────── 개인정보 관리 ───────────────────────────

/// 개인정보 관리. 위치 권한 확인·설정 열기와 로그아웃은 동작하고,
/// 서버가 필요한 공개 범위·위치 가리기·동의 내역·내보내기·계정 삭제는 준비 중이다.
// TODO(settings): 기록 공개 범위·집 주변 숨기기·정보 제공 동의 내역·GPX 내보내기·
// 회원 탈퇴 API. 이용약관·개인정보 처리방침 본문(또는 주소)
class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({
    super.key,
    required this.api,
    this.checkPermission,
    this.openAppSettings,
  });

  final RunlineApi api;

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
        const SnackBar(content: Text('휴대폰 설정을 열지 못했어요. 설정 앱에서 직접 바꿔주세요.')),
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
          const SnackBar(content: Text('로그아웃하지 못했습니다. 연결을 확인하고 다시 시도해주세요.')),
        );
      }
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  String get _permissionLabel => _permissionFailed
      ? '확인할 수 없음'
      : switch (_permission) {
          null => '확인 중',
          LocationPermission.always => '항상 허용',
          LocationPermission.whileInUse => '앱 사용 중',
          LocationPermission.denied ||
          LocationPermission.deniedForever => '허용 안 함',
          LocationPermission.unableToDetermine => '확인할 수 없음',
        };

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final signedIn = widget.api.session.isSignedIn;
    return _DetailScaffold(
      title: '개인정보 관리',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Text(
            '내 기록 공개 범위',
            style: TextStyle(
              color: t.label,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Row(
          children: [
            for (final (i, (key, label, icon)) in const [
              ('all', '전체 공개', RunlineIcons.feed),
              ('followers', '팔로워만', RunlineIcons.person),
              ('me', '나만 보기', RunlineIcons.lock),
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
            '기록 공개 범위 설정은 준비 중이에요.',
            style: TextStyle(color: t.secondary, fontSize: 13),
          ),
        ),
        _DetailCard(
          title: '위치 보호',
          note: '위치 권한은 휴대폰 설정에서 바꿀 수 있어요.',
          children: [
            _DetailItem(
              icon: RunlineIcons.pin,
              label: '집 주변 지점 숨기기',
              sub: '공유한 지도에서 출발·도착 200m를 가려요 · 준비 중',
              onTap: () => showComingSoon(context),
            ),
            _DetailItem(
              key: const Key('privacy-location-permission'),
              icon: RunlineIcons.location,
              label: '위치 접근 권한',
              value: _permissionLabel,
              onTap: _openSettings,
            ),
          ],
        ),
        _DetailCard(
          title: '내 데이터',
          children: [
            _DetailItem(
              icon: RunlineIcons.list,
              label: '이용약관 · 개인정보 처리방침',
              onTap: () => showComingSoon(context),
            ),
            _DetailItem(
              icon: RunlineIcons.check,
              label: '정보 제공 동의 내역',
              onTap: () => showComingSoon(context),
            ),
            _DetailItem(
              icon: RunlineIcons.share,
              label: '기록 내보내기',
              sub: 'GPX 파일로 저장해요',
              onTap: () => showComingSoon(context),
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
                    _signingOut ? '로그아웃 중...' : '로그아웃',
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
            child: const Text('계정 삭제'),
          ),
        ],
      ],
    );
  }
}
