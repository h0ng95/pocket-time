part of 'main.dart';

extension _Collection on _ConsoleState {
  Widget dexPortrait(int id, double size, bool owned, bool alternate) {
    final sprite = Portrait(lib, id, size, shiny: owned && alternate);
    return owned
        ? sprite
        : ColorFiltered(
            colorFilter: const ColorFilter.mode(
              Color(0xff090916),
              BlendMode.srcIn,
            ),
            child: sprite,
          );
  }

  Widget _searchBox(
    TextEditingController controller,
    String hint,
    ValueChanged<String> changed,
  ) => SizedBox(
    height: 32,
    child: TextField(
      controller: controller,
      style: const TextStyle(fontSize: 12),
      onChanged: (s) => refresh(() => changed(s.trim())),
      decoration: InputDecoration(
        filled: true,
        fillColor: panel,
        prefixIcon: const Icon(Icons.search, size: 17, color: muted),
        prefixIconConstraints: const BoxConstraints(minWidth: 32),
        suffixIcon: controller.text.isEmpty
            ? null
            : click(
                const Icon(Icons.close, size: 16, color: muted),
                () => refresh(() {
                  controller.clear();
                  changed('');
                }),
              ),
        hintText: hint,
        hintStyle: const TextStyle(color: muted),
        border: OutlineInputBorder(
          borderSide: BorderSide.none,
          borderRadius: BorderRadius.circular(9),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 6),
      ),
    ),
  );

  Widget statTable(Member m) {
    const colors = [
      Color(0xffff646b),
      Color(0xffffa56b),
      Color(0xffffe18a),
      Color(0xff91b2ff),
      Color(0xff80d482),
      Color(0xffff81a8),
    ];
    Widget cell(String text, {Color color = muted, double size = 11}) =>
        SizedBox(
          width: 43,
          child: Align(
            alignment: Alignment.centerRight,
            child: label(text, size: size, color: color),
          ),
        );

    Widget row(Stat stat) {
      final i = stat.index;
      final value = m.stat(stat);
      final effect = m.natureEffect(stat);
      final tint = switch (effect) {
        1 => red,
        -1 => mint,
        _ => Colors.white,
      };
      return SizedBox(
        height: 18,
        child: Row(
          children: [
            SizedBox(
              width: 61,
              child: label(stat.label, size: 12, color: tint),
            ),
            Expanded(child: bar(m.base[i] / 255, color: colors[i], height: 6)),
            cell('${m.base[i]}'),
            cell('${m.iv[i]}'),
            cell('${m.ev[i]}'),
            cell(
              '$value${effect > 0
                  ? "↑"
                  : effect < 0
                  ? "↓"
                  : ""}',
              color: tint,
              size: 13,
            ),
          ],
        ),
      );
    }

    return tile(
      Column(
        children: [
          Row(
            children: [
              label(tr('능력치'), size: 13),
              const Spacer(),
              for (final title in [tr('종족값'), tr('개체값'), tr('노력치'), tr('실제')])
                cell(title),
            ],
          ),
          gap(5),
          for (final stat in Stat.values) row(stat),
        ],
      ),
      pad: 8,
    );
  }

  Widget stats(Member m, {bool stored = false}) {
    final progress = m.xp % Member.levelCost;
    final ready = !stored && g.readyEvolutions(m).isNotEmpty;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        tile(
          Row(
            children: [
              Portrait(lib, m.id, 54, shiny: m.shiny),
              gap(8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    label(m.name, size: 15),
                    gap(3),
                    label(
                      tr('Lv.{0}  ·  개체 {1}{2}', [
                        m.level,
                        number(m.serial),
                        genderMark(m),
                      ]),
                      size: 11,
                      color: muted,
                    ),
                    gap(5),
                    types(catalog[m.id].types),
                  ],
                ),
              ),
              Column(
                children: [
                  button(stored ? tr('보관함으로') : tr('파티로'), back, height: 27),
                  gap(5),
                  if (stored)
                    button(
                      tr('파티에 추가'),
                      g.enemy == null && g.party.length < 6
                          ? () => act(() {
                              if (g.withdraw(m)) {
                                partySlot = g.party.length - 1;
                                page = '';
                              }
                            })
                          : null,
                      primary: true,
                      height: 30,
                    )
                  else
                    button(
                      m.moves.hasNew ? tr('새 기술') : tr('기술 관리'),
                      () => openMoves(m),
                      height: 30,
                      primary: true,
                    ),
                ],
              ),
            ],
          ),
          pad: 7,
        ),
        gap(6),
        memberActions(m, stored),
        gap(6),
        for (final (key, amount, val, tint) in [
          (
            'EXP',
            m.level == 100 ? 'MAX' : '$progress / ${Member.levelCost}',
            m.level == 100 ? 1.0 : progress / Member.levelCost,
            const Color(0xff9a86fd),
          ),
          ('HP', '${m.hp} / ${m.maxHp}', m.hp / m.maxHp, null),
        ]) ...[
          Row(
            children: [
              label('$key   $amount', size: 11, color: muted),
              if (key == 'HP' && m.status != Status.healthy) ...[
                gap(6),
                label(m.status.label, size: 11, color: gold),
              ],
              gap(4),
              if (key == 'EXP')
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: label(
                      tr('특성  {0}', [m.ability.displayName]),
                      size: 11,
                      color: mint,
                    ),
                  ),
                )
              else
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: click(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.backpack_outlined,
                            color: mint,
                            size: 14,
                          ),
                          gap(4),
                          label(tr('지닌 도구'), size: 11, color: muted),
                          gap(5),
                          label(
                            m.held?.label ?? tr('없음'),
                            size: 11,
                            color: mint,
                          ),
                          if (!stored)
                            const Icon(
                              Icons.chevron_right,
                              color: mint,
                              size: 15,
                            ),
                        ],
                      ),
                      stored ? null : () => sub('equipment'),
                      tip: stored
                          ? tr('파티에 추가하면 장착을 바꿀 수 있어.')
                          : tr('지닌 도구 관리'),
                    ),
                  ),
                ),
            ],
          ),
          gap(4),
          bar(val, color: tint, height: 6),
          gap(5),
        ],
        infoRow([
          label(tr('성격  {0}', [m.natureName]), size: 12),
          label(tr('친밀도  {0}', [m.friendship]), size: 12),
          label(tr('노력치  {0} / 510', [m.totalEv]), size: 12),
        ]),
        gap(6),
        statTable(m),
        gap(6),
        if (g.enemy != null) ...[
          label(tr('배틀을 마치면 파티를 바꿀 수 있어.'), color: gold, size: 12),
          gap(7),
        ],
        if (!stored)
          Row(
            children: [
              if (ready) ...[
                Expanded(
                  child: button(
                    tr('진화하기'),
                    () => openPartyEvolution(m),
                    primary: true,
                    icon: Icons.auto_awesome_rounded,
                    height: 33,
                  ),
                ),
                gap(6),
              ],
              // Keep unfulfilled branches and their item shop accessible.
              if (m.routes.length > 1 || (!ready && m.routes.isNotEmpty)) ...[
                Expanded(
                  child: button(
                    m.routes.length > 1
                        ? tr('진화 경로 {0}종', [m.routes.length])
                        : tr('진화 조건 보기'),
                    () => m.routes.length > 1
                        ? sub('branches')
                        : previewEvolution(m.routes.single),
                    height: 33,
                  ),
                ),
                gap(6),
              ],
              Expanded(
                child: button(
                  partySlot == 0 ? tr('현재 파트너') : tr('파트너로 지정'),
                  g.enemy == null && partySlot != 0
                      ? () => act(() {
                          g.partner(partySlot);
                          partySlot = 0;
                          page = '';
                        })
                      : null,
                  primary: true,
                  height: 33,
                ),
              ),
            ],
          ),
        gap(11),
        label(tr('배틀 기술'), size: 13),
        gap(6),
        moveGrid(m),
      ],
    );
  }
}
