import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import '../theme/tokens.dart';
import 'look_fx.dart';

/// Shared motion tokens: enter slower than exit, springy press.
class Motion {
  static const enter = Duration(milliseconds: 460);
  static const exit = Duration(milliseconds: 280);
  static const press = Duration(milliseconds: 120);
  static const stagger = Duration(milliseconds: 55);
  static const ease = Curves.easeOutCubic;
  static const spring = Curves.elasticOut;
}

/// Slowly drifting neon aurora painted behind every space. One controller,
/// one RepaintBoundary; a still frame under reduced motion.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({super.key, required this.child, this.intensity = 1});
  final Widget child;
  final double intensity;

  /// Tests turn the endless drift off so frames can settle.
  static bool animate = true;
  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.reduceMotion ||
        !AuroraBackground.animate ||
        !context.lc.classic) {
      _t.stop();
    } else if (!_t.isAnimating) {
      _t.repeat();
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.lc;
    // Beast Mode: flat black. Level Up: stars behind, scanlines on top.
    if (c.beast) {
      return Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: c.bg),
          widget.child,
        ],
      );
    }
    if (c.arcade) {
      return Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: c.bg),
          const ArcadeStars(),
          widget.child,
          const Scanlines(),
        ],
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: c.bg),
        RepaintBoundary(
          child: CustomPaint(
            painter: _AuroraPainter(_t, c.aurora, c.dark, widget.intensity),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter(this.t, this.colors, this.dark, this.intensity)
    : super(repaint: t);
  final Animation<double> t;
  final List<Color> colors;
  final bool dark;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final a = t.value * 2 * math.pi;
    final alpha = (dark ? .20 : .55) * intensity;
    void blob(Offset c, double r, Color color) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    blob(
      Offset(w * (.10 + .08 * math.sin(a)), h * (.08 + .05 * math.cos(a))),
      w * .85,
      colors[0],
    );
    blob(
      Offset(w * (.95 + .07 * math.cos(a * 2)), h * (.38 + .08 * math.sin(a))),
      w * .75,
      colors[1],
    );
    blob(
      Offset(w * (.20 + .10 * math.cos(a)), h * (.92 + .04 * math.sin(a * 2))),
      w * .8,
      colors[2],
    );
  }

  @override
  bool shouldRepaint(_AuroraPainter old) =>
      old.dark != dark || old.colors != colors;
}

/// Springy scale-down while pressed. Wrap any tappable.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.scale = .96});
  final Widget child;
  final double scale;
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    if (context.reduceMotion) return widget.child;
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: _down ? Motion.press : const Duration(milliseconds: 420),
        curve: _down ? Curves.easeOut : Curves.elasticOut,
        child: widget.child,
      ),
    );
  }
}

/// Children rise and fade in one after another, once, when the screen
/// appears. Nothing is tied to scrolling; under reduced motion it is static.
class StaggerIn extends StatefulWidget {
  const StaggerIn({super.key, required this.children, this.offset = 18});
  final List<Widget> children;
  final double offset;
  @override
  State<StaggerIn> createState() => _StaggerInState();
}

class _StaggerInState extends State<StaggerIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Motion.enter + Motion.stagger * 8,
  );

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (context.reduceMotion) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: widget.children,
      );
    }
    final total = _c.duration!.inMilliseconds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          _Rise(
            animation: CurvedAnimation(
              parent: _c,
              curve: Interval(
                math.min(i, 8) * Motion.stagger.inMilliseconds / total,
                math.min(
                  1,
                  (math.min(i, 8) * Motion.stagger.inMilliseconds +
                          Motion.enter.inMilliseconds) /
                      total,
                ),
                curve: Motion.ease,
              ),
            ),
            offset: widget.offset,
            child: widget.children[i],
          ),
      ],
    );
  }
}

class _Rise extends AnimatedWidget {
  const _Rise({
    required Animation<double> animation,
    required this.child,
    required this.offset,
  }) : super(listenable: animation);
  final Widget child;
  final double offset;
  @override
  Widget build(BuildContext context) {
    final v = (listenable as Animation<double>).value;
    return Opacity(
      opacity: v.clamp(0, 1),
      child: Transform.translate(
        offset: Offset(0, (1 - v) * offset),
        child: child,
      ),
    );
  }
}

/// Text filled with a gradient (lime → cyan → rose by default).
class GradientText extends StatelessWidget {
  const GradientText(this.text, {super.key, this.style, this.colors});
  final String text;
  final TextStyle? style;
  final List<Color>? colors;
  @override
  Widget build(BuildContext context) {
    final c = context.lc;
    final cs =
        colors ??
        (c.dark
            ? const [Color(0xFFC6F135), Color(0xFF22D3EE), Color(0xFFFF4D7D)]
            : const [Color(0xFF4D7C0F), Color(0xFF0E7490), Color(0xFFD61F69)]);
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (r) => LinearGradient(colors: cs).createShader(r),
      child: Text(text, style: style),
    );
  }
}

/// Frosted glass panel (blur + tint + hairline border). Use for floating
/// chrome (nav bar, sheets), not for every card in a list.
class FrostedPanel extends StatelessWidget {
  const FrostedPanel({
    super.key,
    required this.child,
    this.radius = 28,
    this.padding = EdgeInsets.zero,
  });
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) {
    final c = context.lc;
    if (!c.classic) {
      // Loud looks: solid panel, no blur.
      return Container(
        padding: padding,
        decoration: BoxDecoration(
          color: c.arcade && c.dark ? const Color(0xFF000000) : c.bgElevated,
          borderRadius: BorderRadius.circular(c.smallRadius),
          border: c.beast
              ? Border.all(
                  color: c.dark ? c.border : const Color(0xFF0B0B0B),
                  width: c.dark ? 1 : 2,
                )
              : null,
          boxShadow: c.arcade
              ? LifeColors.pixelFrame(
                  3,
                  c.dark ? c.muted : const Color(0xFF000000),
                )
              : null,
        ),
        child: child,
      );
    }
    final br = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: c.dark ? .45 : .12),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: br,
              color: c.dark
                  ? const Color(0xB314161F)
                  : Colors.white.withValues(alpha: .72),
              border: Border.all(color: c.border),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
