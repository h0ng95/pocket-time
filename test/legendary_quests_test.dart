import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_time/game.dart';
import 'package:pocket_time/storage.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

import 'battle_fixture.dart';
import 'legend_fixture.dart';

Game journey(int region, [int partner = 6]) {
  final g = Game(0, random: Random(4))
    ..region = region
    ..badges[region] = 8;
  add(g, partner);
  return g;
}

Member add(Game g, int id) {
  final m = Member.roll(id, g.rng, level: 30);
  g.party.add(m);
  g.register(m, owned: true);
  return m;
}

void begin(Game g, int area, int minutes) {
  expect(g.selectArea(g.region, area), isTrue);
  g.adjustFocus(minutes - g.focusMinutes);
  g.startExploration();
}

void explore(Game g, int area, [int minutes = 25]) {
  begin(g, area, minutes);
  expect(g.tick(g.last + minutes * 60), isTrue);
  g.acknowledgeExploration();
}

void ready(Game g, List<int> ids) {
  for (final id in ids) {
    final trail = g.legendTrail(id);
    expect(trail.complete, isTrue, reason: '$id: ${trail.next?.title}');
    expect(g.journal.investigated(id), isFalse);
    expect(g.hasSpecialAccess(id), isFalse);
    expect(g.investigate(id), isTrue, reason: '$id');
    expect(g.investigate(id), isFalse);
    expect(g.unlocked(id), isTrue);
    expect(Game.read(g.encode()).legendTrail(id).complete, isTrue);
  }
}

void rematch(Game g) {
  g.party.insert(0, battler(493, [245, 425, 55, 150], level: 100));
  final gym = gyms[24];
  expect(g.enterGym(gym, [0]), isTrue);
  for (int i = 0; i < 16 && g.enemy != null; i++) {
    g.enemy!.damage = g.enemy!.maxHp - 1;
    g.attack(g.matchup(g.party.first.moves[0]) == 0 ? 1 : 0);
  }
  expect(g.gymResult?.outcome, GymOutcome.victory);
  g.party.removeAt(0);
}

void main() {
  test('Every one of the 35 special species has a gated route', () {
    final ids = [for (final r in regions.asMap().keys) ...specials(r)];
    expect(ids.toSet(), hasLength(35));
    final g = journey(0)..badges = [8, 8, 8, 8];
    for (final id in ids) {
      expect(g.legendTrail(id).steps, isNotEmpty);
      expect(g.hasSpecialAccess(id), isFalse);
      expect(g.investigate(id), isFalse);
    }
  });

  test('Invalid saved progress is rejected before a card can be opened', () {
    for (final (id, key, n) in [
      ('144', '6', 76),
      ('151', '19', 15),
      ('380', 'no/4', 25),
      ('481', '555', 10),
      ('493', '3', -5),
    ]) {
      final data = jsonDecode(journey(0).encode());
      data['legendJournal']['minutes'] = {
        id: {key: n},
      };
      expect(() => Game.read(jsonEncode(data)), throwsFormatException);
    }
  });

  test('An old running clock has no invented starting party or location', () {
    final g = journey(0)..badges[0] = 6;
    begin(g, 6, 25);
    g.tick(g.last + 300);
    final old = fromLegacySave(g);
    old.tick(old.last + 1200);
    expect(old.legendTrail(144).steps.single.value, 0);
    old.acknowledgeExploration();
    explore(old, 6, 5);
    expect(old.legendTrail(144).steps.single.value, 5);
  });

  test(
    'Wild registrations survive release and keep the separate special chance',
    () {
      final g = journey(0);
      for (final id in [144, 145, 146]) {
        final m = add(g, id);
        expect(g.release(m), isTrue);
        expect(g.hasSpecialAccess(id), isFalse);
      }
      expect(g.hasRegionalPass(151), isTrue);
      explore(g, 6, 75);
      ready(g, [144]);
      expect(g.canChallenge(144), isTrue);
    },
  );
  test(
    'Kanto · parallel clues, ordered return, and independent Mewtwo/Mew',
    () {
      final g = journey(0);
      expect(g.canChallenge(144), isFalse);
      g.encounter(target: 144);
      expect(g.enemy, isNull);
      explore(g, 4);
      begin(g, 7, 25);
      g.tick(g.last + 1500);
      expect(g.journal.news, containsAll([145, 146, 151]));
      g.acknowledgeExploration();
      explore(g, 6, 75);
      ready(g, [144, 145, 146]);
      explore(g, 8, 50);
      expect(g.legendTrail(150).steps.last.value, 0);
      explore(g, 0, 60);
      expect(g.legendTrail(151).steps.last.value, 0);
      explore(g, 0, 15);
      expect(g.investigate(151), isFalse);
      g.caught.addAll([144, 145, 146]);
      ready(g, [151]);
      g.caught.addAll(Iterable.generate(75, (i) => i + 1));
      explore(g, 8, 50);
      ready(g, [150]);
      expect(g.caught, isNot(contains(151)));
    },
  );

  test(
    'Johto · routes share the tower, ignore detours and require new sessions',
    () {
      final g = journey(1);
      explore(g, 1);
      explore(g, 0, 10);
      explore(g, 2, 15);
      expect(g.legendTrail(251).steps[1].value, 15);
      explore(g, 5);
      explore(g, 6);
      expect(g.legendTrail(243).steps.last.value, 0);
      explore(g, 0, 15);
      explore(g, 2, 25);
      explore(g, 1, 25);
      explore(g, 4, 75);
      explore(g, 8, 25);
      explore(g, 6, 25);
      expect(g.legendTrail(250).steps.last.value, 0);
      explore(g, 5, 15);
      ready(g, [243, 244, 245, 249, 250]);
      g.caught.addAll([243, 244, 245]);
      ready(g, [251]);
    },
  );

  test(
    'Hoenn · dual types, same individual after evolution, seals and weather',
    () {
      final g = journey(2, 74);
      final partner = g.party.first;
      add(g, 81);
      add(g, 74);
      explore(g, 2);
      explore(g, 7, 50);
      explore(g, 6);
      explore(g, 0, 15);
      explore(g, 1);
      g.partner(2);
      explore(g, 4);
      expect(g.legendTrail(380).complete, isFalse);
      g.partner(g.party.indexOf(partner));
      partner.id = 75;
      explore(g, 4);
      explore(g, 5, 15);
      expect(g.legendTrail(386).complete, isTrue);
      explore(g, 3);
      explore(g, 8, 50);
      expect(g.legendTrail(384).steps.last.value, 0);
      g.caught.addAll([382, 383, 377]);
      explore(g, 8, 50);
      ready(g, specials(2));
    },
  );

  test(
    'Sinnoh · three marks, two parallel trails and endgame prerequisites',
    () {
      final g = journey(3, 1);
      add(g, 7);
      add(g, 25);
      explore(g, 1, 15);
      explore(g, 5, 15);
      explore(g, 5, 15);
      expect(g.legendTrail(481).steps.single.value, 1);
      g.partner(1);
      explore(g, 5, 15);
      g.partner(2);
      explore(g, 5, 15);
      explore(g, 0, 15);
      explore(g, 2, 25);
      explore(g, 4, 50);
      explore(g, 7, 65);
      expect(g.legendTrail(491).steps.last.value, 0);
      expect(g.legendTrail(490).steps.last.value, 0);
      expect(g.legendTrail(483).steps.last.value, 0);
      g.caught.addAll(Iterable.generate(35, (i) => 387 + i));
      rematch(g);
      expect(g.legendTrail(482).complete, isTrue);
      // No need to manually open any of the three cards.
      explore(g, 0);
      explore(g, 4);
      explore(g, 6);
      explore(g, 3);
      expect(g.legendTrail(483).complete, isTrue);
      expect(g.legendTrail(484).complete, isTrue);
      explore(g, 8);
      g.caught.addAll([483, 484, 485, 489]);
      explore(g, 7, 50);
      explore(g, 4);
      g.partner(1);
      explore(g, 4);
      expect(g.legendTrail(491).complete, isTrue);
      expect(g.caught, isNot(contains(488)));
      expect(g.legendTrail(486).complete, isFalse);
      g.caught.addAll([377, 378, 379, 487]);
      explore(g, 6);
      explore(g, 3, 100);
      expect(g.legendTrail(493).complete, isFalse);
      g.badges = [8, 8, 8, 8];
      explore(g, 3, 100);
      ready(g, specials(3));
    },
  );

  test('Regigigas shortcut and a rematch must be a win in Sinnoh', () {
    final g = journey(3, 377);
    add(g, 378);
    add(g, 379);
    expect(g.investigate(486), isTrue);
    g.party.removeLast();
    expect(g.canChallenge(486), isTrue);
    g.enterGym(gyms[24], [0]);
    g.run();
    expect(g.legendTrail(482).complete, isFalse);
    g.badges[3] = 0;
    rematch(g);
    expect(g.legendTrail(482).complete, isFalse);
    rematch(g);
    expect(Game.read(g.encode()).legendTrail(482).complete, isTrue);
  });

  test(
    'No retroactive pass, clues accrue early and only completed time counts',
    () {
      final g = journey(0)..badges[0] = 4;
      explore(g, 4, 5);
      expect(g.cluesVisible(145), isFalse);
      begin(g, 4, 25);
      g.tick(g.last + 1499);
      g.pauseExploration();
      g.resetExploration();
      expect(g.legendTrail(145).steps.first.value, 5);
      final copy = Game.read(g.encode())..badges[0] = 7;
      expect(copy.cluesVisible(145), isTrue);
      explore(copy, 4, 20);
      explore(copy, 7);
      expect(copy.investigate(145), isFalse);
      copy.badges[0] = 8;
      expect(copy.hasSpecialAccess(145), isFalse);
      ready(copy, [145]);
    },
  );

  test(
    'Paused trip keeps its starting region, party, and prerequisite state',
    () {
      final g = journey(0);
      begin(g, 7, 25);
      g.tick(300);
      g.pauseExploration();
      g.party.clear();
      add(g, 7);
      g.selectArea(1, 0);
      final copy = Game.read(g.encode())
        ..startExploration()
        ..tick(1500);
      expect(copy.legendTrail(146).complete, isTrue);
      expect(copy.legendTrail(250).steps.first.value, 0);
      expect(copy.journal.news, contains(146));
      expect(
        () => copy.acknowledgeExploration(
          persist: () => throw StateError('save'),
        ),
        throwsStateError,
      );
      expect(copy.journal.news, contains(146));
      copy.acknowledgeExploration();
      copy.selectArea(0, 8);
      begin(copy, 8, 50);
      copy.pauseExploration();
      copy.caught.addAll(Iterable.generate(75, (i) => i + 1));
      copy.startExploration();
      copy.tick(copy.last + 3000);
      expect(copy.legendTrail(150).steps.last.value, 0);
    },
  );

  test(
    'Backups of results and active sessions cannot duplicate a clue',
    () async {
      final db = Library(sqlite3.openInMemory());
      addTearDown(db.db.dispose);
      final g = journey(0);
      begin(g, 6, 25);
      final before = Game.read(g.encode());
      before.tick(9999);
      final data = db.backupBytes(before);
      final backup = await GameBackup.decode(data);
      final copy = db.restore(backup, Game(10000), 10000);
      copy.tick(10001);
      expect(copy.legendTrail(144).steps.single.value, 25);
      expect(copy.journal.news, contains(144));
      copy.acknowledgeExploration();
      copy.acknowledgeExploration();
      expect(copy.journal.news, isEmpty);
      expect(Game.read(copy.encode()).legendTrail(144).steps.single.value, 25);
    },
  );

  test(
    'Investigation, retry, capture rights and a legacy save across regions',
    () {
      final original = journey(0)
        ..badges[1] = 8
        ..caught.addAll([144, 145, 146]);
      final g = fromLegacySave(original);
      expect(g.hasSpecialAccess(151), isTrue);
      expect(g.hasSpecialAccess(249), isTrue);
      expect(g.hasSpecialAccess(251), isFalse);
      g.caught.addAll([243, 244, 245]);
      final copy = Game.read(g.encode());
      expect(copy.hasSpecialAccess(251), isFalse);
      expect(copy.hasSpecialAccess(151), isTrue);
      explore(copy, 6, 75);
      expect(copy.investigate(144), isTrue);
      copy.encounter(target: 144);
      copy.run();
      final pending = fromLegacySave(copy);
      expect(pending.canChallenge(144), isFalse);
      pending.tick(pending.last + 86400);
      expect(pending.canChallenge(144), isTrue);
      pending.completed.add(145);
      expect(fromLegacySave(pending).canChallenge(145), isFalse);
    },
  );

  test(
    'Mythical tickets are spent at first battle only, retry after 72 hours',
    () {
      final g = journey(2)
        ..caught.addAll([377, 378, 379])
        ..tickets = 5;
      explore(g, 0, 100);
      explore(g, 0, 75);
      final tickets = g.tickets;
      expect(g.investigate(385), isTrue);
      final copy = Game.read(g.encode());
      expect(copy.tickets, tickets);
      copy.encounter(target: 385);
      expect(copy.tickets, tickets - 5);
      final iv = copy.enemy!.iv;
      copy.run();
      copy.tick(copy.last + 72 * 3600 - 1);
      expect(copy.canChallenge(385), isFalse);
      copy.tick(copy.last + 1);
      copy.encounter(target: 385);
      expect(copy.enemy!.iv, iv);
      expect(copy.tickets, tickets - 5);
    },
  );
}
