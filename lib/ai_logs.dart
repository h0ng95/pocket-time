import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha256;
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
  List<AiWindow> spans, {
  void Function(int)? onBytesRead,
}) => _scan(folders, List.of(spans), null, onBytesRead);

/// One instance per uninterrupted run. Never persist file positions, request
/// IDs or provisional counts, and never send game state to the worker.
class AiMonitor {
  AiMonitor(Map<AiTool, String> folders, {this.onBytesRead})
    : _folders = Map.of(folders);

  static const interval = 10;
  final Map<AiTool, String> _folders;
  final void Function(int)? onBytesRead;
  final _cache = <AiTool, _UsageCounter>{};
  AiUsage? current;
  int? _next;
  bool _busy = false;

  /// Seed cursors before the first poll. The empty interval earns nothing:
  /// a row already written at or after [start] must be replayed on that poll.
  Future<void> prepare(int start) async {
    if (_busy || _next != null) return;
    _busy = true;
    try {
      final mask = _folders.keys.fold<int>(0, (bits, t) => bits | t.bit);
      await _scan(
        _folders,
        [(from: start, to: start, tools: mask)],
        _cache,
        onBytesRead,
      );
    } finally {
      _busy = false;
    }
  }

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
      current = await _scan(_folders, spans, _cache, onBytesRead);
    } finally {
      _busy = false;
    }
  }
}

Future<AiUsage> _scan(
  Map<AiTool, String> folders,
  List<AiWindow> spans,
  Map<AiTool, _UsageCounter>? cache,
  void Function(int)? onBytesRead,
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
    final (usage, updated, bytes) = await Isolate.run(() {
      final io = _ScanIO();
      return (_collect(enabled, spans, cache, io), cache, io.bytes);
    }).timeout(const Duration(seconds: 8));
    onBytesRead?.call(bytes);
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
  _ScanIO io,
) {
  final totals = <AiTool, int>{};
  var unavailable = 0;
  for (final entry in folders.entries) {
    final tool = entry.key;
    final windows = spans.where((s) => s.tools & tool.bit != 0).toList();
    var count = cache?[tool] ?? _UsageCounter(tool, windows);
    count.windows = windows;
    io.startTool();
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
        if (io.expired) {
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
      try {
        if (count.changed(files, io)) count = _UsageCounter(tool, windows);
      } on FileSystemException {
        // A locked or concurrently removed file should not suppress the
        // other readable sessions of this tool. Rebuild their dedup state.
        unavailable |= tool.bit;
        count = _UsageCounter(tool, windows);
      }
      // Windows can keep the old modification time while a writer holds the
      // log open. Use it only to prioritize reads within the time budget.
      // The timestamp on each event determines eligibility.
      int priority(MapEntry<String, FileStat> file) {
        final cursor = count.files[file.key];
        if (cursor != null && cursor.length != file.value.size) return 0;
        if (cursor != null && cursor.offset == file.value.size) return 3;
        return file.value.size <= _blockSize ? 1 : 2;
      }

      final ordered = files.entries.toList()
        ..sort((a, b) {
          final order = priority(a).compareTo(priority(b));
          return order != 0
              ? order
              : b.value.modified.compareTo(a.value.modified);
        });
      for (final file in ordered) {
        if (io.expired) break;
        try {
          final cursor = cache == null
              ? null
              : count.files.putIfAbsent(file.key, _Cursor.new);
          if (cursor != null && cursor.offset == file.value.size) continue;
          count._previous = cursor?.previous;
          _readFile(File(file.key), count, io, cursor);
          cursor?.stat = file.value;
        } on FileSystemException {
          unavailable |= tool.bit;
        }
      }
      if (cache != null) cache[tool] = count;
    } on FileSystemException {
      unavailable |= tool.bit;
    }
    if (!found || io.expired) {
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

const _blockSize = 64 * 1024;

class _ScanIO {
  final _clock = Stopwatch();
  final buffer = Uint8List(_blockSize);
  int bytes = 0;
  bool get expired => _clock.elapsedMilliseconds >= 3200;
  void startTool() => _clock
    ..reset()
    ..start();

  int read(RandomAccessFile input, Uint8List buffer, int limit) {
    final n = input.readIntoSync(buffer, 0, math.min(buffer.length, limit));
    bytes += n;
    if (n == 0 && limit > 0) throw const FileSystemException('Log changed');
    return n;
  }

  // Sample both ends of the previous snapshot, even when stat is unchanged.
  // Retain only an in-memory digest, never conversation fragments.
  String boundary(RandomAccessFile input, int length) {
    final size = math.min(1024, length);
    final sample = Uint8List(size);
    final head = length > size ? size ~/ 2 : 0;
    if (head > 0) {
      input.setPositionSync(0);
      if (read(input, sample, head) != head) {
        throw const FileSystemException('Log changed');
      }
    }
    input.setPositionSync(length - (size - head));
    final tail = Uint8List.sublistView(sample, head);
    if (read(input, tail, tail.length) != tail.length) {
      throw const FileSystemException('Log changed');
    }
    return sha256.convert(sample).toString();
  }
}

/// Recover a cold cursor from event times, never from the directory date or
/// the file clock. Keep the block containing the pre-window baseline so that
/// the normal forward parser sees it before the first eligible token.
int _recoverOffset(
  RandomAccessFile input,
  int length,
  _UsageCounter count,
  _ScanIO io,
) {
  final chunk = io.buffer;
  int? anchor;
  // Only use complete rows for seeking. If no reliable anchor exists, keep
  // the normal full scan (including for records larger than a block).
  for (
    var end = length;
    end > chunk.length && !io.expired;
    end -= chunk.length
  ) {
    final start = end - chunk.length;
    input.setPositionSync(start);
    final n = io.read(input, chunk, chunk.length);
    if (n != chunk.length) return 0;
    final first = chunk.indexOf(10) + 1;
    if (first == 0) {
      if (anchor != null) return anchor;
      continue;
    }
    // Check one more block before accepting an anchor. An older event may
    // have been flushed after an active one, even across a block boundary.
    final previousAnchor = anchor;
    for (var pos = first; pos < n;) {
      final next = chunk.indexOf(10, pos);
      if (next < 0) break;
      final row = count._record(Uint8List.sublistView(chunk, pos, next));
      if (row != null) {
        if (row.$1 >= count.windows.first.from) {
          anchor = null;
          break;
        }
        if (count.isBaseline(row.$2)) {
          if (previousAnchor != null) return start + first;
          anchor = start + first;
          break;
        }
      }
      pos = next + 1;
    }
    if (previousAnchor != null && anchor != null) return previousAnchor;
  }
  return 0;
}

/// Bound memory even when tool output or embedded attachments span megabytes.
/// Only complete lines from the initial file length are considered.
void _readFile(File file, _UsageCounter count, _ScanIO io, _Cursor? cursor) {
  final input = file.openSync();
  try {
    final chunk = io.buffer;
    final line = BytesBuilder(copy: true);
    var skip = false;
    final length = input.lengthSync();
    if (cursor != null) {
      cursor.boundary = io.boundary(input, length);
      cursor.length = length;
    }
    final offset = cursor == null || cursor.offset == 0
        ? _recoverOffset(input, length, count, io)
        : cursor.offset;
    input.setPositionSync(offset);
    var remaining = length - offset;
    while (remaining > 0 && !io.expired) {
      final n = io.read(input, chunk, remaining);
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
  FileStat? stat;
  String? boundary;

  bool replaced(String name, FileStat? latest, _ScanIO io) {
    if (latest == null || latest.size < length) return true;
    if (length == 0) return false;
    if (length == latest.size &&
        (latest.modified != stat?.modified ||
            latest.changed != stat?.changed)) {
      return true;
    }
    final input = File(name).openSync();
    try {
      return boundary != io.boundary(input, length);
    } finally {
      input.closeSync();
    }
  }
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
  bool changed(Map<String, FileStat> latest, _ScanIO io) => files.entries.any(
    (e) => !io.expired && e.value.replaced(e.key, latest[e.key], io),
  );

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

  (int, Map)? _record(Uint8List bytes) {
    if (!_candidate(bytes)) return null;
    try {
      final record = jsonDecode(utf8.decode(bytes));
      if (record is! Map || record['timestamp'] is! String) return null;
      final at = DateTime.tryParse(record['timestamp']);
      if (at == null || !at.isUtc) return null;
      return (at.millisecondsSinceEpoch ~/ 1000, record);
    } on FormatException {
      // Logs can be truncated or concurrently appended.
      return null;
    }
  }

  bool isBaseline(Map row) {
    if (tool == AiTool.claude) {
      final msg = row['message'];
      if (row['type'] != 'assistant' || msg is! Map || msg['usage'] is! Map) {
        return false;
      }
      return _tokens(msg['usage'], codex: false) != null;
    }
    if (row case {
      'type': 'event_msg',
      'payload': {
        'type': 'token_count',
        'info': {'total_token_usage': final Map total},
      },
    }) {
      return _tokens(total, codex: true) != null;
    }
    return false;
  }

  bool line(Uint8List bytes) {
    final parsed = _record(bytes);
    if (parsed == null) return false;
    final (second, record) = parsed;
    if (second >= windows.last.to) return true;
    final amount = tool == AiTool.codex ? _codex(record) : _claude(record);
    if (amount > 0 && _active(second)) {
      tokens = math.min(0x7fffffff, tokens + amount);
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
