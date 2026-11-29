import 'package:flutter/material.dart';

import '../../core/responsive/responsive.dart';

/// Full-bleed background band with centered, padded content.
class PageSection extends StatelessWidget {
  const PageSection({
    super.key,
    required this.child,
    this.background,
    this.verticalPadding,
  });

  final Widget child;
  final Color? background;
  final double? verticalPadding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: background,
      child: ContentContainer(
        verticalPadding: verticalPadding ??
            context.responsive<double>(compact: 48, medium: 64, expanded: 88),
        child: child,
      ),
    );
  }
}
