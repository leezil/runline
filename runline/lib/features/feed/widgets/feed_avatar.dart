import 'package:flutter/material.dart';

import '../../../shared/media/runline_api.dart';
import '../../../shared/media/runline_image.dart';
import '../../../app/runline_tokens.dart';

class FeedAvatar extends StatelessWidget {
  const FeedAvatar({
    super.key,
    required this.name,
    this.avatarUrl,
    required this.api,
    this.radius = 24,
  });
  final String name;
  final String? avatarUrl;
  final RunlineApi api;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: context.tokens.avatarSoft,
      child: Center(
        child: Text(
          name.trim().isEmpty ? '러' : name.trim().characters.first,
          style: TextStyle(
            color: context.tokens.tint,
            fontWeight: FontWeight.w800,
            fontSize: radius * .75,
          ),
        ),
      ),
    );
    final url = Uri.tryParse(avatarUrl ?? '');
    Widget image = fallback;
    if (url != null && (avatarUrl ?? '').isNotEmpty) {
      if ((!url.hasScheme &&
              !url.hasAuthority &&
              url.path.startsWith('/api/v1/')) ||
          ((url.scheme == 'https' || url.scheme == 'http') &&
              url.hasAuthority &&
              api.baseUri.hasScheme &&
              api.baseUri.hasAuthority &&
              url.origin == api.baseUri.origin &&
              url.path.startsWith('/api/v1/'))) {
        image = RunlineImage(path: avatarUrl!, api: api);
      } else if (url.scheme == 'https' &&
          url.host.isNotEmpty &&
          url.userInfo.isEmpty) {
        // Public profile images must never receive a Runline Bearer token.
        image = Image.network(
          avatarUrl!,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        );
      }
    }
    return ClipOval(
      child: SizedBox.square(dimension: radius * 2, child: image),
    );
  }
}
