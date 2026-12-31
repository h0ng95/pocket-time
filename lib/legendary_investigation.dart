part of 'main.dart';

enum _Investigation {
  paths([243, 244, 245], '불탄탑 추적 지도', '추적 지도'),
  seals([377, 378, 379], '송화산의 세 봉인', '비석'),
  mirror([487], '뒤집힌 귀혼동굴', '반전 지도');

  const _Investigation(this.ids, this._title, this._short);
  final List<int> ids;
  final String _title, _short;
  String get title => tr(_title);
  String get shortTitle => tr(_short);
  static _Investigation? forRegion(int region) =>
      values.where((b) => regionOf(b.ids.first) == region).firstOrNull;
  static _Investigation? forSpecies(int id) =>
      values.where((b) => b.ids.contains(id)).firstOrNull;

  bool showOnMap(Game g) =>
      !ids.every(g.journal.investigated) &&
      switch (this) {
        paths => g.legendTrail(ids.first).steps.first.done,
        seals => g.area == 6,
        mirror => g.area == 7,
      };

  int suggest(Game g) =>
      ids.where(g.canInvestigate).firstOrNull ??
      ids
          .where(
            (n) =>
                !g.journal.investigated(n) &&
                g.legendTrail(n).next?.area == g.area,
          )
          .firstOrNull ??
      ids.where((n) => !g.journal.investigated(n)).firstOrNull ??
      ids.first;
}

extension _InvestigationScreens on _ConsoleState {
  void openInvestigation(int id) => refresh(() {
    investigationReturn = page;
    if (page != 'clue') clueReturn = page;
    clueId = id;
    page = 'investigation';
  });

  bool recordInvestigation(int id) {
    saveDecision((save) => g.investigate(id, persist: save));
    return g.journal.investigated(id);
  }

  Widget investigationScreen() => _InvestigationBoard(
    game: g,
    initial: clueId,
    back: back,
    replay: investigationReturn == 'clue' && g.journal.investigated(clueId),
    finish: recordInvestigation,
    showCard: (n) => refresh(() {
      clueId = n;
      page = 'clue';
    }),
    travel: (r, a) => act(() {
      if (g.enemy == null && g.selectArea(r, a)) {
        tab = 0;
        page = 'map';
      }
    }),
  );
}

// Only the investigation itself is persistent. Inspecting, replaying and
// switching routes never consume a ticket or change the expedition clock.
class _InvestigationBoard extends StatefulWidget {
  const _InvestigationBoard({
    required this.game,
    required this.initial,
    required this.back,
    required this.replay,
    required this.finish,
    required this.showCard,
    required this.travel,
  });
  final Game game;
  final int initial;
  final bool replay;
  final VoidCallback back;
  final bool Function(int) finish;
  final ValueChanged<int> showCard;
  final void Function(int, int) travel;
  @override
  State<_InvestigationBoard> createState() => _InvestigationBoardState();
}

class _InvestigationBoardState extends State<_InvestigationBoard> {
  late int id = widget.initial;
  late final board = _Investigation.forSpecies(widget.initial)!;
  // Optional gestures are local to each slot. Dropping one cannot undo a
  // completed seal or affect any of the other investigations.
  final stages = <int, int>{};
  late final revealed = {
    for (final n in board.ids)
      if (g.journal.investigated(n) && !(widget.replay && widget.initial == n))
        n,
  };
  Game get g => widget.game;
  int get stage => stages[id] ?? 0;
  bool get finished => revealed.contains(id);
  bool get available => g.canInvestigate(id) || g.journal.investigated(id);
  int get index => board.ids.indexOf(id);
  Color get color => switch (board) {
    _Investigation.paths => routeColors[index],
    _Investigation.seals => sealColors[index],
    _Investigation.mirror => const Color(0xffe3afff),
  };

  void _choose(int n) {
    if (id != n) setState(() => id = n);
  }

  void _finish({bool skip = false}) {
    if (!available || finished) return;
    if (!g.journal.investigated(id) && !widget.finish(id)) return;
    if (skip) {
      widget.showCard(id);
    } else {
      setState(() => revealed.add(id));
    }
  }

  void _interact() {
    if (!available || finished) return;
    if ((id == 378 && stage == 0) || (id == 379 && stage < 2)) {
      setState(() => stages[id] = stage + 1);
    } else {
      _finish();
    }
  }

  String get _action => switch (id) {
    243 => tr('번개 자국 잇기'),
    244 => tr('발자국 조사'),
    245 => tr('수면 살펴보기'),
    377 => tr('석판 끼우기'),
    378 => stage == 0 ? tr('석판 뒤집기') : tr('석판 끼우기'),
    379 => tr('쇳조각 맞추기 {0}/3', [stage + 1]),
    _ => tr('출구 누르기'),
  };

  Widget _primary(ClueStep? next) {
    if (finished) {
      return button(
        tr('조사 카드'),
        () => widget.showCard(id),
        primary: true,
        height: 34,
      );
    }
    if (available) return button(_action, _interact, primary: true, height: 34);
    if (next == null) return button(tr('배지 {0}개 필요', [8]), null, height: 34);
    final a = next.area;
    if (a == null) {
      return button(tr('조건 확인'), () => widget.showCard(id), height: 34);
    }
    final r = regionOf(id);
    final locked = a > g.badges[r];
    return button(
      locked ? tr('배지 {0}개 필요', [a]) : tr('지역 보기'),
      locked || g.enemy != null ? null : () => widget.travel(r, a),
      height: 34,
      primary: !locked,
    );
  }

  @override
  Widget build(BuildContext context) {
    final trail = g.legendTrail(id);
    final active = available && !finished;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading(board.title, button(tr('돌아가기'), widget.back, height: 29)),
        gap(5),
        Expanded(
          child: switch (board) {
            _Investigation.paths => _routes(trail),
            _Investigation.seals => _tablets(trail),
            _Investigation.mirror => _mirrorMap(trail),
          },
        ),
        gap(5),
        Row(
          children: [
            Expanded(
              child: button(
                active
                    ? tr('건너뛰기')
                    : finished
                    ? tr('다시 보기')
                    : tr('나중에'),
                active
                    ? () => _finish(skip: true)
                    : finished
                    ? () => setState(() {
                        revealed.remove(id);
                        stages.remove(id);
                      })
                    : widget.back,
                height: 34,
              ),
            ),
            gap(6),
            Expanded(child: _primary(trail.next)),
          ],
        ),
      ],
    );
  }

  Widget _hint(String instruction) {
    final text = Text(
      finished ? tr(_legendScenes[id]!.$2) : instruction,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.32,
        color: finished ? color : Colors.white,
      ),
    );
    return Container(
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(width: 3, color: color)),
      ),
      // Keep the atlas stationary when a different trail is selected.
      child: board == _Investigation.paths
          ? SizedBox(
              height: 16,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: text,
              ),
            )
          : text,
    );
  }

  Widget _painting(
    CustomPainter Function(double) painter, {
    required String description,
    Widget? background,
  }) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: description,
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ?background,
            TweenAnimationBuilder<double>(
              key: ValueKey((id, stage, finished)),
              tween: Tween(begin: reduce ? 1.0 : 0.0, end: 1.0),
              duration: reduce || (board == _Investigation.paths && !finished)
                  ? Duration.zero
                  : const Duration(milliseconds: 760),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) =>
                  CustomPaint(size: Size.infinite, painter: painter(value)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stops(List<ClueStep> steps) {
    return SizedBox(
      height: 60,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            top: 8,
            left: 0,
            right: 0,
            child: FractionallySizedBox(
              widthFactor: 1 - 1 / steps.length,
              child: Row(
                children: [
                  for (final s in steps.skip(1))
                    Expanded(
                      child: bar(s.value / s.target, height: 3, color: color),
                    ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              for (final (i, s) in steps.indexed)
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: s.done ? color : raised,
                          border: Border.all(
                            color: s.active ? color : line,
                            width: 1.5,
                          ),
                        ),
                        child: label(
                          '${i + 1}',
                          size: 11,
                          color: s.done
                              ? ink
                              : s.active
                              ? color
                              : muted,
                        ),
                      ),
                      gap(3),
                      label(
                        s.title,
                        size: 12,
                        color: s.active ? Colors.white : muted,
                      ),
                      gap(2),
                      label(
                        s.counter,
                        size: 11,
                        color: s.active && !s.done ? color : muted,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _routes(LegendTrail trail) {
    final unlocked = trail.steps.first.done;
    final suggestion = trail.next;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 5,
          children: [
            for (final (i, n) in board.ids.indexed)
              Expanded(
                child: click(
                  Container(
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: n == id
                          ? routeColors[i].withValues(alpha: .18)
                          : panel,
                      border: Border.all(
                        color: n == id ? routeColors[i] : line,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          [
                            Icons.bolt,
                            Icons.local_fire_department,
                            Icons.water_drop,
                          ][i],
                          color: routeColors[i],
                          size: 15,
                        ),
                        gap(3),
                        Flexible(
                          child: label(
                            speciesName(n),
                            size: 12,
                            color: n == id ? routeColors[i] : Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  () => _choose(n),
                ),
              ),
          ],
        ),
        gap(6),
        Expanded(
          child: _painting(
            (t) => JohtoPaths(
              index: index,
              destination: (suggestion ?? trail.steps.last).area!,
              time: t,
              finished: finished,
            ),
            background: const RepaintBoundary(
              child: CustomPaint(painter: JohtoTerrain()),
            ),
            description: trail.steps
                .map((s) => '${s.title} ${s.counter}')
                .join(' → '),
          ),
        ),
        gap(5),
        _stops(trail.steps),
        gap(5),
        _hint(
          !unlocked
              ? tr('불탄탑 25분을 마치면 세 갈래 길이 열려.')
              : suggestion != null
              ? tr('다음 목적지 · {0}에서 {1}분 더', [
                  suggestion.title,
                  suggestion.target - suggestion.value,
                ])
              : available
              ? tr(_legendScenes[id]!.$1)
              : tr('단서를 모았어. 이 지방 배지 8개가 필요해.'),
        ),
      ],
    );
  }

  Widget _tablets(LegendTrail trail) {
    final steps = [for (final n in board.ids) g.legendTrail(n).steps.single];
    final step = trail.steps.single;
    final place = habitats[2][step.area!].name;
    final hint = !step.done
        ? tr('{0}에서 {1}분 더', [place, step.target - step.value])
        : !available
        ? tr('단서를 모았어. 이 지방 배지 8개가 필요해.')
        : switch (id) {
            377 => tr('바위 문양이 있는 홈에 석판을 끼워 봐.'),
            378 =>
              stage == 0 ? tr('서리 낀 석판을 뒤집어 봐.') : tr('눈꽃이 나타났어. 석판을 홈에 끼워 봐.'),
            _ => tr('흩어진 쇳조각 세 개를 모아 문양을 맞춰 봐.'),
          };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              _painting(
                (t) => PyreMonument(
                  index: index,
                  time: t,
                  stage: stage,
                  solved: [for (final n in board.ids) revealed.contains(n)],
                  collected: [for (final s in steps) s.done],
                ),
                description: tr('송화산의 세 봉인'),
              ),
              Row(
                children: [
                  for (final (i, n) in board.ids.indexed)
                    Expanded(
                      child: click(
                        Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (revealed.contains(n))
                              const Icon(
                                Icons.check_circle_rounded,
                                color: gold,
                                size: 15,
                              ),
                            label(
                              speciesName(n),
                              color: sealColors[i],
                              size: 12,
                            ),
                            gap(5),
                            label(
                              [term('바위'), tr('타입 무관'), term('강철')][i],
                              size: 11,
                              color: Colors.white,
                            ),
                            gap(3),
                            label(steps[i].counter, size: 11, color: mint),
                            gap(12),
                          ],
                        ),
                        () => id != n ? _choose(n) : _interact(),
                        tip: steps[i].title,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        gap(7),
        Row(
          children: [
            Expanded(child: label(step.title, size: 13, color: color)),
            label(step.counter, size: 12, color: color),
          ],
        ),
        gap(6),
        bar(step.value / step.target, height: 5, color: color),
        gap(8),
        _hint(hint),
      ],
    );
  }

  Widget _mirrorMap(LegendTrail trail) {
    final last = trail.steps.last;
    final open = available && !finished;
    final where = habitats[3];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              _painting(
                (t) => RiftAtlas(time: t, opened: finished),
                description: board.title,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(9, 8, 9, 8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const SizedBox(width: 52),
                        Expanded(
                          child: label(speciesName(id), color: color, size: 14),
                        ),
                        label(last.counter, size: 12, color: color),
                      ],
                    ),
                    gap(6),
                    Row(
                      children: [
                        const SizedBox(width: 52),
                        for (final n in [483, 484]) ...[
                          Icon(
                            g.caught.contains(n)
                                ? Icons.check_circle
                                : Icons.lock_outline_rounded,
                            color: g.caught.contains(n) ? mint : muted,
                            size: 13,
                          ),
                          gap(3),
                          Expanded(child: label(speciesName(n), size: 11)),
                        ],
                      ],
                    ),
                    const Spacer(),
                    // Only the positions are mirrored. Text stays readable and the
                    // actual destination is always the canonical area from the trail.
                    for (int row = 0; row < 3; row++) ...[
                      Row(
                        spacing: 4,
                        children: [
                          for (int col = 2; col >= 0; col--)
                            Expanded(
                              child: _location(
                                where[row * 3 + col],
                                row * 3 + col == last.area,
                              ),
                            ),
                        ],
                      ),
                      gap(4),
                    ],
                    const Spacer(),
                    Row(
                      mainAxisAlignment: finished
                          ? MainAxisAlignment.start
                          : MainAxisAlignment.end,
                      children: [
                        SizedBox(
                          width: 106,
                          child: button(
                            finished ? tr('입구') : tr('출구'),
                            finished
                                ? () => widget.showCard(id)
                                : open
                                ? _interact
                                : null,
                            height: 31,
                            icon: finished
                                ? Icons.arrow_back
                                : Icons.arrow_forward,
                            accent: finished ? blue : const Color(0xff613b94),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        gap(7),
        _hint(
          !last.active
              ? tr('디아루가와 펄기아를 모두 등록해.')
              : !last.done
              ? tr('{0}에서 {1}분 더', [
                  where[last.area!].name,
                  last.target - last.value,
                ])
              : open
              ? tr('시계가 거꾸로 돈다. 지도에서 출구를 눌러 봐.')
              : tr('단서를 모았어. 이 지방 배지 8개가 필요해.'),
        ),
      ],
    );
  }

  Widget _location(Habitat place, bool target) => Container(
    height: 31,
    alignment: Alignment.center,
    padding: const EdgeInsets.symmetric(horizontal: 3),
    decoration: BoxDecoration(
      color: target ? const Color(0xff563978) : const Color(0xed1a1831),
      border: Border.all(color: target ? color : const Color(0xff564470)),
      borderRadius: BorderRadius.circular(6),
    ),
    child: label(place.name, size: 11, color: target ? Colors.white : mint),
  );
}
