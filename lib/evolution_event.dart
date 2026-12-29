part of 'main.dart';

typedef _EvolutionChoice = ({Member member, List<Evolution> routes});

extension _EvolutionEvent on _ConsoleState {
  // A manual choice is a preview for just this member. It must not replace a
  // saved post-battle or exploration offer, or select another party member.
  _EvolutionChoice? get _currentChoice {
    final offer = g.evolutionOffer;
    return offer == null
        ? partyEvolution
        : (member: offer.member, routes: offer.routes);
  }

  void openPartyEvolution(Member member, {Evolution? route}) {
    if (showingEvent ||
        g.exploring ||
        g.hasResult ||
        g.party[partySlot] != member) {
      return;
    }
    final routes = g.readyEvolutions(member).toList();
    final index = route == null ? 0 : routes.indexOf(route);
    if (routes.isEmpty || index < 0) return;
    refresh(() {
      partyEvolution = (member: member, routes: routes);
      evolutionIndex = index;
      eventShedinja = false;
    });
  }

  // The engine has already committed the turn. Keep its final frames on screen
  // before offering a choice, even on a knockout that cleared the field.
  bool get showingEvolution =>
      turnPlayback == null &&
      (evolutionResult != null || _currentChoice != null);

  void closeEvolutionEvent() {
    if (evolutionResult != null) {
      if (saveError) {
        refresh(persist);
      } else {
        refresh(() => evolutionResult = null);
      }
      return;
    }
    act(() {
      g.postponeEvolution(fromParty: partyEvolution?.member);
      partyEvolution = null;
      evolutionIndex = 0;
      eventShedinja = false;
    });
  }

  void _evolveNow(_EvolutionChoice offer, Evolution route) {
    if (evolutionResult != null ||
        _currentChoice != offer ||
        offer.routes[evolutionIndex] != route) {
      return;
    }
    final m = offer.member;
    final from = m.id;
    act(() {
      if (!g.evolve(m, target: route.target, addShedinja: eventShedinja)) {
        return;
      }
      if (partyEvolution != null) {
        partyEvolution = null;
        page = 'detail';
      }
      evolutionResult = (from: from, member: m, extra: eventShedinja);
      evolutionIndex = 0;
      eventShedinja = false;
      flash();
    });
  }

  Widget evolutionEvent() {
    if (evolutionResult case final result?) {
      return _evolved(result.member, result.from, result.extra);
    }
    final offer = _currentChoice!;
    final m = offer.member;
    final choices = offer.routes;
    final route = choices[evolutionIndex];
    final slot = g.party.indexOf(m);
    Widget form(int id) => Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Portrait(lib, id, 86, shiny: m.shiny),
          gap(7),
          label(speciesName(id), size: 15),
          gap(6),
          types(catalog[id].types),
        ],
      ),
    );
    Widget cycle(int step) => click(
      SizedBox(
        width: 46,
        height: 34,
        child: Icon(
          step < 0 ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
          color: mint,
        ),
      ),
      () => refresh(() {
        evolutionIndex = (evolutionIndex + step) % choices.length;
        eventShedinja = false;
      }),
      tip: step < 0 ? tr('이전 진화 경로') : tr('다음 진화 경로'),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.auto_awesome_rounded, color: gold, size: 19),
            gap(7),
            Expanded(child: label(tr('진화할 수 있어!'), size: 18)),
            badge(switch (g.evolutionOffer?.origin) {
              EvolutionOrigin.exploration => tr('탐험 완료'),
              EvolutionOrigin.battle => tr('배틀 종료'),
              null => tr('파티'),
            }, textColor: mint),
          ],
        ),
        gap(13),
        tile(
          Column(
            children: [
              Row(
                children: [
                  badge(
                    slot == 0 ? tr('파트너') : tr('파티 {0}', [slot + 1]),
                    color: ink,
                    textColor: gold,
                  ),
                  const Spacer(),
                  label('Lv.${m.level}', size: 13, color: mint),
                ],
              ),
              Row(
                children: [
                  form(m.id),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: gold,
                    size: 29,
                  ),
                  form(route.target),
                ],
              ),
              gap(5),
            ],
          ),
          stroke: const Color(0xff44538c),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xff22213d), Color(0xff283766), Color(0xff193c4b)],
          ),
        ),
        gap(10),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              if (choices.length > 1) ...[
                tile(
                  Row(
                    children: [
                      cycle(-1),
                      Expanded(
                        child: Center(
                          child: label(
                            tr('진화 경로  {0} / {1}', [
                              evolutionIndex + 1,
                              choices.length,
                            ]),
                            size: 13,
                          ),
                        ),
                      ),
                      cycle(1),
                    ],
                  ),
                  pad: 0,
                  stroke: line,
                ),
                gap(7),
              ],
              for (final req in route.requirements(g, m))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: Color(0xff73dfab),
                        size: 16,
                      ),
                      gap(6),
                      Expanded(child: label(req.text, size: 13)),
                    ],
                  ),
                ),
              if (route.target == 291) ...[
                gap(6),
                shedinjaOption(
                  eventShedinja,
                  () => eventShedinja = !eventShedinja,
                ),
              ],
            ],
          ),
        ),
        Center(
          child: label(
            route.item != null
                ? tr('표시된 도구 1개를 사용하며 되돌릴 수 없어.')
                : tr('진화하면 이전 모습으로 돌아갈 수 없어.'),
            size: 12,
            color: gold,
          ),
        ),
        gap(5),
        Center(
          child: label(tr('나중에 파티에서 직접 진화할 수도 있어.'), size: 12, color: muted),
        ),
        gap(12),
        Row(
          children: [
            Expanded(child: button(tr('나중에'), closeEvolutionEvent, height: 42)),
            gap(8),
            Expanded(
              flex: 2,
              child: button(
                tr('진화하기'),
                () => _evolveNow(offer, route),
                primary: true,
                height: 42,
                icon: Icons.auto_awesome_rounded,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _evolved(Member m, int from, bool extra) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Spacer(),
      Center(child: label(tr('진화 완료!'), size: 22, color: gold)),
      gap(16),
      ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          height: 193,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Positioned.fill(child: CustomPaint(painter: Meadow())),
              Positioned(
                bottom: 57,
                child: Portrait(lib, m.id, 110, shiny: m.shiny, onGround: true),
              ),
              Positioned.fill(
                child: CustomPaint(painter: StarBurst(glint, 110)),
              ),
              Positioned(
                bottom: 12,
                child: badge('Lv.${m.level}   ${m.name}', color: ink, size: 14),
              ),
            ],
          ),
        ),
      ),
      gap(14),
      Center(
        child: label('${speciesName(from)} → ${speciesName(m.id)}', size: 16),
      ),
      gap(8),
      Center(child: types(catalog[m.id].types)),
      gap(10),
      Center(
        child: label(
          saveError
              ? tr('저장하지 못했어. 다시 저장해 줘.')
              : extra
              ? tr('껍질몬도 파티에 합류했어!')
              : m.moves.hasNew
              ? tr('파티에서 새 기술을 확인해 봐.')
              : tr('레벨과 성장 기록이 그대로 이어져.'),
          color: saveError ? red : mint,
          size: 12,
        ),
      ),
      const Spacer(),
      button(
        saveError ? tr('다시 저장') : tr('확인'),
        closeEvolutionEvent,
        primary: true,
        height: 42,
      ),
    ],
  );
}
