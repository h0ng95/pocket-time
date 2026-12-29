import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_time/game.dart';
import 'package:pocket_time/main.dart';
import 'package:pocket_time/storage.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

Member mon(int id, {int level = 1, int personality = 0, bool shiny = false}) =>
    Member(
      id,
      shiny,
      (level - 1) * Member.levelCost,
      List.filled(6, 15),
      personality: personality,
    );

void main() {
  test('Every route can be completed, including the optional Shedinja', () {
    final targets = <int>{};
    final usedItems = <int>{};
    for (final entry in evolutions.entries) {
      for (final route in entry.value) {
        final m =
            mon(
                entry.key,
                level: 100,
                personality: route.silcoon == false
                    ? 40
                    : route.female == false
                    ? 7
                    : 0,
                shiny: true,
              )
              ..bond = 220 * 1800
              ..beautySeconds = 170 * 300;
        if (route.comparison == 1) m.iv[1] = 31;
        if (route.comparison == -1) m.iv[2] = 31;
        final game = Game(0)
          ..party.add(m)
          ..region = 3
          ..area = route.area ?? 0
          ..points = 375;
        if (route.area != null) game.startExploration();
        if (route.companion case final id?) game.party.add(mon(id));
        if (route.move case final move?) {
          if (!m.moves.knows(move)) {
            expect(game.canEvolve(m, route), isFalse);
            expect(game.replaceMove(m, 0, move), isTrue);
          }
        }
        if (route.item case final item?) {
          usedItems.add(item);
          expect(game.buyEvolutionItem(item), isTrue);
        }
        expect(
          game.evolve(
            m,
            target: route.target,
            addShedinja: route.target == 291,
          ),
          isTrue,
          reason: '${entry.key} to ${route.target}',
        );
        expect(m.id, route.target);
        expect(targets.add(m.id), isTrue);
        expect(game.caughtShiny, containsAll([entry.key, m.id]));
        if (m.id == 291) {
          expect(game.party.last.id, 292);
          expect(game.caughtShiny, contains(292));
          targets.add(292);
        }
      }
    }
    expect(targets, hasLength(246));
    expect(usedItems, evolutionItems.keys.toSet());
    expect(usedItems, hasLength(24));
  });

  test('All 17 trades require just one correct item', () {
    const trades = {
      64: (65, -1),
      67: (68, -1),
      75: (76, -1),
      93: (94, -1),
      61: (186, 198),
      79: (199, 198),
      95: (208, 210),
      123: (212, 210),
      117: (230, 212),
      137: (233, 229),
      112: (464, 298),
      125: (466, 299),
      126: (467, 300),
      233: (474, 301),
      356: (477, 302),
    };
    final cases = [
      for (final e in trades.entries) (e.key, e.value.$1, e.value.$2),
      (366, 367, 203),
      (366, 368, 204),
    ];
    expect(
      evolutions.values.expand((r) => r).where((r) => r.trade),
      hasLength(cases.length),
    );
    for (final (source, target, item) in cases) {
      final m = mon(source, level: 32, shiny: true)..train(25);
      final g = Game(0)
        ..party.add(m)
        ..points = 374;
      expect(g.buyEvolutionItem(item), isFalse);
      expect(g.points, 374);
      expect(g.evolve(m, target: target), isFalse);
      g.points++;
      expect(g.buyEvolutionItem(item), isTrue);
      expect(g.points, 0);
      final restored = Game.read(g.encode());
      final active = restored.party.first;
      expect(restored.stock(item), 1);
      expect(restored.evolve(active, target: target), isTrue);
      expect(restored.stock(item), 0);
      expect(restored.evolve(active, target: target), isFalse);
      expect(active.id, target);
      expect(active.shiny, isTrue);
      expect(active.level, 32);
      expect(active.ev, m.ev);
      expect(restored.caughtShiny, containsAll([source, target]));
      expect(Game.read(restored.encode()).stock(item), 0);
    }
  });

  test('Battle, storage, fainted and wrong branch cannot spend items', () {
    final m = mon(95);
    final g = Game(0)
      ..points = 750
      ..buyEvolutionItem(-1)
      ..box.add(m);
    expect(g.buyEvolutionItem(99999), isFalse);
    expect(g.evolve(m), isFalse);
    g.party.add(g.box.removeLast());
    expect(g.evolve(m), isFalse);
    g.buyEvolutionItem(210);
    expect(g.evolve(m, target: 94), isFalse);
    g.enemy = mon(1);
    expect(g.evolve(m), isFalse);
    g.enemy = null;
    m.damage = m.maxHp;
    expect(g.evolve(m), isFalse);
    expect(g.stock(210), 1);
    m.heal();
    expect(g.evolve(m), isTrue);
    expect(g.stock(-1), 1);
    expect(g.stock(210), 0);
  });

  test(
    'Day-free friendship choices, equipped move and Sinnoh habitat gates',
    () {
      final m = mon(133)..bond = 220 * 1800 - 1;
      final g = Game(0)..party.add(m);
      expect(g.evolve(m, target: 196), isFalse);
      m.bond++;
      expect(g.evolve(m), isFalse);
      expect(m.routes.where((r) => g.canEvolve(m, r)).map((r) => r.target), [
        196,
        197,
      ]);
      g.area = 1;
      expect(g.evolve(m, target: 470), isFalse);
      g.region = 3;
      expect(g.evolve(m, target: 470), isFalse);
      g.startExploration();
      g.pauseExploration();
      expect(g.evolve(m, target: 470), isFalse);
      g.startExploration();
      g.tick(1);
      g.pauseExploration();
      expect(Game.read(g.encode()).exploredHere, isTrue);
      expect(g.evolve(m, target: 470), isTrue);
      g.selectArea(3, 0);
      expect(g.exploredHere, isFalse);
      final aipom = mon(190, level: 31);
      g.party.add(aipom);
      expect(g.evolve(aipom), isFalse);
      aipom.earn(Member.levelCost);
      expect(g.evolve(aipom), isFalse);
      expect(g.replaceMove(aipom, 0, 458), isTrue);
      expect(g.evolve(aipom), isTrue);
      expect(aipom.id, 424);
    },
  );

  test('Beauty grows only in watery areas and resumes after saving', () {
    final m = mon(349);
    final g = Game(0)
      ..party.add(m)
      ..adjustFocus(-15)
      ..startExploration()
      ..tick(600);
    expect(m.beauty, 0);
    g.area = 6;
    g.tick(1200);
    expect(m.beauty, 0);
    g.acknowledgeExploration();
    g.adjustFocus(75);
    void explore(Game game) {
      for (int i = 0; i < 5; i++) {
        game.startExploration();
        game.tick(game.last + 85 * 60);
        game.acknowledgeExploration();
      }
    }

    explore(g);
    expect(m.beauty, 85);
    expect(g.evolve(m), isFalse);
    final saved = Game.read(g.encode())..area = 4;
    explore(saved);
    expect(saved.evolve(saved.party.first), isTrue);
    expect(saved.party.first.id, 350);
  });

  test('Fixed branches and gender survive v2 migration and current saves', () {
    final g = Game(0)
      ..party.addAll([mon(265, level: 7), mon(281), mon(415, level: 21)]);
    final old = jsonDecode(g.encode());
    old['version'] = 2;
    old.remove('evolutionStock');
    for (final p in old['party']) {
      p.remove('moves');
      p['pp'] = [35, 25, 15, 5];
      p.remove('personality');
      p.remove('beautySeconds');
    }
    final a = Game.read(jsonEncode(old));
    final b = Game.read(a.encode());
    expect(b.evolutionStock, isEmpty);
    expect(
      b.party.map((m) => m.personality),
      a.party.map((m) => m.personality),
    );
    expect(
      b.party.first.routes.where((r) => b.canEvolve(b.party.first, r)),
      hasLength(1),
    );
    expect(b.evolve(b.party.last), isFalse);
    final female = mon(281);
    b.party.add(female);
    b.points = 250;
    b.buyEvolutionItem(109);
    expect(b.evolve(female, target: 475), isFalse);
    expect(b.evolve(b.party[1], target: 475), isTrue);
  });

  test('Adding Shedinja is optional and requires a slot and a normal ball', () {
    final m = mon(290, level: 20);
    final g = Game(0)..party.add(m);
    g.balls[0] = 0;
    expect(g.evolve(m, addShedinja: true), isFalse);
    g.balls[0] = 1;
    g.party.addAll(List.generate(5, (_) => mon(1)));
    expect(g.evolve(m, addShedinja: true), isFalse);
    expect(g.balls[0], 1);
    expect(g.evolve(m), isTrue);
    expect(m.id, 291);
    expect(g.balls[0], 1);
    expect(g.caught, isNot(contains(292)));
  });

  testWidgets('Preview, purchase, cancellation and confirmation are separate', (
    tester,
  ) async {
    final lib = Library(sqlite3.openInMemory());
    addTearDown(lib.db.dispose);
    final g = Game(nowSeconds())
      ..party.add(mon(93))
      ..points = 375;
    await tester.pumpWidget(PocketTime(lib, g));
    await tester.pumpAndSettle();
    Future<void> tap(String text) async {
      await tester.tap(find.text(text).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    await tap('상점');
    await tap('진화 도구');
    expect(find.text('통신케이블'), findsOneWidget);
    await tap('파티');
    await tap('고우스트');
    await tap('진화 조건 보기');
    expect(find.text('팬텀'), findsOneWidget);
    await tap('통신케이블 1개 구매  ·  375 pt');
    expect(g.stock(-1), 1);
    expect(g.points, 0);
    await tap('취소');
    expect(g.caught, isNot(contains(94)));
    expect(Game.read(lib.saved!).stock(-1), 1);
    await tap('진화하기');
    expect(find.text('진화할 수 있어!'), findsOneWidget);
    expect(g.party.first.id, 93);
    expect(g.stock(-1), 1);
    await tap('진화하기');
    final saved = Game.read(lib.saved!);
    expect(saved.party.first.id, 94);
    expect(saved.stock(-1), 0);
    expect(find.text('진화 완료!'), findsOneWidget);
    expect(find.text('고우스트 → 팬텀'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
