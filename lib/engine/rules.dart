// «Стратегія» — рушій правил доміно. Чистий Dart без UI:
// той самий код може працювати на сервері, а правила замовника задаються в RulesConfig.
import 'dart:math';

class Tile {
  final int a, b;
  Tile(int x, int y)
      : a = min(x, y),
        b = max(x, y);
  String get id => '$a-$b';
  bool get isDouble => a == b;
  int get pips => a + b;
  bool has(int v) => a == v || b == v;
  @override
  String toString() => '$a:$b';
}

/// Кістка на столі: [a] — число, що торкається ланцюжка, [b] — зовнішнє.
class Piece {
  final Tile tile;
  final int a, b;
  final int by, seq;
  final String side; // center | left | right
  Piece(this.tile, this.a, this.b, this.by, this.seq, this.side);
  String get id => tile.id;
  bool get isDouble => tile.isDouble;
}

class Move {
  final String tileId;
  final String side;
  const Move(this.tileId, this.side);
  @override
  bool operator ==(Object o) => o is Move && o.tileId == tileId && o.side == side;
  @override
  int get hashCode => Object.hash(tileId, side);
}

enum GameMode { standard, mandatory, teams }

enum DealType { safe, risky }

class RulesConfig {
  GameMode mode;
  int targetScore;
  int handSize;
  int maxPip;
  DealType dealType;
  int safeRedealDoubles; // безпечна роздача: перероздати, якщо ≥ N дублів
  int riskyMultiplier; // ризикована роздача: очки ×N (заглушка)
  bool lastSeven; // правило «останніх семи» (заглушка)
  int lastSevenThreshold;
  int passPenalty;
  bool mandatoryDoubles;
  String blockedScoring; // opponents | difference
  bool roundTo5;
  int hintCost;

  RulesConfig({
    this.mode = GameMode.standard,
    this.targetScore = 101,
    this.handSize = 7,
    this.maxPip = 6,
    this.dealType = DealType.safe,
    this.safeRedealDoubles = 5,
    this.riskyMultiplier = 2,
    this.lastSeven = true,
    this.lastSevenThreshold = 7,
    int? passPenalty,
    bool? mandatoryDoubles,
    this.blockedScoring = 'opponents',
    this.roundTo5 = false,
    this.hintCost = 5,
  })  : passPenalty = passPenalty ?? (mode == GameMode.mandatory ? 5 : 0),
        mandatoryDoubles = mandatoryDoubles ?? (mode == GameMode.mandatory);

  bool get teams => mode == GameMode.teams;

  Map<String, Object> toJson() => {
        'mode': mode.name,
        'targetScore': targetScore,
        'handSize': handSize,
        'maxPip': maxPip,
        'dealType': dealType.name,
        'safeRedealDoubles': safeRedealDoubles,
        'riskyMultiplier': riskyMultiplier,
        'lastSeven': lastSeven,
        'lastSevenThreshold': lastSevenThreshold,
        'passPenalty': passPenalty,
        'mandatoryDoubles': mandatoryDoubles,
        'blockedScoring': blockedScoring,
        'roundTo5': roundTo5,
        'hintCost': hintCost,
        'teams': teams,
      };
}

class PlayerState {
  final int index;
  final String name;
  final bool isBot;
  List<Tile> hand = [];
  Set<int> noValues = {};
  PlayerState(this.index, this.name, this.isBot);
}

enum Status { idle, playing, roundOver, matchOver }

class RoundResult {
  final String kind; // domino | blocked
  final bool tie;
  final int? winnerSide, winnerPlayer;
  final int points;
  final String? note;
  final List<int> playerPips, sidePips;
  final List<List<Tile>> hands;
  final int multiplier;
  RoundResult(this.kind, this.tie, this.winnerSide, this.winnerPlayer, this.points, this.note, this.playerPips,
      this.sidePips, this.hands, this.multiplier);
}

class LastMove {
  final String type; // play | pass
  final int p;
  final String? tileId;
  final String? side;
  final bool isDouble;
  final int penalty;
  LastMove(this.type, this.p, {this.tileId, this.side, this.isDouble = false, this.penalty = 0});
}

class MatchState {
  final RulesConfig config;
  final List<PlayerState> players;
  final List<int> scores;
  final Random rng;
  int round = 0;
  Piece? center;
  List<Piece> left = [], right = [];
  int? leftEnd, rightEnd;
  List<Tile> boneyard = [];
  int turn = 0, passes = 0, seq = 0;
  Status status = Status.idle;
  String? forcedOpening;
  int? lastRoundWinner;
  int roundMultiplier = 1;
  int redeals = 0;
  LastMove? lastMove;
  RoundResult? roundResult;
  int? winnerSide;
  final List<Map<String, Object?>> log = [];

  MatchState(this.config, this.players, this.rng) : scores = List.filled(config.teams ? 2 : 4, 0);

  int sideOf(int p) => config.teams ? p % 2 : p;
  List<int> sideMembers(int s) => config.teams ? [s, s + 2] : [s];
  int get sideCount => config.teams ? 2 : 4;
  List<Piece> get played => [if (center != null) center!, ...left, ...right];
}

List<Tile> buildDeck(int maxPip) => [
      for (var a = 0; a <= maxPip; a++)
        for (var b = a; b <= maxPip; b++) Tile(a, b)
    ];

int handPips(List<Tile> h) => h.fold(0, (s, t) => s + t.pips);

MatchState createMatch(RulesConfig cfg, List<String> names, List<bool> bots, {int? seed}) {
  final players = [for (var i = 0; i < 4; i++) PlayerState(i, names[i], bots[i])];
  return MatchState(cfg, players, Random(seed));
}

void _log(MatchState s, Map<String, Object?> e) {
  e['round'] = s.round;
  s.log.add(e);
  if (s.log.length > 400) s.log.removeAt(0);
}

void startRound(MatchState s) {
  final cfg = s.config;
  s.round++;
  s.center = null;
  s.left = [];
  s.right = [];
  s.leftEnd = null;
  s.rightEnd = null;
  s.passes = 0;
  s.seq = 0;
  s.lastMove = null;
  s.roundResult = null;
  s.redeals = 0;
  for (var attempt = 0; attempt < 50; attempt++) {
    final deck = buildDeck(cfg.maxPip)..shuffle(s.rng);
    for (var p = 0; p < 4; p++) {
      s.players[p].hand = deck.sublist(p * cfg.handSize, (p + 1) * cfg.handSize);
    }
    s.boneyard = deck.sublist(4 * cfg.handSize);
    if (cfg.dealType != DealType.safe) break;
    final bad = s.players.any((pl) => pl.hand.where((t) => t.isDouble).length >= cfg.safeRedealDoubles);
    if (!bad) break;
    s.redeals++;
  }
  for (final pl in s.players) {
    pl.noValues = {};
    pl.hand.sort((x, y) => x.a != y.a ? x.a - y.a : x.b - y.b);
  }
  s.roundMultiplier = cfg.dealType == DealType.risky ? cfg.riskyMultiplier : 1;
  if (s.round == 1 || s.lastRoundWinner == null) {
    // власник найстаршого дубля починає і ходить ним
    int? bp;
    String? bid;
    for (var v = cfg.maxPip; v >= 0 && bp == null; v--) {
      for (var i = 0; i < 4 && bp == null; i++) {
        for (final t in s.players[i].hand) {
          if (t.a == v && t.b == v) {
            bp = i;
            bid = t.id;
          }
        }
      }
    }
    s.turn = bp ?? 0;
    s.forcedOpening = bid;
  } else {
    s.turn = s.lastRoundWinner!;
    s.forcedOpening = null;
  }
  s.status = Status.playing;
  _log(s, {'type': 'roundStart', 'starter': s.turn, 'redeals': s.redeals});
}

List<Move> legalMovesForHand(MatchState s, List<Tile> hand) {
  final moves = <Move>[];
  if (s.center == null) {
    for (final t in hand) {
      if (s.forcedOpening != null && t.id != s.forcedOpening) continue;
      moves.add(Move(t.id, 'center'));
    }
    return moves;
  }
  final l = s.leftEnd!, r = s.rightEnd!;
  for (final t in hand) {
    final canL = t.has(l), canR = t.has(r);
    if (l == r) {
      if (canL) moves.add(Move(t.id, s.left.length <= s.right.length ? 'left' : 'right'));
    } else {
      if (canL) moves.add(Move(t.id, 'left'));
      if (canR) moves.add(Move(t.id, 'right'));
    }
  }
  if (s.config.mandatoryDoubles) {
    final dbl = moves.where((m) {
      final p = m.tileId.split('-');
      return p[0] == p[1];
    }).toList();
    if (dbl.isNotEmpty) return dbl;
  }
  return moves;
}

List<Move> legalMoves(MatchState s, int p) {
  if (s.status != Status.playing || p != s.turn) return const [];
  return legalMovesForHand(s, s.players[p].hand);
}

bool anyoneCanPlay(MatchState s) => s.players.any((pl) => legalMovesForHand(s, pl.hand).isNotEmpty);

void play(MatchState s, int p, String tileId, String side) {
  final moves = legalMoves(s, p);
  if (!moves.contains(Move(tileId, side))) throw StateError('Недозволений хід: $tileId $side');
  final hand = s.players[p].hand;
  final t = hand.firstWhere((x) => x.id == tileId);
  hand.remove(t);
  s.seq++;
  Piece piece;
  if (side == 'center') {
    piece = Piece(t, t.a, t.b, p, s.seq, side);
    s.center = piece;
    s.leftEnd = t.a;
    s.rightEnd = t.b;
    s.forcedOpening = null;
  } else if (side == 'left') {
    final end = s.leftEnd!;
    piece = Piece(t, end, t.a == end ? t.b : t.a, p, s.seq, side);
    s.left.add(piece);
    s.leftEnd = piece.b;
  } else {
    final end = s.rightEnd!;
    piece = Piece(t, end, t.a == end ? t.b : t.a, p, s.seq, side);
    s.right.add(piece);
    s.rightEnd = piece.b;
  }
  s.passes = 0;
  s.lastMove = LastMove('play', p, tileId: t.id, side: side, isDouble: t.isDouble);
  _log(s, {'type': 'play', 'p': p, 'tile': t.id, 'side': side});
  if (hand.isEmpty) return _endRound(s, 'domino', p);
  if (!anyoneCanPlay(s)) return _endRound(s, 'blocked', null);
  s.turn = (s.turn + 1) % 4;
}

void pass(MatchState s, int p) {
  if (s.status != Status.playing || p != s.turn) throw StateError('Не ваш хід');
  if (legalMoves(s, p).isNotEmpty) throw StateError('Пропуск неможливий: є хід');
  final pl = s.players[p];
  if (s.leftEnd != null) {
    pl.noValues.add(s.leftEnd!);
    pl.noValues.add(s.rightEnd!);
  }
  s.passes++;
  var penalty = 0;
  if (s.config.passPenalty > 0) {
    final sd = s.sideOf(p);
    penalty = min(s.scores[sd], s.config.passPenalty);
    s.scores[sd] -= penalty;
  }
  s.lastMove = LastMove('pass', p, penalty: penalty);
  _log(s, {'type': 'pass', 'p': p, 'penalty': penalty});
  if (s.passes >= 4) return _endRound(s, 'blocked', null);
  s.turn = (s.turn + 1) % 4;
}

/// Підказка Раміна коштує очок (механіка «зниження очок»)
int chargeHint(MatchState s, int p) {
  final sd = s.sideOf(p);
  final c = min(s.scores[sd], s.config.hintCost);
  s.scores[sd] -= c;
  _log(s, {'type': 'hint', 'p': p, 'cost': c});
  return c;
}

void _endRound(MatchState s, String kind, int? dominoPlayer) {
  final cfg = s.config;
  final n = s.sideCount;
  final playerPips = [for (final pl in s.players) handPips(pl.hand)];
  final sidePips = [for (var sd = 0; sd < n; sd++) s.sideMembers(sd).fold(0, (a, m) => a + playerPips[m])];
  int? winnerSide, winnerPlayer;
  var tie = false;
  if (kind == 'domino') {
    winnerSide = s.sideOf(dominoPlayer!);
    winnerPlayer = dominoPlayer;
  } else {
    final mn = sidePips.reduce(min);
    final mins = [for (var k = 0; k < n; k++) if (sidePips[k] == mn) k];
    if (mins.length == 1) {
      winnerSide = mins.first;
      final mem = s.sideMembers(winnerSide);
      winnerPlayer = mem.reduce((best, q) => playerPips[q] < playerPips[best] ? q : best);
    } else {
      tie = true;
    }
  }
  var points = 0;
  String? note;
  if (winnerSide != null) {
    var opp = 0;
    for (var o = 0; o < n; o++) {
      if (o != winnerSide) opp += sidePips[o];
    }
    points = opp;
    if (kind == 'blocked' && cfg.blockedScoring == 'difference') {
      points = max(0, opp - sidePips[winnerSide] * (n - 1));
    }
    points *= s.roundMultiplier;
    if (cfg.roundTo5) points = (points / 5).round() * 5;
    if (kind == 'blocked' && cfg.lastSeven && s.scores[winnerSide] >= cfg.targetScore - cfg.lastSevenThreshold) {
      points = 0;
      note = 'lastSeven';
    }
    s.scores[winnerSide] += points;
  }
  s.lastRoundWinner = tie ? null : winnerPlayer;
  s.roundResult = RoundResult(kind, tie, winnerSide, winnerPlayer, points, note, playerPips, sidePips,
      [for (final pl in s.players) List.of(pl.hand)], s.roundMultiplier);
  _log(s, {'type': 'roundEnd', 'kind': kind, 'winnerSide': winnerSide, 'points': points});
  s.status = Status.roundOver;
  if (winnerSide != null && s.scores[winnerSide] >= cfg.targetScore) {
    s.status = Status.matchOver;
    s.winnerSide = winnerSide;
  }
}
