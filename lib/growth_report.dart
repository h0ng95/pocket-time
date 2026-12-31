part of 'main.dart';

class _GrowthReport extends StatefulWidget {
  const _GrowthReport({
    required this.library,
    required this.game,
    required this.header,
    required this.saveError,
    required this.acknowledge,
  });
  final Library library;
  final Game game;
  final Widget header;
  final bool saveError;
  final VoidCallback acknowledge;

  @override
  State<_GrowthReport> createState() => _GrowthReportState();
}

class _GrowthReportState extends State<_GrowthReport> {
  bool details = false;
  bool clues = false;
  Game get game => widget.game;
  ExplorationRewards get rewards => game.rewards;

  @override
  Widget build(BuildContext context) {
    if (rewards.aiWindows.isNotEmpty) {
      return Column(
        children: [
          SizedBox(height: 42, child: widget.header),
          const Spacer(),
          const CircularProgressIndicator(color: mint),
          gap(20),
          label(tr('AI 추가 경험치를 계산하고 있어.'), size: 14),
          gap(6),
          label(tr('기본 탐험 보상은 지급됐어.'), size: 12, color: muted),
          const Spacer(),
        ],
      );
    }
    final usage = rewards.aiUsage;
    final members = game.party;
    final leader = members.first;
    final growth = rewards.growth[leader.serial];
    final order = [
      for (final m in members) ?rewards.growth[m.serial],
      for (final result in rewards.growth.values)
        if (!members.any((m) => m.serial == result.serial)) result,
    ];
    final news = game.journal.news;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: details || clues
              ? 40
              : news.isNotEmpty
              ? (usage == null ? 110 : 90)
              : usage == null
              ? 120
              : 100,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (details || clues)
                const ColoredBox(color: panel)
              else
                const CustomPaint(painter: Meadow()),
              if (!details && !clues) ...[
                Positioned(
                  bottom: 30,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Portrait(
                      widget.library,
                      leader.id,
                      news.isNotEmpty
                          ? (usage == null ? 50 : 30)
                          : usage == null
                          ? 60
                          : 40,
                      shiny: leader.shiny,
                      onGround: true,
                    ),
                  ),
                ),
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 5,
                  child: Center(
                    child: badge(
                      '${leader.name}   ${_level(leader.permanentLevel, growth)}',
                      color: const Color(0xe5101024),
                      textColor: (growth?.levelsGained ?? 0) > 0
                          ? gold
                          : Colors.white,
                      size: 13,
                    ),
                  ),
                ),
              ],
              widget.header,
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: news.isNotEmpty
                ? const EdgeInsets.fromLTRB(15, 4, 15, 9)
                : const EdgeInsets.fromLTRB(15, 10, 15, 14),
            child: Column(
              children: [
                if (!details && !clues && usage != null)
                  _aiSummary(usage, growth?.aiXp ?? 0),
                if (news.isNotEmpty && !details)
                  click(
                    SizedBox(
                      height: 22,
                      child: Row(
                        children: [
                          const Icon(
                            Icons.explore_outlined,
                            size: 15,
                            color: gold,
                          ),
                          gap(4),
                          Expanded(
                            child: label(
                              clues
                                  ? tr('단서 접기')
                                  : news.length == 1
                                  ? '${speciesName(news.first)} · ${_clueProgress(game, news.first)}'
                                  : tr('단서 {0}건 · {1} 외', [
                                      news.length,
                                      speciesName(news.first),
                                    ]),
                              color: gold,
                              size: 11,
                            ),
                          ),
                          Icon(
                            clues ? Icons.expand_less : Icons.expand_more,
                            color: gold,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                    () => setState(() => clues = !clues),
                  ),
                Expanded(
                  child: details
                      ? _partyList(order)
                      : clues
                      ? _findings(news)
                      : _summary(leader, growth),
                ),
                if (widget.saveError)
                  label(tr('저장 실패 · 다시 확인해 줘'), size: 11, color: red)
                else if (!details)
                  label(
                    rewards.partial
                        ? tr('업데이트 이후 적립분 · 완료 보너스 포함')
                        : tr('완료 보너스 {0}pt 포함 · 지급 완료', [game.completionBonus]),
                    size: 11,
                    color: muted,
                  ),
                gap(news.isNotEmpty ? 6 : 9),
                Row(
                  children: [
                    if (order.isNotEmpty) ...[
                      Expanded(
                        child: button(
                          details
                              ? tr('요약 보기')
                              : tr('파티 성장  {0}', [order.length]),
                          () => setState(() {
                            details = !details;
                            clues = false;
                          }),
                          height: 39,
                        ),
                      ),
                      gap(8),
                    ],
                    Expanded(
                      child: button(
                        tr('결과 확인'),
                        widget.acknowledge,
                        primary: true,
                        height: 39,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _findings(List<int> ids) => ListView(
    padding: EdgeInsets.zero,
    children: [
      for (final id in ids)
        Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: tile(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                label(speciesName(id), color: gold, size: 13),
                gap(3),
                Text(
                  tr(_legendScenes[id]!.$1),
                  style: const TextStyle(fontSize: 12),
                ),
                gap(4),
                Text(
                  _clueProgress(game, id),
                  style: const TextStyle(fontSize: 12, color: mint),
                ),
              ],
            ),
            pad: 8,
          ),
        ),
      label(tr('도감에서 단서를 다시 볼 수 있어.'), size: 11, color: muted),
    ],
  );

  Widget _aiSummary(AiUsage usage, int xp) {
    final pct = game.rewards.aiPercent;
    final rate = pct == null ? '' : ' · ${AiUsage.rateLabel(pct)}';
    final info = usage.unavailable == 0
        ? tr('{0}토큰{1}', [digits(usage.total), rate])
        : tr('일부 기록 확인 불가');
    return SizedBox(
      height: 20,
      child: Row(
        children: [
          const Icon(Icons.auto_awesome_rounded, size: 14, color: gold),
          gap(4),
          label(tr('AI 보너스  +{0} EXP', [digits(xp)]), color: gold, size: 12),
          gap(6),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: label(info, color: muted, size: 11),
            ),
          ),
        ],
      ),
    );
  }

  String _level(int level, ExplorationGrowth? result) {
    final gained = result?.levelsGained ?? 0;
    if (gained == 0) return 'Lv.$level';
    if (result!.startLevel + gained != level) {
      return tr('Lv.{0} · 탐험 +{1}', [level, gained]);
    }
    return 'Lv.${level - gained} → Lv.$level';
  }

  Widget _summary(Member m, ExplorationGrowth? result) {
    final day = rewards.completedDay ?? game.today;
    final hint = game.nextEvolutionHint(m);
    final learned = rewards.growth.values.expand((r) => r.learned).toList();
    final others = learned.length - (result?.learned.length ?? 0);
    final tickets = rewards.tickets == 0 && game.ticketsFull
        ? tr('가득 참')
        : tr('+{0}장', [rewards.tickets]);
    Widget prize(IconData icon, Color color, String name, String amount) =>
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: color),
              gap(5),
              label(name, size: 12, color: muted),
              gap(7),
              Flexible(child: label(amount, size: 14, color: color)),
            ],
          ),
        );

    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (result != null)
          _XpMeter(result: result, maxFriendship: m.friendship == 255)
        else if (rewards.hasEarlier)
          _earlier()
        else
          label(tr('이전 탐험의 개체별 기록이 없어.'), color: muted, size: 12),
        if (hint != null) _note(Icons.auto_awesome_rounded, gold, hint),
        if (learned.isNotEmpty)
          _note(
            Icons.bolt_rounded,
            const Color(0xff83eaca),
            (result?.learned.isNotEmpty ?? false)
                ? tr('새 기술  {0}{1}', [
                    moveDex[result!.learned.first]!.name,
                    learned.length > 1
                        ? tr(' 외 {0}개', [learned.length - 1])
                        : "",
                  ])
                : tr('다른 파티원이 새 기술 {0}개를 배웠어.', [others]),
          ),
        if (rewards.hasEarlier && result != null) _earlier(),
        SizedBox(
          height: 40,
          child: tile(
            Row(
              children: [
                prize(
                  Icons.star_rounded,
                  gold,
                  tr('포인트'),
                  '+${digits(rewards.points)}pt',
                ),
                const SizedBox(
                  height: 18,
                  child: VerticalDivider(width: 1, color: line),
                ),
                prize(
                  Icons.confirmation_number_rounded,
                  const Color(0xff87efb3),
                  tr('조우권'),
                  tickets,
                ),
              ],
            ),
            pad: 4,
          ),
        ),
        _GoalMeter(
          minutes: game.focusDays[day] ?? 0,
          goal: game.dailyGoal,
          today: day == game.today,
        ),
      ],
    );
  }

  Widget _note(IconData icon, Color color, String text) => Row(
    children: [
      Icon(icon, color: color, size: 15),
      gap(5),
      Expanded(child: label(text, size: 12, color: color)),
    ],
  );

  Widget _earlier() => label(
    tr('이전 파트너 합계  EXP +{0} · 친밀도 +{1}', [
      digits(rewards.earlierXp),
      rewards.earlierFriendship,
    ]),
    size: 11,
    color: muted,
  );

  Widget _partyList(List<ExplorationGrowth> order) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Row(
          children: [
            Expanded(child: label(tr('파티 성장 기록'), size: 15)),
            label(tr('{0}마리', [order.length]), size: 12, color: muted),
          ],
        ),
        if (rewards.hasEarlier) ...[gap(8), _earlier()],
        if (rewards.aiUsage case final usage?) ...[
          gap(7),
          label(
            tr('Codex  {0}   ·   Claude Code  {1} 토큰', [
              digits(usage.codex),
              digits(usage.claude),
            ]),
            size: 11,
            color: mint,
          ),
          for (final tool in AiTool.values)
            if (usage.unavailable & tool.bit != 0)
              label(
                tr('{0} 로그 확인 필요 · 확인한 수치만 적용', [tool.label]),
                size: 11,
                color: gold,
              ),
        ],
        for (final row in order) ...[gap(8), _member(row)],
      ],
    );
  }

  Widget _member(ExplorationGrowth row) {
    final member = game.party.where((m) => m.serial == row.serial).firstOrNull;
    final role = member == null
        ? tr('이전 멤버')
        : member == game.party.first
        ? tr('파트너')
        : tr('파티');
    final hint = member == null ? null : game.nextEvolutionHint(member);
    return tile(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Portrait(
                widget.library,
                row.species,
                36,
                shiny: row.shiny,
                icon: true,
              ),
              gap(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    label(speciesName(row.species), size: 13),
                    label(
                      tr('{0} · 개체 {1}', [role, number(row.serial)]),
                      size: 10,
                      color: muted,
                    ),
                  ],
                ),
              ),
              label(
                _level(row.endLevel, row),
                color: row.levelsGained > 0 ? gold : mint,
                size: 12,
              ),
            ],
          ),
          gap(6),
          _XpMeter(result: row, maxFriendship: member?.friendship == 255),
          if (row.aiXp > 0) ...[
            gap(6),
            _note(
              Icons.auto_awesome_rounded,
              gold,
              tr('AI 보너스 +{0} EXP 포함', [digits(row.aiXp)]),
            ),
          ],
          if (hint != null) ...[
            gap(7),
            _note(Icons.auto_awesome_rounded, gold, hint),
          ],
          for (final id in row.learned) ...[
            gap(6),
            _note(
              Icons.bolt_rounded,
              const Color(0xff83eaca),
              tr('새 기술  {0}', [moveDex[id]!.name]),
            ),
          ],
        ],
      ),
      pad: 10,
    );
  }
}

class _XpMeter extends StatelessWidget {
  const _XpMeter({required this.result, required this.maxFriendship});
  final ExplorationGrowth result;
  final bool maxFriendship;

  @override
  Widget build(BuildContext context) {
    final xp = result.xp;
    final instant = MediaQuery.disableAnimationsOf(context) || xp == 0;
    Widget meter(double t) {
      final total = result.xpAt(t);
      final maxed = total >= Member.levelCost * 99;
      final portion = maxed
          ? 1.0
          : (total % Member.levelCost) / Member.levelCost;
      return bar(
        portion,
        height: 7,
        color: maxed ? gold : const Color(0xff80acff),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            label(result.aiXp > 0 ? tr('총 EXP') : 'EXP', color: mint, size: 12),
            gap(6),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: label(
                  xp == 0 && result.endLevel == 100
                      ? tr('최대 레벨')
                      : '+${digits(xp)}',
                  size: 14,
                ),
              ),
            ),
            gap(4),
            const Icon(Icons.favorite_rounded, size: 14, color: red),
            gap(4),
            Flexible(child: label(tr('친밀도'), size: 12, color: muted)),
            gap(6),
            label(
              result.friendship > 0
                  ? '+${result.friendship}'
                  : maxFriendship
                  ? tr('최대')
                  : tr('누적 중'),
              size: 12,
              color: red,
            ),
          ],
        ),
        gap(6),
        if (instant)
          meter(1)
        else
          TweenAnimationBuilder<double>(
            key: ObjectKey(result),
            tween: Tween(begin: 0, end: 1),
            curve: Curves.easeInOut,
            duration: Duration(milliseconds: 950 + result.levelsGained * 400),
            builder: (_, t, _) => meter(t),
          ),
      ],
    );
  }
}
