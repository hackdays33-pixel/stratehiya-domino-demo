// Боти «Стратегії»: бачать лише публічну інформацію (стіл, пропуски) і власну руку.
//  easy  — випадковий хід з легкою перевагою «важких» кісток
//  smart — рахує кістки, блокує суперників, береже партнера в 2 на 2
import 'dart:math';
import 'rules.dart';

enum BotLevel { easy, smart }

List<int> _endsAfter(MatchState s, Tile t, String side) {
  if (side == 'center') return [t.a, t.b];
  if (side == 'left') return [t.a == s.leftEnd ? t.b : t.a, s.rightEnd!];
  return [s.leftEnd!, t.a == s.rightEnd ? t.b : t.a];
}

int _unseen(MatchState s, int v, List<Tile> handAfter) {
  var seen = 0;
  for (final pc in s.played) {
    if (pc.tile.has(v)) seen++;
  }
  for (final t in handAfter) {
    if (t.has(v)) seen++;
  }
  return 7 - seen;
}

double scoreMove(MatchState s, int p, Move mv, Random rng) {
  final hand = s.players[p].hand;
  final t = hand.firstWhere((x) => x.id == mv.tileId);
  final after = hand.where((x) => x.id != t.id).toList();
  if (after.isEmpty) return 1000;
  final ends = _endsAfter(s, t, mv.side);
  var sc = t.pips * 1.2;
  if (t.isDouble) sc += 4;
  var playable = 0;
  final values = <int>{};
  for (final x in after) {
    if (x.has(ends[0]) || x.has(ends[1])) playable++;
    values..add(x.a)..add(x.b);
  }
  sc += playable * 2.2 + values.length * 0.6;
  for (var k = 1; k <= 3; k++) {
    final q = (p + k) % 4;
    final partner = s.config.teams && q % 2 == p % 2;
    final nv = s.players[q].noValues;
    final lacks = (nv.contains(ends[0]) ? 1 : 0) + (nv.contains(ends[1]) ? 1 : 0);
    final w = k == 1 ? 1.0 : 0.5;
    if (partner) {
      sc -= lacks * 3 * w;
    } else {
      sc += (lacks == 2 ? 7 : lacks * 2.5) * w;
    }
  }
  for (final v in ends) {
    final un = _unseen(s, v, after);
    final mine = after.where((x) => x.has(v)).length;
    if (un == 0 && mine > 0) sc += 3;
    if (un <= 1 && mine == 0) sc += 1.5;
  }
  final myPips = handPips(after);
  if (_unseen(s, ends[0], after) == 0 &&
      _unseen(s, ends[1], after) == 0 &&
      !after.any((x) => x.has(ends[0]) || x.has(ends[1]))) {
    sc += myPips <= 10 ? 8 : -8;
  }
  return sc + rng.nextDouble() * 0.5;
}

Move? chooseMove(MatchState s, int p, BotLevel level, [Random? rng]) {
  rng ??= Random();
  final moves = legalMoves(s, p);
  if (moves.isEmpty) return null;
  if (level == BotLevel.easy) {
    if (rng.nextDouble() < 0.45) return moves[rng.nextInt(moves.length)];
    final hand = s.players[p].hand;
    int pipsOf(Move m) => hand.firstWhere((x) => x.id == m.tileId).pips;
    final sorted = [...moves]..sort((m1, m2) => pipsOf(m2) - pipsOf(m1));
    return sorted.first;
  }
  Move? best;
  var bestS = double.negativeInfinity;
  for (final m in moves) {
    final v = scoreMove(s, p, m, rng);
    if (v > bestS) {
      bestS = v;
      best = m;
    }
  }
  return best;
}
