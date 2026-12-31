part of 'main.dart';

const _beatMs = 1050;

double _phase(double t, double start, double end) =>
    ((t - start) / (end - start)).clamp(0.0, 1.0);

// Fit both wide wings and tall poses inside the gap between the HP panels.
// Portrait keeps the source aspect ratio, including for imported sprites.
Size _battleFrame(int id, bool mine) {
  final ordinary = battleSize(id).clamp(60.0, mine ? 86.0 : 76.0);
  return switch (id) {
    249 ||
    250 ||
    382 ||
    383 ||
    384 ||
    483 ||
    484 ||
    485 ||
    486 ||
    487 ||
    493 => mine ? const Size(110, 84) : const Size(120, 86),
    480 || 481 || 482 => const Size.square(76),
    386 || 491 => const Size(96, 82),
    _ when rankOf(id) == 1 => const Size(100, 84),
    _ => Size.square(ordinary),
  };
}

extension _BattleStage on _ConsoleState {
  // Battle and ticket costs were committed before this presentation started.
  // Only the initiating console sees it. Restarts and retries resume at turn 1.
  Widget specialArrival(Member foe) {
    final view = BattleView(g);
    void finish() {
      if (!mounted || !identical(arriving, foe)) return;
      refresh(() => arriving = null);
      if (foe.shiny) flash();
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: finish,
      child: AbsorbPointer(
        child: battleContent(
          stage: TweenAnimationBuilder<double>(
            key: ObjectKey(foe),
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 1400),
            onEnd: finish,
            builder: (_, t, _) => battleStage(view, reveal: t),
          ),
        ),
      ),
    );
  }

  Widget battleStage(
    BattleView view, {
    BattleStep? step,
    double t = 0,
    double reveal = 1,
  }) {
    final impact = _phase(t, .30, .74);
    final active = step?.player;
    final visibleView = step?.kind == BattleStepKind.entry ? step!.after : view;
    final lowerLedge = rankOf(visibleView.opponent.id) > 0;
    final lowerPlayer = rankOf(visibleView.player.id) > 0;
    return SizedBox(
      height: 180,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: view.special
                      ? LegendaryBackdrop(
                          view.opponent.id,
                          reveal,
                          lowerPlayer: lowerPlayer,
                        )
                      : BattleLandscape(
                          lowerLedge: lowerLedge,
                          lowerPlayer: lowerPlayer,
                        ),
                ),
              ),
            ),
            for (final mine in [false, true])
              _battler(view, step, mine, t, mine ? 1 : reveal),
            for (final mine in [false, true])
              Positioned(
                left: mine ? null : 7,
                right: mine ? 7 : null,
                top: mine ? null : 7,
                bottom: mine ? 7 : null,
                width: !mine && lowerLedge ? 176 : 194,
                height: 78,
                child: Opacity(
                  opacity: mine ? 1 : _phase(reveal, .62, .95),
                  child: _vitals(view, step, mine, active == mine, impact),
                ),
              ),
            if (step?.toss case final toss?)
              _BallFlight(toss, t, lowerLedge: lowerLedge),
          ],
        ),
      ),
    );
  }

  Widget _vitals(
    BattleView view,
    BattleStep? step,
    bool mine,
    bool active,
    double progress,
  ) {
    final entry = active && step?.kind == BattleStepKind.entry;
    final before = view.side(mine);
    final after = step?.after.side(mine) ?? before;
    final m = entry || progress > .5 ? after : before;
    final startHp = entry ? after.hp : before.hp;
    final hp =
        startHp + (after.hp - startHp) * Curves.easeInOut.transform(progress);
    final trail =
        startHp +
        (after.hp - startHp) *
            Curves.easeInOut.transform(_phase(progress, .45, 1));
    final fill = hp / m.maxHp;
    final tint = mine ? mint : const Color(0xffffba9b);
    final caption = mine
        ? tr('내 편')
        : (entry ? step!.after : view).opponentLabel;
    return tile(
      Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 17,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  label(caption, size: 10, color: tint),
                  gap(5),
                  label(m.name, size: 13),
                  gap(5),
                  label('Lv.${m.level}', size: 10, color: muted),
                  if (m.status != Status.healthy) ...[
                    gap(4),
                    label(m.status.label, size: 10, color: gold),
                  ],
                ],
              ),
            ),
          ),
          SizedBox(
            height: 7,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: Color(0xff080d1e)),
                  if (startHp > after.hp)
                    FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: trail / m.maxHp,
                      child: const ColoredBox(color: Color(0xffffc875)),
                    ),
                  FractionallySizedBox(
                    key: ValueKey(mine ? 'player-health' : 'opponent-health'),
                    alignment: Alignment.centerLeft,
                    widthFactor: fill,
                    child: ColoredBox(
                      color: fill < .25
                          ? coral
                          : fill < .5
                          ? gold
                          : const Color(0xff63db90),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              label('HP', size: 10, color: muted),
              gap(5),
              label('${hp.round()} / ${m.maxHp}', size: 11),
              gap(3),
              Expanded(
                child: FittedBox(
                  alignment: Alignment.centerRight,
                  fit: BoxFit.scaleDown,
                  child: types(m.types),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(child: label(m.trait, size: 10, color: mint)),
              label(tr('스피드 {0}', [m.speed]), size: 10, color: muted),
            ],
          ),
        ],
      ),
      color: const Color(0xee111529),
      stroke: active ? tint : const Color(0x665f79a7),
      pad: 7,
    );
  }

  Widget _battler(
    BattleView view,
    BattleStep? step,
    bool mine,
    double t,
    double reveal,
  ) {
    final acting = step?.player == mine;
    final entry = acting && step?.kind == BattleStepKind.entry;
    final m = entry ? step!.after.side(mine) : view.side(mine);
    final endHp = step?.after.side(mine).hp ?? m.hp;
    final delta = endHp - m.hp;
    final frame = _battleFrame(m.id, mine);
    final height = frame.height;
    final large = rankOf(m.id) > 0;
    final direction = mine ? 1.0 : -1.0;
    final strike = acting && step?.move != null && !step!.move!.targetsSelf;
    final windUp = strike ? math.sin(math.pi * _phase(t, .03, .23)) : 0.0;
    final lunge = strike ? math.sin(math.pi * _phase(t, .18, .47)) : 0.0;
    final hit = _phase(t, .30, .59);
    final recoil = delta < 0 ? math.sin(hit * math.pi * 5) * (1 - hit) : 0.0;
    final fall = endHp == 0 ? _phase(t, .75, .98) : 0.0;
    final appear = entry ? Curves.easeOut.transform(_phase(t, 0, .36)) : 1.0;
    final pulse = acting && step?.move?.targetsSelf == true
        ? math.sin(math.pi * _phase(t, .05, .44))
        : 0.0;
    final travel = mine && frame.width > 96 ? 14 : 21;
    final x =
        direction *
        (lunge * travel -
            windUp * 5 -
            recoil * 8 -
            (1 - appear) * (large ? 10 : 24));
    final y = large
        ? (mine
              ? -2 * (lunge + pulse) + 7 * fall * fall
              : 4 * (lunge - pulse + fall * fall))
        : (mine ? -1 : 1) * lunge * 9 - pulse * 7 + 20 * fall * fall;
    final popup = _phase(t, .32, .90);
    final cx = mine ? 68.0 : 270.0;
    final base = mine ? (large ? 172.0 : 158.0) : (large ? 90.0 : 80.0);
    final toss = mine ? null : step?.toss;
    final visible = toss == null ? 1.0 : toss.targetScale(t);
    Widget portrait = Portrait(
      lib,
      m.id,
      height,
      width: frame.width,
      shiny: m.shiny,
      onGround: true,
    );
    if (reveal < .85) {
      portrait = ColorFiltered(
        colorFilter: ColorFilter.mode(
          const Color(0xff100e20)
              .withValues(alpha: 1 - _phase(reveal, .43, .85)),
          BlendMode.srcATop,
        ),
        child: portrait,
      );
    }
    return Positioned.fill(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: cx - frame.width / 2 + x,
            top: base - height + y,
            child: Opacity(
              opacity: m.hp == 0
                  ? 0
                  : (1 - fall) * appear * visible * _phase(reveal, .08, .30),
              child: Transform.scale(
                scale: visible,
                child: Transform.flip(flipX: mine, child: portrait),
              ),
            ),
          ),
          if (!mine && m.shiny && visible == 1 && reveal == 1)
            Positioned(
              left: cx - 69,
              top: base - height / 2 - 50,
              width: 138,
              height: 100,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: StarBurst(glint, height, compact: true),
                ),
              ),
            ),
          if (delta < 0 && hit > 0 && hit < 1)
            Positioned(
              left: cx - direction * 16 - 16,
              top: base - height * .6 - 16,
              child: Opacity(
                opacity: 1 - hit,
                child: Transform.scale(
                  scale: 0.6 + hit,
                  child: const CustomPaint(
                    size: Size.square(32),
                    painter: HitSpark(),
                  ),
                ),
              ),
            ),
          if (delta != 0 && popup > 0 && popup < 1)
            Positioned(
              left: cx + (mine ? 15 : -62),
              top: base - 56 - Curves.easeOut.transform(popup) * 19,
              child: Opacity(
                opacity: 1 - _phase(popup, .77, 1),
                child: badge(
                  delta < 0 ? '$delta' : '+$delta',
                  color: delta < 0
                      ? const Color(0xffb33749)
                      : const Color(0xff15754c),
                  size: 14,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget replayTurn(List<BattleStep> steps) {
    void finish() {
      if (mounted && identical(turnPlayback, steps)) {
        refresh(() => turnPlayback = null);
      }
    }

    final durations = [
      for (final step in steps) step.toss?.durationMs ?? _beatMs,
    ];
    final total = durations.reduce((a, b) => a + b);
    return TweenAnimationBuilder<double>(
      key: ObjectKey(steps),
      tween: Tween(begin: 0.0, end: total.toDouble()),
      duration: Duration(milliseconds: total),
      onEnd: finish,
      builder: (_, progress, child) {
        var i = 0;
        var elapsed = progress;
        while (i < steps.length - 1 && elapsed >= durations[i]) {
          elapsed -= durations[i++];
        }
        final t = elapsed / durations[i];
        final current = steps[i];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            battleStage(current.before, step: current, t: t),
            gap(7),
            Row(
              children: [
                label(
                  tr('턴 {0}', [current.before.turn]),
                  size: 12,
                  color: mint,
                ),
                gap(10),
                Expanded(child: bar(progress / total, height: 4, color: mint)),
                gap(10),
                click(
                  SizedBox(
                    height: 31,
                    child: Row(
                      children: [
                        label(tr('건너뛰기'), size: 11, color: muted),
                        const Icon(
                          Icons.fast_forward_rounded,
                          color: muted,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                  finish,
                ),
              ],
            ),
            gap(8),
            if (i > 0) ...[_turnLine(steps[i - 1], 1, past: true), gap(7)],
            _turnLine(current, t),
          ],
        );
      },
    );
  }

  Widget _turnLine(BattleStep step, double t, {bool past = false}) {
    final mine = step.player;
    final actor = step.after.side(mine);
    final hue = mine ? mint : const Color(0xffffba9b);
    final title = switch (step.kind) {
      BattleStepKind.entry => tr('교체'),
      BattleStepKind.ball => tr('볼 던지기'),
      BattleStepKind.item => tr('도구 사용'),
      BattleStepKind.residual => tr('턴 종료 효과'),
      BattleStepKind.action => step.move?.name ?? tr('행동 불가'),
    };
    final deltas = <String>[];
    if (step.kind != BattleStepKind.entry) {
      for (final side in [!mine, mine]) {
        final m = step.after.side(side);
        final n = m.hp - step.before.side(side).hp;
        if (n != 0) {
          deltas.add(
            '${m.name} HP ${n > 0 ? '+' : ''}$n${m.hp == 0 ? tr(' · 기절') : ''}',
          );
        }
      }
    }
    final detail =
        step.toss?.caption(t) ??
        (deltas.isNotEmpty && step.kind != BattleStepKind.residual
            ? deltas.join('  ·  ')
            : step.details.lastOrNull?.replaceAll('−', '-') ??
                  deltas.join('  ·  '));
    return Opacity(
      opacity: past ? .65 : 1,
      child: tile(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                badge(mine ? tr('내 편') : tr('상대'), textColor: hue),
                gap(7),
                Expanded(child: label(actor.name, size: 13)),
                label(title, size: 14, color: hue),
              ],
            ),
            gap(8),
            Opacity(
              opacity: step.toss != null ? 1 : _phase(t, .29, .38),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: label(detail, size: 12, color: const Color(0xffe4e9ff)),
              ),
            ),
          ],
        ),
        stroke: past ? line : hue,
        pad: 11,
      ),
    );
  }
}
