import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_time/ai_usage.dart';
import 'package:pocket_time/game.dart';
import 'package:pocket_time/i18n.dart';
import 'package:pocket_time/main.dart';
import 'package:pocket_time/storage.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

void main() {
  Library library(AppLanguage lang) {
    final db = Library(sqlite3.openInMemory())..languageCode = lang.name;
    addTearDown(db.db.dispose);
    return db;
  }

  for (final lang in AppLanguage.values) {
    testWidgets(
      'Dex, clues and investigation before spending tickets · $lang',
      (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = const Size(430, 670);
        final db = library(lang);
        final g = Game(nowSeconds())
          ..region = 2
          ..badges[2] = 8
          ..caught.addAll([377, 378, 379]);
        final lead = Member.roll(149, g.rng, level: 100);
        g
          ..party.add(lead)
          ..register(lead, owned: true);
        for (final minutes in [100, 75]) {
          g.adjustFocus(minutes - g.focusMinutes);
          g.startExploration();
          g.tick(g.last + minutes * 60);
          g.acknowledgeExploration();
        }
        final tickets = g.tickets;
        await t.pumpWidget(PocketTime(db, g));
        await t.pumpAndSettle();
        Future<void> tap(String s) async {
          expect(find.text(s).hitTestable(), findsWidgets, reason: s);
          await t.tap(find.text(s).hitTestable().first);
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
        }

        await tap(tr('도감'));
        await tap(tr('전설 단서'));
        await t.scrollUntilVisible(
          find.text(speciesName(385)),
          130,
          scrollable: find.byType(Scrollable).last,
        );
        await t.pumpAndSettle();
        await tap(speciesName(385));
        await tap(tr('조사하기'));
        expect(g.journal.investigated(385), isTrue);
        expect(Game.read(db.saved!).journal.investigated(385), isTrue);
        expect(g.tickets, tickets);
        expect(g.enemy, isNull);
        await tap(tr('나중에'));
        await tap(speciesName(385));
        await tap(tr('조우권 5장'));
        expect(g.enemy?.id, 385);
        expect(g.tickets, tickets - 5);
        await t.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets('Fold simultaneous clues in the AI results window · $lang', (
      t,
    ) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(328, 392);
      final g = Game(nowSeconds())
        ..start(0, 1)
        ..badges[0] = 8
        ..area = 7
        ..aiTools = 1;
      g.party.first.id = 6;
      g.startExploration();
      g.tick(g.last + 1500);
      g.settleAi(const AiUsage(codex: 7500));
      expect(g.journal.news, containsAll([146, 151]));
      await t.pumpWidget(PocketTime(library(lang), g));
      await t.pumpAndSettle();
      final heading = tr('단서 {0}건 · {1} 외', [
        g.journal.news.length,
        speciesName(146),
      ]);
      await t.tap(find.text(heading));
      await t.pumpAndSettle();
      expect(find.text(speciesName(151)), findsOneWidget);
      expect(find.text(tr('결과 확인')).hitTestable(), findsOneWidget);
      await t.tap(find.text(tr('단서 접기')));
      await t.pumpAndSettle();
      expect(find.text(heading), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('Map clue and travel to its area, no registration by viewing', (
    t,
  ) async {
    final g = Game(nowSeconds())
      ..start(0, 0)
      ..badges[0] = 6;
    await t.pumpWidget(PocketTime(library(AppLanguage.ko), g));
    await t.pumpAndSettle();
    Future<void> tap(String s) async {
      await t.tap(find.text(s).hitTestable().first);
      await t.pumpAndSettle();
    }

    await tap('관동 · 1번도로  ›');
    await tap('단서');
    await tap('프리져');
    expect(find.textContaining('남은 시간 75분'), findsOneWidget);
    await tap('지역 보기');
    expect(g.area, 6);
    expect(g.seen.contains(144), isFalse);
    expect(g.caught.contains(144), isFalse);
    expect(find.text('탐험 지역'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
