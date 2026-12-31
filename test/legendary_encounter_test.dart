import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_time/art.dart';
import 'package:pocket_time/battle_landscape.dart';
import 'package:pocket_time/game.dart';
import 'package:pocket_time/i18n.dart';
import 'package:pocket_time/legendary_backdrop.dart';
import 'package:pocket_time/main.dart';
import 'package:pocket_time/storage.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

import 'battle_fixture.dart';
import 'legend_fixture.dart';

Game _game(int region) {
  final g = Game(nowSeconds() + 300)
    ..region = region
    ..badges[region] = 8
    ..tickets = 8;
  final lead = Member.roll(306, g.rng, level: 100);
  g
    ..party.add(lead)
    ..register(lead, owned: true);
  return g;
}

Future<void> _tap(WidgetTester t, String label) async {
  final findLabel = find.text(label).hitTestable();
  expect(findLabel, findsWidgets, reason: label);
  await t.tap(findLabel.first);
  await t.pumpAndSettle();
}

Library _library(AppLanguage lang) {
  final db = Library(sqlite3.openInMemory())..languageCode = lang.name;
  addTearDown(db.db.dispose);
  return db;
}

Future<void> _mount(WidgetTester t, Library db, Game g) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = const Size(430, 670);
  await t.pumpWidget(RepaintBoundary(child: PocketTime(db, g)));
  await t.pumpAndSettle();
}

Future<void> _start(WidgetTester t, int id) async {
  await _tap(t, tr('도감'));
  await _tap(t, tr('전설 단서'));
  await t.scrollUntilVisible(
    find.text(speciesName(id)),
    130,
    scrollable: find.byType(Scrollable).last,
  );
  await t.pumpAndSettle();
  await _tap(t, speciesName(id));
  final button = find
      .text(tr(rankOf(id) == 2 ? '조우권 5장' : '무료 도전'))
      .hitTestable();
  expect(button, findsOneWidget);
  await t.tap(button);
  await t.pump();
  await t.pump(const Duration(milliseconds: 450));
}

LegendaryBackdrop _scene(WidgetTester t) => t
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((p) => p.painter)
    .whereType<LegendaryBackdrop>()
    .single;

Rect _checkFrame(WidgetTester t, int id) {
  final frame = t.getRect(
    find.byWidgetPredicate((w) => w is Portrait && w.id == id),
  );
  final stage = t.getRect(
    find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is LegendaryBackdrop,
    ),
  );
  expect(stage.intersect(frame), frame, reason: '#$id outside stage');
  for (final key in ['player-health', 'opponent-health']) {
    final panel = t.getRect(
      find
          .ancestor(
            of: find.byKey(ValueKey(key)),
            matching: find.byType(Positioned),
          )
          .first,
    );
    expect(panel.overlaps(frame), isFalse, reason: '#$id touches $key');
  }
  return frame;
}

void main() {
  for (final lang in AppLanguage.values) {
    testWidgets('All 35 backgrounds and first appearances · $lang', (t) async {
      final db = _library(lang);
      final ids = <int>{};
      for (var r = 0; r < 4; r++) {
        for (final n in specials(r)) {
          // Preserve old access even without any journal progress.
          final g = fromLegacySave(
            _game(r)
              ..caught.addAll(
                specials(r).where((id) => rankOf(id) == 1).take(3),
              ),
          );
          final before = g.tickets;
          await _mount(t, db, g);
          await _start(t, n);
          expect(g.enemy?.id, n);
          expect(g.special, isTrue);
          expect(g.tickets, before - (rankOf(n) == 2 ? 5 : 0));
          final frame = _scene(t);
          final bounds = _checkFrame(t, n);
          if (rankOf(n) == 1) {
            expect(bounds.width, greaterThan(battleSize(n).clamp(60.0, 76.0)));
          }
          if (n == 151) expect(bounds.width, battleSize(n).clamp(60.0, 76.0));
          ids.add(frame.id);
          expect(frame.id, n);
          expect(frame.progress, inExclusiveRange(0, 1));
          expect(Game.read(db.saved!).enemy?.id, n);
          await t.pumpAndSettle();
          expect(_scene(t).progress, 1);
          expect(_checkFrame(t, n), bounds);
          expect(g.turn, 1);
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox.shrink());
        }
      }
      expect(ids, hasLength(35));
    }, timeout: const Timeout(Duration(minutes: 2)));
  }

  testWidgets(
    'Large combatants stay clear of both panels during turn playback',
    (t) async {
      final db = _library(AppLanguage.ko);
      // Force two ordinary strikes so a variable move or knockout cannot
      // end the playback before we sample both lunges.
      final g = _game(2);
      final player = battler(383, [33], level: 80);
      g.party[0] = player;
      g.register(player, owned: true);
      g.fixed[382] = battler(382, [33], level: 80);
      await _mount(t, db, g);
      await _start(t, 382);
      await t.pumpAndSettle();
      final foe = _checkFrame(t, 382);
      final ally = _checkFrame(t, 383);
      expect(foe.size, const Size(120, 86));
      expect(ally.size, const Size(110, 84));
      final attack = g.party.first.moves.equipped.firstWhere((m) => m.damaging);
      await t.tap(find.text(attack.name));
      await t.pump();
      var allyMoved = false, foeMoved = false;
      for (int i = 0; i < 42; i++) {
        final a = _checkFrame(t, 383);
        final b = _checkFrame(t, 382);
        allyMoved |= a.left > ally.left + 10;
        foeMoved |= b.left < foe.left - 10;
        expect(_scene(t).id, 382);
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(allyMoved && foeMoved, isTrue);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'A skipped arrival, restore and free retry keep the fixed encounter',
    (t) async {
      final db = _library(AppLanguage.ko);
      final g = fromLegacySave(_game(1));
      await _mount(t, db, g);
      await _start(t, 243);
      final saved = Game.read(db.saved!);
      expect(_scene(t).progress, lessThan(1));
      await t.tapAt(const Offset(173, 157));
      await t.pumpAndSettle();
      expect(_scene(t).progress, 1);
      expect(g.turn, 1);
      await t.pumpWidget(const SizedBox.shrink());
      await _mount(t, db, saved);
      await _tap(t, tr('배틀'));
      expect(_scene(t).progress, 1);
      final first = saved.enemy;
      saved.run();
      saved.tick(saved.last + 86400);
      await t.pumpWidget(const SizedBox.shrink());
      await _mount(t, db, saved);
      await _start(t, 243);
      expect(_scene(t).progress, 1);
      expect(saved.enemy, same(first));
      await t.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Reduced motion skips reveal and normal fights use the standard landscape',
    (t) async {
      final db = _library(AppLanguage.ko);
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final g = fromLegacySave(_game(1));
      await _mount(t, db, g);
      await _start(t, 243);
      expect(_scene(t).progress, 1);
      await t.pumpWidget(const SizedBox.shrink());
      g
        ..run()
        ..encounter();
      await _mount(t, db, g);
      await _tap(t, tr('배틀'));
      expect(
        t
            .widgetList<CustomPaint>(find.byType(CustomPaint))
            .map((w) => w.painter)
            .whereType<BattleLandscape>(),
        hasLength(1),
      );
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
