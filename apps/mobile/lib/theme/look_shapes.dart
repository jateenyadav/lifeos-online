import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Beast Mode button: a parallelogram leaning like italic type
/// (CSS `skew(-6deg)`), drawn inside its own bounds.
class SkewBorder extends OutlinedBorder {
  const SkewBorder({super.side, this.degrees = 6});
  final double degrees;

  double _dx(Rect r) => math.tan(degrees * math.pi / 180) * r.height;

  Path _path(Rect r) {
    final dx = _dx(r).clamp(0.0, r.width / 4);
    return Path()
      ..moveTo(r.left + dx, r.top)
      ..lineTo(r.right, r.top)
      ..lineTo(r.right - dx, r.bottom)
      ..lineTo(r.left, r.bottom)
      ..close();
  }

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect.deflate(side.width));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width == 0) return;
    canvas.drawPath(
      _path(rect.deflate(side.width / 2)),
      side.toPaint()..strokeJoin = StrokeJoin.miter,
    );
  }

  @override
  ShapeBorder scale(double t) =>
      SkewBorder(side: side.scale(t), degrees: degrees);

  @override
  OutlinedBorder copyWith({BorderSide? side}) =>
      SkewBorder(side: side ?? this.side, degrees: degrees);
}

/// Level Up pixel frame: hard black edges with notched corners and an inner
/// bevel (bottom-right, or top-left while pressed), all inside the bounds.
class PixelBorder extends OutlinedBorder {
  const PixelBorder({
    super.side = BorderSide.none,
    this.frame = 3,
    this.bevel = 4,
    this.pressed = false,
    this.frameColor = const Color(0xFF000000),
    this.bevelColor = const Color(0x52000000),
  });
  final double frame;
  final double bevel;
  final bool pressed;
  final Color frameColor;
  final Color bevelColor;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(frame);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRect(rect.deflate(frame));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRect(rect.deflate(frame));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final f = frame;
    final edge = Paint()..color = frameColor;
    final inner = rect.deflate(f);
    canvas
      ..drawRect(Rect.fromLTWH(inner.left, rect.top, inner.width, f), edge)
      ..drawRect(Rect.fromLTWH(inner.left, inner.bottom, inner.width, f), edge)
      ..drawRect(Rect.fromLTWH(rect.left, inner.top, f, inner.height), edge)
      ..drawRect(Rect.fromLTWH(inner.right, inner.top, f, inner.height), edge);
    if (bevel <= 0) return;
    final b = Paint()..color = bevelColor;
    if (pressed) {
      canvas
        ..drawRect(Rect.fromLTWH(inner.left, inner.top, inner.width, bevel), b)
        ..drawRect(
          Rect.fromLTWH(
            inner.left,
            inner.top + bevel,
            bevel,
            inner.height - bevel,
          ),
          b,
        );
    } else {
      canvas
        ..drawRect(
          Rect.fromLTWH(inner.left, inner.bottom - bevel, inner.width, bevel),
          b,
        )
        ..drawRect(
          Rect.fromLTWH(
            inner.right - bevel,
            inner.top,
            bevel,
            inner.height - bevel,
          ),
          b,
        );
    }
  }

  @override
  ShapeBorder scale(double t) => PixelBorder(
    frame: frame * t,
    bevel: bevel * t,
    pressed: pressed,
    frameColor: frameColor,
    bevelColor: bevelColor,
  );

  @override
  OutlinedBorder copyWith({BorderSide? side}) => PixelBorder(
    side: side ?? this.side,
    frame: frame,
    bevel: bevel,
    pressed: pressed,
    frameColor: frameColor,
    bevelColor: bevelColor,
  );
}

/// Step easing for Level Up animations (CSS `steps(n)`).
class StepCurve extends Curve {
  const StepCurve(this.steps);
  final int steps;
  @override
  double transformInternal(double t) =>
      t >= 1 ? 1 : (t * steps).floor() / steps;
}
