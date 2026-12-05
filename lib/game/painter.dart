import 'dart:math';

import 'package:flutter/material.dart';

import 'data.dart';
import 'sprites.dart';
import 'world.dart';

/// Turns road positions (lane, distance ahead, height) into screen points.
class Cam {
  final double w, h, horizon, ground, laneW, unit, camX;
  static const d0 = 5.0;
  Cam(Size s, this.camX)
    : w = s.width,
      h = s.height,
      horizon = s.height * 0.36,
      ground = s.height * 0.86,
      laneW = min(s.width * 0.25, s.height * 0.13),
      unit = min(s.width * 0.25, s.height * 0.13) * 0.72;

  double k(double z) => d0 / (d0 + max(z, -d0 * 0.85));

  Offset at(double lane, double z, [double hgt = 0]) {
    final s = k(z);
    return Offset(w / 2 + (lane - camX) * laneW * s, horizon + (ground - horizon) * s - hgt * unit * s);
  }
}

double _hash(int n) {
  final x = sin(n * 12.9898 + 78.233) * 43758.5453;
  return x - x.floorToDouble();
}

class _Draw {
  final double z;
  final void Function() paint;
  _Draw(this.z, this.paint);
}

class GamePainter extends CustomPainter {
  final World world;
  GamePainter(this.world, Listenable repaint) : super(repaint: repaint);

  @override
  bool shouldRepaint(covariant GamePainter old) => old.world != world;

  @override
  void paint(Canvas canvas, Size size) {
    final w = world;
    final cam = Cam(size, w.x * 0.55);
    canvas.clipRect(Offset.zero & size);
    canvas.save();
    if (w.shake > 0) {
      final m = w.shake * 14;
      canvas.translate((_hash((w.time * 60).floor()) - 0.5) * m, (_hash((w.time * 60).floor() + 7) - 0.5) * m);
    }
    // Lean into lane changes.
    final tilt = (w.x - w.lane) * 0.045;
    if (tilt.abs() > 0.001) {
      final pivot = Offset(size.width / 2, size.height * 0.6);
      canvas.translate(pivot.dx, pivot.dy);
      canvas.rotate(tilt);
      canvas.scale(1 + tilt.abs() * 2.2);
      canvas.translate(-pivot.dx, -pivot.dy);
    }

    final bi = (w.distance ~/ biomeLength) % biomes.length;
    final b = biomes[bi];
    final nb = biomes[(bi + 1) % biomes.length];
    final mix = ((w.biomeT - 0.9) / 0.1).clamp(0.0, 1.0);
    Color mixC(Color a, Color c) => Color.lerp(a, c, mix)!;
    final skyBottom = mixC(b.skyBottom, nb.skyBottom);

    _sky(canvas, cam, mixC(b.skyTop, nb.skyTop), skyBottom, mix > 0.5 ? nb : b);
    _hills(canvas, cam, mixC(b.hillsFar, nb.hillsFar), mixC(b.hills, nb.hills), mix > 0.5 ? nb : b);
    _road(canvas, cam);

    final draws = <_Draw>[];
    _props(canvas, cam, draws);
    _things(canvas, cam, draws);
    draws.add(_Draw(26, () => _fog(canvas, cam, skyBottom)));
    draws.add(_Draw(0, () => _runner(canvas, cam)));
    draws.sort((a, c) => c.z.compareTo(a.z));
    for (final d in draws) {
      d.paint();
    }
    canvas.restore();
    _overlays(canvas, size);
  }

  // Sky, sun, clouds, hills, and a landmark where the road meets the sky.

  void _sky(Canvas c, Cam cam, Color top, Color bottom, Biome b) {
    final r = Rect.fromLTWH(-20, -20, cam.w + 40, cam.horizon + 40);
    c.drawRect(
      r,
      Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [top, bottom]).createShader(r),
    );
    final sunC = b.side == 'jericho' || b.side == 'desert' ? const Color(0xFFFFD27A) : const Color(0xFFFFF6D8);
    final sun = Offset(cam.w * 0.78 - cam.camX * 6, cam.horizon - cam.h * (b.side == 'jericho' ? 0.07 : 0.17));
    c.drawCircle(sun, cam.w * 0.16, fillP(alpha(sunC, 0.18)));
    c.drawCircle(sun, cam.w * 0.09, fillP(alpha(sunC, 0.35)));
    c.drawCircle(sun, cam.w * 0.06, fillP(sunC));
    for (var i = 0; i < 4; i++) {
      final span = cam.w + 260;
      final x = (world.time * (6 + i * 3) + i * 230 + 40) % span - 130 - cam.camX * 10;
      final y = cam.horizon * (0.18 + 0.15 * (i % 3));
      final s = 0.7 + 0.3 * (i % 2);
      final p = fillP(alpha(const Color(0xFFFFFFFF), 0.75));
      for (final o in const [Offset(0, 0), Offset(28, -10), Offset(56, 0), Offset(28, 6)]) {
        c.drawOval(Rect.fromCenter(center: Offset(x + o.dx * s, y + o.dy * s), width: 60 * s, height: 30 * s), p);
      }
    }
  }

  void _hills(Canvas c, Cam cam, Color far, Color near, Biome b) {
    final shift = cam.camX * 18;
    for (var layer = 0; layer < 2; layer++) {
      final amp = cam.h * (layer == 0 ? 0.09 : 0.05);
      final p = Path()..moveTo(-10, cam.horizon + 2);
      for (var x = -10.0; x <= cam.w + 10; x += 8) {
        final u = (x + shift * (layer + 1)) / cam.w;
        final n = 0.55 + 0.25 * sin(u * 6.1 + layer * 2) + 0.15 * sin(u * 13.7 + 1 + layer) + 0.05 * sin(u * 31);
        p.lineTo(x, cam.horizon - amp * n);
      }
      p
        ..lineTo(cam.w + 10, cam.horizon + 2)
        ..close();
      c.drawPath(p, fillP(layer == 0 ? far : near));
      if (layer == 0) _landmark(c, cam, b, far);
    }
  }

  void _landmark(Canvas c, Cam cam, Biome b, Color base) {
    final x = cam.w / 2 - cam.camX * 4;
    final y = cam.horizon;
    final u = cam.h * 0.0055;
    switch (b.side) {
      case 'eden':
        c.drawCircle(Offset(x, y - 10 * u), 12 * u, fillP(alpha(const Color(0xFFFFF3B0), 0.45)));
        c.drawLine(Offset(x, y), Offset(x, y - 8 * u), strokeP(const Color(0xFF5A4030), 1.6 * u));
        for (final o in const [Offset(0, -11), Offset(-5, -9), Offset(5, -9), Offset(-3, -13), Offset(3, -13)]) {
          c.drawCircle(Offset(x + o.dx * u, y + o.dy * u), 4.2 * u, fillP(const Color(0xFF3F8F4A)));
        }
        for (final o in const [Offset(-2, -10), Offset(3, -12), Offset(-4, -13), Offset(5, -9), Offset(0, -14)]) {
          c.drawCircle(Offset(x + o.dx * u, y + o.dy * u), 0.9 * u, fillP(const Color(0xFFFFD34A)));
        }
      case 'desert':
        final m = Path()
          ..moveTo(x - 30 * u, y)
          ..lineTo(x - 4 * u, y - 18 * u)
          ..lineTo(x + 2 * u, y - 16 * u)
          ..lineTo(x + 30 * u, y)
          ..close();
        c.drawPath(m, fillP(dark(base, 0.12)));
        for (var i = 0; i < 3; i++) {
          c.drawOval(
            Rect.fromCenter(center: Offset(x - 2 * u + i * 4 * u, y - 19 * u - (i % 2) * 2 * u), width: 14 * u, height: 6 * u),
            fillP(alpha(const Color(0xFFF4F0E8), 0.85)),
          );
        }
        c.drawCircle(Offset(x - 1 * u, y - 18 * u), 3 * u, fillP(alpha(const Color(0xFFFFE08A), 0.5)));
      case 'sea':
        final r = Rect.fromLTWH(0, y - 3 * u, cam.w, 3 * u);
        c.drawRect(r, fillP(alpha(const Color(0xFF2C6FA8), 0.5)));
        c.drawCircle(Offset(x, y - 8 * u), 7 * u, fillP(alpha(const Color(0xFFFFFFFF), 0.25)));
      case 'jericho':
        final wallC = dark(const Color(0xFFC9A77A), 0.15);
        c.drawRect(Rect.fromLTRB(x - 26 * u, y - 7 * u, x + 26 * u, y), fillP(wallC));
        for (var i = -3; i <= 3; i++) {
          c.drawRect(Rect.fromLTRB(x + i * 8 * u - 2.5 * u, y - 12 * u, x + i * 8 * u + 2.5 * u, y), fillP(dark(wallC, 0.08)));
          for (var k = 0; k < 2; k++) {
            c.drawRect(Rect.fromLTWH(x + i * 8 * u - 2.5 * u + k * 3 * u, y - 13.2 * u, 1.6 * u, 1.4 * u), fillP(dark(wallC, 0.08)));
          }
        }
        c.drawRect(Rect.fromLTRB(x - 2 * u, y - 5 * u, x + 2 * u, y), fillP(dark(wallC, 0.5)));
      case 'temple':
        c.drawPath(
          Path()
            ..moveTo(x - 34 * u, y)
            ..quadraticBezierTo(x, y - 14 * u, x + 34 * u, y)
            ..close(),
          fillP(dark(base, 0.08)),
        );
        final t = Rect.fromLTRB(x - 9 * u, y - 19 * u, x + 9 * u, y - 9 * u);
        c.drawRect(t, fillP(const Color(0xFFF4EBDA)));
        for (var i = 0; i < 6; i++) {
          c.drawLine(
            Offset(t.left + 1.5 * u + i * 3 * u, t.top + 2 * u),
            Offset(t.left + 1.5 * u + i * 3 * u, t.bottom),
            strokeP(const Color(0xFFD9CBB0), 0.6 * u),
          );
        }
        c.drawRect(Rect.fromLTRB(t.left - 1 * u, t.top - 2 * u, t.right + 1 * u, t.top), fillP(const Color(0xFFE9C15A)));
        c.drawRect(Rect.fromLTRB(x - 3 * u, t.top - 7 * u, x + 3 * u, t.top - 2 * u), fillP(const Color(0xFFF4EBDA)));
        c.drawRect(Rect.fromLTRB(x - 3.6 * u, t.top - 8 * u, x + 3.6 * u, t.top - 7 * u), fillP(const Color(0xFFE9C15A)));
        c.drawCircle(Offset(x, t.top - 4 * u), 12 * u, fillP(alpha(const Color(0xFFFFE9A8), 0.18)));
      case 'galilee':
        c.drawRect(Rect.fromLTRB(-10, y - 2.5 * u, x - 6 * u, y), fillP(alpha(const Color(0xFF3D8FD1), 0.7)));
        final sail = Path()
          ..moveTo(x - 22 * u, y - 2.5 * u)
          ..lineTo(x - 22 * u, y - 9 * u)
          ..lineTo(x - 18 * u, y - 3 * u)
          ..close();
        c.drawPath(sail, fillP(const Color(0xFFF4EFE6)));
        for (var i = 0; i < 4; i++) {
          c.drawRect(
            Rect.fromLTWH(x + 6 * u + i * 3.2 * u, y - 4 * u - (i % 2) * 1.5 * u, 2.6 * u, 4 * u + (i % 2) * 1.5 * u),
            fillP(const Color(0xFFE8DCC4)),
          );
        }
    }
  }

  // Ground and road, in bands of 4 cubits so each land starts where it should.

  void _quad(Canvas c, Cam cam, double l0, double l1, double z0, double z1, Paint p, [double h = 0]) {
    final a = cam.at(l0, z0, h), b2 = cam.at(l1, z0, h), cc = cam.at(l1, z1, h), d = cam.at(l0, z1, h);
    c.drawPath(
      Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b2.dx, b2.dy)
        ..lineTo(cc.dx, cc.dy)
        ..lineTo(d.dx, d.dy)
        ..close(),
      p,
    );
  }

  void _road(Canvas c, Cam cam) {
    final w = world;
    const band = 4.0;
    final far = w.biomeAt(w.distance + zView);
    c.drawRect(Rect.fromLTRB(-20, cam.horizon - 1, cam.w + 20, cam.h + 20), fillP(far.ground));
    final first = ((w.distance - 5) / band).floor();
    final last = ((w.distance + zView) / band).ceil();
    for (var i = last; i >= first; i--) {
      final d0 = i * band;
      final z0 = max(-5.0, d0 - w.distance);
      final z1 = min(zView + 2, d0 + band - w.distance);
      if (z1 <= z0) continue;
      final b = w.biomeAt(d0);
      final even = i.isEven;
      final g = even ? b.ground : b.ground2;
      if (b.side == 'galilee') {
        _quad(c, cam, -40, -2.6, z0, z1 + 0.05, fillP(even ? const Color(0xFF3D8FD1) : const Color(0xFF3A88C8)));
        _quad(c, cam, -2.6, -2.2, z0, z1 + 0.05, fillP(const Color(0xFFE2CFA0)));
        _quad(c, cam, -2.2, 40, z0, z1 + 0.05, fillP(g));
      } else {
        _quad(c, cam, -40, 40, z0, z1 + 0.05, fillP(g));
      }
      _quad(c, cam, -1.62, 1.62, z0, z1 + 0.05, fillP(even ? b.road : b.road2));
      _quad(c, cam, -1.74, -1.62, z0, z1 + 0.05, fillP(b.edge));
      _quad(c, cam, 1.62, 1.74, z0, z1 + 0.05, fillP(b.edge));
      if (even) {
        final line = fillP(alpha(dark(b.road, 0.25), 0.6));
        _quad(c, cam, -0.53, -0.47, z0, z1, line);
        _quad(c, cam, 0.47, 0.53, z0, z1, line);
      }
      // Paving stones in the city.
      if (b.side == 'temple' || b.side == 'jericho') {
        final line = strokeP(alpha(dark(b.road, 0.2), 0.5), 1);
        final a = cam.at(-1.62, z0), e = cam.at(1.62, z0);
        c.drawLine(a, e, line);
      }
    }
    _walls(c, cam);
  }

  /// Walls of water: the Red Sea, or Moses parting the way.
  void _walls(Canvas c, Cam cam) {
    final w = world;
    final ranges = <(double, double, double)>[];
    final part = w.effect(Fx.part);
    if (part != null) {
      final rise = min(1.0, (part.total - part.t) / 0.6) * min(1.0, part.t / 0.6);
      ranges.add((-6, zView, 4.5 * rise));
    }
    final seg = (w.distance ~/ biomeLength);
    for (var s = seg; s <= seg + 1; s++) {
      if (biomes[s % biomes.length].side != 'sea') continue;
      final z0 = s * biomeLength - w.distance;
      final z1 = z0 + biomeLength;
      if (z1 < -6 || z0 > zView) continue;
      ranges.add((max(-6.0, z0), min(zView, z1), 5.0));
    }
    for (final (z0, z1, hgt) in ranges) {
      if (hgt <= 0.05) continue;
      for (final side in const [-1.0, 1.0]) {
        final l = side * 2.05;
        final a = cam.at(l, z0), b2 = cam.at(l, z1), cc = cam.at(l, z1, hgt), d = cam.at(l, z0, hgt);
        final far = cam.at(side * 6, z1, hgt), farB = cam.at(side * 6, z0, hgt);
        final path = Path()
          ..moveTo(a.dx, a.dy)
          ..lineTo(b2.dx, b2.dy)
          ..lineTo(cc.dx, cc.dy)
          ..lineTo(d.dx, d.dy)
          ..close();
        final rect = Rect.fromPoints(d, a);
        c.drawPath(
          path,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                const Color(0xFF1F5F99).withValues(alpha: 0.95),
                const Color(0xFF3D8FD1).withValues(alpha: 0.9),
                const Color(0xFF8FD3FF).withValues(alpha: 0.9),
              ],
            ).createShader(rect.isEmpty ? Rect.fromLTWH(0, 0, 1, 1) : rect),
        );
        // Top of the wall, back to the edge of the screen.
        c.drawPath(
          Path()
            ..moveTo(d.dx, d.dy)
            ..lineTo(cc.dx, cc.dy)
            ..lineTo(far.dx, far.dy)
            ..lineTo(farB.dx, farB.dy)
            ..close(),
          fillP(const Color(0xFF6FB8E8)),
        );
        c.drawLine(d, cc, strokeP(const Color(0xFFEAF8FF), 3));
        // Layers and fish.
        for (var k = 1; k < 4; k++) {
          c.drawLine(cam.at(l, z0, hgt * k / 4), cam.at(l, z1, hgt * k / 4), strokeP(alpha(const Color(0xFFFFFFFF), 0.12), 1.5));
        }
        for (var f = 0; f < 10; f++) {
          final fz = ((f * 13.0 + side * 5 - w.distance * 0.15) % 60 + 60) % 60 + z0;
          if (fz < max(z0, 0.5) || fz > min(z1, 50)) continue;
          final p = cam.at(l, fz, 1 + (f % 4) * 0.8);
          final s = cam.k(fz) * cam.unit * 0.25;
          c.drawOval(Rect.fromCenter(center: p, width: s * 2.2, height: s), fillP(alpha(const Color(0xFF0E3A66), 0.55)));
          c.drawPath(
            Path()
              ..moveTo(p.dx + s * side, p.dy)
              ..lineTo(p.dx + s * 1.7 * side, p.dy - s * 0.5)
              ..lineTo(p.dx + s * 1.7 * side, p.dy + s * 0.5)
              ..close(),
            fillP(alpha(const Color(0xFF0E3A66), 0.55)),
          );
        }
      }
    }
  }

  void _fog(Canvas c, Cam cam, Color sky) {
    final bottom = cam.at(0, 26).dy;
    final r = Rect.fromLTRB(0, cam.horizon - cam.h * 0.04, cam.w, bottom);
    c.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [sky.withValues(alpha: 0.0), sky.withValues(alpha: 0.75), sky.withValues(alpha: 0.0)],
          stops: const [0, 0.2, 1],
        ).createShader(r),
    );
  }

  // Roadside scenery.

  void _props(Canvas c, Cam cam, List<_Draw> out) {
    final w = world;
    const gap = 6.0;
    final first = ((w.distance - 4) / gap).floor();
    final last = ((w.distance + zView) / gap).floor();
    for (var j = first; j <= last; j++) {
      final d = j * gap;
      final z = d - w.distance;
      if (z < -4 || z > zView) continue;
      final b = w.biomeAt(d);
      if (b.side == 'sea' || w.has(Fx.part)) continue;
      for (final side in const [-1, 1]) {
        final h1 = _hash(j * 2 + (side > 0 ? 1 : 0));
        final h2 = _hash(j * 7 + (side > 0 ? 3 : 5));
        if (h2 < 0.18) continue;
        final lane = side * (2.5 + h1 * 2.6);
        out.add(
          _Draw(z + 0.01, () {
            final p = cam.at(lane, z);
            final s = cam.k(z) * cam.unit;
            c.save();
            c.translate(p.dx, p.dy);
            c.scale(s);
            _prop(c, b.side, side, h1, h2);
            c.restore();
          }),
        );
      }
    }
  }

  void _prop(Canvas c, String side, int dir, double h1, double h2) {
    final k = (h2 * 100).floor() % 10;
    switch (side) {
      case 'eden':
        if (k < 6) {
          _fruitTree(c, h1);
        } else if (k < 9) {
          _bush(c, const Color(0xFF4F9A3A), flowers: true);
        } else {
          drawObstacle(c, 'rock', 0);
        }
      case 'desert':
        if (k < 4) {
          drawObstacle(c, 'rock', 0);
        } else if (k < 8) {
          _acacia(c);
        } else {
          c.scale(1.4);
          drawObstacle(c, 'tent', 0);
        }
      case 'jericho':
        if (k < 6) {
          _palm(c, h1);
        } else {
          _house(c, const Color(0xFFC9A77A), dir);
        }
      case 'temple':
        if (k < 4) {
          _column(c);
        } else if (k < 7) {
          _olive(c);
        } else {
          _house(c, const Color(0xFFEDE3CE), dir);
        }
      case 'galilee':
        if (dir < 0) {
          if (k < 5) {
            c.translate(0, 0.2);
            drawObstacle(c, 'boat', 0);
          } else {
            _reeds(c);
          }
        } else if (k < 5) {
          _olive(c);
        } else if (k < 8) {
          _house(c, const Color(0xFFE8DCC4), dir);
        } else {
          _reeds(c);
        }
    }
  }

  void _fruitTree(Canvas c, double v) {
    final hgt = 2.6 + v * 1.4;
    c.drawLine(Offset.zero, Offset(0, -hgt), strokeP(const Color(0xFF6B4423), 0.28));
    final g = v > 0.5 ? const Color(0xFF3F8F4A) : const Color(0xFF4FA04A);
    for (final o in [Offset(0, -hgt - 0.5), Offset(-0.7, -hgt), Offset(0.7, -hgt), Offset(-0.35, -hgt - 1.0), Offset(0.4, -hgt - 0.9)]) {
      oval(c, o.dx, o.dy, 1.4, 1.1, fillP(g));
    }
    oval(c, -0.3, -hgt - 0.9, 0.8, 0.5, fillP(light(g, 0.15)));
    for (var i = 0; i < 7; i++) {
      final a = i * 0.9;
      oval(c, cos(a) * 0.8, -hgt - 0.5 + sin(a) * 0.55, 0.2, 0.2, fillP(v > 0.4 ? const Color(0xFFE0483B) : const Color(0xFFF2A33A)));
    }
  }

  void _bush(Canvas c, Color g, {bool flowers = false}) {
    for (final o in const [Offset(-0.4, -0.35), Offset(0.4, -0.35), Offset(0, -0.6)]) {
      oval(c, o.dx, o.dy, 0.9, 0.7, fillP(g));
    }
    if (flowers) {
      for (var i = 0; i < 6; i++) {
        oval(c, -0.6 + i * 0.24, -0.5 - (i % 2) * 0.3, 0.14, 0.14, fillP(i.isEven ? const Color(0xFFFFFFFF) : const Color(0xFFF28FB0)));
      }
    }
  }

  void _acacia(Canvas c) {
    c.drawLine(Offset.zero, const Offset(0.1, -2.0), strokeP(const Color(0xFF6B4A2E), 0.2));
    c.drawLine(const Offset(0.1, -1.6), const Offset(-0.7, -2.5), strokeP(const Color(0xFF6B4A2E), 0.1));
    c.drawLine(const Offset(0.1, -1.8), const Offset(0.8, -2.5), strokeP(const Color(0xFF6B4A2E), 0.1));
    oval(c, 0, -2.7, 2.6, 0.6, fillP(const Color(0xFF7A9A4A)));
    oval(c, 0.2, -2.85, 1.8, 0.4, fillP(const Color(0xFF8AAA5A)));
  }

  void _palm(Canvas c, double v) {
    final hgt = 3.2 + v * 1.3;
    final trunk = Path()
      ..moveTo(-0.12, 0)
      ..quadraticBezierTo(0.3, -hgt * 0.5, 0.1, -hgt)
      ..lineTo(0.25, -hgt)
      ..quadraticBezierTo(0.45, -hgt * 0.5, 0.12, 0)
      ..close();
    c.drawPath(trunk, fillP(const Color(0xFF8A6A3E)));
    final top = Offset(0.18, -hgt);
    for (var i = 0; i < 7; i++) {
      final a = -pi + i * pi / 6;
      final tip = top + Offset(cos(a) * 1.5, sin(a) * 0.7 + 0.5);
      c.drawPath(
        Path()
          ..moveTo(top.dx, top.dy)
          ..quadraticBezierTo((top.dx + tip.dx) / 2, top.dy - 0.5, tip.dx, tip.dy)
          ..quadraticBezierTo((top.dx + tip.dx) / 2, top.dy - 0.2, top.dx, top.dy)
          ..close(),
        fillP(i.isEven ? const Color(0xFF3F7F3A) : const Color(0xFF4F9444)),
      );
    }
    for (var i = 0; i < 3; i++) {
      oval(c, top.dx - 0.15 + i * 0.15, top.dy + 0.15, 0.14, 0.14, fillP(const Color(0xFF8A4A2A)));
    }
  }

  void _olive(Canvas c) {
    final t = Path()
      ..moveTo(-0.15, 0)
      ..quadraticBezierTo(-0.3, -0.8, 0, -1.6)
      ..lineTo(0.15, -1.6)
      ..quadraticBezierTo(0.05, -0.8, 0.2, 0)
      ..close();
    c.drawPath(t, fillP(const Color(0xFF6B5A44)));
    for (final o in const [Offset(0, -2.0), Offset(-0.6, -1.7), Offset(0.6, -1.75), Offset(0.1, -2.4)]) {
      oval(c, o.dx, o.dy, 1.2, 0.8, fillP(const Color(0xFF7E9A6A)));
    }
    oval(c, -0.2, -2.2, 0.7, 0.4, fillP(const Color(0xFF94B07E)));
  }

  void _column(Canvas c) {
    c.drawRect(const Rect.fromLTRB(-0.22, -3.2, 0.22, 0), fillP(const Color(0xFFF2EBDD)));
    for (var i = 0; i < 3; i++) {
      c.drawLine(Offset(-0.12 + i * 0.12, -3.1), Offset(-0.12 + i * 0.12, -0.1), strokeP(const Color(0xFFD9CBB0), 0.03));
    }
    c.drawRect(const Rect.fromLTRB(-0.32, -3.4, 0.32, -3.2), fillP(const Color(0xFFE2D5BB)));
    c.drawRect(const Rect.fromLTRB(-0.3, -0.15, 0.3, 0), fillP(const Color(0xFFE2D5BB)));
  }

  void _house(Canvas c, Color col, int dir) {
    final r = Rect.fromLTRB(-1.0, -1.7, 1.0, 0);
    c.drawRect(r, fillP(col));
    c.drawRect(Rect.fromLTRB(r.left - 0.08, r.top - 0.15, r.right + 0.08, r.top), fillP(dark(col, 0.15)));
    c.drawRect(Rect.fromLTRB(-dir * 0.2 - 0.22, -0.9, -dir * 0.2 + 0.22, 0), fillP(dark(col, 0.55)));
    c.drawRect(Rect.fromLTRB(dir * 0.55 - 0.15, -1.35, dir * 0.55 + 0.15, -1.05), fillP(dark(col, 0.45)));
    c.drawLine(Offset(r.left + 0.15, r.top - 0.15), Offset(r.left + 0.15, r.top - 0.55), strokeP(dark(col, 0.2), 0.05));
    c.drawLine(Offset(r.left + 0.15, r.top - 0.55), Offset(r.left + 0.7, r.top - 0.55), strokeP(dark(col, 0.2), 0.05));
  }

  void _reeds(Canvas c) {
    for (var i = -3; i <= 3; i++) {
      c.drawLine(Offset(i * 0.08, 0), Offset(i * 0.18, -1.1 - (i.abs() % 2) * 0.3), strokeP(const Color(0xFF6E8A3A), 0.05));
      oval(c, i * 0.18, -1.15 - (i.abs() % 2) * 0.3, 0.06, 0.2, fillP(const Color(0xFF7A5A30)));
    }
  }

  // Things on the road.

  void _place(Canvas c, Cam cam, double lane, double z, double h, double scale, void Function() draw) {
    final p = cam.at(lane, z, h);
    final s = cam.k(z) * cam.unit * scale;
    c.save();
    c.translate(p.dx, p.dy);
    c.scale(s);
    draw();
    c.restore();
  }

  void _shadow(Canvas c, Cam cam, double lane, double z, double width, double a) {
    final p = cam.at(lane, z);
    final s = cam.k(z) * cam.unit;
    c.drawOval(Rect.fromCenter(center: p, width: width * s, height: width * s * 0.28), fillP(alpha(const Color(0xFF000000), a)));
  }

  void _things(Canvas c, Cam cam, List<_Draw> out) {
    final w = world;
    final t = w.time;
    for (final o in w.obstacles) {
      final z = o.d - w.distance;
      if (z > zView || z < -4) continue;
      out.add(
        _Draw(z, () {
          if (o.kind == ObKind.pit) {
            final col = o.sprite == 'puddle' ? const Color(0xFF3D8FD1) : const Color(0xFF2A1E16);
            _quad(c, cam, o.lane - 0.48, o.lane + 0.48, z - 1.1, z + 1.1, fillP(col));
            _quad(c, cam, o.lane - 0.4, o.lane + 0.4, z - 0.9, z + 0.6, fillP(dark(col, 0.4)));
            return;
          }
          if (o.dead) {
            final a = (1 - o.deadT / 0.6).clamp(0.0, 1.0);
            c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, a));
            _place(c, cam, o.lane.toDouble(), z, o.deadT * 3, 1 - o.deadT * 0.6, () => drawObstacle(c, o.sprite, t));
            c.restore();
            return;
          }
          _shadow(c, cam, o.lane.toDouble(), z, 1.3, 0.18);
          _place(c, cam, o.lane.toDouble(), z, 0, 1, () => drawObstacle(c, o.sprite, t));
        }),
      );
    }
    for (final p in w.pickups) {
      final z = p.d - w.distance;
      if (z > zView || z < -3) continue;
      out.add(
        _Draw(z - 0.01, () {
          final bob = sin(t * 4 + p.d) * 0.08;
          switch (p.kind) {
            case PickKind.manna:
              _place(c, cam, p.lane, z, p.h + bob, 1, () => drawManna(c, t + p.d));
            case PickKind.gift:
              _shadow(c, cam, p.lane, z, 0.7, 0.15);
              _place(c, cam, p.lane, z, p.h + bob * 2, 1, () => drawGift(c, p.gift!, t));
            case PickKind.sling:
              _shadow(c, cam, p.lane, z, 0.6, 0.15);
              _place(c, cam, p.lane, z, p.h + bob * 2, 1.3, () {
                oval(c, 0, 0, 1.3, 1.3, fillP(alpha(kGold, 0.25 + 0.15 * sin(t * 8))));
                c.drawCircle(Offset.zero, 0.45, strokeP(alpha(kGold, 0.8), 0.05));
                drawItem(c, QuestItem.stone, at: const Offset(0, 0.1), size: 1.4);
              });
            case PickKind.item:
              _shadow(c, cam, p.lane, z, 0.6, 0.15);
              _place(c, cam, p.lane, z, p.h - 0.4 + bob, 1.1, () {
                oval(c, 0, -0.2, 1.0, 1.0, fillP(alpha(const Color(0xFF8FD3FF), 0.25 + 0.1 * sin(t * 6))));
                drawItem(c, p.item, t: t);
              });
          }
        }),
      );
    }
    final m = w.meet;
    if (m != null) {
      final z = m.d - w.distance;
      if (z < zView && z > -8) {
        final lane = m.side * 2.55;
        out.add(
          _Draw(z, () {
            _shadow(c, cam, lane, z, 1.4, 0.2);
            _place(c, cam, lane, z, 0, 1.1, () {
              final comp = m.helper.companion;
              if (comp != 'tree') {
                c.save();
                if (m.side > 0) c.scale(-1, 1);
                drawCompanion(c, comp, t);
                c.restore();
              }
              if (comp == 'tree') {
                drawCompanion(c, comp, t);
                c.translate(0.1, -1.7);
                c.scale(0.7);
              }
              if (!m.done) {
                c.drawCircle(const Offset(0, -2.3), 0.22 + 0.04 * sin(t * 8), fillP(const Color(0xFFF2C94C)));
                c.drawRect(const Rect.fromLTRB(-0.04, -2.42, 0.04, -2.27), fillP(const Color(0xFF3A2A10)));
                c.drawCircle(const Offset(0, -2.2), 0.035, fillP(const Color(0xFF3A2A10)));
              }
              final wave = m.done ? 0.0 : sin(t * 8) * 0.2;
              c.save();
              c.rotate(wave * 0.05);
              drawFigure(c, m.helper.look, front: true, t: t);
              c.restore();
            });
          }),
        );
      }
    }
    // Goliath, his spears, and the stone that brings him down.
    final g = w.giant;
    if (g != null) {
      if (g.warn > 0) {
        out.add(_Draw(g.z - 1, () {
          final a = 0.25 + 0.2 * sin(t * 30);
          _quad(c, cam, g.warnLane - 0.48, g.warnLane + 0.48, 1, g.z - 2, fillP(alpha(const Color(0xFFFF3B30), a)));
        }));
      }
      out.add(_Draw(g.z, () {
        final fade = 1 - g.fade;
        if (fade < 1) c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, fade));
        _shadow(c, cam, 0, g.z, 4.4, 0.25);
        _place(c, cam, 0, g.z, 0, 4.2, () => drawGoliath(c, t, throwing: g.warn > 0, fall: g.fall));
        if (fade < 1) c.restore();
      }));
      if (g.phase == 'sling') {
        final z = g.z * g.sling;
        final h = (w.y + 1.5) + (6.6 - w.y - 1.5) * g.sling + sin(g.sling * pi) * 2;
        out.add(_Draw(z, () => _place(c, cam, w.x * (1 - g.sling), z, h, 1, () {
              c.drawCircle(Offset.zero, 0.16, fillP(const Color(0xFFB9B4AA)));
              c.drawCircle(Offset.zero, 0.3, fillP(alpha(kGold, 0.35)));
            })));
      }
    }
    // Pharaoh's army behind you.
    if (w.chaseShow > 0.02) {
      final z = -1.45 - (1 - w.chaseShow) * 3.2;
      for (final side in const [-1.0, 1.0]) {
        final zz = z + (side > 0 ? 0.25 : 0);
        out.add(_Draw(zz, () {
          final bob = sin(t * 15 + side) * 0.05;
          _place(c, cam, w.x + side * 1.05, zz, bob, 1.0, () => drawArmyChariot(c, t + side, w.phase * 1.4 + side));
        }));
      }
    }
    // Animals running ahead (Noah), lions beside you (Daniel).
    if (w.has(Fx.stampede)) {
      for (var i = 0; i < 5; i++) {
        final z = 3.5 + (i * 2.3) + sin(t * 2 + i) * 0.4;
        final lane = (i % 3) - 1.0;
        out.add(_Draw(z, () => _place(c, cam, lane, z, 0, 0.9, () => drawRunningAnimal(c, i, w.phase + i))));
      }
    }
    final guard = w.effect(Fx.guard);
    if (guard != null && guard.style == 'lions') {
      for (final s in const [-1.0, 1.0]) {
        out.add(_Draw(0.6, () => _place(c, cam, w.x + s * 0.85, 0.6, 0, 0.85, () => drawLion(c, front: false, phase: w.phase * 1.3 + s))));
      }
    }
    for (final p in w.particles) {
      final z = p.d - w.distance;
      if (z < -3 || z > zView) continue;
      out.add(
        _Draw(z - 0.02, () {
          final pt = cam.at(p.lane, z, p.h);
          final s = cam.k(z) * cam.unit * p.size;
          c.drawRect(Rect.fromCenter(center: pt, width: s, height: s), fillP(alpha(p.color, (p.life / p.max).clamp(0.0, 1.0))));
        }),
      );
    }
    for (final s in w.stones) {
      final tz = s.target.d - w.distance;
      final z = tz * s.t;
      final lane = s.fromLane + (s.target.lane - s.fromLane) * s.t;
      final h = s.fromH + (0.8 - s.fromH) * s.t + sin(s.t * pi) * 1.2;
      out.add(
        _Draw(
          z,
          () => _place(c, cam, lane, z, h, 1, () {
            c.drawCircle(Offset.zero, 0.13, fillP(const Color(0xFFB9B4AA)));
            c.drawCircle(const Offset(-0.03, -0.03), 0.05, fillP(const Color(0xFFE2DED6)));
          }),
        ),
      );
    }
  }

  // The runner.

  void _runner(Canvas c, Cam cam) {
    final w = world;
    final t = w.time;
    final look = w.runner.look;
    final flying = w.flying;
    final ride = w.has(Fx.ride);
    final chariot = w.has(Fx.chariot);
    final fly = w.effect(Fx.fly);
    final guard = w.effect(Fx.guard);
    final smash = w.effect(Fx.smash);
    final magnet = w.effect(Fx.magnet);

    // Shadow stays on the ground.
    final shrink = 1 / (1 + w.y * 0.5);
    _shadow(c, cam, w.x, 0, 1.0 * shrink * (ride ? 1.6 : 1), 0.25 * shrink);

    final blink = w.grace > 0 && !flying && (t * 14).floor().isEven;
    final p = cam.at(w.x, 0, w.y);
    c.save();
    c.translate(p.dx, p.dy);
    c.scale(cam.unit);
    if (blink) c.saveLayer(null, Paint()..color = const Color.fromRGBO(0, 0, 0, 0.45));

    // Behind the runner.
    if (magnet != null) {
      if (magnet.style == 'pillar') {
        final fl = Path()
          ..moveTo(-0.55, 0.1)
          ..quadraticBezierTo(-0.8 + sin(t * 9) * 0.1, -2.2, 0, -4.2)
          ..quadraticBezierTo(0.8 + sin(t * 11) * 0.1, -2.2, 0.55, 0.1)
          ..close();
        c.drawPath(fl, fillP(alpha(const Color(0xFFFF8A3C), 0.45)));
        c.drawPath(fl, fillP(alpha(const Color(0xFFFFD27A), 0.2)));
      } else {
        final r = 1.1 + 0.08 * sin(t * 6);
        c.drawCircle(const Offset(0, -0.9), r, strokeP(alpha(magnet.style == 'net' ? const Color(0xFFCDB487) : kGold, 0.6), 0.05));
        if (magnet.style == 'net') {
          for (var i = 0; i < 8; i++) {
            final a = i * pi / 4 + t;
            c.drawLine(const Offset(0, -0.9), Offset(cos(a) * r, -0.9 + sin(a) * r), strokeP(alpha(const Color(0xFFCDB487), 0.4), 0.02));
          }
        }
      }
    }
    if (guard != null && (guard.style == 'hand' || guard.style.isEmpty)) {
      c.save();
      c.translate(0, -1.0 + sin(t * 3) * 0.05);
      c.drawCircle(Offset.zero, 1.25, fillP(alpha(const Color(0xFFFFE08A), 0.18)));
      drawGiftIcon(c, Gift.hand, 1.3, color: alpha(const Color(0xFFF2C94C), 0.5));
      c.restore();
    }
    if (guard != null && guard.style == 'zeal') {
      for (var i = 0; i < 6; i++) {
        final x = -0.5 + i * 0.2;
        final len = 0.6 + _hash((t * 20).floor() + i) * 0.8;
        c.drawLine(Offset(x, -0.2), Offset(x * 1.4, -0.2 + len), strokeP(alpha(const Color(0xFFFF5A3C), 0.6), 0.06));
      }
      c.drawCircle(const Offset(0, -0.9), 1.0, fillP(alpha(const Color(0xFFFF5A3C), 0.15)));
    }
    if (smash != null) {
      c.drawCircle(
        const Offset(0, -0.9),
        1.0 + 0.1 * sin(t * 12),
        fillP(alpha(smash.style == 'sword' ? const Color(0xFF8FD3FF) : const Color(0xFFFF9A3C), 0.22)),
      );
    }
    if (w.has(Fx.dominion)) {
      c.drawCircle(const Offset(0, -0.9), 1.05, strokeP(alpha(const Color(0xFF7CE38B), 0.7), 0.05));
    }
    if (fly != null && fly.style == 'ladder') {
      for (var i = 0; i < 2; i++) {
        final x = i == 0 ? -0.45 : 0.45;
        c.drawLine(Offset(x, 1.5), Offset(x * 0.4, -12), strokeP(alpha(const Color(0xFFFFE08A), 0.7), 0.06));
      }
      for (var k = 0; k < 14; k++) {
        final y = 1.2 - k * 0.9 + (t * 2 % 0.9);
        final f = (1.5 - y) / 13.5;
        final x = 0.45 * (1 - f * 0.6);
        c.drawLine(Offset(-x, y), Offset(x, y), strokeP(alpha(const Color(0xFFFFE08A), 0.6), 0.05));
      }
    }
    final wings = fly != null && (fly.style == 'wings' || fly.style.isEmpty);
    if (wings) {
      final flap = sin(t * 10) * 0.35;
      for (final s in const [-1.0, 1.0]) {
        c.save();
        c.translate(s * 0.15, -1.15);
        c.rotate(s * (flap - 0.2));
        final wp = Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(s * 0.6, -0.9, s * 1.5, -0.7)
          ..quadraticBezierTo(s * 1.2, -0.4, s * 1.4, -0.2)
          ..quadraticBezierTo(s * 1.0, 0.0, s * 1.1, 0.25)
          ..quadraticBezierTo(s * 0.5, 0.3, 0, 0.1)
          ..close();
        c.drawPath(wp, fillP(const Color(0xFFFFFFFF)));
        c.drawPath(wp, strokeP(const Color(0xFFD9E6F2), 0.03));
        c.restore();
      }
    }
    if (fly != null && fly.style == 'water') {
      for (var i = 0; i < 3; i++) {
        final r = ((t * 1.5 + i / 3) % 1);
        c.drawOval(
          Rect.fromCenter(center: const Offset(0, 0.05), width: 0.6 + r * 1.6, height: (0.6 + r * 1.6) * 0.3),
          strokeP(alpha(const Color(0xFF8FD3FF), 1 - r), 0.04),
        );
      }
      c.drawOval(Rect.fromCenter(center: const Offset(0, 0.05), width: 1.4, height: 0.35), fillP(alpha(const Color(0xFF3D8FD1), 0.35)));
    }
    if (chariot) {
      // Horses of fire pulling ahead.
      for (final s in const [-0.45, 0.45]) {
        c.save();
        c.translate(s, -0.55 + sin(t * 14 + s) * 0.05);
        c.scale(0.75);
        oval(c, 0, -0.7, 0.55, 0.75, fillP(const Color(0xFFFF7A2F)));
        oval(c, 0, -1.25, 0.4, 0.5, fillP(const Color(0xFFFFB14A)));
        for (var i = 0; i < 4; i++) {
          final fl = Path()
            ..moveTo(-0.15 + i * 0.1, -1.4)
            ..lineTo(-0.1 + i * 0.1 + sin(t * 20 + i) * 0.05, -1.85)
            ..lineTo(-0.05 + i * 0.1, -1.4)
            ..close();
          c.drawPath(fl, fillP(const Color(0xFFFFE08A)));
        }
        c.restore();
      }
    }
    if (ride) {
      drawCamel(c, front: false, phase: w.phase * 1.2, back: true);
      c.translate(0, -1.35);
    }

    // The runner.
    c.save();
    if (w.sliding) {
      c.translate(0, 0.05);
      c.scale(1.1, 0.55);
    }
    drawFigure(
      c,
      look,
      front: false,
      phase: w.phase,
      running: !flying && !ride && !w.airborne,
      air: w.airborne || ride,
      seated: ride || chariot,
      t: t,
    );
    if (smash != null && smash.style == 'sword') {
      c.drawLine(const Offset(0.34, -0.86), const Offset(0.7, -2.1), strokeP(const Color(0xFFE6F7FF), 0.08));
      c.drawLine(const Offset(0.34, -0.86), const Offset(0.7, -2.1), strokeP(alpha(const Color(0xFF8FD3FF), 0.5), 0.22));
    }
    c.restore();

    if (chariot) {
      final box = RRect.fromRectAndRadius(const Rect.fromLTRB(-0.55, -0.85, 0.55, -0.1), const Radius.circular(0.08));
      c.drawRRect(box, fillP(const Color(0xFFE0A030)));
      c.drawRRect(box, strokeP(const Color(0xFFFFE08A), 0.05));
      for (final s in const [-0.62, 0.62]) {
        oval(c, s, -0.3, 0.16, 0.7, fillP(const Color(0xFFB0742A)));
      }
      for (var i = 0; i < 7; i++) {
        final x = -0.5 + i * 0.166;
        final len = 0.6 + _hash((t * 24).floor() + i) * 0.9;
        final fl = Path()
          ..moveTo(x - 0.1, -0.1)
          ..quadraticBezierTo(x, len * 0.5, x + sin(t * 30 + i) * 0.1, len)
          ..quadraticBezierTo(x + 0.05, len * 0.5, x + 0.1, -0.1)
          ..close();
        c.drawPath(fl, fillP(i.isEven ? const Color(0xFFFF7A2F) : const Color(0xFFFFC24A)));
      }
    }

    // Shields from Joseph's coat, John, Esther, or the Samaritan.
    for (var i = 0; i < min(w.shields, 4); i++) {
      final col = _stripes(i);
      c.drawOval(
        Rect.fromCenter(center: const Offset(0, -0.95), width: 1.6 + i * 0.18, height: 2.2 + i * 0.18),
        strokeP(alpha(col, 0.55), 0.05),
      );
    }
    if (w.has(Fx.blessing) || w.has(Fx.multiplier)) {
      for (var i = 0; i < 5; i++) {
        final a = t * 2.5 + i * pi * 2 / 5;
        final pos = Offset(cos(a) * 0.75, -1.0 + sin(a) * 0.35);
        oval(c, pos.dx, pos.dy, 0.14, 0.14, fillP(w.has(Fx.blessing) ? const Color(0xFF7CE38B) : kGold));
      }
    }

    if (blink) c.restore();
    c.restore();
  }

  Color _stripes(int i) => const [Color(0xFFE05A47), Color(0xFFF2C14E), Color(0xFF5DB565), Color(0xFF3E8FD1)][i % 4];

  // Screen effects.

  void _overlays(Canvas c, Size size) {
    final w = world;
    final r = Offset.zero & size;
    if (w.has(Fx.slowmo)) {
      c.drawRect(
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [const Color(0xFF6A4CC9).withValues(alpha: 0.0), const Color(0xFF6A4CC9).withValues(alpha: 0.35)],
            stops: const [0.55, 1],
          ).createShader(r),
      );
    }
    if (w.has(Fx.chariot) || w.boost > 1.25) {
      final p = strokeP(alpha(const Color(0xFFFFFFFF), 0.35), 2);
      for (var i = 0; i < 14; i++) {
        final a = _hash(i * 31 + (w.time * 30).floor()) * pi * 2;
        final r0 = size.shortestSide * (0.45 + _hash(i * 17) * 0.3);
        final ctr = Offset(size.width / 2, size.height * 0.36);
        c.drawLine(ctr + Offset(cos(a), sin(a)) * r0, ctr + Offset(cos(a), sin(a)) * (r0 + 60), p);
      }
    }
    final rain = w.effect(Fx.rain);
    if (rain != null) {
      for (var i = 0; i < 18; i++) {
        final x = _hash(i * 13) * size.width;
        final y = ((w.time * (120 + _hash(i) * 80) + _hash(i * 5) * size.height) % (size.height * 0.8));
        c.save();
        c.translate(x, y);
        c.scale(size.width / 18);
        switch (rain.style) {
          case 'ravens':
            if (i % 3 == 0) drawRaven(c, w.time + i);
            if (i % 3 != 0) drawManna(c, w.time + i);
          case 'leaves':
            oval(c, 0, 0, 0.4, 0.2, fillP(i.isEven ? const Color(0xFF5DB565) : const Color(0xFFE0483B)));
          default:
            drawManna(c, w.time + i);
        }
        c.restore();
      }
    }
    if (w.seaClosing) {
      final k = ((w.biomeT - 0.72) / 0.28).clamp(0.0, 1.0);
      final top = size.height * (0.93 - 0.08 * k);
      final wave = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width + 10; x += 10) {
        wave.lineTo(x, top + sin(x / 26 + w.time * 9) * 9 + sin(x / 11 - w.time * 13) * 4);
      }
      wave
        ..lineTo(size.width, size.height)
        ..close();
      c.drawPath(
          wave,
          Paint()
            ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [
              Color(0xFFEAF8FF),
              Color(0xFF6FB8E8),
              Color(0xFF1F5F99),
            ], stops: [0, 0.12, 1]).createShader(Rect.fromLTWH(0, top - 12, size.width, size.height - top + 12)));
      for (var i = 0; i < 14; i++) {
        final x = _hash(i * 3 + (w.time * 8).floor()) * size.width;
        final y = top - 8 - _hash(i * 5 + (w.time * 8).floor()) * 40;
        c.drawCircle(Offset(x, y), 3 + _hash(i) * 4, fillP(alpha(const Color(0xFFFFFFFF), 0.7)));
      }
    }
    if (w.flash > 0) {
      c.drawRect(r, fillP(alpha(w.flashColor, (w.flash * 1.4).clamp(0.0, 0.9))));
    }
  }
}
