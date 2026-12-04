import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/look_shapes.dart';
import '../../theme/tokens.dart';
import '../../widgets/ui.dart';
import '../data/catalog.dart';
import '../gym_controller.dart';

/// Gym accent (nav pill, rings, small highlights).
const gymColor = LifeColors.gym;

/// The Gym accent in the current look (Beast lime, Level Up cyan).
Color gymAccent(BuildContext context) => context.lc.tone(gymColor);

Color gymInk(BuildContext context) => !context.lc.classic
    ? context.lc.ink(gymAccent(context))
    : context.lc.dark
    ? gymColor
    : Color.lerp(gymColor, Colors.black, .35)!;

String fmtInt(num v) {
  final s = v.round().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0 && s[i - 1] != '-') b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

String fmt1(num v) {
  final r = (v * 10).round() / 10;
  return r == r.roundToDouble() ? r.toStringAsFixed(0) : r.toStringAsFixed(1);
}

/// Animated progress ring (still under reduced motion).
class GymRing extends StatelessWidget {
  const GymRing({
    super.key,
    required this.value,
    required this.color,
    this.size = 96,
    this.stroke = 10,
    this.child,
  });
  final double value;
  final Color color;
  final double size;
  final double stroke;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    final lc = context.lc;
    // Light: Beast ring track #E2E2DA; Level Up keeps its black track.
    final track = lc.arcade
        ? const Color(0xFF000000)
        : lc.dark
        ? lc.border
        : const Color(0xFFE2E2DA);
    final arc = lc.tone(color);
    // Level Up: thicker black track, butt caps, fills in 12 steps.
    final width = lc.arcade ? stroke + 2 : stroke;
    Widget ring(double t) => CustomPaint(
      size: Size.square(size),
      painter: _RingPainter(
        t,
        arc,
        track,
        width,
        look: lc.look,
        edge: lc.beast && !lc.dark,
      ),
      child: SizedBox.square(
        dimension: size,
        child: Padding(
          padding: EdgeInsets.all(stroke + 4),
          child: Center(
            child: child == null
                ? null
                : FittedBox(fit: BoxFit.scaleDown, child: child),
          ),
        ),
      ),
    );
    if (context.reduceMotion) return ring(v);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: v),
      duration: Duration(milliseconds: lc.classic ? 900 : 1600),
      curve: lc.arcade
          ? const StepCurve(12)
          : lc.beast
          ? const Cubic(.2, .9, .2, 1)
          : Curves.easeOutCubic,
      builder: (context, t, _) => ring(t),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(
    this.t,
    this.color,
    this.track,
    this.stroke, {
    this.look = Look.classic,
    this.edge = false,
  });

  /// Beast light: a thin black edge round the lime arc, so it reads on
  /// white.
  final bool edge;
  final double t;
  final Color color;
  final Color track;
  final double stroke;
  final Look look;
  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(r, 0, math.pi * 2, false, base);
    if (t <= 0) return;
    if (look != Look.classic) {
      if (edge) {
        canvas.drawArc(
          r,
          -math.pi / 2,
          math.pi * 2 * t,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke + 3
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFF0B0B0B),
        );
      }
      // Solid arc: lime with round caps (Beast), cyan with butt caps (Level Up).
      canvas.drawArc(
        r,
        -math.pi / 2,
        math.pi * 2 * t,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = look == Look.arcade ? StrokeCap.butt : StrokeCap.round
          ..color = color,
      );
      return;
    }
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: math.pi * 1.5,
        colors: [color.withValues(alpha: .6), color],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(r);
    canvas.drawArc(r, -math.pi / 2, math.pi * 2 * t, false, p);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.t != t ||
      old.color != color ||
      old.track != track ||
      old.look != look ||
      old.edge != edge;
}

/// Thin horizontal bar (food vs target). Never red (§6).
class GymBar extends StatelessWidget {
  const GymBar({super.key, required this.value, required this.color});
  final double value;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    final lc = context.lc;
    if (!lc.classic) return _look(context, lc, v);
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 10,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: context.lc.border),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: v,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color.withValues(alpha: .7), color],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Beast: lime → yellow gradient, fills on first view. Level Up: black
  /// track with green pixel segments, fills in 10 steps. A neutral (muted)
  /// colour stays flat grey (food over target, §6).
  Widget _look(BuildContext context, LifeColors lc, double v) {
    final neutral = color == lc.muted;
    Widget bar(double t) {
      final Decoration fill;
      if (neutral) {
        fill = BoxDecoration(
          color: lc.muted,
          borderRadius: BorderRadius.circular(lc.beast ? 4 : 0),
        );
      } else if (lc.beast) {
        fill = BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          // Lime → yellow: food bars must never look red (GYM.md §6).
          gradient: const LinearGradient(
            colors: [LifeColors.lime, Color(0xFFFFE600)],
          ),
          // Light: a black edge, so the lime reads on the pale track.
          border: Border.fromBorderSide(lc.fillEdge.copyWith(width: 1.5)),
        );
      } else {
        fill = const BoxDecoration(color: LifeColors.pixelGreen);
      }
      return SizedBox(
        height: lc.arcade ? 14 : 9,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: lc.arcade
                    ? const Color(0xFF000000)
                    : lc.dark
                    ? lc.border
                    : const Color(0xFFE2E2DA),
                borderRadius: BorderRadius.circular(lc.beast ? 4 : 0),
              ),
            ),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: t,
              child: DecoratedBox(
                decoration: fill,
                child: lc.arcade && !neutral
                    ? const CustomPaint(painter: _SegmentPainter())
                    : null,
              ),
            ),
          ],
        ),
      );
    }

    if (context.reduceMotion) return bar(v);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: v),
      duration: const Duration(milliseconds: 1400),
      curve: lc.arcade ? const StepCurve(10) : const Cubic(.2, .9, .2, 1),
      builder: (context, t, _) => bar(t),
    );
  }
}

/// Darker 2 px gaps every 10 px: a segmented pixel bar.
class _SegmentPainter extends CustomPainter {
  const _SegmentPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xFF4FD63D);
    for (var x = 8.0; x < size.width; x += 10) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 2, size.height), p);
    }
  }

  @override
  bool shouldRepaint(_SegmentPainter old) => false;
}

/// − value + stepper with a 48 px target on each side.
class GymStepper extends StatelessWidget {
  const GymStepper({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.step = 1,
    this.min = 0,
    this.max = 1000,
    this.decimals = 0,
    this.suffix,
    this.keyPrefix,
  });
  final String label;
  final double? value;
  final ValueChanged<double> onChanged;
  final double step;
  final double min;
  final double max;
  final int decimals;
  final String? suffix;
  final String? keyPrefix;

  String get _text {
    final v = value;
    if (v == null) return '—';
    return decimals == 0 ? v.round().toString() : fmt1(v);
  }

  void _set(double v) {
    HapticFeedback.selectionClick();
    onChanged(double.parse(v.clamp(min, max).toStringAsFixed(2)));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.lc;
    return Semantics(
      label: '$label $_text ${suffix ?? ''}',
      child: Container(
        decoration: BoxDecoration(
          color: c.arcade ? c.well : c.surface2,
          borderRadius: BorderRadius.circular(c.smallRadius),
          // Level Up light: a white well in a black pixel edge.
          boxShadow: c.arcade && !c.dark ? LifeColors.pixelFrame(2) : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              key: keyPrefix == null ? null : Key('${keyPrefix}_minus'),
              tooltip: 'Less $label',
              visualDensity: VisualDensity.compact,
              onPressed: () => _set((value ?? 0) - step),
              icon: const Icon(Icons.remove_rounded, size: 18),
            ),
            Flexible(
              child: GestureDetector(
                onTap: () => _edit(context),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 44),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _text,
                        key: keyPrefix == null
                            ? null
                            : Key('${keyPrefix}_value'),
                        textAlign: TextAlign.center,
                        style: t.titleMedium?.copyWith(fontFeatures: tabular),
                      ),
                      Text(
                        suffix ?? label,
                        style: t.labelSmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              key: keyPrefix == null ? null : Key('${keyPrefix}_plus'),
              tooltip: 'More $label',
              visualDensity: VisualDensity.compact,
              onPressed: () => _set((value ?? 0) + step),
              icon: const Icon(Icons.add_rounded, size: 18),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context) async {
    final ctl = TextEditingController(text: value == null ? '' : _text);
    final v = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(label),
        content: TextField(
          controller: ctl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(suffixText: suffix),
          onSubmitted: (s) => Navigator.pop(ctx, double.tryParse(s)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, double.tryParse(ctl.text)),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (v != null) _set(v);
  }
}

/// Exercise picture from the CDN, cached (and kept offline once saved).
class ExercisePicture extends StatelessWidget {
  const ExercisePicture({
    super.key,
    required this.exercise,
    this.index = 0,
    this.size = 64,
    this.radius = 14,
    this.fit = BoxFit.cover,
  });
  final Exercise exercise;
  final int index;
  final double size;
  final double radius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final c = context.lc;
    // Loud looks in light mode: a black tile, like their icon tiles.
    final fallback = Container(
      width: size,
      height: size,
      color: c.loudLight
          ? const Color(0xFF0B0B0B)
          : gymAccent(context).withValues(alpha: .14),
      child: Icon(
        Icons.fitness_center_rounded,
        color: c.loudLight ? c.toneOnBlack(gymColor) : gymInk(context),
      ),
    );
    final url = exercise.images.length > index ? exercise.images[index] : null;
    return ClipRRect(
      borderRadius: BorderRadius.circular(c.classic ? radius : c.smallRadius),
      child: url == null
          ? fallback
          : Container(
              width: size,
              height: size,
              color: c.dark || !c.classic ? Colors.white : c.surface2,
              child: CachedNetworkImage(
                imageUrl: url,
                cacheManager: GymEnv.images,
                fit: fit,
                width: size,
                height: size,
                fadeInDuration: context.reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 250),
                placeholder: (_, _) => fallback,
                errorWidget: (_, _, _) => fallback,
              ),
            ),
    );
  }
}

/// Small rounded label.
class GymPill extends StatelessWidget {
  const GymPill(this.text, {super.key, this.color, this.icon});
  final String text;
  final Color? color;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final lc = context.lc;
    final col = lc.tone(color ?? lc.muted);
    // Loud looks in light mode use the darker inks (§1b).
    final ink = !lc.classic
        ? lc.ink(col)
        : lc.dark
        ? col
        : Color.lerp(col, Colors.black, .3)!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: lc.arcade ? lc.well : col.withValues(alpha: .14),
        // Level Up light: a white chip in a black pixel edge.
        boxShadow: lc.arcade && !lc.dark ? LifeColors.pixelFrame(2) : null,
        borderRadius: BorderRadius.circular(lc.classic ? 20 : lc.smallRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: ink),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// Title row inside a card.
class CardTitle extends StatelessWidget {
  const CardTitle(this.title, {super.key, this.icon, this.trailing});
  final String title;
  final IconData? icon;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        if (icon != null) ...[
          IconTile(icon!, color: gymColor, size: 32),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Text(
            context.lc.caps(title),
            style: context.lc.arcade
                ? Theme.of(context).textTheme.titleLarge
                : Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: context.lc.beast ? FontWeight.w900 : null,
                  ),
          ),
        ),
        if (trailing != null) Flexible(child: trailing!),
      ],
    ),
  );
}

/// Quiet sync line: "Saved on phone, will sync" when offline.
class SyncLine extends StatelessWidget {
  const SyncLine({super.key, required this.gym});
  final GymController gym;
  @override
  Widget build(BuildContext context) {
    final s = gym.sync;
    final t = Theme.of(context).textTheme.bodySmall;
    String text;
    IconData icon;
    if (s == null) {
      text = 'Saved on phone';
      icon = Icons.phone_android_rounded;
    } else if (s.running) {
      text = 'Syncing…';
      icon = Icons.sync_rounded;
    } else if (s.pending) {
      text = s.status.name == 'signedOut'
          ? 'Saved on phone. Sign in again to sync.'
          : 'Saved on phone, will sync';
      icon = Icons.cloud_off_rounded;
    } else if (s.parked.isNotEmpty) {
      final n = s.parked.length;
      text =
          '$n change${n == 1 ? '' : 's'} not synced: ${s.parked.values.first}';
      icon = Icons.info_outline_rounded;
    } else if (s.lastSyncAt != null) {
      text = 'Synced';
      icon = Icons.cloud_done_rounded;
    } else {
      text = 'Saved on phone';
      icon = Icons.phone_android_rounded;
    }
    return Semantics(
      liveRegion: true,
      child: Row(
        key: const Key('gym_sync_line'),
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: context.lc.muted),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              style: t,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet frame with a grab handle.
Future<T?> showGymSheet<T>(
  BuildContext context,
  WidgetBuilder builder, {
  bool full = false,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: context.lc.bgElevated,
  builder: (ctx) => full
      ? SizedBox(
          height: MediaQuery.sizeOf(ctx).height * .9,
          child: builder(ctx),
        )
      : Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: builder(ctx),
        ),
);

String niceDate(String date, {String? today}) {
  final d = DateTime.tryParse(date);
  if (d == null) return date;
  if (date == today) return 'Today';
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${days[d.weekday - 1]} ${d.day} ${months[d.month - 1]}';
}

String titleCase(String s) => s.isEmpty
    ? s
    : s
          .split(' ')
          .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
          .join(' ');
