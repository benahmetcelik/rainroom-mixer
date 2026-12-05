import 'dart:math';

import 'package:flutter/material.dart';

/// Flat vector scene for a room card (no external art). Every room key has its own drawing.
class RoomArt extends CustomPainter {
  RoomArt(this.seed, [this.key = '']);
  final int seed;
  final String key;

  static Paint _fill(Color c) => Paint()..color = c;
  static Paint _stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas c, Size s) {
    final hue = (seed * 47 + 200) % 360;
    final top = HSLColor.fromAHSL(1, hue.toDouble(), 0.45, 0.18).toColor();
    final bottom = HSLColor.fromAHSL(1, (hue + 30) % 360, 0.5, 0.30).toColor();
    c.drawRect(Offset.zero & s, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [top, bottom]).createShader(Offset.zero & s));
    final r = Random(seed);
    final rain = _stroke(Colors.white.withValues(alpha: key == 'soft_rain' ? 0.30 : 0.18), 1.6);
    final n = key == 'soft_rain' || key == 'night_crickets' ? 10 : 22;
    if (key != 'night_crickets' && key != 'night_train') {
      for (var i = 0; i < n; i++) {
        final x = r.nextDouble() * s.width, y = r.nextDouble() * s.height * 0.8;
        c.drawLine(Offset(x, y), Offset(x - 4, y + 12), rain);
      }
    }
    final dark = _fill(Colors.black.withValues(alpha: 0.35));
    final light = Colors.white.withValues(alpha: 0.85);
    final w = s.width, h = s.height;
    switch (key) {
      case 'tin_roof': // corrugated sloped roof
        final roof = Path()..moveTo(0, h)..lineTo(0, h * 0.7)..lineTo(w * 0.55, h * 0.5)..lineTo(w, h * 0.7)..lineTo(w, h)..close();
        c.drawPath(roof, dark);
        for (var x = 0.0; x < w; x += 14) {
          c.drawLine(Offset(x, h), Offset(x, h * 0.72 - (0.2 * min(x, w - x)) * 0.35), _stroke(Colors.white.withValues(alpha: 0.18), 2));
        }
      case 'cabin_window':
        final win = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.5, h * 0.14, w * 0.27, h * 0.62), const Radius.circular(8));
        c.drawRRect(win, _fill(Colors.black.withValues(alpha: 0.4)));
        c.drawRRect(win, _stroke(light, 3));
        c.drawLine(Offset(w * 0.635, h * 0.14), Offset(w * 0.635, h * 0.76), _stroke(light, 3));
        c.drawLine(Offset(w * 0.5, h * 0.45), Offset(w * 0.77, h * 0.45), _stroke(light, 3));
        for (var i = 0; i < 7; i++) {
          c.drawCircle(Offset(w * (0.52 + 0.035 * i), h * (0.2 + 0.07 * ((i * 5) % 7))), 3, _fill(Colors.lightBlueAccent.withValues(alpha: 0.7)));
        }
      case 'soft_rain':
        _cloud(c, Offset(w * 0.68, h * 0.3), 1.0, Colors.white.withValues(alpha: 0.35));
        c.drawPath(Path()..moveTo(0, h)..lineTo(0, h * 0.85)..quadraticBezierTo(w * 0.4, h * 0.7, w, h * 0.86)..lineTo(w, h)..close(), dark);
      case 'fan_drizzle':
        final o = Offset(w * 0.67, h * 0.42);
        for (var i = 0; i < 4; i++) {
          c.save();
          c.translate(o.dx, o.dy);
          c.rotate(i * pi / 2 + 0.5);
          c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(6, -7, 52, 14), const Radius.circular(7)), _fill(Colors.white.withValues(alpha: 0.3)));
          c.restore();
        }
        c.drawCircle(o, 9, _fill(light));
        c.drawLine(Offset(o.dx, 0), o, _stroke(light, 2));
      case 'creek_camp':
        c.drawPath(Path()..moveTo(w * 0.5, h)..lineTo(w * 0.66, h * 0.4)..lineTo(w * 0.82, h)..close(), _fill(const Color(0xCCE8B65A)));
        c.drawPath(Path()..moveTo(w * 0.66, h * 0.6)..lineTo(w * 0.62, h)..lineTo(w * 0.72, h)..close(), dark);
        _wave(c, h * 0.9, w * 0.5, 0, Colors.lightBlueAccent.withValues(alpha: 0.7), w);
      case 'night_crickets':
        c.drawCircle(Offset(w * 0.8, h * 0.25), 18, _fill(const Color(0xEEFFF1B8)));
        c.drawCircle(Offset(w * 0.8 + 8, h * 0.25 - 4), 16, _fill(top));
        for (var i = 0; i < 22; i++) {
          final x = i * w / 21;
          c.drawLine(Offset(x, h), Offset(x + 4 * sin(i), h * (0.72 + 0.06 * (i % 3))), _stroke(Colors.black.withValues(alpha: 0.4), 3));
        }
        c.drawOval(Rect.fromCenter(center: Offset(w * 0.62, h * 0.78), width: 34, height: 14), _fill(const Color(0xFF9BD05A)));
        c.drawLine(Offset(w * 0.62, h * 0.78), Offset(w * 0.62 + 12, h * 0.65), _stroke(const Color(0xFF9BD05A), 2.5));
        c.drawLine(Offset(w * 0.62 - 10, h * 0.78), Offset(w * 0.62 - 20, h * 0.66), _stroke(const Color(0xFF9BD05A), 2.5));
      case 'attic_storm':
        c.drawPath(Path()..moveTo(0, h)..lineTo(0, h * 0.2)..lineTo(w * 0.5, 0)..lineTo(w, h * 0.2)..lineTo(w, h)..close(), _fill(Colors.black.withValues(alpha: 0.22)));
        c.drawLine(Offset(0, h * 0.2), Offset(w * 0.5, h), _stroke(Colors.black.withValues(alpha: 0.3), 5));
        c.drawLine(Offset(w, h * 0.2), Offset(w * 0.5, h), _stroke(Colors.black.withValues(alpha: 0.3), 5));
        _bolt(c, Offset(w * 0.74, h * 0.1), h * 0.7, const Color(0xFFFFE680));
      case 'hearth_rain':
        final arch = RRect.fromRectAndCorners(Rect.fromLTWH(w * 0.55, h * 0.3, w * 0.3, h * 0.7), topLeft: const Radius.circular(40), topRight: const Radius.circular(40));
        c.drawRRect(arch, dark);
        c.drawRRect(arch, _stroke(light.withValues(alpha: 0.5), 3));
        c.drawPath(Path()..moveTo(w * 0.7, h * 0.95)..quadraticBezierTo(w * 0.6, h * 0.75, w * 0.7, h * 0.52)..quadraticBezierTo(w * 0.74, h * 0.7, w * 0.8, h * 0.62)..quadraticBezierTo(w * 0.84, h * 0.82, w * 0.78, h * 0.95)..close(), _fill(const Color(0xFFFF9B3D)));
        c.drawCircle(Offset(w * 0.72, h * 0.88), 9, _fill(const Color(0xFFFFD36B)));
      case 'night_train':
        c.drawCircle(Offset(w * 0.42, h * 0.2), 12, _fill(const Color(0xEEFFF1B8)));
        final body = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.45, h * 0.3, w * 0.42, h * 0.46), const Radius.circular(14));
        c.drawRRect(body, dark);
        for (var i = 0; i < 3; i++) {
          c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * (0.48 + 0.13 * i), h * 0.4, w * 0.09, h * 0.18), const Radius.circular(5)), _fill(const Color(0xFFFFE08A)));
        }
        c.drawCircle(Offset(w * 0.54, h * 0.8), 8, _fill(light.withValues(alpha: 0.6)));
        c.drawCircle(Offset(w * 0.78, h * 0.8), 8, _fill(light.withValues(alpha: 0.6)));
        c.drawLine(Offset(w * 0.4, h * 0.88), Offset(w, h * 0.88), _stroke(Colors.white.withValues(alpha: 0.4), 3));
      case 'shoreline':
        c.drawCircle(Offset(w * 0.75, h * 0.42), 22, _fill(const Color(0xAAFFC27A)));
        for (var i = 0; i < 3; i++) {
          _wave(c, h * (0.62 + 0.13 * i), w * 0.5, i * 1.3, Colors.white.withValues(alpha: 0.35 + 0.15 * i), w);
        }
      case 'deep_focus':
        for (var i = 1; i <= 4; i++) {
          c.drawCircle(Offset(w * 0.72, h * 0.5), 14.0 * i, _stroke(Colors.white.withValues(alpha: 0.5 - 0.1 * i), 2));
        }
        c.drawCircle(Offset(w * 0.72, h * 0.5), 5, _fill(light));
      case 'thunder_nap':
        _cloud(c, Offset(w * 0.66, h * 0.3), 1.3, Colors.black.withValues(alpha: 0.4));
        _bolt(c, Offset(w * 0.66, h * 0.42), h * 0.5, const Color(0xFFFFE680));
      default:
        c.drawPath(Path()..moveTo(0, h)..lineTo(0, h * 0.78)..lineTo(w * 0.4, h * 0.62)..lineTo(w, h * 0.8)..lineTo(w, h)..close(), dark);
    }
  }

  void _cloud(Canvas c, Offset o, double k, Color col) {
    final p = _fill(col);
    c.drawCircle(o, 22 * k, p);
    c.drawCircle(o + Offset(24 * k, 6 * k), 18 * k, p);
    c.drawCircle(o + Offset(-24 * k, 8 * k), 16 * k, p);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: o + Offset(0, 16 * k), width: 74 * k, height: 18 * k), Radius.circular(9 * k)), p);
  }

  void _bolt(Canvas c, Offset o, double len, Color col) {
    final k = len / 100;
    final path = Path()
      ..moveTo(o.dx + 10 * k, o.dy)
      ..lineTo(o.dx - 12 * k, o.dy + 50 * k)
      ..lineTo(o.dx + 2 * k, o.dy + 50 * k)
      ..lineTo(o.dx - 10 * k, o.dy + 100 * k)
      ..lineTo(o.dx + 18 * k, o.dy + 40 * k)
      ..lineTo(o.dx + 4 * k, o.dy + 40 * k)
      ..close();
    c.drawPath(path, _fill(col));
  }

  void _wave(Canvas c, double y, double amp, double phase, Color col, double w) {
    final p = Path()..moveTo(0, y);
    for (var x = 0.0; x <= w; x += 6) {
      p.lineTo(x, y + 5 * sin(x / 22 + phase));
    }
    c.drawPath(p, _stroke(col, 3));
  }

  @override
  bool shouldRepaint(covariant RoomArt old) => old.seed != seed || old.key != key;
}
