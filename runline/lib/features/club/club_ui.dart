import 'package:flutter/material.dart';

import '../../app/app_spacing.dart';
import '../../app/runline_tokens.dart';
import '../../shared/media/runline_api.dart';
import '../../shared/widgets/runline_icon.dart';
import '../../app/app_strings.dart';

typedef ClubMap = Map<String, dynamic>;

String clubError(Object error) {
  if (error is! RunlineApiException) return tr('요청을 처리하지 못했어요. 다시 시도해주세요.');
  return {
        'ALREADY_IN_CLUB': tr('이미 가입한 클럽이 있어요. 클럽 홈을 새로고침해주세요.'),
        'CLUB_MEMBERSHIP_REQUIRED': tr('현재 클럽원만 이용할 수 있어요.'),
        'OWNER_REQUIRED': tr('클럽장만 이용할 수 있어요.'),
        'OWNER_MUST_TRANSFER_OR_CLOSE': tr('클럽장을 위임한 뒤 탈퇴해주세요.'),
        'ALREADY_PARTICIPATING': tr('이미 참가 중인 러닝이에요.'),
        'RUN_NOT_RECRUITING': tr('모집이 마감됐거나 정원이 찬 러닝이에요.'),
        'RUN_NOT_EDITABLE': tr('러닝이 시작되었거나 취소되어 변경할 수 없어요.'),
        'RUN_NOT_CANCELLABLE': tr('러닝이 시작되어 취소할 수 없어요.'),
        'CAPACITY_BELOW_ATTENDANCE': tr('정원은 현재 참가 인원보다 적게 설정할 수 없어요.'),
        'CREATOR_MUST_CANCEL_RUN': tr('생성자는 참가 취소 대신 러닝을 취소해주세요.'),
        'ATTACHMENT_LIMIT': tr('사진과 문서는 공지당 최대 5개까지 첨부할 수 있어요.'),
      }[error.code] ??
      tr(error.message);
}

String clubDate(dynamic value) {
  final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
  if (date == null) return '';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${date.year}.${two(date.month)}.${two(date.day)} ${two(date.hour)}:${two(date.minute)}';
}

String runStateLabel(dynamic state) =>
    {
      'recruiting': tr('모집 중'),
      'closed': tr('모집 마감'),
      'in_progress': tr('진행 중'),
      'ended': tr('종료'),
      'cancelled': tr('취소'),
    }[state] ??
    '';

Future<bool> confirmClubAction(
  BuildContext context,
  String title,
  String message,
) async {
  final api = context.findAncestorWidgetOfExactType<ClubSessionGate>()?.api;
  return await showDialog<bool>(
        context: context,
        builder: (context) {
          final dialog = AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(context.tr('취소')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(context.tr('확인')),
              ),
            ],
          );
          return api == null
              ? dialog
              : ClubSessionGate(api: api, child: dialog);
        },
      ) ??
      false;
}

void clubMessage(BuildContext context, Object message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(tr(message.toString()))));

Future<T?> openClubPage<T>(
  BuildContext context,
  RunlineApi api,
  Widget child,
) => Navigator.of(context).push<T>(
  MaterialPageRoute(
    builder: (_) => ClubSessionGate(api: api, child: child),
  ),
);

/// Dispose the previous account's screens and forms on logout/account switch.
/// Token rotation for the same account preserves in-progress forms.
class ClubSessionGate extends StatefulWidget {
  const ClubSessionGate({
    super.key,
    required this.api,
    required this.child,
    this.allowAccountSwitch = false,
  });
  final RunlineApi api;
  final Widget child;
  final bool allowAccountSwitch;
  @override
  State<ClubSessionGate> createState() => _ClubSessionGateState();
}

class _ClubSessionGateState extends State<ClubSessionGate> {
  late String? _account;
  @override
  void initState() {
    super.initState();
    _account = widget.api.session.userId;
  }

  @override
  void didUpdateWidget(ClubSessionGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.api != widget.api) _account = widget.api.session.userId;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.api.session,
    builder: (context, _) {
      final signedIn = widget.api.session.isSignedIn;
      final changed =
          !widget.allowAccountSwitch && _account != widget.api.session.userId;
      if (!signedIn || changed) {
        final message = Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              signedIn
                  ? context.tr('계정이 변경되었어요. 클럽 홈으로 돌아가주세요.')
                  : context.tr('로그인 후 클럽을 이용해주세요.'),
              textAlign: TextAlign.center,
            ),
          ),
        );
        // 클럽 안쪽 화면(뒤로 갈 곳이 있음)은 뒤로 버튼이 있는 앱바를 그대로 쓴다.
        if (Navigator.of(context).canPop()) {
          return Scaffold(
            appBar: AppBar(title: Text(context.tr('클럽'))),
            body: message,
          );
        }
        // 클럽 탭: 피드·내 루트·활동처럼 큰 제목을 본문 최대 폭 안 왼쪽에 둔다.
        final t = context.tokens;
        return Material(
          key: const Key('club-signed-out'),
          color: t.bg,
          child: Column(
            children: [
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
                      child: Align(
                        alignment: Alignment.bottomLeft,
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
                    ),
                  ),
                ),
              ),
              Expanded(child: message),
            ],
          ),
        );
      }
      return KeyedSubtree(
        key: ValueKey(widget.api.session.userId),
        child: widget.child,
      );
    },
  );
}

class ClubPageController extends ChangeNotifier {
  ClubPageController(this.api, this.path);
  final RunlineApi api;
  String path;
  final items = <ClubMap>[];
  String? cursor;
  String? error;
  bool loading = false;
  bool failedMore = false;
  int _generation = 0;
  bool _disposed = false;

  Future<void> load({bool more = false}) async {
    if (more && (loading || cursor == null)) return;
    final generation = more ? _generation : ++_generation;
    if (!more) {
      items.clear();
      cursor = null;
    }
    loading = true;
    error = null;
    failedMore = more;
    notifyListeners();
    try {
      final uri = Uri.parse(path);
      final params = {...uri.queryParameters, if (more) 'cursor': cursor!};
      final result = await api.json(
        uri.replace(queryParameters: params.isEmpty ? null : params).toString(),
      );
      if (_disposed || generation != _generation) return;
      final seen = items.map((item) => item['id']).toSet();
      items.addAll(
        (result['items'] as List).cast<ClubMap>().where(
          (item) => seen.add(item['id']),
        ),
      );
      cursor = result['nextCursor'] as String?;
    } catch (failure) {
      if (!_disposed && generation == _generation) error = clubError(failure);
    } finally {
      if (!_disposed && generation == _generation) {
        loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}

class ClubPagedList extends StatelessWidget {
  const ClubPagedList({
    super.key,
    required this.controller,
    required this.itemBuilder,
    required this.emptyText,
    this.header = const [],
    this.onRefresh,
  });
  final ClubPageController controller;
  final Widget Function(ClubMap) itemBuilder;
  final String emptyText;
  final List<Widget> header;
  final Future<void> Function()? onRefresh;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => RefreshIndicator(
      onRefresh: onRefresh ?? () => controller.load(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          ...header,
          for (final item in controller.items) itemBuilder(item),
          if (controller.items.isEmpty &&
              !controller.loading &&
              controller.error == null)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(emptyText, textAlign: TextAlign.center),
            ),
          if (controller.error != null)
            TextButton(
              onPressed: controller.loading
                  ? null
                  : () => controller.load(more: controller.failedMore),
              child: Text(context.tr('{0} 다시 시도', {'0': controller.error})),
            ),
          if (controller.loading)
            const Center(child: CircularProgressIndicator()),
          if (!controller.loading &&
              controller.error == null &&
              controller.cursor != null)
            TextButton(
              onPressed: () => controller.load(more: true),
              child: Text(context.tr('더 보기')),
            ),
        ],
      ),
    ),
  );
}

class ClubLoadError extends StatelessWidget {
  const ClubLoadError({super.key, required this.error, required this.retry});
  final Object error;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: TextButton(
        onPressed: retry,
        child: Text(context.tr('{0} 다시 시도', {'0': clubError(error)})),
      ),
    ),
  );
}

/// 클럽 하위 화면 공통 상단 바 (시안 17~20 SubHeader).
/// 둥근 회색 뒤로 버튼, 가운데 굵은 제목, 오른쪽 동작, 아래 얇은 구분선.
PreferredSizeWidget clubAppBar(
  BuildContext context,
  String title, {
  List<Widget> actions = const [],
}) {
  final t = context.tokens;
  return AppBar(
    backgroundColor: t.bg,
    surfaceTintColor: Colors.transparent,
    scrolledUnderElevation: 0,
    elevation: 0,
    centerTitle: true,
    leadingWidth: 60,
    leading: Navigator.of(context).canPop()
        ? Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Center(
              child: IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => Navigator.of(context).maybePop(),
                style: IconButton.styleFrom(
                  backgroundColor: t.fill,
                  fixedSize: const Size(44, 44),
                ),
                icon: RunlineIcon(
                  RunlineIcons.chevronLeft,
                  size: 22,
                  strokeWidth: 2.4,
                  color: t.label,
                ),
              ),
            ),
          )
        : null,
    title: Text(
      title,
      style: TextStyle(
        color: t.label,
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
    ),
    actionsIconTheme: IconThemeData(color: t.tint),
    actions: [...actions, const SizedBox(width: 4)],
    bottom: PreferredSize(
      preferredSize: const Size.fromHeight(.5),
      child: ColoredBox(
        color: t.separator,
        child: const SizedBox(height: .5, width: double.infinity),
      ),
    ),
  );
}

/// 핑크 알약 표시 (시안의 모집중·운영진·고정).
class ClubPill extends StatelessWidget {
  const ClubPill(this.label, {super.key, this.icon, this.muted = false});
  final String label;
  final Widget? icon;

  /// true면 회색 바탕 (마감·취소처럼 강조하지 않을 상태).
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: muted ? t.fill : t.accent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[icon!, const SizedBox(width: 4)],
          Text(
            label,
            style: TextStyle(
              color: muted ? t.secondary : t.ink,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// 둥근 회색 묶음 카드 (시안 grouped 20px).
class ClubGroup extends StatelessWidget {
  const ClubGroup({
    super.key,
    required this.child,
    this.onTap,
    this.padding = EdgeInsets.zero,
    this.color,
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      color: color ?? t.grouped,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
