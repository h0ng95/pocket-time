import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_time/game.dart';
import 'package:pocket_time/main.dart';
import 'package:pocket_time/storage.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

void main() {
  testWidgets(
    'Party HP tracks and right-aligned badges stay in fixed columns',
    (tester) async {
      final library = Library(sqlite3.openInMemory())..languageCode = 'ko';
      addTearDown(library.db.dispose);
      final game = Game(nowSeconds())
        ..start(1, 2)
        ..party.add(
          Member(133, false, 24 * Member.levelCost, List.filled(6, 15)),
        )
        ..party.add(
          Member(93, false, 99 * Member.levelCost, List.filled(6, 15)),
        )
        ..evolutionStock[-1] = 1;
      game.party.last
        ..status = Status.paralysis
        ..damage = 75
        ..moves.hasNew = true;
      await tester.pumpWidget(PocketTime(library, game));
      await tester.pumpAndSettle();
      await tester.tap(find.text('파티'));
      await tester.pumpAndSettle();

      expect(find.text('새 기술'), findsOneWidget);
      expect(find.text('진화 가능'), findsOneWidget);
      expect(find.text('마비'), findsOneWidget);
      final bars = find.byType(LinearProgressIndicator);
      expect(bars, findsNWidgets(3));
      final first = tester.getRect(bars.first);
      for (final (i, title) in ['★ 파트너', '노말', '독'].indexed) {
        final m = game.party[i];
        final track = tester.getRect(bars.at(i));
        expect(track.left, closeTo(first.left, 0.01));
        expect(track.right, closeTo(first.right, 0.01));
        expect(
          tester.widget<LinearProgressIndicator>(bars.at(i)).value,
          m.hp / m.maxHp,
        );
        final hp = find.text('${m.hp} / ${m.maxHp}');
        final badge = find
            .ancestor(of: find.text(title), matching: find.byType(Container))
            .first;
        expect(
          tester.getTopRight(badge).dx,
          closeTo(tester.getTopRight(hp).dx, 0.01),
          reason: title,
        );
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('D-pad cycles through available tabs and SELECT opens settings', (
    tester,
  ) async {
    final library = Library(sqlite3.openInMemory());
    addTearDown(library.db.dispose);
    final game = Game(nowSeconds());
    await tester.pumpWidget(PocketTime(library, game));
    await tester.pumpAndSettle();
    Future<void> press(String tip) async {
      await tester.tap(find.byTooltip(tip));
      await tester.pumpAndSettle();
    }

    expect(find.text('설정'), findsNothing);
    await press('다음 탭');
    expect(find.text('첫 파트너를 골라 줘'), findsNothing);
    await press('이전 탭');
    expect(find.text('첫 파트너를 골라 줘'), findsOneWidget);
    await tester.tap(find.text('선택').first);
    await tester.pumpAndSettle();
    await press('이전 탭');
    expect(find.text('PC 보관함'), findsOneWidget);
    await press('다음 탭');
    expect(find.text('탐험 시작'), findsOneWidget);
    await press('설정');
    expect(find.text('백업 · 복원'), findsOneWidget);
    await press('다음 탭');
    expect(find.text('탐험 시작'), findsOneWidget);
    await press('설정 열기');
    expect(find.text('백업 · 복원'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('A pause click at expiry settles once without restarting', (
    tester,
  ) async {
    final library = Library(sqlite3.openInMemory());
    addTearDown(library.db.dispose);
    final game = Game(nowSeconds())
      ..start(0, 0)
      ..startExploration();
    await tester.pumpWidget(PocketTime(library, game));
    await tester.pumpAndSettle();
    game.last = nowSeconds() - game.focus;
    await tester.tap(find.text('일시 정지하고 열기'));
    await tester.pumpAndSettle();
    expect(find.text('탐험 완료!'), findsOneWidget);
    expect(find.text('홈'), findsNothing);
    expect(find.text('+125pt'), findsOneWidget);
    expect(find.text('+4,050'), findsOneWidget);
    expect((game.sessions, game.points, game.exploring), (1, 125, false));
    expect(Game.read(library.saved!).sessions, 1);
    await tester.tap(find.text('결과 확인'));
    await tester.pumpAndSettle();
    expect(find.text('홈'), findsOneWidget);
    expect((game.points, Game.read(library.saved!).hasResult), (125, false));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Starter, timer, management, battle and party fit the display', (
    tester,
  ) async {
    final library = Library(sqlite3.openInMemory());
    addTearDown(library.db.dispose);
    final game = Game(nowSeconds(), random: Random(4));
    await tester.pumpWidget(PocketTime(library, game));
    await tester.pumpAndSettle();
    Future<void> tap(String title) async {
      await tester.tap(find.text(title).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: title);
    }

    await tap('내 도트 가져오기');
    await tap('이로치');
    await tap('배틀 미리보기');
    await tap('일반');
    await tap('관리로');
    await tap('홈');
    await tap('선택');
    expect(find.text('휴식 중'), findsOneWidget);
    await tap('탐험 시작');
    expect(game.exploring, isTrue);
    expect(find.text('상점'), findsNothing);
    expect(find.byTooltip('배틀 화면'), findsNothing);
    await tap('일시 정지하고 열기');
    expect(Game.read(library.saved!).exploration, ExplorationState.paused);
    await tap('관동 · 1번도로  ›');
    await tap('성도');
    expect(game.exploring, isFalse);
    await tap('탐험 재개');
    expect(game.exploring, isTrue);
    await tap('일시 정지하고 열기');
    expect(find.text('탐험 재개'), findsOneWidget);
    await tester.tap(find.byTooltip('탐험 시작 / 재개'));
    await tester.pumpAndSettle();
    expect(find.text('탐험 중'), findsOneWidget);
    await tap('일시 정지하고 열기');
    await tester.tap(find.byTooltip('탐험 타이머 초기화'));
    await tester.pumpAndSettle();
    expect(game.exploring, isFalse);
    expect(find.text('탐험 시작'), findsOneWidget);
    await tap('첫 조우 무료');
    await tap('첫 야생 조우  ·  무료');
    expect(game.enemy, isNotNull);
    await tap('몸통박치기');
    await tap('볼 던지기');
    await tap('돌아가기');
    await tap('도망');
    await tap('전설 · 환상 조우');
    await tap('돌아가기');
    for (int i = 2; i <= 7; i++) {
      (i > 6 ? game.box : game.party).add(Member.roll(i, Random(i)));
    }
    await tap('파티');
    await tap('이상해씨');
    final starter = game.party.first;
    expect(find.text('성격  ${starter.natureName}'), findsOneWidget);
    for (final title in ['종족값', '개체값', '노력치', '실제']) {
      expect(find.text(title), findsOneWidget);
    }
    for (final stat in Stat.values) {
      final arrow = switch (starter.natureEffect(stat)) {
        1 => '↑',
        -1 => '↓',
        _ => '',
      };
      expect(find.text(stat.label), findsWidgets);
      expect(find.text('${starter.stat(stat)}$arrow'), findsWidgets);
    }
    await tap('파티로');
    await tap('보관함  ›');
    await tap('돌아가기');
    await tap('도감');
    await tap('일반');
    await tap('상점');
    await tap('센터');
    await tester.tap(find.byTooltip('설정 열기'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
