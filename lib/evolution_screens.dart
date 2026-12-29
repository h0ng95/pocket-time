part of 'main.dart';

extension _EvolutionScreens on _ConsoleState {
  Widget shedinjaOption(bool selected, VoidCallback toggle) => button(
    g.canAddShedinja
        ? tr('{0}  껍질몬도 얻기  ·  몬스터볼 1개', [selected ? "☑" : "☐"])
        : tr('껍질몬 추가 조건  ·  빈자리와 몬스터볼 1개'),
    g.canAddShedinja ? () => refresh(toggle) : null,
    primary: selected,
    height: 32,
  );

  void previewEvolution(Evolution route) {
    refresh(() {
      selectedRoute = route;
      page = 'evolve';
    });
  }

  Widget branches(Member m) => Column(
    children: [
      heading(
        tr('{0}의 진화', [speciesName(m.id)]),
        button(tr('돌아가기'), back, height: 29),
      ),
      gap(4),
      Align(
        alignment: Alignment.centerLeft,
        child: label(
          tr('총 {0}종  ·  진화할 모습을 선택해 조건을 확인해.', [m.routes.length]),
          color: muted,
          size: 12,
        ),
      ),
      gap(10),
      Expanded(
        child: ListView.separated(
          itemCount: m.routes.length,
          separatorBuilder: (_, _) => gap(6),
          itemBuilder: (_, index) {
            final route = m.routes[index];
            final ready = g.canEvolve(m, route);
            return click(
              tile(
                Row(
                  children: [
                    Portrait(lib, route.target, 42, shiny: m.shiny),
                    gap(10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          label(speciesName(route.target), size: 14),
                          gap(4),
                          label(
                            route
                                .requirements(g, m)
                                .map((r) => r.text)
                                .join(' · '),
                            size: 11,
                            color: muted,
                          ),
                        ],
                      ),
                    ),
                    if (ready) badge(tr('가능'), color: green),
                    const Icon(Icons.chevron_right, color: muted, size: 19),
                  ],
                ),
                pad: 9,
                stroke: ready ? blue : Colors.transparent,
              ),
              () => previewEvolution(route),
            );
          },
        ),
      ),
    ],
  );

  Widget evolutionPreview(Member m) {
    final route = selectedRoute;
    final item = route.item;
    final product = evolutionItems[item];
    final ready = g.canEvolve(m, route);
    Widget portrait(int id) => Expanded(
      child: Column(
        children: [
          Portrait(lib, id, 65, shiny: m.shiny),
          gap(5),
          label(speciesName(id)),
          gap(5),
          types(catalog[id].types),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading(tr('진화 미리보기'), wallet(g.points)),
        gap(6),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              tile(
                Row(
                  children: [
                    portrait(m.id),
                    Column(
                      children: [
                        label('Lv.${m.level}', color: muted, size: 11),
                        gap(3),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 25,
                          color: mint,
                        ),
                      ],
                    ),
                    portrait(route.target),
                  ],
                ),
                pad: 10,
              ),
              gap(9),
              tile(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        label(
                          route.trade ? tr('교환 진화') : tr('진화 조건'),
                          size: 13,
                        ),
                        const Spacer(),
                        if (item != null)
                          label(
                            tr('보유 {0}개', [g.stock(item)]),
                            color: gold,
                            size: 12,
                          ),
                      ],
                    ),
                    for (final req in route.requirements(g, m)) ...[
                      gap(6),
                      Row(
                        children: [
                          Icon(
                            req.met
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            color: req.met ? green : muted,
                            size: 15,
                          ),
                          gap(6),
                          label(
                            req.text,
                            size: 13,
                            color: req.met ? Colors.white : gold,
                          ),
                        ],
                      ),
                    ],
                    gap(7),
                    if (route.trade)
                      label(tr('통신 없이 표시된 도구 1개만 사용해.'), color: muted, size: 12)
                    else if (route.beauty != null)
                      label(
                        tr('물방울 표시 지역에서 탐험 5분마다 아름다움 +1'),
                        color: muted,
                        size: 12,
                      )
                    else if (route.move != null)
                      label(tr('진화하려면 배틀 기술에 넣어 줘.'), color: muted, size: 12)
                    else if (route.comparison != null)
                      label(
                        tr('현재 공격 {0}  ·  방어 {1}', [
                          m.stat(Stat.attack),
                          m.stat(Stat.defense),
                        ]),
                        color: muted,
                        size: 12,
                      )
                    else if (route.female != null)
                      label(
                        tr('현재 개체  ·  {0}', [m.female! ? tr('암컷') : tr('수컷')]),
                        color: muted,
                        size: 12,
                      )
                    else if (route.friendship != null)
                      label(tr('파티에서 함께 탐험하면 친밀도가 올라.'), color: muted, size: 12)
                    else if (route.area != null)
                      label(
                        tr('해당 지역을 탐험하고 이동하기 전에 진화해.'),
                        color: muted,
                        size: 12,
                      )
                    else if (item != null)
                      label(tr('진화를 확정하면 도구 1개를 사용해.'), color: muted, size: 12)
                    else
                      label(tr('진화해도 성격과 육성 기록은 유지돼.'), color: muted, size: 12),
                  ],
                ),
                pad: 11,
              ),
              if (route.move != null && !m.moves.knows(route.move!)) ...[
                gap(8),
                button(tr('기술 관리'), () => openMoves(m), height: 32),
              ],
              if (product != null && item != null && g.stock(item) == 0) ...[
                gap(8),
                button(
                  tr('{0} 1개 구매  ·  {1} pt', [
                    term(product.name),
                    product.price,
                  ]),
                  g.points >= product.price &&
                          g.enemy == null &&
                          (route.female == null || route.female == m.female)
                      ? () => act(() => g.buyEvolutionItem(item))
                      : null,
                  height: 32,
                ),
              ],
            ],
          ),
        ),
        gap(4),
        Center(
          child: label(
            g.enemy != null
                ? tr('배틀을 마친 뒤 진화할 수 있어.')
                : m.hp == 0
                ? tr('센터에서 치료한 뒤 진화할 수 있어.')
                : ready
                ? tr('진화하면 이전 모습으로 돌아갈 수 없어.')
                : tr('위의 조건을 충족하면 진화할 수 있어.'),
            size: 12,
            color: ready ? gold : muted,
          ),
        ),
        gap(8),
        Row(
          children: [
            Expanded(child: button(tr('취소'), back, height: 34)),
            gap(8),
            Expanded(
              flex: 2,
              child: button(
                tr('진화하기'),
                ready ? () => openPartyEvolution(m, route: route) : null,
                primary: true,
                height: 34,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
