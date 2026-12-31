import 'dart:convert';
import 'dart:math';

import 'ai_usage.dart';
import 'catalog.dart';
import 'i18n.dart';
import 'stat_data.dart';

part 'evolution.dart';
part 'evolution_data.dart';
part 'regions.dart';
part 'legendary_quests.dart';
part 'exploration_rewards.dart';
part 'progress_events.dart';
part 'collection_rules.dart';
part 'region_data.dart';
part 'moves.dart';
part 'move_data.dart';
part 'items.dart';
part 'item_data.dart';
part 'gyms.dart';
part 'gym_data.dart';
part 'ability_data.dart';
part 'battle_state.dart';
part 'battle.dart';
part 'battle_timeline.dart';
part 'battle_rules.dart';
part 'battle_effects.dart';

const speciesCount = 493;
List<String> get regions => [term('관동'), term('성도'), term('호연'), term('신오')];
const boundaries = [1, 152, 252, 387, 494];
const prices = [25, 60, 100];
List<String> get ballNames => [term('몬스터볼'), term('슈퍼볼'), term('하이퍼볼')];
String number(int n) => n.toString().padLeft(3, '0');
String clockText(int seconds) =>
    '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
int nowSeconds() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

String speciesName(int id) => term(catalog[id].name);
double battleSize(int id) => catalog[id].size;
int regionOf(int id) => boundaries.indexWhere((n) => n > id) - 1;
int rankOf(int id) => catalog[id].rank;
List<int> specials(int region) => [
  for (var i = boundaries[region]; i < boundaries[region + 1]; i++)
    if (rankOf(i) > 0) i,
];

extension AbilityText on Ability {
  String get displayName => term(label);
}

enum Stat {
  hp('HP'),
  attack('공격'),
  defense('방어'),
  spAttack('특수공격'),
  spDefense('특수방어'),
  speed('스피드');

  const Stat(this._label);
  final String _label;
  String get label => tr(_label);
}

class Member {
  Member(
    this.id,
    this.shiny,
    this._xp,
    this.iv, {
    this.nature = 0,
    this.personality = 0,
    this.abilitySlot = 0,
  }) : ev = List.filled(6, 0) {
    moves = MoveSet.atLevel(id, level);
  }
  factory Member.roll(int id, Random rng, {int level = 1, bool wild = true}) =>
      Member(
        id,
        wild && rng.nextInt(256) == 0,
        (level - 1) * levelCost,
        List.generate(6, (_) => rng.nextInt(32)),
        nature: rng.nextInt(natures.length),
        personality: rng.nextInt(80),
        abilitySlot: rng.nextInt(2),
      );
  static const levelCost = 168 * 3600 * 2 ~/ 99;
  int id, _xp;
  // Species can change on evolution. The trainer's serial stays with the
  // individual through evolution, party changes and storage.
  int _serial = 0;
  int get serial => _serial;
  int get xp => _xp;
  final bool shiny;
  final int nature, personality, abilitySlot;
  HeldItem? _held;
  HeldItem? get held => _held;
  Ability get ability {
    final choices = battleSpecies[id].abilities;
    return choices[abilitySlot % choices.length];
  }

  Status status = Status.healthy;
  int sleepTurns = 0;
  void cure() {
    status = Status.healthy;
    sleepTurns = 0;
  }

  int beautySeconds = 0;
  final List<int> iv, ev;
  late final MoveSet moves;
  final _deferredTargets = <int>{};
  int damage = 0, bond = 0;
  _GymStats? _limit;
  int get permanentLevel => min(100, 1 + xp ~/ levelCost);
  int get level => _limit?.level ?? permanentLevel;
  String get natureName => term(natures[nature].name);
  List<int> get base => speciesStats[id].base;
  int get totalEv => ev.fold(0, (sum, value) => sum + value);

  int natureEffect(Stat stat) {
    final n = natures[nature];
    if (n.up == n.down) return 0;
    if (n.up == stat.index) return 1;
    if (n.down == stat.index) return -1;
    return 0;
  }

  int stat(Stat stat) => _statAt(stat, level, _limit?.effort ?? ev);

  int _statAt(Stat stat, int level, List<int> effort) {
    final i = stat.index;
    final scaled = (2 * base[i] + iv[i] + effort[i] ~/ 4) * level ~/ 100;
    if (stat == Stat.hp) return id == 292 ? 1 : scaled + level + 10;
    return (scaled + 5) * (10 + natureEffect(stat)) ~/ 10;
  }

  void train(int defeatedId) {
    final fainted = hp == 0;
    final gains = speciesStats[defeatedId].yieldEv;
    var remaining = 510 - totalEv;
    for (int i = 0; i < gains.length && remaining > 0; i++) {
      final gain = min(remaining, min(gains[i], 255 - ev[i]));
      ev[i] += gain;
      remaining -= gain;
    }
    if (fainted) damage = maxHp;
  }

  int get maxHp => stat(Stat.hp);
  int get hp => max(0, maxHp - damage);

  // Bond counts weighted exploration seconds (3 for a partner, 2 otherwise).
  // Take the difference of cumulative totals to carry fractional XP across
  // ticks, saves and party changes without touching battle or bonus XP.
  void _earnExploration(int units) {
    final before = bond * 9 ~/ 10;
    bond += units;
    earn(bond * 9 ~/ 10 - before);
  }

  void earn(int amount) {
    final previous = level;
    final before = permanentLevel;
    final fainted = hp == 0;
    _xp = min(99 * levelCost, xp + amount);
    if (permanentLevel > before) _deferredTargets.clear();
    if (level > previous) moves._levelUp(id, level);
    if (fainted) damage = maxHp;
  }

  bool get hurt => damage > 0 || moves.depleted || status != Status.healthy;
  void heal() {
    damage = 0;
    cure();
    moves._heal();
  }

  String get name => '${shiny ? "☆ " : ""}${speciesName(id)}';
  Map<String, dynamic> toJson() => {
    'id': id,
    if (_serial != 0) 'serial': _serial,
    'shiny': shiny,
    'xp': xp,
    'iv': iv,
    'damage': damage,
    'moves': moves,
    if (_deferredTargets.isNotEmpty)
      'deferredTargets': _deferredTargets.toList(),
    'bond': bond,
    'nature': nature,
    'personality': personality,
    'abilitySlot': abilitySlot,
    if (_limit != null) 'gymStats': _limit,
    'held': _held?.name,
    'status': status.name,
    'sleepTurns': sleepTurns,
    'beautySeconds': beautySeconds,
    'ev': ev,
  };
  Member.read(Map<String, dynamic> m, {required int version})
    : id = m['id'],
      _serial = m['serial'] ?? 0,
      shiny = m['shiny'],
      _xp = m['xp'],
      iv = List<int>.from(m['iv']),
      damage = m['damage'],
      bond = m['bond'],
      nature = version == 1 ? 0 : m['nature'],
      abilitySlot = version < 5 ? (m['iv'][5] as int) % 2 : m['abilitySlot'],
      personality =
          m['personality'] ??
          ((m['iv'][0] as int) % 8 + (m['iv'][1] as int) % 10 * 8),
      beautySeconds = m['beautySeconds'] ?? 0,
      ev = version == 1
          ? [0, m['effort'] as int, 0, 0, 0, 0]
          : List<int>.from(m['ev']) {
    if (version >= 7 && m['gymStats'] != null) {
      _limit = _GymStats.read(m['gymStats']);
    }
    if (version >= 6 && m['held'] != null) {
      _held = HeldItem.values.byName(m['held']);
    }
    if (version >= 5) {
      status = Status.values.byName(m['status']);
      sleepTurns = m['sleepTurns'];
    }
    moves = version < 4
        ? MoveSet.migrate(id, level, List<int>.from(m['pp']))
        : MoveSet.read(m['moves']);
    if (m['deferredTargets'] case final List targets) {
      _deferredTargets.addAll(
        routes.map((r) => r.target).where(targets.contains),
      );
    }
    if (version == 1) {
      // Preserve the old HP fraction, including knockouts and survivors at 1 HP.
      final oldMax = 32 + level * 3 + iv[0] ~/ 4;
      damage = min(oldMax, damage) * maxHp ~/ oldMax;
    }
  }
}

enum ExplorationState { ready, running, paused, completed }

class Game {
  Game(this.last, {Random? random}) : rng = random ?? Random();
  static const ticketCap = 10;
  static const ticketInterval = 20 * 60;
  bool get ticketsFull => tickets >= ticketCap;
  final Random rng;
  int last,
      region = 0,
      area = 0,
      points = 0,
      tickets = 0,
      ticketTime = 0,
      pointTime = 0;
  int focus = 1500, sessions = 0, active = 0, turn = 1;
  int focusMinutes = 25, totalMinutes = 0;
  final focusDays = <int, int>{};
  static const defaultDailyGoal = 100;
  int _dailyGoal = defaultDailyGoal;
  int get dailyGoal => _dailyGoal;
  int get focusedToday => focusDays[today] ?? 0;

  void setDailyGoal(int minutes) {
    if (minutes < 5 || minutes > 1440 || minutes % 5 != 0) {
      throw const FormatException('잘못된 하루 집중 목표');
    }
    _dailyGoal = minutes;
  }

  // Use a local calendar date, independent of daylight-saving day lengths.
  static int dayNumber(int time) {
    final d = DateTime.fromMillisecondsSinceEpoch(time * 1000);
    return DateTime.utc(
      d.year,
      d.month,
      d.day,
    ).difference(DateTime.utc(1970)).inDays;
  }

  int get today => dayNumber(last);
  int get streak {
    int day = today;
    if (!focusDays.containsKey(day)) day--;
    int count = 0;
    while (focusDays.containsKey(day - count)) {
      count++;
    }
    return count;
  }

  ExplorationState exploration = ExplorationState.ready;
  ExplorationRewards rewards = ExplorationRewards();
  final journal = LegendJournal();
  // Opt-in is set by the host, never by an imported game.
  int aiTools = 0;
  bool exploredHere = false;
  bool get exploring => exploration == ExplorationState.running;
  bool get hasResult => exploration == ExplorationState.completed;
  bool get canSetDuration => exploration == ExplorationState.ready;
  int get completionBonus => focusMinutes * 3;

  void startExploration() {
    if (!playing || hasResult) return;
    if (canSetDuration) {
      for (final m in party) {
        _identify(m);
      }
      journal._begin(this);
    }
    exploration = ExplorationState.running;
  }

  void pauseExploration() {
    if (exploring) exploration = ExplorationState.paused;
  }

  void resetExploration() {
    if (hasResult) return;
    journal._cancel();
    rewards = ExplorationRewards();
    focus = focusMinutes * 60;
    exploration = ExplorationState.ready;
  }

  void acknowledgeExploration({void Function()? persist}) {
    if (!hasResult || rewards.aiWindows.isNotEmpty) return;
    final receipt = rewards;
    final previous = _events.length;
    _reportExploration();
    exploration = ExplorationState.ready;
    rewards = ExplorationRewards();
    _offerEvolution(EvolutionOrigin.exploration);
    try {
      persist?.call();
      journal._cancel();
    } catch (_) {
      _events.removeRange(previous, _events.length);
      exploration = ExplorationState.completed;
      rewards = receipt;
      _evolutionOffer = null;
      rethrow;
    }
  }

  void adjustFocus(int delta) {
    if (!canSetDuration) return;
    focusMinutes = (focusMinutes + delta).clamp(5, 120);
    resetExploration();
  }

  bool free = true, gym = false, special = false;
  String message = '';
  List<int> badges = [0, 0, 0, 0], balls = [5, 0, 0];
  List<Member> party = [], box = [];
  int _nextSerial = 1;
  void _identify(Member m) {
    if (m._serial == 0) m._serial = _nextSerial++;
  }

  Member? enemy;
  BattleField field = BattleField(0);
  _BattleRecorder? _recorder;
  final seen = <int>{},
      caught = <int>{},
      seenShiny = <int>{},
      caughtShiny = <int>{};
  final _wildHistory = <String, ({int id, bool repeat})>{};
  final retries = <int, int>{};
  final evolutionStock = <int, int>{};
  EvolutionOffer? _evolutionOffer;
  final _events = <ProgressEvent>[];
  final _machines = <int, int>{};
  final _bag = <HeldItem, int>{};
  final fixed = <int, Member>{};
  final completed = <int>{};
  final _gymParticipants = <int>{};
  GymMatch? _match;
  GymMatch? get match => _match;
  GymResult? gymResult;
  bool get playing => party.isNotEmpty;
  bool get wiped => combatTeam.every((m) => m.hp == 0);
  int get fee => wiped && points < 20 ? 0 : 20;
  bool get canHeal =>
      enemy == null && party.any((m) => m.hurt) && points >= fee;
  bool get canMeet =>
      playing &&
      enemy == null &&
      !wiped &&
      area <= badges[region] &&
      (free || tickets > 0);
  void register(Member m, {bool owned = false}) {
    seen.add(m.id);
    if (m.shiny) seenShiny.add(m.id);
    if (owned) {
      _identify(m);
      caught.add(m.id);
      if (m.shiny) caughtShiny.add(m.id);
    }
  }

  void start(int where, int choice) {
    if (playing) return;
    region = where;
    final m = Member.roll(boundaries[where] + choice * 3, rng, level: 5);
    party.add(m);
    register(m, owned: true);
  }

  /// Advance wall time for cooldowns, but credit at most the current timer.
  /// Returns true only on the tick that completes an exploration.
  bool tick(int now) {
    final previous = last;
    if (now <= last) return false;
    last = now;
    if (!playing || !exploring) return false;
    final seconds = min(now - previous, focus);
    exploredHere = true;
    final previousPoints = points, previousTickets = tickets;
    pointTime += seconds;
    points += 10 * (pointTime ~/ 300);
    pointTime %= 300;
    // Older saves may have up to 20 tickets and a partially earned ticket.
    // Freeze both while full. Only a newly reached cap discards excess time.
    if (!ticketsFull) {
      ticketTime += seconds;
      tickets = min(ticketCap, tickets + ticketTime ~/ ticketInterval);
      ticketTime = ticketsFull ? 0 : ticketTime % ticketInterval;
    }
    if (aiTools != 0) {
      rewards._recordAiTime(previous, previous + seconds, aiTools);
    }
    for (int i = 0; i < party.length; i++) {
      final m = party[i], gain = seconds * (i == 0 ? 3 : 2);
      _identify(m);
      rewards._credit(m, gain, partner: i == 0, eligible: aiTools != 0);
      if (m.id == 349 && habitat.water) {
        m.beautySeconds = min(255 * 300, m.beautySeconds + seconds);
      }
    }
    rewards.tickets += tickets - previousTickets;
    rewards.points += points - previousPoints;
    focus -= seconds;
    if (focus > 0) return false;
    sessions++;
    totalMinutes += focusMinutes;
    final day = dayNumber(previous + seconds);
    rewards.completedDay = day;
    focusDays[day] = (focusDays[day] ?? 0) + focusMinutes;
    points += completionBonus;
    rewards.points += completionBonus;
    focus = focusMinutes * 60;
    exploration = ExplorationState.completed;
    journal._finish(this);
    return true;
  }

  bool settleAi(AiUsage usage) {
    if (!hasResult || rewards.aiWindows.isEmpty) return false;
    rewards.aiWindows.clear();
    rewards.aiUsage = usage;
    rewards.aiPercent = usage.percent(focusMinutes);
    for (final m in companions) {
      final row = rewards.growth[m.serial];
      if (row == null) continue;
      final bonus = usage.bonus(row._eligibleXp, focusMinutes);
      if (bonus > 0) row._credit(m, bonus, bonus: true);
      row._eligibleXp = 0;
    }
    return true;
  }

  void heal() {
    if (!canHeal) return;
    points -= fee;
    for (final m in party) {
      m.heal();
    }
  }

  void partner(int index) {
    if (enemy == null) party.insert(0, party.removeAt(index));
  }

  bool replaceMove(Member member, int slot, int move) =>
      enemy == null &&
      party.contains(member) &&
      member.moves._replace(slot, move);

  void swap(int slot, int stored) {
    if (enemy != null ||
        slot < 0 ||
        slot >= party.length ||
        stored < 0 ||
        stored >= box.length) {
      return;
    }
    _rememberRegis();
    final old = party[slot];
    party[slot] = box[stored];
    box[stored] = old;
  }

  int specialCost(int id) => fixed.containsKey(id)
      ? 0
      : rankOf(id) == 2
      ? 5
      : 0;
  bool unlocked(int id) => regionOf(id) == region && hasSpecialAccess(id);
  bool canChallenge(int id) =>
      regionOf(id) == region && canTravelToChallenge(id);
  bool canTravelToChallenge(int id) =>
      hasSpecialAccess(id) &&
      !completed.contains(id) &&
      (retries[id] ?? 0) <= last &&
      tickets >= specialCost(id) &&
      playing &&
      !wiped &&
      enemy == null;
  void encounter({bool trainer = false, int? target}) {
    if (!playing || enemy != null || wiped) return;
    if (target != null) {
      if (!canChallenge(target)) return;
      tickets -= specialCost(target);
      enemy = fixed.putIfAbsent(
        target,
        () => Member.roll(target, rng, level: specialLevel(target)),
      )..heal();
    } else if (trainer) {
      final stage = badges[region];
      if (stage >= 8) return;
      final leader = gyms[region * 8 + stage];
      enterGym(leader, [
        for (final i
            in combatSlots.where((i) => party[i].hp > 0).take(leader.capacity))
          i,
      ]);
      return;
    } else {
      if (!canMeet) return;
      if (free) {
        free = false;
      } else {
        tickets--;
      }
      final id = _drawWild();
      enemy = Member.roll(
        id,
        rng,
        level: rankOf(id) == 1 ? wildLegendaryLevel : _drawWildLevel(),
      );
    }
    _beginBattle(trainer: false, fixedEncounter: target != null);
  }

  void _beginBattle({required bool trainer, required bool fixedEncounter}) {
    turn = 1;
    gym = trainer;
    special = fixedEncounter;
    gymResult = null;
    active = combatSlots.firstWhere((i) => party[i].hp > 0);
    if (gym) _gymParticipants.add(active);
    register(enemy!);
    message = trainer
        ? tr('{0} 관장 · {1} 출전!', [_match!.leader.name, enemy!.name])
        : fixedEncounter
        ? tr('{0} 등장!', [enemy!.name])
        : tr('야생 {0} 등장!', [enemy!.name]);
    field = BattleField(rng.nextInt(1 << 30));
    _Turn(this).enter();
  }

  void finish(String text, {bool captured = false}) {
    final foe = enemy!;
    if (special) {
      if (captured) {
        completed.add(foe.id);
        fixed.remove(foe.id);
        retries.remove(foe.id);
      } else {
        retries[foe.id] = last + 3600 * (rankOf(foe.id) == 1 ? 24 : 72);
      }
    }
    if (party[active].ability == Ability.naturalCure) party[active].cure();
    if (gym) _leaveGym();
    enemy = null;
    field = BattleField(0);
    _gymParticipants.clear();
    special = gym = false;
    active = 0;
    message = text;
    _offerEvolution(EvolutionOrigin.battle);
  }

  void run() {
    if (enemy != null) finish(gym ? tr('관장전에서 기권했어.') : tr('배틀을 종료했어.'));
  }

  CaptureOdds capture(int i) {
    final m = enemy!;
    return CaptureOdds(
      rate: captureRates[m.id],
      hp: m.hp,
      maxHp: m.maxHp,
      status: m.status,
      ball: i,
    );
  }

  double chance(int i) => capture(i).probability;

  void toss(int i) {
    if (enemy == null ||
        enemy!.hp == 0 ||
        wiped ||
        gym ||
        i < 0 ||
        i >= balls.length ||
        balls[i] <= 0 ||
        lockedTurn) {
      return;
    }
    final action = _Turn(this);
    balls[i]--;
    final result = ThrowResult(i, capture(i).checksPassed(action.random));
    _recorder?.toss = result;
    if (!result.caught) {
      action.resolve(missedBall: true);
      return;
    }
    final m = enemy!;
    _recorder?.capture(
      true,
      BattleStepKind.ball,
      message: tr('{0} 포획!', [m.name]),
    );
    final first = !caught.contains(m.id);
    register(m, owned: true);
    final full = party.length >= 6;
    (full ? box : party).add(m);
    _events.add(CatchReport(m, i, first));
    finish(
      tr('{0} 포획! {1}에 합류했어.', [m.name, full ? tr('보관함') : tr('파티')]),
      captured: true,
    );
  }

  String encode() {
    _rememberRegis();
    for (final m in companions) {
      _identify(m);
    }
    return jsonEncode({
      'version': 7,
      'legendJournal': journal._save(exploration),
      'nextSerial': _nextSerial,
      if (_events.isNotEmpty) 'progressEvents': _events,
      if (_match != null) 'gymMatch': _match,
      if (gymResult != null) 'gymResult': gymResult,
      'machines': _machines.map((key, n) => MapEntry('$key', n)),
      'bag': _bag.map((key, n) => MapEntry(key.name, n)),
      if (enemy != null) 'field': field,
      'wildHistory': _wildHistory.map(
        (key, v) => MapEntry(key, {'id': v.id, 'repeat': v.repeat}),
      ),
      'evolutionStock': evolutionStock.map((k, v) => MapEntry('$k', v)),
      if (evolutionOffer case final offer?)
        'pendingEvolution': offer.origin.name,
      'gymParticipants': _gymParticipants.toList(),
      'last': last,
      'region': region,
      'area': area,
      'points': points,
      'tickets': tickets,
      'ticketTime': ticketTime,
      'pointTime': pointTime,
      'focus': focus,
      'sessions': sessions,
      'turn': turn,
      'focusMinutes': focusMinutes,
      'dailyGoal': dailyGoal,
      'totalMinutes': totalMinutes,
      'focusDays': focusDays.map((k, v) => MapEntry('$k', v)),
      'active': active,
      'exploring': exploring,
      // Older v7 readers require both flags. Only one clock runs now.
      'focusing': exploring,
      if (exploration == ExplorationState.paused) 'paused': true,
      if (exploredHere) 'exploredHere': true,
      if (hasResult) 'pendingResult': true,
      if (exploration != ExplorationState.ready) 'explorationRewards': rewards,
      'free': free,
      'gym': gym,
      'special': special,
      'message': message,
      'badges': badges,
      'balls': balls,
      'party': party,
      'box': box,
      'enemy': enemy,
      'seen': seen.toList(),
      'caught': caught.toList(),
      'seenShiny': seenShiny.toList(),
      'caughtShiny': caughtShiny.toList(),
      'retries': retries.map((k, v) => MapEntry('$k', v)),
      'fixed': fixed.values.toList(),
      'completed': completed.toList(),
    });
  }

  factory Game.read(String text) {
    final m = jsonDecode(text) as Map<String, dynamic>;
    final version = m['version'];
    if (version is! int || version < 1 || version > 7) {
      throw const FormatException('지원하지 않는 저장 버전');
    }
    Member member(Map<String, dynamic> data) =>
        Member.read(data, version: version);
    List<int> ints(String key) => List<int>.from(m[key]);
    List<Member> members(String key) =>
        (m[key] as List).map((v) => member(v)).toList();
    final g = Game(m['last'])
      ..region = m['region']
      ..area = m['area']
      ..points = m['points']
      ..tickets = m['tickets']
      ..ticketTime = m['ticketTime']
      ..pointTime = m['pointTime']
      ..focus = m['focus']
      ..sessions = m['sessions']
      ..turn = m['turn'] ?? 1
      ..focusMinutes = m['focusMinutes'] ?? 25
      ..setDailyGoal(m['dailyGoal'] ?? defaultDailyGoal)
      ..totalMinutes = m['totalMinutes'] ?? (m['sessions'] as int) * 25
      ..active = m['active']
      ..free = m['free']
      ..gym = m['gym']
      ..special = m['special']
      ..message = m['message']
      ..badges = ints('badges')
      ..balls = ints('balls')
      ..party = members('party')
      ..box = members('box')
      ..enemy = m['enemy'] == null ? null : member(m['enemy'])
      ..seen.addAll(ints('seen'))
      ..caught.addAll(ints('caught'))
      ..seenShiny.addAll(ints('seenShiny'))
      ..caughtShiny.addAll(ints('caughtShiny'))
      ..completed.addAll(ints('completed'));
    // A legacy automatic expedition without an active timer must stay idle.
    final wasExploring = m['exploring'] as bool;
    final wasFocusing = m['focusing'] as bool;
    g.exploredHere = m['exploredHere'] as bool? ?? false;
    final pending = m['pendingResult'] as bool? ?? false;
    if (pending) {
      if (!g.playing ||
          wasExploring ||
          wasFocusing ||
          m['paused'] == true ||
          g.focus != g.focusMinutes * 60 ||
          m['explorationRewards'] == null) {
        throw const FormatException('잘못된 탐험 결과');
      }
      g.exploration = ExplorationState.completed;
    } else if (wasExploring && wasFocusing) {
      g.exploration = ExplorationState.running;
    } else if ((m['paused'] as bool? ?? false) ||
        g.focus < g.focusMinutes * 60) {
      g.exploration = ExplorationState.paused;
    }
    if (g.exploration != ExplorationState.ready) {
      final data = m['explorationRewards'];
      g.rewards = data == null
          ? ExplorationRewards(partial: g.focus < g.focusMinutes * 60)
          : ExplorationRewards.read(data);
      final seconds = g.rewards.aiWindows.fold<int>(
        0,
        (sum, w) => sum + w.to - w.from,
      );
      if (seconds > g.focusMinutes * 60 ||
          g.rewards.aiWindows.any((w) => w.to > g.last) ||
          (g.rewards.aiUsage != null && !pending)) {
        throw const FormatException('잘못된 AI 탐험 시간');
      }
    }
    if (version >= 6) {
      for (final e in (m['machines'] as Map).entries) {
        final move = int.parse(e.key);
        if (!machineUsers.containsKey(move) || e.value is! int || e.value < 0) {
          throw const FormatException('잘못된 기술머신 재고');
        }
        g._machines[move] = e.value;
      }
      for (final e in (m['bag'] as Map).entries) {
        if (e.value is! int || e.value < 0) {
          throw const FormatException('잘못된 도구 재고');
        }
        g._bag[HeldItem.values.byName(e.key)] = e.value;
      }
    }
    for (final e in (m['wildHistory'] as Map? ?? {}).entries) {
      g._wildHistory[e.key] = (
        id: e.value['id'] as int,
        repeat: e.value['repeat'] as bool,
      );
    }
    if (g.gym) {
      g._gymParticipants.addAll(
        version == 1 ? [g.active] : ints('gymParticipants'),
      );
    }
    g._restoreSerials(m['nextSerial']);
    if (m['progressEvents'] case final List events) {
      final bySerial = {
        for (final member in g.companions) member.serial: member,
      };
      for (final data in events) {
        g._events.add(ProgressEvent._read(data, bySerial));
      }
    }
    if (version >= 7) g._restoreGym(m);
    // Older saves kept the clinic prompt even after healing or swapping.
    if (g.enemy == null && g.message == '모두 지쳤어. 센터에서 치료해 줘.') {
      g.message = g.gymResult == null ? '' : tr('관장전 패배');
    }
    for (final e in (m['evolutionStock'] as Map? ?? {}).entries) {
      g.evolutionStock[int.parse(e.key)] = e.value;
    }
    for (final e in (m['focusDays'] as Map? ?? {}).entries) {
      g.focusDays[int.parse(e.key)] = e.value;
    }
    for (final e in (m['retries'] as Map).entries) {
      g.retries[int.parse(e.key)] = e.value;
    }
    for (final v in members('fixed')) {
      g.fixed[v.id] = v;
    }
    if (g.enemy != null) {
      g.field = version >= 5
          ? BattleField.read(m['field'])
          : BattleField(g.last ^ g.enemy!.id ^ g.turn);
      if (g.special) g.fixed[g.enemy!.id] = g.enemy!;
    }
    if (m['pendingEvolution'] case final String origin) {
      g._offerEvolution(EvolutionOrigin.values.byName(origin));
    }
    g.journal._load(g, m['legendJournal']);
    return g;
  }
}
