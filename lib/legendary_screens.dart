part of 'main.dart';

String _clueName(Game game, int id) =>
    game.cluesVisible(id) || game.seen.contains(id)
    ? speciesName(id)
    : '#${number(id)}';

String _clueProgress(Game game, int id) {
  final trail = game.legendTrail(id);
  final next = trail.next;
  if (next == null) return tr('단서 완성');
  if ([144, 249, 385, 483, 493].contains(id) && next.timed) {
    final unit = switch (id) {
      144 => tr('깃털'),
      249 => tr('파도'),
      385 => tr('별'),
      483 => tr('시곗바늘'),
      _ => tr('선율'),
    };
    return '$unit ${next.value ~/ 25}/${next.target ~/ 25} · ${next.counter}';
  }
  return '${next.title} · ${next.counter}';
}

extension _LegendaryScreens on _ConsoleState {
  void openLegendList(int r) => refresh(() {
    clueRegion = r;
    page = 'special';
  });
  void openLegendCard(int id) => refresh(() {
    clueReturn = page;
    clueId = id;
    page = 'clue';
  });

  Widget _mapClue() {
    if (g.badges[g.region] >= 6) {
      final board = _Investigation.forRegion(g.region);
      if (board != null && board.showOnMap(g)) {
        return click(
          label('✦ ${board.title}  ›', size: 11, color: gold),
          () => openInvestigation(board.suggest(g)),
          tip: board.title,
        );
      }
      final ids = specials(g.region).where((id) => !g.journal.investigated(id));
      final id =
          ids
              .where(
                (n) => g
                    .legendTrail(n)
                    .steps
                    .any((s) => s.active && !s.done && s.area == g.area),
              )
              .firstOrNull ??
          ids.where(g.canInvestigate).firstOrNull ??
          ids.firstOrNull;
      if (id != null) {
        return click(
          label('✦ ${speciesName(id)}  ›', size: 11, color: gold),
          () => openLegendCard(id),
          tip: tr(_legendScenes[id]!.$1),
        );
      }
    }
    return label(tr('도트에 마우스를 올려 확률 확인'), size: 11, color: muted);
  }

  String _clueStatus(int id) {
    if (g.completed.contains(id)) return tr('완료');
    if ((g.retries[id] ?? 0) > g.last) {
      return tr('{0}분 후', [((g.retries[id]! - g.last) / 60).ceil()]);
    }
    if (g.hasSpecialAccess(id)) {
      return g.specialCost(id) > 0 ? tr('조우권 5장') : tr('무료 도전');
    }
    if (!g.cluesVisible(id)) return tr('배지 6개부터');
    if (g.canInvestigate(id)) return tr('조사하기');
    if (g.legendTrail(id).complete) return tr('단서 완성');
    return tr('단서 보기');
  }

  Widget legendList() {
    final r = clueRegion;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading(tr('특별 조우'), button(tr('돌아가기'), back, height: 29)),
        gap(4),
        if (tab == 3) ...[
          regionRow(r, (next) => refresh(() => clueRegion = next)),
          gap(5),
        ],
        Row(
          children: [
            Expanded(
              child: label(
                tr('{0} · 배지 {1}/8 · 전설 등록 {2}/3', [
                  regions[r],
                  g.badges[r],
                  math.min(3, g.registeredLegends(r)),
                ]),
                size: 12,
                color: mint,
              ),
            ),
            if (_Investigation.forRegion(r) case final board?
                when g.badges[r] >= 6)
              button(
                board.shortTitle,
                () => openInvestigation(board.suggest(g)),
                height: 26,
              ),
          ],
        ),
        gap(7),
        Expanded(
          child: ListView(
            key: PageStorageKey(('legendList', r)),
            padding: EdgeInsets.zero,
            children: [
              for (final id in specials(r))
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: _legendRow(id),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _legendRow(int id) {
    final ready = g.canInvestigate(id) || g.hasSpecialAccess(id);
    final visible = g.cluesVisible(id);
    return click(
      tile(
        Row(
          children: [
            dexPortrait(id, 35, g.caught.contains(id), false),
            gap(8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  label(_clueName(g, id), size: 13),
                  gap(3),
                  label(
                    [
                      rankOf(id) == 2 ? tr('환상') : tr('전설'),
                      if (visible || ready) 'Lv.${g.specialLevel(id)}',
                    ].join(' · '),
                    color: gold,
                    size: 11,
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 113,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  label(_clueStatus(id), color: ready ? gold : mint, size: 12),
                  if (!g.journal.investigated(id) && visible) ...[
                    gap(6),
                    bar(g.legendTrail(id).fraction, color: mint, height: 4),
                  ],
                ],
              ),
            ),
            gap(4),
            const Icon(Icons.chevron_right, size: 16, color: muted),
          ],
        ),
        pad: 9,
      ),
      () => openLegendCard(id),
    );
  }

  Widget _noteText(String text, {Color color = muted}) =>
      Text(text, style: TextStyle(fontSize: 12, color: color, height: 1.35));

  Widget _step(int r, ClueStep step) {
    final area = step.area;
    final show = step.active && !step.done && area != null && g.enemy == null;
    final tint = step.done
        ? const Color(0xff83eaca)
        : step.active
        ? mint
        : muted;
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: tile(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  step.done
                      ? Icons.check_circle
                      : step.active
                      ? Icons.explore_outlined
                      : Icons.lock_outline_rounded,
                  size: 15,
                  color: tint,
                ),
                gap(5),
                Expanded(
                  child: _noteText(
                    step.title,
                    color: step.active ? Colors.white : muted,
                  ),
                ),
                gap(5),
                label(step.counter, size: 11, color: tint),
              ],
            ),
            if (step.timed || step.target > 1) ...[
              gap(6),
              bar(step.value / step.target, color: tint, height: 4),
            ],
            if (step.notes.isNotEmpty) ...[
              gap(5),
              _noteText(step.notes.join(' · ')),
            ],
            if (show) ...[
              gap(5),
              Row(
                children: [
                  Expanded(
                    child: label(
                      step.timed
                          ? tr('남은 시간 {0}분', [step.target - step.value])
                          : habitats[r][area].name,
                      size: 11,
                      color: tint,
                    ),
                  ),
                  button(
                    area > g.badges[r] ? tr('배지 {0}개 필요', [area]) : tr('지역 보기'),
                    area > g.badges[r]
                        ? null
                        : () => act(() {
                            if (g.selectArea(r, area)) {
                              tab = 0;
                              page = 'map';
                            }
                          }),
                    height: 26,
                  ),
                ],
              ),
            ],
          ],
        ),
        pad: 9,
      ),
    );
  }

  Widget legendCard() {
    final id = clueId;
    final r = regionOf(id);
    final visible = g.cluesVisible(id);
    final quest = g.legendTrail(id);
    final investigated = g.journal.investigated(id);
    final canStudy = g.canInvestigate(id);
    final access = g.hasSpecialAccess(id);
    final done = g.completed.contains(id);
    final name = _clueName(g, id);
    final scene = _legendScenes[id]!;
    final board = _Investigation.forSpecies(id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading(
          tr('전설 단서'),
          Row(
            children: [
              if (board != null && visible && !canStudy) ...[
                button(
                  investigated ? tr('다시 보기') : board.shortTitle,
                  () => openInvestigation(id),
                  height: 29,
                ),
                gap(5),
              ],
              button(tr('돌아가기'), back, height: 29),
            ],
          ),
        ),
        gap(5),
        tile(
          Row(
            children: [
              dexPortrait(id, 46, g.caught.contains(id), false),
              gap(8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    label(
                      '$name  ·  ${regions[r]}  ·  Lv.${g.specialLevel(id)}',
                      color: gold,
                      size: 14,
                    ),
                    gap(4),
                    _noteText(
                      !visible
                          ? tr('배지 6개부터 첫 단서가 보여.')
                          : tr(investigated ? scene.$2 : scene.$1),
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ],
          ),
          pad: 9,
          stroke: investigated ? gold : line,
        ),
        gap(6),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            key: ValueKey((id, investigated)),
            children: [
              _noteText(
                [
                  tr('배지 {0} / 8', [g.badges[r]]),
                  if (rankOf(id) == 2)
                    tr('이 지방 전설 등록 {0}/3종', [
                      math.min(3, g.registeredLegends(r)),
                    ]),
                  if (!done)
                    g.specialCost(id) == 0 ? tr('무료 도전') : tr('조우권 5장'),
                ].join(' · '),
                color: mint,
              ),
              if (g.journal.inherited(id) && !investigated)
                _noteText(tr('기존에 열린 조우야. 단서는 따로 모을 수 있어.'), color: gold),
              if (visible && !investigated) ...[
                gap(4),
                _noteText(_clueProgress(g, id), color: gold),
              ],
              gap(6),
              for (final step in quest.steps) _step(r, step),
              if (id == 380) _noteText(tr('현재 파트너 기준 · 진화해도 같은 개체로 인정해.')),
              if (g.journal.origin case final location?)
                _noteText(tr('일시 정지한 탐험은 {0}에서 시작한 파티로 기록돼.', [location])),
              if (!investigated)
                _noteText(tr('완료한 탐험만 누적돼. 잠긴 단계는 다음 탐험부터 진행해.')),
              if (id == 482 && g.enemy == null)
                button(
                  tr('체육관'),
                  () => act(() {
                    if (r != g.region) g.selectArea(r, 0);
                    openGyms();
                  }),
                  height: 29,
                ),
            ],
          ),
        ),
        gap(6),
        Row(
          children: [
            Expanded(child: button(tr('나중에'), back, height: 34)),
            if (canStudy) ...[
              gap(6),
              Expanded(
                child: button(
                  tr('조사하기'),
                  () {
                    if (board == null) {
                      recordInvestigation(id);
                    } else {
                      openInvestigation(id);
                    }
                  },
                  primary: true,
                  height: 34,
                ),
              ),
            ],
            if (access || !canStudy) ...[
              gap(6),
              Expanded(
                child: button(
                  !access
                      ? tr('잠김')
                      : g.wiped && !done
                      ? tr('센터로 이동')
                      : _clueStatus(id),
                  !access || done || g.enemy != null
                      ? null
                      : g.wiped
                      ? () => go(5)
                      : !g.canTravelToChallenge(id)
                      ? null
                      : () => act(() {
                          if (g.region != r) g.selectArea(r, 0);
                          g.encounter(target: id);
                          if (g.enemy != null) {
                            tab = 4;
                            page = '';
                          }
                        }),
                  primary: access && !done,
                  height: 34,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
