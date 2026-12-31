part of 'main.dart';

extension _ThrowTiming on ThrowResult {
  static const landing = 940;
  static const shake = 400;
  int get reveal => landing + shakes * shake;
  int get durationMs => reveal + 540;

  double targetScale(double t) {
    final elapsed = t * durationMs;
    if (elapsed < 560) return 1 - _phase(elapsed, 405, 560);
    if (caught) return 0;
    return Curves.easeOut.transform(
      _phase(elapsed, reveal.toDouble(), reveal + 230.0),
    );
  }

  String caption(double t) {
    final elapsed = t * durationMs;
    if (elapsed >= reveal) return caught ? tr('찰칵!  포획 성공!') : tr('볼에서 나왔어!');
    if (elapsed < landing) return tr('{0}을 던졌다!', [ballNames[ball]]);
    final n = 1 + (elapsed - landing) ~/ shake;
    return tr('두근{0}', ['  ·' * n]);
  }
}

class _BallFlight extends StatelessWidget {
  const _BallFlight(this.result, this.progress, {required this.lowerLedge});
  final ThrowResult result;
  final double progress;
  final bool lowerLedge;

  @override
  Widget build(BuildContext context) {
    final ms = progress * result.durationMs;
    final flight = _phase(ms, 0, 420);
    final drop = _phase(ms, 560, 800);
    final bounce = _phase(ms, 800, _ThrowTiming.landing.toDouble());
    final elapsed = ms - _ThrowTiming.landing;
    final phase = (elapsed % _ThrowTiming.shake) / _ThrowTiming.shake;
    final moving = elapsed >= 0 && ms < result.reveal;
    final wobble = moving
        ? math.sin(phase * math.pi * 2) * math.sin(phase * math.pi)
        : 0.0;
    final end = _phase(
      ms,
      result.reveal.toDouble(),
      result.durationMs.toDouble(),
    );
    final x = 100 + 170 * flight + 7 * wobble;
    final y =
        111 -
        68 * flight -
        4 * 43 * flight * (1 - flight) +
        (lowerLedge ? 38 : 28) * drop * drop -
        4 * 8 * bounce * (1 - bounce);
    final spin = 2 * math.pi * flight + .66 * wobble;
    final glow = math.sin(math.pi * _phase(ms, 375, 650));
    final burst = math.sin(math.pi * end);
    final color = result.caught ? gold : mint;
    return Positioned.fill(
      child: IgnorePointer(
        child: Stack(
          children: [
            if (glow > 0 || burst > 0)
              Positioned(
                left: x - 28,
                top: y - 28,
                child: Opacity(
                  opacity: math.max(glow, burst) * .65,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          end > 0 ? color : Colors.white,
                          Colors.transparent,
                        ],
                      ),
                    ),
                    child: const SizedBox.square(dimension: 56),
                  ),
                ),
              ),
            Positioned(
              left: x - 12,
              top: y - 12,
              child: Opacity(
                opacity: result.caught ? 1 : 1 - _phase(end, 0, .25),
                child: Transform.rotate(
                  key: const ValueKey('thrown-ball'),
                  angle: spin,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      BallIcon(result.ball, size: 24),
                      if (moving || end > 0)
                        DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: end > 0
                                ? gold
                                : Color.lerp(Colors.white, coral, wobble.abs()),
                          ),
                          child: const SizedBox.square(dimension: 4),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (end > 0)
              for (final direction in [-1, 0, 1])
                Positioned(
                  left: x - 8 + direction * (11 + 19 * end),
                  top:
                      y -
                      8 -
                      (direction == 0 ? 44 : 28) *
                          Curves.easeOut.transform(end),
                  child: Opacity(
                    opacity: burst,
                    child: Icon(
                      result.caught
                          ? Icons.star_rounded
                          : Icons.auto_awesome_rounded,
                      color: color,
                      size: 16,
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
