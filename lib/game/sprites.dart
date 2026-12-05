import 'dart:math';

import 'package:flutter/painting.dart';

import 'data.dart';

// Everything here draws in "units": the origin is on the ground, 1 unit is
// about a cubit, and up is negative y.

Paint fillP(Color c) => Paint()..color = c;
Paint strokeP(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;
Color dark(Color c, [double t = 0.25]) => Color.lerp(c, const Color(0xFF000000), t)!;
Color light(Color c, [double t = 0.25]) => Color.lerp(c, const Color(0xFFFFFFFF), t)!;
Color alpha(Color c, double a) => c.withValues(alpha: a);

const _stripes = [Color(0xFFE05A47), Color(0xFFF2C14E), Color(0xFF5DB565), Color(0xFF3E8FD1), Color(0xFF8F5AC9), Color(0xFFF08A3C)];

void oval(Canvas c, double cx, double cy, double w, double h, Paint p) =>
    c.drawOval(Rect.fromCenter(center: Offset(cx, cy), width: w, height: h), p);

// People.

void drawFigure(
  Canvas c,
  Look l, {
  required bool front,
  double phase = 0,
  bool running = false,
  bool air = false,
  bool seated = false,
  double t = 0,
}) {
  final skin = l.skin;
  final robe = l.robe;
  final hem = l.female ? -0.26 : -0.4;
  final headY = l.young ? -1.5 : -1.55;
  final headR = l.young ? 0.2 : 0.19;

  // Mantle behind the body when seen from the front.
  if (l.mantle && front) {
    final m = Path()
      ..moveTo(-0.26, -1.36)
      ..lineTo(-0.4, -0.5)
      ..lineTo(0.4, -0.5)
      ..lineTo(0.26, -1.36)
      ..close();
    c.drawPath(m, fillP(dark(l.sash, 0.1)));
  }

  // Legs.
  if (!seated) {
    for (var i = 0; i < 2; i++) {
      final side = i == 0 ? -1.0 : 1.0;
      final s = running ? sin(phase + i * pi) : 0.0;
      final lift = air ? 0.2 + 0.05 * side : max(0.0, s) * 0.24;
      final fx = side * (0.12 + (running ? s * 0.03 : 0));
      c.drawLine(Offset(side * 0.09, -0.6), Offset(fx, -lift - 0.06), strokeP(dark(skin, 0.08), 0.11));
      oval(c, fx, -lift - 0.03, 0.17, 0.08, fillP(const Color(0xFF5A3A22)));
    }
  }

  // Robe.
  final flare = running ? sin(phase) * 0.04 : 0.0;
  final body = Path()
    ..moveTo(-0.22, -1.36)
    ..quadraticBezierTo(-0.3, -0.9, -0.33 + flare, hem)
    ..quadraticBezierTo(0, hem + 0.05, 0.33 + flare, hem)
    ..quadraticBezierTo(0.3, -0.9, 0.22, -1.36)
    ..close();
  c.drawPath(body, fillP(robe));
  if (l.striped) {
    c.save();
    c.clipPath(body);
    for (var i = 0; i < 8; i++) {
      c.drawRect(Rect.fromLTWH(-0.4 + i * 0.1, -1.4, 0.1, 1.2), fillP(_stripes[i % _stripes.length]));
    }
    c.restore();
  }
  // Fold shading.
  c.drawPath(
    Path()
      ..moveTo(0.05, -1.2)
      ..quadraticBezierTo(0.18, -0.8, 0.2 + flare, hem + 0.02)
      ..lineTo(0.33 + flare, hem)
      ..quadraticBezierTo(0.3, -0.9, 0.22, -1.36)
      ..close(),
    fillP(alpha(const Color(0xFF000000), 0.12)),
  );
  c.drawLine(Offset(-0.32 + flare, hem), Offset(0.32 + flare, hem), strokeP(dark(robe, 0.3), 0.04));
  // Sash.
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-0.27, -0.92, 0.27, -0.83), const Radius.circular(0.03)), fillP(l.sash));
  if (front) {
    c.drawLine(const Offset(0.08, -0.85), Offset(0.1 + flare, -0.62), strokeP(l.sash, 0.05));
  }

  // Mantle over the back.
  if (l.mantle && !front) {
    final m = Path()
      ..moveTo(-0.25, -1.38)
      ..quadraticBezierTo(-0.36, -1.0, -0.3, -0.62)
      ..lineTo(0.3, -0.62)
      ..quadraticBezierTo(0.36, -1.0, 0.25, -1.38)
      ..close();
    c.drawPath(m, fillP(dark(l.sash, 0.05)));
    for (var i = 0; i < 6; i++) {
      final x = -0.25 + i * 0.1;
      c.drawLine(Offset(x, -0.75), Offset(x + 0.02, -0.62), strokeP(dark(l.sash, 0.3), 0.025));
    }
  }

  // Arms.
  final hands = <Offset>[];
  for (var i = 0; i < 2; i++) {
    final side = i == 0 ? -1.0 : 1.0;
    final s = running ? -sin(phase + i * pi) * 0.17 : 0.0;
    final hand = Offset(side * 0.34, -0.86 + s);
    c.drawLine(Offset(side * 0.22, -1.27), hand, strokeP(dark(robe, 0.08), 0.13));
    hands.add(hand);
  }

  // Neck and head.
  c.drawRect(Rect.fromLTRB(-0.06, headY + 0.1, 0.06, -1.32), fillP(dark(skin, 0.1)));
  if (l.longHair && l.head != Head.veil && l.head != Head.hood) {
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(-0.22, headY - 0.1, 0.22, headY + 0.36), const Radius.circular(0.12)), fillP(l.hair));
  }
  if (l.head == Head.veil || l.head == Head.hood) {
    final v = Path()
      ..moveTo(-0.26, -1.24)
      ..quadraticBezierTo(-0.3, headY - 0.3, 0, headY - 0.27)
      ..quadraticBezierTo(0.3, headY - 0.3, 0.26, -1.24)
      ..close();
    c.drawPath(v, fillP(l.headColor));
  }
  if (front) {
    oval(c, 0, headY - 0.02, headR * 2.1, headR * 2.1, fillP(l.hair));
    oval(c, 0, headY + 0.03, headR * 1.7, headR * 1.95, fillP(skin));
    // Eyes and a smile.
    final ey = headY + 0.01;
    oval(c, -0.065, ey, 0.045, 0.055, fillP(const Color(0xFF2A1A10)));
    oval(c, 0.065, ey, 0.045, 0.055, fillP(const Color(0xFF2A1A10)));
    oval(c, -0.058, ey - 0.012, 0.014, 0.014, fillP(const Color(0xFFFFFFFF)));
    oval(c, 0.072, ey - 0.012, 0.014, 0.014, fillP(const Color(0xFFFFFFFF)));
    oval(c, -0.12, ey + 0.07, 0.06, 0.035, fillP(alpha(const Color(0xFFE06A5A), 0.35)));
    oval(c, 0.12, ey + 0.07, 0.06, 0.035, fillP(alpha(const Color(0xFFE06A5A), 0.35)));
    if (l.beard) {
      final b = Path()
        ..moveTo(-0.16, ey + 0.02)
        ..quadraticBezierTo(-0.17, ey + 0.26, 0, ey + 0.3)
        ..quadraticBezierTo(0.17, ey + 0.26, 0.16, ey + 0.02)
        ..quadraticBezierTo(0.1, ey + 0.1, 0, ey + 0.1)
        ..quadraticBezierTo(-0.1, ey + 0.1, -0.16, ey + 0.02)
        ..close();
      c.drawPath(b, fillP(l.hair));
      c.drawLine(Offset(-0.04, ey + 0.12), Offset(0.04, ey + 0.12), strokeP(dark(skin, 0.45), 0.022));
    } else {
      c.drawArc(
        Rect.fromCenter(center: Offset(0, ey + 0.08), width: 0.1, height: 0.07),
        0.2,
        pi - 0.4,
        false,
        strokeP(dark(skin, 0.5), 0.022),
      );
    }
    // Fringe.
    c.drawArc(
      Rect.fromCenter(center: Offset(0, headY - 0.04), width: headR * 1.8, height: headR * 1.5),
      pi + 0.2,
      pi - 0.4,
      false,
      strokeP(l.hair, 0.07),
    );
  } else {
    oval(c, -headR * 0.95, headY + 0.02, 0.06, 0.09, fillP(skin));
    oval(c, headR * 0.95, headY + 0.02, 0.06, 0.09, fillP(skin));
    oval(c, 0, headY, headR * 2, headR * 2.05, fillP(l.hair));
    if (l.beard) {
      oval(c, -0.13, headY + 0.13, 0.09, 0.12, fillP(l.hair));
      oval(c, 0.13, headY + 0.13, 0.09, 0.12, fillP(l.hair));
    }
  }

  // Headwear.
  switch (l.head) {
    case Head.headband:
      c.drawRect(Rect.fromLTRB(-headR, headY - 0.08, headR, headY - 0.03), fillP(l.headColor));
      if (!front) {
        c.drawLine(Offset(0.02, headY - 0.05), Offset(0.06, headY + 0.22 + sin(t * 9) * 0.03), strokeP(l.headColor, 0.035));
        c.drawLine(Offset(0.0, headY - 0.05), Offset(-0.05, headY + 0.2), strokeP(l.headColor, 0.035));
      }
    case Head.turban:
      oval(c, 0, headY - 0.11, headR * 2.3, headR * 1.3, fillP(l.headColor));
      for (var i = 0; i < 3; i++) {
        c.drawArc(
          Rect.fromCenter(center: Offset(0, headY - 0.06 - i * 0.06), width: headR * 2.1, height: 0.12),
          0.1,
          pi - 0.2,
          false,
          strokeP(dark(l.headColor, 0.2), 0.018),
        );
      }
    case Head.crown:
      final cr = Path()..moveTo(-0.17, headY - 0.13);
      for (var i = 0; i < 5; i++) {
        final x = -0.17 + i * 0.085;
        cr.lineTo(x + 0.04, headY - 0.32);
        cr.lineTo(x + 0.085, headY - 0.17);
      }
      cr
        ..lineTo(0.17, headY - 0.08)
        ..lineTo(-0.17, headY - 0.08)
        ..close();
      c.drawPath(cr, fillP(l.headColor));
      c.drawPath(cr, strokeP(dark(l.headColor, 0.3), 0.015));
      oval(c, 0, headY - 0.13, 0.04, 0.04, fillP(const Color(0xFFD13B4A)));
    case Head.veil || Head.hood:
      final v = Path()
        ..moveTo(-headR - 0.05, headY + 0.2)
        ..quadraticBezierTo(-headR - 0.08, headY - headR - 0.12, 0, headY - headR - 0.1)
        ..quadraticBezierTo(headR + 0.08, headY - headR - 0.12, headR + 0.05, headY + 0.2);
      if (front) {
        v
          ..quadraticBezierTo(headR - 0.02, headY - 0.1, 0, headY - 0.14)
          ..quadraticBezierTo(-headR + 0.02, headY - 0.1, -headR - 0.05, headY + 0.2);
      } else {
        v.quadraticBezierTo(0, headY + 0.3, -headR - 0.05, headY + 0.2);
      }
      v.close();
      c.drawPath(v, fillP(l.headColor));
      c.drawPath(v, strokeP(dark(l.headColor, 0.15), 0.015));
    case Head.wreath:
      for (var i = 0; i < 9; i++) {
        final a = pi + i * pi / 8;
        final p = Offset(cos(a) * headR * 1.02, headY - 0.04 + sin(a) * headR * 0.55);
        oval(c, p.dx, p.dy, 0.08, 0.05, fillP(i.isEven ? l.headColor : dark(l.headColor, 0.2)));
      }
    case Head.none:
  }

  // Hands and what they carry.
  for (final h in hands) {
    oval(c, h.dx, h.dy, 0.11, 0.11, fillP(skin));
  }
  drawProp(c, l.prop, hands[1], hands[0], front: front, t: t, look: l);
}

void drawProp(Canvas c, Prop p, Offset hand, Offset other, {required bool front, double t = 0, required Look look}) {
  const wood = Color(0xFF7A5230);
  switch (p) {
    case Prop.staff:
      c.drawLine(Offset(hand.dx + 0.02, hand.dy + 0.35), Offset(hand.dx + 0.1, -2.05), strokeP(wood, 0.055));
    case Prop.crook:
      c.drawLine(Offset(hand.dx + 0.02, hand.dy + 0.35), Offset(hand.dx + 0.08, -1.95), strokeP(wood, 0.05));
      c.drawArc(
        Rect.fromCenter(center: Offset(hand.dx + 0.16, -1.95), width: 0.16, height: 0.16),
        pi,
        pi * 1.2,
        false,
        strokeP(wood, 0.05),
      );
    case Prop.sling:
      final sw = sin(t * 10) * 0.08;
      c.drawLine(hand, Offset(hand.dx + sw, hand.dy + 0.32), strokeP(const Color(0xFF6B4A2E), 0.02));
      oval(c, hand.dx + sw, hand.dy + 0.34, 0.09, 0.06, fillP(const Color(0xFF8A6A4A)));
    case Prop.sword:
      c.drawLine(hand, Offset(hand.dx + 0.18, hand.dy - 0.7), strokeP(const Color(0xFFDCE6EE), 0.06));
      c.drawLine(Offset(hand.dx - 0.07, hand.dy - 0.04), Offset(hand.dx + 0.08, hand.dy + 0.02), strokeP(const Color(0xFFC9A13B), 0.05));
    case Prop.net:
      final r = Rect.fromCenter(center: Offset(front ? -0.3 : 0.0, -1.1), width: 0.42, height: 0.36);
      oval(c, r.center.dx, r.center.dy, r.width, r.height, fillP(alpha(const Color(0xFFCDB487), 0.85)));
      for (var i = 0; i < 5; i++) {
        c.drawLine(
          Offset(r.left + i * 0.09, r.top + 0.02),
          Offset(r.left + i * 0.09 + 0.06, r.bottom - 0.02),
          strokeP(const Color(0xFF8A7350), 0.012),
        );
        c.drawLine(
          Offset(r.left + 0.02, r.top + i * 0.08),
          Offset(r.right - 0.02, r.top + i * 0.08 + 0.02),
          strokeP(const Color(0xFF8A7350), 0.012),
        );
      }
      oval(c, r.right - 0.04, r.top + 0.05, 0.07, 0.07, fillP(const Color(0xFFE05A47)));
    case Prop.keys:
      for (var i = 0; i < 2; i++) {
        final o = Offset(hand.dx + i * 0.06 - 0.03, hand.dy + 0.06);
        c.drawLine(o, o + Offset(0, 0.22), strokeP(const Color(0xFFE6C24A), 0.03));
        c.drawCircle(o, 0.04, strokeP(const Color(0xFFE6C24A), 0.025));
        c.drawLine(o + const Offset(0, 0.2), o + const Offset(0.05, 0.2), strokeP(const Color(0xFFE6C24A), 0.025));
      }
    case Prop.scroll:
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: hand + const Offset(0, -0.04), width: 0.1, height: 0.3),
          const Radius.circular(0.03),
        ),
        fillP(const Color(0xFFF1E2BE)),
      );
      c.drawLine(hand + const Offset(-0.07, -0.19), hand + const Offset(0.07, -0.19), strokeP(wood, 0.035));
      c.drawLine(hand + const Offset(-0.07, 0.11), hand + const Offset(0.07, 0.11), strokeP(wood, 0.035));
    case Prop.trumpet:
      final h = Path()
        ..moveTo(hand.dx, hand.dy)
        ..quadraticBezierTo(hand.dx + 0.3, hand.dy - 0.1, hand.dx + 0.28, hand.dy - 0.45);
      c.drawPath(h, strokeP(const Color(0xFFD9BE8C), 0.07));
      oval(c, hand.dx + 0.28, hand.dy - 0.47, 0.12, 0.07, fillP(const Color(0xFFBFA270)));
    case Prop.torch:
      c.drawLine(Offset(hand.dx, hand.dy + 0.1), Offset(hand.dx + 0.04, hand.dy - 0.4), strokeP(wood, 0.05));
      final f = sin(t * 18) * 0.03;
      final fl = Path()
        ..moveTo(hand.dx - 0.07, hand.dy - 0.4)
        ..quadraticBezierTo(hand.dx + f, hand.dy - 0.8, hand.dx + 0.06 + f, hand.dy - 0.68)
        ..quadraticBezierTo(hand.dx + 0.16, hand.dy - 0.5, hand.dx + 0.12, hand.dy - 0.4)
        ..close();
      c.drawPath(fl, fillP(const Color(0xFFFF9A3C)));
      oval(c, hand.dx + 0.03, hand.dy - 0.47, 0.08, 0.12, fillP(const Color(0xFFFFE08A)));
    case Prop.sheaf:
      final base = Offset(front ? -0.2 : 0.18, -1.0);
      for (var i = -3; i <= 3; i++) {
        c.drawLine(base, base + Offset(i * 0.05, -0.55), strokeP(const Color(0xFFE2B84F), 0.025));
        oval(c, base.dx + i * 0.05, base.dy - 0.58, 0.05, 0.1, fillP(const Color(0xFFEFC75E)));
      }
      c.drawLine(base + const Offset(-0.06, -0.2), base + const Offset(0.06, -0.2), strokeP(const Color(0xFFB0872E), 0.03));
    case Prop.lyre:
      final r = Rect.fromCenter(center: hand + const Offset(0.02, -0.15), width: 0.24, height: 0.3);
      c.drawArc(r, 0, pi, false, strokeP(const Color(0xFFC9A13B), 0.035));
      for (var i = 0; i < 4; i++) {
        c.drawLine(
          Offset(r.left + 0.05 + i * 0.045, r.center.dy),
          Offset(r.left + 0.05 + i * 0.045, r.bottom - 0.02),
          strokeP(const Color(0xFFF1E2BE), 0.008),
        );
      }
    case Prop.basket:
      drawItem(c, QuestItem.basket, at: hand + const Offset(0.05, 0.12), size: 0.55);
    case Prop.bag:
      oval(c, hand.dx, hand.dy + 0.1, 0.16, 0.18, fillP(const Color(0xFF8A6A3A)));
      c.drawLine(hand + const Offset(-0.04, 0.02), hand + const Offset(0.04, 0.02), strokeP(const Color(0xFFE6C24A), 0.03));
    case Prop.dove:
      final d = Offset(front ? 0.26 : -0.26, -1.42);
      final w = sin(t * 6) * 0.05;
      oval(c, d.dx, d.dy, 0.18, 0.1, fillP(const Color(0xFFFFFFFF)));
      oval(c, d.dx + (front ? 0.08 : -0.08), d.dy - 0.04, 0.08, 0.08, fillP(const Color(0xFFFFFFFF)));
      c.drawPath(
        Path()
          ..moveTo(d.dx - 0.04, d.dy)
          ..lineTo(d.dx - 0.02, d.dy - 0.14 - w)
          ..lineTo(d.dx + 0.06, d.dy - 0.02)
          ..close(),
        fillP(const Color(0xFFEDEDED)),
      );
    case Prop.square:
      c.drawLine(hand, hand + const Offset(0, -0.32), strokeP(const Color(0xFFB0B7BF), 0.04));
      c.drawLine(hand, hand + const Offset(0.2, 0), strokeP(const Color(0xFFB0B7BF), 0.04));
    case Prop.none:
  }
}

// Animals.

void drawCamel(Canvas c, {required bool front, double phase = 0, bool back = false}) {
  const fur = Color(0xFFC99A5B);
  final legs = dark(fur, 0.15);
  for (var i = 0; i < 4; i++) {
    final x = -0.36 + i * 0.24;
    final lift = back ? max(0.0, sin(phase + i * 1.6)) * 0.15 : 0.0;
    c.drawLine(Offset(x, -0.95), Offset(x, -lift), strokeP(legs, 0.1));
  }
  oval(c, 0, -1.2, 1.0, 0.62, fillP(fur));
  oval(c, 0, -1.55, 0.5, 0.42, fillP(light(fur, 0.05)));
  if (back) {
    c.drawLine(const Offset(0, -1.0), Offset(sin(phase) * 0.06, -0.7), strokeP(dark(fur, 0.3), 0.05));
    // Saddle blanket.
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(-0.42, -1.6, 0.42, -1.3), const Radius.circular(0.08)),
      fillP(const Color(0xFFB8322D)),
    );
    for (var i = 0; i < 6; i++) {
      oval(c, -0.36 + i * 0.144, -1.28, 0.06, 0.08, fillP(const Color(0xFFF2C94C)));
    }
    return;
  }
  // Neck and head toward the camera.
  c.drawLine(const Offset(0, -1.2), const Offset(0, -1.95), strokeP(fur, 0.24));
  oval(c, 0, -2.0, 0.3, 0.36, fillP(fur));
  oval(c, 0, -1.86, 0.2, 0.16, fillP(light(fur, 0.15)));
  oval(c, -0.07, -2.06, 0.05, 0.05, fillP(const Color(0xFF2A1A10)));
  oval(c, 0.07, -2.06, 0.05, 0.05, fillP(const Color(0xFF2A1A10)));
  oval(c, -0.16, -2.17, 0.08, 0.05, fillP(dark(fur, 0.1)));
  oval(c, 0.16, -2.17, 0.08, 0.05, fillP(dark(fur, 0.1)));
  if (front) {
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(-0.42, -1.45, 0.42, -1.2), const Radius.circular(0.06)),
      fillP(const Color(0xFFB8322D)),
    );
  }
}

void drawLion(Canvas c, {required bool front, double phase = 0}) {
  const fur = Color(0xFFD9A441);
  const mane = Color(0xFFA8642A);
  if (front) {
    for (var i = 0; i < 2; i++) {
      final x = i == 0 ? -0.22 : 0.22;
      c.drawLine(Offset(x, -0.6), Offset(x, 0), strokeP(dark(fur, 0.1), 0.14));
    }
    oval(c, 0, -0.75, 0.75, 0.6, fillP(fur));
    for (var i = 0; i < 14; i++) {
      final a = i * pi * 2 / 14;
      oval(c, cos(a) * 0.32, -1.15 + sin(a) * 0.32, 0.26, 0.26, fillP(i.isEven ? mane : dark(mane, 0.15)));
    }
    oval(c, 0, -1.15, 0.5, 0.52, fillP(fur));
    oval(c, -0.1, -1.22, 0.06, 0.06, fillP(const Color(0xFF2A1A10)));
    oval(c, 0.1, -1.22, 0.06, 0.06, fillP(const Color(0xFF2A1A10)));
    oval(c, 0, -1.05, 0.18, 0.13, fillP(light(fur, 0.3)));
    oval(c, 0, -1.1, 0.08, 0.05, fillP(const Color(0xFF5A3A22)));
    c.drawArc(
      Rect.fromCenter(center: const Offset(0, -1.0), width: 0.14, height: 0.08),
      0.2,
      pi - 0.4,
      false,
      strokeP(const Color(0xFF5A3A22), 0.02),
    );
    return;
  }
  for (var i = 0; i < 4; i++) {
    final x = -0.2 + (i % 2) * 0.4;
    final lift = max(0.0, sin(phase + i * 1.7)) * 0.15;
    c.drawLine(Offset(x, -0.45), Offset(x, -lift), strokeP(dark(fur, 0.1), 0.12));
  }
  oval(c, 0, -0.6, 0.62, 0.5, fillP(fur));
  c.drawLine(const Offset(0, -0.5), Offset(sin(phase * 0.5) * 0.2, -0.2), strokeP(fur, 0.05));
  oval(c, sin(phase * 0.5) * 0.2, -0.2, 0.08, 0.1, fillP(mane));
  oval(c, 0, -0.95, 0.62, 0.5, fillP(mane));
}

void drawSheep(Canvas c, {double phase = 0, double size = 1}) {
  c.save();
  c.scale(size);
  for (var i = 0; i < 2; i++) {
    final x = i == 0 ? -0.15 : 0.15;
    c.drawLine(Offset(x, -0.3), Offset(x, 0), strokeP(const Color(0xFF3A2A20), 0.08));
  }
  for (final o in const [Offset(-0.18, -0.5), Offset(0.18, -0.5), Offset(0, -0.62), Offset(0, -0.42)]) {
    oval(c, o.dx, o.dy, 0.42, 0.36, fillP(const Color(0xFFF7F3EA)));
  }
  oval(c, 0, -0.5, 0.22, 0.26, fillP(const Color(0xFF3A2A20)));
  oval(c, -0.15, -0.56, 0.12, 0.06, fillP(const Color(0xFF3A2A20)));
  oval(c, 0.15, -0.56, 0.12, 0.06, fillP(const Color(0xFF3A2A20)));
  oval(c, -0.05, -0.53, 0.04, 0.04, fillP(const Color(0xFFFFFFFF)));
  oval(c, 0.05, -0.53, 0.04, 0.04, fillP(const Color(0xFFFFFFFF)));
  oval(c, 0, -0.68, 0.18, 0.1, fillP(const Color(0xFFFFFFFF)));
  c.restore();
}

/// Animals of the ark running ahead, seen from behind.
void drawRunningAnimal(Canvas c, int kind, double phase) {
  switch (kind % 4) {
    case 0: // elephant
      const g = Color(0xFF9AA0A6);
      for (var i = 0; i < 4; i++) {
        final x = -0.3 + (i % 2) * 0.6;
        c.drawLine(Offset(x, -0.6), Offset(x, -max(0.0, sin(phase + i)) * 0.12), strokeP(dark(g, 0.1), 0.2));
      }
      oval(c, 0, -0.95, 1.0, 0.85, fillP(g));
      oval(c, -0.55, -1.15, 0.4, 0.55, fillP(dark(g, 0.08)));
      oval(c, 0.55, -1.15, 0.4, 0.55, fillP(dark(g, 0.08)));
      c.drawLine(const Offset(0, -0.7), Offset(sin(phase) * 0.1, -0.45), strokeP(dark(g, 0.2), 0.04));
    case 1: // giraffe
      const y = Color(0xFFE8B04A);
      for (var i = 0; i < 4; i++) {
        final x = -0.18 + (i % 2) * 0.36;
        c.drawLine(Offset(x, -0.9), Offset(x, -max(0.0, sin(phase + i)) * 0.15), strokeP(y, 0.08));
      }
      oval(c, 0, -1.05, 0.55, 0.45, fillP(y));
      c.drawLine(const Offset(0, -1.1), const Offset(0.05, -2.2), strokeP(y, 0.16));
      oval(c, 0.05, -2.25, 0.22, 0.2, fillP(y));
      for (final o in const [Offset(-0.12, -1.05), Offset(0.12, -1.1), Offset(0.02, -1.5), Offset(0.03, -1.85)]) {
        oval(c, o.dx, o.dy, 0.1, 0.08, fillP(const Color(0xFFA8642A)));
      }
    case 2: // ox
      const b = Color(0xFF7A5030);
      for (var i = 0; i < 4; i++) {
        final x = -0.25 + (i % 2) * 0.5;
        c.drawLine(Offset(x, -0.5), Offset(x, -max(0.0, sin(phase + i * 1.4)) * 0.14), strokeP(dark(b, 0.1), 0.13));
      }
      oval(c, 0, -0.75, 0.78, 0.62, fillP(b));
      oval(c, 0, -1.08, 0.36, 0.28, fillP(dark(b, 0.1)));
      c.drawArc(
        Rect.fromCenter(center: const Offset(0, -1.2), width: 0.7, height: 0.3),
        pi,
        pi,
        false,
        strokeP(const Color(0xFFF1E6D0), 0.06),
      );
    default:
      drawLion(c, front: false, phase: phase);
  }
}

void drawRaven(Canvas c, double t) {
  final w = sin(t * 14) * 0.18;
  final p = Path()
    ..moveTo(-0.4, -w)
    ..quadraticBezierTo(-0.15, -0.1, 0, 0)
    ..quadraticBezierTo(0.15, -0.1, 0.4, -w)
    ..quadraticBezierTo(0.15, 0.02, 0, 0.08)
    ..quadraticBezierTo(-0.15, 0.02, -0.4, -w)
    ..close();
  c.drawPath(p, fillP(const Color(0xFF1E1E26)));
  oval(c, 0, 0.12, 0.08, 0.06, fillP(const Color(0xFFF1E2BE)));
}

// Things on the road.

void drawObstacle(Canvas c, String sprite, double t, {double phase = 0}) {
  switch (sprite) {
    case 'rock':
      oval(c, 0, -0.38, 1.05, 0.8, fillP(const Color(0xFF8D877E)));
      oval(c, -0.12, -0.5, 0.6, 0.4, fillP(const Color(0xFFA9A398)));
      oval(c, 0.25, -0.2, 0.4, 0.2, fillP(const Color(0xFF6F6A62)));
    case 'rubble':
      for (final r in const [
        Rect.fromLTRB(-0.6, -0.4, -0.1, 0),
        Rect.fromLTRB(-0.05, -0.5, 0.55, 0),
        Rect.fromLTRB(-0.35, -0.75, 0.2, -0.38),
      ]) {
        c.drawRect(r, fillP(const Color(0xFFB59A72)));
        c.drawRect(r, strokeP(const Color(0xFF7E6A4E), 0.03));
      }
    case 'log':
      c.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTRB(-0.65, -0.55, 0.65, 0), const Radius.circular(0.25)),
        fillP(const Color(0xFF8A5A2E)),
      );
      for (var i = 0; i < 4; i++) {
        c.drawLine(Offset(-0.5 + i * 0.3, -0.45), Offset(-0.35 + i * 0.3, -0.1), strokeP(const Color(0xFF6B4423), 0.03));
      }
      oval(c, 0.55, -0.28, 0.3, 0.52, fillP(const Color(0xFFC9955A)));
      c.drawCircle(const Offset(0.55, -0.28), 0.1, strokeP(const Color(0xFF8A5A2E), 0.02));
    case 'thorns':
      final g = Path();
      for (var i = 0; i < 12; i++) {
        final a = pi + i * pi / 11;
        g.moveTo(0, -0.1);
        g.lineTo(cos(a - 0.12) * 0.5, -0.1 + sin(a - 0.12) * 0.5);
        g.lineTo(cos(a) * 0.68, -0.1 + sin(a) * 0.68);
        g.lineTo(cos(a + 0.12) * 0.5, -0.1 + sin(a + 0.12) * 0.5);
      }
      c.drawPath(g, fillP(const Color(0xFF3F6B30)));
      oval(c, 0, -0.25, 1.0, 0.5, fillP(const Color(0xFF4F7A3A)));
      for (final o in const [Offset(-0.25, -0.3), Offset(0.2, -0.38), Offset(0.05, -0.18)]) {
        oval(c, o.dx, o.dy, 0.08, 0.08, fillP(const Color(0xFFC93B3B)));
      }
    case 'serpent':
      const g = Color(0xFF6B8E3A);
      oval(c, 0, -0.12, 0.9, 0.24, fillP(dark(g, 0.15)));
      oval(c, 0, -0.26, 0.7, 0.22, fillP(g));
      oval(c, 0, -0.38, 0.5, 0.18, fillP(light(g, 0.1)));
      final sway = sin(t * 4) * 0.1;
      c.drawLine(const Offset(0, -0.4), Offset(sway, -0.85), strokeP(g, 0.14));
      oval(c, sway, -0.9, 0.24, 0.17, fillP(g));
      oval(c, sway - 0.05, -0.93, 0.04, 0.04, fillP(const Color(0xFFF2C94C)));
      oval(c, sway + 0.05, -0.93, 0.04, 0.04, fillP(const Color(0xFFF2C94C)));
      if ((t * 3).floor().isEven) {
        c.drawLine(Offset(sway, -0.82), Offset(sway, -0.7), strokeP(const Color(0xFFC93B3B), 0.02));
      }
    case 'jars':
      for (var i = 0; i < 3; i++) {
        final x = -0.4 + i * 0.4;
        final col = i == 1 ? const Color(0xFFB8653A) : const Color(0xFFC8743E);
        oval(c, x, -0.32, 0.34, 0.5, fillP(col));
        c.drawRect(Rect.fromLTRB(x - 0.07, -0.68, x + 0.07, -0.52), fillP(dark(col, 0.1)));
        oval(c, x, -0.68, 0.18, 0.06, fillP(dark(col, 0.3)));
        c.drawLine(Offset(x - 0.15, -0.38), Offset(x + 0.15, -0.38), strokeP(dark(col, 0.25), 0.02));
      }
    case 'coral':
      for (var i = -2; i <= 2; i++) {
        final col = i.isEven ? const Color(0xFFF08A7A) : const Color(0xFFF2A65A);
        c.drawLine(Offset(i * 0.12, 0), Offset(i * 0.22, -0.7 + i.abs() * 0.1), strokeP(col, 0.09));
        oval(c, i * 0.22, -0.72 + i.abs() * 0.1, 0.14, 0.14, fillP(col));
      }
    case 'shells':
      oval(c, 0, -0.3, 0.9, 0.6, fillP(const Color(0xFF8D877E)));
      for (var i = 0; i < 5; i++) {
        c.drawLine(
          Offset(-0.3 + i * 0.15, -0.5),
          Offset(-0.35 + i * 0.15 + sin(t * 3 + i) * 0.08, -1.0),
          strokeP(const Color(0xFF3F8F5A), 0.05),
        );
      }
      oval(c, 0.25, -0.12, 0.2, 0.14, fillP(const Color(0xFFF5D7C4)));
    case 'sheep':
      drawSheep(c, size: 1.4);
    case 'nets':
      oval(c, 0, -0.3, 1.1, 0.6, fillP(const Color(0xFFCDB487)));
      for (var i = 0; i < 7; i++) {
        c.drawLine(Offset(-0.5 + i * 0.16, -0.55), Offset(-0.45 + i * 0.16, -0.05), strokeP(const Color(0xFF8A7350), 0.02));
      }
      for (final o in const [Offset(-0.3, -0.5), Offset(0.35, -0.4)]) {
        oval(c, o.dx, o.dy, 0.12, 0.12, fillP(const Color(0xFFE05A47)));
      }
    // High: slide under. The bar sits around 1.1 to 1.7.
    case 'branch':
      _posts(c, const Color(0xFF6B4423));
      c.drawLine(const Offset(-0.75, -1.35), const Offset(0.75, -1.4), strokeP(const Color(0xFF7A5230), 0.18));
      for (var i = 0; i < 6; i++) {
        oval(c, -0.6 + i * 0.24, -1.5 + (i % 2) * 0.1, 0.3, 0.2, fillP(i.isEven ? const Color(0xFF4F9A3A) : const Color(0xFF3F7F2E)));
      }
    case 'tentline':
      _posts(c, const Color(0xFF6B4423));
      c.drawLine(const Offset(-0.7, -1.7), const Offset(0.7, -1.7), strokeP(const Color(0xFF5A4A3A), 0.03));
      final cl = Path()
        ..moveTo(-0.6, -1.7)
        ..lineTo(0.6, -1.7)
        ..quadraticBezierTo(0.62, -1.3, 0.5 + sin(t * 3) * 0.04, -1.15)
        ..lineTo(-0.5 + sin(t * 3) * 0.04, -1.15)
        ..quadraticBezierTo(-0.62, -1.3, -0.6, -1.7)
        ..close();
      c.drawPath(cl, fillP(const Color(0xFF3A2E2A)));
      for (var i = 0; i < 4; i++) {
        c.drawLine(Offset(-0.5 + i * 0.33, -1.68), Offset(-0.5 + i * 0.33, -1.17), strokeP(const Color(0xFFD9C08A), 0.04));
      }
    case 'wave':
      final w = Path()
        ..moveTo(-0.8, -1.15)
        ..quadraticBezierTo(-0.4, -1.9 + sin(t * 4) * 0.05, 0.2, -1.75)
        ..quadraticBezierTo(0.7, -1.65, 0.8, -1.3)
        ..quadraticBezierTo(0.5, -1.45, 0.4, -1.2)
        ..close();
      c.drawPath(w, fillP(alpha(const Color(0xFF3D8FD1), 0.9)));
      c.drawPath(w, strokeP(const Color(0xFFE6F7FF), 0.05));
      for (var i = 0; i < 4; i++) {
        c.drawLine(Offset(-0.7 + i * 0.45, -1.15), Offset(-0.7 + i * 0.45, 0), strokeP(alpha(const Color(0xFF8FD3FF), 0.5), 0.05));
      }
    case 'banner':
      _posts(c, const Color(0xFF6B4423));
      c.drawRect(const Rect.fromLTRB(-0.68, -1.75, 0.68, -1.15), fillP(const Color(0xFFB8322D)));
      c.drawRect(const Rect.fromLTRB(-0.68, -1.75, 0.68, -1.15), strokeP(const Color(0xFFF2C94C), 0.05));
      c.drawCircle(const Offset(0, -1.45), 0.15, strokeP(const Color(0xFFF2C94C), 0.04));
    case 'arch':
      for (final x in const [-0.72, 0.58]) {
        c.drawRect(Rect.fromLTWH(x, -1.2, 0.14, 1.2), fillP(const Color(0xFFD8C8A8)));
        c.drawRect(Rect.fromLTWH(x, -1.2, 0.14, 1.2), strokeP(const Color(0xFF9C8A6A), 0.02));
      }
      final a = Path()
        ..moveTo(-0.8, -1.9)
        ..lineTo(0.8, -1.9)
        ..lineTo(0.8, -1.2)
        ..lineTo(0.58, -1.2)
        ..quadraticBezierTo(0, -1.65, -0.58, -1.2)
        ..lineTo(-0.8, -1.2)
        ..close();
      c.drawPath(a, fillP(const Color(0xFFE6D8BA)));
      c.drawPath(a, strokeP(const Color(0xFF9C8A6A), 0.03));
    case 'netline':
      _posts(c, const Color(0xFF6B4423));
      final r = const Rect.fromLTRB(-0.7, -1.75, 0.7, -1.15);
      c.drawRect(r, fillP(alpha(const Color(0xFFCDB487), 0.35)));
      for (var i = 0; i <= 8; i++) {
        c.drawLine(
          Offset(r.left + i * r.width / 8, r.top),
          Offset(r.left + i * r.width / 8, r.bottom),
          strokeP(const Color(0xFF8A7350), 0.02),
        );
      }
      for (var i = 0; i <= 4; i++) {
        c.drawLine(
          Offset(r.left, r.top + i * r.height / 4),
          Offset(r.right, r.top + i * r.height / 4),
          strokeP(const Color(0xFF8A7350), 0.02),
        );
      }
      for (var i = 0; i < 4; i++) {
        oval(c, r.left + 0.15 + i * 0.37, r.bottom, 0.1, 0.1, fillP(const Color(0xFFE05A47)));
      }
    // Walls: go round.
    case 'wall' || 'rockwall':
      final stone = sprite == 'wall' ? const Color(0xFFC9A77A) : const Color(0xFF9A9286);
      const r = Rect.fromLTRB(-0.7, -2.0, 0.7, 0);
      c.drawRect(r, fillP(stone));
      for (var row = 0; row < 5; row++) {
        final y = -row * 0.4;
        c.drawLine(Offset(r.left, y), Offset(r.right, y), strokeP(dark(stone, 0.3), 0.03));
        for (var k = 0; k < 4; k++) {
          final x = r.left + (row.isEven ? 0.2 : 0.0) + k * 0.4;
          if (x > r.left && x < r.right) c.drawLine(Offset(x, y), Offset(x, y - 0.4), strokeP(dark(stone, 0.3), 0.03));
        }
      }
      if (sprite == 'wall') {
        for (var k = 0; k < 4; k++) {
          c.drawRect(Rect.fromLTWH(r.left + k * 0.4, -2.25, 0.22, 0.25), fillP(stone));
        }
      }
      c.drawRect(Rect.fromLTRB(r.left, -0.12, r.right, 0), fillP(dark(stone, 0.3)));
    case 'cart':
      oval(c, -0.58, -0.38, 0.18, 0.76, fillP(const Color(0xFF5A3A22)));
      oval(c, 0.58, -0.38, 0.18, 0.76, fillP(const Color(0xFF5A3A22)));
      c.drawRect(const Rect.fromLTRB(-0.55, -1.05, 0.55, -0.45), fillP(const Color(0xFF9A6A3A)));
      for (var i = 0; i < 4; i++) {
        c.drawLine(Offset(-0.55, -0.6 - i * 0.14), Offset(0.55, -0.6 - i * 0.14), strokeP(const Color(0xFF6B4423), 0.025));
      }
      oval(c, 0, -1.2, 1.1, 0.6, fillP(const Color(0xFFE2C26A)));
      for (var i = 0; i < 7; i++) {
        c.drawLine(Offset(-0.45 + i * 0.15, -1.1), Offset(-0.4 + i * 0.15, -1.42), strokeP(const Color(0xFFC9A24A), 0.02));
      }
    case 'stall':
      c.drawLine(const Offset(-0.65, 0), const Offset(-0.65, -1.9), strokeP(const Color(0xFF6B4423), 0.07));
      c.drawLine(const Offset(0.65, 0), const Offset(0.65, -1.9), strokeP(const Color(0xFF6B4423), 0.07));
      c.drawRect(const Rect.fromLTRB(-0.7, -0.95, 0.7, -0.4), fillP(const Color(0xFF9A6A3A)));
      for (var i = 0; i < 6; i++) {
        oval(
          c,
          -0.5 + i * 0.2,
          -1.02,
          0.16,
          0.16,
          fillP([const Color(0xFFE05A47), const Color(0xFFF2C14E), const Color(0xFF7A3B8F)][i % 3]),
        );
      }
      for (var i = 0; i < 6; i++) {
        c.drawPath(
          Path()
            ..moveTo(-0.75 + i * 0.25, -1.9)
            ..lineTo(-0.5 + i * 0.25, -1.9)
            ..lineTo(-0.5 + i * 0.25, -1.6)
            ..quadraticBezierTo(-0.625 + i * 0.25, -1.5, -0.75 + i * 0.25, -1.6)
            ..close(),
          fillP(i.isEven ? const Color(0xFFF4EFE6) : const Color(0xFF2F7D9E)),
        );
      }
    case 'tent':
      final p = Path()
        ..moveTo(-0.75, 0)
        ..lineTo(-0.6, -1.3)
        ..quadraticBezierTo(0, -1.55, 0.6, -1.3)
        ..lineTo(0.75, 0)
        ..close();
      c.drawPath(p, fillP(const Color(0xFF3A2E2A)));
      c.drawPath(
        Path()
          ..moveTo(-0.25, 0)
          ..lineTo(0, -0.85)
          ..lineTo(0.25, 0)
          ..close(),
        fillP(const Color(0xFF1E1714)),
      );
      for (var i = 0; i < 4; i++) {
        c.drawLine(
          Offset(-0.6 + i * 0.4, -1.3 + (i == 1 || i == 2 ? -0.2 : 0)),
          Offset(-0.62 + i * 0.4, -0.2),
          strokeP(const Color(0xFFD9C08A), 0.03),
        );
      }
    case 'camel':
      drawCamel(c, front: true);
    case 'lion':
      drawLion(c, front: true);
    case 'boat':
      final h = Path()
        ..moveTo(-0.75, -0.75)
        ..quadraticBezierTo(0, -0.55, 0.75, -0.75)
        ..quadraticBezierTo(0.6, 0, 0, 0)
        ..quadraticBezierTo(-0.6, 0, -0.75, -0.75)
        ..close();
      c.drawPath(h, fillP(const Color(0xFF7A5230)));
      c.drawLine(const Offset(-0.7, -0.62), const Offset(0.7, -0.62), strokeP(const Color(0xFFC9955A), 0.04));
      c.drawLine(const Offset(0, -0.6), const Offset(0, -2.1), strokeP(const Color(0xFF5A3A22), 0.06));
      c.drawPath(
        Path()
          ..moveTo(0.04, -2.05)
          ..lineTo(0.55, -1.0)
          ..lineTo(0.04, -0.95)
          ..close(),
        fillP(const Color(0xFFF1E6D0)),
      );
    case 'chariot':
      final bob = sin(t * 16) * 0.04;
      for (final x in const [-0.62, 0.62]) {
        oval(c, x, -0.42, 0.14, 0.84, fillP(const Color(0xFF5A3A22)));
      }
      c.drawRect(const Rect.fromLTRB(-0.55, -1.25, 0.55, -0.5), fillP(const Color(0xFFB08A3E)));
      c.drawRect(const Rect.fromLTRB(-0.55, -1.25, 0.55, -1.15), fillP(const Color(0xFFE0BE5A)));
      // Driver.
      oval(c, 0, -1.55, 0.3, 0.32, fillP(const Color(0xFF8C5A3A)));
      c.drawRect(const Rect.fromLTRB(-0.2, -1.4, 0.2, -1.2), fillP(const Color(0xFF6E3B2E)));
      oval(c, 0, -1.7, 0.36, 0.14, fillP(const Color(0xFFB0B7BF)));
      // Two horses in front.
      for (final x in const [-0.32, 0.32]) {
        c.save();
        c.translate(x, 0.05 + bob);
        c.drawLine(const Offset(-0.08, -0.6), const Offset(-0.08, 0), strokeP(const Color(0xFF5A3420), 0.08));
        c.drawLine(const Offset(0.08, -0.6), const Offset(0.08, 0), strokeP(const Color(0xFF5A3420), 0.08));
        oval(c, 0, -0.75, 0.34, 0.45, fillP(const Color(0xFF6E4028)));
        c.drawLine(const Offset(0, -0.85), const Offset(0, -1.2), strokeP(const Color(0xFF6E4028), 0.16));
        oval(c, 0, -1.25, 0.2, 0.32, fillP(const Color(0xFF7A4A30)));
        oval(c, 0, -1.48, 0.1, 0.12, fillP(const Color(0xFF2A1A10)));
        oval(c, -0.05, -1.3, 0.035, 0.035, fillP(const Color(0xFF111111)));
        oval(c, 0.05, -1.3, 0.035, 0.035, fillP(const Color(0xFF111111)));
        c.restore();
      }
    case 'spear' || 'spearHigh':
      final y = sprite == 'spear' ? -0.95 : -1.45;
      for (var i = 0; i < 3; i++) {
        c.drawLine(Offset(-0.5 + i * 0.4, y - 0.2 + i * 0.12), Offset(-0.5 + i * 0.4, y - 0.6 + i * 0.12),
            strokeP(alpha(const Color(0xFFFFFFFF), 0.5), 0.03));
      }
      c.drawLine(Offset(-0.85, y + 0.08), Offset(0.7, y - 0.08), strokeP(const Color(0xFF6B4423), 0.09));
      c.drawPath(
          Path()
            ..moveTo(0.65, y - 0.16)
            ..lineTo(1.05, y - 0.12)
            ..lineTo(0.65, y + 0.02)
            ..close(),
          fillP(const Color(0xFFB0B7BF)));
      c.drawLine(Offset(-0.85, y + 0.08), Offset(-0.7, y + 0.07), strokeP(const Color(0xFFC9A13B), 0.12));
    default:
      oval(c, 0, -0.4, 1.0, 0.8, fillP(const Color(0xFF8D877E)));
  }
}

/// The giant of Gath, facing you. fall goes 0..1 as he topples backwards.
void drawGoliath(Canvas c, double t, {bool throwing = false, double fall = 0}) {
  const bronze = Color(0xFFB0803A);
  c.save();
  if (fall > 0) {
    c.translate(0, -0.1 * fall);
    c.scale(1 + fall * 0.15, max(0.08, cos(fall * pi / 2)));
  }
  final look = const Look(
    robe: Color(0xFF7A3B2E),
    sash: bronze,
    hair: Color(0xFF1F140D),
    skin: Color(0xFFA86F48),
  );
  drawFigure(c, look, front: true, t: t);
  // Scale armour.
  for (var row = 0; row < 4; row++) {
    for (var k = 0; k < 5; k++) {
      final x = -0.22 + k * 0.11 + (row.isOdd ? 0.055 : 0);
      if (x > 0.24) continue;
      c.drawArc(Rect.fromCenter(center: Offset(x, -1.28 + row * 0.1), width: 0.11, height: 0.1), 0, pi, false,
          strokeP(dark(bronze, 0.1), 0.025));
    }
  }
  // Bronze helmet with a crest.
  c.drawArc(Rect.fromCenter(center: const Offset(0, -1.6), width: 0.46, height: 0.4), pi, pi, true, fillP(bronze));
  c.drawRect(const Rect.fromLTRB(-0.25, -1.61, 0.25, -1.56), fillP(dark(bronze, 0.2)));
  c.drawRect(const Rect.fromLTRB(-0.025, -1.6, 0.025, -1.42), fillP(dark(bronze, 0.15)));
  for (var i = 0; i < 7; i++) {
    oval(c, -0.15 + i * 0.05, -1.86 - sin(i / 6 * pi) * 0.06, 0.07, 0.12, fillP(const Color(0xFFB8322D)));
  }
  // Angry brows.
  c.drawLine(const Offset(-0.11, -1.58), const Offset(-0.03, -1.55), strokeP(const Color(0xFF1F140D), 0.03));
  c.drawLine(const Offset(0.11, -1.58), const Offset(0.03, -1.55), strokeP(const Color(0xFF1F140D), 0.03));
  // Shield and spear.
  oval(c, -0.42, -0.95, 0.42, 0.62, fillP(bronze));
  oval(c, -0.42, -0.95, 0.42, 0.62, strokeP(dark(bronze, 0.3), 0.03));
  oval(c, -0.42, -0.95, 0.1, 0.12, fillP(light(bronze, 0.3)));
  final arm = throwing ? const Offset(0.42, -1.75) : const Offset(0.36, -0.88);
  c.drawLine(const Offset(0.22, -1.27), arm, strokeP(const Color(0xFF7A3B2E), 0.13));
  c.drawLine(arm + const Offset(0, 0.8), arm + const Offset(0.05, -1.1), strokeP(const Color(0xFF5A3A22), 0.07));
  c.drawPath(
      Path()
        ..moveTo(arm.dx - 0.04, arm.dy - 1.05)
        ..lineTo(arm.dx + 0.05, arm.dy - 1.35)
        ..lineTo(arm.dx + 0.14, arm.dy - 1.05)
        ..close(),
      fillP(const Color(0xFFB0B7BF)));
  c.restore();
  if (fall > 0.6) {
    for (var i = 0; i < 6; i++) {
      oval(c, -0.8 + i * 0.32, -0.15, 0.5, 0.3, fillP(alpha(const Color(0xFFD9C4A0), (1 - fall) * 2.5 * 0.6)));
    }
  }
}

/// One of Pharaoh's chariots, seen from behind as it chases you.
void drawArmyChariot(Canvas c, double t, double phase) {
  const horse = Color(0xFF5A3420);
  // Horses ahead of the chariot (further away, so higher and smaller).
  for (final x in const [-0.25, 0.25]) {
    c.save();
    c.translate(x, -0.55 + sin(phase + x * 3) * 0.04);
    c.scale(0.7);
    for (var i = 0; i < 2; i++) {
      final lx = i == 0 ? -0.1 : 0.1;
      c.drawLine(Offset(lx, -0.5), Offset(lx, -max(0.0, sin(phase + i * 2)) * 0.2), strokeP(dark(horse, 0.1), 0.08));
    }
    oval(c, 0, -0.75, 0.42, 0.55, fillP(horse));
    oval(c, 0, -1.2, 0.22, 0.4, fillP(dark(horse, 0.1)));
    c.drawLine(const Offset(0, -0.55), Offset(sin(phase) * 0.08, -0.25), strokeP(const Color(0xFF2A1A10), 0.06));
    c.restore();
  }
  // Wheels and body.
  for (final x in const [-0.55, 0.55]) {
    oval(c, x, -0.38, 0.16, 0.76, fillP(const Color(0xFF3A2A1C)));
    c.drawLine(Offset(x, -0.75), Offset(x, 0), strokeP(const Color(0xFFC9A13B), 0.03));
  }
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-0.5, -1.0, 0.5, -0.35), const Radius.circular(0.05)),
      fillP(const Color(0xFFC9A13B)));
  c.drawRect(const Rect.fromLTRB(-0.5, -0.62, 0.5, -0.55), fillP(const Color(0xFF2F4F8A)));
  // Soldier: white kilt, striped headdress, spear raised.
  c.drawRect(const Rect.fromLTRB(-0.2, -1.55, 0.2, -1.0), fillP(const Color(0xFFF1E6D0)));
  oval(c, 0, -1.72, 0.32, 0.32, fillP(const Color(0xFF8C5A3A)));
  final nemes = Path()
    ..moveTo(-0.2, -1.85)
    ..lineTo(0.2, -1.85)
    ..lineTo(0.26, -1.45)
    ..lineTo(-0.26, -1.45)
    ..close();
  c.drawPath(nemes, fillP(const Color(0xFF2F4F8A)));
  for (var i = 0; i < 4; i++) {
    c.drawLine(Offset(-0.22, -1.8 + i * 0.1), Offset(0.22, -1.8 + i * 0.1), strokeP(const Color(0xFFE2B84F), 0.03));
  }
  final sway = sin(t * 6) * 0.05;
  c.drawLine(Offset(0.25, -1.3), Offset(0.4 + sway, -2.4), strokeP(const Color(0xFF6B4423), 0.05));
  c.drawPath(
      Path()
        ..moveTo(0.36 + sway, -2.35)
        ..lineTo(0.42 + sway, -2.6)
        ..lineTo(0.48 + sway, -2.35)
        ..close(),
      fillP(const Color(0xFFB0B7BF)));
  // Dust.
  for (var i = 0; i < 5; i++) {
    final k = (t * 2 + i / 5) % 1;
    oval(c, -0.6 + i * 0.3, -0.1 - k * 0.3, 0.3 + k * 0.5, 0.2 + k * 0.3, fillP(alpha(const Color(0xFFD9C4A0), 0.5 * (1 - k))));
  }
}

void _posts(Canvas c, Color col) {
  c.drawLine(const Offset(-0.7, 0), const Offset(-0.7, -1.8), strokeP(col, 0.07));
  c.drawLine(const Offset(0.7, 0), const Offset(0.7, -1.8), strokeP(col, 0.07));
}

void drawManna(Canvas c, double t) {
  final spin = cos(t * 3).abs() * 0.75 + 0.25;
  oval(c, 0, 0, 0.5, 0.5, fillP(alpha(const Color(0xFFFFE9A8), 0.28)));
  oval(c, 0, 0, 0.32 * spin, 0.32, fillP(const Color(0xFFF7E3A6)));
  oval(c, 0, 0, 0.32 * spin, 0.32, strokeP(const Color(0xFFD9A93B), 0.035));
  oval(c, -0.04 * spin, -0.05, 0.12 * spin, 0.08, fillP(const Color(0xFFFFFFFF)));
}

void drawGift(Canvas c, Gift g, double t, {double size = 1}) {
  final info = gifts[g]!;
  c.save();
  c.scale(size);
  final glow = 0.5 + 0.2 * sin(t * 5);
  oval(c, 0, 0, 1.1, 1.1, fillP(alpha(info.color, 0.25 * glow + 0.1)));
  c.drawCircle(Offset.zero, 0.38, fillP(const Color(0xFF2A1E3A)));
  c.drawCircle(Offset.zero, 0.38, strokeP(info.color, 0.07));
  c.drawCircle(Offset.zero, 0.3, strokeP(alpha(const Color(0xFFFFFFFF), 0.25), 0.02));
  drawGiftIcon(c, g, 0.24);
  c.restore();
}

/// The icon inside a gift badge, drawn in a box of +-r.
void drawGiftIcon(Canvas c, Gift g, double r, {Color? color}) {
  final col = color ?? gifts[g]!.color;
  switch (g) {
    case Gift.hand:
      final p = Path()
        ..moveTo(-0.55 * r, 0.9 * r)
        ..lineTo(-0.6 * r, -0.1 * r)
        ..lineTo(-0.95 * r, -0.4 * r)
        ..lineTo(-0.75 * r, -0.55 * r)
        ..lineTo(-0.45 * r, -0.3 * r)
        ..lineTo(-0.45 * r, -0.95 * r)
        ..lineTo(-0.25 * r, -0.95 * r)
        ..lineTo(-0.2 * r, -0.35 * r)
        ..lineTo(-0.1 * r, -1.05 * r)
        ..lineTo(0.1 * r, -1.05 * r)
        ..lineTo(0.1 * r, -0.35 * r)
        ..lineTo(0.25 * r, -0.95 * r)
        ..lineTo(0.45 * r, -0.92 * r)
        ..lineTo(0.38 * r, -0.3 * r)
        ..lineTo(0.6 * r, -0.7 * r)
        ..lineTo(0.78 * r, -0.6 * r)
        ..lineTo(0.55 * r, 0.1 * r)
        ..lineTo(0.5 * r, 0.9 * r)
        ..close();
      c.drawPath(p, fillP(col));
    case Gift.chariot:
      c.drawCircle(Offset(-0.2 * r, 0.35 * r), 0.5 * r, strokeP(col, 0.16 * r));
      for (var i = 0; i < 4; i++) {
        final a = i * pi / 4;
        c.drawLine(
          Offset(-0.2 * r + cos(a) * 0.5 * r, 0.35 * r + sin(a) * 0.5 * r),
          Offset(-0.2 * r - cos(a) * 0.5 * r, 0.35 * r - sin(a) * 0.5 * r),
          strokeP(col, 0.07 * r),
        );
      }
      final f = Path()
        ..moveTo(0.1 * r, -0.1 * r)
        ..quadraticBezierTo(0.5 * r, -1.1 * r, 1.0 * r, -0.9 * r)
        ..quadraticBezierTo(0.7 * r, -0.5 * r, 0.9 * r, 0.1 * r)
        ..close();
      c.drawPath(f, fillP(const Color(0xFFFFC24A)));
    case Gift.sword:
      c.drawLine(Offset(-0.65 * r, 0.65 * r), Offset(0.75 * r, -0.75 * r), strokeP(col, 0.2 * r));
      c.drawLine(Offset(-0.7 * r, 0.2 * r), Offset(-0.2 * r, 0.7 * r), strokeP(const Color(0xFFF2C94C), 0.16 * r));
      c.drawCircle(Offset(-0.8 * r, 0.8 * r), 0.12 * r, fillP(const Color(0xFFF2C94C)));
    case Gift.wings:
      for (final s in const [-1.0, 1.0]) {
        final w = Path()
          ..moveTo(0, 0.2 * r)
          ..quadraticBezierTo(s * 0.4 * r, -0.9 * r, s * 1.05 * r, -0.6 * r)
          ..quadraticBezierTo(s * 0.8 * r, -0.2 * r, s * 0.95 * r, 0.0)
          ..quadraticBezierTo(s * 0.6 * r, 0.1 * r, s * 0.75 * r, 0.4 * r)
          ..quadraticBezierTo(s * 0.3 * r, 0.5 * r, 0, 0.2 * r)
          ..close();
        c.drawPath(w, fillP(col));
      }
    case Gift.blessing:
      final tp = TextPainter(
        text: TextSpan(
          text: '×2',
          style: TextStyle(color: col, fontSize: r * 1.3, fontWeight: FontWeight.w900, height: 1),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
    case Gift.pillar:
      final p = Path()
        ..moveTo(-0.35 * r, 1.0 * r)
        ..quadraticBezierTo(-0.55 * r, -0.2 * r, 0, -1.05 * r)
        ..quadraticBezierTo(0.55 * r, -0.2 * r, 0.35 * r, 1.0 * r)
        ..close();
      c.drawPath(p, fillP(col));
      c.drawPath(
        Path()
          ..moveTo(-0.15 * r, 1.0 * r)
          ..quadraticBezierTo(-0.25 * r, 0.2 * r, 0, -0.4 * r)
          ..quadraticBezierTo(0.25 * r, 0.2 * r, 0.15 * r, 1.0 * r)
          ..close(),
        fillP(const Color(0xFFFFF1B0)),
      );
  }
}

void drawItem(Canvas c, QuestItem item, {Offset at = Offset.zero, double size = 1, double t = 0}) {
  c.save();
  c.translate(at.dx, at.dy);
  c.scale(size);
  switch (item) {
    case QuestItem.basket:
      final b = Path()
        ..moveTo(-0.35, -0.3)
        ..lineTo(0.35, -0.3)
        ..lineTo(0.25, 0.1)
        ..lineTo(-0.25, 0.1)
        ..close();
      oval(c, -0.1, -0.33, 0.22, 0.16, fillP(const Color(0xFFD9A05A)));
      oval(c, 0.12, -0.35, 0.22, 0.14, fillP(const Color(0xFFE6B86A)));
      c.drawPath(b, fillP(const Color(0xFFB0853E)));
      for (var i = 0; i < 3; i++) {
        c.drawLine(
          Offset(-0.32 + i * 0.02, -0.18 + i * 0.1),
          Offset(0.32 - i * 0.02, -0.18 + i * 0.1),
          strokeP(const Color(0xFF7A5A2A), 0.025),
        );
      }
      c.drawArc(const Rect.fromLTRB(-0.28, -0.6, 0.28, -0.05), pi, pi, false, strokeP(const Color(0xFF7A5A2A), 0.04));
    case QuestItem.lamb:
      drawSheep(c, size: 0.8);
      c.translate(0, -0.25);
    case QuestItem.stone:
      oval(c, 0, -0.1, 0.36, 0.26, fillP(const Color(0xFFB9B4AA)));
      oval(c, -0.05, -0.15, 0.14, 0.08, fillP(const Color(0xFFE2DED6)));
    case QuestItem.jar:
      oval(c, 0, -0.12, 0.34, 0.44, fillP(const Color(0xFF4F8FC0)));
      c.drawRect(const Rect.fromLTRB(-0.07, -0.45, 0.07, -0.3), fillP(const Color(0xFF3F7AA8)));
      oval(c, 0, -0.46, 0.18, 0.06, fillP(const Color(0xFF8FD3FF)));
    case QuestItem.none:
  }
  c.restore();
}

/// Big helper props on the roadside.
void drawCompanion(Canvas c, String kind, double t) {
  switch (kind) {
    case 'camel':
      c.save();
      c.translate(0.9, 0);
      drawCamel(c, front: true);
      c.restore();
    case 'animals':
      for (var i = 0; i < 2; i++) {
        c.save();
        c.translate(0.75 + i * 0.6, 0);
        c.scale(0.55);
        drawRunningAnimal(c, i == 0 ? 1 : 0, 0);
        c.restore();
      }
    case 'ravens':
      for (var i = 0; i < 3; i++) {
        c.save();
        c.translate(-0.6 + i * 0.6 + sin(t * 2 + i) * 0.2, -2.4 - (i % 2) * 0.4 + cos(t * 3 + i) * 0.1);
        c.scale(0.7);
        drawRaven(c, t + i);
        c.restore();
      }
    case 'donkey':
      c.save();
      c.translate(0.85, 0);
      c.scale(0.8);
      const g = Color(0xFF8E8379);
      for (final x in const [-0.2, 0.2]) {
        c.drawLine(Offset(x, -0.6), Offset(x, 0), strokeP(dark(g, 0.1), 0.1));
      }
      oval(c, 0, -0.8, 0.7, 0.55, fillP(g));
      oval(c, 0, -1.25, 0.32, 0.42, fillP(g));
      oval(c, -0.14, -1.55, 0.09, 0.32, fillP(g));
      oval(c, 0.14, -1.55, 0.09, 0.32, fillP(g));
      oval(c, 0, -1.1, 0.2, 0.15, fillP(light(g, 0.3)));
      oval(c, -0.08, -1.3, 0.05, 0.05, fillP(const Color(0xFF111111)));
      oval(c, 0.08, -1.3, 0.05, 0.05, fillP(const Color(0xFF111111)));
      c.restore();
    case 'well':
      c.save();
      c.translate(0.95, 0);
      c.drawRect(const Rect.fromLTRB(-0.45, -0.7, 0.45, 0), fillP(const Color(0xFFB9A27F)));
      for (var i = 0; i < 3; i++) {
        c.drawLine(Offset(-0.45, -0.23 * (i + 1)), Offset(0.45, -0.23 * (i + 1)), strokeP(const Color(0xFF8A7556), 0.025));
      }
      oval(c, 0, -0.7, 0.9, 0.22, fillP(const Color(0xFF8A7556)));
      oval(c, 0, -0.7, 0.7, 0.14, fillP(const Color(0xFF2F6F9E)));
      c.drawLine(const Offset(-0.4, -0.7), const Offset(-0.4, -1.4), strokeP(const Color(0xFF6B4423), 0.05));
      c.drawLine(const Offset(0.4, -0.7), const Offset(0.4, -1.4), strokeP(const Color(0xFF6B4423), 0.05));
      c.drawLine(const Offset(-0.45, -1.4), const Offset(0.45, -1.4), strokeP(const Color(0xFF6B4423), 0.06));
      c.restore();
    case 'tree':
      // Zacchaeus' sycamore: drawn behind, the figure sits in it.
      c.drawLine(const Offset(0, 0), const Offset(0, -2.0), strokeP(const Color(0xFF6B4423), 0.3));
      c.drawLine(const Offset(0, -1.6), const Offset(-0.6, -2.3), strokeP(const Color(0xFF6B4423), 0.12));
      c.drawLine(const Offset(0, -1.7), const Offset(0.6, -2.4), strokeP(const Color(0xFF6B4423), 0.12));
      for (final o in const [Offset(-0.7, -2.6), Offset(0.6, -2.7), Offset(0, -3.0), Offset(-0.3, -2.3), Offset(0.4, -2.3)]) {
        oval(c, o.dx, o.dy, 1.0, 0.7, fillP(const Color(0xFF4F8A3A)));
      }
    case 'basket':
      drawItem(c, QuestItem.basket, at: const Offset(0.65, -0.05), size: 1.1);
      for (var i = 0; i < 2; i++) {
        oval(c, 0.55 + i * 0.25, -0.55 - i * 0.05, 0.3, 0.12, fillP(const Color(0xFF7AA0B8)));
      }
  }
}
