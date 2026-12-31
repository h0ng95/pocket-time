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
    expect(g.hasSpecialAccess(id), isTrue);
    expect(g.unlocked(id), isTrue);
    expect(Game.read(g.encode()).unlocked(id), isTrue);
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
      expect(g.hasSpecialAccess(id), isFalse);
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
    expect(old.legendTrail(144).steps.first.value, 0);
    old.acknowledgeExploration();
    explore(old, 6, 5);
    expect(old.legendTrail(144).steps.first.value, 5);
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
      add(g, 7);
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
      add(g, 7);
      explore(g, 6, 75);
      ready(g, [144, 145, 146]);
      explore(g, 8, 50);
      expect(g.legendTrail(150).steps.last.value, 0);
      explore(g, 0, 60);
      expect(g.legendTrail(151).steps.last.value, 0);
      explore(g, 0, 15);
      expect(g.hasSpecialAccess(151), isFalse);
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
      add(g, 7);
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
      explore(g, 5, 25);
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
    expect(g.hasSpecialAccess(486), isTrue);
    expect(g.deposit(g.party.last), isTrue);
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
      expect(copy.hasSpecialAccess(145), isFalse);
      copy.badges[0] = 8;
      expect(copy.hasSpecialAccess(145), isTrue);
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
      expect(copy.legendTrail(144).steps.first.value, 25);
      expect(copy.journal.news, contains(144));
      copy.acknowledgeExploration();
      copy.acknowledgeExploration();
      expect(copy.journal.news, isEmpty);
      expect(Game.read(copy.encode()).legendTrail(144).steps.first.value, 25);
    },
  );

  test(
    'Automatic access, retry, capture rights and a legacy save across regions',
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
      expect(copy.hasSpecialAccess(144), isTrue);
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
      explore(g, 5, 75);
      final tickets = g.tickets;
      expect(g.hasSpecialAccess(385), isTrue);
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

  test('Articuno counts any Water or Ice party member once per session', () {
    final g = journey(0);
    explore(g, 6, 75);
    expect(g.hasSpecialAccess(144), isFalse);
    add(g, 87);
    explore(g, 6, 10);
    expect(g.legendTrail(144).steps.last.value, 10);
    g.party.removeLast();
    add(g, 124);
    explore(g, 6, 15);
    ready(g, [144]);
  });

  test('The Lake of Rage only replaces one wave at the Whirl Islands', () {
    final g = journey(1);
    explore(g, 6, 100);
    expect(g.legendTrail(249).steps.single.value, 25);
    explore(g, 4, 45);
    expect(g.canChallenge(249), isFalse);
    explore(g, 4, 5);
    ready(g, [249]);
  });

  test('Hoenn field types, concurrent minutes and weather prerequisites', () {
    final g = journey(2);
    for (final a in [2, 3, 4, 7]) {
      explore(g, a);
    }
    expect(g.hasSpecialAccess(382), isFalse);
    expect(g.hasSpecialAccess(383), isFalse);
    add(g, 7);
    add(g, 74);
    explore(g, 4);
    explore(g, 3);
    ready(g, [382, 383]);
    explore(g, 1);
    expect(g.legendTrail(385).complete, isFalse);
    expect(g.legendTrail(385).steps.first.value, 175);
    explore(g, 5);
    expect(g.legendTrail(385).complete, isTrue);
    expect(g.hasSpecialAccess(385), isFalse);
    g.caught.addAll([377, 378, 379]);
    ready(g, [385]);
  });

  test('Dialga needs Mt. Coronet after the three lake clues, not captures', () {
    final g = journey(3)..caught.addAll(Iterable.generate(35, (i) => 387 + i));
    explore(g, 3, 25);
    explore(g, 5, 15);
    add(g, 9);
    add(g, 3);
    g.partner(1);
    explore(g, 5, 15);
    g.partner(2);
    explore(g, 5, 15);
    rematch(g);
    explore(g, 0, 100);
    expect(g.hasSpecialAccess(483), isFalse);
    expect(g.legendTrail(483).steps.last.value, 0);
    explore(g, 3);
    ready(g, [483]);
  });

  test('Arceus tour remembers the origin across a pause, gates the last leg and keeps the direct route', () {
    var g = journey(3)
      ..badges = [8, 8, 8, 8]
      ..caught.addAll([483, 484, 480]);
    g.region = 0;
    explore(g, 8);
    g.caught.add(487);
    g.region = 3;
    explore(g, 3, 25);
    for (final r in [2, 1]) {
      g.region = r;
      explore(g, 8);
    }
    g.region = 3;
    explore(g, 3);
    expect(g.canChallenge(493), isFalse);
    g.region = 0;
    begin(g, 8, 25);
    g.pauseExploration();
    g.selectArea(1, 0);
    g = Game.read(g.encode())..startExploration();
    g.tick(g.last + 1500);
    expect(g.journal.news, contains(493));
    g.acknowledgeExploration();
    g.region = 3;
    expect(g.legendTrail(493).steps.last.value, 75);
    expect(g.hasSpecialAccess(493), isFalse);
    explore(g, 3, 20);
    expect(g.hasSpecialAccess(493), isFalse);
    explore(g, 3, 5);
    ready(g, [493]);
    expect(g.specialCost(493), 5);
  });

  test('Old partial minutes convert once and previous investigation rights survive', () {
    final g = journey(0)..badges = [8, 8, 8, 8];
    final data = jsonDecode(g.encode());
    data['legendJournal']
      ..remove('rules')
      ..['investigated'] = [487]
      ..['minutes'] = {
        '144': {'6': 65},
        '385': {'-1': 175},
        '483': {'-1': 100},
        '382': {'4': 20},
      };
    final copy = Game.read(jsonEncode(data));
    expect(copy.hasSpecialAccess(487), isTrue);
    expect(copy.legendTrail(385).complete, isTrue);
    expect(copy.legendTrail(483).steps.last.value, 25);
    expect(copy.legendTrail(382).steps.first.value, 20);
    expect(copy.legendTrail(144).steps.last.value, 15);
    explore(copy, 6, 10);
    final again = Game.read(copy.encode());
    expect(again.legendTrail(144).steps.last.value, 15);
    expect(again.hasSpecialAccess(144), isFalse);
    add(again, 7);
    explore(again, 6, 10);
    ready(again, [144]);
    expect(again.hasSpecialAccess(487), isTrue);
  });
}
