import 'package:flutter/widgets.dart';
import 'breakpoints.dart';

class ResponsiveBuilder extends StatelessWidget {
  const ResponsiveBuilder({
    super.key,
    required this.compact,
    this.medium,
    this.expanded,
  });

  final WidgetBuilder compact;
  final WidgetBuilder? medium;
  final WidgetBuilder? expanded;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      switch (Breakpoints.fromWidth(c.maxWidth)) {
        case ScreenSize.expanded:
          return (expanded ?? medium ?? compact)(context);
        case ScreenSize.medium:
          return (medium ?? compact)(context);
        case ScreenSize.compact:
          return compact(context);
      }
    });
  }
}

class MaxWidthBox extends StatelessWidget {
  const MaxWidthBox({super.key, required this.child, this.maxWidth = 960});
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}