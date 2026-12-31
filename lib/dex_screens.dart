part of 'main.dart';

extension _DexScreens on _ConsoleState {
  Widget _choices(
    List<String> options,
    int active,
    ValueChanged<int> select, {
    bool filled = true,
  }) => Row(
    children: [
      for (final (i, text) in options.indexed)
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i == options.length - 1 ? 0 : 4),
            child: click(
              Container(
                height: filled ? 28 : 25,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: i == active
                      ? (filled ? blue : raised)
                      : (filled ? panel : ink),
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: i == active ? (filled ? blue : mint) : line,
                  ),
                ),
                child: label(
                  text,
                  size: 11,
                  color: i == active ? (filled ? Colors.white : mint) : muted,
                ),
              ),
              () => select(i),
            ),
          ),
        ),
    ],
  );

  Widget dex() {
    if (page == 'preview') return preview();
    if (page == 'habitat') return habitatGuide();
    final book = DexPage(g, generation: generation, shiny: shiny);
    final ids = book.search(dexFilter, query);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        tile(
          Column(
            children: [
              Row(
                children: [
                  Flexible(
                    flex: 2,
                    child: label(shiny ? tr('이로치 도감') : tr('전국도감'), size: 14),
                  ),
                  gap(8),
                  Expanded(
                    child: label(
                      '${book.collected} / ${book.total}',
                      size: 13,
                      color: gold,
                    ),
                  ),
                  for (final mode in [false, true]) ...[
                    gap(4),
                    click(
                      badge(
                        mode ? tr('☆ 이로치') : tr('일반'),
                        size: 11,
                        textColor: mode == shiny ? Colors.white : muted,
                        color: mode == shiny ? blue : raised,
                      ),
                      () => refresh(() {
                        shiny = mode;
                        query = '';
                        search.clear();
                      }),
                    ),
                  ],
                ],
              ),
              gap(7),
              bar(book.progress, color: shiny ? gold : blue, height: 5),
              gap(6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  label(
                    tr('발견 {0}', [book.discovered]),
                    size: 11,
                    color: muted,
                  ),
                  label(tr('등록 {0}', [book.collected]), size: 11, color: mint),
                  if (!shiny)
                    Tooltip(
                      message: tr('이로치 등록 {0}종', [book.shinyCount]),
                      child: label(
                        '★ ${book.shinyCount}',
                        size: 11,
                        color: gold,
                      ),
                    ),
                  label(tr('보유 {0}마리', [book.held]), size: 11, color: muted),
                  label(
                    '${(100 * book.progress).toStringAsFixed(1)}%',
                    size: 11,
                    color: gold,
                  ),
                ],
              ),
            ],
          ),
          pad: 9,
        ),
        gap(6),
        _choices(
          [tr('전국'), tr('1세대'), tr('2세대'), tr('3세대'), tr('4세대')],
          generation,
          (i) => refresh(() => generation = i),
        ),
        gap(6),
        Row(
          children: [
            Expanded(
              child: _searchBox(search, tr('번호 · 이름 · 타입'), (q) => query = q),
            ),
            gap(7),
            if (!g.playing)
              button(
                tr('파트너 고르기'),
                () {
                  search.clear();
                  query = '';
                  go(0);
                },
                height: 32,
                primary: true,
              )
            else ...[
              button(
                tr('전설 단서'),
                () =>
                    openLegendList(generation == 0 ? g.region : generation - 1),
                height: 32,
              ),
              gap(6),
              label(tr('{0}종', [ids.length]), size: 12, color: mint),
            ],
          ],
        ),
        gap(6),
        if (g.playing) ...[
          _choices(
            [for (final f in DexFilter.values) f.label],
            dexFilter.index,
            (i) => refresh(() => dexFilter = DexFilter.values[i]),
            filled: false,
          ),
          gap(7),
        ],
        Expanded(
          child: ids.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.menu_book_rounded,
                        color: line,
                        size: 36,
                      ),
                      gap(10),
                      label(tr('조건에 맞는 포켓몬이 없어.'), size: 13),
                      gap(6),
                      label(
                        query.isEmpty
                            ? tr('세대나 보유 조건을 바꿔 봐.')
                            : tr('이름과 타입은 만난 뒤에 검색할 수 있어.'),
                        size: 11,
                        color: muted,
                      ),
                    ],
                  ),
                )
              : GridView.builder(
                  key: PageStorageKey((
                    'dex',
                    generation,
                    shiny,
                    query,
                    dexFilter,
                  )),
                  padding: EdgeInsets.zero,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    mainAxisExtent: 80,
                  ),
                  itemCount: ids.length,
                  itemBuilder: (_, i) => _entry(book, ids[i]),
                ),
        ),
      ],
    );
  }

  Widget _entry(DexPage book, int id) {
    final registered = book.registered.contains(id);
    final discovered = book.seen.contains(id);
    final count = book.counts[id];
    final content = tile(
      Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              label(
                '#${number(id)}',
                size: 10,
                color: registered ? mint : muted,
              ),
              if (registered && g.caughtShiny.contains(id)) ...[
                gap(3),
                const Icon(Icons.star_rounded, size: 11, color: gold),
              ],
            ],
          ),
          gap(2),
          dexPortrait(id, discovered ? 28 : 36, registered, shiny),
          if (discovered) ...[
            gap(3),
            label(speciesName(id), size: 11),
            gap(1),
            label(
              registered ? tr('보유 {0}', [count]) : tr('발견'),
              size: 10,
              color: registered && count > 0 ? mint : muted,
            ),
          ],
        ],
      ),
      pad: 1,
      color: registered ? panel : const Color(0xff373952),
      stroke: registered && count == 0 ? line : Colors.transparent,
    );
    if (!g.playing) return content;
    if (!registered) {
      return click(content, () => openHabitat(id), tip: tr('서식지 힌트'));
    }
    return click(content, () {
      pickId(id);
      pose = shiny ? Pose.shiny : Pose.front;
      go(3, 'preview');
    }, tip: tr('등록 완료 · 보유 {0}마리', [count]));
  }

  void openHabitat(int id) {
    habitatTrail.clear();
    habitatReturn = page;
    if (page != 'preview') pose = shiny ? Pose.shiny : Pose.front;
    pickId(id);
    sub('habitat');
  }

  Widget habitatGuide() {
    final id = selected;
    final light = pose.isShiny;
    final seen = light ? g.seenShiny : g.seen;
    final owned = (light ? g.caughtShiny : g.caught).contains(id);
    final held = g.companions
        .where((m) => m.id == id && (!light || m.shiny))
        .length;
    final locations = sourcesFor(id);
    String known(int n) => seen.contains(n) ? speciesName(n) : '#${number(n)}';

    Widget info(
      String title,
      String hint, {
      Widget? action,
      IconData icon = Icons.place_outlined,
    }) => tile(
      Row(
        children: [
          Icon(icon, color: mint, size: 20),
          gap(8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                label(title, size: 13),
                gap(4),
                Text(
                  hint,
                  style: const TextStyle(
                    fontSize: 11,
                    color: muted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          if (action != null) ...[gap(5), action],
        ],
      ),
      pad: 10,
    );

    Widget source(DexSource route) {
      final r = route.region;
      if (r == null) {
        final from = known(route.from!);
        final previous = button(
          tr('이전 단계'),
          () => refresh(() {
            habitatTrail.add(selected);
            pickId(route.from!);
          }),
          height: 29,
        );
        if (route.kind == SourceKind.shedinja) {
          return info(
            tr('{0} 진화 시 추가 획득', [from]),
            tr('Lv.20 이상 · 파티 빈자리 1칸 · 몬스터볼 1개'),
            icon: Icons.auto_awesome,
            action: previous,
          );
        }
        final hints = route.route!
            .requirements(g, null, displayName: known)
            .map((r) => r.text);
        return info(
          tr('{0} 진화', [from]),
          hints.join(' · '),
          icon: Icons.trending_up_rounded,
          action: previous,
        );
      }
      final need = route.badges;
      final open = g.badges[r] >= need;
      final region = regions[r];
      final access = open ? tr('개방') : tr('배지 {0}개 필요', [need]);
      if (route.kind == SourceKind.research) {
        return info(
          tr('{0} 연구소', [region]),
          tr('배지 {0}개부터 · 조우권 1장 · 후보 중 무작위', [need]),
          icon: Icons.science_outlined,
          action: badge(
            open ? tr('개방') : tr('잠김'),
            textColor: open ? mint : muted,
          ),
        );
      }
      if (route.kind == SourceKind.special) {
        return info(
          tr('{0} · {1} 확정 조우', [
            region,
            rankOf(id) == 2 ? tr('환상') : tr('전설'),
          ]),
          _clueStatus(id),
          icon: Icons.auto_awesome,
          action: button(tr('단서'), () => openLegendCard(id), height: 29),
        );
      }
      final here = g.region == r && g.area == need;
      return info(
        '$region · ${route.habitat!.name}',
        '${route.kind == SourceKind.legendary ? tr('전설 무작위 출현') : tr('야생 출현')} · $access',
        action: here
            ? badge(tr('탐험지'), textColor: gold)
            : open && g.enemy == null
            ? button(
                tr('이동'),
                () => act(() => g.selectArea(r, need)),
                height: 29,
              )
            : badge(open ? tr('배틀 중') : tr('잠김'), textColor: muted),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading(tr('서식지와 획득 방법'), button(tr('돌아가기'), back, height: 29)),
        gap(6),
        tile(
          Row(
            children: [
              dexPortrait(id, 44, owned, light),
              gap(10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    label(
                      '#${number(id)}  ${seen.contains(id) ? speciesName(id) : tr('미발견')}',
                      size: 14,
                    ),
                    gap(4),
                    label(
                      tr('{0}  ·  보유 {1}마리', [
                        owned ? tr('등록 완료') : tr('미등록'),
                        held,
                      ]),
                      size: 11,
                      color: mint,
                    ),
                  ],
                ),
              ),
              badge(tr('{0}세대', [regionOf(id) + 1]), textColor: gold),
            ],
          ),
          pad: 9,
          color: owned ? panel : const Color(0xff373952),
        ),
        gap(10),
        Expanded(
          child: ListView.separated(
            key: PageStorageKey(('habitats', id)),
            padding: EdgeInsets.zero,
            itemCount: locations.length,
            separatorBuilder: (_, _) => gap(6),
            itemBuilder: (_, i) => source(locations[i]),
          ),
        ),
      ],
    );
  }
}
