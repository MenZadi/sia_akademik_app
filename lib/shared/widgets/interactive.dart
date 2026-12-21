import 'package:flutter/material.dart';

/// Pengganti [Card]: terangkat saat hover, menekan saat disentuh/diklik,
/// dan muncul halus saat pertama tampil.
/// Tanpa AnimationController/Timer, jadi tidak ada yang perlu di-dispose.
class AppCard extends StatefulWidget {
  const AppCard({
    super.key,
    required this.child,
    this.color,
    this.margin,
    this.shape,
    this.clipBehavior,
    this.lift = true,
    this.pressable = true,
    this.animateIn = true,
  });

  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry? margin;

  /// Jika [RoundedRectangleBorder], radius dan sisinya dipakai.
  final ShapeBorder? shape;
  final Clip? clipBehavior;

  /// Naik + bayangan saat hover.
  final bool lift;

  /// Mengecil sedikit saat ditekan.
  final bool pressable;

  /// Fade-in saat pertama tampil (matikan untuk item di daftar panjang).
  final bool animateIn;

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _hover = false;
  bool _down = false;
  Offset? _start;

  void _setHover(bool v) {
    if (_hover != v) setState(() => _hover = v);
  }

  void _setDown(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final shape = widget.shape;
    final BorderRadiusGeometry radius = shape is RoundedRectangleBorder
        ? shape.borderRadius
        : BorderRadius.circular(12);
    final side = shape is RoundedRectangleBorder &&
        shape.side != BorderSide.none
        ? shape.side
        : BorderSide(color: cs.outlineVariant);

    final active = widget.lift && _hover;
    final reduce = MediaQuery.disableAnimationsOf(context);
    Duration d(int ms) => reduce ? Duration.zero : Duration(milliseconds: ms);

    Widget w = Card(
      color: widget.color,
      margin: widget.margin,
      elevation: 0,
      clipBehavior: widget.clipBehavior ?? Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: active ? side.copyWith(color: cs.primary) : side,
      ),
      child: widget.child,
    );

    if (widget.lift) {
      w = TweenAnimationBuilder<double>(
        tween: Tween<double>(end: active ? 1 : 0),
        duration: d(160),
        curve: Curves.easeOutCubic,
        child: w,
        builder: (context, t, child) => Transform.translate(
          offset: Offset(0, -3 * t),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10 * t),
                  blurRadius: 16 * t,
                  offset: Offset(0, 6 * t),
                ),
              ],
            ),
            child: child,
          ),
        ),
      );
    }

    if (widget.pressable) {
      w = Listener(
        onPointerDown: (e) {
          _start = e.position;
          _setDown(true);
        },
        onPointerMove: (e) {
          // Jari bergeser = sedang menggulir, batalkan efek tekan.
          if (_down && _start != null && (e.position - _start!).distance > 12) {
            _setDown(false);
          }
        },
        onPointerUp: (_) => _setDown(false),
        onPointerCancel: (_) => _setDown(false),
        child: AnimatedScale(
          scale: _down ? 0.985 : 1,
          duration: d(100),
          curve: Curves.easeOut,
          child: w,
        ),
      );
    }

    w = MouseRegion(
      onEnter: (_) => _setHover(true),
      onExit: (_) => _setHover(false),
      child: w,
    );

    if (widget.animateIn) {
      w = TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: 1),
        duration: d(280),
        curve: Curves.easeOutCubic,
        child: w,
        builder: (context, v, child) => Opacity(
          opacity: v,
          child: Transform.translate(
            offset: Offset(0, 10 * (1 - v)),
            child: child,
          ),
        ),
      );
    }
    return w;
  }
}