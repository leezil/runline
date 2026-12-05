import 'package:flutter/material.dart';

import 'image_optimizer.dart';
import 'image_picker_field.dart';
import 'runline_api.dart';
import '../../app/app_strings.dart';

enum ClubImageComposeKind { clubCreate, notice, avatar, clubCover }

class ClubImageComposeScreen extends StatefulWidget {
  const ClubImageComposeScreen({
    super.key,
    required this.kind,
    this.clubId,
    this.api,
  });
  final ClubImageComposeKind kind;
  final String? clubId;
  final RunlineApi? api;
  @override
  State<ClubImageComposeScreen> createState() => _ClubImageComposeScreenState();
}

class _ClubImageComposeScreenState extends State<ClubImageComposeScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _content = TextEditingController();
  final _region = TextEditingController();
  List<OptimizedUploadImage> _images = [];
  String? _createdId;
  int _uploaded = 0;
  bool _saving = false;
  bool _preparing = false;
  String? _error;
  RunlineApi get _api => widget.api ?? RunlineApi.instance;
  bool get _imageOnly =>
      widget.kind == ClubImageComposeKind.avatar ||
      widget.kind == ClubImageComposeKind.clubCover;
  UploadImagePurpose get _purpose => switch (widget.kind) {
    ClubImageComposeKind.avatar => UploadImagePurpose.avatar,
    ClubImageComposeKind.clubCreate ||
    ClubImageComposeKind.clubCover => UploadImagePurpose.clubCover,
    ClubImageComposeKind.notice => UploadImagePurpose.clubNotice,
  };
  String get _label => switch (widget.kind) {
    ClubImageComposeKind.clubCreate => context.tr('클럽 만들기'),
    ClubImageComposeKind.notice => context.tr('공지 작성'),
    ClubImageComposeKind.avatar => context.tr('프로필 사진 변경'),
    ClubImageComposeKind.clubCover => context.tr('클럽 사진 변경'),
  };
  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    _region.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || _preparing || !_form.currentState!.validate()) return;
    if (_imageOnly && _images.isEmpty) {
      setState(() => _error = context.tr('사진을 선택해주세요.'));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (!_api.session.isSignedIn) {
        throw const RunlineApiException('로그인 후 이용해주세요.');
      }
      if (_createdId == null && !_imageOnly) {
        final result = await switch (widget.kind) {
          ClubImageComposeKind.clubCreate => _api.json(
            '/clubs',
            method: 'POST',
            body: {
              'name': _title.text.trim(),
              'region': _region.text.trim(),
              'description': _content.text.trim(),
            },
          ),
          ClubImageComposeKind.notice => _api.json(
            '/clubs/${widget.clubId}/notices',
            method: 'POST',
            body: {
              'title': _title.text.trim(),
              'content': _content.text.trim(),
            },
          ),
          _ => throw StateError('Invalid composer'),
        };
        final key = switch (widget.kind) {
          ClubImageComposeKind.clubCreate => 'club',
          _ => 'notice',
        };
        _createdId = (result[key] as Map<String, dynamic>)['id'] as String;
      }
      final endpoint = switch (widget.kind) {
        ClubImageComposeKind.clubCreate => '/clubs/$_createdId/image',
        ClubImageComposeKind.notice =>
          '/clubs/${widget.clubId}/notices/$_createdId/attachments',
        ClubImageComposeKind.avatar => '/me/avatar',
        ClubImageComposeKind.clubCover => '/clubs/${widget.clubId}/image',
      };
      while (_uploaded < _images.length) {
        await _api.upload(endpoint, _images[_uploaded]);
        if (!mounted) return;
        setState(() => _uploaded++);
      }
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is RunlineApiException
              ? tr(error.message)
              : context.tr('저장하지 못했어요. 다시 시도해주세요.'),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Scaffold(
      appBar: AppBar(title: Text(_label)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (!_imageOnly) ...[
              TextFormField(
                controller: _title,
                enabled: !_saving && _createdId == null,
                maxLength: widget.kind == ClubImageComposeKind.clubCreate
                    ? 50
                    : 100,
                decoration: InputDecoration(
                  labelText: widget.kind == ClubImageComposeKind.clubCreate
                      ? context.tr('클럽 이름')
                      : context.tr('제목'),
                ),
                validator: (value) => value?.trim().isNotEmpty == true
                    ? null
                    : context.tr('입력해주세요.'),
              ),
              if (widget.kind == ClubImageComposeKind.clubCreate)
                TextFormField(
                  controller: _region,
                  enabled: !_saving && _createdId == null,
                  maxLength: 100,
                  decoration: InputDecoration(labelText: context.tr('활동 지역')),
                  validator: (value) => value?.trim().isNotEmpty == true
                      ? null
                      : context.tr('활동 지역을 입력해주세요.'),
                ),
              TextFormField(
                controller: _content,
                enabled: !_saving && _createdId == null,
                maxLines: 5,
                maxLength: widget.kind == ClubImageComposeKind.clubCreate
                    ? 2000
                    : 10000,
                decoration: InputDecoration(labelText: context.tr('내용')),
                validator: (value) =>
                    widget.kind == ClubImageComposeKind.notice &&
                        value?.trim().isNotEmpty != true
                    ? context.tr('내용을 입력해주세요.')
                    : null,
              ),
              const SizedBox(height: 16),
            ],
            UploadImagePicker(
              purpose: _purpose,
              images: _images,
              maxImages:
                  _purpose == UploadImagePurpose.avatar ||
                      _purpose == UploadImagePurpose.clubCover
                  ? 1
                  : 5,
              enabled: !_saving,
              lockedCount: _uploaded,
              onBusyChanged: (busy) {
                if (mounted) setState(() => _preparing = busy);
              },
              onChanged: (images) => setState(() => _images = images),
            ),
            const SizedBox(height: 20),
            if (_saving)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  context.tr('저장 중… {0} / {1}', {
                    '0': _uploaded,
                    '1': _images.length,
                  }),
                ),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            FilledButton(
              onPressed: _saving || _preparing ? null : _save,
              child: Text(
                _createdId == null ? context.tr('저장') : context.tr('다시 시도'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> openClubImageComposer(
  BuildContext context,
  ClubImageComposeKind kind, {
  RunlineApi? api,
}) async {
  final client = api ?? RunlineApi.instance;
  try {
    final mine = await client.json('/me/club');
    if (mine['club'] == null) throw const RunlineApiException('클럽에 먼저 가입해주세요.');
    if (mine['membership']?['role'] != 'owner') {
      throw const RunlineApiException('클럽장만 사용할 수 있어요.');
    }
    if (!context.mounted) return;
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ClubImageComposeScreen(
          kind: kind,
          clubId: mine['club']['id'] as String,
          api: client,
        ),
      ),
    );
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is RunlineApiException
                ? tr(error.message)
                : context.tr('클럽 정보를 불러오지 못했어요.'),
          ),
        ),
      );
    }
  }
}
