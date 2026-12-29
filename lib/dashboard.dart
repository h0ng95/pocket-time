part of 'main.dart';

extension _Dashboard on _ConsoleState {
  Widget history() {
    final days = [for (int i = 6; i >= 0; i--) g.today - i];
    final peak = days.fold(
      1,
      (int n, day) => math.max(n, g.focusDays[day] ?? 0),
    );
    return Row(
      children: [
        for (final day in days)
          Expanded(
            child: Tooltip(
              message: tr('{0}분', [g.focusDays[day] ?? 0]),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    height: 2 + 22 * (g.focusDays[day] ?? 0) / peak,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: day == g.today ? gold : const Color(0xffdfb75d),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  gap(4),
                  label(
                    tr('월화수목금토일')[(day + 3) % 7],
                    size: 10,
                    color: day == g.today ? gold : Colors.white,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget summary() {
    final partner = g.party.first;
    return tile(
      Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.star_rounded, size: 29, color: gold),
                    gap(5),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: label(digits(g.points), size: 24, color: gold),
                      ),
                    ),
                    gap(5),
                    label(tr('포인트'), size: 12),
                    gap(5),
                  ],
                ),
              ),
              click(
                Row(
                  children: [
                    label(partner.name, size: 12),
                    gap(5),
                    Portrait(
                      lib,
                      partner.id,
                      34,
                      icon: true,
                      shiny: partner.shiny,
                    ),
                  ],
                ),
                () => go(2),
                tip: tr('파트너 보기'),
              ),
            ],
          ),
          gap(8),
          Row(
            children: [
              for (final (icon, hue, n, title, unit) in [
                (
                  Icons.timer_rounded,
                  const Color(0xffffb7a6),
                  g.sessions,
                  tr('탐험 횟수'),
                  tr('회'),
                ),
                (
                  Icons.schedule_rounded,
                  Colors.white,
                  g.totalMinutes,
                  tr('누적 시간'),
                  tr('분'),
                ),
                (
                  Icons.local_fire_department_rounded,
                  gold,
                  g.streak,
                  tr('연속 탐험'),
                  tr('일'),
                ),
              ])
                Expanded(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(icon, color: hue, size: 16),
                          gap(4),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: label('${digits(n)}$unit', size: 16),
                            ),
                          ),
                        ],
                      ),
                      gap(2),
                      label(title, size: 11, color: const Color(0xffeeeeff)),
                    ],
                  ),
                ),
            ],
          ),
          gap(9),
          const Divider(height: 1, color: Colors.white24),
          gap(6),
          SizedBox(
            height: 42,
            child: Row(
              children: [
                Expanded(
                  child: click(
                    _GoalMeter(
                      minutes: g.focusedToday,
                      goal: g.dailyGoal,
                      editable: true,
                    ),
                    () => sub('goal'),
                    tip: tr('하루 집중 목표 변경'),
                  ),
                ),
                gap(11),
                const VerticalDivider(width: 1, color: Colors.white24),
                gap(11),
                Expanded(child: history()),
              ],
            ),
          ),
        ],
      ),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xff627de6), Color(0xff804eaa)],
      ),
      pad: 12,
    );
  }

  Widget explorationPanel() {
    final (status, hue) = switch (g.exploration) {
      ExplorationState.ready => (tr('휴식 중'), muted),
      ExplorationState.running => (tr('탐험 중'), const Color(0xff87efb3)),
      ExplorationState.paused => (tr('일시 정지 중'), mint),
      ExplorationState.completed => (tr('탐험 완료'), gold),
    };
    Widget step(int diff) => Expanded(
      child: click(
        Container(
          height: 25,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: raised,
            borderRadius: BorderRadius.circular(7),
          ),
          child: label(diff > 0 ? '+$diff' : '$diff', size: 12),
        ),
        g.canSetDuration &&
                g.focusMinutes + diff >= 5 &&
                g.focusMinutes + diff <= 120
            ? () => act(() => g.adjustFocus(diff))
            : null,
      ),
    );
    return tile(
      Column(
        children: [
          Row(
            children: [
              const Icon(Icons.explore_outlined, size: 17, color: Colors.white),
              gap(5),
              Expanded(child: label(tr('탐험 타이머'))),
              badge(status, textColor: hue),
            ],
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Center(
                    child: SizedBox.square(
                      dimension: 91,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned.fill(
                            child: CircularProgressIndicator(
                              value: 1 - g.focus / (g.focusMinutes * 60),
                              strokeWidth: 7,
                              backgroundColor: raised,
                              color: coral,
                              strokeCap: StrokeCap.round,
                            ),
                          ),
                          label(
                            clockText(g.focus),
                            size: g.focus >= 6000 ? 19 : 22,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                gap(12),
                Expanded(
                  flex: 6,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          label(tr('{0}분', [g.focusMinutes]), size: 14),
                          gap(4),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: label(
                                tr('완료 보너스 +{0}pt', [g.completionBonus]),
                                color: gold,
                                size: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                      gap(7),
                      Row(
                        children: [
                          step(-5),
                          gap(4),
                          step(-1),
                          gap(4),
                          step(1),
                          gap(4),
                          step(5),
                        ],
                      ),
                      gap(10),
                      Row(
                        children: [
                          click(
                            const SizedBox.square(
                              dimension: 33,
                              child: Icon(
                                Icons.replay_rounded,
                                color: muted,
                                size: 20,
                              ),
                            ),
                            g.canSetDuration
                                ? null
                                : () => act(g.resetExploration),
                            tip: tr('탐험 타이머 초기화'),
                          ),
                          gap(4),
                          Expanded(
                            child: button(
                              explorationAction,
                              beginExploration,
                              icon: Icons.play_arrow_rounded,
                              height: 35,
                              primary: true,
                              accent: const Color(0xffdd4c5a),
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
        ],
      ),
      pad: 12,
    );
  }

  Widget home() {
    if (page == 'map') return map();
    if (page == 'goal') {
      return _FocusGoal(
        game: g,
        cancel: back,
        save: (minutes) {
          final previous = g.dailyGoal;
          act(() => g.setDailyGoal(minutes));
          if (saveError) {
            g.setDailyGoal(previous);
          } else {
            sub('');
          }
        },
        saveError: saveError,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        summary(),
        gap(8),
        Expanded(child: explorationPanel()),
        gap(7),
        infoRow([
          label(
            g.exploring || g.pointTime > 0
                ? tr('다음 10pt  {0}', [clockText(300 - g.pointTime)])
                : tr('탐험 5분마다 +10pt'),
            color: mint,
            size: 11,
          ),
          label(
            g.ticketsFull
                ? tr('조우권 가득 참')
                : tr('다음 조우권  {0}', [
                    clockText(Game.ticketInterval - g.ticketTime),
                  ]),
            size: 11,
            color: muted,
          ),
        ]),
        gap(6),
        Row(
          children: [
            Expanded(
              child: button(
                '${regions[g.region]} · ${g.habitat.name}  ›',
                g.gym ? null : () => sub('map'),
                height: 34,
              ),
            ),
            gap(),
            Expanded(
              child: button(
                g.enemy != null
                    ? tr('배틀 이어가기')
                    : g.free
                    ? tr('첫 조우 무료')
                    : tr('야생 조우'),
                () => go(4),
                primary: true,
                accent: green,
                height: 34,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
