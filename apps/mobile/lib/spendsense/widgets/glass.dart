import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Soft colourful backdrop that every page sits on. Painted with radial
/// gradients (no blur pass), so it is cheap enough to sit behind each route.
class AppBackdrop extends StatelessWidget {
  final Widget child;
  const AppBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return CustomPaint(painter: _BackdropPainter(dark), child: child);
  }
}

class _BackdropPainter extends CustomPainter {
  final bool dark;
  _BackdropPainter(this.dark);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark ? AppTheme.palette.groundDark : AppTheme.palette.groundLight,
        ).createShader(rect),
    );
    void blob(Offset c, double r, Color color) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    final w = size.width, h = size.height;
    final a = dark ? 0.42 : 0.55;
    blob(Offset(w * 0.05, h * 0.06), w * 0.75, AppTheme.violet.withValues(alpha: a * 0.7));
    blob(Offset(w * 1.0, h * 0.22), w * 0.7, AppTheme.sky.withValues(alpha: a * 0.6));
    blob(Offset(w * 0.15, h * 0.62), w * 0.7, AppTheme.mint.withValues(alpha: a * 0.45));
    blob(Offset(w * 0.95, h * 0.9), w * 0.8, AppTheme.pink.withValues(alpha: a * 0.45));
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.dark != dark;
}

/// Frosted-glass surface: blur of whatever is behind + translucent tint +
/// hairline light border.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final Color? tint;
  final double blur;
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 24,
    this.onTap,
    this.tint,
    this.blur = 16,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final br = BorderRadius.circular(radius);
    final base = tint ?? (dark ? Colors.white : Colors.white);
    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = InkWell(borderRadius: br, onTap: onTap, child: content);
    }
    return ClipRRect(
      borderRadius: br,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: br,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: dark
                  ? [base.withValues(alpha: 0.11), base.withValues(alpha: 0.04)]
                  : [base.withValues(alpha: 0.78), base.withValues(alpha: 0.48)],
            ),
            border: Border.all(
              color: dark ? Colors.white.withValues(alpha: 0.12) : Colors.white.withValues(alpha: 0.85),
            ),
          ),
          child: Material(type: MaterialType.transparency, child: content),
        ),
      ),
    );
  }
}

/// Vivid gradient card with glossy highlights (used for the balance hero).
class GradientGlass extends StatelessWidget {
  final Widget child;
  final List<Color>? _colors;
  List<Color> get colors => _colors ?? AppTheme.heroGradient;
  final EdgeInsetsGeometry padding;
  const GradientGlass({super.key, required this.child, List<Color>? colors, this.padding = const EdgeInsets.all(20)})
    : _colors = colors;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(28);
    return Container(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: [
          BoxShadow(color: colors.first.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 10)),
        ],
      ),
      child: ClipRRect(
        borderRadius: br,
        child: CustomPaint(
          painter: _GlossPainter(colors),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class _GlossPainter extends CustomPainter {
  final List<Color> colors;
  _GlossPainter(this.colors);
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(rect),
    );
    final glow = Paint()..color = Colors.white.withValues(alpha: 0.10);
    canvas.drawCircle(Offset(size.width * 0.92, size.height * 0.05), size.width * 0.38, glow);
    canvas.drawCircle(Offset(size.width * 0.78, size.height * 1.05), size.width * 0.28, glow);
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(size.width * 0.55, 0)
        ..quadraticBezierTo(size.width * 0.25, size.height * 0.25, 0, size.height * 0.55)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.07),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(0.5), const Radius.circular(28)),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = Colors.white.withValues(alpha: 0.22),
    );
  }

  @override
  bool shouldRepaint(_GlossPainter old) => old.colors != colors;
}

/// Small frosted pill (used inside the hero card and for chips).
class GlassPill extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const GlassPill({super.key, required this.child, this.padding = const EdgeInsets.all(12)});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: child,
    );
  }
}

/// Puts [AppBackdrop] behind every page and delegates the actual animation.
class BackdropPageTransitionsBuilder extends PageTransitionsBuilder {
  final PageTransitionsBuilder inner;
  const BackdropPageTransitionsBuilder([this.inner = const FadeForwardsPageTransitionsBuilder()]);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => inner.buildTransitions(route, context, animation, secondaryAnimation, AppBackdrop(child: child));
}
