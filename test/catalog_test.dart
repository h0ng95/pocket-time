import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart' show SizedBox;
import 'package:pocket_time/sprite.dart';
import 'package:pocket_time/sprite_gaps.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_time/art.dart';
import 'package:pocket_time/badge_sprites.dart';
import 'package:pocket_time/catalog.dart';
import 'package:pocket_time/game.dart';
import 'package:pocket_time/main.dart';
import 'package:pocket_time/storage.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('All four regions have distinct badges with clear borders', () async {
    final badges = await BadgeSprite.load();
    expect(badges, hasLength(gyms.length));
    expect(await BadgeSprite.load(), same(badges));
    final seen = <int>{};
    for (final gym in gyms) {
      final image = badges[gym.id];
      final data = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      expect(
        seen.add(Object.hashAll(Uint8List.sublistView(data))),
        isTrue,
        reason: gym.badge,
      );
      int solid = 0, soft = 0;
      for (int y = 0; y < image.height; y++) {
        for (int x = 0; x < image.width; x++) {
          final alpha = data.getUint8((y * image.width + x) * 4 + 3);
          if (x == 0 ||
              y == 0 ||
              x == image.width - 1 ||
              y == image.height - 1) {
            expect(alpha, 0, reason: gym.badge);
          }
          if (alpha == 255) solid++;
          if (alpha > 0 && alpha < 255) soft++;
        }
      }
      expect(solid, greaterThan(150), reason: gym.badge);
      expect(soft, greaterThan(12), reason: gym.badge);
      int alphaAt(int x, int y) => data.getUint8((y * image.width + x) * 4 + 3);
      if (gym.badge == '레인') expect(alphaAt(18, 26), 0);
      if (gym.badge == '오렌지') expect(alphaAt(32, 29), 255);
      if (gym.badge == '글레이셔') expect(alphaAt(21, 27), 255);
    }
  });
  test('All forms decode from bundled PNGs, 493 unique slots', () async {
    final paths = <String>{};
    final unchanged = <String>[];
    expect(catalog.length, 494);
    for (int id = 1; id <= 493; id++) {
      expect(catalog[id].types, isNotEmpty);
      for (int i = 0; i < forms(id).length; i++) {
        final key = assetPath(id, i);
        expect(paths.add(key), isTrue);
        final sprite = await Sprite.load(key);
        expect(sprite.image.width, greaterThan(0));
        final normal = (await sprite.image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        final shiny = (await sprite.shinyImage.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        bool changed = false;
        for (int offset = 0; offset < normal.lengthInBytes; offset += 4) {
          final before = sprite.pixels.getUint32(offset);
          final after = normal.getUint32(offset);
          final alternate = shiny.getUint32(offset);
          if ((after & 255) != (alternate & 255)) {
            fail('Shiny alpha mismatch in $key at $offset');
          }
          if (before != 0xffffffff && (before & 255) != (after & 255)) {
            fail('Removed a non-white pixel in $key at $offset');
          }
          if (after != alternate) changed = true;
        }
        if (!changed) unchanged.add(sprite.stem);
        for (final (x, y) in spriteGaps[sprite.stem] ?? const <(int, int)>[]) {
          expect(
            sprite.pixels.getUint32(4 * (y * sprite.image.width + x)),
            0xffffffff,
            reason: key,
          );
          expect(
            normal.getUint32(4 * (y * sprite.image.width + x)),
            0,
            reason: key,
          );
          expect(
            sprite.silhouette.contains(ui.Offset(x + 0.5, y + 0.5)),
            isFalse,
            reason: key,
          );
        }
        expect(sprite.silhouette.getBounds().isEmpty, isFalse, reason: key);
      }
    }
    expect(paths.length, 579);
    expect(unchanged, isEmpty);
    expect(assetPath(412, 0), endsWith('412x.png'));
    expect(assetPath(413, 0), endsWith('413x.png'));
    expect(speciesName(493), '아르세우스');
  });
  test('Unknown sprites keep enclosed white pixels', () {
    final pixels = ByteData(5 * 5 * 4);
    for (int y = 0; y < 5; y++) {
      for (int x = 0; x < 5; x++) {
        final white =
            x == 0 || x == 4 || y == 0 || y == 4 || (x == 2 && y == 2);
        pixels.setUint32(4 * (5 * y + x), white ? 0xffffffff : 0x303030ff);
      }
    }
    final path = Sprite.mask(pixels, 5, 5);
    expect(path.contains(const ui.Offset(0.5, 0.5)), isFalse);
    expect(path.contains(const ui.Offset(2.5, 2.5)), isTrue);
  });
  test(
    'Charizard wing gaps are clear while eyes and claws stay opaque',
    () async {
      for (final (stem, gap, eye, claw) in [
        (
          '006',
          const ui.Offset(13.5, 12.5),
          const ui.Offset(8.5, 15.5),
          const ui.Offset(21.5, 25.5),
        ),
        (
          '006x',
          const ui.Offset(15.5, 7.5),
          const ui.Offset(10.5, 13.5),
          const ui.Offset(23.5, 23.5),
        ),
        (
          '006y',
          const ui.Offset(26.5, 16.5),
          const ui.Offset(8.5, 13.5),
          const ui.Offset(21.5, 23.5),
        ),
      ]) {
        final sprite = await Sprite.load('assets/partners/$stem.png');
        expect(sprite.silhouette.contains(gap), isFalse, reason: stem);
        expect(sprite.silhouette.contains(eye), isTrue, reason: stem);
        expect(sprite.silhouette.contains(claw), isTrue, reason: stem);
      }
    },
  );
  test('Enclosed gaps are clear without erasing nearby details', () async {
    for (final (stem, (x, y), (dx, dy)) in [
      ('092', (19, 12), (11, 10)), // Gas, eye
      ('105z', (20, 15), (12, 8)), // Arm and tail, skull
      ('110', (25, 16), (19, 10)), // Smoke, eye
      ('257x', (5, 14), (5, 17)), // Flame, claw
      ('384x', (11, 4), (21, 13)), // Streamer, body marking
      ('390', (12, 13), (8, 12)), // Tail flame, eye
      ('479', (19, 19), (22, 20)), // Arm gap, lightning
      ('479x1', (23, 13), (12, 11)), // Arm gap, eye
      ('479x2', (22, 15), (11, 10)), // Hose gap, eye
      ('479x3', (4, 10), (12, 11)), // Left arm gap, eye
      ('479x3', (22, 17), (7, 9)), // Right arm gap, eye
      ('479x5', (4, 22), (10, 12)), // Lower gap, eye
      ('479x5', (6, 23), (9, 16)), // Lower gap, tooth
    ]) {
      final sprite = await Sprite.load('assets/partners/$stem.png');
      final gap = ui.Offset(x + 0.5, y + 0.5);
      final detail = ui.Offset(dx + 0.5, dy + 0.5);
      expect(sprite.silhouette.contains(gap), isFalse, reason: stem);
      expect(sprite.silhouette.contains(detail), isTrue, reason: stem);
    }
  });
  test(
    'Dragonair keeps its white wing without filling the background',
    () async {
      final sprite = await Sprite.load('assets/partners/148.png');
      for (final image in [sprite.image, sprite.shinyImage]) {
        final data = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        int pixel(int x, int y) => data.getUint32(4 * (y * image.width + x));
        expect(pixel(17, 2), 0xffffffff); // Opening at the wing tip
        expect(pixel(18, 4), 0xffffffff);
        expect(pixel(15, 8), 0xffffffff);
        expect(pixel(16, 9), 0xffffffff); // Base
        expect(pixel(16, 2), 0);
        expect(pixel(15, 4), 0);
        expect(pixel(19, 9), 0);
      }
    },
  );
  test('Sizes and special encounter groups', () {
    expect([1, 2, 3, 4, 5, 6, 25, 26, 143].map(battleSize), [
      56,
      67,
      90,
      56,
      67,
      90,
      56,
      67,
      90,
    ]);
    expect(specials(0), [144, 145, 146, 150, 151]);
    expect(rankOf(149), 0);
    for (int r = 0; r < 4; r++) {
      expect(
        specials(r).where((i) => rankOf(i) == 1).length,
        greaterThanOrEqualTo(3),
      );
    }
    expect(evolutions[3], isNull);
    expect(evolutions[4]!.single.target, 5);
  });
  test('Legacy artwork left intact and selected form retained', () {
    final db = sqlite3.openInMemory();
    addTearDown(db.dispose);
    db.execute('CREATE TABLE images(species INTEGER,pose TEXT,bytes BLOB);');
    db.execute("INSERT INTO images VALUES (6,'back',X'00');");
    db.execute(
      'CREATE TABLE appearance(species INTEGER PRIMARY KEY, variant INTEGER NOT NULL);',
    );
    db.execute("INSERT INTO appearance VALUES (6,2)");
    final lib = Library(db);
    expect(lib.keys, isEmpty);
    expect(lib.variant(6), 2);
    lib.chooseVariant(6, 1);
    expect(db.select('SELECT variant FROM appearance').single['variant'], 1);
    expect(db.select('SELECT count(*) AS n FROM images').single['n'], 1);
  });
  testWidgets('Battle shows both fighters and their health bars', (
    tester,
  ) async {
    final lib = Library(sqlite3.openInMemory());
    addTearDown(lib.db.dispose);
    final game = Game(nowSeconds())
      ..start(0, 0)
      ..encounter();
    game.enemy = Member(6, false, 0, List.filled(6, 10));
    game.register(game.enemy!, owned: true);
    await tester.pumpWidget(PocketTime(lib, game));
    await tester.pumpAndSettle();
    final portraits = tester.widgetList<Portrait>(find.byType(Portrait));
    expect(portraits.map((p) => p.id), [6, 1]);
    expect(portraits.first.size, 76);
    expect(portraits.last.size, 60);
    expect(find.text(game.party.first.name), findsOneWidget);
    expect(find.text('HP'), findsNWidgets(2));
    await tester.tap(find.text('도감'));
    await tester.pumpAndSettle();
    expect(tester.widgetList<Portrait>(find.byType(Portrait)).first.size, 28);
    await tester.tap(find.text('리자몽'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('▶'));
    await tester.pumpAndSettle();
    expect(lib.variant(6), 1);
    await tester.tap(find.text('도감으로'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
