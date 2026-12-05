import 'package:flutter/material.dart';

import '../../shared/media/runline_api.dart';
import '../../app/app_spacing.dart';
import '../../app/runline_tokens.dart';
import '../../shared/widgets/runline_icon.dart';
import 'club_ui.dart';
import 'club_run_editor_screen.dart';
import 'club_run_detail_screen.dart';
import '../../app/app_strings.dart';

class ClubRunningScreen extends StatefulWidget {
  const ClubRunningScreen({super.key, required this.clubId, this.api});
  final String clubId;
  final RunlineApi? api;
  @override
  State<ClubRunningScreen> createState() => _ClubRunningScreenState();
}

class _ClubRunningScreenState extends State<ClubRunningScreen> {
  RunlineApi get _api => widget.api ?? RunlineApi.instance;
  String _filter = 'recruiting';
  late final ClubPageController _list;
  @override
  void initState() {
    super.initState();
    _list = ClubPageController(_api, _path);
    _list.load();
  }

  String get _path => '/clubs/${widget.clubId}/runs?filter=$_filter';
  @override
  void dispose() {
    _list.dispose();
    super.dispose();
  }

  Future<void> _open(String id) async {
    await openClubPage(
      context,
      _api,
      ClubRunDetailScreen(clubId: widget.clubId, runId: id, api: _api),
    );
    if (mounted) await _list.load();
  }

  Future<void> _create() async {
    final id = await openClubPage<String>(
      context,
      _api,
      ClubRunEditorScreen(clubId: widget.clubId, api: _api),
    );
    if (!mounted || id == null) return;
    await _open(id);
  }

  void _select(String filter) {
    if (_filter == filter) return;
    setState(() => _filter = filter);
    _list.path = _path;
    _list.load();
  }

  Widget _filterChip(String key, String label) {
    final t = context.tokens;
    final selected = _filter == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected ? t.strong : t.fill,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _select(key),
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
    );
  }

  Widget _line(String icon, String text) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          RunlineIcon(icon, size: 14, color: t.secondary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: t.secondary, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _run(ClubMap run) {
    final t = context.tokens;
    final count = (run['participant_count'] as num?)?.toInt() ?? 0;
    final capacity = (run['capacity'] as num?)?.toInt() ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ClubGroup(
        padding: const EdgeInsets.all(16),
        onTap: () => _open(run['id'] as String),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    run['title'] as String,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: t.label,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Wrap(
                  spacing: 6,
                  children: [
                    if (run['is_participating'] == true)
                      ClubPill(context.tr('참가 중'), muted: true),
                    ClubPill(
                      runStateLabel(run['state']),
                      muted: run['state'] != 'recruiting',
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            _line(RunlineIcons.calendar, clubDate(run['starts_at'])),
            _line(RunlineIcons.pin, run['location'] as String),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: capacity > 0 ? (count / capacity).clamp(0.0, 1.0) : 0,
                minHeight: 6,
                color: t.tint,
                backgroundColor: t.fill,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              context.tr('{0} / {1}명 참여 · {2}', {
                '0': run['participant_count'],
                '1': run['capacity'],
                '2': run['creator_nickname'],
              }),
              style: TextStyle(color: t.secondary, fontSize: 13),
            ),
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
      appBar: clubAppBar(
        context,
        context.tr('클럽 러닝'),
        actions: [
          IconButton(
            tooltip: context.tr('러닝 만들기'),
            onPressed: _create,
            icon: RunlineIcon(RunlineIcons.plus, size: 24, color: t.tint),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppLayout.maxContentWidth,
          ),
          child: Column(
            children: [
              SizedBox(
                height: 56,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
                  children: [
                    for (final entry in {
                      'recruiting': context.tr('모집 중'),
                      'all': context.tr('전체'),
                      'upcoming': context.tr('예정'),
                      'in_progress': context.tr('진행 중'),
                      'past': context.tr('지난 러닝'),
                      'cancelled': context.tr('취소'),
                    }.entries)
                      _filterChip(entry.key, entry.value),
                  ],
                ),
              ),
              Expanded(
                child: ClubPagedList(
                  controller: _list,
                  emptyText: context.tr('해당하는 클럽 러닝이 없어요.'),
                  itemBuilder: _run,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
