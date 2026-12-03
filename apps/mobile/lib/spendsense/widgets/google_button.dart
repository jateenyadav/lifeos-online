import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Google's standard "Sign in with Google" button (light / dark variants
/// from Google's branding guidelines): white pill, grey border, colour "G".
class GoogleSignInButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool busy;
  final String label;
  const GoogleSignInButton({super.key, required this.onPressed, this.busy = false, this.label = 'Sign in with Google'});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = dark ? const Color(0xFF131314) : Colors.white;
    final border = dark ? const Color(0xFF8E918F) : const Color(0xFF747775);
    final fg = dark ? const Color(0xFFE3E3E3) : const Color(0xFF1F1F1F);
    return SizedBox(
      height: 48,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledForegroundColor: fg.withValues(alpha: 0.5),
          side: BorderSide(color: border),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, letterSpacing: 0.25),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            busy
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const SizedBox(width: 20, height: 20, child: CustomPaint(painter: _GoogleG())),
            const SizedBox(width: 12),
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }
}

/// The four-colour Google "G", drawn so no image asset is needed.
class _GoogleG extends CustomPainter {
  const _GoogleG();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = s * 0.2;
    final rect = Rect.fromCircle(center: Offset(s / 2, s / 2), radius: (s - stroke) / 2);
    Paint p(int c) => Paint()
      ..color = Color(c)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    double deg(double d) => d * math.pi / 180;
    // Angles start at 3 o'clock and go clockwise.
    canvas.drawArc(rect, deg(-40), deg(-95), false, p(0xFFEA4335)); // red, top
    canvas.drawArc(rect, deg(-135), deg(-90), false, p(0xFFFBBC05)); // yellow, left
    canvas.drawArc(rect, deg(135), deg(-95), false, p(0xFF34A853)); // green, bottom
    canvas.drawArc(rect, deg(40), deg(-40), false, p(0xFF4285F4)); // blue, right
    // The blue bar into the centre.
    final bar = Paint()..color = const Color(0xFF4285F4);
    canvas.drawRect(Rect.fromLTWH(s / 2, s / 2 - stroke / 2, s / 2 - stroke / 4, stroke), bar);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
