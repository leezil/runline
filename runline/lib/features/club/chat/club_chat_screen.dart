import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/runline_tokens.dart';
import '../../../shared/widgets/runline_icon.dart';
import '../club_ui.dart';
import 'club_chat_controller.dart';
import '../../../shared/media/runline_api.dart';
import '../../../app/app_strings.dart';

class ClubChatScreen extends StatefulWidget {
  const ClubChatScreen({
    super.key,
    required this.clubId,
    required this.clubName,
    this.controller,
    this.api,
  });
  final String clubId;
  final String clubName;
  final ClubChatController? controller;
  final RunlineApi? api;
  @override
  State<ClubChatScreen> createState() => _ClubChatScreenState();
}

class _ClubChatScreenState extends State<ClubChatScreen>
    with WidgetsBindingObserver {
  late final ClubChatController _chat;
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _foreground = true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _chat =
        widget.controller ??
        ClubChatController(clubId: widget.clubId, api: widget.api);
    _chat.addListener(_changed);
    _scroll.addListener(_reading);
    unawaited(_chat.connect());
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _reading() {
    _chat.setReading(
      _foreground && (!_scroll.hasClients || _scroll.offset < 80),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _chat.setPaused(!_foreground);
    _reading();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _chat.removeListener(_changed);
    if (widget.controller == null) _chat.dispose();
    _scroll.dispose();
    _input.dispose();
    super.dispose();
  }

  void _send() {
    final error = _chat.send(_input.text);
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.tr(error))));
      return;
    }
    _input.clear();
    if (_scroll.hasClients) {
      unawaited(
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        ),
      );
    }
  }

  Widget _bubble(
    String content, {
    required bool mine,
    String? name,
    String? footer,
    VoidCallback? retry,
  }) {
    final t = context.tokens;
    final meta = Column(
      crossAxisAlignment: mine
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (retry != null)
          TextButton(
            onPressed: retry,
            style: TextButton.styleFrom(
              foregroundColor: t.tint,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              minimumSize: const Size(0, 32),
            ),
            child: Text(context.tr('다시 보내기')),
          ),
        if (footer != null)
          Text(footer, style: TextStyle(color: t.secondary, fontSize: 12)),
      ],
    );
    final bubble = Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: mine ? t.accent : t.grouped,
          borderRadius: BorderRadius.circular(18),
        ),
        child: SelectableText(
          content,
          style: TextStyle(
            color: mine ? t.ink : t.label,
            fontSize: 16,
            height: 1.35,
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 5, 16, 5),
      child: Row(
        mainAxisAlignment: mine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!mine) ...[
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: t.avatarSoft,
                shape: BoxShape.circle,
              ),
              child: Text(
                name == null || name.isEmpty ? '?' : name.characters.first,
                style: TextStyle(
                  color: t.label,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Column(
                crossAxisAlignment: mine
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  if (name != null && !mine)
                    Padding(
                      padding: const EdgeInsets.only(left: 2, bottom: 4),
                      child: Text(
                        name,
                        style: TextStyle(
                          color: t.secondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: mine
                        ? [meta, const SizedBox(width: 6), bubble]
                        : [bubble, const SizedBox(width: 6), meta],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final messages = _chat.messages.reversed.toList();
    final pending = _chat.pending.reversed.toList();
    final connected = _chat.connection == ChatConnectionState.connected;
    final t = context.tokens;
    return Scaffold(
      backgroundColor: t.bg,
      appBar: clubAppBar(
        context,
        widget.clubName,
        actions: [
          if (!connected)
            IconButton(
              tooltip: context.tr('다시 연결'),
              onPressed: _chat.connect,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: Column(
        children: [
          if (_chat.error != null)
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(context.tr(_chat.error!)),
            ),
          if (_chat.connection == ChatConnectionState.connecting)
            const LinearProgressIndicator(),
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              reverse: true,
              itemCount: pending.length + messages.length + 1,
              itemBuilder: (context, index) {
                if (index < pending.length) {
                  final item = pending[index];
                  return _bubble(
                    item.content,
                    mine: true,
                    footer: switch (item.status) {
                      PendingChatStatus.queued => context.tr('전송 대기'),
                      PendingChatStatus.sending => context.tr('전송 중'),
                      PendingChatStatus.failed => context.tr('전송 실패'),
                    },
                    retry: item.status == PendingChatStatus.failed
                        ? () => _chat.retry(item.id)
                        : null,
                  );
                }
                final messageIndex = index - pending.length;
                if (messageIndex == messages.length) {
                  return Padding(
                    padding: const EdgeInsets.all(12),
                    child: _chat.hasOlder
                        ? TextButton(
                            onPressed: _chat.loadingOlder
                                ? null
                                : _chat.loadOlder,
                            child: Text(
                              _chat.loadingOlder
                                  ? context.tr('불러오는 중…')
                                  : context.tr('이전 대화 보기'),
                            ),
                          )
                        : Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: t.fill,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                context.tr('가입 이후의 대화만 표시돼요.'),
                                style: TextStyle(
                                  color: t.secondary,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                  );
                }
                final item = messages[messageIndex];
                final time = TimeOfDay.fromDateTime(item.createdAt.toLocal())
                    .format(context);
                return _bubble(
                  item.content,
                  mine: item.membershipId == _chat.membershipId,
                  name: item.nickname,
                  footer: context.tr('{0} · 저장됨', {'0': time}),
                );
              },
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: t.separator, width: .5)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        enabled: _chat.canSend,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: 2000,
                        style: TextStyle(color: t.label, fontSize: 16),
                        decoration: InputDecoration(
                          hintText: context.tr('메시지 보내기'),
                          hintStyle: TextStyle(
                            color: t.secondary,
                            fontSize: 16,
                          ),
                          counterText: '',
                          filled: true,
                          fillColor: t.fill,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(22),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        textInputAction: TextInputAction.newline,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: context.tr('메시지 보내기'),
                      onPressed: _chat.canSend ? _send : null,
                      style: IconButton.styleFrom(
                        backgroundColor: t.accent,
                        foregroundColor: t.ink,
                        disabledBackgroundColor: t.accent.withValues(
                          alpha: .35,
                        ),
                        fixedSize: const Size(44, 44),
                      ),
                      icon: RunlineIcon(
                        RunlineIcons.send,
                        size: 20,
                        strokeWidth: 2.4,
                        color: t.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
