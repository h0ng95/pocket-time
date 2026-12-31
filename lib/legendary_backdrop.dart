import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

enum _Land { ice, hills, cave, sky, lake, sea, grove, ruin, lava, space }

// Same 171 × 90 grid and footprints as BattleLandscape. Keep the horizon
// between the two HP panels. Only the first arrival advances the effect.
class LegendaryBackdrop extends CustomPainter {
  const LegendaryBackdrop(this.id, this.progress, {this.lowerPlayer = false});
  final bool lowerPlayer;
  final int id;
  final double progress;

  static const _settings = {
    // Terrain, upper sky, horizon, accent.
    144: (_Land.ice, 0x25467b, 0xa3edff, 0xe4faff),
    145: (_Land.hills, 0x1d234b, 0xa38158, 0xffed8b),
    146: (_Land.hills, 0x612d59, 0xff9959, 0xffda7b),
    150: (_Land.cave, 0x18122f, 0x7751ab, 0xdfa2ff),
    151: (_Land.sky, 0x815d9a, 0xffc5d9, 0xffeffa),
    243: (_Land.hills, 0x433858, 0xe9b04b, 0xfff585),
    244: (_Land.hills, 0x562b42, 0xea7655, 0x402b36),
    245: (_Land.lake, 0x1c5490, 0x6adedc, 0xcdffff),
    249: (_Land.sea, 0x0c2044, 0x2669a9, 0xbce6ff),
    250: (_Land.sky, 0x815276, 0xffcd6c, 0xffedb2),
    251: (_Land.grove, 0x183f4a, 0x96df79, 0xd0f178),
    377: (_Land.ruin, 0x4b3643, 0xd09763, 0xffcc86),
    378: (_Land.ruin, 0x1b4870, 0x80d4ed, 0xd3ffff),
    379: (_Land.ruin, 0x28334a, 0x8191a8, 0xedfcff),
    380: (_Land.sky, 0x983963, 0xffb391, 0xffe1cf),
    381: (_Land.sky, 0x24559f, 0x90d8ff, 0xe2fcff),
    382: (_Land.lake, 0x070f3c, 0x148ec1, 0x83f8ff),
    383: (_Land.lava, 0x34102b, 0xff7025, 0xffec86),
    384: (_Land.sky, 0x092850, 0x61c7bc, 0xefffff),
    385: (_Land.space, 0x161535, 0x5358a0, 0xffeb99),
    386: (_Land.space, 0x151432, 0x45427b, 0x6cfdd9),
    480: (_Land.lake, 0x433663, 0xe9bd69, 0xffed90),
    481: (_Land.lake, 0x4f366b, 0xee96b8, 0xffbdd9),
    482: (_Land.lake, 0x1d396c, 0x6fb5fc, 0x99eaff),
    483: (_Land.space, 0x0a1841, 0x344f8b, 0x7fdfff),
    484: (_Land.space, 0x361943, 0xaf569c, 0xffbeec),
    485: (_Land.lava, 0x351933, 0xdf5336, 0xffac34),
    486: (_Land.ruin, 0x434873, 0xbccde0, 0xfaf8e7),
    487: (_Land.space, 0x0e1136, 0x543881, 0xd0a1ff),
    488: (_Land.lake, 0x191947, 0x7763ae, 0xffe9ad),
    489: (_Land.sea, 0x54bace, 0x3984b7, 0xc1fdff),
    490: (_Land.sea, 0x3ab4d1, 0x235094, 0xa1ffef),
    491: (_Land.hills, 0x140f23, 0x663049, 0xea535d),
    492: (_Land.grove, 0x37818a, 0xc7e88c, 0xff9ab5),
    493: (_Land.sky, 0xc88749, 0xfff5c8, 0xfffbe2),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final (land, top, horizon, accent) = _settings[id]!;
    canvas.scale(size.width / 171, size.height / 90);
    final scene = _Scene(
      canvas,
      progress,
      Color(0xff000000 | horizon),
      Color(0xff000000 | accent),
    );
    scene.sky(Color(0xff000000 | top), land);
    scene.horizon(land);
    scene.signature(id);
    scene.ledge(135, 45, 33, 7);
    scene.ledge(34, lowerPlayer ? 86 : 79, 40, 9);
  }

  @override
  bool shouldRepaint(LegendaryBackdrop oldDelegate) =>
      id != oldDelegate.id ||
      progress != oldDelegate.progress ||
      lowerPlayer != oldDelegate.lowerPlayer;
}

class _Scene {
  _Scene(this.canvas, this.t, this.light, this.accent);
  final Canvas canvas;
  final double t;
  final Color light, accent;
  final paint = Paint()..isAntiAlias = false;
  final random = math.Random(73);
  static const night = Color(0xff10142a);
  static const white = Color(0xffffffff);
  Color shade(double amount) => Color.lerp(light, night, amount)!;
  void box(num x, num y, num w, num h, Color c) {
    canvas.drawRect(
      Rect.fromLTWH(
        x.roundToDouble(),
        y.roundToDouble(),
        w.roundToDouble(),
        h.roundToDouble(),
      ),
      paint..color = c,
    );
  }

  void line(num x, num y, num u, num v, Color c) {
    final span = math.max((u - x).abs(), (v - y).abs()).ceil();
    for (var i = 0; i <= span; i++) {
      final k = i / math.max(1, span);
      box(x + (u - x) * k, y + (v - y) * k, 1, 1, c);
    }
  }

  void oval(int x, int y, int rx, int ry, Color c, {bool ring = false}) {
    for (var i = -ry; i <= ry; i++) {
      final w = (rx * math.sqrt(1 - i * i / (ry * ry))).round();
      if (ring) {
        final d = i.abs() == ry
            ? 0
            : (rx * math.sqrt(1 - math.pow((i.abs() + 1) / ry, 2))).round();
        box(x - w, y + i, w - d + 1, 1, c);
        box(x + d, y + i, w - d + 1, 1, c);
      } else {
        box(x - w, y + i, w * 2 + 1, 1, c);
      }
    }
  }

  void glint(num x, num y, Color c) {
    box(x - 2, y, 5, 1, c);
    box(x, y - 2, 1, 5, c);
    box(x, y, 1, 1, white);
  }

  void sky(Color top, _Land land) {
    const bounds = Rect.fromLTWH(0, 0, 171, 90);
    paint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [top, light, shade(.88)],
      stops: const [0, .55, 1],
    ).createShader(bounds);
    canvas.drawRect(bounds, paint);
    paint.shader = null;
    if (land == _Land.space) {
      for (var i = 0; i < 88; i++) {
        box(
          random.nextInt(171),
          random.nextInt(90),
          1,
          1,
          i % 4 == 0 ? white : const Color(0x99dfdeff),
        );
      }
    }
    if (land == _Land.sky || land == _Land.hills || land == _Land.lake) {
      for (var i = 0; i < 20; i++) {
        box(
          random.nextInt(171) - 9,
          random.nextInt(34) + 4,
          random.nextInt(20) + 6,
          1,
          const Color(0x29ffffff),
        );
      }
    }
  }

  void horizon(_Land land) {
    if (land == _Land.space || land == _Land.sky || land == _Land.sea) return;
    for (var layer = 0; layer < 2; layer++) {
      final col = shade(.37 + .24 * layer);
      for (var x = 0; x < 171; x++) {
        final y =
            (43 +
                    layer * 10 +
                    5 * math.sin(x * .12 + layer * 3) +
                    3 * math.sin(x * .24 + layer))
                .round();
        box(x, y, 1, 90 - y, col);
      }
    }
    if (land == _Land.ice || land == _Land.cave) {
      for (var i = 0; i < 24; i++) {
        final x = random.nextInt(171);
        final h = 8 + random.nextInt(24);
        final frozen = land == _Land.ice;
        for (var j = 0; j < h; j++) {
          final r = 1 + j ~/ 5;
          final y = frozen ? 56 - h + j : h - j;
          box(x - r, y, r, 1, frozen ? shade(.12) : shade(.71));
          box(x, y, r, 1, frozen ? shade(.39) : shade(.87));
        }
      }
    }
    if (land == _Land.grove || land == _Land.hills) {
      for (var i = 0; i < 24; i++) {
        final x = random.nextInt(171);
        final y = 50 + random.nextInt(10);
        final height = land == _Land.grove ? 22 : 8;
        for (var j = 0; j < height; j++) {
          final radius = j ~/ 4 + 1;
          box(x - radius, y - height + j, radius * 2, 1, shade(.73));
        }
        box(x - 1, y - 2, 3, 6, shade(.73));
      }
    }
    if (land == _Land.ruin) {
      for (final x in [6, 29, 54, 81, 105, 150]) {
        final y = 26 + random.nextInt(13);
        box(x, y, 15, 62 - y, shade(.67));
        box(x + 2, y + 3, 3, 58 - y, shade(.48));
        box(x - 2, y, 19, 4, shade(.52));
        box(x - 2, y, 19, 1, highlight);
        box(x - 2, 58, 19, 5, shade(.8));
      }
    }
    final floor = land == _Land.lake ? 48 : 62;
    box(0, floor, 171, 90 - floor, shade(.78));
    for (var i = 0; i < 75; i++) {
      box(
        random.nextInt(171),
        floor + random.nextInt(90 - floor),
        2 + random.nextInt(10),
        1,
        shade(.65),
      );
    }
  }

  Color get highlight => Color.lerp(light, white, .18)!;

  // Limit motion to the backdrop. No screen shakes or looping flashes.
  void signature(int id) {
    final wave = math.sin(t * math.pi);
    void particles(int count, int dx, int dy, {int length = 1}) {
      for (int i = 0; i < count; i++) {
        final x = (random.nextInt(171) + dx * t) % 171;
        final y = (random.nextInt(90) + dy * t) % 90;
        if (length > 1) {
          line(x, y, x - 1, y + length, accent.withAlpha(158));
        } else {
          box(x, y, 1 + i % 2, 1, accent);
          if (i % 3 == 0) box(x + 1, y - 1, 1, 1, accent);
        }
      }
    }

    void clouds(int y, int offset) {
      for (var i = 0; i < 11; i++) {
        final x = (i * 23 + offset) % 199 - 16;
        final top = y + random.nextInt(10);
        box(x, top, 29, 4, const Color(0x65ffffff));
        box(x + 6, top - 4, 16, 5, const Color(0x55ffffff));
        box(x - 5, top + 4, 40, 1, const Color(0x40ffffff));
      }
    }

    void rift(int x, int y, int dx, int dy) {
      for (var i = 0; i < 9; i++) {
        final next = x + dx + random.nextInt(9) - 4;
        line(x, y, next, y + dy, accent);
        if (i % 3 == 1) line(x, y, x + 8, y - 5, accent.withAlpha(144));
        x = next;
        y += dy;
      }
    }

    void glow(int x, int y, int radius) {
      canvas.drawCircle(
        Offset(x.toDouble(), y.toDouble()),
        radius.toDouble(),
        paint
          ..shader =
              RadialGradient(
                colors: [
                  accent.withAlpha((146 + 70 * wave).round()),
                  accent.withAlpha(0),
                ],
              ).createShader(
                Rect.fromCircle(
                  center: Offset(x.toDouble(), y.toDouble()),
                  radius: radius.toDouble(),
                ),
              ),
      );
      paint.shader = null;
    }

    void crest(int cx, int cy, Color color) {
      for (final (x, y) in [
        (0, 0),
        (-3, -3),
        (3, -3),
        (-3, 3),
        (3, 3),
        (0, -6),
        (0, 6),
      ]) {
        box(cx + x, cy + y, 2, 2, color);
      }
    }

    // Strong backlight at the waterline or lava, framed by dark rock.
    void cavern({required bool water}) {
      final rim = water ? const Color(0xff37f4ff) : const Color(0xffffa12d);
      final rock = water ? const Color(0xff102454) : const Color(0xff471731);
      for (var x = 0; x < 171; x += 4) {
        final drop = 3 + random.nextInt(6) + (x - 134).abs() ~/ 4;
        box(x, 0, 4, drop, rock);
        box(x, 0, 4, drop * .67, night);
        final bank = 41 + random.nextInt(4);
        box(x, bank, 4, 12, light);
        box(x, bank, 4, 1, rim);
      }
      for (final (x, h, w) in [
        (43, 21, 13),
        (75, 27, 16),
        (96, 20, 9),
        (168, 29, 8),
      ]) {
        for (var j = 0; j < h; j++) {
          final width = 2 + j * w ~/ h;
          box(x - width, 43 - h + j, width * 2, 1, rock);
          box(x - width, 43 - h + j, width, 1, night);
          box(
            x + (x < 134 ? width : -width),
            43 - h + j,
            1,
            1,
            rim.withAlpha(146),
          );
        }
      }
      glow(124, 34, 32);
      glow(158, 39, 21);
      for (var i = 0; i < 48; i++) {
        final x = random.nextInt(171);
        final y = 44 + random.nextInt(10);
        box(x, y, 3 + random.nextInt(10), 1, random.nextBool() ? accent : rim);
      }
      if (!water) {
        for (final x in [84, 108, 157, 163]) {
          final height = 9 + random.nextInt(11) + (wave * 5).round();
          for (var j = 0; j < height; j++) {
            final pos = x + (height - j) ~/ 4;
            box(pos, 41 - j, 1 + (height - j) ~/ 5, 1, rim);
            box(pos, 41 - j, 1, 1, accent);
          }
        }
      }
    }

    switch (id) {
      case 144:
        particles(42, -12, 24);
      case 145:
        for (final x in [91, 117, 142, 163]) {
          oval(x, 0, 22, 8, shade(.86));
          oval(x, 3, 16, 8, shade(.79));
        }
        final power = (1 - (t - .35).abs() * 4).clamp(0.0, 1.0);
        final bolt = accent.withAlpha((124 + 130 * power).round());
        line(121, 8, 104, 24, bolt);
        box(104, 24, 9, 1, bolt);
        line(112, 24, 91, 49, bolt);
        line(107, 30, 120, 27, bolt);
        line(120, 27, 127, 31, bolt);
      case 146:
        particles(33, 8, -30);
      case 150:
        glow(135, 25, 46);
        for (int i = 0; i < 3; i++) {
          oval(
            135,
            26,
            24 + 6 * i,
            17 + 5 * i,
            accent.withAlpha(85),
            ring: true,
          );
        }
      case 151:
        clouds(49, 5);
        for (var i = 0; i < 12; i++) {
          glint(random.nextInt(171), random.nextInt(78) - 9 * t, accent);
        }
      case 243:
        for (final x in [60, 111]) {
          rift(x, 50, 9, -2);
        }
      case 244:
        particles(32, -14, 13);
      case 245:
        for (int i = 0; i < 3; i++) {
          oval(
            100,
            43,
            10 + 5 * i + (t * 6).round(),
            2 + i,
            accent.withAlpha(161),
            ring: true,
          );
        }
      case 249:
        for (var i = 0; i < 210; i++) {
          final a = i * .083 + t * 2;
          box(
            99 + math.cos(a) * i * .20,
            44 + math.sin(a) * i * .049,
            2,
            1,
            accent.withAlpha(170),
          );
        }
      case 250:
        clouds(50, 0);
        const colors = [
          0xffe78577,
          0xffeca459,
          0xfff9df72,
          0xffa6e29f,
          0xff6ed0ea,
          0xff7480db,
          0xffb398d7,
        ];
        for (var i = 0; i < colors.length; i++) {
          for (int x = 30; x < 180; x++) {
            final y =
                73 -
                math.sqrt(
                  math.max(0, math.pow(79 - i * 2, 2) - math.pow(x - 112, 2)),
                );
            box(x, y, 1, 2, Color(colors[i]).withAlpha(180));
          }
        }
      case 251:
        particles(29, 17, 18);
      case 377:
        rift(82, 34, 1, 4);
      case 378:
        for (final (x, y) in [(65, 50), (108, 22), (155, 11)]) {
          for (int n = 0; n < 6; n++) {
            final a = n * math.pi / 3;
            line(x, y, x + math.cos(a) * 6, y + math.sin(a) * 6, accent);
          }
        }
      case 379:
        final x = 30 + 111 * t;
        for (int i = 0; i < 4; i++) {
          line(x + i, 19, x - 25 + i, 59, accent.withAlpha(75));
        }
        glint(87, 46, accent);
      case 380:
        clouds(32, (12 * t).round());
        clouds(59, 47);
      case 381:
        clouds(55, 24);
        line(46, 57, 103 + t * 63, 35 - t * 25, accent);
        line(47, 59, 103 + t * 63, 37 - t * 25, accent.withAlpha(117));
      case 382:
        cavern(water: true);
        particles(56, -17, 64, length: 4);
      case 383:
        cavern(water: false);
        particles(19, 6, -21);
        for (final y in [59, 70, 84]) {
          rift(39, y, 12, -1);
        }
      case 384:
        clouds(38, (t * 41).round());
        clouds(47, 100 - (t * 41).round());
        clouds(70, 7);
      case 385:
        final x = 166 - 58 * t;
        line(x, 5 + 16 * t, x + 23, 16 * t, accent);
        glint(x, 5 + 16 * t, accent);
        glint(81, 47, accent);
      case 386:
        for (int x = 0; x < 171; x++) {
          final h = (31 + 9 * math.sin(x / 16 + t * 2)).round();
          for (int y = 0; y < 18; y++) {
            box(x, h - y, 1, 1, accent.withAlpha(123 - y * 6));
          }
        }
      case 480:
      case 481:
      case 482:
        glow(103, 37, 25);
        for (int i = 0; i < 10; i++) {
          final w = 4 + random.nextInt(16);
          box(
            99 - w * .5 + math.sin(i + t * 5) * 5,
            48 + i * 2,
            w,
            1,
            accent.withAlpha(201 - i * 13),
          );
        }
      case 483:
      case 487:
        glow(135, 24, 36);
        if (id == 487) {
          for (final (x, y, w) in [
            (65, 48, 16),
            (106, 5, 15),
            (163, 23, 14),
            (95, 44, 19),
          ]) {
            box(x - w ~/ 2, y, w, 2, const Color(0xff6270be));
            box(x - w ~/ 2, y, w, 1, accent.withAlpha(165));
            for (var j = 0; j < w ~/ 2; j++) {
              box(x - w ~/ 2 + j, y + 2 + j, w - 2 * j, 1, shade(.74));
            }
          }
        } else {
          for (final (x, y) in [(68, 40), (98, 32), (159, 14)]) {
            box(x, y, 7, 64 - y, shade(.49));
            box(x - 1, y, 9, 2, shade(.10));
            box(x + 1, y + 2, 1, 60 - y, shade(.21));
          }
        }
        final a = (id == 487 ? -1 : 1) * (t * math.pi + 0.8);
        // Keep the hands visible beside a full-height opponent.
        const cx = 106, cy = 23;
        oval(cx, cy, 13, 13, shade(.7).withAlpha(144));
        oval(cx, cy, 13, 13, accent.withAlpha(155), ring: true);
        for (int i = 0; i < 12; i++) {
          final angle = math.pi * i / 6;
          box(
            cx + math.cos(angle) * 11,
            cy + math.sin(angle) * 11,
            1,
            1,
            accent,
          );
        }
        line(cx, cy, cx + 10 * math.cos(a), cy + 10 * math.sin(a), accent);
        line(cx, cy, cx + 4, cy - 5, accent);
        box(cx, cy, 1, 1, white);
      case 484:
        for (final (x, y) in [(70, 40), (97, 34), (158, 16)]) {
          box(x, y, 7, 64 - y, shade(.52));
          box(x - 1, y, 9, 2, shade(.1));
        }
        rift(112, 2, -3, 7);
        rift(115, 3, -3, 7);
      case 485:
        for (var i = 0; i < 38; i++) {
          box(
            random.nextInt(171),
            57 + random.nextInt(33),
            random.nextInt(12) + 4,
            1,
            accent.withAlpha(190),
          );
        }
        particles(22, 2, -23);
      case 486:
        crest(61, 47, const Color(0xffffc282));
        crest(88, 47, const Color(0xff97edff));
        crest(112, 46, accent);
        particles(22, 6, 18);
      case 488:
        oval(115, 16, 10, 10, accent);
        oval(119, 13, 9, 9, shade(.56));
        for (var i = 0; i < 8; i++) {
          box(100 - i, 48 + 2 * i, 9, 1, accent.withAlpha(159 - i * 12));
        }
      case 489:
        for (var i = 0; i < 22; i++) {
          final r = 1 + random.nextInt(3);
          oval(
            random.nextInt(171),
            (random.nextInt(90) - t * 20).round() % 90,
            r,
            r,
            accent.withAlpha(154),
            ring: true,
          );
        }
      case 490:
      case 493:
        if (id == 493) {
          clouds(47, 10);
          clouds(63, 30);
        }
        for (final x in [40, 82, 104, 135, 168]) {
          final shift = (t * 7).round();
          for (int y = 0; y < 88; y++) {
            box(
              x + shift - y * .42,
              y,
              3 + y ~/ 9,
              1,
              accent.withAlpha(115 - y),
            );
          }
        }
        if (id == 493) glow(135, 26, 41);
      case 491:
        oval(113, 15, 11, 11, accent);
        for (var i = 0; i < 9; i++) {
          final y = random.nextInt(35) + 21;
          box(
            (random.nextInt(171) + t * 14) % 179 - 20,
            y,
            55,
            2 + i % 4,
            const Color(0x73150e23),
          );
        }
      case 492:
        for (var i = 0; i < 36; i++) {
          final x = random.nextInt(171);
          final y = 57 + random.nextInt(32);
          box(x, y, 3, 2, i.isEven ? accent : white);
          box(x + 1, y + 1, 1, 1, const Color(0xffffda6d));
        }
        particles(19, -24, 16);
    }
  }

  void ledge(int cx, int cy, int rx, int ry) {
    oval(cx, cy + 4, rx, ry, shade(.94));
    oval(cx, cy + 2, rx, ry, shade(.70));
    oval(cx, cy, rx, ry, shade(.16));
    oval(cx, cy, rx - 2, ry - 1, shade(.48));
    for (int i = 0; i < 42; i++) {
      final x = random.nextInt(rx * 2) - rx;
      final y = random.nextInt(ry * 2) - ry;
      if (x * x / (rx * rx) + y * y / (ry * ry) > .76) continue;
      box(cx + x, cy + y, 2 + random.nextInt(3), 1, shade(.36));
    }
    oval(cx, cy + 1, rx ~/ 2, 3, shade(.74));
  }
}
