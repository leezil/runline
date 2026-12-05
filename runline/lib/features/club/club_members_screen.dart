import 'package:flutter/material.dart';

import '../../app/app_spacing.dart';
import '../../app/runline_tokens.dart';
import '../../shared/media/runline_api.dart';
import '../../shared/widgets/runline_icon.dart';
import '../feed/feed_profile_screen.dart';
import '../feed/widgets/feed_avatar.dart';
import 'club_ui.dart';
import '../../app/app_strings.dart';

class ClubMembersScreen extends StatefulWidget {
  const ClubMembersScreen({
    super.key,
    required this.clubId,
    required this.membership,
    this.api,
  });
  final String clubId;
  final ClubMap membership;
  final RunlineApi? api;
  @override
  State<ClubMembersScreen> createState() => _ClubMembersScreenState();
}

class _ClubMembersScreenState extends State<ClubMembersScreen> {
  RunlineApi get _api => widget.api ?? RunlineApi.instance;
  late final ClubPageController _list;
  final _search = TextEditingController();
  bool _busy = false;
  bool get _owner => widget.membership['role'] == 'owner';
  @override
  void initState() {
    super.initState();
    _list = ClubPageController(_api, '/clubs/${widget.clubId}/members');
    _list.load();
  }

  @override
  void dispose() {
    _search.dispose();
    _list.dispose();
    super.dispose();
  }

  void _find() {
    _list.path = Uri(
      path: '/clubs/${widget.clubId}/members',
      queryParameters: {'query': _search.text.trim()},
    ).toString();
    _list.load();
  }

  Future<void> _manage(ClubMap member, String action) async {
    if (_busy) return;
    final transfer = action == 'transfer';
    final title = transfer ? context.tr('클럽장 위임') : context.tr('멤버 강퇴');
    final name = member['nickname'] as String;
    if (!await confirmClubAction(
      context,
      title,
      transfer
          ? context.tr('{0}님에게 클럽장을 위임할까요? 위임 후에는 일반 멤버가 됩니다.', {'0': name})
          : context.tr('{0}님을 강퇴할까요? 해당 멤버의 예정된 러닝과 참가도 취소됩니다.', {'0': name}),
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      if (transfer) {
        await _api.json(
          '/clubs/${widget.clubId}/ownership',
          method: 'POST',
          body: {'membershipId': member['id']},
        );
        if (mounted) Navigator.pop(context, true);
      } else {
        await _api.json(
          '/clubs/${widget.clubId}/members/${member['id']}',
          method: 'DELETE',
        );
        if (!mounted) return;
        await _list.load();
      }
    } catch (error) {
      if (mounted) clubMessage(context, clubError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _member(ClubMap member) {
    final t = context.tokens;
    final me = member['id'] == widget.membership['id'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ClubGroup(
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => FeedProfileScreen(
              userId: member['user_id'] as String,
              api: _api,
            ),
          ),
        ),
        child: Row(
          children: [
            FeedAvatar(
              name: member['nickname'] as String,
              avatarUrl: member['avatar_url'] as String?,
              api: _api,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      member['nickname'] as String,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.label,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (me) ...[
                    const SizedBox(width: 6),
                    Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: t.strong,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        context.tr('나'),
                        style: TextStyle(
                          color: t.onStrong,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (member['role'] == 'owner') ...[
              ClubPill(context.tr('클럽장')),
              const SizedBox(width: 8),
            ],
            if (_owner && !me)
              PopupMenuButton<String>(
                enabled: !_busy,
                tooltip: context.tr('멤버 관리'),
                iconColor: t.secondary,
                onSelected: (action) => _manage(member, action),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'transfer',
                    child: Text(context.tr('클럽장 위임')),
                  ),
                  PopupMenuItem(value: 'kick', child: Text(context.tr('강퇴'))),
                ],
              )
            else
              const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Scaffold(
      backgroundColor: t.bg,
      appBar: clubAppBar(context, context.tr('멤버')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppLayout.maxContentWidth,
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: TextField(
                  controller: _search,
                  maxLength: 30,
                  textInputAction: TextInputAction.search,
                  style: TextStyle(color: t.label, fontSize: 17),
                  decoration: InputDecoration(
                    hintText: context.tr('이름으로 찾기'),
                    hintStyle: TextStyle(color: t.secondary, fontSize: 17),
                    counterText: '',
                    filled: true,
                    fillColor: t.fill,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: IconButton(
                      tooltip: context.tr('멤버 검색'),
                      onPressed: _busy ? null : _find,
                      icon: RunlineIcon(
                        RunlineIcons.search,
                        size: 20,
                        color: t.secondary,
                      ),
                    ),
                  ),
                  onSubmitted: (_) => _find(),
                ),
              ),
              if (_busy) const LinearProgressIndicator(),
              Expanded(
                child: ClubPagedList(
                  controller: _list,
                  emptyText: context.tr('검색된 멤버가 없어요.'),
                  itemBuilder: _member,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
