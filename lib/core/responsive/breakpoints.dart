import 'package:flutter/widgets.dart';

enum ScreenSize { compact, medium, expanded }

class Breakpoints {
  static const double medium = 600;
  static const double expanded = 1024;

  static ScreenSize fromWidth(double w) {
    if (w >= expanded) return ScreenSize.expanded;
    if (w >= medium) return ScreenSize.medium;
    return ScreenSize.compact;
  }
}

extension ResponsiveX on BuildContext {
  ScreenSize get screenSize =>
      Breakpoints.fromWidth(MediaQuery.sizeOf(this).width);
  bool get isCompact => screenSize == ScreenSize.compact;
  bool get isExpanded => screenSize == ScreenSize.expanded;
}