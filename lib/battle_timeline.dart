part of 'game.dart';

/// Copies of the two combatants as they looked at one point in a turn.
/// A knockout can clear the field (or replace either member) before the UI
/// gets a frame. Never read a live Member while playing back a resolved turn.
class CombatantView {
  CombatantView._(Game game, Member member, BattleSide side, bool opponent)
    : id = member.id,
      name = member.name,
      shiny = member.shiny,
      hp = member.hp,
      maxHp = member.maxHp,
      level = member.level,
      status = member.status,
      types = game.battleTypes(opponent),
      speed = game.battleSpeed(opponent),
      trait = side.active.has(Effect.suppression)
          ? tr('특성 봉인')
          : (side.copied ?? member.ability).displayName;

  final int id, hp, maxHp, level, speed;
  final String name, types, trait;
  final Status status;
  final bool shiny;
}

class BattleView {
  BattleView(Game game)
    : player = CombatantView._(
        game,
        game.party[game.active],
        game.field.player,
        false,
      ),
      opponent = CombatantView._(game, game.enemy!, game.field.opponent, true),
      special = game.special,
      turn = game.turn,
      opponentLabel = game.special
          ? tr(rankOf(game.enemy!.id) == 2 ? '환상' : '전설')
          : game.match == null
          ? (game.gym ? tr('관장') : tr('야생'))
          : '${game.match!.leader.name}  ${game.match!.remaining}/${game.match!.capacity}';

  final CombatantView player, opponent;
  final bool special;
  final String opponentLabel;
  final int turn;
  CombatantView side(bool mine) => mine ? player : opponent;
}

enum BattleStepKind { action, entry, item, ball, residual }

class ThrowResult {
  const ThrowResult(this.ball, this.checks);
  final int ball, checks;
  bool get caught => checks == 4;
  int get shakes => min(checks, 3);
}

class BattleStep {
  const BattleStep(
    this.before,
    this.after,
    this.player,
    this.kind,
    this.move,
    this.details, {
    this.toss,
  });
  final BattleView before, after;
  final bool player;
  final BattleStepKind kind;
  final Move? move;
  final List<String> details;
  final ThrowResult? toss;
}

/// Opt-in, transient observation of one ordinary, synchronous turn.
/// Does not consume RNG, delay a save or participate in the next decision.
class _BattleRecorder {
  _BattleRecorder(this.game) : previous = BattleView(game);
  final Game game;
  final steps = <BattleStep>[];
  BattleView previous;
  int logIndex = 0;
  ThrowResult? toss;
  bool? acting;
  Move? move;

  void finishAction() {
    final player = acting;
    if (player == null) return;
    capture(player, BattleStepKind.action);
    acting = null;
    move = null;
  }

  void capture(bool player, BattleStepKind kind, {String? message}) {
    final after = BattleView(game);
    final log = game.field.log;
    final details = message == null ? log.skip(logIndex).toList() : [message];
    logIndex = log.length;
    if (kind == BattleStepKind.residual &&
        details.isEmpty &&
        previous.player.hp == after.player.hp &&
        previous.opponent.hp == after.opponent.hp &&
        previous.player.status == after.player.status &&
        previous.opponent.status == after.opponent.status) {
      return;
    }
    steps.add(
      BattleStep(
        previous,
        after,
        player,
        kind,
        move,
        details,
        toss: kind == BattleStepKind.ball ? toss : null,
      ),
    );
    previous = after;
  }
}

extension BattleTimeline on Game {
  List<BattleStep> recordTurn(void Function() command) {
    final recorder = _BattleRecorder(this);
    _recorder = recorder;
    try {
      command();
      return recorder.steps;
    } finally {
      _recorder = null;
    }
  }
}
