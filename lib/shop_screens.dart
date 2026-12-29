part of 'main.dart';

extension _ShopScreens on _ConsoleState {
  Widget _icon(ShopItem item) {
    if (item.shelf == Shelf.balls) return BallIcon(item.id, size: 26);
    final (icon, color) = switch (item.shelf) {
      Shelf.evolution => (
        item.id == -1 ? Icons.cable : Icons.diamond_outlined,
        mint,
      ),
      Shelf.machines => (Icons.album_outlined, const Color(0xff93dfca)),
      _ => (
        switch (item.gear) {
          HeldItem.muscleBand => Icons.fitness_center_rounded,
          HeldItem.wiseGlasses => Icons.visibility_outlined,
          HeldItem.leftovers => Icons.restaurant_rounded,
        },
        gold,
      ),
    };
    return Icon(icon, size: 23, color: color);
  }

  Widget shop() {
    if (page == 'checkout') return checkout();
    if (page == 'manageItem') return manageItem();
    if (page == 'teach') return movePicker(g.party[partySlot], machine: true);
    final items = shopCatalog[shelf]!.toList();
    bool relevant(ShopItem item) => g.party.any(item.compatible);
    if (shelf == Shelf.evolution) {
      items.sort(
        (a, b) => relevant(a) == relevant(b)
            ? a.id.compareTo(b.id)
            : relevant(a)
            ? -1
            : 1,
      );
    }
    final hint = g.enemy != null
        ? tr('배틀 중에는 구매만 가능해. 턴은 그대로야.')
        : switch (shelf) {
            Shelf.balls => tr('가격을 누르면 수량과 총액을 확인할 수 있어.'),
            Shelf.evolution => tr('파티에 맞는 도구가 먼저 나와. 진화할 때 1개 사용해.'),
            Shelf.machines => tr('배울 수 있는 친구를 확인하고 학습을 확정해.'),
            Shelf.gear => tr('파티원마다 도구 하나를 지닐 수 있어.'),
          };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading(tr('아이템 상점'), wallet(g.points)),
        gap(6),
        Row(
          children: [
            for (final tab in Shelf.values) ...[
              if (tab.index > 0) gap(5),
              Expanded(
                flex: tab == Shelf.balls ? 2 : 3,
                child: button(
                  tab.label,
                  () => refresh(() {
                    receipt = '';
                    shelf = tab;
                  }),
                  height: 30,
                  primary: shelf == tab,
                ),
              ),
            ],
          ],
        ),
        gap(10),
        Expanded(
          child: ListView.separated(
            key: ValueKey(shelf),
            padding: EdgeInsets.zero,
            itemCount: items.length,
            separatorBuilder: (_, _) => gap(7),
            itemBuilder: (_, index) {
              final item = items[index];
              final n = item.count(g);
              final held =
                  item.shelf == Shelf.gear &&
                  g.party.any((m) => m.held == item.gear);
              final available = n > 0 || held;
              final action = switch (shelf) {
                Shelf.machines => tr('학습'),
                Shelf.gear => held ? tr('관리') : tr('장착'),
                _ => tr('진화'),
              };
              final tall = shelf != Shelf.evolution;
              return tile(
                Row(
                  children: [
                    Container(
                      alignment: Alignment.center,
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: raised,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: _icon(item),
                    ),
                    gap(9),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(child: label(item.name, size: 13)),
                              gap(6),
                              label('×$n', color: gold, size: 11),
                            ],
                          ),
                          gap(4),
                          Tooltip(
                            message: item.description,
                            child: label(
                              item.description,
                              color: muted,
                              size: 11,
                            ),
                          ),
                          if (shelf == Shelf.machines) ...[
                            gap(3),
                            label(
                              tr('학습 가능  {0}마리', [
                                g.party
                                    .where(
                                      (m) =>
                                          item.compatible(m) &&
                                          !m.moves.unlocked(item.id),
                                    )
                                    .length,
                              ]),
                              size: 10,
                              color: mint,
                            ),
                          ],
                        ],
                      ),
                    ),
                    gap(6),
                    if (shelf != Shelf.balls && available) ...[
                      SizedBox(
                        width: 47,
                        child: button(
                          action,
                          g.enemy == null
                              ? () => refresh(() {
                                  product = item;
                                  receipt = '';
                                  page = 'manageItem';
                                })
                              : null,
                          height: 31,
                        ),
                      ),
                      gap(6),
                    ],
                    SizedBox(
                      width: 74,
                      child: button(
                        '${item.price} pt',
                        () => refresh(() {
                          product = item;
                          quantity = 1;
                          receipt = '';
                          page = 'checkout';
                        }),
                        height: 31,
                        primary: g.points >= item.price,
                      ),
                    ),
                  ],
                ),
                pad: tall ? 11 : 8,
                stroke: shelf == Shelf.evolution && relevant(item)
                    ? blue
                    : line,
              );
            },
          ),
        ),
        gap(7),
        Center(
          child: label(
            receipt.isEmpty ? hint : receipt,
            size: 11,
            color: receipt.isEmpty ? muted : gold,
          ),
        ),
        gap(9),
        button(
          g.enemy == null ? tr('배틀로') : tr('배틀 이어가기'),
          () => go(4, restocking && g.enemy != null ? 'balls' : ''),
          height: 33,
        ),
      ],
    );
  }

  String _preview(ShopItem item) {
    final names = <String>[];
    for (final m in g.party.where(item.compatible)) {
      if (item.shelf == Shelf.evolution) {
        for (final r in m.routes.where(
          (r) =>
              r.item == item.id && (r.female == null || r.female == m.female),
        )) {
          names.add('${m.name} → ${speciesName(r.target)}');
        }
      } else if (!m.moves.unlocked(item.id)) {
        names.add(m.name);
      }
    }
    if (names.isEmpty) return tr('현재 파티에서 새로 사용할 수 있는 친구가 없어.');
    return names.join('  ·  ');
  }

  Widget checkout() {
    final price = product.price;
    final limit = g.points ~/ price;
    final total = price * quantity;
    final item = product;
    Widget adjust(String text, int to) => Expanded(
      child: button(
        text,
        limit == 0 || to == quantity
            ? null
            : () => refresh(() => quantity = to),
        height: 30,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading(tr('수량 선택'), wallet(g.points)),
        gap(8),
        tile(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _icon(item),
                  gap(),
                  Expanded(child: label(item.name, size: 16)),
                  badge(tr('보유  {0}개', [item.count(g)]), textColor: gold),
                ],
              ),
              gap(8),
              Tooltip(
                message: item.description,
                child: label(item.description, color: muted, size: 12),
              ),
              if (item.shelf == Shelf.machines ||
                  item.shelf == Shelf.evolution) ...[
                gap(6),
                Tooltip(
                  message: _preview(item),
                  child: label(_preview(item), color: mint, size: 11),
                ),
              ],
            ],
          ),
          stroke: line,
        ),
        const Spacer(),
        tile(
          Column(
            children: [
              Row(
                children: [
                  label(
                    tr('개당  {0} pt', [digits(price)]),
                    color: muted,
                    size: 12,
                  ),
                  const Spacer(),
                  label(tr('최대  {0}개', [digits(limit)]), size: 12, color: mint),
                ],
              ),
              gap(11),
              Row(
                children: [
                  SizedBox(
                    width: 56,
                    child: button(
                      '-1',
                      quantity > 1 ? () => refresh(() => quantity--) : null,
                      height: 35,
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: label(tr('{0}개', [digits(quantity)]), size: 19),
                    ),
                  ),
                  SizedBox(
                    width: 56,
                    child: button(
                      '+1',
                      quantity < limit ? () => refresh(() => quantity++) : null,
                      height: 35,
                    ),
                  ),
                ],
              ),
              gap(8),
              Row(
                children: [
                  adjust('-10', math.max(1, quantity - 10)),
                  gap(6),
                  adjust('+10', math.min(limit, quantity + 10)),
                  gap(6),
                  adjust(tr('최대'), limit),
                ],
              ),
            ],
          ),
          pad: 12,
        ),
        const Spacer(),
        Row(
          children: [
            label(tr('총액'), size: 14),
            const Spacer(),
            label('${digits(total)} pt', size: 18, color: gold),
          ],
        ),
        gap(5),
        Align(
          alignment: Alignment.centerRight,
          child: label(
            total > g.points
                ? tr('남은 포인트가 {0} pt 부족해.', [digits(total - g.points)])
                : tr('구매 후  {0} pt', [digits(g.points - total)]),
            size: 12,
            color: total > g.points ? red : muted,
          ),
        ),
        gap(10),
        Row(
          children: [
            Expanded(child: button(tr('취소'), back)),
            gap(),
            Expanded(
              flex: 2,
              child: button(
                tr('구매 확정'),
                total > g.points
                    ? null
                    : () => act(() {
                        if (page != 'checkout' || !g.purchase(item, quantity)) {
                          return;
                        }
                        receipt = tr('{0} {1}개 구매  ·  -{2} pt', [
                          item.name,
                          digits(quantity),
                          digits(total),
                        ]);
                        page = '';
                      }),
                primary: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _gearChange(Member m, HeldItem? item) {
    act(() {
      if (!g.equip(m, item)) return;
      if (page == 'manageItem') {
        receipt =
            '${m.name}  ·  ${item?.label ?? tr('도구 해제')}${item == null ? "" : tr(' 장착')}';
        page = '';
      }
    });
  }

  Widget equipment(Member m) {
    final locked = g.enemy != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading(
          tr('{0}  ·  지닌 도구', [m.name]),
          button(tr('돌아가기'), back, height: 29),
        ),
        gap(8),
        label(
          locked ? tr('배틀이 끝나면 도구를 바꿀 수 있어.') : tr('장착을 바꾸면 이전 도구는 가방으로 돌아와.'),
          size: 12,
          color: mint,
        ),
        gap(10),
        for (final item in shopCatalog[Shelf.gear]!) ...[
          tile(
            Row(
              children: [
                _icon(item),
                gap(9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          label(item.name, size: 13),
                          gap(6),
                          label(
                            m.held == item.gear
                                ? tr('장착 중')
                                : '×${item.count(g)}',
                            color: gold,
                            size: 11,
                          ),
                        ],
                      ),
                      gap(4),
                      label(item.description, size: 11, color: muted),
                    ],
                  ),
                ),
                button(
                  m.held == item.gear ? tr('해제') : tr('장착'),
                  locked || (m.held != item.gear && item.count(g) == 0)
                      ? null
                      : () => _gearChange(
                          m,
                          m.held == item.gear ? null : item.gear,
                        ),
                  height: 31,
                  primary: m.held != item.gear,
                ),
              ],
            ),
            stroke: m.held == item.gear ? mint : line,
          ),
          gap(8),
        ],
        const Spacer(),
        button(
          tr('지닌 도구 상점'),
          () => refresh(() {
            tab = 1;
            page = '';
            shelf = Shelf.gear;
            restocking = false;
            receipt = '';
          }),
          height: 34,
        ),
      ],
    );
  }

  Widget manageItem() {
    final item = product;
    Widget candidate(int index) {
      final m = g.party[index];
      final compatible = item.compatible(m);
      String text;
      VoidCallback? tap;
      switch (item.shelf) {
        case Shelf.balls:
          return const SizedBox.shrink();
        case Shelf.machines:
          text = m.moves.unlocked(item.id)
              ? tr('이미 배움')
              : !compatible
              ? tr('학습 불가')
              : m.moves.length < 4
              ? tr('빈 칸에 학습')
              : tr('교체할 기술 선택');
          if (g.canTeach(m, item.id)) {
            tap = () => refresh(() {
              partySlot = index;
              selectedMove = moveDex[item.id]!;
              replaceSlot = -1;
              page = 'teach';
            });
          }
        case Shelf.evolution:
          final route = m.routes
              .where(
                (r) =>
                    r.item == item.id &&
                    (r.female == null || r.female == m.female),
              )
              .firstOrNull;
          text = route == null
              ? tr('사용 불가')
              : tr('{0} 진화 조건', [speciesName(route.target)]);
          if (route != null) {
            tap = () => refresh(() {
              partySlot = index;
              selectedRoute = route;
              tab = 2;
              page = 'evolve';
            });
          }
        case Shelf.gear:
          final same = m.held == item.gear;
          text = same
              ? tr('장착 해제')
              : item.count(g) == 0
              ? tr('가방에 없음')
              : m.held == null
              ? tr('장착')
              : tr('{0} 교체', [m.held!.label]);
          if (same || item.count(g) > 0) {
            tap = () => _gearChange(m, same ? null : item.gear);
          }
      }
      return click(
        tile(
          Row(
            children: [
              Portrait(lib, m.id, 34, icon: true, shiny: m.shiny),
              gap(8),
              Expanded(child: label(m.name, size: 13)),
              label(text, size: 11, color: mint),
              gap(4),
              const Icon(Icons.chevron_right, color: mint, size: 16),
            ],
          ),
          pad: 9,
          stroke: line,
        ),
        g.enemy == null ? tap : null,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading(item.name, button(tr('돌아가기'), back, height: 29)),
        gap(7),
        Row(
          children: [
            Expanded(child: label(item.description, color: mint, size: 12)),
            badge(tr('가방  {0}개', [item.count(g)]), textColor: gold),
          ],
        ),
        gap(12),
        Expanded(
          child: ListView.separated(
            itemCount: g.party.length,
            separatorBuilder: (_, _) => gap(6),
            itemBuilder: (_, i) => candidate(i),
          ),
        ),
        gap(6),
        label(
          switch (item.shelf) {
            Shelf.machines => tr('학습을 확정할 때만 기술머신 1개를 사용해.'),
            Shelf.gear => tr('도구를 교체하거나 해제하면 가방에 돌려줘.'),
            _ => tr('진화 조건과 결과를 확인하고 확정할 수 있어.'),
          },
          size: 11,
          color: muted,
        ),
      ],
    );
  }
}
