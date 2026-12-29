import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;
import 'package:pocket_time/ai_logs.dart';
import 'package:pocket_time/ai_usage.dart';
import 'package:pocket_time/game.dart';
import 'package:pocket_time/main.dart';
import 'package:pocket_time/storage.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

String stamp(int t) => DateTime.fromMillisecondsSinceEpoch(
  t * 1000,
  isUtc: true,
).toIso8601String();
String codex(int t, int input, {int cache = 0, int output = 0, int? total}) =>
    jsonEncode({
      'timestamp': stamp(t),
      'type': 'event_msg',
      'payload': {
        'type': 'token_count',
        'info': {
          'last_token_usage': {
            'input_tokens': input,
            'cached_input_tokens': cache,
            'output_tokens': output,
            'reasoning_output_tokens': 44,
          },
          if (total != null)
            'total_token_usage': {
              'input_tokens': total,
              'cached_input_tokens': 0,
              'output_tokens': 0,
            },
        },
      },
    });
String claude(int t, String id, int n) => jsonEncode({
  'timestamp': stamp(t),
  'type': 'assistant',
  'requestId': 'req-$id',
  'message': {
    'id': id,
    'content': [
      {'type': 'text', 'text': 'PRIVATE CONTENT'},
    ],
    'usage': {
      'input_tokens': 10,
      'output_tokens': n - 10,
      'cache_creation_input_tokens': 500,
      'cache_read_input_tokens': 700,
    },
  },
});
Directory logs() {
  final dir = Directory.systemTemp.createTempSync('pt_ai_test');
  addTearDown(() => dir.deleteSync(recursive: true));
  return dir;
}

void write(Directory dir, String relative, List<String> lines) {
  final file = File(path.joinAll([dir.path, ...relative.split('/')]));
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(lines.join('\n'));
}

Library memory() {
  final lib = Library(sqlite3.openInMemory());
  addTearDown(lib.db.dispose);
  return lib;
}

void main() {
  test('Open logs can grow with a stale modification time', () async {
    final dir = logs();
    final folders = {AiTool.codex: dir.path};
    final live = AiMonitor(folders);
    const start = 1700000000;
    final stale = DateTime.fromMillisecondsSinceEpoch((start - 60) * 1000);
    final file = File(path.join(dir.path, 'rollout-open.jsonl'));
    write(dir, 'rollout-open.jsonl', [
      codex(start - 1, 8000, total: 8000),
      codex(start + 3, 500, total: 8500),
      '',
    ]);
    file.setLastModifiedSync(stale);
    await live.poll([(from: start, to: start + 10, tools: 1)]);
    expect(live.current!.toJson(), [500, 0, 0]);

    file.writeAsStringSync(
      '${codex(start + 15, 250, total: 8750)}\n',
      mode: FileMode.append,
    );
    file.setLastModifiedSync(stale);
    final spans = [(from: start, to: start + 20, tools: 1)];
    await live.poll(spans);
    expect(live.current!.toJson(), [750, 0, 0]);
    expect((await readAiUsage(folders, spans)).toJson(), [750, 0, 0]);
  });

  test(
    'Codex with stale mtime pays the 25-minute bonus exactly once',
    () async {
      const t = 1700000000;
      final dir = logs();
      final folders = {AiTool.codex: dir.path};
      final file = File(path.join(dir.path, 'rollout-test.jsonl'));
      final old = DateTime.parse(stamp(t - 60));
      file.writeAsStringSync('${codex(t - 90, 12345, total: 12345)}\n');
      file.setLastModifiedSync(old);

      final g = Game(t)
        ..start(0, 0)
        ..aiTools = 1
        ..startExploration();
      final monitor = AiMonitor(folders);
      await monitor.prepare(t);
      g.tick(t + 10);
      await monitor.poll(g.rewards.aiWindows);
      expect(monitor.current!.total, 0);
      file.writeAsStringSync(
        '${codex(t + 14, 90989, total: 103334)}\n',
        mode: FileMode.append,
      );
      file.setLastModifiedSync(old);
      for (final delta in [20, 30]) {
        g.tick(t + delta);
        await monitor.poll(g.rewards.aiWindows);
        expect(monitor.current!.toJson(), [90989, 0, 0]);
      }

      g.tick(t + 1500);
      final usage = await readAiUsage(folders, g.rewards.aiWindows);
      expect(usage.codex, 90989);
      expect(g.settleAi(usage), isTrue);
      expect(g.settleAi(usage), isFalse);
      expect(g.rewards.partnerXp, 6075);
    },
  );

  test(
    'First poll keeps the start second and late appends in both tools',
    () async {
      final c = logs(), a = logs();
      final folders = {AiTool.codex: c.path, AiTool.claude: a.path};
      final old = DateTime.parse(stamp(60));
      final session = File(path.join(c.path, 'rollout-live.jsonl'));
      final project = File(path.join(a.path, 'session.jsonl'));
      final monitor = AiMonitor(folders);
      // These rows arrived before the background preparation got CPU time.
      write(c, 'rollout-live.jsonl', [
        codex(99, 1000, total: 1000),
        codex(100, 10, total: 1010),
        '',
      ]);
      write(a, 'session.jsonl', [
        claude(99, 'old', 50),
        claude(101, 'old', 50),
        '',
      ]);
      session.setLastModifiedSync(old);
      project.setLastModifiedSync(old);
      await monitor.prepare(100);
      expect(monitor.current, isNull);
      session.writeAsStringSync(
        '${codex(105, 20, total: 1030)}\n',
        mode: FileMode.append,
      );
      session.setLastModifiedSync(old);
      final partial = claude(105, 'new', 100);
      project.writeAsStringSync(
        partial.substring(0, 30),
        mode: FileMode.append,
      );
      project.setLastModifiedSync(old);
      write(c, 'rollout-new.jsonl', [codex(106, 300), '']);
      await monitor.poll([(from: 100, to: 110, tools: 3)]);
      expect(monitor.current!.toJson(), [330, 0, 0]);
      project.writeAsStringSync(
        '${partial.substring(30)}\n$partial\n',
        mode: FileMode.append,
      );
      project.setLastModifiedSync(old);
      final spans = [(from: 100, to: 120, tools: 3)];
      await monitor.poll(spans);
      expect(monitor.current!.toJson(), [330, 100, 0]);
      expect((await readAiUsage(folders, spans)).toJson(), [330, 100, 0]);
    },
  );

  test(
    'Same-size replacement with an unchanged mtime invalidates the cursor',
    () async {
      final root = logs();
      final file = File(path.join(root.path, 'rollout-same.jsonl'));
      final folders = {AiTool.codex: root.path};
      final monitor = AiMonitor(folders);
      for (final amount in [100, 200]) {
        file.writeAsStringSync('${codex(101, amount)}\n');
        file.setLastModifiedSync(DateTime.parse(stamp(80)));
        await monitor.poll([(from: 100, to: 100 + amount ~/ 10, tools: 1)]);
        expect(monitor.current!.toJson(), [amount, 0, 0]);
      }
      file.writeAsStringSync('${codex(102, 300)}\n${codex(104, 400)}\n');
      file.setLastModifiedSync(DateTime.parse(stamp(80)));
      await monitor.poll([(from: 100, to: 130, tools: 1)]);
      expect(monitor.current!.toJson(), [700, 0, 0]);
    },
  );

  test(
    'Restart without preview uses saved windows through the last active second',
    () async {
      final root = logs();
      final folders = {
        AiTool.codex: root.path,
        AiTool.claude: path.join(root.path, 'missing'),
      };
      final g = Game(100)
        ..start(0, 0)
        ..aiTools = 3
        ..adjustFocus(-20)
        ..startExploration()
        ..tick(115);
      write(root, 'rollout-live.jsonl', [codex(99, 400), codex(105, 100), '']);
      final monitor = AiMonitor(folders);
      await monitor.poll(g.rewards.aiWindows);
      expect(monitor.current!.toJson(), [100, 0, 2]);
      g
        ..pauseExploration()
        ..tick(145);
      final loaded = Game.read(g.encode())
        ..aiTools = 3
        ..startExploration()
        ..tick(430);
      final file = File(path.join(root.path, 'rollout-live.jsonl'));
      file.writeAsStringSync(
        [
          codex(115, 800),
          codex(144, 900),
          codex(145, 200),
          codex(429, 700),
          codex(430, 500),
        ].join('\n'),
        mode: FileMode.append,
      );
      file.setLastModifiedSync(DateTime.parse(stamp(60)));
      final finished = Game.read(loaded.encode());
      expect(finished.rewards.aiWindows, [
        (from: 100, to: 115, tools: 3),
        (from: 145, to: 430, tools: 3),
      ]);
      final usage = await readAiUsage(folders, finished.rewards.aiWindows);
      expect(usage.toJson(), [1000, 0, 2]);
      expect(finished.settleAi(usage), isTrue);
      expect(finished.rewards.partnerXp, 972);
      expect(Game.read(finished.encode()).settleAi(usage), isFalse);
    },
  );

  test(
    'A late pre-start row cannot hide usage in the preceding block',
    () async {
      final root = logs();
      write(root, 'rollout-delayed.jsonl', [
        'x' * 150000,
        codex(90, 100, total: 100),
        codex(105, 200, total: 300),
        'x\n' * 35000,
        codex(95, 50, total: 350),
        '',
      ]);
      final usage = await readAiUsage(
        {AiTool.codex: root.path},
        [(from: 100, to: 110, tools: 1)],
      );
      expect(usage.toJson(), [200, 0, 0]);
    },
  );

  test(
    'Mixed archives recover the preceding total without reading all history',
    () async {
      final root = logs();
      final folders = {AiTool.codex: root.path};
      final filler = '${'x' * 1023}\n' * 1024;
      for (var n = 0; n < 4; n++) {
        write(root, 'rollout-old-$n.jsonl', [
          filler,
          codex(51, 100, total: 100),
          '',
        ]);
      }
      final file = File(path.join(root.path, 'rollout-active.jsonl'));
      final base = codex(90, 100, total: 100);
      // An older total can precede several entire blocks without a usage row.
      final current = codex(105, 999, total: 125);
      file.writeAsStringSync('$filler$base\n${' ' * 150000}\n$current\n');
      file.setLastModifiedSync(DateTime.parse(stamp(50)));
      final reads = <int>[];
      final monitor = AiMonitor(folders, onBytesRead: reads.add);
      await monitor.poll([(from: 100, to: 110, tools: 1)]);
      expect(monitor.current!.toJson(), [25, 0, 0]);
      file.writeAsStringSync(
        '${codex(111, 50, total: 175)}\n',
        mode: FileMode.append,
      );
      file.setLastModifiedSync(DateTime.parse(stamp(50)));
      final spans = [(from: 100, to: 120, tools: 1)];
      await monitor.poll(spans);
      expect(monitor.current!.toJson(), [75, 0, 0]);
      final settled = await readAiUsage(folders, spans, onBytesRead: reads.add);
      expect(settled.toJson(), [75, 0, 0]);
      expect(reads, hasLength(3));
      expect(reads[0], lessThan(2 * 1024 * 1024));
      expect(reads[1], lessThan(16 * 1024));
      expect(reads[2], lessThan(2 * 1024 * 1024));
    },
  );

  test('Preview retries failed tools and delayed events without duplicating requests', () async {
    final c = logs(), a = logs();
    final folders = {AiTool.codex: c.path, AiTool.claude: a.path};
    final live = AiMonitor(folders);
    List<AiWindow> active(int to) => [(from: 100, to: to, tools: 3)];
    write(a, 'p/a.jsonl', [
      claude(110, 'current', 500),
      claude(102, 'delayed', 1500),
      '',
    ]);
    await live.poll(active(110));
    expect(live.current!.toJson(), [0, 1500, AiTool.codex.bit]);
    write(c, 'rollout-late.jsonl', [codex(115, 600)]);
    await live.poll(active(120));
    expect(live.current!.toJson(), [600, 2000, 0]);
    expect(
      live.current!.toJson(),
      (await readAiUsage(folders, active(120))).toJson(),
    );
  });

  test('Preview reads additions every ten seconds, handles late lines and rotation', () async {
    final c = logs(), a = logs();
    final folders = {AiTool.codex: c.path, AiTool.claude: a.path};
    final live = AiMonitor(folders);
    List<AiWindow> active(int to) => [(from: 100, to: to, tools: 3)];
    write(c, 'rollout-a.jsonl', [
      codex(98, 5000, total: 5000),
      codex(105, 2250, cache: 250, total: 7000),
      codex(110, 200, total: 7200),
      '',
    ]);
    write(a, 'p/a.jsonl', [claude(101, 'one', 1000)]);
    expect(live.poll(active(109)), isNull);
    final first = live.poll(active(110));
    expect(first, isNotNull);
    expect(live.poll(active(120)), isNull);
    await first;
    expect(live.current!.toJson(), [2000, 1000, 0]);
    expect(live.poll(active(119)), isNull);

    final file = File(path.join(c.path, 'rollout-a.jsonl'));
    final partial = codex(117, 500, total: 7700);
    file.writeAsStringSync(partial.substring(0, 50), mode: FileMode.append);
    File(path.join(a.path, 'p', 'a.jsonl')).writeAsStringSync(
      '\n${claude(114, 'one', 1500)}\n',
      mode: FileMode.append,
    );
    await live.poll(active(120));
    expect(live.current!.toJson(), [2200, 1500, 0]);
    file.writeAsStringSync(
      '${partial.substring(50)}\n${codex(119, 500, total: 7700)}\n',
      mode: FileMode.append,
    );
    write(a, 'p/b.jsonl', [claude(115, 'one', 1500), claude(118, 'two', 300)]);
    await live.poll(active(130));
    expect(live.current!.toJson(), [2700, 1800, 0]);
    await live.poll(active(140));
    expect(
      live.current!.toJson(),
      (await readAiUsage(folders, active(140))).toJson(),
    );
    write(c, 'rollout-a.jsonl', [codex(141, 123)]);
    await live.poll(active(150));
    expect(live.current!.toJson(), [123, 1800, 0]);
  });

  test(
    'Preview excludes pause and reports the same totals as final settlement',
    () async {
      final c = logs(), a = logs();
      final folders = {AiTool.codex: c.path, AiTool.claude: a.path};
      final g = Game(0)
        ..start(0, 0)
        ..aiTools = 3
        ..startExploration()
        ..tick(20);
      write(c, 'rollout-new.jsonl', [
        codex(5, 5000),
        codex(20, 100000),
        codex(98, 2500),
      ]);
      write(a, 'p/a.jsonl', [
        claude(22, 'paused', 3500),
        claude(99, 'resumed', 2500),
      ]);
      final live = AiMonitor(folders);
      await live.poll(g.rewards.aiWindows);
      expect(live.current!.total, 5000);
      g
        ..pauseExploration()
        ..tick(90)
        ..startExploration()
        ..tick(100);
      final resumed = AiMonitor(folders);
      await resumed.poll(g.rewards.aiWindows);
      expect(resumed.current!.total, 10000);
      expect(resumed.current!.previewLabel(25), '+40%');
      expect(g.rewards.aiUsage, isNull);
      expect(g.rewards.partnerXp, 81);
      expect(g.encode(), isNot(contains('aiPercent')));
      g.tick(1570);
      expect(
        g.settleAi(await readAiUsage(folders, g.rewards.aiWindows)),
        isTrue,
      );
      expect(g.rewards.partnerXp, 5670);
      expect(g.settleAi(resumed.current!), isFalse);
    },
  );

  test('Preview never labels a rounded percentage as a reached milestone', () {
    expect(const AiUsage(codex: 7500).previewLabel(25), '+30%');
    expect(const AiUsage(codex: 9999).previewLabel(25), '+39.9%');
    expect(const AiUsage(claude: 29999).previewLabel(25), '+49.9%');
    expect(const AiUsage(claude: 30000).previewLabel(25), 'MAX +50%');
    expect(const AiUsage(codex: 145000).previewLabel(120), 'MAX +50%');
  });

  test('Cumulative Codex input baselines exclude an old session and tolerate oversized rows', () async {
    final dir = logs();
    String snapshot(int at, int input, int cached, int output) => jsonEncode({
      'timestamp': stamp(at),
      'type': 'event_msg',
      'payload': {
        'type': 'token_count',
        'info': {
          'total_token_usage': {
            'input_tokens': input,
            'cached_input_tokens': cached,
            'output_tokens': output,
          },
        },
      },
    });
    write(dir, 'rollout-existing.jsonl', [
      snapshot(10, 100000, 90000, 3000),
      'x' * (2 * 1024 * 1024 + 1),
      snapshot(11, 110000, 99300, 3300),
      snapshot(12, 110000, 99300, 3300),
      snapshot(13, 110000, 99300, 3600),
      snapshot(14, 110000, 99300, 4900),
    ]);
    final usage = await readAiUsage(
      {AiTool.codex: dir.path},
      [(from: 10, to: 14, tools: 1)],
    );
    expect(usage.codex, 1300);
  });

  test('A changed log directory cannot inherit pre-disconnect windows', () {
    final g = Game(10)
      ..start(0, 0)
      ..aiTools = 3
      ..startExploration()
      ..tick(20)
      ..pauseExploration();
    g.rewards.disconnectAi(AiTool.codex);
    expect(g.rewards.aiWindows, [(from: 10, to: 20, tools: 2)]);
    g.rewards.disconnectAi(AiTool.claude);
    expect(g.rewards.aiWindows, isEmpty);
    g
      ..aiTools = 1
      ..startExploration()
      ..tick(1510);
    expect(g.rewards.aiWindows, [(from: 20, to: 1510, tools: 1)]);
    g.settleAi(const AiUsage(codex: 10000));
    expect(g.rewards.partnerXp, 4050 + 1609);
  });

  test('The party shares the boost by individual XP, including swaps but excluding battles', () {
    final g = Game(0)
      ..start(1, 2)
      ..aiTools = 3;
    final partner = g.party.first;
    final second = Member(190, false, 0, List.filled(6, 15));
    g.party.add(second);
    g.register(second, owned: true);
    g
      ..startExploration()
      ..tick(600)
      ..pauseExploration();
    partner.earn(360);
    g
      ..partner(1)
      ..startExploration()
      ..tick(1500);
    g.settleAi(const AiUsage(claude: 5000));
    expect(g.rewards.growth[partner.serial]!.xp, 3888);
    expect(g.rewards.growth[second.serial]!.xp, 4212);
  });

  test(
    'Explicit roots resolve independently from home and config overrides',
    () {
      final root = logs().path;
      expect(
        defaultAiDirectory(AiTool.codex, {'USERPROFILE': root}),
        path.join(root, '.codex', 'sessions'),
      );
      expect(
        defaultAiDirectory(AiTool.claude, {'HOME': root}),
        path.join(root, '.claude', 'projects'),
      );
      expect(
        defaultAiDirectory(AiTool.codex, {'CODEX_HOME': root}),
        path.join(root, 'sessions'),
      );
      expect(
        defaultAiDirectory(AiTool.claude, {'CLAUDE_CONFIG_DIR': root}),
        path.join(root, 'projects'),
      );
      expect(defaultAiDirectory(AiTool.claude, {}), isNull);
    },
  );

  test('Opt-in, timestamp windows, cache, Codex counter refresh, Claude duplicates and malformed tails', () async {
    final c = logs(), a = logs();
    write(c, '2026/12/26/rollout-one.jsonl', [
      codex(99, 99, total: 10000),
      codex(100, 99, total: 10000),
      codex(101, 120, cache: 90, output: 10, total: 10040),
      codex(103, 120, cache: 90, output: 10, total: 10040),
      codex(150, 900, total: 10940),
      codex(199, 800, total: 11740),
      codex(200, 90, cache: 30, total: 11800),
      codex(220, 200),
      codex(210, -9),
      codex(211, 2, cache: 5),
      '{incomplete',
    ]);
    write(c, 'history.jsonl', [codex(202, 999)]);
    write(a, 'work/session.jsonl', [
      claude(98, 'old', 111),
      claude(102, 'old', 111),
      claude(102, 'one', 15),
      claude(102, 'one', 15),
      claude(103, 'one', 25),
      claude(175, 'paused', 200),
      claude(209, 'two', 50),
      jsonEncode({
        'type': 'user',
        'timestamp': stamp(103),
        'content': jsonDecode(claude(103, 'fake', 999)),
      }),
      '{"type":"assistant","message":{"usage":null}}',
      '{},',
      '',
    ]);
    write(a, 'work/session/subagents/agent-1.jsonl', [
      claude(109, 'sub', 55),
      claude(103, 'one', 25),
    ]);
    final usage = await readAiUsage(
      {AiTool.codex: c.path, AiTool.claude: a.path},
      [(from: 100, to: 150, tools: 3), (from: 200, to: 220, tools: 1)],
    );
    expect((usage.codex, usage.claude, usage.unavailable), (100, 80, 0));
    expect((await readAiUsage({}, [(from: 100, to: 220, tools: 3)])).total, 0);
    expect((await readAiUsage({AiTool.codex: c.path}, [])).total, 0);
  });

  test('Missing directory leaves the other source available without exposing content', () async {
    final a = logs();
    write(a, 'work/session.jsonl', [claude(100, 'only', 2500)]);
    final usage = await readAiUsage(
      {AiTool.codex: path.join(a.path, 'absent'), AiTool.claude: a.path},
      [(from: 100, to: 200, tools: 3)],
    );
    expect(usage.unavailable, AiTool.codex.bit);
    expect(usage.total, 2500);
    expect(jsonEncode(usage), '[0,2500,1]');
  });

  test(
    'Both bonus thresholds scale with the timer and XP rounds down once',
    () {
      for (final minutes in [5, 25, 120]) {
        for (final (perMinute, rate) in [
          (0, 0),
          (200, 20),
          (400, 40),
          (800, 45),
          (1200, 50),
          (1500, 50),
        ]) {
          final usage = AiUsage(codex: perMinute * minutes);
          expect(usage.percent(minutes), rate);
          expect(
            usage.bonus(162 * minutes, minutes),
            162 * minutes * rate ~/ 100,
          );
        }
      }
      expect(const AiUsage(codex: 9999).bonus(4050, 25), 1619);
      expect(const AiUsage(codex: 29999).bonus(4050, 25), 2024);
    },
  );

  test('25 minute bonus applies only once and only to XP, survives restart and backup', () async {
    for (final (n, extra, other) in [
      (0, 0, 0),
      (2500, 405, 270),
      (5000, 810, 540),
      (10000, 1620, 1080),
      (20000, 1822, 1215),
      (30000, 2025, 1350),
      (10000000, 2025, 1350),
    ]) {
      final g = Game(0)
        ..start(1, 2)
        ..aiTools = 3;
      final friend = Member(190, false, 0, List.filled(6, 15));
      g.party.add(friend);
      g.register(friend, owned: true);
      final start = g.party.first.xp;
      g.startExploration();
      for (var i = 1; i <= 1500; i++) {
        g.tick(i);
      }
      expect(g.rewards.aiWindows, [(from: 0, to: 1500, tools: 3)]);
      final pending = Game.read(g.encode());
      pending.acknowledgeExploration();
      expect(pending.hasResult, isTrue);
      final bond = pending.party.first.bond;
      expect(
        pending.settleAi(AiUsage(codex: n ~/ 2, claude: n - n ~/ 2)),
        isTrue,
      );
      expect(pending.party.first.bond, bond);
      expect(pending.party.first.xp - start, 4050 + extra);
      expect(pending.party.last.xp, 2700 + other);
      expect(pending.rewards.partnerXp, 4050 + extra);
      expect(
        (pending.points, pending.tickets, pending.totalMinutes),
        (125, 1, 25),
      );
      final loaded = Game.read(pending.encode());
      expect(loaded.settleAi(AiUsage(codex: n)), isFalse);
      expect(loaded.rewards.growth[loaded.party.first.serial]!.aiXp, extra);
      final lib = memory();
      final backup = await GameBackup.decode(lib.backupBytes(loaded));
      final restored = lib.restore(backup, loaded, 3000);
      expect(restored.rewards.aiUsage!.total, n);
      expect(restored.rewards.aiPercent, AiUsage(codex: n).percent(25));
      expect(restored.settleAi(AiUsage(codex: n)), isFalse);
      restored.acknowledgeExploration();
      expect(restored.hasResult, isFalse);
    }
  });

  test(
    'Previously settled results keep credited XP without a new percentage',
    () {
      final g = Game(0)
        ..start(0, 0)
        ..aiTools = 1
        ..startExploration()
        ..tick(1500)
        ..settleAi(const AiUsage(codex: 2500));
      final old = jsonDecode(g.encode()) as Map<String, dynamic>;
      final rewards = old['explorationRewards'];
      rewards.remove('aiPercent');
      // The original 20% ceiling paid 10% for 5,000 tokens.
      rewards['aiUsage'] = [5000, 0, 0];
      final loaded = Game.read(jsonEncode(old));
      expect(loaded.rewards.aiPercent, isNull);
      expect(loaded.settleAi(const AiUsage(codex: 5000)), isFalse);
      expect(loaded.rewards.partnerXp, 4455);
    },
  );

  test(
    'Pauses, reset, tools enabled mid-session, time cap and disabled saves',
    () async {
      final g = Game(0)
        ..start(0, 0)
        ..adjustFocus(-20)
        ..startExploration()
        ..tick(50);
      expect(g.encode(), isNot(contains('aiWindows')));
      g
        ..pauseExploration()
        ..tick(450)
        ..aiTools = 1
        ..startExploration()
        ..tick(550)
        ..pauseExploration()
        ..tick(680);
      final resumed = Game.read(g.encode())
        ..aiTools = 3
        ..startExploration()
        ..tick(990);
      expect(resumed.rewards.aiWindows, [
        (from: 450, to: 550, tools: 1),
        (from: 680, to: 830, tools: 3),
      ]);
      resumed.settleAi(const AiUsage(claude: 2000));
      expect(resumed.rewards.partnerXp, 810 + 270);
      g.resetExploration();
      expect(g.rewards.aiWindows, isEmpty);
      expect(g.rewards.aiUsage, isNull);
      expect(const AiUsage(codex: 10000).bonus(9000, 50), 1800);
    },
  );

  test('Bonus levels feed the existing event queue, with a real level cap', () {
    final g = Game(0)..aiTools = 1;
    for (final lv in [10, 99]) {
      final m = Member(
        159,
        false,
        Member.levelCost * lv - 4600,
        List.filled(6, 15),
      );
      g.party.add(m);
      g.register(m, owned: true);
    }
    g
      ..startExploration()
      ..tick(1500)
      ..settleAi(const AiUsage(codex: 10000));
    expect(g.party.first.permanentLevel, 11);
    g.acknowledgeExploration();
    expect(g.progressEvent, isA<LevelReport>());
    final h = Game(0)..aiTools = 1;
    final max = Member(
      159,
      false,
      Member.levelCost * 99 - 4061,
      List.filled(6, 15),
    );
    h.party.add(max);
    h.register(max, owned: true);
    h
      ..startExploration()
      ..tick(1500)
      ..settleAi(const AiUsage(codex: 10000));
    expect(h.rewards.growth[max.serial]!.aiXp, 11);
    expect(max.permanentLevel, 100);
  });

  test('Device consent is off by default, independent, and never restored from a backup', () async {
    final lib = memory(), folder = logs();
    expect(lib.aiFolders, isEmpty);
    lib.setAiFolder(AiTool.codex, folder.path);
    expect(lib.aiFolders, {AiTool.codex: folder.path});
    final g = Game(0)
      ..start(0, 0)
      ..aiTools = 1
      ..startExploration()
      ..tick(60)
      ..pauseExploration();
    final bytes = lib.backupBytes(g);
    expect(utf8.decode(bytes), isNot(contains(path.basename(folder.path))));
    lib.setAiFolder(AiTool.codex, null);
    final restored = lib.restore(await GameBackup.decode(bytes), g, 1500);
    expect(lib.aiFolders, isEmpty);
    expect(restored.aiTools, 0);
    expect(restored.rewards.aiWindows, isEmpty);
    expect(restored.focus, g.focus);
  });

  testWidgets(
    'Opt-in page fits the console and both sources start disconnected',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(430, 670);
      final lib = memory();
      final game = Game(nowSeconds())
        ..start(1, 2)
        ..adjustFocus(95);
      await tester.pumpWidget(PocketTime(lib, game));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('설정 열기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('AI 경험치'));
      await tester.pumpAndSettle();
      expect(find.text('연결'), findsNWidgets(2));
      expect(find.text('Claude Code'), findsOneWidget);
      expect(find.text('Codex'), findsOneWidget);
      expect(find.text('최대 +50%'), findsOneWidget);
      expect(
        find.textContaining('48,000토큰 +40% · 144,000토큰 +50%'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Pending receipt receives a single bonus from both tools and shows the breakdown',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(328, 392);
      final lib = memory();
      final g = Game(0)
        ..start(1, 2)
        ..aiTools = 3
        ..startExploration()
        ..tick(1500);
      await tester.runAsync(() async {
        final a = logs(), b = logs();
        write(a, 'rollout-test.jsonl', [codex(30, 3100, cache: 100)]);
        write(b, 'p/one.jsonl', [claude(180, 'm', 2000)]);
        lib.setAiFolder(AiTool.codex, a.path);
        lib.setAiFolder(AiTool.claude, b.path);
      });
      await tester.pumpWidget(PocketTime(lib, g));
      for (int i = 0; i < 100 && g.rewards.aiUsage == null; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(g.rewards.aiUsage?.total, 5000);
      expect(find.textContaining('810 EXP'), findsOneWidget);
      expect(find.textContaining('5,000토큰 · +20%'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.textContaining('파티 성장'));
      await tester.pumpAndSettle();
      expect(find.textContaining('3,000'), findsOneWidget);
      expect(find.textContaining('2,000'), findsOneWidget);
      expect(Game.read(lib.saved!).rewards.partnerXp, 4860);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
