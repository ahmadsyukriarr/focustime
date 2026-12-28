import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/cities.dart';
import '../theme.dart';

/// World coastlines (Natural Earth, public domain), loaded once.
class WorldMap {
  static Path? land;
  static Future<void> load() async {
    if (land != null) return;
    final rings =
        jsonDecode(await rootBundle.loadString('assets/land.json')) as List;
    final path = Path()..fillType = PathFillType.evenOdd;
    for (final ring in rings) {
      for (var i = 0; i < ring.length; i += 2) {
        final p = project(
          (ring[i + 1] as num).toDouble(),
          (ring[i] as num).toDouble(),
        );
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      path.close();
    }
    land = path;
  }

  /// Mercator projection: turns latitude and longitude into a flat position.
  static Offset project(double lat, double lon) {
    final r = lat.clamp(-80.0, 84.0) * pi / 180;
    return Offset(lon, -log(tan(pi / 4 + r / 2)) * 180 / pi);
  }
}

/// Points along the shortest route over the globe, already projected.
List<Offset> routeBetween(City a, City b, [int steps = 60]) {
  List<double> vec(City c) {
    final la = c.lat * pi / 180, lo = c.lon * pi / 180;
    return [cos(la) * cos(lo), cos(la) * sin(lo), sin(la)];
  }

  final u = vec(a), v = vec(b);
  final angle = acos(
    (u[0] * v[0] + u[1] * v[1] + u[2] * v[2]).clamp(-1.0, 1.0),
  );
  return [
    for (var i = 0; i <= steps; i++)
      () {
        final t = i / steps;
        final p = sin((1 - t) * angle) / sin(angle),
            q = sin(t * angle) / sin(angle);
        final x = p * u[0] + q * v[0],
            y = p * u[1] + q * v[1],
            z = p * u[2] + q * v[2];
        return WorldMap.project(
          atan2(z, sqrt(x * x + y * y)) * 180 / pi,
          atan2(y, x) * 180 / pi,
        );
      }(),
  ];
}

class FlightMap extends StatelessWidget {
  final City from, to;
  final double progress; // 0 to 1
  final EdgeInsets clear; // parts covered by the panels
  const FlightMap({
    super.key,
    required this.from,
    required this.to,
    required this.progress,
    required this.clear,
  });

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: WorldMap.load(),
    builder: (context, _) => Semantics(
      label: '${from.name}, ${to.name}, ${(progress * 100).round()}%',
      child: CustomPaint(
        size: Size.infinite,
        painter: _MapPainter(
          from,
          to,
          progress,
          clear,
          context.colors,
          WorldMap.land,
        ),
      ),
    ),
  );
}

class _MapPainter extends CustomPainter {
  final City from, to;
  final double progress;
  final EdgeInsets clear;
  final AppColors c;
  final Path? land;
  const _MapPainter(
    this.from,
    this.to,
    this.progress,
    this.clear,
    this.c,
    this.land,
  );

  @override
  void paint(Canvas canvas, Size size) {
    Color pick(int day, int night) => Color(c.dark ? night : day);
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = pick(0xFF2A9AD0, 0xFF1B4372),
    );

    // Zoom so that the whole route fits in the uncovered part of the screen.
    final route = routeBetween(from, to);
    var box = Rect.fromPoints(route.first, route.last);
    for (final p in route) {
      box = box.expandToInclude(Rect.fromCircle(center: p, radius: .01));
    }
    final free = Rect.fromLTRB(
      clear.left + 60,
      clear.top + 84,
      size.width - clear.right - 60,
      size.height - clear.bottom - 78,
    );
    final k = min(
      min(free.width / box.width, free.height / box.height),
      size.width / 22,
    );
    final shift = free.center - box.center * k;
    Offset at(Offset p) => p * k + shift;

    if (land != null) {
      // Three layers of the same land: shadow in the water, cliff, grass.
      for (final (dy, color) in [
        (9.0, pick(0xFF1B80B4, 0xFF15355C)),
        (5.0, pick(0xFF8A5A3C, 0xFF3B3447)),
        (0.0, pick(0xFF86A548, 0xFF3A5A4C)),
      ]) {
        canvas.save();
        canvas.translate(shift.dx, shift.dy + dy);
        canvas.scale(k);
        canvas.drawPath(land!, Paint()..color = color);
        canvas.restore();
      }
    }

    // The route: solid behind the plane, dotted ahead of it.
    final points = [for (final p in route) at(p)];
    final path = Path()..addPolygon(points, false);
    final metric = path.computeMetrics().first;
    final done = metric.length * progress;
    final line = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (var d = done; d < metric.length; d += 10) {
      canvas.drawCircle(
        metric.getTangentForOffset(d)!.position,
        1.6,
        Paint()..color = Colors.white,
      );
    }
    canvas.drawPath(metric.extractPath(0, done), line);
    void stop(Offset p, Color inside, Color ring) {
      canvas.drawCircle(p, 8.5, Paint()..color = ring);
      canvas.drawCircle(p, 5, Paint()..color = inside);
    }

    stop(points.first, c.accent, Colors.white);
    stop(points.last, Colors.white, c.accent);
    _label(canvas, size, points.first, from, below: from.lat <= to.lat);
    _label(canvas, size, points.last, to, below: from.lat > to.lat);

    final t = metric.getTangentForOffset(done.clamp(0.0, metric.length))!;
    _plane(canvas, t.position + const Offset(7, 12), -t.angle, shadow: true);
    _plane(canvas, t.position, -t.angle);
  }

  void _label(
    Canvas canvas,
    Size size,
    Offset p,
    City city, {
    required bool below,
  }) {
    TextPainter text(String s, double fs, FontWeight w, Color color) =>
        TextPainter(
          text: TextSpan(
            text: s,
            style: TextStyle(
              fontFamily: 'AlbertSans',
              fontSize: fs,
              fontWeight: w,
              color: color,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
    final a = text(city.code, 16, FontWeight.w600, c.text),
        b = text(city.name, 13, FontWeight.w400, c.muted);
    final w = max(a.width, b.width) + 20;
    final x = (p.dx - w / 2).clamp(8.0, size.width - w - 8);
    final y = below ? p.dy + 16 : p.dy - 16 - 46;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, w, 46),
        const Radius.circular(10),
      ),
      Paint()..color = c.card,
    );
    a.paint(canvas, Offset(x + 10, y + 4));
    b.paint(canvas, Offset(x + 10, y + 24));
  }

  /// The plane seen from above, nose to the right, 24 units wide.
  void _plane(Canvas canvas, Offset p, double angle, {bool shadow = false}) {
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(angle);
    canvas.scale(2.6);
    canvas.translate(-12, -12);
    Path poly(List<double> v) {
      final path = Path()..moveTo(v[0], v[1]);
      for (var i = 2; i < v.length; i += 2) {
        path.lineTo(v[i], v[i + 1]);
      }
      return path..close();
    }

    final body = Path()
      ..moveTo(21, 12)
      ..cubicTo(21, 11.1, 20.2, 10.4, 19.2, 10.4)
      ..lineTo(14.2, 10.4)
      ..lineTo(9.6, 3)
      ..lineTo(7.7, 3)
      ..lineTo(9.9, 10.4)
      ..lineTo(5.6, 10.4)
      ..lineTo(4, 8.3)
      ..lineTo(2.6, 8.3)
      ..lineTo(3.7, 12)
      ..lineTo(2.6, 15.7)
      ..lineTo(4, 15.7)
      ..lineTo(5.6, 13.6)
      ..lineTo(9.9, 13.6)
      ..lineTo(7.7, 21)
      ..lineTo(9.6, 21)
      ..lineTo(14.2, 13.6)
      ..lineTo(19.2, 13.6)
      ..cubicTo(20.2, 13.6, 21, 12.9, 21, 12)
      ..close();
    if (shadow) {
      canvas.drawPath(body, Paint()..color = const Color(0x44102A44));
    } else {
      canvas.drawPath(body, Paint()..color = Colors.white);
      canvas.save();
      canvas.clipPath(body);
      canvas.drawRect(
        const Rect.fromLTRB(0, 12, 24, 24),
        Paint()..color = const Color(0xFFC4D3DC),
      );
      canvas.restore();
      canvas.drawPath(
        poly([5.6, 10.4, 4, 8.3, 2.6, 8.3, 3.7, 12]),
        Paint()..color = c.accent,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MapPainter o) =>
      o.progress != progress ||
      o.to != to ||
      o.land != land ||
      o.c != c ||
      o.clear != clear;
}
