part of 'main.dart';

extension _AiSettings on _ConsoleState {
  int get aiMask => aiFolders.keys.fold<int>(0, (v, t) => v | t.bit);

  AiUsage? get aiPreview => aiMonitor?.current;

  void updateAiPreview() {
    if (!g.exploring || g.aiTools == 0) {
      aiMonitor = null;
      return;
    }
    final fresh = aiMonitor == null;
    final monitor = aiMonitor ??= AiMonitor(aiFolders);
    if (fresh && g.rewards.aiWindows.isEmpty) {
      unawaited(monitor.prepare(g.last));
      return;
    }
    final poll = monitor.poll(g.rewards.aiWindows);
    if (poll == null) return;
    unawaited(
      poll.then((_) {
        // A pause, import, new run or settlement invalidates in-flight reads.
        if (!mounted || aiMonitor != monitor || !g.exploring) return;
        if (desktop?.hovering == true) {
          desktop!.syncPartner(g, usage: aiPreview);
        }
        if (gameVisible) refresh(() {});
      }),
    );
  }

  Future<void> finishAi(ExplorationRewards receipt) async {
    scanning = receipt;
    final usage = await readAiUsage(aiFolders, List.of(receipt.aiWindows));
    if (!mounted || g.rewards != receipt) return;
    scanning = null;
    if (g.settleAi(usage)) {
      persist();
      if (gameVisible) refresh(() {});
    }
  }

  void openAiSettings() {
    sub('ai');
    for (final entry in aiFolders.entries) {
      unawaited(checkAiDirectory(entry.key, entry.value));
    }
  }

  Future<void> checkAiDirectory(AiTool tool, String folder) async {
    final available = await _available(folder);
    if (!mounted || aiFolders[tool] != folder) return;
    refresh(
      () => aiStatus[tool] = available
          ? tr('폴더 연결됨 · 탐험 중 10초마다 갱신')
          : tr('접근 불가 · 폴더를 다시 선택해 줘'),
    );
  }

  Future<bool> _available(String folder) async {
    try {
      return await FileSystemEntity.type(folder, followLinks: false) ==
          FileSystemEntityType.directory;
    } on FileSystemException {
      return false;
    }
  }

  Future<void> configureAi(AiTool tool, {bool choose = false}) async {
    if (importing) return;
    final turningOff = aiFolders.containsKey(tool) && !choose;
    refresh(() => importing = true);
    try {
      String? folder;
      if (!turningOff) {
        if (choose) {
          folder = await getDirectoryPath(
            confirmButtonText: tr('{0} 연결', [tool.folder]),
          );
          if (folder == null) return;
          if (path.basename(path.normalize(folder)) != tool.folder) {
            aiStatus[tool] = tr('{0} 폴더를 선택해 줘', [tool.folder]);
            return;
          }
        } else {
          folder = defaultAiDirectory(tool, Platform.environment);
        }
        if (folder == null || !await _available(folder)) {
          aiStatus[tool] = tr('폴더를 찾을 수 없어 · 직접 선택 가능');
          return;
        }
      }
      if (!mounted || g.exploring || g.hasResult) return;
      final previous = aiFolders[tool];
      lib.setAiFolder(tool, folder);
      if (folder == null) {
        aiFolders.remove(tool);
        aiStatus.remove(tool);
      } else {
        aiFolders[tool] = folder;
        aiStatus[tool] = tr('폴더 연결됨 · 탐험 중 10초마다 갱신');
      }
      g.aiTools = aiMask;
      if (previous != null &&
          previous != folder &&
          g.rewards.aiWindows.isNotEmpty) {
        g.rewards.disconnectAi(tool);
        persist();
      }
    } on SqliteException {
      aiStatus[tool] = tr('설정을 저장하지 못했어');
    } catch (_) {
      aiStatus[tool] = tr('폴더 접근 권한을 확인해 줘');
    } finally {
      if (mounted) refresh(() => importing = false);
    }
  }

  Widget aiSettings() {
    Widget source(AiTool tool) {
      final active = aiFolders.containsKey(tool);
      return tile(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: label(tool.label, size: 15)),
                click(
                  const SizedBox(
                    width: 40,
                    height: 31,
                    child: Icon(
                      Icons.folder_open_rounded,
                      size: 20,
                      color: mint,
                    ),
                  ),
                  importing ? null : () => configureAi(tool, choose: true),
                  tip: tr('{0}의 {1} 폴더 연결', [tool.label, tool.folder]),
                ),
                gap(4),
                SizedBox(
                  width: 76,
                  child: button(
                    active ? tr('연결 해제') : tr('연결'),
                    importing ? null : () => configureAi(tool),
                    height: 30,
                    primary: !active,
                  ),
                ),
              ],
            ),
            gap(4),
            label(
              aiStatus[tool] ??
                  (active
                      ? tr('폴더 확인 중…')
                      : tr('꺼짐 · ~/{0}/{1}', [tool.home, tool.folder])),
              size: 11,
              color: active ? const Color(0xff83eaca) : muted,
            ),
          ],
        ),
        pad: 10,
        stroke: active ? const Color(0xff36595d) : line,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading(
          tr('AI 경험치'),
          button(tr('돌아가기'), importing ? null : back, height: 30),
        ),
        gap(7),
        tile(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.auto_awesome_rounded, color: gold, size: 17),
                  gap(6),
                  Expanded(child: label(tr('탐험 경험치'), size: 14)),
                  badge(tr('최대 +50%'), textColor: gold),
                ],
              ),
              gap(8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: label(
                  tr('{0}분 기준  {1}토큰 +40% · {2}토큰 +50%', [
                    g.focusMinutes,
                    digits(AiUsage.firstTarget(g.focusMinutes)),
                    digits(AiUsage.target(g.focusMinutes)),
                  ]),
                  size: 12,
                ),
              ),
              gap(4),
              label(
                tr('탐험 중 입출력만 합산해. 캐시와 일시 정지는 제외해.'),
                size: 11,
                color: muted,
              ),
            ],
          ),
          pad: 11,
          color: const Color(0xff272748),
        ),
        gap(8),
        source(AiTool.codex),
        gap(7),
        source(AiTool.claude),
        const Spacer(),
        label(tr('이 기기에서만 사용'), size: 12, color: mint),
        gap(5),
        label(tr('탐험 중 10초마다 로그를 읽고 완료 시 정산해.'), size: 12),
        gap(4),
        label(tr('대화·코드는 저장하거나 전송하지 않아.'), size: 12, color: muted),
        gap(5),
        label(tr('회사에서 허용한 도구만 연결해 줘.'), size: 11, color: muted),
        gap(5),
      ],
    );
  }
}
