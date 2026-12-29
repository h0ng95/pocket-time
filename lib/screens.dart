part of 'main.dart';

extension _Screens on _ConsoleState {
  Widget memberRow(
    Member m, {
    bool star = false,
    bool chosen = false,
    VoidCallback? tap,
  }) {
    final ready = g.readyEvolutions(m).isNotEmpty;
    final hasNotice = m.moves.hasNew || m.status != Status.healthy;
    final view = tile(
      Row(
        children: [
          SizedBox.square(
            dimension: 43,
            child: Center(
              child: Portrait(lib, m.id, 36, icon: true, shiny: m.shiny),
            ),
          ),
          gap(8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 6,
                          children: [
                            label(m.name),
                            label('Lv.${m.level}', size: 11, color: muted),
                            if (ready)
                              badge(
                                tr('진화 가능'),
                                color: const Color(0xff173e34),
                                textColor: const Color(0xff80edb1),
                                size: 10,
                              ),
                          ],
                        ),
                      ),
                    ),
                    gap(5),
                    if (star)
                      badge(tr('★ 파트너'), textColor: gold, size: 10)
                    else
                      types(catalog[m.id].types, endPadding: 0),
                  ],
                ),
                if (hasNotice)
                  SizedBox(
                    height: 11,
                    child: Row(
                      spacing: 8,
                      children: [
                        if (m.moves.hasNew)
                          label(tr('새 기술'), size: 10, color: gold),
                        if (m.status != Status.healthy)
                          label(m.status.label, size: 10, color: red),
                      ],
                    ),
                  )
                else
                  gap(5),
                Row(
                  children: [
                    Expanded(child: bar(m.hp / m.maxHp)),
                    gap(8),
                    SizedBox(
                      width: 68,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: label('${m.hp} / ${m.maxHp}', size: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          gap(),
          if (tap != null)
            const Icon(Icons.chevron_right, size: 16, color: muted)
          else
            const SizedBox(width: 16),
        ],
      ),
      pad: 5,
      stroke: chosen ? mint : Colors.transparent,
      gradient: chosen
          ? const LinearGradient(colors: [Color(0xff343769), Color(0xff272743)])
          : null,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: tap == null ? view : click(view, tap),
    );
  }

  Widget party() {
    if (page == 'equipment') return equipment(g.party[partySlot]);
    if (page == 'moves') return moveManager(g.party[partySlot]);
    if (page == 'replaceMove') return movePicker(g.party[partySlot]);
    if (page == 'storage') return boxView();
    if (page == 'stored') return stats(boxed, stored: true);
    if (page == 'compare') return compareMembers();
    if (page == 'release') return releaseView();
    if (page == 'branches') return branches(g.party[partySlot]);
    if (page == 'evolve') return evolutionPreview(g.party[partySlot]);
    if (page == 'detail') return stats(g.party[partySlot]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading(
          tr('내 파티   {0} / 6', [g.party.length]),
          button(tr('보관함  ›'), () => sub('storage'), height: 29),
        ),
        gap(4),
        Expanded(
          child: ListView(
            children: [
              for (final (i, m) in g.party.indexed)
                memberRow(
                  m,
                  star: i == 0,
                  chosen: i == 0,
                  tap: () => refresh(() {
                    partySlot = i;
                    page = 'detail';
                  }),
                ),
              for (int i = g.party.length; i < 6; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: click(
                    tile(
                      SizedBox(
                        height: 43,
                        child: Center(
                          child: label(tr('＋  야생 조우'), color: muted, size: 12),
                        ),
                      ),
                      pad: 5,
                      color: ink,
                      stroke: line,
                    ),
                    () => go(4),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget center() => _Clinic(
    game: g,
    library: lib,
    onHeal: () => act(g.heal),
    openBox: () => go(2, 'storage'),
  );

  Widget scene(int opponent, bool light) => Container(
    height: 196,
    decoration: BoxDecoration(
      border: Border.all(color: const Color(0xff667aab)),
      borderRadius: BorderRadius.circular(12),
    ),
    clipBehavior: Clip.antiAlias,
    child: CustomPaint(
      painter: const Meadow(),
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 57,
            child: Center(
              child: Portrait(
                lib,
                opponent,
                battleSize(opponent),
                shiny: light,
                onGround: true,
              ),
            ),
          ),
          if (light)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: StarBurst(glint, battleSize(opponent)),
                ),
              ),
            ),
          Positioned(
            left: 9,
            top: 7,
            child: tile(
              label(speciesName(opponent), size: 13),
              pad: 7,
              color: const Color(0xda0d1330),
            ),
          ),
        ],
      ),
    ),
  );
  Widget battleInfo() {
    final field = g.field;
    Widget sideCard(Member m, BattleSide side, bool opponent) {
      final effects = [
        if (m.held != null) m.held!.label,
        if (opponent && g.match?.item != null) g.match!.item!.label,
        if (m.status != Status.healthy) m.status.label,
        ...side.labels,
      ];
      return tile(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                label(
                  opponent ? tr('상대') : tr('우리'),
                  size: 11,
                  color: opponent ? coral : mint,
                ),
                gap(8),
                Expanded(child: label(m.name, size: 13)),
                label(
                  tr('스피드 {0}', [g.battleSpeed(opponent)]),
                  size: 11,
                  color: muted,
                ),
              ],
            ),
            gap(7),
            Wrap(
              spacing: 6,
              runSpacing: 5,
              children: [
                badge(
                  side.active.has(Effect.suppression)
                      ? tr('특성 봉인')
                      : (side.copied ?? m.ability).displayName,
                  textColor: mint,
                ),
                for (final text in effects) badge(text, textColor: gold),
              ],
            ),
          ],
        ),
        pad: 10,
      );
    }

    return Column(
      children: [
        heading(tr('배틀 상황'), button(tr('돌아가기'), back, height: 29)),
        gap(),
        Expanded(
          child: ListView(
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 5,
                children: [
                  badge(tr('턴 {0}', [g.turn]), textColor: mint),
                  badge(field.forecast, textColor: gold),
                  for (final effect in field.global.labels) badge(effect),
                ],
              ),
              gap(10),
              if (g.match case final match?) ...[
                label(
                  tr('{0} 관장  ·  {1}', [
                    match.leader.name,
                    match.leader.tactic,
                  ]),
                  size: 11,
                  color: mint,
                ),
                gap(),
              ],
              sideCard(g.enemy!, field.opponent, true),
              gap(7),
              sideCard(g.party[g.active], field.player, false),
              gap(14),
              label(
                g.turn == 1 ? tr('등장 기록') : tr('지난 턴 기록'),
                size: 13,
                color: mint,
              ),
              gap(6),
              tile(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final entry
                        in field.log.isEmpty ? [g.message] : field.log)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: label(entry.replaceAll('−', '-'), size: 12),
                      ),
                  ],
                ),
                pad: 9,
                color: ink,
                stroke: line,
              ),
            ],
          ),
        ),
      ],
    );
  }

  String get _ticketHint {
    if (g.tickets > Game.ticketCap) {
      return tr('   ·   {0}장 미만부터 적립', [Game.ticketCap]);
    }
    if (g.ticketsFull) return '';
    if (g.exploring) {
      return tr('   ·   다음 {0}', [
        clockText(Game.ticketInterval - g.ticketTime),
      ]);
    }
    return g.exploration == ExplorationState.paused
        ? tr('   ·   탐험 일시 정지')
        : tr('   ·   탐험 20분마다 1장');
  }

  Widget battle() {
    if (turnPlayback case final steps?) return replayTurn(steps);
    final foe = g.enemy;
    if (foe == null) {
      if (page == 'gyms') return gymPreview();
      if (page == 'badges') return badgeCase();
      if (page == 'badgeArt') return badgeEditor();
      if (page == 'roster') return gymRoster();
      if (page == 'lineup') return gymLineup();
      if (page == 'gymResult' && g.gymResult != null) {
        return gymResult(g.gymResult!);
      }
      if (page == 'research') return research();
      if (page == 'special') {
        return Column(
          children: [
            heading(tr('특별 조우'), button(tr('돌아가기'), back, height: 29)),
            gap(),
            label(tr('배지 8개 달성 후 전설 3종을 등록하면 환상 해금'), size: 12, color: muted),
            gap(12),
            Expanded(
              child: ListView(
                children: [
                  for (final i in specials(g.region))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: tile(
                        Row(
                          children: [
                            if (g.unlocked(i) || g.seen.contains(i))
                              Portrait(lib, i, 36)
                            else
                              const Icon(
                                Icons.lock_outline_rounded,
                                color: muted,
                                size: 28,
                              ),
                            gap(),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  label(
                                    g.unlocked(i) || g.seen.contains(i)
                                        ? speciesName(i)
                                        : '???',
                                  ),
                                  label(
                                    [
                                      rankOf(i) == 2 ? tr('환상') : tr('전설'),
                                      if (g.unlocked(i) &&
                                          !g.completed.contains(i))
                                        'Lv.${g.specialLevel(i)}',
                                    ].join(' · '),
                                    color: gold,
                                    size: 12,
                                  ),
                                ],
                              ),
                            ),
                            button(
                              g.completed.contains(i)
                                  ? tr('완료')
                                  : !g.unlocked(i)
                                  ? tr('잠김')
                                  : (g.retries[i] ?? 0) > g.last
                                  ? tr('{0}분 후', [
                                      ((g.retries[i]! - g.last) / 60).ceil(),
                                    ])
                                  : g.specialCost(i) > 0
                                  ? tr('조우권 5장')
                                  : tr('무료 도전'),
                              g.canChallenge(i)
                                  ? () => act(() {
                                      g.encounter(target: i);
                                      page = '';
                                    })
                                  : null,
                            ),
                          ],
                        ),
                        pad: 9,
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          heading(
            '${regions[g.region]}  ·  ${g.habitat.name}',
            badge(tr('배지  {0} / 8', [g.badges[g.region]]), textColor: gold),
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.catching_pokemon_rounded, size: 46, color: mint),
              gap(10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  label(tr('일반 야생'), size: 12, color: muted),
                  label(wildLevelText, size: 18, color: mint),
                ],
              ),
            ],
          ),
          gap(10),
          if (g.gymResult?.leader.region == g.region)
            click(
              Center(child: label('${g.message}  ›', size: 14, color: mint)),
              () => sub('gymResult'),
              tip: tr('지난 관장전 결과'),
            )
          else
            Center(
              child: label(
                g.wiped
                    ? tr('파티가 모두 지쳤어.')
                    : g.message.isEmpty
                    ? tr('야생 포켓몬을 만나러 가자!')
                    : g.message,
                size: 14,
              ),
            ),
          gap(8),
          Center(
            child: label(
              tr('조우권  {0}', [ticketCount]) + _ticketHint,
              size: 12,
              color: muted,
            ),
          ),
          gap(14),
          Center(
            child: SizedBox(
              width: 226,
              child: button(
                g.wiped
                    ? tr('센터로 이동')
                    : g.free
                    ? tr('첫 야생 조우  ·  무료')
                    : tr('야생 조우  ·  조우권 1장'),
                g.wiped
                    ? () => go(5)
                    : g.canMeet
                    ? () => act(g.encounter)
                    : null,
                primary: true,
                accent: green,
              ),
            ),
          ),
          const Spacer(),
          tile(
            Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: button(
                        g.badges[g.region] == 8
                            ? tr('체육관  ·  재대결')
                            : tr('체육관  ·  {0}번째 관장', [g.badges[g.region] + 1]),
                        () => openGyms(),
                        height: 34,
                      ),
                    ),
                    gap(),
                    Expanded(
                      child: button(
                        tr('전설 · 환상 조우'),
                        () => sub('special'),
                        height: 34,
                      ),
                    ),
                  ],
                ),
                gap(),
                Row(
                  children: [
                    Expanded(
                      child: button(
                        tr('지역 변경'),
                        () => go(0, 'map'),
                        height: 32,
                      ),
                    ),
                    gap(),
                    Expanded(
                      child: button(
                        tr('연구소'),
                        () => sub('research'),
                        height: 32,
                      ),
                    ),
                    gap(),
                    Expanded(child: button(tr('센터'), () => go(5), height: 32)),
                  ],
                ),
              ],
            ),
            pad: 9,
          ),
        ],
      );
    }
    if (page == 'teams' && g.gym) return gymTeams();
    if (page == 'battleInfo') return battleInfo();
    if (page == 'switch') {
      return Column(
        children: [
          heading(tr('교체할 친구'), button(tr('돌아가기'), back, height: 29)),
          gap(),
          Expanded(
            child: ListView(
              children: [
                for (final i in g.combatSlots)
                  memberRow(
                    g.party[i],
                    chosen: g.active == i,
                    tap: g.party[i].hp == 0 || i == g.active
                        ? null
                        : () => playTurn(() {
                            g.switchTo(i);
                            page = '';
                          }),
                  ),
              ],
            ),
          ),
        ],
      );
    }
    final mine = g.party[g.active];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        battleStage(BattleView(g)),
        gap(7),
        tile(
          Row(
            children: [
              label(tr('턴 {0}', [g.turn]), size: 11, color: mint),
              gap(9),
              Expanded(
                child: click(
                  Align(
                    alignment: Alignment.centerLeft,
                    child: label(
                      moveDex[g.field.opponent.pending]?.charge == true
                          ? tr('상대 {0} 준비 중', [
                              moveDex[g.field.opponent.pending]!.name,
                            ])
                          : g.message.replaceAll('−', '-'),
                      size: 12,
                    ),
                  ),
                  () => sub('battleInfo'),
                  tip: g.message.replaceAll('−', '-'),
                ),
              ),
              if (page != 'balls' && g.needsStruggle)
                click(
                  label(tr('발버둥'), color: gold, size: 12),
                  () => playTurn(g.useStruggle),
                  tip: tr('공격 기술이 없을 때 사용 · 무속성 위력 50 · 최대 HP의 ¼ 반동'),
                ),
              gap(6),
              click(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    label(
                      g.field.weather == Weather.clear
                          ? tr('상세')
                          : g.field.forecast,
                      size: 11,
                      color: mint,
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: mint,
                      size: 15,
                    ),
                  ],
                ),
                () => sub('battleInfo'),
                tip: tr('배틀 상황과 턴 기록'),
              ),
            ],
          ),
          color: ink,
          stroke: line,
          pad: 8,
        ),
        gap(8),
        if (page == 'balls') ...[
          for (final (i, v) in ballNames.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: click(
                tile(
                  Row(
                    children: [
                      BallIcon(i, size: 20),
                      gap(7),
                      Flexible(flex: 2, child: label(v, size: 13)),
                      gap(7),
                      label('×${g.balls[i]}', color: muted, size: 12),
                      const Spacer(),
                      if (foe.status != Status.healthy)
                        label(
                          '${foe.status.label}  ×${CaptureOdds.statusTenths(foe.status) / 10}  ',
                          size: 10,
                          color: mint,
                        ),
                      label(
                        tr('포획 {0}', [g.capture(i).percent]),
                        color: gold,
                        size: 12,
                      ),
                      gap(6),
                      Icon(
                        selectedBall == i
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: selectedBall == i ? mint : muted,
                        size: 15,
                      ),
                    ],
                  ),
                  pad: 6,
                  color: selectedBall == i ? const Color(0xff30385c) : panel,
                  stroke: selectedBall == i ? mint : line,
                ),
                g.balls[i] > 0 ? () => refresh(() => selectedBall = i) : null,
                tip: tr('종별 수치 {0} · 볼 ×{1} · 상태 ×{2}', [
                  captureRates[foe.id],
                  CaptureOdds.ballTenths[i] / 10,
                  CaptureOdds.statusTenths(foe.status) / 10,
                ]),
              ),
            ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: button(tr('상점'), () => go(1), height: 33),
              ),
              gap(6),
              Expanded(flex: 3, child: button(tr('돌아가기'), back, height: 33)),
              gap(6),
              Expanded(
                flex: 4,
                child: button(
                  selectedBall < 0 ? tr('볼 선택') : tr('던지기'),
                  selectedBall < 0 || g.balls[selectedBall] <= 0
                      ? null
                      : () => playTurn(() {
                          if (page != 'balls' || selectedBall < 0) return;
                          g.toss(selectedBall);
                          selectedBall = -1;
                          page = '';
                        }),
                  height: 33,
                  primary: true,
                ),
              ),
            ],
          ),
        ] else ...[
          if (g.lockedTurn)
            SizedBox(
              height: 114,
              child: tile(
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    label(
                      g.resting
                          ? tr('반동으로 한 턴 쉬어야 해.')
                          : tr('{0} 준비 중', [g.forcedMove!.name]),
                      color: gold,
                    ),
                    gap(12),
                    button(
                      g.resting ? tr('한 턴 쉬기') : tr('기술 이어가기'),
                      () => playTurn(g.continueTurn),
                      primary: true,
                    ),
                  ],
                ),
              ),
            )
          else
            moveGrid(mine, target: foe),
          const Spacer(),
          Row(
            children: [
              Expanded(
                flex: 4,
                child: g.gym
                    ? button(tr('출전 현황'), () => sub('teams'))
                    : button(
                        tr('볼 던지기'),
                        g.lockedTurn ? null : () => sub('balls'),
                        primary: true,
                      ),
              ),
              gap(),
              Expanded(
                flex: 3,
                child: button(
                  tr('교체'),
                  g.canSwitch ? () => sub('switch') : null,
                ),
              ),
              gap(),
              Expanded(
                flex: 3,
                child: button(g.gym ? tr('기권') : tr('도망'), () => act(g.run)),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
