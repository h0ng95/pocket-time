part of 'game.dart';

// The three other regions' last areas also count toward the optional
// four-region route. Keep the snapshot and its validator in sync.
Iterable<int> _tripClues(int region, int area) sync* {
  yield* specials(region);
  if (region != 3 && area == 8) yield 493;
}

// Freeze the starting party and location, even if the player pauses, moves,
// evolves a partner or changes the party before resuming.
class _ClueTrip {
  _ClueTrip(Game g)
    : region = g.region,
      area = g.area,
      partner = g.party.first.serial,
      species = [for (final m in g.party) m.id],
      eligible = {
        for (final id in _tripClues(g.region, g.area))
          if (g.legendTrail(id) case final trail
              when trail._eligible && !trail.complete)
            id,
      };

  final int region, area, partner;
  final List<int> species;
  final Set<int> eligible;
  Set<String> get types => {
    for (final n in species) ...catalog[n].types.split(' · '),
  };

  Map<String, Object> toJson() => {
    'region': region,
    'area': area,
    'partner': partner,
    'species': species,
    'eligible': eligible.toList(),
  };

  _ClueTrip.read(Map data)
    : region = data['region'],
      area = data['area'],
      partner = data['partner'],
      species = List<int>.from(data['species']),
      eligible = Set<int>.from(data['eligible']) {
    if (region < 0 ||
        region >= habitats.length ||
        area < 0 ||
        area >= habitats[region].length ||
        partner <= 0 ||
        species.isEmpty ||
        species.length > 6 ||
        species.any((n) => n < 1 || n > speciesCount) ||
        !_tripClues(region, area).toSet().containsAll(eligible)) {
      throw const FormatException('잘못된 탐험 시작 기록');
    }
  }
}

class LegendJournal {
  // Species -> objective slot (area, type, species or individual) -> minutes.
  final _minutes = <int, Map<String, int>>{};
  final _legacy = <int>{}, _grants = <int>{}, _news = <int>{};
  bool _sinnohRematch = false;
  _ClueTrip? _trip;

  List<int> get news => List.unmodifiable(_news);
  bool inherited(int id) => _legacy.contains(id) || _grants.contains(id);
  String? get origin =>
      _trip == null ? null : habitats[_trip!.region][_trip!.area].name;
  int? get originRegion => _trip?.region;

  void _begin(Game g) {
    _news.clear();
    _trip = _ClueTrip(g);
  }

  void _cancel() {
    _trip = null;
    _news.clear();
  }

  void _finish(Game g) {
    final trip = _trip;
    if (trip == null) return; // A pre-journal session has no reliable origin.
    // Evaluate everything against the same pre-completion state. New stages
    // become eligible next session, regardless of national Dex order.
    final changes = <int, Map<String, int>>{};
    for (final id in trip.eligible) {
      final quest = g._trail(id, trip);
      if (quest._updates.isNotEmpty) changes[id] = quest._updates;
    }
    for (final entry in changes.entries) {
      (_minutes[entry.key] ??= {}).addAll(entry.value);
      if (g.cluesVisible(entry.key)) _news.add(entry.key);
    }
  }

  Map<String, Object> _save(ExplorationState state) => {
    'rules': 2,
    'minutes': {
      for (final entry in _minutes.entries) '${entry.key}': entry.value,
    },
    'inherited': _legacy.toList(),
    'investigated': _grants.toList(),
    'rematch': _sinnohRematch,
    if (state != ExplorationState.ready && _trip != null) 'trip': _trip!,
    if (state == ExplorationState.completed) 'news': _news.toList(),
  };

  void _load(Game g, Map? data) {
    if (data == null) {
      // Only derive old rights once, across ALL regions (including inactive ones).
      for (var r = 0; r < regions.length; r++) {
        for (final id in specials(r)) {
          if (g.hasRegionalPass(id) ||
              g.fixed.containsKey(id) ||
              g.retries.containsKey(id) ||
              g.completed.contains(id)) {
            _legacy.add(id);
          }
        }
      }
      return;
    }
    void check(bool ok) {
      if (!ok) throw const FormatException('잘못된 단서 기록');
    }

    final valid = {for (var r = 0; r < regions.length; r++) ...specials(r)};
    void readIds(String key, Set<int> target) {
      target.addAll(List<int>.from(data[key]));
      check(valid.containsAll(target));
    }

    final rules = data['rules'] ?? 1;
    check(rules == 1 || rules == 2);
    readIds('inherited', _legacy);
    readIds('investigated', _grants);
    _sinnohRematch = data['rematch'] as bool;
    for (final e in (data['minutes'] as Map).entries) {
      final id = int.parse(e.key);
      check(valid.contains(id));
      final row = Map<String, int>.from(e.value);
      final limits = g.legendTrail(id)._limits;
      for (final entry in row.entries) {
        final key = entry.key;
        final index = int.tryParse(key);
        // Fixed stages share limits with the quest definition. The remaining
        // buckets are keyed by a zone, a partner serial, a species or a type.
        final limit =
            limits[key] ??
            switch (id) {
              151 || 250 when RegExp(r'^[0-8]$').hasMatch(key) => 15,
              251 when RegExp(r'^away[02-8]$').hasMatch(key) => 25,
              380 when RegExp(r'^[1-9][0-9]{0,17}/[14]$').hasMatch(key) => 25,
              386
                  when catalog
                      .skip(1)
                      .any((s) => s.types.split(' · ').contains(key)) =>
                15,
              481 || 490
                  when index != null &&
                      index >= 1 &&
                      index <= speciesCount &&
                      key == '$index' =>
                id == 481 ? 15 : 25,
              _ => 0,
            };
        check(entry.value > 0 && entry.value <= limit);
      }
      // Old saves only counted total time. Credit the part of the new
      // subgoal that no longer fits in the remaining minutes, once.
      if (rules == 1) {
        final migration = switch (id) {
          144 => ('6', 'waterOrIce', 75),
          385 => ('-1', '5', 175),
          483 => ('-1', '3', 100),
          _ => null,
        };
        if (migration != null) {
          final (total, part, target) = migration;
          final credit = (row[total] ?? 0) - (target - 25);
          if (credit > 0) row[part] = max(row[part] ?? 0, credit);
        }
      }
      _minutes[id] = row;
    }
    if (data['trip'] != null) {
      check(g.exploration != ExplorationState.ready);
      _trip = _ClueTrip.read(data['trip']);
    }
    if (data['news'] != null) {
      check(g.hasResult);
      readIds('news', _news);
    }
  }
}

class ClueStep {
  const ClueStep(
    this.title,
    this.value,
    this.target, {
    this.area,
    this.timed = false,
    this.active = true,
    this.notes = const [],
  });
  final String title;
  final int value, target;
  final int? area;
  final bool active, timed;
  final List<String> notes;
  bool get done => value >= target;
  String get counter =>
      timed ? tr('{0} / {1}분', [value, target]) : '$value / $target';
}

class LegendTrail {
  LegendTrail(this.id);
  final int id;
  final steps = <ClueStep>[];
  final _updates = <String, int>{};
  final _limits = <String, int>{};
  bool _eligible = true;
  bool get complete => steps.every((part) => part.done);
  ClueStep? get next => steps.where((s) => s.active && !s.done).firstOrNull;
  double get fraction =>
      steps.fold<double>(0, (v, s) => v + min(1.0, s.value / s.target)) /
      steps.length;
}

extension LegendaryQuests on Game {
  int registeredLegends(int r) =>
      caught.where((n) => regionOf(n) == r && rankOf(n) == 1).length;
  int _ordinary(int r) =>
      caught.where((n) => regionOf(n) == r && rankOf(n) == 0).length;
  bool cluesVisible(int id) => badges[regionOf(id)] >= 6;
  bool hasRegionalPass(int id) {
    final r = regionOf(id);
    return rankOf(id) > 0 &&
        badges[r] == 8 &&
        (rankOf(id) == 1 || registeredLegends(r) >= 3);
  }

  bool hasSpecialAccess(int id) =>
      rankOf(id) > 0 &&
      (journal.inherited(id) ||
          fixed.containsKey(id) ||
          completed.contains(id) ||
          (hasRegionalPass(id) && legendTrail(id).complete));

  // Party membership is the only non-monotonic shortcut. Latch it on
  // save and before removing a member, without inventing time on Route 217.
  bool get _regisTogether =>
      party.map((m) => m.id).toSet().containsAll([377, 378, 379]);

  void _rememberRegis() {
    if (badges[3] == 8 &&
        _regisTogether &&
        caught.containsAll([377, 378, 379])) {
      journal._grants.add(486);
    }
  }

  LegendTrail legendTrail(int id) => _trail(id, null);

  // The same steps power the card, the progress meter and the completion
  // transaction. Only the latter supplies a frozen trip and consumes updates.
  LegendTrail _trail(int id, _ClueTrip? trip) {
    final trail = LegendTrail(id);
    final r = regionOf(id);
    final times = journal._minutes[id] ?? const <String, int>{};
    final destination = habitats[r];
    final area = trip?.area;
    final types = trip?.types ?? const <String>{};
    String place(int i) => destination[i].name;
    void goal(
      String text,
      int value,
      int target, {
      int? where,
      bool timed = false,
      bool active = true,
      List<String> notes = const [],
    }) {
      trail.steps.add(
        ClueStep(
          text,
          min(value, target),
          target,
          area: where,
          timed: timed,
          active: active,
          notes: notes,
        ),
      );
    }

    void require(String text, int value, int target) {
      goal(text, value, target);
      if (value < target) trail._eligible = false;
    }

    void add(String key, int target) {
      final current = times[key] ?? 0;
      if (trip != null && current < target) {
        trail._updates[key] = min(target, current + focusMinutes);
      }
    }

    void visit(
      int location,
      int target, {
      String? type,
      String? slot,
      bool after = false,
      String? title,
      bool shortcut = false,
      bool matchesParty = true,
    }) {
      final active = trail._eligible && (!after || trail.complete);
      final key = slot ?? '$location';
      trail._limits[key] = target;
      final match = location == -1 || area == location;
      if (active &&
          match &&
          matchesParty &&
          (type == null || types.contains(type))) {
        add(key, target);
      }
      goal(
        title ??
            [
              if (location >= 0) place(location) else regions[r],
              if (type != null) tr('{0} 타입과 함께', [term(type)]),
            ].join(' · '),
        shortcut ? target : times[key] ?? 0,
        target,
        where: location >= 0 ? location : (region == r ? this.area : 0),
        timed: true,
        active: active,
      );
    }

    void registerAll(List<int> ids) {
      for (final n in ids) {
        require(tr('{0} 등록', [speciesName(n)]), caught.contains(n) ? 1 : 0, 1);
      }
    }

    // Each distinct slot must reach its own quota, including after short trips.
    void distinct(
      String caption,
      int count,
      int minutes,
      Iterable<String> keys,
      String Function(String) describe, {
      int? where,
      bool zones = false,
    }) {
      final records = times.entries.where((e) => e.key != 'end');
      final complete = records.where((e) => e.value >= minutes);
      final filled = complete.length;
      if (trail._eligible && filled < count) {
        for (final key in keys) {
          add(key, minutes);
        }
      }
      int? next = where;
      if (zones && filled < count) {
        next = destination
            .asMap()
            .keys
            .where((a) => (times['$a'] ?? 0) < minutes)
            .reduce((a, b) => (times['$a'] ?? 0) >= (times['$b'] ?? 0) ? a : b);
      }
      goal(
        caption,
        filled,
        count,
        where: next,
        active: trail._eligible,
        notes: [
          for (final e in (filled >= count ? complete.take(count) : records))
            '${describe(e.key)}  ${tr('{0} / {1}분', [e.value, minutes])}',
        ],
      );
    }

    switch (id) {
      case 144:
        visit(6, 75);
        visit(
          6,
          25,
          slot: 'waterOrIce',
          title: tr('쌍둥이섬 · 물 또는 얼음 타입과 함께'),
          matchesParty: types.contains('물') || types.contains('얼음'),
        );
      case 145:
        visit(4, 25);
        visit(7, 25, after: true);
      case 146:
        visit(7, 25, type: '불꽃', slot: 'fire');
        visit(7, 25, type: '비행', slot: 'flying');
      case 150:
        require(tr('관동 일반종 등록'), _ordinary(0), 75);
        visit(8, 50, after: true);
      case 151:
      case 250:
        final count = id == 151 ? 5 : 7;
        distinct(
          tr('서로 다른 {0}개 구역 · 각 15분', [count]),
          count,
          15,
          [if (area != null) '$area'],
          (key) => place(int.parse(key)),
          zones: true,
        );
        visit(id == 151 ? 0 : 5, 15, slot: 'end', after: true);
      case 243:
      case 244:
      case 245:
        visit(5, 25);
        final path = switch (id) {
          243 => [0, 1, 6],
          244 => [2, 8],
          _ => [4, 6],
        };
        for (final a in path) {
          visit(a, id == 243 ? 15 : 25, after: true);
        }
      case 249:
        trail._limits.addAll({'4': 75, '6': 25});
        final lake = times['6'] ?? 0;
        final islands = times['4'] ?? 0;
        if (area == 4) add('4', 75);
        if (area == 6) add('6', 25);
        goal(
          place(4),
          islands + lake,
          75,
          where: 4,
          timed: true,
          notes: [
            tr('분노의호수 대체 시간 {0}/25분', [lake]),
          ],
        );
      case 251:
        visit(1, 25);
        final away = destination.asMap().keys.where((a) => a != 1);
        final best = away.map((a) => times['away$a'] ?? 0).reduce(max);
        if (trail.complete && best < 25 && area != null && area != 1) {
          add('away$area', 25);
        }
        goal(
          tr('성도 · 숲을 제외한 한 곳'),
          best,
          25,
          active: trail.complete,
          where: away.firstWhere((a) => (times['away$a'] ?? 0) == best),
          timed: true,
          notes: [
            for (final a in away)
              if (times.containsKey('away$a'))
                '${place(a)}  ${times["away$a"]}/25',
          ],
        );
        visit(1, 25, after: true, slot: 'return');
      case 377:
        visit(2, 25, type: '바위');
      case 378:
        visit(7, 50);
      case 379:
        visit(6, 25, type: '강철');
      case 380:
        // Keep BOTH routes per individual. Never pair two members of the
        // same species and never lose a partly completed route when swapping.
        final current = party.firstOrNull?.serial ?? 0;
        final serials = {
          for (final key in times.keys) int.parse(key.split('/').first),
          current,
        };
        int score(int n) => (times['$n/1'] ?? 0) + (times['$n/4'] ?? 0);
        final best = serials.reduce((a, b) => score(a) >= score(b) ? a : b);
        final serial = score(best) >= 50 ? best : trip?.partner ?? current;
        for (final a in [1, 4]) {
          visit(
            a,
            25,
            slot: '$serial/$a',
            title: tr('{0} · 같은 파트너', [place(a)]),
          );
        }
      case 381:
        visit(0, 15);
        visit(4, 15, after: true);
        visit(5, 15, after: true);
      case 382:
        visit(4, 25, type: '물');
        visit(7, 25);
      case 383:
        visit(3, 25, type: '땅');
        visit(2, 25);
      case 384:
        registerAll([382, 383]);
        visit(8, 50, after: true);
      case 385:
        visit(-1, 175);
        visit(5, 25, title: tr('그중 {0}', [place(5)]));
      case 386:
        distinct(
          tr('유성의폭포 · 4개 타입 각 15분'),
          4,
          15,
          area == 5 ? types : const [],
          term,
          where: 5,
        );
      case 480:
        require(tr('신오 일반종 등록'), _ordinary(3), 35);
      case 481:
      case 490:
        if (id == 490) registerAll([489]);
        final a = id == 481 ? 5 : 4;
        final mins = id == 481 ? 15 : 25;
        final required = id == 481 ? 3 : 2;
        distinct(
          tr('{0} · 파트너 {1}종 각 {2}분', [place(a), required, mins]),
          required,
          mins,
          [if (trip != null && area == a) '${trip.species.first}'],
          (key) => speciesName(int.parse(key)),
          where: a,
        );
      case 482:
        require(tr('신오 관장 재대결 승리'), journal._sinnohRematch ? 1 : 0, 1);
      case 483:
      case 484:
        for (final n in [480, 481, 482]) {
          require(
            tr('{0} 단서 완성', [speciesName(n)]),
            legendTrail(n).complete ? 1 : 0,
            1,
          );
        }
        if (id == 483) {
          visit(-1, 100);
          visit(3, 25, title: tr('그중 {0}', [place(3)]));
        } else {
          for (final a in [0, 4, 6, 3]) {
            visit(a, 15);
          }
        }
      case 485:
        visit(4, 25);
        visit(8, 25, after: true);
      case 486:
        registerAll([377, 378, 379]);
        visit(
          6,
          25,
          after: true,
          shortcut: _regisTogether || journal._grants.contains(486),
          title: tr('217번도로 · 세 마리 동행 시 즉시 완료'),
        );
      case 487:
        registerAll([483, 484]);
        visit(7, 25, after: true);
      case 488:
        for (final a in [2, 4, 7]) {
          visit(a, 15);
        }
      case 489:
        for (final a in [2, 4]) {
          visit(a, 25, type: '물');
        }
      case 491:
        require(
          tr('{0} 단서 완성', [speciesName(488)]),
          legendTrail(488).complete ? 1 : 0,
          1,
        );
        visit(7, 50, after: true);
      case 492:
        visit(1, 15, type: '풀');
        visit(5, 15, type: '풀', after: true);
        visit(0, 15, type: '풀', after: true);
      case 493:
        require(tr('네 지방 배지'), badgeCount, 32);
        registerAll([483, 484, 487]);
        // Either spend all 100 minutes on Mt. Coronet, or visit the
        // three other summits in any order and return for the final 25.
        const stops = ['kanto', 'johto', 'hoenn'];
        trail._limits.addAll({
          '3': 100,
          for (final key in stops) key: 25,
          'return': 25,
        });
        final away = [for (final key in stops) times[key] ?? 0];
        final visited = away.every((v) => v == 25);
        if (trip != null && trail._eligible) {
          if (trip.region == 3 && area == 3) {
            add('3', 100);
            if (visited) add('return', 25);
          } else if (trip.region != 3 && area == 8) {
            add(stops[trip.region], 25);
          }
        }
        final summit = times['3'] ?? 0;
        final lastVisit = times['return'] ?? 0;
        final tour = away.fold<int>(lastVisit, (sum, v) => sum + v);
        goal(
          tr('천관산 또는 네 지방 순례'),
          max(summit, tour),
          100,
          active: trail._eligible,
          where: 3,
          timed: true,
          notes: [
            tr('천관산 단독 {0}/100분', [summit]),
            tr('순례 · 세 곳을 마친 뒤 천관산으로 돌아와.'),
            for (var i = 0; i < 3; i++)
              tr('{0} {1}/25분', [habitats[i][8].name, away[i]]),
            tr('{0} {1}/25분', [place(3), lastVisit]),
          ],
        );
      default:
        throw ArgumentError.value(id, 'id');
    }
    return trail;
  }
}
