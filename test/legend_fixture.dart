import 'dart:convert';

import 'package:pocket_time/game.dart';

/// Simulate the first launch with a pre-journal v7 save.
Game fromLegacySave(Game g) {
  final data = jsonDecode(g.encode()) as Map<String, dynamic>;
  data.remove('legendJournal');
  return Game.read(jsonEncode(data));
}
