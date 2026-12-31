part of 'game.dart';

enum DexFilter {
  all('전체'),
  registered('등록만'),
  unregistered('미등록'),
  present('보유'),
  absent('미보유');

  const DexFilter(this._label);
  final String _label;
  String get label => tr(_label);
}

final _speciesIndex = [
  for (final entry in catalog)
    [entry.name, ...entry.types.split(' · ')].map(searchTerms).join('\n'),
];

bool matchesSpecies(int id, String normalizedQuery) =>
    _speciesIndex[id].contains(normalizedQuery);

/// A snapshot of the selected dex. Temporary filters never change the
/// generation's completion denominator or its permanent registration count.
class DexPage {
  DexPage(Game game, {this.generation = 0, this.shiny = false})
    : seen = shiny ? game.seenShiny : game.seen,
      registered = shiny ? game.caughtShiny : game.caught {
    RangeError.checkValueInInterval(generation, 0, regions.length);
    for (final m in game.companions) {
      if (!shiny || m.shiny) counts[m.id]++;
    }
    for (final id in species) {
      if (seen.contains(id)) discovered++;
      if (registered.contains(id)) collected++;
      if (game.caughtShiny.contains(id)) shinyCount++;
      held += counts[id];
    }
  }

  final int generation;
  final bool shiny;
  final Set<int> seen, registered;
  final counts = List.filled(speciesCount + 1, 0);
  int discovered = 0, collected = 0, shinyCount = 0, held = 0;
  int get first => generation == 0 ? 1 : boundaries[generation - 1];
  int get total =>
      (generation == 0 ? speciesCount + 1 : boundaries[generation]) - first;
  double get progress => collected / total;
  Iterable<int> get species => Iterable.generate(total, (i) => first + i);

  List<int> search(DexFilter filter, String query) {
    final text = searchKey(query.trim().replaceFirst(RegExp(r'^#(?=\d)'), ''));
    return species.where((id) {
      final include = switch (filter) {
        DexFilter.all => true,
        DexFilter.registered => registered.contains(id),
        DexFilter.unregistered => !registered.contains(id),
        DexFilter.present => counts[id] > 0,
        DexFilter.absent => counts[id] == 0,
      };
      if (!include) return false;
      if (text.isEmpty || number(id).contains(text)) return true;
      return seen.contains(id) && matchesSpecies(id, text);
    }).toList();
  }
}

enum SourceKind { wild, legendary, research, special, evolution, shedinja }

/// Preserve the difference between a generation of origin and the region
/// where a species is actually available in Pocket Time.
class DexSource {
  const DexSource(
    this.kind, {
    this.region,
    this.badges = 0,
    this.from,
    this.route,
  });
  final SourceKind kind;
  final int? region, from;
  final int badges;
  final Evolution? route;

  Habitat? get habitat =>
      kind == SourceKind.wild || kind == SourceKind.legendary
      ? habitats[region!][badges]
      : null;
}

List<DexSource> sourcesFor(int id) {
  RangeError.checkValueInInterval(id, 1, speciesCount);
  final sources = <DexSource>[];
  for (final (r, areas) in habitats.indexed) {
    for (final (a, habitat) in areas.indexed) {
      if (habitat.species.contains(id)) {
        sources.add(DexSource(SourceKind.wild, region: r, badges: a));
      }
      if (habitat.legends.contains(id)) {
        sources.add(DexSource(SourceKind.legendary, region: r, badges: a));
      }
    }
    final pool = researchLists[r];
    if (pool.starters.contains(id) || pool.extra.contains(id)) {
      sources.add(
        DexSource(
          SourceKind.research,
          region: r,
          badges: pool.starters.contains(id) ? 2 : 4,
        ),
      );
    }
  }
  if (rankOf(id) > 0) {
    sources.add(DexSource(SourceKind.special, region: regionOf(id), badges: 8));
  }
  for (final entry in evolutions.entries) {
    for (final route in entry.value) {
      if (route.target == id) {
        sources.add(
          DexSource(SourceKind.evolution, from: entry.key, route: route),
        );
      }
    }
  }
  if (id == 292) sources.add(const DexSource(SourceKind.shedinja, from: 290));
  return sources;
}

extension CollectionRules on Game {
  Iterable<Member> get companions => party.followedBy(box);

  void _restoreSerials(int? next) {
    _nextSerial = next ?? 1;
    if (_nextSerial < 1) throw const FormatException('잘못된 개체 번호');
    final used = <int>{};
    for (final m in companions) {
      if (m.serial == 0) continue;
      if (m.serial < 0 || !used.add(m.serial)) {
        throw const FormatException('잘못된 개체 번호');
      }
      _nextSerial = max(_nextSerial, m.serial + 1);
    }
    // Older games have no serials. Give each saved individual its own number.
    for (final m in companions) {
      _identify(m);
    }
  }

  List<Member> peers(Member m) =>
      companions.where((p) => p.id == m.id && p != m).toList();

  bool canRemove(Member m) =>
      playing &&
      enemy == null &&
      party.first != m &&
      (party.contains(m) || box.contains(m));

  bool deposit(Member m) {
    if (!canRemove(m) || !party.contains(m)) return false;
    _rememberRegis();
    party.remove(m);
    box.add(m);
    return true;
  }

  bool withdraw(Member m) {
    if (!playing || enemy != null || party.length >= 6 || !box.remove(m)) {
      return false;
    }
    party.add(m);
    return true;
  }

  bool release(Member m, {void Function()? persist}) {
    if (!canRemove(m)) return false;
    _rememberRegis();
    final roster = party.contains(m) ? party : box;
    final index = roster.indexOf(m);
    final item = m.held;
    final previous = item == null ? null : _bag[item];
    final events = [..._events];
    _events.removeWhere((e) => e.member == m);
    roster.removeAt(index);
    if (item != null) {
      _bag[item] = inBag(item) + 1;
      m._held = null;
    }
    // Permanent dex entries, shiny history and fixed encounter completion
    // are independent of the current roster.
    try {
      persist?.call();
    } catch (_) {
      roster.insert(index, m);
      _events
        ..clear()
        ..addAll(events);
      m._held = item;
      if (item != null) {
        if (previous == null) {
          _bag.remove(item);
        } else {
          _bag[item] = previous;
        }
      }
      rethrow;
    }
    return true;
  }
}
