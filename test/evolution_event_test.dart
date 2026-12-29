import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_time/game.dart';
import 'package:pocket_time/main.dart';
import 'package:pocket_time/storage.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

import 'battle_fixture.dart';

void explore(Game game) {
  game.startExploration();
  game.tick(game.last + game.focus);
}

Game ready() {
  final game = Game(nowSeconds())..start(1, 2);
  final starter = game.party.first;
  starter.earn(17 * Member.levelCost - starter.xp - 1);
  explore(game);
  return game;
}

void main() {
  test('Later follows the individual through saves, swaps and a level up', () {
    final game = ready();
    expect(game.hasResult, isTrue);
    expect(game.evolutionOffer, isNull);
    game.acknowledgeExploration();
    expect(game.evolutionOffer!.member.level, 18);
    game.postponeEvolution();
    final g = Game.read(game.encode());
    final first = g.party.first;
    expect(g.canEvolve(first, first.routes.single), isTrue);
    g.party.add(battler(158, [10], level: 18));
    g.partner(1);
    g.encounter();
    g.run();
    expect(g.evolutionOffer!.member, same(g.party.first));
    g.postponeEvolution();
    expect(g.evolutionOffer, isNull);
    first.earn(Member.levelCost);
    g.tickets = 1;
    g.encounter();
    g.run();
    expect(g.evolutionOffer!.member, same(first));
    expect(g.evolutionOffer!.member.level, 19);
  });

  test('Party deferral survives a reload without suppressing teammates or new routes', () {
    final initial = Game(0)
      ..party.addAll([
        battler(133, [10], level: 15),
        battler(158, [10], level: 18),
      ])
      ..evolutionStock[84] = 1;
    initial.postponeEvolution(fromParty: initial.party.first);
    final g = Game.read(initial.encode());
    expect(g.readyEvolutions(g.party.first).single.target, 134);
    g.encounter();
    expect(g.readyEvolutions(g.party.first), isEmpty);
    g.run();
    expect(g.evolutionOffer!.member, same(g.party.last));
    g.postponeEvolution();
    expect(g.evolutionOffer, isNull);
    g.evolutionStock[83] = 1;
    g.tickets = 1;
    g.encounter();
    g.run();
    expect(g.evolutionOffer!.routes.map((r) => r.target), [135, 134]);
  });

  test(
    'The same level can offer a newly available route. One stone is spent once',
    () {
      final g = Game(0)
        ..party.addAll([
          battler(133, [10]),
          battler(25, [10]),
        ])
        ..evolutionStock[84] = 1;
      explore(g);
      g.acknowledgeExploration();
      g.postponeEvolution();
      expect(g.evolutionOffer, isNull);
      g.evolutionStock[83] = 1;
      explore(g);
      g.acknowledgeExploration();
      expect(g.evolutionOffer!.routes.map((r) => r.target), [135, 134]);
      expect(g.evolve(g.party.first, target: 135), isTrue);
      expect(g.stock(83), 0);
      expect(g.stock(84), 1);
      expect(g.evolutionOffer, isNull);
    },
  );

  test('A high-level capture offers each stage separately', () {
    final wild = battler(10, [33], level: 25);
    wild.damage = wild.maxHp - 1;
    final g = Game(0)
      ..party.add(battler(158, [10], level: 10))
      ..enemy = wild
      ..field = BattleField(1)
      ..balls[2] = 1;
    expect(g.chance(2), 1);
    g.toss(2);
    expect(g.evolutionOffer!.member, same(wild));
    expect(g.evolutionOffer!.origin, EvolutionOrigin.battle);
    expect(g.evolutionOffer!.routes.single.target, 11);
    expect(g.evolve(wild, target: 11), isTrue);
    expect(g.evolutionOffer!.routes.single.target, 12);
    g.postponeEvolution();
    expect(g.evolutionOffer, isNull);
    expect(g.party.last.id, 11);
    expect(g.party.last.level, 25);
  });

  test(
    'An unfinished battle delays the event. Fainted and boxed members stay out',
    () {
      final g = Game(0)
        ..party.addAll([
          battler(7, [33], level: 17),
          battler(158, [10], level: 19),
        ])
        ..box.add(battler(1, [33], level: 16))
        ..enemy = battler(16, [33]);
      g.party.first.damage = g.party.first.maxHp;
      explore(g);
      g.acknowledgeExploration();
      expect(g.evolutionOffer, isNull);
      g.run();
      expect(g.evolutionOffer!.member, same(g.party.last));
      g.postponeEvolution();
      expect(g.evolutionOffer, isNull);
    },
  );

  late Library lib;
  setUp(() {
    lib = Library(sqlite3.openInMemory());
    addTearDown(lib.db.dispose);
  });
  Future<void> open(WidgetTester tester, Game g) async {
    await tester.pumpWidget(PocketTime(lib, g));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String name) async {
    await tester.tap(find.text(name).first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  testWidgets(
    'Receipt first, then resume the choice and save the new partner and dex',
    (tester) async {
      final game = ready();
      final xp = game.party.first.xp;
      await open(tester, game);
      expect(find.text('탐험 완료!'), findsOneWidget);
      expect(find.text('진화하기'), findsNothing);
      await tap(tester, '결과 확인');
      expect(find.text('레벨 업!'), findsOneWidget);
      expect(find.text('Lv.17 → Lv.18'), findsOneWidget);
      await tap(tester, '다음');
      expect(find.text('리아코'), findsOneWidget);
      expect(find.text('엘리게이'), findsOneWidget);
      expect(find.text('Lv.18 이상'), findsOneWidget);
      await tester.tap(find.byTooltip('탐험 시작 / 재개'));
      await tester.pumpAndSettle();
      expect(game.exploring, isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
      final saved = Game.read(lib.saved!);
      await open(tester, saved);
      expect(saved.sessions, 1);
      expect(saved.hasResult, isFalse);
      await tap(tester, '진화하기');
      expect(find.text('진화 완료!'), findsOneWidget);
      final evolved = Game.read(lib.saved!);
      expect(evolved.party.first.id, 159);
      expect(evolved.party.first.xp, xp);
      expect(evolved.caught, containsAll([158, 159]));
      expect(evolved.evolutionOffer, isNull);
      await tap(tester, '확인');
      expect(find.text('홈'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('A KO presents the recorded turn before an optional evolution', (
    tester,
  ) async {
    final starter = Member(
      158,
      false,
      17 * Member.levelCost - 100,
      List.filled(6, 15),
    );
    final foe = battler(10, [33], level: 1);
    foe.damage = foe.maxHp - 1;
    final g = Game(nowSeconds())
      ..party.add(starter)
      ..enemy = foe
      ..field = BattleField(1);
    await open(tester, g);
    await tester.tap(find.text('물대포'));
    await tester.pump();
    expect(g.enemy, isNull);
    expect(starter.level, 18);
    expect(find.text('건너뛰기'), findsOneWidget);
    expect(find.text('진화하기'), findsNothing);
    expect(
      Game.read(lib.saved!).evolutionOffer!.origin,
      EvolutionOrigin.battle,
    );
    await tap(tester, '건너뛰기');
    expect(find.text('레벨 업!'), findsOneWidget);
    await tap(tester, '다음');
    expect(find.text('배틀 종료'), findsOneWidget);
    await tap(tester, '나중에');
    expect(find.textContaining('승리!'), findsOneWidget);
    expect(Game.read(lib.saved!).party.first.id, 158);
    expect(Game.read(lib.saved!).evolutionOffer, isNull);
    await tap(tester, '파티');
    expect(find.text('진화 가능'), findsOneWidget);
    await tap(tester, '리아코');
    await tap(tester, '진화하기');
    expect(find.text('진화할 수 있어!'), findsOneWidget);
    expect(find.text('배틀 종료'), findsNothing);
    expect(find.text('탐험 완료'), findsNothing);
    expect(starter.id, 158);
    await tester.tap(find.byTooltip('탐험 시작 / 재개'));
    await tester.pumpAndSettle();
    expect(g.exploring, isFalse);
    await tap(tester, '나중에');
    await tap(tester, '파티로');
    expect(find.text('진화 가능'), findsOneWidget);
    await tap(tester, '리아코');
    await tap(tester, '진화하기');
    await tap(tester, '진화하기');
    expect(find.text('진화 완료!'), findsOneWidget);
    expect(Game.read(lib.saved!).party.first.id, 159);
    await tap(tester, '확인');
    expect(find.text('엘리게이'), findsOneWidget);
    await tap(tester, '파티로');
    expect(find.text('진화 가능'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Party keeps all branches accessible and confirms only the selected member',
    (tester) async {
      final g = Game(nowSeconds())
        ..party.addAll([
          Member(25, false, 0, List.filled(6, 15)),
          Member(133, false, 0, List.filled(6, 15)),
          Member(158, false, 17 * Member.levelCost, List.filled(6, 15)),
        ])
        ..evolutionStock.addAll({83: 1, 84: 1});
      g.party.last.damage = g.party.last.maxHp;
      await open(tester, g);
      await tap(tester, '파티');
      expect(find.text('진화 가능'), findsNWidgets(2));
      await tap(tester, '이브이');
      await tap(tester, '진화 경로 7종');
      await tap(tester, '쥬피썬더');
      await tap(tester, '진화하기');
      expect(find.text('쥬피썬더'), findsOneWidget);
      expect(find.text('진화 경로  2 / 2'), findsOneWidget);
      await tester.tap(find.byTooltip('뒤로'));
      await tester.pumpAndSettle();
      expect(find.text('진화 미리보기'), findsOneWidget);
      expect(g.stock(83), 1);
      await tap(tester, '취소');
      await tap(tester, '돌아가기');
      await tap(tester, '진화하기');
      expect(find.text('샤미드'), findsOneWidget);
      await tester.tap(find.byTooltip('다음 진화 경로'));
      await tester.pumpAndSettle();
      expect(find.text('쥬피썬더'), findsOneWidget);
      await tap(tester, '진화하기');
      expect(find.text('진화 완료!'), findsOneWidget);
      expect(g.stock(83), 0);
      expect(g.stock(84), 1);
      expect(g.party.map((m) => m.id), [25, 135, 158]);
      expect(g.evolutionOffer, isNull);
      await tap(tester, '확인');
      expect(g.progressEvent, isNull);
      await tap(tester, '파티로');
      expect(find.text('진화 가능'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Choose a branch, retry saving without spending twice, then offer the next member',
    (tester) async {
      final g = Game(nowSeconds())
        ..party.addAll([
          Member(133, false, 14 * Member.levelCost, List.filled(6, 15)),
          Member(290, false, 19 * Member.levelCost, List.filled(6, 15)),
        ])
        ..evolutionStock.addAll({83: 2, 84: 1});
      explore(g);
      await open(tester, g);
      await tap(tester, '결과 확인');
      expect(find.text('샤미드'), findsOneWidget);
      await tester.tap(find.byTooltip('다음 진화 경로'));
      await tester.pumpAndSettle();
      expect(find.text('쥬피썬더'), findsOneWidget);
      lib.db.execute('PRAGMA query_only = ON');
      await tap(tester, '진화하기');
      expect(find.text('다시 저장'), findsOneWidget);
      lib.db.execute('PRAGMA query_only = OFF');
      await tap(tester, '다시 저장');
      await tap(tester, '확인');
      expect(g.stock(83), 1);
      expect(g.stock(84), 1);
      expect(Game.read(lib.saved!).party.first.id, 135);
      expect(find.text('새 기술 습득'), findsOneWidget);
      expect(find.text('전기쇼크'), findsOneWidget);
      await tap(tester, '나중에');
      expect(find.text('토중몬'), findsOneWidget);
      await tester.tap(find.textContaining('껍질몬도 얻기'));
      await tester.pumpAndSettle();
      await tap(tester, '진화하기');
      expect(g.party.map((m) => m.id), [135, 291, 292]);
      expect(g.balls.first, 4);
      await tap(tester, '확인');
      for (final id in [450, 104, 210, 103]) {
        expect((g.progressEvent! as MoveLesson).move.id, id);
        await tap(tester, '나중에');
      }
      expect(find.text('홈'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
