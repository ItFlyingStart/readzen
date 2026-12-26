import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

class Retreat {
  const Retreat(this.id, this.audio);
  final String id;
  final String audio;

  /// Artwork rendered elsewhere can be added here and falls back to the
  /// built-in drawing when missing.
  String get image => 'assets/retreats/$id.webp';

  static const all = [
    Retreat('garden', 'assets/ambience/stream.wav'),
    Retreat('beach', 'assets/ambience/waves.wav'),
    Retreat('lake', 'assets/ambience/wind.wav'),
    Retreat('waterfall', 'assets/ambience/stream.wav'),
    Retreat('forest', 'assets/ambience/wind.wav'),
    Retreat('observatory', 'assets/ambience/wind.wav'),
  ];
  static Retreat? of(String id) => all.where((r) => r.id == id).firstOrNull;
}

String retreatName(BuildContext context, String id) => switch (id) {
  'garden' => context.l.retreatGarden,
  'beach' => context.l.retreatBeach,
  'lake' => context.l.retreatLake,
  'waterfall' => context.l.retreatWaterfall,
  'forest' => context.l.retreatForest,
  _ => context.l.retreatObservatory,
};

class RetreatScene extends StatelessWidget {
  const RetreatScene(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _ScenePainter(id), size: Size.infinite);
}

/// Simple original still scenes, drawn so they scale to any screen.
class _ScenePainter extends CustomPainter {
  const _ScenePainter(this.id);
  final String id;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    final w = size.width, h = size.height;
    final r = math.Random(7);
    final p = Paint()..isAntiAlias = true;
    void sky(List<Color> c) => canvas.drawRect(
      Offset.zero & size,
      Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: c).createShader(Offset.zero & size),
    );
    void rect(double t, double b, Color c) => canvas.drawRect(Rect.fromLTRB(0, h * t, w, h * b), p..color = c);
    void disc(double x, double y, double s, Color c) => canvas.drawCircle(Offset(w * x, h * y), math.min(w, h) * s, p..color = c);
    void hills(double base, double rise, int peaks, Color c, {bool sharp = false}) {
      final path = Path()..moveTo(0, h)..lineTo(0, h * base);
      for (var i = 0; i < peaks; i++) {
        final x0 = w * i / peaks, x1 = w * (i + 1) / peaks;
        final top = h * (base - rise * (0.55 + 0.45 * r.nextDouble()));
        sharp
            ? (path..lineTo((x0 + x1) / 2, top)..lineTo(x1, h * base))
            : path.quadraticBezierTo((x0 + x1) / 2, top - (h * base - top), x1, h * base);
      }
      canvas.drawPath(path..lineTo(w, h)..close(), p..color = c);
    }

    void pine(double x, double y, double s, Color c) {
      final u = h * s;
      for (var i = 0; i < 3; i++) {
        final top = h * y - u + u * 0.25 * i;
        canvas.drawPath(
          Path()
            ..moveTo(w * x, top)
            ..lineTo(w * x - u * (0.16 + 0.05 * i), top + u * 0.45)
            ..lineTo(w * x + u * (0.16 + 0.05 * i), top + u * 0.45)
            ..close(),
          p..color = c,
        );
      }
    }

    void stone(double x, double y, double s, Color c) => canvas.drawOval(
      Rect.fromCenter(center: Offset(w * x, h * y), width: w * s, height: w * s * 0.5),
      p..color = c,
    );

    switch (id) {
      case 'garden':
        sky(const [Color(0xFF8FB3A6), Color(0xFFE7DCC2)]);
        disc(0.72, 0.2, 0.09, const Color(0xFFF7E3B5));
        hills(0.5, 0.12, 3, const Color(0xFF6E9484));
        rect(0.56, 1, const Color(0xFF4F7A5E));
        for (var i = 0; i < 9; i++) {
          final x = w * (0.04 + 0.035 * i);
          canvas.drawRect(Rect.fromLTRB(x, h * (0.12 + 0.05 * r.nextDouble()), x + w * 0.012, h * 0.6), p..color = const Color(0xFF3C6B4C));
        }
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.45, h * 0.56)
            ..quadraticBezierTo(w * 0.75, h * 0.7, w * 0.35, h * 0.82)
            ..quadraticBezierTo(w * 0.15, h * 0.92, w * 0.3, h)
            ..lineTo(w * 0.75, h)
            ..quadraticBezierTo(w * 0.5, h * 0.92, w * 0.7, h * 0.8)
            ..quadraticBezierTo(w * 0.95, h * 0.68, w * 0.55, h * 0.56)
            ..close(),
          p..color = const Color(0xFF9CC7C2),
        );
        for (final (x, y, s) in [(0.2, 0.78, 0.2), (0.82, 0.86, 0.26), (0.62, 0.95, 0.14)]) {
          stone(x, y, s, const Color(0xFF6F7772));
        }
        final lx = w * 0.82, ly = h * 0.68, u = h * 0.035;
        p.color = const Color(0xFF59615D);
        canvas
          ..drawRect(Rect.fromCenter(center: Offset(lx, ly), width: u * 0.8, height: u * 3), p)
          ..drawRect(Rect.fromCenter(center: Offset(lx, ly - u * 2.2), width: u * 2, height: u * 1.5), p)
          ..drawPath(Path()..moveTo(lx - u * 2, ly - u * 2.9)..lineTo(lx, ly - u * 4.2)..lineTo(lx + u * 2, ly - u * 2.9)..close(), p)
          ..drawRect(Rect.fromCenter(center: Offset(lx, ly - u * 2.2), width: u * 0.9, height: u * 0.9), p..color = const Color(0xFFF5C77B));
      case 'beach':
        sky(const [Color(0xFF7FB8C9), Color(0xFFF9D9B0)]);
        disc(0.5, 0.42, 0.11, const Color(0xFFFFEBC2));
        rect(0.48, 1, const Color(0xFF3FA3A6));
        for (var i = 0; i < 6; i++) {
          final y = h * (0.52 + 0.035 * i);
          canvas.drawLine(Offset(w * (0.1 + 0.1 * (i % 3)), y), Offset(w * (0.55 + 0.12 * (i % 3)), y), p..color = const Color(0x66FFFFFF)..strokeWidth = 2);
        }
        canvas.drawPath(
          Path()..moveTo(0, h * 0.78)..quadraticBezierTo(w * 0.5, h * 0.7, w, h * 0.8)..lineTo(w, h)..lineTo(0, h)..close(),
          p..color = const Color(0xCCF6FBF6),
        );
        canvas.drawPath(
          Path()..moveTo(0, h * 0.8)..quadraticBezierTo(w * 0.5, h * 0.72, w, h * 0.82)..lineTo(w, h)..lineTo(0, h)..close(),
          p..color = const Color(0xFFEBD3A4),
        );
        final trunk = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.025
          ..color = const Color(0xFF6B4E35);
        canvas.drawPath(Path()..moveTo(w * 0.1, h * 0.86)..quadraticBezierTo(w * 0.12, h * 0.5, w * 0.26, h * 0.3), trunk);
        for (var i = 0; i < 6; i++) {
          final a = -math.pi * (0.05 + 0.19 * i) + 0.3;
          final end = Offset(w * 0.26 + math.cos(a) * w * 0.26, h * 0.3 + math.sin(a) * w * 0.12 + w * 0.09);
          final mid = Offset(w * 0.26 + math.cos(a) * w * 0.15, h * 0.3 + math.sin(a) * w * 0.17);
          canvas.drawPath(
            Path()..moveTo(w * 0.26, h * 0.3)..quadraticBezierTo(mid.dx, mid.dy - 8, end.dx, end.dy)..quadraticBezierTo(mid.dx, mid.dy + 10, w * 0.26, h * 0.3),
            p..color = const Color(0xFF2F6B4F),
          );
        }
      case 'lake':
        sky(const [Color(0xFF5E87A3), Color(0xFFE3DCD0)]);
        hills(0.55, 0.3, 3, const Color(0xFF5B7489), sharp: true);
        hills(0.56, 0.14, 5, const Color(0xFF3F5F63));
        for (var i = 0; i < 22; i++) {
          pine(i / 21, 0.58, 0.07 + 0.05 * r.nextDouble(), const Color(0xFF27463F));
        }
        rect(0.575, 1, const Color(0xFF6C93A5));
        for (var i = 0; i < 9; i++) {
          final y = h * (0.6 + 0.04 * i);
          canvas.drawLine(Offset(w * (0.05 + 0.07 * (i % 4)), y), Offset(w * (0.6 + 0.1 * (i % 4)), y), p..color = const Color(0x40FFFFFF)..strokeWidth = 1.5);
        }
        canvas.drawPath(
          Path()..moveTo(w * 0.44, h * 0.72)..lineTo(w * 0.56, h * 0.72)..lineTo(w * 0.72, h)..lineTo(w * 0.28, h)..close(),
          p..color = const Color(0xFF7A5C42),
        );
        for (var i = 0; i < 7; i++) {
          final y = h * (0.74 + 0.04 * i);
          canvas.drawLine(Offset(w * 0.25, y), Offset(w * 0.75, y), p..color = const Color(0x335A3F2A)..strokeWidth = 2);
        }
      case 'waterfall':
        sky(const [Color(0xFF9DB9A8), Color(0xFF3D5C4C)]);
        canvas
          ..drawRect(Rect.fromLTRB(0, h * 0.14, w * 0.4, h), p..color = const Color(0xFF3F4F48))
          ..drawRect(Rect.fromLTRB(w * 0.6, h * 0.1, w, h), p..color = const Color(0xFF364640))
          ..drawRect(Rect.fromLTRB(w * 0.36, h * 0.16, w * 0.64, h * 0.74), p..color = const Color(0xFFD5E8E6));
        for (var i = 0; i < 14; i++) {
          final x = w * (0.38 + 0.019 * i);
          canvas.drawLine(Offset(x, h * 0.16), Offset(x, h * 0.74), p..color = Color(i.isEven ? 0x66FFFFFF : 0x4486B5B3)..strokeWidth = 3);
        }
        canvas.drawOval(Rect.fromCenter(center: Offset(w / 2, h * 0.86), width: w * 1.3, height: h * 0.3), p..color = const Color(0xFF5B9A98));
        canvas.drawOval(Rect.fromCenter(center: Offset(w / 2, h * 0.75), width: w * 0.46, height: h * 0.06), p..color = const Color(0xAAFFFFFF));
        for (final (x, y, s) in [(0.1, 0.76, 0.34), (0.92, 0.78, 0.38), (0.25, 0.93, 0.2), (0.8, 0.96, 0.24)]) {
          stone(x, y, s, const Color(0xFF3B5A45));
        }
      case 'forest':
        sky(const [Color(0xFFBFD0A4), Color(0xFF2E4D3A)]);
        for (final (n, c, b) in [(16, Color(0xFF6F9070), 0.7), (10, Color(0xFF44694F), 0.78), (6, Color(0xFF274636), 0.9)]) {
          for (var i = 0; i < n; i++) {
            final x = w * ((i + 0.3 + 0.4 * r.nextDouble()) / n);
            final t = w * 0.28 / n;
            canvas.drawRect(Rect.fromLTRB(x - t, 0, x + t, h * b), p..color = c);
          }
        }
        rect(0.78, 1, const Color(0xFF3E6446));
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.47, h * 0.78)
            ..quadraticBezierTo(w * 0.62, h * 0.86, w * 0.3, h)
            ..lineTo(w * 0.8, h)
            ..quadraticBezierTo(w * 0.74, h * 0.86, w * 0.53, h * 0.78)
            ..close(),
          p..color = const Color(0xFFA08C66),
        );
        for (var i = 0; i < 3; i++) {
          canvas.drawPath(
            Path()..moveTo(w * (0.2 + 0.25 * i), 0)..lineTo(w * (0.28 + 0.25 * i), 0)..lineTo(w * (0.5 + 0.25 * i), h * 0.8)..lineTo(w * (0.3 + 0.25 * i), h * 0.8)..close(),
            p..color = const Color(0x18FFF3C4),
          );
        }
      default:
        sky(const [Color(0xFF070D1C), Color(0xFF2C3F63)]);
        for (var i = 0; i < 170; i++) {
          canvas.drawCircle(
            Offset(w * r.nextDouble(), h * 0.72 * r.nextDouble()),
            0.5 + 1.2 * r.nextDouble(),
            p..color = Colors.white.withValues(alpha: 0.3 + 0.6 * r.nextDouble()),
          );
        }
        disc(0.78, 0.17, 0.07, const Color(0xFFEDEBDD));
        hills(0.74, 0.16, 4, const Color(0xFF1C2A44), sharp: true);
        hills(0.84, 0.1, 2, const Color(0xFF111B2E));
        final c = Offset(w * 0.32, h * 0.75), s = math.min(w, h) * 0.12;
        canvas
          ..drawRect(Rect.fromLTRB(c.dx - s, c.dy, c.dx + s, c.dy + s * 1.1), p..color = const Color(0xFF3B4C6B))
          ..drawArc(Rect.fromCircle(center: c, radius: s), math.pi, math.pi, true, p..color = const Color(0xFF52668A))
          ..drawRect(Rect.fromLTRB(c.dx + s * 0.1, c.dy - s * 0.98, c.dx + s * 0.4, c.dy - s * 0.1), p..color = const Color(0xFFF5C77B));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.id != id;
}
