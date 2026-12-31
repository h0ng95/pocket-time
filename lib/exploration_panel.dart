part of 'main.dart';

extension _ExplorationPanel on _ConsoleState {
  // The compact window owns the entire content tree. Reopening from the tray,
  // a partner click or a second launch can never expose the console underneath.
  Widget explorationWindow() {
    final partner = g.party.first;
    final finished = g.hasResult;
    final live = g.aiTools != 0;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox.fromSize(
            size: explorationSize,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAliasWithSaveLayer,
              child: ColoredBox(
                color: ink,
                child: finished
                    ? _GrowthReport(
                        library: lib,
                        game: g,
                        header: _explorationHeader(finished),
                        saveError: saveError,
                        acknowledge: acknowledgeResult,
                      )
                    : Column(
                        children: [
                          SizedBox(
                            height: live ? 100 : 144,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                const Positioned.fill(
                                  child: CustomPaint(painter: Meadow()),
                                ),
                                Positioned(
                                  top: 30,
                                  child: Portrait(
                                    lib,
                                    partner.id,
                                    live ? 66 : 80,
                                    shiny: partner.shiny,
                                    onGround: true,
                                  ),
                                ),
                                if (!live)
                                  Positioned(
                                    bottom: 6,
                                    child: badge(
                                      '${regions[g.journal.originRegion ?? g.region]} · ${g.journal.origin ?? g.habitat.name}',
                                      color: const Color(0xdd10101e),
                                      size: 12,
                                    ),
                                  ),
                                Positioned.fill(
                                  child: _explorationHeader(finished),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                18,
                                12,
                                18,
                                16,
                              ),
                              child: _countdown(partner),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _countdown(Member partner) {
    final progress = 1 - g.focus / (g.focusMinutes * 60);
    final live = g.aiTools != 0;
    final status = saveError ? tr('저장 실패 · 다시 시도해 줘') : tr('탐험 진행률');
    final percent = '${(progress * 100).floor()}%';
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (live) ...[
          Row(
            children: [
              label(clockText(g.focus), size: 32),
              gap(8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    label(partner.name, size: 14),
                    label(
                      saveError ? status : '$status  $percent',
                      size: 11,
                      color: saveError ? red : mint,
                    ),
                  ],
                ),
              ),
            ],
          ),
          bar(progress, height: 6, color: mint),
          _aiProgress(),
        ] else ...[
          label(
            tr('{0}  ·  {1}분 탐험', [partner.name, g.focusMinutes]),
            size: 15,
          ),
          label(clockText(g.focus), size: 40),
          bar(progress, height: 7, color: mint),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              label(status, size: 12, color: saveError ? red : muted),
              label(percent, size: 12, color: mint),
            ],
          ),
          gap(1),
        ],
        button(
          tr('계속 탐험'),
          hideExploration,
          icon: Icons.play_arrow_rounded,
          primary: true,
          height: 41,
        ),
        button(
          tr('일시 정지하고 열기'),
          () => act(g.pauseExploration),
          icon: Icons.pause_rounded,
          height: 39,
        ),
      ],
    );
  }

  Widget _aiProgress() {
    final usage = aiPreview;
    final minutes = g.focusMinutes;
    final tokens = usage?.total ?? 0;
    final first = AiUsage.firstTarget(minutes), max = AiUsage.target(minutes);
    final beforeFirst = tokens < first;
    final missing = usage?.unavailable ?? 0;
    final noData = missing == g.aiTools && tokens == 0;
    final next = beforeFirst ? first : max;
    final hint = switch (usage) {
      null => tr('사용량 확인 중 · 10초마다 갱신'),
      _ when missing != 0 =>
        noData
            ? tr('기록을 확인할 수 없어 · 10초 후 재시도')
            : tr('일부 기록 확인 불가 · 확인된 사용량만 표시'),
      _ when tokens >= max => tr('최대 보너스 달성 · 탐험 완료 시 지급'),
      _ => tr('+{0}%까지 {1}토큰 남음', [
        beforeFirst ? 40 : 50,
        digits(next - tokens),
      ]),
    };
    String perTool(AiTool tool) {
      final value = tool == AiTool.codex ? usage?.codex : usage?.claude;
      final count = value == null || (missing & tool.bit != 0 && value == 0)
          ? '—'
          : digits(value);
      return '${tool.label}  $count';
    }

    return tile(
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, size: 16, color: gold),
              gap(5),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: label(tr('예상 AI 보너스'), size: 13),
                ),
              ),
              gap(4),
              label(
                usage == null || noData ? '—' : usage.previewLabel(minutes),
                size: 16,
                color: gold,
              ),
            ],
          ),
          gap(6),
          bar((usage?.percent(minutes) ?? 0) / 50, color: gold, height: 6),
          gap(7),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                label(
                  usage == null || noData
                      ? tr('— 토큰')
                      : tr('{0} 토큰', [digits(tokens)]),
                  size: 12,
                ),
                gap(10),
                label(
                  aiFolders.keys.map(perTool).join('  ·  '),
                  size: 11,
                  color: mint,
                ),
              ],
            ),
          ),
          gap(5),
          label(hint, size: 11, color: missing == 0 ? muted : coral),
        ],
      ),
      color: panel,
      pad: 11,
      stroke: line,
    );
  }

  Widget _explorationHeader(bool finished) => Stack(
    children: [
      const Positioned.fill(child: WindowDragArea(child: SizedBox.expand())),
      Positioned(
        left: 15,
        right: 44,
        top: 11,
        child: IgnorePointer(
          child: Row(
            children: [
              Icon(
                finished ? Icons.check_circle_rounded : Icons.explore_outlined,
                color: finished ? gold : mint,
                size: 18,
              ),
              gap(6),
              Flexible(
                child: label(
                  finished ? tr('탐험 완료!') : tr('탐험 중'),
                  color: finished ? gold : Colors.white,
                ),
              ),
              if (finished || g.aiTools != 0) ...[
                gap(10),
                Expanded(
                  child: label(
                    tr('{0}분 · {1} {2}', [
                      g.focusMinutes,
                      regions[g.journal.originRegion ?? g.region],
                      g.journal.origin ?? g.habitat.name,
                    ]),
                    size: 11,
                    color: const Color(0xffdae3ff),
                  ),
                ),
              ],
              if (finished && updates?.release != null)
                const Icon(Icons.system_update_alt, color: mint, size: 16),
            ],
          ),
        ),
      ),
      Positioned(
        right: 5,
        top: 2,
        child: click(
          const SizedBox.square(
            dimension: 36,
            child: Icon(Icons.close_rounded, color: Colors.white, size: 18),
          ),
          hideExploration,
          tip: tr('창 숨기기'),
        ),
      ),
    ],
  );
}
