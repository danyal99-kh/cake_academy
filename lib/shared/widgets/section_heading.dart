import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

class SectionHeading extends StatelessWidget {
  const SectionHeading({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.center = false,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final align = center ? CrossAxisAlignment.center : CrossAxisAlignment.start;
    final textAlign = center ? TextAlign.center : TextAlign.start;
    return Column(
      crossAxisAlignment: align,
      children: [
        if (eyebrow != null) ...[
          Text(eyebrow!,
              style: t.titleSmall?.copyWith(color: AppColors.muted),
              textAlign: textAlign),
          const SizedBox(height: 4),
        ],
        Semantics(
          header: true,
          child: Text(title, style: t.headlineMedium, textAlign: textAlign),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(subtitle!, style: t.bodyLarge, textAlign: textAlign),
        ],
      ],
    );
  }
}
