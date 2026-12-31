import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Two grassy ledges at dusk, painted on a 171 x 90 pixel grid.
class BattleLandscape extends CustomPainter {
  const BattleLandscape({this.lowerLedge = false, this.lowerPlayer = false});
  final bool lowerLedge, lowerPlayer;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 171, size.height / 90);
    final paint = Paint()..isAntiAlias = false;
    void rect(int x, int y, int w, int h, int color) {
      canvas.drawRect(
        Rect.fromLTWH(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble()),
        paint..color = Color(color),
      );
    }

    const sky = Rect.fromLTWH(0, 0, 171, 90);
    canvas.drawRect(
      sky,
      paint
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xff243766),
            Color(0xff6866a4),
            Color(0xffe89a99),
            Color(0xffffcd9c),
            Color(0xff3c7287),
          ],
          stops: [0, .25, .44, .56, .7],
        ).createShader(sky),
    );
    paint.shader = null;

    final random = math.Random(36);
    for (var i = 0; i < 34; i++) {
      rect(random.nextInt(171), random.nextInt(23), 1, 1, 0xbbe0edff);
    }
    for (final (x, y) in [(95, 22), (142, 15), (120, 32), (55, 38), (1, 28)]) {
      for (var i = 0; i < 6; i++) {
        rect(
          x + random.nextInt(21),
          y + random.nextInt(5),
          10 + random.nextInt(18),
          1,
          0x44ffd2cc,
        );
      }
    }
    for (int layer = 0; layer < 3; layer++) {
      for (int x = 0; x < 171; x++) {
        final h =
            42 +
            7 * layer +
            (4 * math.sin(x / 15 + layer * 4) +
                    3 * math.sin(x / 7 + layer * 2) +
                    2 * math.sin(x / 4))
                .round();
        rect(x, h, 1, 66 - h, [0xff826394, 0xff514e80, 0xff333f69][layer]);
      }
    }
    for (int i = 0; i < 45; i++) {
      final x = random.nextInt(171);
      final y = 44 + random.nextInt(17);
      for (int d = 0; d < 9; d++) {
        final width = d ~/ 2 - (d % 3 == 0 ? 1 : 0);
        if (width >= 0) {
          rect(x - width, y + d * 2, 2 * width + 1, 2, 0xff22395b);
        }
      }
    }
    rect(0, 66, 171, 24, 0xff172c49);
    for (var i = 0; i < 68; i++) {
      rect(
        random.nextInt(171),
        67 + random.nextInt(22),
        random.nextInt(9) + 2,
        1,
        0xff23405c,
      );
    }

    void ledge(int cx, int cy, int rx, int ry) {
      void ellipse(int y, int w, int h, int color) {
        for (int d = -h + 1; d < h; d++) {
          final extent = (w * math.sqrt(1 - d * d / (h * h))).round();
          rect(cx - extent, y + d, 2 * extent, 1, color);
        }
      }

      ellipse(cy + 4, rx, ry, 0xff142a42);
      ellipse(cy + 2, rx, ry, 0xff21605e);
      ellipse(cy, rx, ry, 0xff448476);
      ellipse(cy, rx - 3, ry - 1, 0xff336b63);
      for (int i = 0; i < rx * 2; i++) {
        final x = random.nextInt(rx * 2) - rx;
        final y = random.nextInt(ry * 2) - ry;
        if (x * x / (rx * rx) + y * y / (ry * ry) > .9) continue;
        rect(
          cx + x,
          cy + y,
          2 + random.nextInt(3),
          1,
          i % 4 == 0 ? 0xff78b071 : 0xff468670,
        );
      }
      ellipse(cy + 1, rx ~/ 2, 3, 0xff1f4e50);
    }

    ledge(135, lowerLedge ? 45 : 40, 33, 7);
    ledge(34, lowerPlayer ? 86 : 79, 40, 9);
    for (final (x, y) in [
      (6, 77),
      (19, 83),
      (59, 77),
      (60, 79),
      (110, 38),
      (157, 42),
      (166, 38),
    ]) {
      rect(x, y, 1, 3, 0xff90bf67);
      rect(x - 1, y - 1, 2, 2, 0xffffce69);
    }
  }

  @override
  bool shouldRepaint(BattleLandscape oldDelegate) =>
      lowerLedge != oldDelegate.lowerLedge ||
      lowerPlayer != oldDelegate.lowerPlayer;
}

class HitSpark extends CustomPainter {
  const HitSpark();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final star = Path();
    for (int i = 0; i < 16; i++) {
      final angle = i * math.pi / 8;
      final radius = i.isOdd
          ? 5.0
          : i % 4 == 0
          ? 16.0
          : 11.0;
      final point = center + Offset.fromDirection(angle, radius);
      if (i == 0) {
        star.moveTo(point.dx, point.dy);
      } else {
        star.lineTo(point.dx, point.dy);
      }
    }
    canvas.drawPath(star..close(), Paint()..color = const Color(0xffffce52));
    canvas.drawCircle(center, 4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(HitSpark oldDelegate) => false;
}
