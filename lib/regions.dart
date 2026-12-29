part of 'game.dart';

class Habitat {
  const Habitat(
    this._name,
    this.species, {
    this.water = false,
    this.legends = const [],
  });
  final String _name;
  String get name => tr(_name);
  final List<int> species, legends;
  final bool water;

  double get legendPercent => legends.isEmpty ? 0 : 100 / legendDenominator;

  List<String> get mainTypes {
    final counts = <String, int>{};
    for (final id in species) {
      for (final type in catalog[id].types.split(' · ')) {
        counts[type] = (counts[type] ?? 0) + 1;
      }
    }
    final sorted = counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
    return sorted.take(2).toList();
  }

  // Each tier represents 15%, 7.5% or 5% of the ordinary pool per slot.
  static const _tiers = [6, 6, 6, 6, 3, 3, 3, 3, 2, 2];
  static const legendDenominator = 200;

  // Double the integer weights so that halving an odd weight is exact.
  List<int> weights(int? reduced) => [
    for (final (i, id) in species.indexed) _tiers[i] * (reduced == id ? 1 : 2),
  ];
}

extension Exploration on Game {
  Habitat get habitat => habitats[region][area];

  int get _partyPeak =>
      party.fold<int>(1, (level, m) => max(level, m.permanentLevel));

  int get wildLegendaryLevel => _partyPeak.clamp(50, 80);

  // A guaranteed encounter keeps its original roll through saves and retries.
  int specialLevel(int id) =>
      fixed[id]?.permanentLevel ??
      (rankOf(id) == 2 ? 80 : _partyPeak.clamp(65, 80));

  /// Inclusive range for the next ordinary encounter, before rolling a species.
  ({int low, int high}) get wildLevels {
    final base = 1 + area * 8;
    final peak = _partyPeak;
    // An area above the party's level retains its original three levels.
    if (peak < base) return (low: base, high: base + 2);
    return (low: max(base, peak * 4 ~/ 5), high: peak);
  }

  int _drawWildLevel() {
    final (:low, :high) = wildLevels;
    return low + rng.nextInt(high - low + 1);
  }

  bool selectArea(int nextRegion, int nextArea) {
    if (gym ||
        nextRegion < 0 ||
        nextRegion >= habitats.length ||
        nextArea < 0 ||
        nextArea >= habitats[nextRegion].length ||
        nextArea > badges[nextRegion]) {
      return false;
    }
    if (region != nextRegion || area != nextArea) exploredHere = false;
    region = nextRegion;
    area = nextArea;
    return true;
  }

  String get _areaKey => '$region/$area';
  int? get reducedSpecies {
    final last = _wildHistory[_areaKey];
    return last != null && last.repeat ? last.id : null;
  }

  // The map tooltip and the actual roll use the same adjusted distribution.
  double wildPercent(int index) {
    final weights = habitat.weights(reducedSpecies);
    return (100 - habitat.legendPercent) *
        weights[index] /
        weights.reduce((a, b) => a + b);
  }

  int _drawWild() {
    final legends = habitat.legends;
    if (legends.isNotEmpty && rng.nextInt(Habitat.legendDenominator) == 0) {
      _wildHistory.remove(_areaKey);
      return legends[rng.nextInt(legends.length)];
    }
    final weights = habitat.weights(reducedSpecies);
    int roll = rng.nextInt(weights.reduce((a, b) => a + b));
    for (final (i, weight) in weights.indexed) {
      roll -= weight;
      if (roll < 0) {
        final id = habitat.species[i];
        _wildHistory[_areaKey] = (
          id: id,
          repeat: _wildHistory[_areaKey]?.id == id,
        );
        return id;
      }
    }
    throw StateError('Invalid encounter weights');
  }

  List<int> get researchPool => [
    if (badges[region] >= 2) ...researchLists[region].starters,
    if (badges[region] >= 4) ...researchLists[region].extra,
  ];

  bool get canResearch =>
      playing &&
      enemy == null &&
      !wiped &&
      tickets > 0 &&
      researchPool.isNotEmpty;

  bool researchEncounter() {
    if (!canResearch) return false;
    final candidates = researchPool;
    tickets--;
    enemy = Member.roll(
      candidates[rng.nextInt(candidates.length)],
      rng,
      level: 5,
    );
    _beginBattle(trainer: false, fixedEncounter: false);
    return true;
  }
}
