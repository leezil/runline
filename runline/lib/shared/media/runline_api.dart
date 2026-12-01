import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../features/auth/runline_auth.dart';
import 'image_optimizer.dart';

class RunlineApiException implements Exception {
  const RunlineApiException(this.message, {this.statusCode, this.code});
  final String message;
  final int? statusCode;
  final String? code;
  @override
  String toString() => message;
}

class FollowChange {
  const FollowChange({
    required this.userId,
    required this.viewerId,
    required this.isFollowing,
    this.wasFollowing,
    this.profile,
    this.viewerProfile,
  });

  final String userId;
  final String? viewerId;
  final bool isFollowing;
  final bool? wasFollowing;
  final Map<String, dynamic>? profile;
  final Map<String, dynamic>? viewerProfile;

  int get delta => wasFollowing == null || wasFollowing == isFollowing
      ? 0
      : isFollowing
      ? 1
      : -1;

  Map<String, dynamic> applyToProfile(Map<String, dynamic> current) {
    final target = current['id'] == userId;
    final viewer = current['id'] == viewerId;
    if (!target && !viewer) return current;
    final snapshot = target ? profile : viewerProfile;
    final result = {...current};
    for (final field in ['followerCount', 'followingCount', 'isFollowing']) {
      if (snapshot?.containsKey(field) == true) {
        result[field] = snapshot![field];
      }
    }
    if (target) {
      final change = current['isFollowing'] == isFollowing
          ? 0
          : isFollowing
          ? 1
          : -1;
      result['isFollowing'] = isFollowing;
      if (snapshot == null && current['followerCount'] is num) {
        final count = (current['followerCount'] as num).toInt() + change;
        result['followerCount'] = count < 0 ? 0 : count;
      }
    } else if (snapshot == null && current['followingCount'] is num) {
      final count = (current['followingCount'] as num).toInt() + delta;
      result['followingCount'] = count < 0 ? 0 : count;
    }
    return result;
  }
}

class RunlineApi {
  RunlineApi({http.Client? client, RunlineAuth? session, Uri? baseUri})
    : _client = client ?? http.Client(),
      session = session ?? RunlineAuth.instance,
      baseUri =
          baseUri ??
          Uri.parse(const String.fromEnvironment('RUNLINE_API_ORIGIN'));

  static final instance = RunlineApi();
  final http.Client _client;
  final RunlineAuth session;
  final Uri baseUri;
  final _profileRevision = ValueNotifier<int>(0);
  final _postsRevision = ValueNotifier<int>(0);
  final _followChanges = ValueNotifier<FollowChange?>(null);
  final _knownProfiles = <String, Map<String, dynamic>>{};
  final _knownFollowing = <String, bool>{};
  final _confirmedFollows =
      <String, ({int revision, Map<String, dynamic> fields})>{};
  int _followRevision = 0;
  String? _followOwner;
  String? _viewerId;
  Listenable get profileChanges => _profileRevision;
  Listenable get postsChanges => _postsRevision;
  ValueListenable<FollowChange?> get followChanges => _followChanges;

  void notifyProfileChanged() => _profileRevision.value++;

  void _resetFollowAccount() {
    if (_followOwner == session.userId && session.isSignedIn) return;
    _followOwner = session.userId;
    _viewerId = null;
    _knownProfiles.clear();
    _knownFollowing.clear();
    _confirmedFollows.clear();
    _followChanges.value = null;
  }

  void _readFollowState(
    String path,
    Map<String, dynamic> result,
    int revision,
  ) {
    final value = result['profile'];
    if (value is Map<String, dynamic> &&
        value['id'] is String &&
        (path == '/me' || RegExp(r'^/users/[^/?#]+$').hasMatch(path))) {
      final id = value['id'] as String;
      final confirmed = _confirmedFollows[id];
      // A GET started before a successful mutation must not undo that mutation.
      final profile = confirmed != null && confirmed.revision > revision
          ? {...value, ...confirmed.fields}
          : value;
      result['profile'] = profile;
      _knownProfiles[id] = profile;
      if (profile['isFollowing'] is bool) {
        _knownFollowing[id] = profile['isFollowing'] as bool;
      }
      if (path == '/me') _viewerId = id;
    }
    if (result['users'] is List) {
      final ownFollowing =
          path.split('?').first ==
          '/users/${Uri.encodeComponent(session.userId ?? _viewerId ?? '')}/following';
      for (final user
          in (result['users'] as List).cast<Map<String, dynamic>>()) {
        final id = user['id'];
        if (id is String &&
            (user['isFollowing'] is bool || ownFollowing) &&
            (_confirmedFollows[id]?.revision ?? -1) <= revision) {
          _knownFollowing[id] = ownFollowing || user['isFollowing'] == true;
        }
      }
    }
  }

  void _publishFollow(
    String userId,
    bool following,
    Map<String, dynamic> result,
  ) {
    final change = FollowChange(
      userId: userId,
      viewerId:
          (result['viewerProfile'] as Map<String, dynamic>?)?['id']
              as String? ??
          session.userId ??
          _viewerId,
      isFollowing: following,
      wasFollowing: _knownFollowing[userId],
      profile: result['profile'] as Map<String, dynamic>?,
      viewerProfile: result['viewerProfile'] as Map<String, dynamic>?,
    );
    final revision = ++_followRevision;
    for (final id in {userId, change.viewerId}.whereType<String>()) {
      final profile = change.applyToProfile(_knownProfiles[id] ?? {'id': id});
      _knownProfiles[id] = profile;
      _confirmedFollows[id] = (
        revision: revision,
        fields: {
          for (final field in [
            'followerCount',
            'followingCount',
            'isFollowing',
          ])
            if (profile.containsKey(field)) field: profile[field],
        },
      );
    }
    _knownFollowing[userId] = following;
    _followChanges.value = change;
  }

  Uri endpoint(String path) {
    if (baseUri.userInfo.isNotEmpty ||
        baseUri.hasQuery ||
        baseUri.hasFragment ||
        (baseUri.scheme != 'https' &&
            !(baseUri.scheme == 'http' &&
                ['localhost', '127.0.0.1', '::1'].contains(baseUri.host)))) {
      throw const RunlineApiException('서버 주소를 확인해주세요.');
    }
    final relative = Uri.parse(path);
    final uri = baseUri.resolveUri(relative);
    if (uri.origin != baseUri.origin ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment ||
        !uri.path.startsWith('/api/v1/')) {
      throw const RunlineApiException('올바르지 않은 이미지 주소예요.');
    }
    return uri;
  }

  Future<Map<String, String>> _headers() async {
    final owner = session.userId;
    if (!await session.hasSession()) {
      throw const RunlineApiException('로그인 후 이용해주세요.', statusCode: 401);
    }
    if (owner != null && owner != session.userId) {
      throw const RunlineApiException(
        '계정이 변경되었어요. 다시 시도해주세요.',
        statusCode: 401,
      );
    }
    final token = session.accessToken;
    if (token == null || token.isEmpty) {
      throw const RunlineApiException('로그인 후 이용해주세요.', statusCode: 401);
    }
    return {'Authorization': 'Bearer $token'};
  }

  Future<Map<String, dynamic>> json(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
  }) async {
    _resetFollowAccount();
    final owner = session.userId;
    final followRevision = _followRevision;
    final request = http.Request(method, endpoint('/api/v1$path'));
    request.followRedirects = false;
    request.headers.addAll(await _headers());
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final response = await http.Response.fromStream(
      await _client.send(request).timeout(const Duration(seconds: 45)),
    );
    final result = response.statusCode == 204
        ? <String, dynamic>{}
        : _decode(response);
    if (session.isSignedIn && session.userId == owner) {
      if (method == 'GET') _readFollowState(path, result, followRevision);
      final follow = RegExp(r'^/users/([^/?#]+)/follow$').firstMatch(path);
      if (follow != null && (method == 'PUT' || method == 'DELETE')) {
        _publishFollow(
          Uri.decodeComponent(follow.group(1)!),
          result['isFollowing'] == true,
          result,
        );
      }
      if (method == 'PATCH' && path == '/me/profile') {
        notifyProfileChanged();
      }
      if ((method == 'POST' && path == '/feed/posts') ||
          ((method == 'PATCH' || method == 'DELETE') &&
              RegExp(r'^/feed/posts/[^/?#]+$').hasMatch(path))) {
        _postsRevision.value++;
      }
    }
    return result;
  }

  Future<Map<String, dynamic>> upload(
    String path,
    OptimizedUploadImage image,
  ) => uploadFile(
    path,
    image.bytes,
    filename: image.filename,
    contentType: image.contentType,
  );

  Future<Map<String, dynamic>> uploadFile(
    String path,
    Uint8List bytes, {
    required String filename,
    required String contentType,
  }) async {
    if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
      throw const RunlineApiException('파일은 1바이트~5MB까지 올릴 수 있어요.');
    }
    final owner = session.userId;
    final request = http.MultipartRequest('POST', endpoint('/api/v1$path'));
    request.followRedirects = false;
    request.headers.addAll(await _headers());
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: filename,
        contentType: MediaType.parse(contentType),
      ),
    );
    final response = await http.Response.fromStream(
      await _client.send(request).timeout(const Duration(seconds: 60)),
    );
    final result = _decode(response);
    if (path == '/me/avatar' && session.isSignedIn && session.userId == owner) {
      notifyProfileChanged();
    }
    return result;
  }

  Future<Uint8List> imageBytes(String path, {bool thumbnail = false}) async {
    var uri = endpoint(path);
    if (thumbnail && uri.path.startsWith('/api/v1/media/images/')) {
      uri = uri.replace(
        queryParameters: {...uri.queryParameters, 'variant': 'thumbnail'},
      );
    }
    final request = http.Request('GET', uri);
    request.followRedirects = false;
    request.headers.addAll(await _headers());
    final response = await http.Response.fromStream(
      await _client.send(request).timeout(const Duration(seconds: 30)),
    );
    if (response.statusCode != 200) {
      _decode(response);
      throw const RunlineApiException('사진을 불러오지 못했어요.');
    }
    return response.bodyBytes;
  }

  Future<Uint8List> fileBytes(String path) async {
    final request = http.Request('GET', endpoint(path));
    request.followRedirects = false;
    request.headers.addAll(await _headers());
    final response = await http.Response.fromStream(
      await _client.send(request).timeout(const Duration(seconds: 45)),
    );
    if (response.statusCode != 200) {
      _decode(response);
      throw const RunlineApiException('파일을 불러오지 못했어요.');
    }
    return response.bodyBytes;
  }

  Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> result;
    try {
      result =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw const RunlineApiException('서버 응답을 확인하지 못했어요.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = switch (response.statusCode) {
        401 => '로그인 후 이용해주세요.',
        403 => '이 작업을 수행할 권한이 없어요.',
        413 => '사진 용량이 너무 커요. 다른 사진을 선택해주세요.',
        503 => '이미지 업로드를 준비 중이에요. 잠시 후 다시 시도해주세요.',
        _ => result['error']?['message'] as String? ?? '요청을 처리하지 못했어요.',
      };
      throw RunlineApiException(
        message,
        statusCode: response.statusCode,
        code: result['error']?['code'] as String?,
      );
    }
    return result;
  }
}
