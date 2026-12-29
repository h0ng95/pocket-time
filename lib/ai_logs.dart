import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:path/path.dart' as path;

import 'ai_usage.dart';

String? defaultAiDirectory(AiTool tool, Map<String, String> env) {
  final configured = env[tool.variable];
  final home = env['USERPROFILE'] ?? env['HOME'];
  final root = configured != null && configured.isNotEmpty
      ? configured
      : home == null
      ? null
      : path.join(home, tool.home);
  return root == null || !path.isAbsolute(root)
      ? null
      : path.join(root, tool.folder);
}

/// Settlement always starts with a fresh scan, independent of any preview.
Future<AiUsage> readAiUsage(
  Map<AiTool, String> folders,
  List<AiWindow> spans,
) => _scan(folders, spans, null);

/// One instance per uninterrupted run. Never persist file positions, request
/// IDs or provisional counts, and never send game state to the worker.
class AiMonitor {
  AiMonitor(Map<AiTool, String> folders) : _folders = Map.of(folders);

  static const interval = 10;
  final Map<AiTool, String> _folders;
  final _cache = <AiTool, _UsageCounter>{};
  AiUsage? current;
  int? _next;
  bool _busy = false;

  Future<void>? poll(List<AiWindow> spans) {
    if (spans.isEmpty || _busy) return null;
    final now = spans.last.to;
    if (now < (_next ?? spans.first.from + interval)) return null;
    _next = now + interval;
    _busy = true;
    return _update(List.of(spans));
  }

  Future<void> _update(List<AiWindow> spans) async {
    try {
      current = await _scan(_folders, spans, _cache);
    } finally {
      _busy = false;
    }
  }
}

Future<AiUsage> _scan(
  Map<AiTool, String> folders,
  List<AiWindow> spans,
  Map<AiTool, _UsageCounter>? cache,
) async {
  final enabled = <AiTool, String>{
    for (final e in folders.entries)
      if (spans.any((w) => w.tools & e.key.bit != 0)) e.key: e.value,
  };
  if (enabled.isEmpty) return const AiUsage();
  final failed = AiUsage(
    unavailable: enabled.keys.fold<int>(0, (v, k) => v | k.bit),
  );
  try {
    final (usage, updated) = await Isolate.run(
      () => (_collect(enabled, spans, cache), cache),
    ).timeout(const Duration(seconds: 8));
    if (cache != null && updated != null) {
      cache
        ..clear()
        ..addAll(updated);
    }
    return usage;
  } catch (_) {
    // Neither a path nor a rejected JSON value belongs in the UI/logs.
    return failed;
  }
}

AiUsage _collect(
  Map<AiTool, String> folders,
  List<AiWindow> spans,
  Map<AiTool, _UsageCounter>? cache,
) {
  final totals = <AiTool, int>{};
  var unavailable = 0;
  final clock = Stopwatch()..start();
  for (final entry in folders.entries) {
    final tool = entry.key;
    final windows = spans.where((s) => s.tools & tool.bit != 0).toList();
    var count = cache?[tool] ?? _UsageCounter(tool, windows);
    count.windows = windows;
    final deadline = clock.elapsedMilliseconds + 3200;
    var found = false;
    try {
      final root = Directory(entry.value);
      if (!path.isAbsolute(root.path) ||
          FileSystemEntity.typeSync(root.path, followLinks: false) !=
              FileSystemEntityType.directory) {
        unavailable |= tool.bit;
        continue;
      }
      final files = <String, FileStat>{};
      for (final file in _logs(root, tool, 0)) {
        if (clock.elapsedMilliseconds >= deadline) {
          unavailable |= tool.bit;
          break;
        }
        found = true;
        try {
          final stat = file.statSync();
          if (stat.type != FileSystemEntityType.file) {
            unavailable |= tool.bit;
          } else {
            files[file.path] = stat;
          }
        } on FileSystemException {
          unavailable |= tool.bit;
        }
      }
      // Rotation or replacement invalidates cross-file duplicate tracking.
      if (count.changed(files)) count = _UsageCounter(tool, windows);
      // Windows can keep the old modification time while a writer holds the
      // log open. Use it only to prioritize reads within the time budget.
      // The timestamp on each event determines eligibility.
      final newestFirst = files.entries.toList()
        ..sort((a, b) => b.value.modified.compareTo(a.value.modified));
      for (final file in newestFirst) {
        if (clock.elapsedMilliseconds >= deadline) break;
        try {
          final cursor = cache == null
              ? null
              : count.files.putIfAbsent(file.key, _Cursor.new);
          if (cursor != null && cursor.offset == file.value.size) continue;
          count._previous = cursor?.previous;
          _readFile(File(file.key), count, clock, deadline, cursor);
          cursor?.modified = file.value.modified;
        } on FileSystemException {
          unavailable |= tool.bit;
        }
      }
      if (cache != null) cache[tool] = count;
    } on FileSystemException {
      unavailable |= tool.bit;
    }
    if (!found || clock.elapsedMilliseconds >= deadline) {
      unavailable |= tool.bit;
    }
    totals[tool] = count.tokens;
  }
  return AiUsage(
    codex: totals[AiTool.codex] ?? 0,
    claude: totals[AiTool.claude] ?? 0,
    unavailable: unavailable,
  );
}

// Codex sessions/YYYY/MM/DD/rollout-*.jsonl and Claude projects/<project>/
// <session>.jsonl or <session>/subagents/agent-*.jsonl. Never follow links.
Iterable<File> _logs(Directory dir, AiTool tool, int depth) sync* {
  for (final item in dir.listSync(followLinks: false)) {
    final name = path.basename(item.path);
    if (item is File && name.endsWith('.jsonl')) {
      if (tool == AiTool.codex
          ? name.startsWith('rollout-')
          : depth <= 1 || depth == 3) {
        yield item;
      }
    } else if (item is Directory && depth < 3) {
      final descend = tool == AiTool.codex
          ? (depth == 0 ? RegExp(r'^\d{4}$') : RegExp(r'^\d{2}$')).hasMatch(
              name,
            )
          : (depth < 2 || name == 'subagents');
      if (descend) yield* _logs(item, tool, depth + 1);
    }
  }
}

/// Bound memory even when tool output or embedded attachments span megabytes.
/// Only complete lines from the initial file length are considered.
void _readFile(
  File file,
  _UsageCounter count,
  Stopwatch clock,
  int deadline,
  _Cursor? cursor,
) {
  final input = file.openSync();
  try {
    final chunk = Uint8List(64 * 1024);
    final line = BytesBuilder(copy: true);
    var skip = false;
    final length = input.lengthSync();
    final offset = cursor?.offset ?? 0;
    if (offset > 0) input.setPositionSync(offset);
    cursor?.length = length;
    var remaining = length - offset;
    while (remaining > 0 && clock.elapsedMilliseconds < deadline) {
      final n = input.readIntoSync(chunk, 0, math.min(chunk.length, remaining));
      if (n == 0) break;
      remaining -= n;
      int start = 0;
      for (int i = 0; i <= n; i++) {
        if (i != n && chunk[i] != 10) continue;
        if (line.length + i - start > 2 * 1024 * 1024) skip = true;
        if (!skip) line.add(Uint8List.sublistView(chunk, start, i));
        if (i < n) {
          if (!skip) {
            final future = count.line(line.takeBytes());
            // Retry from this row next poll, but keep reading in case a
            // delayed event with an earlier timestamp was appended after it.
            if (future) cursor = null;
          }
          if (cursor != null) {
            cursor.offset = length - remaining - n + i + 1;
            cursor.previous = count._previous;
          }
          line.clear();
          skip = false;
        }
        start = i + 1;
      }
    }
    // A complete last JSON object may not yet have a newline. Don't advance
    // the cursor past it. Request/snapshot deduplication handles replays.
    if (remaining == 0 && !skip && line.isNotEmpty) {
      count.line(line.takeBytes());
    }
  } finally {
    input.closeSync();
  }
}

class _Cursor {
  int offset = 0, length = 0;
  int? previous;
  DateTime? modified;
}

int? _number(Object? v) => v is int && v >= 0 && v <= 0x7fffffff ? v : null;

int? _tokens(Map usage, {required bool codex}) {
  final input = _number(usage['input_tokens']);
  final output = _number(usage['output_tokens']);
  // Claude's input_tokens already excludes cache reads and writes.
  final cached = codex ? _number(usage['cached_input_tokens'] ?? 0) : 0;
  if (input == null || output == null || cached == null || cached > input) {
    return null;
  }
  return input - cached + output;
}

class _UsageCounter {
  _UsageCounter(this.tool, this.windows);
  final AiTool tool;
  List<AiWindow> windows;
  late final _marker = ascii.encode(
    tool == AiTool.codex ? '"token_count"' : '"usage"',
  );
  int tokens = 0;
  final _requests = <String, int>{};
  final _snapshots = <String>{};
  int? _previous;
  final files = <String, _Cursor>{};
  bool changed(Map<String, FileStat> latest) => files.entries.any((entry) {
    final stat = latest[entry.key], cursor = entry.value;
    return stat == null ||
        stat.size < cursor.length ||
        (stat.size == cursor.length && stat.modified != cursor.modified);
  });

  bool _active(int second) {
    // Intervals are sorted and half open. A pause never earns tokens.
    var lo = 0, hi = windows.length;
    while (lo < hi) {
      final mid = (lo + hi) ~/ 2;
      if (windows[mid].to <= second) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo < windows.length && windows[lo].from <= second;
  }

  // Most rows are dialogue, tool output or attachments. Skip those bytes
  // before UTF-8 decoding. A marker is only a prefilter, not a usage record.
  bool _candidate(Uint8List bytes) {
    for (int i = 0; i <= bytes.length - _marker.length; i++) {
      if (bytes[i] != 34) continue;
      int j = 1;
      while (j < _marker.length && bytes[i + j] == _marker[j]) {
        j++;
      }
      if (j == _marker.length) return true;
    }
    return false;
  }

  bool line(Uint8List bytes) {
    if (!_candidate(bytes)) return false;
    try {
      final record = jsonDecode(utf8.decode(bytes));
      if (record is! Map || record['timestamp'] is! String) return false;
      final at = DateTime.tryParse(record['timestamp']);
      if (at == null || !at.isUtc) return false;
      final second = at.millisecondsSinceEpoch ~/ 1000;
      if (second >= windows.last.to) return true;
      final amount = tool == AiTool.codex ? _codex(record) : _claude(record);
      if (amount > 0 && _active(second)) {
        tokens = math.min(0x7fffffff, tokens + amount);
      }
    } on FormatException {
      // Logs can be truncated or concurrently appended.
    }
    return false;
  }

  int _codex(Map row) {
    final payload = row['payload'];
    if (row['type'] != 'event_msg' ||
        payload is! Map ||
        payload['type'] != 'token_count') {
      return 0;
    }
    final info = payload['info'];
    if (info is! Map) return 0;
    final cumulative = info['total_token_usage'],
        last = info['last_token_usage'];
    final total = cumulative is Map ? _tokens(cumulative, codex: true) : null;
    final recent = last is Map ? _tokens(last, codex: true) : null;
    final previous = _previous;
    if (total != null) _previous = total;
    // Rate-limit refreshes repeat the previous usage. Never credit an entire
    // session from the first cumulative counter in a log.
    if (total != null && previous != null && total <= previous) return 0;
    final delta = total != null && previous != null ? total - previous : null;
    final gain = delta == null ? recent ?? 0 : math.min(delta, recent ?? delta);
    if (gain <= 0 || !_snapshots.add('${row["timestamp"]}/$total/$recent')) {
      return 0;
    }
    return gain;
  }

  int _claude(Map row) {
    final msg = row['message'];
    if (row['type'] != 'assistant' || msg is! Map || msg['usage'] is! Map) {
      return 0;
    }
    final id = msg['id'] ?? row['requestId'] ?? row['uuid'];
    if (id is! String || id.isEmpty || id.length > 256) return 0;
    final n = _tokens(msg['usage'], codex: false);
    if (n == null) return 0;
    // One response may be repeated for several content blocks or in a fork.
    final before = _requests[id] ?? 0;
    if (n <= before) return 0;
    _requests[id] = n;
    return n - before;
  }
}
