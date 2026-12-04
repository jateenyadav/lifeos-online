import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../theme/look_shapes.dart';
import '../theme/tokens.dart';
import 'motion.dart';

/// Motion and decoration for Beast Mode and Level Up (docs/design/LOOKS.md
/// §1-§2). Everything here is off in Classic, and still under reduced motion
/// (system setting or the in-app switch) and in tests.

/// Endless decoration (marquee, stars, stripes, sprite) may run.
bool loopsOn(BuildContext context) =>
    AuroraBackground.animate && !context.reduceMotion;

/// Content on a solid accent (Beast lime card, Level Up pink card): text and
/// muted colours switch to [ink] so every child stays readable.
Widget onAccent(BuildContext context, Color ink, Widget child) {
  final theme = Theme.of(context);
  final c = context.lc;
  final muted = ink.withValues(alpha: .78);
  return Theme(
    data: theme.copyWith(
      textTheme: theme.textTheme.apply(bodyColor: ink, displayColor: ink),
      iconTheme: theme.iconTheme.copyWith(color: ink),
      extensions: [c.copyWith(text: ink, muted: muted, border: muted)],
    ),
    child: DefaultTextStyle.merge(
      style: TextStyle(color: ink),
      child: IconTheme.merge(
        data: IconThemeData(color: ink),
        child: child,
      ),
    ),
  );
}

/// A whole number that counts up (ease-out, ~1.2 s) when it first appears.
/// Instant in Classic and under reduced motion.
class CountUp extends StatelessWidget {
  const CountUp(
    this.value, {
    super.key,
    this.style,
    this.format,
    this.textKey,
    this.textAlign,
  });
  final int value;
  final TextStyle? style;
  final String Function(int)? format;
  final Key? textKey;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final f = format ?? (int v) => '$v';
    Text text(int v) => Text(
      f(v),
      key: textKey,
      style: style,
      textAlign: textAlign,
      semanticsLabel: f(value),
    );
    if (context.lc.classic || context.reduceMotion) return text(value);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 1200),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => text(v.round()),
    );
  }
}

/// Celebration: confetti from [context]'s widget and a word that rises and
/// fades (Beast: lime/orange/white squares; Level Up: pixel squares, no
/// rotation). Nothing in Classic or under reduced motion.
void celebrate(BuildContext context, String word) {
  final c = context.lc;
  if (c.classic || context.reduceMotion) return;
  final box = context.findRenderObject();
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (box is! RenderBox || !box.attached || overlay == null) return;
  final origin = box.localToGlobal(box.size.center(Offset.zero));
  final top = box.localToGlobal(Offset(box.size.width / 2, 0));
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Celebration(
      origin: origin,
      top: top,
      word: word,
      colors: c.arcade
          ? const [
              LifeColors.pixelYellow,
              LifeColors.pixelPink,
              LifeColors.pixelCyan,
              LifeColors.pixelGreen,
            ]
          // Light: black squares instead of white ones, so they show.
          : [
              LifeColors.lime,
              LifeColors.hotOrange,
              c.dark ? const Color(0xFFFFFFFF) : const Color(0xFF0B0B0B),
            ],
      pixel: c.arcade,
      wordStyle: TextStyle(
        // The overlay has no Material: without this the word gets Flutter's
        // yellow "missing text style" underline.
        decoration: TextDecoration.none,
        fontFamily: c.displayFont,
        fontSize: c.arcade ? 13 : 26,
        color: c.dark
            ? (c.arcade ? LifeColors.pixelYellow : LifeColors.lime)
            : c.text,
        shadows: c.arcade
            ? const [Shadow(color: LifeColors.pixelPink, offset: Offset(2, 2))]
            : c.dark
            ? const [Shadow(color: Color(0x99000000), blurRadius: 10)]
            // Beast light: black word with a hard lime shadow.
            : const [Shadow(color: LifeColors.lime, offset: Offset(3, 3))],
      ),
      onDone: () => entry.remove(),
    ),
  );
  overlay.insert(entry);
  SemanticsService.sendAnnouncement(
    View.of(context),
    word,
    Directionality.of(context),
  );
}

class _Particle {
  _Particle(math.Random r, this.color, bool pixel)
    : angle = r.nextDouble() * math.pi * 2,
      speed = 4 + r.nextDouble() * 7,
      size = pixel ? 6 : 4 + r.nextDouble() * 6,
      spin = r.nextDouble() * 6;
  final double angle;
  final double speed;
  final double size;
  final double spin;
  final Color color;
}

class _Celebration extends StatefulWidget {
  const _Celebration({
    required this.origin,
    required this.top,
    required this.word,
    required this.colors,
    required this.pixel,
    required this.wordStyle,
    required this.onDone,
  });
  final Offset origin;
  final Offset top;
  final String word;
  final List<Color> colors;
  final bool pixel;
  final TextStyle wordStyle;
  final VoidCallback onDone;
  @override
  State<_Celebration> createState() => _CelebrationState();
}

class _CelebrationState extends State<_Celebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward().whenComplete(widget.onDone);
  late final List<_Particle> _parts = () {
    final r = math.Random();
    return [
      for (var i = 0; i < 70; i++)
        _Particle(r, widget.colors[i % widget.colors.length], widget.pixel),
    ];
  }();

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _ConfettiPainter(
                _t,
                _parts,
                widget.origin,
                widget.pixel,
              ),
            ),
          ),
        ),
        AnimatedBuilder(
          animation: _t,
          builder: (context, child) {
            final k = Curves.easeOutCubic.transform(
              (_t.value / .75).clamp(0.0, 1.0),
            );
            return Positioned(
              left: widget.top.dx - 120,
              width: 240,
              top: widget.top.dy - 34 - 70 * k,
              child: Opacity(opacity: (1 - k).clamp(0.0, 1.0), child: child),
            );
          },
          child: Text(
            widget.word,
            textAlign: TextAlign.center,
            style: widget.wordStyle,
          ),
        ),
      ],
    ),
  );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t, this.parts, this.origin, this.pixel)
    : super(repaint: t);
  final Animation<double> t;
  final List<_Particle> parts;
  final Offset origin;
  final bool pixel;

  @override
  void paint(Canvas canvas, Size size) {
    // Same physics as the board: ~84 frames, gravity .25, x drag .985.
    final f = t.value * 84;
    final drag = (1 - math.pow(.985, f)) / (1 - .985);
    final life = (1 - t.value).clamp(0.0, 1.0);
    final paint = Paint();
    for (final p in parts) {
      final vx = math.cos(p.angle) * p.speed;
      final vy = math.sin(p.angle) * p.speed - 4;
      final x = origin.dx + vx * drag;
      final y = origin.dy + vy * f + .25 * f * (f + 1) / 2;
      paint.color = p.color.withValues(alpha: life);
      if (pixel) {
        // Pixel confetti: snapped to a 2 px grid, never rotated.
        canvas.drawRect(
          Rect.fromLTWH(
            (x / 2).roundToDouble() * 2,
            (y / 2).roundToDouble() * 2,
            p.size,
            p.size,
          ),
          paint,
        );
      } else {
        canvas
          ..save()
          ..translate(x, y)
          ..rotate(p.spin + f * .1)
          ..drawRect(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size,
              height: p.size * .5,
            ),
            paint,
          )
          ..restore();
      }
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}

/// Level Up: a full-width "LEVEL UP! LVL N" banner that slides in for ~2 s.
void showLevelUp(BuildContext context, int level) {
  final c = context.lc;
  if (!c.arcade) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  final reduce = context.reduceMotion;
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _LevelUpBanner(
      level: level,
      reduce: reduce,
      onDone: () => entry.remove(),
    ),
  );
  overlay.insert(entry);
  SemanticsService.sendAnnouncement(
    View.of(context),
    'Level up! Level $level',
    Directionality.of(context),
  );
}

class _LevelUpBanner extends StatefulWidget {
  const _LevelUpBanner({
    required this.level,
    required this.reduce,
    required this.onDone,
  });
  final int level;
  final bool reduce;
  final VoidCallback onDone;
  @override
  State<_LevelUpBanner> createState() => _LevelUpBannerState();
}

class _LevelUpBannerState extends State<_LevelUpBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..forward().whenComplete(widget.onDone);

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top + 12;
    return AnimatedBuilder(
      animation: _t,
      builder: (context, child) {
        final v = _t.value;
        // In over 0.25 s (8 steps), hold, out over the last 0.25 s.
        final inK = const StepCurve(8).transform((v / .1).clamp(0.0, 1.0));
        final outK = const StepCurve(
          8,
        ).transform(((v - .9) / .1).clamp(0.0, 1.0));
        final dx = widget.reduce ? 0.0 : (1 - inK) - outK;
        return Positioned(
          top: top,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: FractionalTranslation(
              translation: Offset(dx, 0),
              child: Opacity(
                opacity: widget.reduce && v > .9 ? 0 : 1,
                child: child,
              ),
            ),
          ),
        );
      },
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          decoration: BoxDecoration(
            color: LifeColors.pixelPink,
            boxShadow: LifeColors.pixelFrame(4),
          ),
          child: Text(
            'LEVEL UP! LVL ${widget.level}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'PressStart2P',
              fontSize: 14,
              height: 1.4,
              color: LifeColors.pixelYellow,
              shadows: [Shadow(color: Color(0xFF000000), offset: Offset(2, 2))],
            ),
          ),
        ),
      ),
    );
  }
}

/// Beast Mode: slow outlined marquee of big words behind a header.
class BeastMarquee extends StatefulWidget {
  const BeastMarquee({super.key, this.size = 96});
  final double size;
  static const words = 'NO ZERO DAYS · SHOW UP · ONE MORE REP · ';
  @override
  State<BeastMarquee> createState() => _BeastMarqueeState();
}

class _BeastMarqueeState extends State<BeastMarquee>
    with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 22),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (loopsOn(context)) {
      if (!_t.isAnimating) _t.repeat();
    } else {
      _t.stop();
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: 'Anton',
      fontSize: widget.size,
      height: 1,
      foreground: Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = context.lc.dark
            ? const Color(0xFF2A2A2A)
            : const Color(0xFFD6D6CC),
    );
    final painter = TextPainter(
      text: TextSpan(text: BeastMarquee.words, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final w = painter.width;
    return ExcludeSemantics(
      child: IgnorePointer(
        child: ClipRect(
          child: OverflowBox(
            alignment: Alignment.centerLeft,
            maxWidth: double.infinity,
            child: AnimatedBuilder(
              animation: _t,
              builder: (context, child) => Transform.translate(
                offset: Offset(-w * _t.value, 0),
                child: child,
              ),
              child: RepaintBoundary(
                child: Text(
                  BeastMarquee.words * 3,
                  maxLines: 1,
                  softWrap: false,
                  textScaler: TextScaler.noScaling,
                  style: style,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Beast Mode: animated black diagonal stripes (login hero corner).
class BeastStripes extends StatefulWidget {
  const BeastStripes({super.key, this.color = const Color(0xFF0B0B0B)});
  final Color color;
  @override
  State<BeastStripes> createState() => _BeastStripesState();
}

class _BeastStripesState extends State<BeastStripes>
    with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (loopsOn(context)) {
      if (!_t.isAnimating) _t.repeat();
    } else {
      _t.stop();
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(painter: _StripePainter(_t, widget.color)),
    ),
  );
}

class _StripePainter extends CustomPainter {
  _StripePainter(this.t, this.color) : super(repaint: t);
  final Animation<double> t;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    const period = 22.0, band = 10.0;
    final p = Paint()..color = color;
    canvas.clipRect(Offset.zero & size);
    final shift = t.value * period;
    for (
      var x = -size.height - period + shift;
      x < size.width + period;
      x += period
    ) {
      canvas.drawPath(
        Path()
          ..moveTo(x, size.height)
          ..lineTo(x + band, size.height)
          ..lineTo(x + band + size.height, 0)
          ..lineTo(x + size.height, 0)
          ..close(),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_StripePainter old) => old.color != color;
}

/// Level Up backdrop: twinkling star dots (stepped, 1 repaint a second).
class ArcadeStars extends StatefulWidget {
  const ArcadeStars({super.key});
  @override
  State<ArcadeStars> createState() => _ArcadeStarsState();
}

class _ArcadeStarsState extends State<ArcadeStars> {
  final _phase = ValueNotifier<int>(0);
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (loopsOn(context)) {
      _timer ??= Timer.periodic(
        const Duration(seconds: 1),
        (_) => _phase.value = 1 - _phase.value,
      );
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        painter: _StarPainter(_phase, light: !context.lc.dark),
        size: Size.infinite,
      ),
    ),
  );
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.phase, {this.light = false}) : super(repaint: phase);
  final ValueNotifier<int> phase;

  /// Light mode: small lavender (#C9BFFF) pixels instead of white ones.
  final bool light;
  static final _stars = () {
    final r = math.Random(7);
    return [
      for (var i = 0; i < 46; i++) (r.nextDouble(), r.nextDouble(), i % 2),
    ];
  }();
  @override
  void paint(Canvas canvas, Size size) {
    final on = Paint()
      ..color = light ? const Color(0xFFC9BFFF) : const Color(0xCCFFFFFF);
    final dim = Paint()
      ..color = light ? const Color(0x66C9BFFF) : const Color(0x40FFFFFF);
    for (final (x, y, group) in _stars) {
      canvas.drawRect(
        Rect.fromLTWH(
          (x * size.width).roundToDouble(),
          (y * size.height).roundToDouble(),
          2,
          2,
        ),
        group == phase.value ? on : dim,
      );
    }
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.light != light;
}

/// Level Up: faint CRT scanlines over everything (static, never repaints).
class Scanlines extends StatelessWidget {
  const Scanlines({super.key});
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _ScanPainter(
            // Light: rgba(26, 16, 64, .05) (LOOKS.md §1b).
            context.lc.dark ? const Color(0x1A000000) : const Color(0x0D1A1040),
          ),
          size: Size.infinite,
        ),
      ),
    ),
  );
}

class _ScanPainter extends CustomPainter {
  const _ScanPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    for (var y = 0.0; y < size.height; y += 4) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 2), p);
    }
  }

  @override
  bool shouldRepaint(_ScanPainter old) => old.color != color;
}

/// Level Up: the small pixel lifter (16 × 16) that hops in two steps.
class PixelLifter extends StatefulWidget {
  const PixelLifter({super.key, this.size = 64});
  final double size;
  @override
  State<PixelLifter> createState() => _PixelLifterState();
}

class _PixelLifterState extends State<PixelLifter> {
  final _up = ValueNotifier<bool>(false);
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (loopsOn(context)) {
      _timer ??= Timer.periodic(
        const Duration(milliseconds: 300),
        (_) => _up.value = !_up.value,
      );
    } else {
      _timer?.cancel();
      _timer = null;
      _up.value = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _up.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Pixel lifter',
    child: SizedBox(
      width: widget.size,
      height: widget.size + widget.size / 8,
      child: ValueListenableBuilder<bool>(
        valueListenable: _up,
        builder: (context, up, child) => Transform.translate(
          offset: Offset(0, up ? 0 : widget.size / 8),
          child: child,
        ),
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: const _LifterPainter(),
        ),
      ),
    ),
  );
}

class _LifterPainter extends CustomPainter {
  const _LifterPainter();
  static const _rects = [
    (5, 1, 6, 5, 0xFFFFD9A8),
    (5, 1, 6, 2, 0xFF5A3A1A),
    (6, 4, 1, 1, 0xFF000000),
    (9, 4, 1, 1, 0xFF000000),
    (4, 6, 8, 5, 0xFFFF2E88),
    (1, 7, 3, 2, 0xFFFFD9A8),
    (12, 7, 3, 2, 0xFFFFD9A8),
    (0, 6, 2, 4, 0xFF555555),
    (14, 6, 2, 4, 0xFF555555),
    (5, 11, 2, 4, 0xFF2E6BFF),
    (9, 11, 2, 4, 0xFF2E6BFF),
  ];
  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 16;
    for (final (x, y, w, h, color) in _rects) {
      canvas.drawRect(
        Rect.fromLTWH(x * u, y * u, w * u, h * u),
        Paint()..color = Color(color),
      );
    }
  }

  @override
  bool shouldRepaint(_LifterPainter old) => false;
}
