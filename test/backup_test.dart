import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_time/game.dart';
import 'package:pocket_time/main.dart';
import 'package:pocket_time/storage.dart';
import 'package:sqlite3/sqlite3.dart';

import 'library_test.dart' show swatch;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Library lib;
  late Game game;

  setUp(() {
    lib = Library(sqlite3.openInMemory());
    game = Game(1000, random: Random(8))
      ..start(1, 2)
      ..points = 125;
  });
  tearDown(() => lib.db.dispose());

  test('File export validates PNGs, round trips a gym battle and supports undo after restart', () async {
    final dir = await Directory.systemTemp.createTemp('pt_export');
    addTearDown(() => dir.delete(recursive: true));
    final art = await swatch(0xff81aecc);
    final path = File('${dir.path}/158.png')..writeAsBytesSync(art);
    await lib.importFiles(Stream.value(path));
    await lib.importBadges(Stream.value(path), single: gyms[8]);
    lib.chooseVariant(6, 1);
    expect(game.enterGym(gyms[8], [0]), isTrue);
    final file = await lib.exportBackup(dir, game);
    expect(file.path, endsWith('.ptbackup'));
    final backup = await GameBackup.open(file);
    expect(backup.preview.encode(), game.encode());
    final db = '${dir.path}/other.db';
    final other = Library(sqlite3.open(db))
      ..shellName = 'honey'
      ..desktopSettings = '{"visible":false}';
    final current = Game(1200)
      ..start(0, 0)
      ..tickets = 10;
    final replacement = await swatch(0xffffaa22);
    await path.writeAsBytes(replacement);
    await other.importFiles(Stream.value(path));
    await other.importBadges(Stream.value(path), single: gyms[8]);
    expect(other.image(158, Pose.front)!.$2, replacement);
    expect(other.badgeImage(gyms[8]), replacement);
    final restored = other.restore(backup, current, 40000);
    expect(restored.last, 40000);
    expect(restored.points, 125);
    expect(restored.match!.leader, gyms[8]);
    expect(restored.encode(), other.saved);
    expect(other.image(158, Pose.front)!.$2, art);
    expect(other.badgeImage(gyms[8]), art);
    expect(other.variant(6), 1);
    expect(other.shellName, 'honey');
    expect(other.desktopSettings, '{"visible":false}');
    other.db.dispose();
    final reopened = Library(sqlite3.open(db));
    addTearDown(reopened.db.dispose);
    final previous = await reopened.previousBackup();
    expect(previous.preview.encode(), current.encode());
    final undo = reopened.restore(previous, restored, 40001);
    expect(undo.party.single.id, 1);
    expect(undo.tickets, 10);
    expect(reopened.badgeImage(gyms[8]), replacement);
    expect(reopened.image(158, Pose.front)!.$2, replacement);
    expect(reopened.variant(6), 0);
    expect(
      (await reopened.previousBackup()).preview.encode(),
      restored.encode(),
    );
    reopened.resetSave(Game(50000));
    expect(reopened.hasRestorePoint, isFalse);
    expect(reopened.image(158, Pose.front)!.$2, replacement);
  });

  test('Restore preserves running and paused timers without crediting archive time', () async {
    game.startExploration();
    game.tick(1600);
    final active = await GameBackup.decode(lib.backupBytes(game));
    game.pauseExploration();
    final paused = await GameBackup.decode(lib.backupBytes(game));
    final idle = lib.restore(paused, game, 20000)..tick(40000);
    expect(idle.exploration, ExplorationState.paused);
    expect((idle.focus, idle.ticketTime, idle.points), (900, 600, 145));
    final running = lib.restore(active, idle, 50000);
    expect(running.exploring, isTrue);
    expect(
      (running.focus, running.ticketTime, running.points),
      (900, 600, 145),
    );
    running.tick(60000);
    expect((running.sessions, running.tickets, running.points), (1, 1, 250));
  });

  test('Legacy balances up to twenty survive backup and restore', () async {
    for (final n in [10, 11, 20]) {
      game.tickets = n;
      final backup = await GameBackup.decode(lib.backupBytes(game));
      final restored = lib.restore(backup, game, 2000)
        ..startExploration()
        ..tick(3500);
      expect((restored.tickets, restored.rewards.tickets), (n, 0));
    }
  });

  test('Every gym roster and pending battle can be backed up', () async {
    for (final gym in gyms) {
      game = Game(100, random: Random(gym.id))
        ..start(gym.region, 0)
        ..badges[gym.region] = gym.stage;
      expect(game.enterGym(gym, [0]), isTrue);
      final snapshot = await GameBackup.decode(lib.backupBytes(game));
      expect(snapshot.preview.encode(), game.encode(), reason: gym.name);
    }
  });

  test('Corrupt files, unsupported versions, invalid party and broken art are rejected before writing', () async {
    final before = game.encode();
    lib.save(before);
    final original = lib.backupBytes(game);
    final damaged = Uint8List.fromList(original);
    damaged.last ^= 1;
    for (final bad in [damaged, Uint8List(0), original.sublist(0, 80)]) {
      await expectLater(GameBackup.decode(bad), throwsFormatException);
    }
    for (final patch in <Map<String, dynamic>>[
      {
        'game': jsonEncode({...jsonDecode(before) as Map, 'version': 999}),
      },
      {
        'game': jsonEncode({...jsonDecode(before) as Map, 'region': -1}),
      },
      {
        'game': jsonEncode({...jsonDecode(before) as Map, 'active': 4}),
      },
      {
        'game': jsonEncode({...jsonDecode(before) as Map, 'tickets': 21}),
      },
      {
        'images': [
          [1, 'front', 'YQ=='],
        ],
      },
      {
        'badges': [
          [32, 'invalid'],
        ],
      },
      {
        'forms': [
          [158, 99],
        ],
      },
    ]) {
      final body = utf8.encode(
        jsonEncode({
          ...jsonDecode(utf8.decode(original.sublist(original.indexOf(10) + 1)))
              as Map,
          ...patch,
        }),
      );
      final packed = Uint8List.fromList([
        ...ascii.encode('PocketTime/1 ${sha256.convert(body)}\n'),
        ...body,
      ]);
      await expectLater(GameBackup.decode(packed), throwsFormatException);
    }
    expect(lib.saved, before);
    expect(lib.hasRestorePoint, isFalse);
  });

  test(
    'Failure during last SQL write rolls back game, art, caches and undo',
    () async {
      final backup = await GameBackup.decode(lib.backupBytes(game));
      final current = Game(2000)..start(3, 1);
      lib.save(current.encode());
      lib.chooseVariant(6, 1);
      lib.db.execute(
        "CREATE TRIGGER reject_restore BEFORE INSERT ON saves BEGIN SELECT RAISE(ABORT,'full'); END;",
      );
      expect(
        () => lib.restore(backup, current, 3000),
        throwsA(isA<SqliteException>()),
      );
      expect(lib.saved, current.encode());
      expect(lib.variant(6), 1);
      expect(
        lib.db.select('SELECT variant FROM appearance').single['variant'],
        1,
      );
      expect(lib.hasRestorePoint, isFalse);
    },
  );

  testWidgets(
    'Undo preview can be cancelled and applied without stale UI or autosave',
    (tester) async {
      final backup = await GameBackup.decode(lib.backupBytes(game));
      final current = Game(nowSeconds())
        ..start(0, 0)
        ..points = 400;
      final restored = lib.restore(backup, current, nowSeconds());
      await tester.pumpWidget(PocketTime(lib, restored));
      Future<void> tap(String text) async {
        await tester.tap(find.text(text).first);
        await tester.pumpAndSettle();
      }

      await tester.tap(find.byTooltip('설정 열기'));
      await tester.pumpAndSettle();
      await tap('백업 · 복원');
      await tap('복원 직전으로');
      expect(find.text('복원할 기록 확인'), findsOneWidget);
      await tap('취소');
      expect(Game.read(lib.saved!).points, 125);
      await tap('복원 직전으로');
      await tap('이 기록으로 복원');
      expect(Game.read(lib.saved!).points, 400);
      expect(find.text('탐험 시작'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
