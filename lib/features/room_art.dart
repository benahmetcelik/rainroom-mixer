import 'dart:math';

import 'package:flutter/material.dart';

/// Flat vector scene for a room card (no external art).
class RoomArt extends CustomPainter {
  RoomArt(this.seed);
  final int seed;

  @override
  void paint(Canvas c, Size s) {
    final hue = (seed * 47 + 200) % 360;
    final top = HSLColor.fromAHSL(1, hue.toDouble(), 0.45, 0.18).toColor();
    final bottom = HSLColor.fromAHSL(1, (hue + 30) % 360, 0.5, 0.30).toColor();
    c.drawRect(Offset.zero & s, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [top, bottom]).createShader(Offset.zero & s));
    final r = Random(seed);
    final p = Paint()..color = Colors.white.withValues(alpha: 0.22)..strokeWidth = 1.6;
    for (var i = 0; i < 26; i++) {
      final x = r.nextDouble() * s.width, y = r.nextDouble() * s.height * 0.8;
      c.drawLine(Offset(x, y), Offset(x - 4, y + 12), p);
    }
    final roof = Path()
      ..moveTo(0, s.height)
      ..lineTo(0, s.height * 0.78)
      ..lineTo(s.width * (0.3 + 0.05 * (seed % 4)), s.height * 0.62)
      ..lineTo(s.width, s.height * 0.8)
      ..lineTo(s.width, s.height)
      ..close();
    c.drawPath(roof, Paint()..color = Colors.black.withValues(alpha: 0.35));
    c.drawCircle(Offset(s.width * 0.82, s.height * 0.28), 10, Paint()..color = const Color(0x33FFE9B0));
  }

  @override
  bool shouldRepaint(covariant RoomArt old) => old.seed != seed;
}
