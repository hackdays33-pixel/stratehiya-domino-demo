// Експорт рушія в JS для Node-тестів: dart compile js tool/engine_js.dart
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import '../lib/engine/bidding.dart';
import '../lib/engine/bid_ai.dart';

void _set(String name, JSFunction f) => globalContext.setProperty(name.toJS, f);

String _simulate(int seed, bool smart, int maxRounds) {
  final g = BidGame(seed);
  final ai = Advisor(g.rng, samples: smart ? 12 : 1);
  final lvl = smart ? Bot.smart : Bot.easy;
  final illegal = <String>[];
  var guard = 0;
  while (g.stage != Stage.matchOver && guard++ < maxRounds) {
    g.startRound();
    if (g.hands.any((h) => h.length != g.n)) illegal.add('deal');
    final all = {for (final h in g.hands) ...h};
    if (all.length != 4 * g.n) illegal.add('dup');
    while (g.stage == Stage.bidding) {
      final b = ai.bid(g, g.turn, lvl);
      if (b < 0 || b > g.n) illegal.add('bid');
      g.placeBid(g.turn, b);
    }
    while (g.stage == Stage.playing) {
      final p = g.turn;
      final id = ai.play(g, p, lvl);
      final t = boneFromId(id);
      if (g.trick.isNotEmpty) {
        final s = g.trick.first.bone.high;
        if (!t.has(s) && g.hands[p].any((x) => x.has(s))) illegal.add('suit');
      }
      g.playBone(p, id);
    }
    final r = g.history.last;
    final sumTaken = r.taken.reduce((a, b) => a + b);
    if (sumTaken != r.n) illegal.add('taken');
    for (var p = 0; p < 4; p++) {
      if (r.deltas[p] != scoreRound(r.n, r.bids[p], r.taken[p])) illegal.add('delta');
    }
  }
  return jsonEncode({
    'over': g.stage == Stage.matchOver,
    'rounds': [for (final r in g.history) r.toJson()],
    'scores': g.scores,
    'winners': g.winners,
    'illegal': illegal,
  });
}

void main() {
  _set('dScore', ((int n, int bid, int taken) => scoreRound(n, bid, taken)).toJS);
  _set('dNext', ((String phase, int n, int maxScore) {
    final r = nextRoundAfter(Phase.values.byName(phase), n, maxScore);
    return r == null ? 'END' : r.phase.name + ':' + r.n.toString() + ':' + r.triggered.toString();
  }).toJS);
  _set('dWinner', ((String ids) {
    final plays = [for (final (i, s) in ids.split(',').indexed) TrickPlay(i, boneFromId(s))];
    return winningIndex(plays);
  }).toJS);
  _set('dLegal', ((String hand, String trick) {
    final h = [for (final s in hand.split(',')) boneFromId(s)];
    final t = trick.isEmpty ? <TrickPlay>[] : [for (final (i, s) in trick.split(',').indexed) TrickPlay(i, boneFromId(s))];
    return legalFor(h, t).map((b) => b.id).join(',');
  }).toJS);
  _set('dSimulate', ((int seed, bool smart, int maxRounds) => _simulate(seed, smart, maxRounds)).toJS);
  _set('dDemoJump', ((int seed) {
    final g = BidGame(seed)..demoJump();
    final ai = Advisor(g.rng, samples: 1);
    final seq = <String>[];
    while (g.stage != Stage.matchOver) {
      g.startRound();
      seq.add(g.phase.name + ':' + g.n.toString());
      while (g.stage == Stage.bidding) {
        g.placeBid(g.turn, ai.bid(g, g.turn, Bot.easy));
      }
      while (g.stage == Stage.playing) {
        g.playBone(g.turn, ai.play(g, g.turn, Bot.easy));
      }
      if (seq.length > 200) break;
    }
    return jsonEncode({'seq': seq, 'scores': g.scores, 'hist': [for (final r in g.history) r.toJson()]});
  }).toJS);
}
