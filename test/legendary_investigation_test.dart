import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_time/game.dart';
import 'package:pocket_time/i18n.dart';
import 'package:pocket_time/investigation_art.dart';
import 'package:pocket_time/main.dart';
import 'package:pocket_time/storage.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

Game _game(int region) {
  final g = Game(nowSeconds() + 300)
    ..region = region
    ..badges[region] = 8
    ..tickets = 7;
  final lead = Member.roll(306, g.rng, level: 100);
  g
    ..party.add(lead)
    ..register(lead, owned: true);
  return g;
}

void _visit(Game g, int area, [int minutes = 25]) {
  expect(g.selectArea(g.region, area), isTrue);
  g.adjustFocus(minutes - g.focusMinutes);
  g.startExploration();
  g.tick(g.last + minutes * 60);
  expect(g.hasResult, isTrue);
  g.acknowledgeExploration();
}

Future<void> _tap(WidgetTester t, String s) async {
  final match = find.text(s).hitTestable();
  expect(match, findsWidgets, reason: s);
  await t.tap(match.first);
  await t.pumpAndSettle();
  expect(t.takeException(), isNull);
}

Future<Library> _open(WidgetTester t, Game g, AppLanguage lang) async {
  final db = Library(sqlite3.openInMemory())..languageCode = lang.name;
  addTearDown(db.db.dispose);
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = const Size(430, 670);
  await t.pumpWidget(PocketTime(db, g));
  await t.pumpAndSettle();
  await _tap(t, tr('도감'));
  await _tap(t, tr('전설 단서'));
  return db;
}

void main() {
  test(
    'Failed investigation save can be retried without changing the quest',
    () {
      final g = _game(2);
      _visit(g, 2);
      final before = g.encode();
      expect(
        () =>
            g.investigate(377, persist: () => throw StateError('write failed')),
        throwsStateError,
      );
      expect(g.encode(), before);
      var saves = 0;
      expect(g.investigate(377, persist: () => saves++), isTrue);
      expect(g.investigate(377, persist: () => saves++), isFalse);
      expect(saves, 1);
    },
  );

  for (final lang in AppLanguage.values) {
    testWidgets('Johto map stays aligned when switching trails · $lang', (
      t,
    ) async {
      final g = _game(1);
      _visit(g, 5);
      _visit(g, 0, 10);
      _visit(g, 2);
      _visit(g, 8);
      await _open(t, g, lang);
      await _tap(t, tr('추적 지도'));
      final map = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is JohtoTerrain,
      );
      final path = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is JohtoPaths,
      );
      final rect = t.getRect(map);
      expect(rect.height, greaterThan(165));
      // Route 29 in progress, Mt. Silver ready to investigate, Whirl Islands next.
      for (final (index, destination) in [0, 8, 4].indexed) {
        await _tap(t, speciesName(243 + index));
        expect(t.getRect(map), rect);
        expect(t.getRect(path), rect);
        final marks = t.widget<CustomPaint>(path).painter! as JohtoPaths;
        expect(marks.index, index);
        expect(marks.destination, destination);
        for (final step in g.legendTrail(243 + index).steps) {
          expect(find.text(step.title), findsOneWidget);
          expect(find.text(step.counter), findsWidgets);
        }
      }
      await t.pumpWidget(const SizedBox.shrink());
    });

    testWidgets(
      'Johto routes are independent, replay keeps the free encounter · $lang',
      (t) async {
        final g = _game(1);
        _visit(g, 5);
        _visit(g, 0, 15);
        _visit(g, 1, 15);
        _visit(g, 4);
        _visit(g, 6);
        final tickets = g.tickets;
        final db = await _open(t, g, lang);
        await _tap(t, speciesName(243));
        await _tap(t, tr('조사하기'));
        expect(g.journal.investigated(243), isFalse);
        await _tap(t, speciesName(244));
        expect(find.text(tr('건너뛰기')), findsNothing);
        expect(find.text(tr('지역 보기')), findsOneWidget);
        await _tap(t, speciesName(245));
        await _tap(t, tr('수면 살펴보기'));
        expect(Game.read(db.saved!).journal.investigated(245), isTrue);
        expect(g.journal.investigated(243), isFalse);
        await _tap(t, speciesName(243));
        await _tap(t, tr('번개 자국 잇기'));
        final after = g.encode();
        await _tap(t, tr('다시 보기'));
        await _tap(t, tr('건너뛰기'));
        expect(g.encode(), after);
        expect(g.enemy, isNull);
        await _tap(t, tr('무료 도전'));
        expect(g.enemy?.id, 243);
        expect(g.tickets, tickets);
        await t.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets(
      'Mt. Pyre slots work in any order and preserve each seal · $lang',
      (t) async {
        final g = _game(2);
        _visit(g, 2);
        _visit(g, 7, 50);
        _visit(g, 6);
        final tickets = g.tickets;
        final db = await _open(t, g, lang);
        await _tap(t, tr('비석'));
        await _tap(t, speciesName(378));
        await _tap(t, tr('석판 뒤집기'));
        await _tap(t, speciesName(379));
        for (int n = 1; n <= 3; n++) {
          expect(g.journal.investigated(379), isFalse);
          await _tap(t, tr('쇳조각 맞추기 {0}/3', [n]));
        }
        expect(g.journal.investigated(379), isTrue);
        expect(g.journal.investigated(378), isFalse);
        expect(g.journal.investigated(377), isFalse);
        await _tap(t, speciesName(378));
        await _tap(t, tr('석판 끼우기'));
        await _tap(t, speciesName(377));
        await _tap(t, speciesName(377));
        await _tap(t, tr('조사 카드'));
        await _tap(t, tr('다시 보기'));
        await _tap(t, tr('돌아가기'));
        final saved = Game.read(db.saved!);
        for (final n in [377, 378, 379]) {
          expect(saved.journal.investigated(n), isTrue);
        }
        expect(saved.tickets, tickets);
        expect(saved.enemy, isNull);
        await t.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets(
      'Reversed Turnback Cave exit and skip give identical saves · $lang',
      (t) async {
        final g = _game(3)
          ..caught.addAll([483, 484])
          ..seen.addAll([483, 484]);
        _visit(g, 7);
        final saved = g.encode();
        final db = await _open(t, g, lang);
        await _tap(t, tr('반전 지도'));
        final left = t.getCenter(find.text(habitats[3][2].name)).dx;
        final right = t.getCenter(find.text(habitats[3][0].name)).dx;
        expect(left, lessThan(right));
        expect(g.journal.investigated(487), isFalse);
        await _tap(t, tr('출구'));
        await _tap(t, tr('입구'));
        expect(Game.read(db.saved!).journal.investigated(487), isTrue);
        expect(g.enemy, isNull);
        await t.pumpWidget(const SizedBox.shrink());
        final copy = Game.read(saved);
        await _open(t, copy, lang);
        await _tap(t, tr('반전 지도'));
        await _tap(t, tr('건너뛰기'));
        expect(copy.encode(), g.encode());
        expect(copy.area, 7);
        await t.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets(
    'The map shortcut returns to the same place and tracks the next stop',
    (t) async {
      final g = _game(1);
      _visit(g, 5);
      _visit(g, 0, 15);
      await _open(t, g, AppLanguage.ko);
      await _tap(t, '홈');
      await _tap(t, '${regions[g.region]} · ${g.habitat.name}  ›');
      await _tap(t, '✦ 불탄탑 추적 지도  ›');
      await _tap(t, '돌아가기');
      expect(find.text('탐험 지역'), findsOneWidget);
      expect(g.area, 0);
      await _tap(t, '✦ 불탄탑 추적 지도  ›');
      await _tap(t, '지역 보기');
      expect(g.area, 1);
      expect(g.journal.investigated(243), isFalse);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Missing registrations keep the exit shut and do not count earlier visits',
    (t) async {
      final g = _game(3)..caught.add(483);
      _visit(g, 7);
      await _open(t, g, AppLanguage.ko);
      await _tap(t, '반전 지도');
      await _tap(t, '출구');
      expect(find.text('건너뛰기'), findsNothing);
      expect(g.journal.investigated(487), isFalse);
      await _tap(t, '조건 확인');
      await _tap(t, '반전 지도');
      await _tap(t, '돌아가기');
      expect(find.text('전설 단서'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      g.caught.add(484);
      expect(g.legendTrail(487).next?.value, 0);
    },
  );

  testWidgets(
    'Six badges allow navigation, but cannot bypass the regional pass',
    (t) async {
      final g = _game(1)..badges[1] = 6;
      await _open(t, g, AppLanguage.ko);
      await _tap(t, '추적 지도');
      expect(find.text('건너뛰기'), findsNothing);
      await _tap(t, '지역 보기');
      expect(g.area, 5);
      expect(g.journal.investigated(243), isFalse);
      await t.pumpWidget(const SizedBox.shrink());
      _visit(g, 5);
      _visit(g, 0, 15);
      _visit(g, 1, 15);
      _visit(g, 6, 15);
      await _open(t, g, AppLanguage.ko);
      await _tap(t, '추적 지도');
      await _tap(t, speciesName(243));
      expect(find.text('건너뛰기'), findsNothing);
      expect(find.text('배지 8개 필요'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
