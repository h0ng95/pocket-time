import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_time/game.dart';

import 'battle_fixture.dart';
import 'legend_fixture.dart';

void main() {
  Game start() => Game(0, random: Random(11))..start(0, 0);

  test('All 12 starters begin at level 5 with their initial moves', () {
    const starters = [
      [1, 4, 7],
      [152, 155, 158],
      [252, 255, 258],
      [387, 390, 393],
    ];
    for (final (region, choices) in starters.indexed) {
      for (final (choice, id) in choices.indexed) {
        final g = Game(0)..start(region, choice);
        final m = g.party.single;
        expect(m.id, id);
        expect(m.level, 5);
        expect(m.xp, 4 * Member.levelCost);
        expect(m.hp, m.maxHp);
        expect(m.moves.remaining, m.moves.capacity);
        expect(m.moves.equipped.map((move) => move.id), [
          for (final (level, move) in learnsets[id])
            if (level <= 5) move,
        ], reason: 'Starter #$id');
        expect(g.progressEvent, isNull);
        expect(g.wildLevels, (low: 4, high: 5));
        expect(Game.read(g.encode()).encode(), g.encode());
      }
    }
  });

  test('Totodile learns Water Gun on its first level up', () {
    final g = Game(0)
      ..start(1, 2)
      ..adjustFocus(55)
      ..startExploration();
    expect(g.party.single.moves.unlocked(55), isFalse);
    g.tick(80 * 60);
    expect(g.rewards.partnerXp, 12960);
    g.acknowledgeExploration();
    final report = g.progressEvent! as LevelReport;
    expect((report.from, report.to), (5, 6));
    g.confirmProgress(report);
    final lesson = g.progressEvent! as MoveLesson;
    expect(lesson.move.id, 55);
    expect(lesson.equipped, isTrue);
    g.confirmProgress(lesson);
    expect(g.progressEvent, isNull);
  });

  test('A clinic prompt does not persist after recovery or migration', () {
    final g = start()..message = '모두 지쳤어. 센터에서 치료해 줘.';
    final next = Game.read(g.encode());
    expect(next.message, isEmpty);
    next.enemy = battler(25, [98], level: 80);
    next.attack(0);
    expect(next.wiped, isTrue);
    next.heal();
    expect(next.wiped, isFalse);
    expect(next.message, isEmpty);
  });

  test('Only the active timer earns rewards, including on a late reload', () {
    final g = start();
    final initialXp = g.party.first.xp;
    g.tick(86400);
    expect(g.exploration, ExplorationState.ready);
    expect(
      (g.points, g.tickets, g.party.first.xp, g.party.first.bond),
      (0, 0, initialXp, 0),
    );
    g.startExploration();
    g.tick(86400 + 1199);
    expect(g.tickets, 0);
    final next = Game.read(g.encode())..tick(86400 + 1200);
    expect(next.tickets, 1);
    expect(next.tick(200000), isTrue);
    expect(next.exploration, ExplorationState.completed);
    expect(next.tick(210000), isFalse);
    expect((next.sessions, next.totalMinutes, next.points), (1, 25, 125));
    expect((next.tickets, next.ticketTime), (1, 300));
    expect(
      (next.party.first.xp - initialXp, next.party.first.bond),
      (4050, 4500),
    );
    expect(next.party.single.damage, 0);
    expect(next.enemy, isNull);
    final idle = Game.read(next.encode())..tick(310000);
    expect((idle.exploring, idle.points, idle.sessions), (false, 125, 1));
  });

  test('Old automatic saves keep progress and only resume an active timer', () {
    final starter = Member(1, false, 0, List.filled(6, 15));
    final g = Game(0)
      ..party.add(starter)
      ..register(starter, owned: true)
      ..points = 420
      ..tickets = 12
      ..pointTime = 70
      ..ticketTime = 970
      ..sessions = 3
      ..totalMinutes = 75;
    final data = jsonDecode(g.encode()) as Map<String, dynamic>;
    data['exploring'] = true;
    data['focusing'] = false;
    final idle = Game.read(jsonEncode(data))..tick(50000);
    expect(idle.party.single.level, 1);
    expect(idle.wildLevels, (low: 1, high: 1));
    expect(idle.exploration, ExplorationState.ready);
    expect(
      (idle.points, idle.tickets, idle.pointTime, idle.ticketTime),
      (420, 12, 70, 970),
    );
    expect((idle.sessions, idle.totalMinutes), (3, 75));
    data['focus'] = 230;
    final paused = Game.read(jsonEncode(data))..tick(50000);
    expect(paused.exploration, ExplorationState.paused);
    expect(paused.focus, 230);
    data['focusing'] = true;
    final running = Game.read(jsonEncode(data))..tick(50000);
    expect((running.points, running.tickets, running.sessions), (505, 12, 4));
    expect(
      (running.party.single.xp, running.pointTime, running.ticketTime),
      (621, 0, 970),
    );
  });
  test('Only one ticket spent on resume, and center cannot interrupt', () {
    final g = start()
      ..free = false
      ..tickets = 2
      ..points = 20
      ..encounter();
    g.enemy = battler(19, [10], level: 2);
    g.attack(0);
    final restored = Game.read(g.encode())
      ..encounter()
      ..heal();
    expect(restored.tickets, 1);
    expect(restored.enemy!.hp, g.enemy!.hp);
    expect(restored.party.single.hp, lessThan(restored.party.single.maxHp));
    expect(restored.points, 20);
    restored.run();
    restored.heal();
    expect(restored.points, 0);
    expect(restored.party.single.hurt, isFalse);
  });
  test('Partner earns bonus and shiny registration survives evolution', () {
    final g = start();
    final initialXp = g.party.first.xp;
    final b = Member(4, true, 0, List.filled(6, 20));
    g.party.add(b);
    g.register(b, owned: true);
    g.startExploration();
    g.tick(100);
    expect(g.party.first.xp - initialXp, 270);
    expect(b.xp, 180);
    b.earn(36 * Member.levelCost - b.xp);
    g.evolve(b);
    g.evolve(b);
    final restored = Game.read(g.encode())..pauseExploration();
    expect(restored.caughtShiny, containsAll([4, 5, 6]));
    expect(restored.party.last.id, 6);
  });
  test('Fixed encounters retain rolls, cooldowns and fees after save', () {
    final g = fromLegacySave(
      start()
        ..tickets = 5
        ..badges[0] = 8
        ..caught.addAll([144, 145, 146]),
    );
    for (final (id, hours) in [(144, 24), (151, 72)]) {
      g.encounter(target: id);
      final original = g.enemy!;
      expect(original.level, id == 144 ? 65 : 80);
      g.run();
      final restored = Game.read(g.encode());
      restored.tick(hours * 3600 - 1);
      expect(restored.canChallenge(id), isFalse);
      restored.tick(hours * 3600);
      restored.encounter(target: id);
      expect(restored.enemy!.iv, original.iv);
      expect(restored.enemy!.shiny, original.shiny);
      expect(restored.tickets, g.tickets);
    }
  });
  test(
    'Capture with full party goes to storage, gym does not allow captures',
    () {
      final g = Game(0, random: Random(11))
        ..party.add(battler(7, [55], level: 40))
        ..encounter();
      while (g.party.length < 6) {
        g.party.add(Member.roll(3, g.rng));
      }
      g.enemy!.damage = g.enemy!.maxHp - 1;
      g.balls[2] = 1;
      g.toss(2);
      expect(g.box.length, 1);
      expect(g.caught, contains(g.box.single.id));
      g.encounter(trainer: true);
      g.toss(0);
      expect(g.balls[0], 5);
      g.enemy!.damage = g.enemy!.maxHp - 1;
      g.attack(0);
      expect(g.badges, [0, 0, 0, 0]);
      expect(g.match!.remaining, 1);
      g.enemy!.damage = g.enemy!.maxHp - 1;
      g.attack(0);
      expect(g.badges, [1, 0, 0, 0]);
    },
  );
}
