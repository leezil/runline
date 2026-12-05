import 'package:flutter/material.dart';

import '../../app/app_strings.dart';

/// 시안에는 있지만 아직 기능이 연결되지 않은 버튼을 눌렀을 때의 안내.
void showComingSoon(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(context.tr('준비 중이에요')),
        duration: Duration(milliseconds: 1800),
      ),
    );
}
