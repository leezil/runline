import 'package:flutter/material.dart';

import '../../app/app_spacing.dart';
import '../../app/runline_tokens.dart';
import '../../shared/media/runline_api.dart';
import '../../shared/widgets/runline_icon.dart';
import '../../shared/media/runline_image.dart';
import 'club_ui.dart';
import 'club_files.dart';
import 'club_notice_editor_screen.dart';
import '../../app/app_strings.dart';

class ClubNoticesScreen extends StatefulWidget {
  const ClubNoticesScreen({
    super.key,
    required this.clubId,
    required this.owner,
    this.api,
  });
  final String clubId;
  final bool owner;
  final RunlineApi? api;
  @override
  State<ClubNoticesScreen> createState() => _ClubNoticesScreenState();
}

class _ClubNoticesScreenState extends State<ClubNoticesScreen> {
  RunlineApi get _api => widget.api ?? RunlineApi.instance;
  late final ClubPageController _list;
  @override
  void initState() {
    super.initState();
    _list = ClubPageController(_api, '/clubs/${widget.clubId}/notices');
    _list.load();
  }

  @override
  void dispose() {
    _list.dispose();
    super.dispose();
  }

  Future<void> _detail(String id) async {
    await openClubPage(
      context,
      _api,
      ClubNoticeDetailScreen(clubId: widget.clubId, noticeId: id, api: _api),
    );
    if (mounted) await _list.load();
  }

  Future<void> _create() async {
    final id = await openClubPage<String>(
      context,
      _api,
      ClubNoticeEditorScreen(clubId: widget.clubId, api: _api),
    );
    if (id == null || !mounted) return;
    await _detail(id);
  }

  Widget _notice(ClubMap notice) {
    final t = context.tokens;
    final pinned = notice['pinned'] == true;
    final files = (notice['attachment_count'] as num?)?.toInt() ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ClubGroup(
        color: pinned ? t.soft : null,
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 16),
        onTap: () => _detail(notice['id'] as String),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (pinned) ...[
                  ClubPill(
                    context.tr('고정'),
                    icon: RunlineIcon(RunlineIcons.pin, size: 13, color: t.ink),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    '${clubDate(notice['created_at'])} · ${notice['author_nickname']}${files > 0 ? context.tr(' · 첨부 {0}개', {'0': files}) : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: t.secondary, fontSize: 13),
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
            const SizedBox(height: 8),
            Text(
              notice['title'] as String,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: t.label,
                fontSize: 17,
                fontWeight: FontWeight.w700,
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
    return Scaffold(
      backgroundColor: t.bg,
      appBar: clubAppBar(
        context,
        context.tr('공지'),
        actions: [
          if (widget.owner)
            IconButton(
              tooltip: context.tr('공지 작성'),
              onPressed: _create,
              icon: RunlineIcon(RunlineIcons.pencil, size: 22, color: t.tint),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppLayout.maxContentWidth,
          ),
          child: ClubPagedList(
            controller: _list,
            emptyText: context.tr('등록된 공지가 없어요.'),
            itemBuilder: _notice,
          ),
        ),
      ),
    );
  }
}

class ClubNoticeDetailScreen extends StatefulWidget {
  const ClubNoticeDetailScreen({
    super.key,
    required this.clubId,
    required this.noticeId,
    this.api,
    this.files = const ClubFiles(),
  });
  final String clubId, noticeId;
  final RunlineApi? api;
  final ClubFiles files;
  @override
  State<ClubNoticeDetailScreen> createState() => _ClubNoticeDetailScreenState();
}

class _ClubNoticeDetailScreenState extends State<ClubNoticeDetailScreen> {
  RunlineApi get _api => widget.api ?? RunlineApi.instance;
  ClubMap? _notice;
  bool _owner = false, _busy = false;
  Object? _error;
  int _generation = 0;
  String get _path => '/clubs/${widget.clubId}/notices/${widget.noticeId}';
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _generation++;
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _notice = null;
      _error = null;
    });
    try {
      final result = await Future.wait([
        _api.json('/clubs/${widget.clubId}/home'),
        _api.json(_path),
      ]);
      if (!mounted || generation != _generation) return;
      setState(() {
        _notice = result[1]['notice'] as ClubMap;
        _owner = result[0]['membership']['role'] == 'owner';
      });
    } catch (error) {
      if (mounted && generation == _generation) setState(() => _error = error);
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

  Future<void> _menu(String action) async {
    if (action == 'edit' || action == 'photos') {
      final saved = await openClubPage<String>(
        context,
        _api,
        ClubNoticeEditorScreen(
          clubId: widget.clubId,
          notice: _notice,
          attachmentsOnly: action == 'photos',
          api: _api,
        ),
      );
      if (saved != null && mounted) await _load();
    } else if (action == 'pin') {
      await _mutate(() async {
        await _api.json(
          _path,
          method: 'PATCH',
          body: {'pinned': _notice!['pinned'] != true},
        );
        if (mounted) await _load();
      });
    } else if (action == 'file') {
      await _addFile();
    } else if (action == 'delete') {
      if (!await confirmClubAction(
        context,
        context.tr('공지 삭제'),
        context.tr('이 공지와 첨부파일을 삭제할까요?'),
      )) {
        return;
      }
      if (!mounted) return;
      await _mutate(() async {
        await _api.json(_path, method: 'DELETE');
        if (mounted) Navigator.pop(context, true);
      });
    }
  }

  Future<void> _addFile() async {
    await _mutate(() async {
      final file = await widget.files.pick();
      if (file == null || !mounted) return;
      await _api.uploadFile(
        '$_path/attachments',
        file.bytes,
        filename: file.name,
        contentType: file.contentType,
      );
      if (mounted) await _load();
    });
  }

  Future<void> _download(ClubMap file) async {
    await _mutate(() async {
      final bytes = await _api.fileBytes(
        '/api/v1$_path/attachments/${file['id']}',
      );
      if (!mounted) return;
      await widget.files.save(
        file['filename'] as String,
        file['content_type'] as String,
        bytes,
      );
    });
  }

  Future<void> _remove(ClubMap file) async {
    if (!await confirmClubAction(
      context,
      context.tr('첨부파일 삭제'),
      context.tr('{0} 파일을 삭제할까요?', {'0': file['filename']}),
    )) {
      return;
    }
    if (!mounted) return;
    await _mutate(() async {
      await _api.json('$_path/attachments/${file['id']}', method: 'DELETE');
      if (mounted) await _load();
    });
  }

  Future<void> _image(ClubMap file) async {
    await showDialog<void>(
      context: context,
      builder: (context) => ClubSessionGate(
        api: _api,
        child: Dialog(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: context.tr('닫기'),
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ),
              SizedBox(
                height: MediaQuery.sizeOf(context).height * .65,
                child: InteractiveViewer(
                  child: RunlineImage(
                    path: file['image_url'] as String,
                    api: _api,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notice = _notice;
    final attachments = (notice?['attachments'] as List? ?? []).cast<ClubMap>();
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: context.tokens.bg,
        appBar: clubAppBar(
          context,
          context.tr('공지 상세'),
          actions: [
            if (_owner && notice != null)
              PopupMenuButton<String>(
                tooltip: context.tr('공지 관리'),
                enabled: !_busy,
                onSelected: _menu,
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Text(context.tr('공지 수정')),
                  ),
                  PopupMenuItem(
                    value: 'pin',
                    child: Text(
                      notice['pinned'] == true
                          ? context.tr('상단 고정 해제')
                          : context.tr('상단 고정'),
                    ),
                  ),
                  if (attachments.length < 5) ...[
                    PopupMenuItem(
                      value: 'photos',
                      child: Text(context.tr('사진 추가')),
                    ),
                    PopupMenuItem(
                      value: 'file',
                      child: Text(context.tr('문서 첨부')),
                    ),
                  ],
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(context.tr('공지 삭제')),
                  ),
                ],
              ),
          ],
        ),
        body: _error != null
            ? ClubLoadError(error: _error!, retry: _load)
            : notice == null
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    if (notice['pinned'] == true)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: ClubPill(
                            context.tr('고정 공지'),
                            icon: RunlineIcon(
                              RunlineIcons.pin,
                              size: 13,
                              color: context.tokens.ink,
                            ),
                          ),
                        ),
                      ),
                    Text(
                      notice['title'] as String,
                      style: TextStyle(
                        color: context.tokens.label,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${notice['author_nickname']} · ${clubDate(notice['created_at'])}',
                      style: TextStyle(
                        color: context.tokens.secondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SelectableText(
                      notice['content'] as String,
                      style: TextStyle(
                        color: context.tokens.label,
                        fontSize: 16,
                        height: 1.5,
                      ),
                    ),
                    const Divider(height: 32),
                    for (final file in attachments) ...[
                      if (file['image_url'] != null)
                        InkWell(
                          onTap: () => _image(file),
                          child: SizedBox(
                            height: 220,
                            child: RunlineImage(
                              path:
                                  file['thumbnail_url'] as String? ??
                                  file['image_url'] as String,
                              api: _api,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(file['filename'] as String),
                        subtitle: Text(
                          '${((file['size'] as num) / 1024).ceil()}KB',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: context.tr('첨부파일 저장'),
                              onPressed: _busy ? null : () => _download(file),
                              icon: const Icon(Icons.download_outlined),
                            ),
                            if (_owner)
                              IconButton(
                                tooltip: context.tr('첨부파일 삭제'),
                                onPressed: _busy ? null : () => _remove(file),
                                icon: const Icon(Icons.delete_outline),
                              ),
                          ],
                        ),
                      ),
                    ],
                    if (_busy) const LinearProgressIndicator(),
                  ],
                ),
              ),
      ),
    );
  }
}
