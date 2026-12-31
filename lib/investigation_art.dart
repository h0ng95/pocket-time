import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

part 'johto_map.dart';

const routeColors = [Color(0xffffd96c), Color(0xffff9272), Color(0xff6ee2ff)];
const sealColors = [Color(0xffffb676), Color(0xff85e6ff), Color(0xffced5ee)];

// Draw on the same two-logical-pixel grid as the console's landscape.
// No game sprites, platform maps or assets are modified by these overlays.
class _Grid {
  _Grid(this.c, Size size, {int? rows})
    : h = rows ?? math.max(18, (size.height / 2).round()) {
    c.scale(size.width / 171, size.height / h);
  }
  final Canvas c;
  final int h;
  final p = Paint()..isAntiAlias = false;
  void rect(num x, num y, num w, num height, Color color) {
    c.drawRect(
      Rect.fromLTWH(
        x.toDouble(),
        y.toDouble(),
        w.toDouble(),
        height.toDouble(),
      ),
      p..color = color,
    );
  }

  void dot(int x, int y, int r, Color color) {
    for (int d = -r; d <= r; d++) {
      final width = math.sqrt(r * r - d * d).round();
      rect(x - width, y + d, width * 2 + 1, 1, color);
    }
  }

  void line(int x, int y, int a, int b, Color color, {int width = 1}) {
    final count = math.max((a - x).abs(), (b - y).abs());
    if (count == 0) return;
    for (int i = 0; i <= count; i++) {
      final u = x + ((a - x) * i / count).round(),
          v = y + ((b - y) * i / count).round();
      rect(u - width ~/ 2, v - width ~/ 2, width, width, color);
    }
  }

  void star(int x, int y, Color color) {
    rect(x - 2, y, 5, 1, color);
    rect(x, y - 2, 1, 5, color);
    rect(x, y, 1, 1, Colors.white);
  }

  void glow(int x, int y, int radius, Color color) {
    final r = Rect.fromCircle(
      center: Offset(x.toDouble(), y.toDouble()),
      radius: radius.toDouble(),
    );
    c.drawRect(
      r,
      Paint()
        ..shader = RadialGradient(colors: [color, color.withAlpha(0)])
            .createShader(r),
    );
  }
}

class PyreMonument extends CustomPainter {
  const PyreMonument({
    required this.index,
    required this.time,
    required this.stage,
    required this.solved,
    required this.collected,
  });
  final int index, stage;
  final List<bool> solved, collected;
  final double time;
  @override
  void paint(Canvas canvas, Size size) {
    final g = _Grid(canvas, size), h = g.h;
    const edge = Color(0xff111223), stone = Color(0xff48455f);
    g.rect(0, 0, 171, h, edge);
    for (int row = 0; row < 7; row++) {
      for (int i = 0; i < 8; i++) {
        g.rect(
          27 * i - 13 * (row % 2),
          row * 7,
          26,
          6,
          (row + i) % 3 == 0 ? stone : const Color(0xff36354c),
        );
      }
    }
    final cy = (h - 38) ~/ 2 + 4;
    g.rect(0, 3, 171, 2, const Color(0xff8c8198));
    g.rect(0, 5, 171, 3, const Color(0xff27263f));
    for (int i = 0; i < 3; i++) {
      final x = 28 + 57 * i;
      final light = sealColors[i], tile = i == index || solved[i];
      final rim = tile ? light : const Color(0xff65637c);
      g.rect(x - 27, 12, 55, h - 12, edge);
      g.rect(x - 25, 10, 51, h - 11, rim);
      g.rect(x - 24, 11, 49, h - 13, const Color(0xff28273d));
      g.rect(x - 23, 12, 47, h - 55, stone);
      for (int j = 0; j < 4; j++) {
        g.rect(x - 23, 13 + j * 11, 47, 1, const Color(0xff38384f));
      }
      g.rect(x - 24, h - 41, 49, 1, rim);
      g.rect(
        x - 24,
        h - 40,
        49,
        38,
        tile ? const Color(0xff25263e) : const Color(0xff18182c),
      );
      g.dot(x, cy, 21, const Color(0xff6e6b83));
      g.dot(x, cy, 20, edge);
      g.dot(x, cy, 18, const Color(0xff242338));
      if (solved[i] || collected[i]) {
        g.glow(x, cy, 21, light.withAlpha(solved[i] ? 170 : 85));
      }
      final face = solved[i] || collected[i] ? light : const Color(0xff827f95);
      final rise = i == index && solved[i] ? ((1 - time) * 8).round() : 0;
      final y = cy - rise;
      if (i == 0) {
        for (int j = -12; j <= 12; j++) {
          final w = 12 - j.abs() ~/ 2;
          g.rect(x - w, y + j, 2 * w + 1, 1, face);
          g.rect(x - w + 2, y + j, w - 1, 1, Color.lerp(face, edge, .42)!);
        }
        g.line(x - 5, y - 9, x + 2, y - 1, edge, width: 2);
        g.line(x + 2, y - 1, x - 3, y + 5, edge, width: 2);
        g.line(x - 3, y + 5, x + 2, y + 11, edge, width: 2);
      } else if (i == 1) {
        final flip = i == index && stage == 1 && !solved[i];
        if (collected[i] && !solved[i] && !flip) {
          g.rect(x - 10, y - 12, 21, 25, face);
          g.rect(x - 8, y - 10, 17, 21, stone);
          for (int n = -1; n <= 1; n++) {
            g.rect(x - 5, y + n * 5, 11, 2, face);
          }
        } else {
          final scale = flip ? time : 1.0;
          for (int j = 0; j < 6; j++) {
            final angle = j * math.pi / 3;
            final dx = (math.cos(angle) * scale * 13).round(),
                dy = (math.sin(angle) * 13).round();
            g.line(x, y, x + dx, y + dy, face, width: 2);
            for (final offset in [-1.1, 1.1]) {
              final a = x + (dx * .64).round(), b = y + (dy * .64).round();
              g.line(
                a,
                b,
                a + (math.cos(angle + offset) * scale * 5).round(),
                b + (math.sin(angle + offset) * 5).round(),
                face,
                width: 2,
              );
            }
          }
        }
      } else {
        for (int j = 0; j < 3; j++) {
          final a = j * math.pi * 2 / 3 - math.pi / 2;
          final shift = solved[i]
              ? 0
              : (i == index && j < stage)
              ? 0
              : 5;
          final cx = x + (math.cos(a) * shift).round(),
              yy = y + (math.sin(a) * shift).round();
          for (int radius = 5; radius <= 11; radius++) {
            g.line(
              cx + (math.cos(a - 0.9) * radius).round(),
              yy + (math.sin(a - 0.9) * radius).round(),
              cx + (math.cos(a + 0.9) * radius).round(),
              yy + (math.sin(a + 0.9) * radius).round(),
              face,
              width: 2,
            );
          }
        }
        if (solved[i]) g.dot(x, y, 2, face);
      }
      if (solved[i]) {
        g.star(x - 14, cy - 11, light);
        g.star(x + 14, cy + 10, light);
      }
      if (i == index) {
        for (int n = 0; n < 5; n++) {
          g.rect(x - 4 + n, 1 + n, 9 - 2 * n, 1, light);
        }
      }
    }
  }

  @override
  bool shouldRepaint(PyreMonument old) =>
      old.index != index ||
      old.time != time ||
      old.stage != stage ||
      Iterable<int>.generate(3).any(
        (i) => old.solved[i] != solved[i] || old.collected[i] != collected[i],
      );
}

class RiftAtlas extends CustomPainter {
  const RiftAtlas({required this.time, required this.opened});
  final bool opened;
  final double time;
  @override
  void paint(Canvas canvas, Size size) {
    final g = _Grid(canvas, size), h = g.h;
    const violet = Color(0xffbb8af5), night = Color(0xff16152e);
    g.rect(0, 0, 171, h, night);
    final rng = math.Random(487);
    for (int i = 0; i < 135; i++) {
      final x = rng.nextInt(171), y = rng.nextInt(h);
      if (i % 14 == 0) {
        g.star(x, y, violet);
      } else {
        g.rect(x, y, 1, 1, Color.lerp(night, violet, rng.nextDouble())!);
      }
    }
    final x = opened ? 45 : 126;
    g.glow(x, h - 10, 50, violet.withAlpha(125));
    for (int k = 0; k < 4; k++) {
      final paint = Paint()
        ..color = violet.withAlpha(180 - 40 * k)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x.toDouble(), h - 10.0),
          width: 22 + k * 17 + time * 14,
          height: 9 + k * 5 + time * 7,
        ),
        paint,
      );
    }
    // The dial runs backwards only inside this investigation.
    final y = 16;
    g.dot(16, y, 13, night);
    g.dot(16, y, 12, violet);
    g.dot(16, y, 11, night);
    for (int k = 0; k < 12; k++) {
      final a = math.pi * k / 6;
      g.dot(
        16 + (math.cos(a) * 9).round(),
        y + (math.sin(a) * 9).round(),
        0,
        violet,
      );
    }
    final a = -time * math.pi * 1.7;
    g.line(
      16,
      y,
      16 + (math.cos(a) * 8).round(),
      y + (math.sin(a) * 8).round(),
      Colors.white,
    );
    g.line(16, y, 13, y + 5, violet, width: 2);
    g.dot(16, y, 1, Colors.white);
  }

  @override
  bool shouldRepaint(RiftAtlas old) => time != old.time || opened != old.opened;
}
