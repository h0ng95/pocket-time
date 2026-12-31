import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_time/game.dart';
import 'package:pocket_time/stat_data.dart';

import 'battle_fixture.dart';
import 'legend_fixture.dart';

Member member(int id, {int level = 100, int nature = 0}) => Member(
  id,
  false,
  (level - 1) * Member.levelCost,
  List.filled(6, 31),
  nature: nature,
);

void main() {
  test('All default forms have six base stats and yield 1–3 EVs', () {
    expect(speciesStats.length, speciesCount + 1);
    for (final s in speciesStats.skip(1)) {
      expect(s.base, hasLength(6));
      expect(s.base, everyElement(inInclusiveRange(1, 255)));
      expect(s.yieldEv, hasLength(6));
      expect(s.yieldEv, everyElement(inInclusiveRange(0, 3)));
      expect(s.yieldEv.reduce((a, b) => a + b), inInclusiveRange(1, 3));
    }
    expect(speciesStats[25].base, [35, 55, 30, 50, 40, 90]);
    expect(speciesStats[488].base, [120, 70, 120, 75, 130, 85]);
    expect(speciesStats[199].yieldEv, [0, 0, 0, 0, 3, 0]);
    expect(speciesStats[65].yieldEv, [0, 0, 0, 3, 0, 0]);
    expect(speciesStats[26].yieldEv, [0, 0, 0, 0, 0, 3]);
  });

  test('Level, IVs, EV quarters and nature use integer floors in order', () {
    final p = member(25, level: 50, nature: 10);
    expect(p.natureName, '고집');
    expect(Stat.values.map(p.stat), [110, 82, 50, 63, 60, 110]);
    p.ev[1] = 3;
    expect(p.stat(Stat.attack), 82);
    p.ev[1] = 4;
    expect(p.stat(Stat.attack), 83);
    p.ev[1] = 252;
    expect(p.stat(Stat.attack), 117);
    final shedinja = member(292)..ev[0] = 252;
    expect(shedinja.maxHp, 1);
    expect(Member(25, false, 0, List.filled(6, 0)).maxHp, 11);
  });

  test('25 natures include five neutral pairs and never change HP', () {
    expect(natures.length, 25);
    expect(natures.map((n) => (n.up, n.down)).toSet(), hasLength(25));
    expect(natures.where((n) => n.up == n.down), hasLength(5));
    for (int i = 0; i < natures.length; i++) {
      final p = member(6, nature: i);
      expect(p.natureEffect(Stat.hp), 0);
      expect(p.maxHp, 297);
      expect(Stat.values.map(p.natureEffect).reduce((a, b) => a + b), 0);
    }
  });

  test('Physical and special moves use their respective stat pairs', () {
    int damage(int move, {int nature = 0, Stat? defense}) {
      final foe = member(1);
      if (defense != null) foe.ev[defense.index] = 252;
      final user = member(6, nature: nature);
      final game = Game(0, random: Random(42))..party.add(user);
      expect(game.replaceMove(user, 0, move), isTrue);
      game.enemy = foe;
      game.attack(0);
      return foe.damage;
    }

    const physical = 10, special = 52;
    expect(damage(physical, nature: 10), greaterThan(damage(physical)));
    expect(damage(special, nature: 10), lessThan(damage(special)));
    expect(damage(physical, defense: Stat.defense), lessThan(damage(physical)));
    expect(damage(special, defense: Stat.defense), damage(special));
    expect(damage(special, defense: Stat.spDefense), lessThan(damage(special)));
    expect(damage(physical, defense: Stat.spDefense), damage(physical));
  });

  test(
    'Training respects both EV caps and does not revive a fainted member',
    () {
      final p = member(1)..ev[5] = 254;
      p.train(26);
      expect(p.ev[5], 255);
      p.ev[1] = 254;
      p.train(3);
      expect(p.totalEv, 510);
      expect(p.ev[3], 1);
      p.train(25);
      expect(p.totalEv, 510);
      final q = member(4)..ev[0] = 3;
      final hp = q.maxHp;
      q.damage = hp;
      q.train(10);
      expect(q.maxHp, hp + 1);
      expect(q.hp, 0);
    },
  );

  test('Only a knockout triggers automatic party training, never storage', () {
    final g = Game(0)
      ..party.addAll([member(1), member(4)])
      ..box.add(member(7));
    g.startExploration();
    g.tick(300);
    g.enemy = member(25);
    g.run();
    g.enemy = member(25);
    g.enemy!.damage = g.enemy!.maxHp - 1;
    g.balls[2] = 1;
    g.toss(2);
    expect(g.party, hasLength(3));
    expect(g.party.every((p) => p.totalEv == 0), isTrue);
    g.enemy = member(25);
    g.enemy!.damage = g.enemy!.maxHp - 1;
    g.attack(0);
    g.attack(0);
    for (final p in g.party) {
      expect(p.ev, [0, 0, 0, 0, 0, 2]);
    }
    expect(g.box.single.totalEv, 0);
  });

  test('Gym participants survive switching, fainting and resuming', () {
    final g = Game(0, random: Random(42))
      ..party.addAll([
        member(1),
        member(4),
        battler(28, [98], level: 100),
        member(10),
      ]);
    // The third gym allows three entrants. The fourth stays outside.
    g.badges[0] = 2;
    g.encounter(trainer: true);
    final enemy = g.enemy!;
    final yieldEv = speciesStats[enemy.id].yieldEv;
    g.party[1].damage = g.party[1].maxHp - 1;
    g.switchTo(1);
    expect(g.active, 0);
    g.switchTo(2);
    enemy.damage = enemy.maxHp - 1;
    final resumed = Game.read(g.encode())..attack(0);
    for (final p in resumed.party.take(3)) {
      expect(p.ev, yieldEv);
    }
    expect(resumed.party[1].hp, 0);
    expect(resumed.party.last.totalEv, 0);
  });

  test('Evolution and fixed encounter retries retain individual data', () {
    final g = Game(0, random: Random(3))..party.add(member(1, nature: 10));
    final starter = g.party.first..train(25);
    final oldMax = starter.maxHp;
    g.evolve(starter);
    expect(starter.id, 2);
    expect(starter.maxHp, greaterThan(oldMax));
    g.badges[0] = 8;
    final migrated = fromLegacySave(g)..encounter(target: 144);
    final foe = migrated.enemy!;
    migrated.run();
    final restored = Game.read(migrated.encode())
      ..tick(86400)
      ..encounter(target: 144);
    expect(restored.party.first.nature, 10);
    expect(restored.party.first.ev, [0, 0, 0, 0, 0, 2]);
    expect(restored.enemy!.nature, foe.nature);
    expect(restored.enemy!.iv, foe.iv);
  });

  test(
    'Version 1 preserves attack effort, surviving HP and knockouts once',
    () {
      final g = Game(0)
        ..party.add(member(1, level: 1))
        ..box.add(member(4, level: 1))
        ..enemy = member(7, level: 1);
      final old = jsonDecode(g.encode()) as Map<String, dynamic>;
      old['version'] = 1;
      old.remove('gymParticipants');
      for (final data in [old['party'][0], old['box'][0], old['enemy']]) {
        data.remove('nature');
        data.remove('moves');
        data['pp'] = [35, 25, 15, 5];
        data.remove('ev');
        data['effort'] = 132;
      }
      old['party'][0]['damage'] = 41;
      old['box'][0]['damage'] = 42;
      old['enemy']['damage'] = 21;
      final restored = Game.read(jsonEncode(old));
      expect(restored.party.single.hp, 1);
      expect(restored.party.single.natureName, '노력');
      expect(restored.box.single.hp, 0);
      expect(restored.enemy!.hp, (restored.enemy!.maxHp / 2).ceil());
      for (final p in [
        restored.party.single,
        restored.box.single,
        restored.enemy!,
      ]) {
        expect(p.ev, [0, 132, 0, 0, 0, 0]);
        expect(p.iv, List.filled(6, 31));
      }
      expect(Game.read(restored.encode()).encode(), restored.encode());
    },
  );
}
