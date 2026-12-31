part of 'game.dart';

// Trainer consumables never enter the player's inventory.
enum GymItem {
  oran('오랭열매'),
  sitrus('자뭉열매'),
  lum('리샘열매'),
  chesto('유루열매'),
  herb('하양허브');

  const GymItem(this._label);
  final String _label;
  String get label => tr(_label);
}

class Rival {
  const Rival(
    this.species,
    this.level,
    this.moves, {
    this.opening,
    this.ability = 0,
    this.female = false,
    this.item,
  });
  final int species, level, ability;
  final List<int> moves;
  final int? opening;
  final bool female;
  final GymItem? item;

  Member create() {
    final m = Member(
      species,
      false,
      (level - 1) * Member.levelCost,
      List.filled(6, 15),
      abilitySlot: ability,
      personality: female ? 0 : 7,
    );
    m.moves._slots
      ..clear()
      ..addAll(moves);
    m.moves._pp
      ..clear()
      ..addEntries(moves.map((id) => MapEntry(id, moveDex[id]!.maxPp)));
    return m;
  }
}

class Gym {
  const Gym(
    this.id,
    this._name,
    this._badge,
    this.type,
    this._city,
    this._tactic,
    this.team,
  );
  final int id;
  final String _name, _badge, type, _city, _tactic;
  String get name => gymLeader(_name);
  String get badge => gymBadge(_badge);
  String get city => gymCity(_city);
  String get tactic => gymTip(_tactic);
  final List<Rival> team;
  int get region => id ~/ 8;
  int get stage => id % 8;
  int get capacity => team.length;
  int get level => team.map((r) => r.level).reduce(max);
  int levelAt(int slot) => team[slot].level;
  int get cap => level + 5;
  int get reward => 125 + stage * 25;
  String get unlock => habitats[region][stage + 1].name;
}

// Store only the inputs that can change while exploration continues. The
// permanent XP and EV counters keep accruing on the original party member.
class _GymStats {
  _GymStats(Member m, int cap)
    : level = min(cap, m.level),
      effort = [...m.ev],
      hp = m.hp,
      maxHp = m.maxHp;
  final int level, hp, maxHp;
  final List<int> effort;
  static int scaled(int hp, int from, int to) => (hp * to + from - 1) ~/ from;

  void apply(Member m) {
    m._limit = this;
    m.damage = m.maxHp - scaled(hp, maxHp, m.maxHp);
  }

  void release(Member m) {
    final left = m.hp, limitedMax = m.maxHp;
    m._limit = null;
    // Entering and immediately withdrawing must never generate free healing.
    final unchanged = left == scaled(hp, maxHp, limitedMax);
    final restored = unchanged
        ? scaled(hp, maxHp, m.maxHp)
        : scaled(left, limitedMax, m.maxHp);
    m.damage = m.maxHp - restored;
    m.moves._levelUp(m.id, m.level);
  }

  Map<String, dynamic> toJson() => {
    'level': level,
    'hp': hp,
    'maxHp': maxHp,
    'effort': effort,
  };
  _GymStats.read(Map data)
    : level = data['level'],
      hp = data['hp'],
      maxHp = data['maxHp'],
      effort = List<int>.from(data['effort']);
}

enum GymOutcome { victory, defeat, quit }

class GymResult {
  const GymResult(this.leader, this.outcome, this.reward);
  final Gym leader;
  final GymOutcome outcome;
  final int reward;
  Map<String, dynamic> toJson() => {
    'id': leader.id,
    'outcome': outcome.name,
    'reward': reward,
  };
}

// The currently active opponent lives in Game.enemy. A reserve keeps its
// own participant list so forced switches cannot duplicate effort rewards.
typedef _Reserve = ({int index, Member member, Set<int> participants});

class GymMatch {
  GymMatch(this.leader, List<int> order) : slots = List.unmodifiable(order);
  final Gym leader;
  final List<int> slots;
  final _bench = <_Reserve>[];
  bool _switched = false;
  // The same species can appear twice, even with the exact same moves.
  // A pre-revision v7 match keeps its live team until the match ends.
  int _activeIndex = 0;
  int get activeIndex => _activeIndex;
  bool get legacy => _activeIndex < 0;
  int get capacity =>
      legacy ? const [2, 2, 3, 3, 3, 4, 4, 4][leader.stage] : leader.capacity;
  final _spent = <int>{};
  Rival? get current => legacy ? null : leader.team[_activeIndex];
  GymItem? get item => _spent.contains(_activeIndex) ? null : current?.item;
  int get remaining => _bench.length + 1;
  Iterable<Member> get bench => _bench.map((e) => e.member);
  Map<String, dynamic> toJson() => {
    'id': leader.id,
    'slots': slots,
    if (!legacy) 'rosterIndex': _activeIndex,
    if (!legacy) 'spent': _spent.toList(),
    'switched': _switched,
    'bench': [
      for (final r in _bench)
        {
          if (!legacy) 'index': r.index,
          'member': r.member,
          'participants': r.participants.toList(),
        },
    ],
  };
  GymMatch.read(Map data)
    : leader = gyms[data['id']],
      slots = List<int>.unmodifiable(data['slots']),
      _switched = data['switched'] {
    _activeIndex = data['rosterIndex'] ?? -1;
    _spent.addAll(List<int>.from(data['spent'] ?? const []));
    for (final row in data['bench']) {
      _bench.add((
        index: row['index'] ?? -1,
        member: Member.read(row['member'], version: 7),
        participants: Set<int>.from(row['participants']),
      ));
    }
  }

  bool _validRoster(Member active) {
    if (legacy) {
      return _activeIndex == -1 &&
          remaining <= capacity &&
          _spent.isEmpty &&
          _bench.every((r) => r.index == -1);
    }
    final used = <int>{};
    bool valid(int index, Member m) {
      if (index < 0 || index >= capacity || !used.add(index)) return false;
      final expected = leader.team[index];
      return m.id == expected.species &&
          m.level == expected.level &&
          m.abilitySlot == expected.ability &&
          (m.female == null || m.female == expected.female) &&
          m.moves.length == expected.moves.length &&
          expected.moves.indexed.every((p) => m.moves[p.$1].id == p.$2);
    }

    return valid(_activeIndex, active) &&
        _bench.every((r) => valid(r.index, r.member)) &&
        _spent.every(
          (i) => i >= 0 && i < capacity && leader.team[i].item != null,
        );
  }
}

extension GymChallenge on Game {
  Iterable<int> get combatSlots =>
      _match?.slots ?? Iterable<int>.generate(party.length);
  Iterable<Member> get combatTeam => combatSlots.map((i) => party[i]);
  Iterable<Member> get opposingTeam sync* {
    if (enemy != null) yield enemy!;
    if (_match != null) yield* _match!.bench;
  }

  int get badgeCount => badges.fold(0, (total, n) => total + n);
  Gym get currentGym => gyms[region * 8 + min(7, badges[region])];
  bool accessible(Gym leader) =>
      leader.region == region &&
      leader.stage <= badges[region] &&
      gyms.contains(leader);

  bool enterGym(Gym leader, List<int> order) {
    if (enemy != null ||
        !accessible(leader) ||
        order.isEmpty ||
        order.length > leader.capacity ||
        order.toSet().length != order.length ||
        order.any((i) => i < 0 || i >= party.length || party[i].hp == 0)) {
      return false;
    }
    final battle = GymMatch(leader, order);
    for (final (i, entry) in leader.team.indexed) {
      final m = entry.create();
      if (i == 0) {
        enemy = m;
      } else {
        battle._bench.add((index: i, member: m, participants: <int>{}));
      }
    }
    _match = battle;
    for (final m in combatTeam) {
      _GymStats(m, leader.cap).apply(m);
    }
    _beginBattle(trainer: true, fixedEncounter: false);
    return true;
  }

  void _restoreGym(Map data) {
    if (data['gymResult'] case final Map result) {
      gymResult = GymResult(
        gyms[result['id']],
        GymOutcome.values.byName(result['outcome']),
        result['reward'],
      );
    }
    if (data['gymMatch'] case final Map saved) {
      final battle = GymMatch.read(saved);
      final slots = battle.slots, leader = battle.leader;
      _match = battle;
      final cap = battle.legacy ? 8 + 9 * leader.stage : leader.cap;
      if (!gym ||
          special ||
          enemy == null ||
          !accessible(leader) ||
          !slots.contains(active) ||
          slots.toSet().length != slots.length ||
          slots.length > battle.capacity ||
          slots.any((i) => i < 0 || i >= party.length) ||
          !_gymParticipants.every(slots.contains) ||
          battle._bench.any((r) => !r.participants.every(slots.contains)) ||
          !battle._validRoster(enemy!) ||
          opposingTeam.any((m) => m.hp == 0) ||
          combatTeam.any((m) => m._limit == null || m.level > cap)) {
        throw const FormatException('잘못된 관장전 출전 기록');
      }
    }
    for (final (i, m) in party.indexed) {
      if ((m._limit != null) != (_match?.slots.contains(i) ?? false)) {
        throw const FormatException('잘못된 관장전 레벨 상한');
      }
    }
  }

  void _leaveGym() {
    final battle = _match;
    // A pre-v7 save may still be in its original single-opponent match.
    final leader = battle?.leader ?? currentGym;
    final outcome = wiped
        ? GymOutcome.defeat
        : enemy!.hp == 0 && (battle?.remaining ?? 1) == 1
        ? GymOutcome.victory
        : GymOutcome.quit;
    int reward = 0;
    if (outcome == GymOutcome.victory &&
        badges[leader.region] == leader.stage) {
      badges[leader.region]++;
      reward = leader.reward;
      points += reward;
    } else if (outcome == GymOutcome.victory &&
        leader.region == 3 &&
        badges[leader.region] > leader.stage) {
      journal._sinnohRematch = true;
    }
    gymResult = GymResult(leader, outcome, reward);
    for (final m in combatTeam) {
      final count = m.moves._pp.length;
      m._limit?.release(m);
      if (_events.any((e) => e is LevelReport && e.member == m)) {
        _lessons(m, EvolutionOrigin.battle, m.moves._pp.keys.skip(count));
      }
    }
    _match = null;
  }
}
