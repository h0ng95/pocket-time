import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show AppExitResponse;

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3, SqliteException;

import 'ai_logs.dart';
import 'ai_usage.dart';
import 'art.dart';
import 'badge_sprites.dart';
import 'battle_landscape.dart';
import 'catalog.dart';
import 'console_window.dart';
import 'desktop.dart';
import 'game.dart';
import 'i18n.dart';
import 'legendary_backdrop.dart';
import 'storage.dart';
import 'shell.dart';
import 'pixel_art.dart';
import 'sparkles.dart';
import 'ui.dart';
import 'updates.dart';

part 'screens.dart';
part 'clinic.dart';
part 'battle_stage.dart';
part 'ball_throw.dart';
part 'progress_screens.dart';
part 'images.dart';
part 'ai_settings.dart';
part 'backup_screens.dart';
part 'dashboard.dart';
part 'focus_goal.dart';
part 'exploration_panel.dart';
part 'growth_report.dart';
part 'collection.dart';
part 'dex_screens.dart';
part 'legendary_screens.dart';
part 'legendary_scenes.dart';
part 'member_screens.dart';
part 'evolution_screens.dart';
part 'evolution_event.dart';
part 'map.dart';
part 'move_screens.dart';
part 'shop_screens.dart';
part 'gym_screens.dart';
part 'gym_badges.dart';
part 'language_settings.dart';
part 'update_settings.dart';

AppLanguage _deviceLanguage() => AppLanguage.resolve(
  null,
  WidgetsBinding.instance.platformDispatcher.locales.map(
    (locale) => locale.languageCode,
  ),
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  language = _deviceLanguage();
  try {
    final dir = await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    final library = Library(
      sqlite3.open(path.join(dir.path, 'pocket-time.db')),
    );
    language = AppLanguage.fromCode(library.languageCode) ?? language;
    final data = library.saved;
    final game = data == null ? Game(nowSeconds()) : Game.read(data);
    runApp(
      PocketTime(
        library,
        game,
        desktop: DesktopPartner(
          library,
          updates: Updates(GitHubUpdates().latest),
        ),
      ),
    );
  } catch (e) {
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text(
              tr('저장 파일을 열 수 없어요.\n{0}', [
                e is FormatException ? tr(e.message) : e,
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class PocketTime extends StatefulWidget {
  const PocketTime(this.library, this.game, {super.key, this.desktop});
  final DesktopPartner? desktop;
  final Library library;
  final Game game;
  @override
  State<PocketTime> createState() => _PocketTimeState();
}

class _PocketTimeState extends State<PocketTime> with WidgetsBindingObserver {
  AppLanguage? preference;

  @override
  void initState() {
    super.initState();
    preference = AppLanguage.fromCode(widget.library.languageCode);
    language = preference ?? _deviceLanguage();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (preference == null) setState(() => language = _deviceLanguage());
  }

  void chooseLanguage(AppLanguage? next) {
    widget.library.languageCode = next?.name;
    setState(() {
      preference = next;
      language = next ?? _deviceLanguage();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Pocket Time',
    locale: Locale(language.name),
    supportedLocales: [
      for (final lang in AppLanguage.values) Locale(lang.name),
    ],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: ink,
      colorScheme: const ColorScheme.dark(primary: mint, surface: panel),
      fontFamily: appFont,
      fontFamilyFallback: appFontFallback,
    ),
    home: Console(
      widget.library,
      widget.game,
      desktop: widget.desktop,
      preference: preference,
      onLanguageChanged: chooseLanguage,
    ),
  );
}

class Console extends StatefulWidget {
  const Console(
    this.library,
    this.game, {
    super.key,
    this.desktop,
    this.preference,
    required this.onLanguageChanged,
  });
  final AppLanguage? preference;
  final ValueChanged<AppLanguage?> onLanguageChanged;
  final DesktopPartner? desktop;
  final Library library;
  final Game game;
  @override
  State<Console> createState() => _ConsoleState();
}

// Settings is reached via the gear or SELECT, outside the tab cycle.
const _settingsPage = 6;

class _ConsoleState extends State<Console>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final AnimationController glint;
  late Shell shell;
  static const tabs = ['홈', '상점', '파티', '도감', '배틀', '센터'];
  Library get lib => widget.library;
  DesktopPartner? get desktop => widget.desktop;
  Updates? get updates => desktop?.updates;
  bool gameVisible = true;
  bool compact = false;
  late Game g = widget.game;
  String get ticketCount => '${g.tickets} / ${Game.ticketCap}';
  late final aiFolders = lib.aiFolders;
  final aiStatus = <AiTool, String>{};
  ExplorationRewards? scanning;
  AiMonitor? aiMonitor;
  late final Timer timer;
  int tab = 0, selected = 1, starterRegion = 0, partySlot = 0;
  String page = '', query = '', notice = '';
  bool shiny = false, importing = false;
  DexFilter dexFilter = DexFilter.all;
  int generation = 0;
  String habitatReturn = '';
  String clueReturn = '';
  int clueId = 144, clueRegion = 0;
  final habitatTrail = <int>[];
  late Member boxed, managed;
  int comparison = 0;
  String boxQuery = '';
  final boxSearch = TextEditingController();
  late Evolution selectedRoute;
  late Move selectedMove;
  int replaceSlot = -1;
  String moveReturn = 'detail';
  Shelf shelf = Shelf.balls;
  late ShopItem product;
  int quantity = 1, selectedBall = -1;
  List<BattleStep>? turnPlayback;
  Member? arriving;
  int? lessonSlot;
  String receipt = '';
  bool restocking = false;
  late Gym selectedGym;
  late Gym inspectedBadge;
  String badgeNotice = '';
  final entrants = <int>[];
  bool gymFromMap = false;
  bool storageFromCenter = false;
  _EvolutionChoice? partyEvolution;
  int evolutionIndex = 0;
  bool eventShedinja = false;
  ({int from, Member member, bool extra})? evolutionResult;
  Pose pose = Pose.front;
  final search = TextEditingController();
  final idField = TextEditingController(text: '1');

  @override
  void initState() {
    super.initState();
    glint = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    final savedShell = lib.shellName;
    shell =
        Shell.values.where((s) => s.name == savedShell).firstOrNull ??
        Shell.charcoal;
    WidgetsBinding.instance.addObserver(this);
    desktop?.listen(
      window: (visible) {
        gameVisible = visible;
        advanceClock(nowSeconds());
        persist();
        if (visible) refresh(() {});
      },
      action: desktopAction,
      onHover: () => desktop?.syncPartner(g, usage: aiPreview),
      onSaveError: () => refresh(() => saveError = true),
    );
    g.aiTools = aiMask;
    if (advanceClock(nowSeconds())) persist();
    restoreDestination();
    updates?.addListener(updateChanged);
    unawaited(updates?.check());
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      unawaited(updates?.check());
      final now = nowSeconds();
      if (now <= g.last) return;
      final previous = (g.last ~/ 30, g.tickets, g.points);
      final finished = advanceClock(now);
      if (finished || (g.playing && previous.$1 != g.last ~/ 30)) persist();
      if (!gameVisible) return;
      if (g.exploring ||
          tab == 0 ||
          (tab == 4 && g.enemy == null) ||
          (tab == 2 &&
              page.isNotEmpty &&
              page != 'storage' &&
              previous.$1 != g.last ~/ 30) ||
          previous.$2 != g.tickets ||
          previous.$3 != g.points ||
          saveError) {
        refresh(() {});
      }
    });
  }

  bool advanceClock(int now) {
    final finished = g.tick(now);
    updateAiPreview();
    if (g.hasResult &&
        g.rewards.aiWindows.isNotEmpty &&
        scanning != g.rewards) {
      unawaited(finishAi(g.rewards));
    }
    // The hidden window does not rebuild. Keep the partner up to date without
    // rasterizing a countdown every second when nobody is pointing at it.
    if (finished || (g.exploring && desktop?.hovering == true)) {
      desktop?.syncPartner(g, usage: aiPreview);
    }
    return finished;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(updates?.check());
    advanceClock(nowSeconds());
    persist();
  }

  @override
  Future<AppExitResponse> didRequestAppExit() async {
    g.tick(nowSeconds());
    persist();
    if (!saveError) return AppExitResponse.exit;
    refresh(() {});
    if (desktop != null) {
      await DesktopPartner.channel.invokeMethod<void>('show');
    }
    return AppExitResponse.cancel;
  }

  @override
  void dispose() {
    timer.cancel();
    updates?.dispose();
    aiMonitor = null;
    desktop?.dispose();
    glint.dispose();
    WidgetsBinding.instance.removeObserver(this);
    search.dispose();
    boxSearch.dispose();
    idField.dispose();
    super.dispose();
  }

  bool saveError = false;
  bool resetError = false;
  bool languageError = false;
  GameBackup? pendingBackup;
  String backupNotice = '';

  void desktopAction(String action, {int? size}) {
    if (updates?.installing == true) return;
    if (action == 'update') {
      if (!g.exploring && !g.hasResult && !showingEvent && !importing) {
        go(_settingsPage, 'updates');
      }
      unawaited(DesktopPartner.channel.invokeMethod<void>('show'));
      return;
    }
    if (action == 'quit') {
      g.tick(nowSeconds());
      persist();
      if (saveError) refresh(() {});
      unawaited(
        DesktopPartner.channel.invokeMethod<void>(saveError ? 'show' : 'quit'),
      );
      return;
    }
    try {
      desktop?.change(action, size: size);
    } on SqliteException {
      saveError = true;
    }
    refresh(() {});
  }

  void resetProgress() {
    if (!g.playing || importing || tab != _settingsPage || page != 'reset') {
      return;
    }
    final fresh = Game(nowSeconds());
    // Replace the single save atomically before switching the autosave timer
    // to the new game. An unsuccessful write must leave the old run playable.
    try {
      lib.resetSave(fresh);
    } on SqliteException {
      setState(() => resetError = true);
      return;
    }
    loadProgress(fresh);
  }

  void loadProgress(Game restored) {
    setState(() {
      aiMonitor = null;
      g = restored;
      g.aiTools = aiMask;
      pendingBackup = null;
      backupNotice = '';
      entrants.clear();
      habitatTrail.clear();
      storageFromCenter = gymFromMap = restocking = false;
      partyEvolution = null;
      evolutionResult = null;
      lessonSlot = null;
      turnPlayback = null;
      arriving = null;
      evolutionIndex = 0;
      eventShedinja = false;
      selectedBall = replaceSlot = -1;
      saveError = resetError = false;
      glint.reset();
      starterRegion = partySlot = 0;
      restoreDestination();
      query = notice = '';
      shiny = false;
      generation = 0;
      dexFilter = DexFilter.all;
      boxSearch.clear();
      boxQuery = '';
      pose = Pose.front;
      search.clear();
      pickId(1);
    });
  }

  void restoreDestination() {
    final afterBattle =
        g.evolutionOffer?.origin == EvolutionOrigin.battle ||
        g.progressEvent?.origin == EvolutionOrigin.battle;
    tab = g.enemy != null || afterBattle ? 4 : 0;
    page = afterBattle && g.gymResult != null ? 'gymResult' : '';
  }

  void persist() {
    try {
      lib.save(g.encode());
      saveError = false;
    } on SqliteException {
      saveError = true;
    }
  }

  void refresh(VoidCallback change) => setState(change);
  void flash() {
    if (!MediaQuery.disableAnimationsOf(context)) glint.forward(from: 0);
  }

  void act(VoidCallback change) {
    final previous = g.enemy;
    setState(() {
      advanceClock(nowSeconds());
      change();
      if (!g.exploring) aiMonitor = null;
      if (previous != null && g.enemy == null && g.gymResult != null) {
        page = 'gymResult';
      }
      if (g.enemy != previous && g.enemy?.shiny == true && arriving == null) {
        flash();
      }
      persist();
    });
  }

  // Commit and save the full turn before showing it. Navigating away only
  // skips the presentation, never the counterattack or its PP cost.
  void playTurn(VoidCallback command) {
    if (turnPlayback != null ||
        arriving != null ||
        g.enemy == null ||
        tab != 4) {
      return;
    }
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    act(() {
      final steps = g.recordTurn(command);
      if (steps.isNotEmpty && !reduceMotion) turnPlayback = steps;
    });
  }

  bool canOpenTab(int index) => g.playing || index == 0 || index == 3;

  void moveTab(int direction) {
    var next = tab;
    if (next == _settingsPage) next = direction > 0 ? -1 : tabs.length;
    do {
      next = (next + direction) % tabs.length;
    } while (!canOpenTab(next));
    go(next);
  }

  void go(int index, [String sub = '']) => setState(() {
    turnPlayback = null;
    arriving = null;
    if (showingEvent) return;
    pendingBackup = null;
    glint.reset();
    if (index == 1) {
      restocking = tab == 4 && page == 'balls';
      shelf = Shelf.balls;
      receipt = '';
    }
    if (sub == 'balls') selectedBall = -1;
    storageFromCenter = tab == 5 && index == 2 && sub == 'storage';
    tab = index;
    page = sub;
    if (sub == 'preview' && pose.isShiny) flash();
  });
  void sub(String name) => setState(() {
    arriving = null;
    pendingBackup = null;
    if (name == 'balls') selectedBall = -1;
    page = name;
    if (name == 'preview' && pose.isShiny) flash();
  });
  void back() {
    if (arriving != null) {
      refresh(() => arriving = null);
      return;
    }
    if (turnPlayback != null) {
      refresh(() => turnPlayback = null);
      return;
    }
    if (showingProgress) {
      if (lessonSlot != null) {
        refresh(() => lessonSlot = null);
      } else {
        confirmEvent(g.progressEvent!);
      }
      return;
    }
    if (showingEvolution) {
      closeEvolutionEvent();
      return;
    }
    if (page == 'clue') {
      sub(clueReturn);
      return;
    }
    if (page == 'special' && tab == 0) {
      sub('map');
      return;
    }
    if (page == 'habitat') {
      if (habitatTrail.isNotEmpty) {
        refresh(() => pickId(habitatTrail.removeLast()));
        return;
      }
      sub(habitatReturn);
      return;
    }
    if (page == 'storage' && storageFromCenter) {
      go(5);
      return;
    }
    if (page == 'stored') {
      sub('storage');
      return;
    }
    if (page == 'compare' || page == 'release') {
      sub(g.box.contains(managed) ? 'stored' : 'detail');
      return;
    }
    if (page == 'badgeArt') {
      sub('badges');
      return;
    }
    if (page == 'lineup' || page == 'badges' || page == 'roster') {
      sub('gyms');
      return;
    }
    if (page == 'gyms' && gymFromMap) {
      go(0, 'map');
      return;
    }
    if (page == 'teach') {
      sub('manageItem');
      return;
    }
    if (page == 'equipment') {
      sub('detail');
      return;
    }
    if (tab == 1 && page.isEmpty && restocking && g.enemy != null) {
      go(4, 'balls');
      return;
    }
    if (page == 'replaceMove' || page == 'moves') {
      sub(page == 'replaceMove' ? 'moves' : moveReturn);
      return;
    }
    if (page == 'evolve' || page == 'branches') {
      sub(
        page == 'evolve' && g.party[partySlot].routes.length > 1
            ? 'branches'
            : 'detail',
      );
      return;
    }
    if (page == 'preview') {
      sub(tab == 3 ? '' : 'images');
      return;
    }
    if (page == 'images') {
      go(_settingsPage);
      return;
    }
    if (page.isNotEmpty) {
      sub('');
      return;
    }
    go(0);
  }

  void pickId(int id) {
    selected = id;
    idField.text = '$id';
  }

  String get explorationAction =>
      g.exploration == ExplorationState.paused ? tr('탐험 재개') : tr('탐험 시작');

  void beginExploration() {
    if (g.progressEvent != null ||
        g.evolutionOffer != null ||
        partyEvolution != null ||
        evolutionResult != null) {
      return;
    }
    if (!g.playing || g.exploring || g.hasResult || importing) return;
    act(() {
      turnPlayback = null;
      arriving = null;
      tab = 0;
      page = '';
      pendingBackup = null;
      g.startExploration();
      updateAiPreview();
    });
    if (!saveError && desktop != null) {
      desktop!.syncPartner(g, usage: aiPreview);
      hideGame();
    }
  }

  void hideExploration() {
    act(() {});
    if (desktop != null && !saveError) hideGame();
  }

  void acknowledgeResult() {
    if (!g.hasResult || g.rewards.aiWindows.isNotEmpty) return;
    saveDecision((save) => g.acknowledgeExploration(persist: save));
  }

  @override
  Widget build(BuildContext context) {
    desktop?.sync(
      g,
      reduced: MediaQuery.disableAnimationsOf(context),
      usage: aiPreview,
    );
    final showPanel = g.exploring || g.hasResult;
    if (desktop != null && compact != showPanel) {
      compact = showPanel;
      compactWindow(compact);
    }
    return AbsorbPointer(
      absorbing: updates?.installing == true,
      child: showPanel ? explorationWindow() : consoleWindow(),
    );
  }

  Widget consoleWindow() => ConsoleWindow(
    child: Stack(
      children: [
        Positioned.fill(child: WindowDragArea(child: shell.frame())),
        const Positioned(
          right: 25,
          bottom: 44,
          width: 59,
          height: 37,
          child: WindowDragArea(resize: true, child: SizedBox.expand()),
        ),
        Positioned(
          left: 50,
          top: 42,
          width: 362,
          height: 479,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: ColoredBox(
              color: ink,
              child: Column(
                children: [
                  Container(
                    height: 36,
                    color: panel,
                    padding: const EdgeInsets.only(left: 13, right: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: WindowDragArea(
                            child: SizedBox.expand(
                              child: Row(
                                children: [
                                  const BallIcon(0, size: 19),
                                  gap(),
                                  Flexible(child: label(tr('포켓타임'), size: 15)),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (saveError)
                          label(tr('저장 실패'), color: red, size: 11)
                        else if (g.playing) ...[
                          const Icon(
                            Icons.confirmation_number_rounded,
                            size: 15,
                            color: gold,
                          ),
                          gap(5),
                          label(ticketCount, size: 12),
                          gap(12),
                        ],
                        click(
                          SizedBox(
                            width: 26,
                            height: 30,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Icon(
                                  Icons.settings_outlined,
                                  size: 18,
                                  color: tab == _settingsPage ? mint : muted,
                                ),
                                if (updates?.release != null)
                                  const Positioned(
                                    right: 0,
                                    top: 2,
                                    child: Icon(
                                      Icons.circle,
                                      color: red,
                                      size: 8,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          showingEvent ? null : () => go(_settingsPage),
                          tip: tr('설정 열기'),
                        ),
                        gap(4),
                        const SizedBox(
                          height: 14,
                          width: 1,
                          child: ColoredBox(color: line),
                        ),
                        gap(4),
                        WindowActions(beforeClose: persist),
                      ],
                    ),
                  ),
                  if (!showingEvent)
                    Container(
                      height: 34,
                      decoration: const BoxDecoration(
                        color: panel,
                        border: Border.symmetric(
                          horizontal: BorderSide(color: raised),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          for (final (i, name) in tabs.indexed)
                            Expanded(
                              child: click(
                                Container(
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    color: tab == i
                                        ? const Color(0xff36374e)
                                        : Colors.transparent,
                                  ),
                                  child: label(
                                    tr(name),
                                    size: 12,
                                    color: tab == i ? Colors.white : muted,
                                  ),
                                ),
                                canOpenTab(i) ? () => go(i) : null,
                              ),
                            ),
                        ],
                      ),
                    ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: KeyedSubtree(
                        key: ValueKey('$tab/$page'),
                        child: showingProgress
                            ? progressScreen(g.progressEvent!)
                            : showingEvolution
                            ? evolutionEvent()
                            : content(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        for (final (x, y, w, h, tip, fn)
            in <(double, double, double, double, String, VoidCallback)>[
              (54, 583, 25, 27, tr('이전 탭'), () => moveTab(-1)),
              (106, 583, 25, 27, tr('다음 탭'), () => moveTab(1)),
              (79, 558, 26, 26, tr('홈'), () => go(0)),
              (79, 610, 26, 26, tr('도트 관리'), () => go(_settingsPage, 'images')),
              (179, 604, 44, 31, tr('설정'), () => go(_settingsPage)),
              (234, 604, 43, 31, tr('탐험 시작 / 재개'), beginExploration),
              (306, 581, 44, 44, tr('뒤로'), back),
              (362, 560, 45, 46, tr('배틀 화면'), () => go(g.playing ? 4 : 0)),
            ])
          Positioned(
            left: x,
            top: y,
            width: w,
            height: h,
            child: click(const SizedBox.expand(), fn, tip: tip),
          ),
      ],
    ),
  );
  Widget content() {
    if (g.playing && page == 'special') return legendList();
    if (g.playing && page == 'clue') return legendCard();
    if (tab == _settingsPage) return settings();
    if (tab == 3) return dex();
    if (!g.playing) return starter();
    return switch (tab) {
      1 => shop(),
      2 => party(),
      4 => battle(),
      5 => center(),
      _ => home(),
    };
  }

  Widget starter() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      heading(tr('첫 파트너를 골라 줘'), languageButton()),
      gap(4),
      label(tr('함께 출발할 지방과 한 마리를 선택해.'), color: muted, size: 13),
      gap(12),
      regionRow(starterRegion, (v) => setState(() => starterRegion = v)),
      gap(16),
      Row(
        children: [
          for (int i = 0; i < 3; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: click(
                  tile(
                    Column(
                      children: [
                        Portrait(lib, boundaries[starterRegion] + 3 * i, 56),
                        gap(),
                        label(speciesName(boundaries[starterRegion] + 3 * i)),
                        gap(6),
                        badge(
                          term(
                            catalog[boundaries[starterRegion] + 3 * i].types
                                .split(' · ')
                                .first,
                          ),
                          color: Color([0xff42864e, 0xffc45521, 0xff4077ca][i]),
                        ),
                        gap(10),
                        label(tr('선택'), color: mint, size: 13),
                      ],
                    ),
                    pad: 8,
                    stroke: line,
                  ),
                  () => act(() => g.start(starterRegion, i)),
                ),
              ),
            ),
        ],
      ),
      gap(13),
      tile(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            label(tr('첫 야생 조우는 무료야.'), color: gold),
            gap(5),
            label(tr('다른 지방에도 이 파트너와 함께 갈 수 있어.'), size: 13, color: muted),
          ],
        ),
      ),
      const Spacer(),
      button(
        tr('내 도트 가져오기'),
        () => go(_settingsPage, 'images'),
        icon: Icons.add_photo_alternate_outlined,
      ),
    ],
  );
  Widget regionRow(int selectedRegion, ValueChanged<int> tap) => Row(
    children: [
      for (final (i, v) in regions.indexed)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: button(
              v,
              () => tap(i),
              primary: selectedRegion == i,
              height: 33,
            ),
          ),
        ),
    ],
  );
}
