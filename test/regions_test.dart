import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_time/game.dart';
import 'package:pocket_time/main.dart';
import 'package:pocket_time/storage.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

import 'legend_fixture.dart';

// Select a species and exercise both ends of the level roll.
class Draw implements Random {
  int slot = 0;
  int legend = 1;
  bool upper = false;
  @override
  int nextInt(int max) => max == 200
      ? legend
      : max == 80 || max == 74
      ? slot
      : upper
      ? max - 1
      : 0;
  @override
  bool nextBool() => false;
  @override
  double nextDouble() => 0;
}

void main() {
  test('Ordinary encounters scale with the highest party member and the selected area', () {
    final rng = Draw();
    final g = Game(0, random: rng)
      ..start(0, 0)
      ..tickets = Game.ticketCap;
    expect(g.wildLevels, (low: 4, high: 5));
    final strongest = Member.roll(158, rng, level: 19);
    strongest.damage = strongest.maxHp;
    g.party.add(strongest);
    g.box.add(Member.roll(149, rng, level: 100));
    g.badges[0] = 8;
    for (final (area, low, high) in [
      (0, 15, 19),
      (1, 15, 19),
      (2, 17, 19),
      (3, 25, 27),
      (8, 65, 67),
    ]) {
      expect(g.selectArea(0, area), isTrue);
      expect(g.wildLevels, (low: low, high: high));
      for (final upper in [false, true]) {
        rng.upper = upper;
        g.encounter();
        expect(g.enemy!.level, upper ? high : low);
        g.run();
      }
    }
    strongest.earn(81 * Member.levelCost);
    expect(g.wildLevels, (low: 80, high: 100));
    g.encounter();
    expect(g.enemy!.level, 100);
  });

  test(
    'A new area keeps its floor as party growth reaches the local levels',
    () {
      final g = Game(0)..start(3, 2);
      g.badges[3] = 2;
      g.selectArea(3, 2);
      g.party.single.earn(16 * Member.levelCost - g.party.single.xp);
      expect(g.wildLevels, (low: 17, high: 17));
      g.party.single.earn(Member.levelCost);
      expect(g.wildLevels, (low: 17, high: 18));
      g.party.single.earn(7 * Member.levelCost);
      expect(g.wildLevels, (low: 20, high: 25));
    },
  );

  test('A resumed encounter keeps its rolled level through capture, storage and reload', () {
    for (final full in [false, true]) {
      final g = Game(0, random: Draw())..start(0, 0);
      g.party.first.earn(18 * Member.levelCost - g.party.first.xp);
      if (full) {
        while (g.party.length < 6) {
          g.party.add(Member.roll(7, g.rng));
        }
      }
      g.encounter();
      expect(g.enemy!.level, 15);
      g.party.first.earn(40 * Member.levelCost);
      final resumed = Game.read(g.encode());
      final wild = resumed.enemy!;
      expect(wild.level, 15);
      wild.damage = wild.maxHp - 1;
      resumed.balls[2] = 1;
      expect(resumed.chance(2), 1);
      resumed.toss(2);
      expect(resumed.enemy, isNull);
      expect((full ? resumed.box : resumed.party).last, same(wild));
      final saved = Game.read(resumed.encode());
      final caught = (full ? saved.box : saved.party).last;
      expect(caught.id, wild.id);
      expect(caught.level, 15);
      expect(caught.xp, wild.xp);
    }
  });

  test('36 districts, ordinary and regional legendary tables are separate', () {
    expect(habitats.length, 4);
    final wild = <int>{};
    final labs = <int>{};
    final g = Game(0)..start(0, 0);
    for (final (r, group) in habitats.indexed) {
      expect(group, hasLength(9));
      expect(group.map((h) => h.name).toSet(), hasLength(9));
      final legendaries = <int>{};
      g.badges[r] = 8;
      for (final (a, h) in group.indexed) {
        expect(g.selectArea(r, a), isTrue);
        expect(h.species.toSet(), hasLength(10));
        expect(h.species.map(rankOf), everyElement(0));
        expect(h.legends.isNotEmpty, a >= 6);
        expect(h.legends.map(rankOf), everyElement(1));
        expect(h.legends.map(regionOf), everyElement(r));
        legendaries.addAll(h.legends);
        wild.addAll(h.species);
        final percentages = List.generate(10, g.wildPercent);
        expect(
          percentages.reduce((x, y) => x + y) + h.legendPercent,
          closeTo(100, 1e-8),
        );
        if (a < 6) {
          expect(percentages, [15, 15, 15, 15, 7.5, 7.5, 7.5, 7.5, 5, 5]);
        }
      }
      expect(legendaries, specials(r).where((n) => rankOf(n) == 1).toSet());
      labs.addAll(g.researchPool);
    }
    expect(wild, hasLength(242));
    expect(labs, hasLength(22));
    expect(wild.intersection(labs), isEmpty);
    expect(habitats[0][1].species, contains(25));
    expect(habitats[2][4].species, contains(349));
    expect(habitats[3][2].species, contains(434));
    expect(habitats[3][4].species, contains(431));
  });

  test('All 493 species have a route from reachable sources without breeding', () {
    final reached = <int>{};
    final g = Game(0)..start(0, 0);
    // No gym requires a specific species. Each badge opens the next local zone.
    for (final r in regions.asMap().keys) {
      for (int b = 0; b <= 8; b++) {
        g.badges[r] = b;
        expect(g.selectArea(r, b), isTrue);
        reached.addAll(g.habitat.species);
        reached.addAll(g.researchPool);
        if (b < 8) expect(g.selectArea(r, b + 1), isFalse);
      }
      for (final rank in [1, 2]) {
        for (final id in specials(r).where((id) => rankOf(id) == rank)) {
          expect(g.hasRegionalPass(id), isTrue);
          reached.add(id);
          g.caught.add(id);
        }
      }
    }
    expect(reached, hasLength(299));
    int count;
    do {
      count = reached.length;
      for (final source in reached.toList()) {
        for (final e in evolutions[source] ?? const <Evolution>[]) {
          if (e.companion != null && !reached.contains(e.companion)) continue;
          if (e.item != null && !evolutionItems.containsKey(e.item)) continue;
          if (e.area != null && !g.selectArea(3, e.area!)) continue;
          reached.add(e.target);
          if (e.target == 291) reached.add(292);
        }
      }
    } while (reached.length != count);
    expect(reached, {for (int i = 1; i <= speciesCount; i++) i});
    expect(reached.map(speciesName), everyElement(isNotEmpty));
  });

  test(
    'Badge gates, progress and active encounter survive travel and old saves',
    () {
      final g = Game(0)
        ..start(0, 0)
        ..startExploration()
        ..tick(901);
      g.badges[0] = 3;
      expect(g.selectArea(0, 3), isTrue);
      expect(g.selectArea(1, 1), isFalse);
      expect(g.area, 3);
      for (int r = 0; r < 4; r++) {
        expect(g.selectArea(r, 0), isTrue);
      }
      expect(g.ticketTime, 901);
      g.encounter();
      final id = g.enemy!.id;
      expect(habitats[3][0].species, contains(id));
      final data = jsonDecode(g.encode())..remove('wildHistory');
      final old = Game.read(jsonEncode(data));
      expect(old.reducedSpecies, isNull);
      expect(old.selectArea(0, 3), isTrue);
      expect(old.enemy!.id, id);
      old.run();
      old.encounter(trainer: true);
      expect(old.selectArea(1, 0), isFalse);
      expect(old.region, 0);
      expect(old.badges[1], 0);
    },
  );

  test(
    'Ordinary draws use tier boundaries, reduce repeats and persist per zone',
    () {
      final rng = Draw();
      final g = Game(0, random: rng)
        ..start(0, 0)
        ..tickets = Game.ticketCap;
      for (final (roll, index) in [
        (11, 0),
        (12, 1),
        (47, 3),
        (48, 4),
        (71, 7),
        (72, 8),
        (79, 9),
        (0, 0),
        (0, 0),
      ]) {
        rng.slot = roll;
        g.encounter();
        expect(g.enemy!.id, g.habitat.species[index]);
        g.run();
      }
      expect(g.reducedSpecies, 16);
      expect(g.wildPercent(0), closeTo(600 / 74, 1e-8));
      expect(g.wildPercent(1), closeTo(1200 / 74, 1e-8));
      expect(g.selectArea(1, 0), isTrue);
      expect(g.reducedSpecies, isNull);
      final restored = Game.read(g.encode())..selectArea(0, 0);
      expect(restored.reducedSpecies, 16);
      g.selectArea(0, 0);
      rng.slot = 6;
      g.encounter();
      expect(g.enemy!.id, 19);
      expect(g.reducedSpecies, isNull);
    },
  );

  test(
    'Wild and guaranteed Legendaries use distinct floors and the same cap',
    () {
      for (final (peak, wild, fixed) in [
        (5, 50, 65),
        (50, 50, 65),
        (58, 58, 65),
        (65, 65, 65),
        (74, 74, 74),
        (80, 80, 80),
        (100, 80, 80),
      ]) {
        final rng = Draw()..legend = 0;
        final strongest = Member.roll(158, rng, level: peak);
        strongest.damage = strongest.maxHp;
        final g = Game(0, random: rng)
          ..start(0, 0)
          ..party.add(strongest)
          ..box.add(Member.roll(149, rng, level: 100))
          ..badges[0] = 8
          ..selectArea(0, 6)
          ..encounter();
        expect(g.enemy!.id, 144);
        expect(g.enemy!.level, wild, reason: 'Wild at Lv.$peak');
        g.run();
        expect(g.specialLevel(144), fixed);
        final migrated = fromLegacySave(g..caught.addAll([144, 145, 146]))
          ..encounter(target: 144);
        expect(migrated.enemy!.level, fixed, reason: 'Guaranteed at Lv.$peak');
        migrated
          ..run()
          ..tickets = 5
          ..encounter(target: 151);
        expect(migrated.enemy!.level, 80);
        expect(migrated.tickets, 0);
      }
    },
  );

  test(
    'A wild Legendary keeps its rolled level through reload and capture',
    () {
      final g = Game(0, random: Draw()..legend = 0)
        ..start(0, 0)
        ..badges[0] = 6
        ..selectArea(0, 6);
      g.party.first.earn(53 * Member.levelCost);
      g.encounter();
      expect(g.enemy!.level, 58);
      g.party.first.earn(30 * Member.levelCost);
      final resumed = Game.read(g.encode());
      final wild = resumed.enemy!;
      expect(wild.level, 58);
      wild.damage = wild.maxHp - 1;
      resumed.balls[2] = 1;
      final odds = resumed.capture(2);
      resumed.field.seed = Iterable<int>.generate(1000)
          .firstWhere((seed) => odds.succeeds(Random(seed)));
      resumed.toss(2);
      expect(resumed.party.last, same(wild));
      final caught = Game.read(resumed.encode()).party.last;
      expect((caught.id, caught.level), (144, 58));
    },
  );

  test('Active and failed guaranteed encounters keep their original level', () {
    final g = fromLegacySave(
      Game(0, random: Draw())
        ..start(0, 0)
        ..badges[0] = 8,
    )..encounter(target: 144);
    final iv = g.enemy!.iv;
    g.party.first.earn(99 * Member.levelCost);
    final active = Game.read(g.encode());
    expect(active.enemy!.level, 65);
    active.run();
    final retry = Game.read(active.encode())..tick(86400);
    expect(retry.specialLevel(144), 65);
    expect(retry.specialLevel(145), 80);
    retry.encounter(target: 144);
    expect(retry.enemy!.level, 65);
    expect(retry.enemy!.iv, iv);
  });

  test('One of 200 legendary rolls wins, independent of ordinary weights', () {
    final rng = Draw();
    final g = Game(0, random: rng)..start(0, 0);
    g.party.first.earn(99 * Member.levelCost);
    g.badges[0] = 6;
    g.selectArea(0, 6);
    int legends = 0;
    for (int i = 199; i >= 0; i--) {
      rng.legend = i;
      g.tickets = 1;
      g.encounter();
      if (rankOf(g.enemy!.id) == 1) {
        legends++;
        expect(g.enemy!.id, 144);
        expect(g.enemy!.level, 80);
      }
      g.run();
    }
    expect(legends, 1);
  });

  test('Lab uses only local unlocks and charges once without taking the free wild draw', () {
    final g = Game(0, random: Random(42))
      ..start(0, 0)
      ..tickets = 2;
    g.badges[1] = 8;
    expect(g.researchEncounter(), isFalse);
    expect(g.tickets, 2);
    g.badges[0] = 2;
    expect(g.researchPool, [1, 4, 7]);
    expect(g.researchEncounter(), isTrue);
    expect(g.enemy!.level, 5);
    expect(g.researchPool, contains(g.enemy!.id));
    expect(g.researchEncounter(), isFalse);
    expect(g.free, isTrue);
    final restored = Game.read(g.encode());
    expect(restored.tickets, 1);
    expect(restored.enemy!.id, g.enemy!.id);
    restored.run();
    restored.badges[0] = 4;
    expect(restored.researchPool, containsAll([137, 138, 140, 142]));
    expect(restored.researchEncounter(), isTrue);
    restored.run();
    expect(restored.researchEncounter(), isFalse);
    expect(restored.free, isTrue);
  });

  testWidgets(
    'Map, lab and special encounter previews reflect the current rules',
    (tester) async {
      final db = Library(sqlite3.openInMemory())..languageCode = 'ko';
      addTearDown(db.db.dispose);
      final g =
          fromLegacySave(
              Game(nowSeconds())
                ..start(0, 0)
                ..tickets = 12
                ..badges[0] = 8
                ..caught.addAll([144, 145, 146]),
            )
            ..encounter(target: 144)
            ..run();
      g.party.first.earn(67 * Member.levelCost);
      await tester.pumpWidget(PocketTime(db, g));
      await tester.pumpAndSettle();
      Future<void> tap(String text) async {
        await tester.tap(find.text(text).first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      expect(find.text('12 / 10'), findsOneWidget);
      await tap('관동 · 1번도로  ›');
      await tap('쌍둥이섬');
      expect(find.byTooltip('전설 Lv.72 · 1종 합산 · 각 0.500%'), findsOneWidget);
      await tap('배틀로');
      expect(find.textContaining('10장 미만부터 적립'), findsOneWidget);
      await tap('연구소');
      expect(find.text('조우권  12 / 10'), findsOneWidget);
      await tap('돌아가기');
      await tap('전설 · 환상 조우');
      expect(find.text('전설 · Lv.65'), findsOneWidget);
      expect(find.text('전설 · Lv.72'), findsNWidgets(3));
      expect(find.text('환상 · Lv.80'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('Map locks, silhouettes, progress, switching and lab UI', (
    tester,
  ) async {
    final db = Library(sqlite3.openInMemory());
    addTearDown(db.db.dispose);
    final g = Game(nowSeconds())
      ..start(0, 0)
      ..tickets = 1;
    g.party.first.earn(18 * Member.levelCost - g.party.first.xp);
    g.badges[0] = 2;
    g.register(Member.roll(25, Random(1)), owned: true);
    await tester.pumpWidget(PocketTime(db, g));
    await tester.pumpAndSettle();
    Future<void> tap(String title) async {
      await tester.tap(find.text(title).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    await tap('관동 · 1번도로  ›');
    await tap('상록숲');
    expect(find.text('일반 Lv.15~19'), findsOneWidget);
    expect(find.text('등록 1  ·  미등록 9'), findsOneWidget);
    expect(find.byTooltip('#025 피카츄 · 희귀 5.00%'), findsOneWidget);
    expect(find.byTooltip('#010 · 흔함 15.00%'), findsOneWidget);
    await tap('달맞이산');
    expect(find.text('일반 Lv.17~19'), findsOneWidget);
    await tap('상록숲');
    await tap('돌산터널');
    expect(g.area, 1);
    await tap('신오');
    expect(g.habitat.name, '201번도로');
    for (final (r, region) in regions.indexed) {
      g.badges[r] = 8;
      await tap(region);
      for (final h in habitats[r]) {
        await tap(h.name);
        expect(g.habitat, h);
      }
    }
    await tap('관동');
    await tap('배틀로');
    expect(find.text('Lv.15~19'), findsOneWidget);
    await tap('연구소');
    await tap('연구소 조우  ·  조우권 1장');
    expect(g.tickets, 0);
    expect(g.enemy, isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
