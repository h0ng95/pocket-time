part of 'storage.dart';

/// Portable, versioned data only. Never attach or execute an imported database.
/// SHA-256 detects accidental damage; the file is not an authenticated save.
class GameBackup {
  GameBackup._(
    this._payload,
    this.created,
    this._forms,
    this._images,
    this._badges,
  );
  static const _prefix = 'PocketTime/1 ';
  static const _limit = 128 * 1024 * 1024;
  static const _headerLength = _prefix.length + 64 + 1;
  final String _payload;
  final DateTime created;
  final Map<int, int> _forms;
  final Map<SpriteKey, Uint8List> _images;
  final Map<int, Uint8List> _badges;
  Game get preview => Game.read(_payload);
  int get imageCount => _images.length;
  int get badgeCount => _badges.length;

  static Future<GameBackup> open(File file) async {
    final handle = await file.open();
    try {
      final length = await handle.length();
      _check(length <= _limit && length > _headerLength);
      return await decode(await handle.read(length));
    } finally {
      await handle.close();
    }
  }

  static void _check(bool valid) {
    if (!valid) throw const FormatException('올바른 포켓타임 백업 파일이 아닙니다.');
  }

  static void _validateGame(Game g) {
    bool species(int id) => id >= 1 && id <= speciesCount;
    _check(
      g.last >= 0 &&
          g.last <= 8640000000000 &&
          g.badges.length == regions.length &&
          g.badges.every((n) => n >= 0 && n <= 8) &&
          g.region >= 0 &&
          g.region < regions.length &&
          g.area >= 0 &&
          g.area <= g.badges[g.region] &&
          g.party.length <= 6 &&
          g.active >= 0 &&
          (g.playing
              ? g.active < g.party.length
              : g.enemy == null && g.box.isEmpty) &&
          (!g.gym && !g.special || g.enemy != null) &&
          g.balls.length == prices.length &&
          g.balls.every((n) => n >= 0) &&
          g.tickets >= 0 &&
          // Backups can still contain the previous maximum of 20.
          g.tickets <= 20 &&
          g.points >= 0 &&
          g.pointTime >= 0 &&
          g.pointTime < 300 &&
          g.ticketTime >= 0 &&
          g.ticketTime < Game.ticketInterval &&
          g.focusMinutes >= 5 &&
          g.focusMinutes <= 120 &&
          g.focus > 0 &&
          g.focus <= g.focusMinutes * 60 &&
          g.sessions >= 0 &&
          g.totalMinutes >= 0 &&
          g.focusDays.values.every((n) => n >= 0),
    );
    for (final ids in [
      g.seen,
      g.caught,
      g.seenShiny,
      g.caughtShiny,
      g.completed,
      g.retries.keys,
    ]) {
      _check(ids.every(species));
    }
    for (final m in [...g.companions, ...g.opposingTeam, ...g.fixed.values]) {
      _check(
        species(m.id) &&
            m.iv.length == 6 &&
            m.ev.length == 6 &&
            m.iv.every((n) => n >= 0 && n <= 31) &&
            m.ev.every((n) => n >= 0 && n <= 255) &&
            m.totalEv <= 510 &&
            m.nature >= 0 &&
            m.nature < natures.length &&
            m.abilitySlot >= 0 &&
            m.abilitySlot < 2 &&
            m.xp >= 0 &&
            m.xp <= 99 * Member.levelCost &&
            m.bond >= 0 &&
            m.damage >= 0 &&
            m.damage <= m.maxHp &&
            m.moves.length >= 1 &&
            m.moves.length <= 4,
      );
    }
  }

  static Future<GameBackup> decode(Uint8List bytes) async {
    try {
      _check(bytes.length > _headerLength && bytes.length <= _limit);
      final body = Uint8List.sublistView(bytes, _headerLength);
      _check(
        ascii.decode(Uint8List.sublistView(bytes, 0, _headerLength)) ==
            '$_prefix${sha256.convert(body)}\n',
      );
      final data = jsonDecode(utf8.decode(body)) as Map;
      final created = DateTime.fromMillisecondsSinceEpoch(
        data['created'] as int,
      );
      final payload = data['game'] as String;
      _validateGame(Game.read(payload));
      final variants = <int, int>{};
      final images = <SpriteKey, Uint8List>{};
      final badges = <int, Uint8List>{};
      for (final row in data['forms'] as List) {
        final id = row[0] as int, form = row[1] as int;
        _check(
          row.length == 2 &&
              !variants.containsKey(id) &&
              id >= 1 &&
              id <= speciesCount &&
              form >= 0 &&
              form < forms(id).length,
        );
        variants[id] = form;
      }
      for (final row in data['images'] as List) {
        final id = row[0] as int;
        final key = (id, Pose.values.byName(row[1] as String));
        _check(
          row.length == 3 &&
              !images.containsKey(key) &&
              id >= 1 &&
              id <= speciesCount,
        );
        final png = base64Decode(row[2] as String);
        await Library._validatePng(png);
        images[key] = png;
      }
      for (final row in data['badges'] as List) {
        final id = row[0] as int;
        _check(
          row.length == 2 &&
              !badges.containsKey(id) &&
              id >= 0 &&
              id < gyms.length,
        );
        final png = base64Decode(row[1] as String);
        await Library._validatePng(png);
        badges[id] = png;
      }
      return GameBackup._(payload, created, variants, images, badges);
    } on FormatException {
      rethrow;
    } on Object {
      throw const FormatException('백업 데이터가 손상되었습니다.');
    }
  }
}

extension Backups on Library {
  bool get hasRestorePoint =>
      db.select('SELECT 1 FROM restore_point WHERE id=1').isNotEmpty;

  Future<GameBackup> previousBackup() => GameBackup.decode(
    db.select('SELECT bytes FROM restore_point WHERE id=1').single['bytes']
        as Uint8List,
  );

  Uint8List backupBytes(Game game) {
    final payload = game.encode();
    final size =
        db
                .select(
                  'SELECT (SELECT total(length(bytes)) FROM images) + '
                  '(SELECT total(length(bytes)) FROM badge_images) AS bytes',
                )
                .single['bytes']
            as num;
    if (size * 4 / 3 + payload.length > GameBackup._limit) {
      throw const FormatException('백업 용량 초과');
    }
    final body = utf8.encode(
      jsonEncode({
        'created': DateTime.now().millisecondsSinceEpoch,
        'game': payload,
        'forms': [
          for (final entry in variants.entries) [entry.key, entry.value],
        ],
        'images': [
          for (final (id, pose) in keys)
            [id, pose.name, base64Encode(image(id, pose, exact: true)!.$2)],
        ],
        'badges': [
          for (final item in _pins.entries)
            [item.key, base64Encode(item.value)],
        ],
      }),
    );
    final header = ascii.encode(
      '${GameBackup._prefix}${sha256.convert(body)}\n',
    );
    if (header.length + body.length > GameBackup._limit) {
      throw const FormatException('백업 용량 초과');
    }
    return (BytesBuilder(copy: false)
          ..add(header)
          ..add(body))
        .takeBytes();
  }

  Future<File> exportBackup(Directory folder, Game game) async {
    final bytes = backupBytes(game);
    final stamp = DateTime.now().toIso8601String().replaceAll(
      RegExp('[^0-9]'),
      '',
    );
    final file = File(p.join(folder.path, 'PocketTime-$stamp.ptbackup'));
    await file.create(exclusive: true);
    try {
      await file.writeAsBytes(bytes, flush: true);
      await GameBackup.open(file);
      return file;
    } catch (_) {
      if (await file.exists()) await file.delete();
      rethrow;
    }
  }

  void _transaction(void Function() update) {
    db.execute('BEGIN IMMEDIATE');
    try {
      update();
      db.execute('COMMIT');
    } catch (_) {
      db.execute('ROLLBACK');
      rethrow;
    }
  }

  void resetSave(Game fresh) => _transaction(() {
    db.execute('DELETE FROM restore_point');
    save(fresh.encode());
  });

  Game restore(GameBackup backup, Game current, int now) {
    if (_busy) throw StateError('도트 가져오기 진행 중');
    final previous = backupBytes(current);
    // Restore the exact progress shown in the preview. Do not award the
    // elapsed time between the archive date and this explicit restore.
    final restored = backup.preview..last = now;
    restored.rewards.discardAiWindows();
    _transaction(() {
      db.execute('INSERT OR REPLACE INTO restore_point VALUES(1,?)', [
        previous,
      ]);
      db.execute(
        'DELETE FROM images; DELETE FROM appearance; DELETE FROM badge_images;',
      );
      for (final entry in backup._forms.entries) {
        db.execute('INSERT INTO appearance VALUES(?,?)', [
          entry.key,
          entry.value,
        ]);
      }
      for (final entry in backup._images.entries) {
        db.execute('INSERT INTO images VALUES(?,?,?)', [
          entry.key.$1,
          entry.key.$2.name,
          entry.value,
        ]);
      }
      for (final entry in backup._badges.entries) {
        db.execute('INSERT INTO badge_images VALUES(?,?)', [
          entry.key,
          entry.value,
        ]);
      }
      save(restored.encode());
    });
    // Only publish caches after every write (including the undo point) succeeds.
    variants
      ..clear()
      ..addAll(backup._forms);
    keys
      ..clear()
      ..addAll(backup._images.keys);
    _cache.clear();
    _pins
      ..clear()
      ..addAll(backup._badges);
    return restored;
  }
}
