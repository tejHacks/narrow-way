import 'package:flutter/material.dart';

import 'game/data.dart';
import 'game/sprites.dart';

const ink = Color(0xFF1B1430);
const night = Color(0xFF120D22);
const card = Color(0xFF231A3D);
const gold = Color(0xFFF2C94C);
const goldDark = Color(0xFFB8862F);
const cream = Color(0xFFFFF4DC);
const faint = Color(0xFFB9AED6);

TextStyle display(double size, {Color color = cream}) => TextStyle(
  fontSize: size,
  fontWeight: FontWeight.w900,
  color: color,
  letterSpacing: size > 30 ? 2 : 0.3,
  height: 1.05,
  fontFamily: 'Georgia',
);

/// A runner's face in a round frame.
class Portrait extends StatelessWidget {
  final Look look;
  final double size;
  final bool dim;
  final Color? ring;
  final Color bg;
  const Portrait(this.look, {super.key, this.size = 72, this.dim = false, this.ring, this.bg = const Color(0xFF3A2E5E)});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _PortraitPainter(look, dim, ring, bg)),
    );
  }
}

class _PortraitPainter extends CustomPainter {
  final Look look;
  final bool dim;
  final Color? ring;
  final Color bg;
  _PortraitPainter(this.look, this.dim, this.ring, this.bg);

  @override
  void paint(Canvas c, Size s) {
    final r = s.width / 2;
    final ctr = Offset(r, r);
    c.drawCircle(
      ctr,
      r,
      Paint()..shader = RadialGradient(colors: [light(bg, 0.25), bg]).createShader(Rect.fromCircle(center: ctr, radius: r)),
    );
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: ctr, radius: r)));
    c.translate(r, s.height * 1.32);
    c.scale(s.width * 0.62);
    drawFigure(c, look, front: true);
    c.restore();
    if (dim) c.drawCircle(ctr, r, fillP(const Color(0xAA120D22)));
    if (ring != null) c.drawCircle(ctr, r - 1.5, strokeP(ring!, 3));
  }

  @override
  bool shouldRepaint(covariant _PortraitPainter o) => o.look != look || o.dim != dim || o.ring != ring;
}

/// A small manna wafer, for counts.
class MannaIcon extends StatelessWidget {
  final double size;
  const MannaIcon({super.key, this.size = 18});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _MannaPainter()),
  );
}

class _MannaPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.translate(s.width / 2, s.height / 2);
    c.scale(s.width * 1.6);
    drawManna(c, 0);
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}

class GiftIcon extends StatelessWidget {
  final Gift gift;
  final double size;
  const GiftIcon(this.gift, {super.key, this.size = 44});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _GiftPainter(gift)),
  );
}

class _GiftPainter extends CustomPainter {
  final Gift gift;
  _GiftPainter(this.gift);
  @override
  void paint(Canvas c, Size s) {
    c.translate(s.width / 2, s.height / 2);
    c.scale(s.width * 0.9);
    drawGift(c, gift, 0.3);
  }

  @override
  bool shouldRepaint(covariant _GiftPainter o) => o.gift != gift;
}

class MannaPill extends StatelessWidget {
  final int value;
  const MannaPill(this.value, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
    decoration: BoxDecoration(color: const Color(0x66000000), borderRadius: BorderRadius.circular(20)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const MannaIcon(size: 18),
        const SizedBox(width: 6),
        Text(
          '$value',
          style: const TextStyle(color: cream, fontWeight: FontWeight.w800, fontSize: 15),
        ),
      ],
    ),
  );
}

/// Chunky pressable button.
class BigButton extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;
  final Color color;
  final Color shade;
  final Color text;
  final double height;
  final Widget? leading;
  const BigButton(
    this.label, {
    super.key,
    this.onTap,
    this.color = gold,
    this.shade = goldDark,
    this.text = ink,
    this.height = 60,
    this.leading,
  });

  @override
  State<BigButton> createState() => _BigButtonState();
}

class _BigButtonState extends State<BigButton> {
  bool down = false;
  @override
  Widget build(BuildContext context) {
    final off = widget.onTap == null;
    return GestureDetector(
      onTapDown: off ? null : (_) => setState(() => down = true),
      onTapCancel: () => setState(() => down = false),
      onTapUp: off
          ? null
          : (_) {
              setState(() => down = false);
              widget.onTap!();
            },
      child: SizedBox(
        height: widget.height + 6,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: widget.height,
              child: Container(
                decoration: BoxDecoration(color: off ? const Color(0xFF3A3150) : widget.shade, borderRadius: BorderRadius.circular(18)),
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 60),
              left: 0,
              right: 0,
              top: down ? 6 : 0,
              height: widget.height,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(color: off ? const Color(0xFF4A4064) : widget.color, borderRadius: BorderRadius.circular(18)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.leading != null) ...[widget.leading!, const SizedBox(width: 8)],
                    Text(
                      widget.label,
                      style: TextStyle(
                        color: off ? faint : widget.text,
                        fontSize: widget.height > 54 ? 22 : 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
