import 'package:flutter/material.dart';

import '../../app/app_spacing.dart';
import '../../app/runline_tokens.dart';

class StatMetric extends StatelessWidget {
  const StatMetric({super.key, required this.label, required this.value, this.unit});

  final String label;
  final String value;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: t.secondary, fontSize: 13)),
        const SizedBox(height: AppSpacing.xxs),
        RichText(
          text: TextSpan(
            text: value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: t.label,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            children: [
              if (unit != null)
                TextSpan(
                  text: ' $unit',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: t.secondary),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
