import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/money.dart';
import '../core/theme.dart';
import 'glass.dart';

/// Chillar — SpendSense's wallet buddy. A little green wallet with a coin
/// and cards peeking out, drawn entirely in code (no image assets).
enum BuddyMood { happy, excited, worried, thinking, sleepy }

class WalletBuddy extends StatefulWidget {
  final BuddyMood mood;
  final double size;
  final bool animate;

  /// Tests and screenshots turn idle animations off so frames settle.
  static bool animationsEnabled = true;

  const WalletBuddy({super.key, this.mood = BuddyMood.happy, this.size = 96, this.animate = true});

  @override
  State<WalletBuddy> createState() => _WalletBuddyState();
}

class _WalletBuddyState extends State<WalletBuddy> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));

  bool get _shouldAnimate =>
      widget.animate && WalletBuddy.animationsEnabled && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(WalletBuddy old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (_shouldAnimate) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
      _c.value = 0.25;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Chillar, your wallet buddy, looking ${widget.mood.name}',
      image: true,
      child: SizedBox.square(
        dimension: widget.size,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, _) => CustomPaint(painter: BuddyPainter(widget.mood, _c.value)),
          ),
        ),
      ),
    );
  }
}

class BuddyPainter extends CustomPainter {
  final BuddyMood mood;
  final double t;

  /// [face] draws only the wallet (no ground shadow / effects): used for the
  /// launcher icon.
  final bool iconMode;
  BuddyPainter(this.mood, this.t, {this.iconMode = false});

  static const bodyTop = Color(0xFF34D399);
  static const bodyBottom = Color(0xFF059669);
  static const bodyDark = Color(0xFF047857);
  static const ink = Color(0xFF1E1B4B);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 100;
    canvas.save();
    canvas.translate((size.width - 100 * s) / 2, (size.height - 100 * s) / 2);
    canvas.scale(s);

    final phase = t * 2 * math.pi;
    final sleepy = mood == BuddyMood.sleepy;
    final bob = iconMode ? 0.0 : math.sin(phase) * (sleepy ? 1.0 : 2.2);

    if (!iconMode) {
      final shrink = 1 - bob.abs() * 0.04;
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(50, 95), width: 54 * shrink, height: 6),
        Paint()..color = Colors.black.withValues(alpha: 0.12),
      );
    }

    canvas.save();
    canvas.translate(0, bob);

    _cards(canvas, phase);
    _arms(canvas, phase);
    _feet(canvas);
    _body(canvas);
    _flap(canvas);
    _face(canvas);
    if (!iconMode) _effects(canvas, phase);

    canvas.restore();
    canvas.restore();
  }

  void _cards(Canvas canvas, double phase) {
    void card(Offset c, double angle, Color color, Color stripe) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(angle);
      final r = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 34, height: 22),
        const Radius.circular(4),
      );
      canvas.drawRRect(r, Paint()..color = color);
      canvas.drawRect(const Rect.fromLTWH(-17, -5, 34, 4), Paint()..color = stripe);
      canvas.restore();
    }

    card(const Offset(36, 30), -0.22, const Color(0xFFF472B6), const Color(0xFFDB2777));
    card(const Offset(60, 31), 0.18, const Color(0xFF60A5FA), const Color(0xFF2563EB));

    // Gold rupee coin
    canvas.save();
    canvas.translate(50, 22);
    canvas.rotate(iconMode ? 0 : math.sin(phase) * 0.08);
    const r = 11.5;
    canvas.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.4, -0.5),
          colors: [Color(0xFFFDE68A), Color(0xFFF59E0B)],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
    );
    canvas.drawCircle(
      Offset.zero,
      r - 2.4,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFFB45309).withValues(alpha: 0.6),
    );
    _rupee(canvas, const Color(0xFFB45309));
    canvas.restore();
  }

  /// "₹" drawn with strokes so it never depends on a font glyph.
  void _rupee(Canvas canvas, Color color) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawLine(const Offset(-4, -5), const Offset(4, -5), p);
    canvas.drawLine(const Offset(-4, -2), const Offset(4, -2), p);
    final path = Path()
      ..moveTo(-4, -5)
      ..lineTo(-1, -5)
      ..quadraticBezierTo(3, -5, 3, -2)
      ..quadraticBezierTo(3, 1, -1, 1)
      ..lineTo(-3.5, 1)
      ..lineTo(3, 6);
    canvas.drawPath(path, p);
  }

  void _arms(Canvas canvas, double phase) {
    final waving = !iconMode && (mood == BuddyMood.happy || mood == BuddyMood.excited);
    final paint = Paint()..color = bodyBottom;
    final hand = Paint()..color = bodyTop;

    // Left arm (pivot at shoulder, extends left; positive angle raises it).
    final leftAngle = waving
        ? 0.95 + math.sin(phase * (mood == BuddyMood.excited ? 4 : 2)) * 0.35
        : (mood == BuddyMood.thinking ? 1.6 : -0.45);
    canvas.save();
    canvas.translate(17, 64);
    canvas.rotate(leftAngle);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-15, -3.6, 15, 7.2), const Radius.circular(3.6)),
      paint,
    );
    canvas.drawCircle(const Offset(-15, 0), 4.6, hand);
    canvas.restore();

    // Right arm, resting (mirrored).
    final rightAngle = mood == BuddyMood.excited && !iconMode ? -0.9 - math.sin(phase * 4) * 0.3 : 0.45;
    canvas.save();
    canvas.translate(84, 74);
    canvas.rotate(rightAngle);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, -3.6, 15, 7.2), const Radius.circular(3.6)), paint);
    canvas.drawCircle(const Offset(15, 0), 4.6, hand);
    canvas.restore();
  }

  void _feet(Canvas canvas) {
    final p = Paint()..color = bodyDark;
    canvas.drawOval(Rect.fromCenter(center: const Offset(36, 89), width: 15, height: 7), p);
    canvas.drawOval(Rect.fromCenter(center: const Offset(64, 89), width: 15, height: 7), p);
  }

  void _body(Canvas canvas) {
    final rect = const Rect.fromLTRB(12, 34, 88, 88);
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(20));
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [bodyTop, bodyBottom],
        ).createShader(rect),
    );
    // Gloss
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(17, 38, 60, 44), const Radius.circular(3)),
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );
    // Stitching
    final stitch = Path()..addRRect(rr.deflate(4.5));
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.38);
    for (final m in stitch.computeMetrics()) {
      for (double d = 0; d < m.length; d += 6) {
        canvas.drawPath(m.extractPath(d, d + 3), dash);
      }
    }
  }

  void _flap(Canvas canvas) {
    final rr = RRect.fromRectAndRadius(const Rect.fromLTRB(64, 50, 95, 70), const Radius.circular(10));
    canvas.drawRRect(rr.shift(const Offset(0, 1.5)), Paint()..color = Colors.black.withValues(alpha: 0.12));
    canvas.drawRRect(rr, Paint()..color = bodyDark);
    canvas.drawCircle(
      const Offset(85, 60),
      4.6,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.4, -0.4),
          colors: [Color(0xFFFDE68A), Color(0xFFD97706)],
        ).createShader(Rect.fromCircle(center: const Offset(85, 60), radius: 4.6)),
    );
  }

  double get _blink {
    if (iconMode) return 1;
    const start = 0.88, len = 0.06;
    if (t < start || t > start + len) return 1;
    return 1 - math.sin((t - start) / len * math.pi) * 0.92;
  }

  void _face(Canvas canvas) {
    const le = Offset(31, 58), re = Offset(51, 58);
    final inkPaint = Paint()..color = ink;
    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    if (mood == BuddyMood.sleepy) {
      for (final e in [le, re]) {
        canvas.drawArc(Rect.fromCenter(center: e, width: 11, height: 8), 0.2, math.pi - 0.4, false, stroke);
      }
    } else {
      final look = switch (mood) {
        BuddyMood.thinking => const Offset(1.1, -1.3),
        BuddyMood.worried => const Offset(0, 0.6),
        _ => const Offset(0.3, 0.2),
      };
      final eyeH = (mood == BuddyMood.excited ? 17.0 : 15.5) * _blink;
      for (final e in [le, re]) {
        canvas.drawOval(Rect.fromCenter(center: e, width: 13, height: eyeH), Paint()..color = Colors.white);
        if (_blink > 0.4) {
          final pc = e + look * 1.6;
          canvas.drawCircle(pc, mood == BuddyMood.excited ? 4.4 : 3.8, inkPaint);
          canvas.drawCircle(pc + const Offset(-1.3, -1.5), 1.4, Paint()..color = Colors.white);
          if (mood == BuddyMood.excited) {
            canvas.drawCircle(pc + const Offset(1.4, 1.2), 0.7, Paint()..color = Colors.white);
          }
        }
      }
    }

    // Brows
    final brow = Paint()
      ..color = ink.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    if (mood == BuddyMood.worried) {
      canvas.drawLine(const Offset(25, 49), const Offset(34, 46.5), brow);
      canvas.drawLine(const Offset(48, 46.5), const Offset(57, 49), brow);
    } else if (mood == BuddyMood.thinking) {
      canvas.drawLine(const Offset(46, 46), const Offset(56, 44.5), brow);
    }

    // Cheeks
    final blush = Paint()..color = const Color(0xFFFF9EBB).withValues(alpha: 0.8);
    canvas.drawOval(Rect.fromCenter(center: const Offset(22, 68), width: 9, height: 5.5), blush);
    canvas.drawOval(Rect.fromCenter(center: const Offset(60, 68), width: 9, height: 5.5), blush);

    // Mouth
    switch (mood) {
      case BuddyMood.happy:
      case BuddyMood.excited:
        final big = mood == BuddyMood.excited;
        final m = Path()
          ..moveTo(big ? 33 : 35, 69)
          ..quadraticBezierTo(41, big ? 82 : 78, big ? 49 : 47, 69)
          ..close();
        canvas.drawPath(m, Paint()..color = const Color(0xFF7F1D1D));
        canvas.save();
        canvas.clipPath(m);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(41, big ? 77 : 74.5), width: 9, height: 6),
          Paint()..color = const Color(0xFFFB7185),
        );
        canvas.restore();
      case BuddyMood.worried:
        final m = Path()
          ..moveTo(35, 74)
          ..quadraticBezierTo(38, 71, 41, 74)
          ..quadraticBezierTo(44, 77, 47, 74);
        canvas.drawPath(m, stroke);
      case BuddyMood.thinking:
        canvas.drawCircle(
          const Offset(44, 73),
          2.3,
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
      case BuddyMood.sleepy:
        canvas.drawPath(
          Path()
            ..moveTo(37, 72)
            ..quadraticBezierTo(41, 74.5, 45, 72),
          stroke,
        );
    }
  }

  void _effects(Canvas canvas, double phase) {
    switch (mood) {
      case BuddyMood.worried:
        final drop = Path()
          ..moveTo(15, 40)
          ..quadraticBezierTo(10.5, 47, 15, 49)
          ..quadraticBezierTo(19.5, 47, 15, 40);
        canvas.drawPath(drop, Paint()..color = const Color(0xFF7DD3FC));
        canvas.drawCircle(const Offset(13.8, 46.4), 0.9, Paint()..color = Colors.white);
      case BuddyMood.excited:
        for (final (o, k) in [(const Offset(7, 30), 0.0), (const Offset(93, 38), 1.7), (const Offset(88, 12), 3.1)]) {
          _sparkle(canvas, o, 4.5 * (0.65 + 0.35 * math.sin(phase * 2 + k)));
        }
      case BuddyMood.thinking:
        final p = Paint()..color = Colors.white.withValues(alpha: 0.9);
        final edge = Paint()
          ..color = AppTheme.violet.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8;
        for (final (o, r) in [(const Offset(78, 24), 2.2), (const Offset(84.5, 16), 3.0), (const Offset(92, 7), 4.0)]) {
          canvas.drawCircle(o, r, p);
          canvas.drawCircle(o, r, edge);
        }
      case BuddyMood.sleepy:
        for (final (i, o) in [(0, const Offset(72, 22)), (1, const Offset(82, 10))]) {
          final a = (0.5 + 0.5 * math.sin(phase + i * 1.5)).clamp(0.15, 1.0);
          final tp = TextPainter(
            text: TextSpan(
              text: 'z',
              style: TextStyle(
                fontSize: 9.0 + i * 4,
                fontWeight: FontWeight.w800,
                color: AppTheme.violet.withValues(alpha: a),
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, o);
        }
      case BuddyMood.happy:
        break;
    }
  }

  void _sparkle(Canvas canvas, Offset c, double r) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r);
    canvas.drawPath(p, Paint()..color = const Color(0xFFFBBF24));
  }

  @override
  bool shouldRepaint(BuddyPainter old) => old.t != t || old.mood != mood;
}

/// What Chillar says on the home screen.
class BuddyAdvice {
  final BuddyMood mood;
  final String message;
  const BuddyAdvice(this.mood, this.message);
}

class BuddyInputs {
  final DateTime now;
  final bool trackingOn;
  final bool hasTransactions;
  final int reviewCount;
  final int monthIncomePaise;
  final int monthExpensePaise;
  final int todayIncomePaise;
  final int todayExpensePaise;
  final bool hideAmounts;
  const BuddyInputs({
    required this.now,
    required this.trackingOn,
    required this.hasTransactions,
    this.reviewCount = 0,
    this.monthIncomePaise = 0,
    this.monthExpensePaise = 0,
    this.todayIncomePaise = 0,
    this.todayExpensePaise = 0,
    this.hideAmounts = false,
  });
}

String buddyGreeting(DateTime now) {
  final h = now.hour;
  if (h >= 5 && h < 12) return 'Good morning';
  if (h >= 12 && h < 17) return 'Good afternoon';
  if (h >= 17 && h < 22) return 'Good evening';
  return 'Hey, night owl';
}

BuddyAdvice buddyAdvice(BuddyInputs i) {
  final hi = buddyGreeting(i.now);
  String amt(int p) => i.hideAmounts ? '' : ' (${Money.compact(p)})';
  if (!i.trackingOn && !i.hasTransactions) {
    return BuddyAdvice(
      BuddyMood.thinking,
      "$hi! I'm Chillar, your wallet buddy. Turn on automatic tracking and I'll catch every payment for you.",
    );
  }
  if (i.reviewCount > 0) {
    final n = i.reviewCount;
    return BuddyAdvice(
      BuddyMood.thinking,
      'I spotted $n payment${n == 1 ? '' : 's'} I\'m not sure about. Can you take a quick look?',
    );
  }
  if (!i.hasTransactions) {
    return BuddyAdvice(
      BuddyMood.sleepy,
      '$hi! It\'s quiet in here… Add a payment or import past bank SMS to wake me up.',
    );
  }
  if (i.monthIncomePaise > 0 && i.monthExpensePaise > i.monthIncomePaise) {
    return BuddyAdvice(
      BuddyMood.worried,
      'Uh-oh, spending${amt(i.monthExpensePaise)} is ahead of income this month. Let\'s go easy for a few days.',
    );
  }
  if (i.todayIncomePaise > 0) {
    return BuddyAdvice(BuddyMood.excited, 'Money came in today${amt(i.todayIncomePaise)}! Nice one 🎉');
  }
  if (i.todayExpensePaise == 0) {
    return BuddyAdvice(BuddyMood.happy, '$hi! No spending yet today. Your wallet is smiling.');
  }
  return BuddyAdvice(
    BuddyMood.happy,
    i.hideAmounts
        ? '$hi! Steady and in control this month.'
        : '$hi! You\'ve spent ${Money.compact(i.monthExpensePaise)} this month. Steady and in control!',
  );
}

/// Buddy + glass speech bubble.
class BuddySays extends StatelessWidget {
  final BuddyMood mood;
  final String message;
  final double size;
  final Widget? action;
  final VoidCallback? onTap;
  const BuddySays({super.key, required this.mood, required this.message, this.size = 84, this.action, this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        WalletBuddy(mood: mood, size: size),
        const SizedBox(width: 6),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              radius: 20,
              onTap: onTap,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Chillar',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: cs.primary, letterSpacing: 0.4),
                  ),
                  const SizedBox(height: 2),
                  Text(message, key: const Key('buddy_message'), style: const TextStyle(height: 1.3)),
                  if (action != null) ...[const SizedBox(height: 8), action!],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
