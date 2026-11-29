import 'package:flutter/material.dart';

enum ScreenSize { compact, medium, expanded, large }

class Breakpoints {
  Breakpoints._();
  static const double medium = 600;
  static const double expanded = 1024;
  static const double large = 1440;
}

ScreenSize screenSizeOf(double width) {
  if (width >= Breakpoints.large) return ScreenSize.large;
  if (width >= Breakpoints.expanded) return ScreenSize.expanded;
  if (width >= Breakpoints.medium) return ScreenSize.medium;
  return ScreenSize.compact;
}

extension ResponsiveContext on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;
  ScreenSize get screenSize => screenSizeOf(screenWidth);
  bool get isMobile => screenSize == ScreenSize.compact;
  bool get isTabletUp => screenWidth >= Breakpoints.medium;
  bool get isDesktop => screenWidth >= Breakpoints.expanded;

  double get pageGutter => switch (screenSize) {
        ScreenSize.compact => 20,
        ScreenSize.medium => 32,
        ScreenSize.expanded => 48,
        ScreenSize.large => 64,
      };

  /// Respect the OS "reduce motion" setting.
  bool get reduceMotion => MediaQuery.disableAnimationsOf(this);

  /// Picks a value by screen size; falls back to the nearest smaller one.
  T responsive<T>({
    required T compact,
    T? medium,
    T? expanded,
    T? large,
  }) =>
      switch (screenSize) {
        ScreenSize.compact => compact,
        ScreenSize.medium => medium ?? compact,
        ScreenSize.expanded => expanded ?? medium ?? compact,
        ScreenSize.large => large ?? expanded ?? medium ?? compact,
      };
}

/// Centers content with a max width and responsive side padding.
class ContentContainer extends StatelessWidget {
  const ContentContainer({
    super.key,
    required this.child,
    this.maxWidth = 1200,
    this.verticalPadding = 0,
  });

  final Widget child;
  final double maxWidth;
  final double verticalPadding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.pageGutter,
            vertical: verticalPadding,
          ),
          child: child,
        ),
      ),
    );
  }
}
