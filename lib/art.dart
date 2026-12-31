import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'storage.dart';
import 'sprite.dart';

class Portrait extends StatelessWidget {
  const Portrait(
    this.library,
    this.id,
    this.size, {
    super.key,
    this.width,
    this.shiny = false,
    this.onGround = false,
    this.icon = false,
    this.exact = false,
  });
  final Library library;
  final int id;
  final double size;
  final double? width;
  final bool shiny, onGround, icon, exact;

  @override
  Widget build(BuildContext context) {
    final pose = Pose.select(shiny: shiny, icon: icon);
    final custom = library.image(id, pose, exact: exact);
    final alignment = onGround ? Alignment.bottomCenter : Alignment.center;
    Widget bundled() {
      final key = assetPath(id, library.variant(id));
      return FutureBuilder<Sprite>(
        key: ValueKey(key),
        future: Sprite.load(key),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Icon(Icons.broken_image_outlined);
          if (!snapshot.hasData) return const SizedBox.shrink();
          return CustomPaint(
            painter: SpritePainter(snapshot.data!, alignment, shiny: shiny),
          );
        },
      );
    }

    final sprite = custom == null
        ? bundled()
        : Image.memory(
            custom.$2,
            fit: BoxFit.contain,
            alignment: alignment,
            filterQuality: FilterQuality.none,
            errorBuilder: (_, e, s) => bundled(),
          );
    return SizedBox(
      width: width ?? size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          sprite,
          if (shiny)
            Positioned(
              right: 0,
              top: 0,
              child: Icon(
                Icons.auto_awesome,
                size: math.min(17.0, size * .36),
                color: const Color(0xffffdb64),
                shadows: const [
                  Shadow(blurRadius: 3, color: Color(0xff171432)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class Meadow extends CustomPainter {
  const Meadow();
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..isAntiAlias = false;
    c.scale(s.width / 172, s.height / 98);
    c.drawRect(
      const Rect.fromLTWH(0, 0, 172, 98),
      p
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff101332), Color(0xff35497a), Color(0xff194652)],
        ).createShader(const Rect.fromLTWH(0, 0, 172, 98)),
    );
    p.shader = null;
    final rand = math.Random(52);
    void rect(num x, num y, num w, num h, int color) => c.drawRect(
      Rect.fromLTWH(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble()),
      p..color = Color(color),
    );
    for (int i = 0; i < 48; i++) {
      rect(rand.nextInt(172), rand.nextInt(48), 1, 1, 0xff98bcec);
    }
    for (int i = 0; i < 2; i++) {
      for (int x = 0; x < 190; x += 8) {
        final start = rand.nextInt(20) + 15 + i * 12;
        for (int d = 0; d < 17; d++) {
          final width = d ~/ 2 - d % 4 ~/ 3;
          rect(
            x - width,
            start + d * 2,
            1 + width * 2,
            2,
            i == 0 ? 0xff212e53 : 0xff0e2438,
          );
        }
      }
    }
    rect(0, 63, 172, 40, 0xff0f2637);
    {
      const x = 86, y = 70, w = 51;
      for (int i = -6; i <= 6; i++) {
        final r = (math.sqrt(1 - i * i / 44) * w).round();
        rect(x - r, y + i, r * 2, 1, i > 3 ? 0xff17424a : 0xff286063);
      }
      for (int j = 0; j < 92; j++) {
        final a = x + rand.nextInt(2 * w) - w;
        rect(a, y + rand.nextInt(7) - 5, rand.nextInt(3) + 1, 1, 0xff56a073);
      }
    }
    for (int i = 0; i < 16; i++) {
      rect(rand.nextInt(172), 30 + rand.nextInt(65), 1, 1, 0xffffd065);
    }
  }

  @override
  bool shouldRepaint(Meadow old) => false;
}
