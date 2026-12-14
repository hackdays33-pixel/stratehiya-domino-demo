// Bots for «Strateji».
// smart — Monte Carlo: deals the unknown tiles to opponents (respecting what is known from their plays),
// plays the round out greedily and picks the bid / tile with the best expected score under the client's formula
// (hitting the bid exactly is worth much more than extra tricks).
import 'dart:math';
import 'bidding.dart';

enum Bot { easy, smart }

/// How many unknown tiles could beat [t] if [t] is led.
int beatersIfLed(Bone t, Set<Bone> known) {
  if (t.isRoker) return 0;
  var c = 0;
  for (final x in fullSet()) {
    if (x == t || known.contains(x)) continue;
    if (rankOf(x) <= rankOf(t)) continue;
    if (t.isDouble && !x.isDoubleLike) continue; // a double lead must be answered with a double / Roker
    c++;
  }
  return c;
}

Bone greedyPlay(List<Bone> hand, List<TrickPlay> trick, bool wantMore, Set<Bone> known) {
  final legal = legalFor(hand, trick);
  if (legal.length == 1) return legal.first;
  if (trick.isEmpty) {
    if (wantMore) {
      legal.sort((x, y) {
        final d = beatersIfLed(x, known) - beatersIfLed(y, known);
        return d != 0 ? d : rankOf(y) - rankOf(x);
      });
      return legal.first;
    }
    legal.sort((x, y) => rankOf(x) - rankOf(y));
    return legal.first;
  }
  final cur = rankOf(trick[winningIndex(trick)].bone);
  final win = legal.where((t) => rankOf(t) > cur).toList()..sort((x, y) => rankOf(x) - rankOf(y));
  final lose = legal.where((t) => rankOf(t) <= cur).toList()..sort((x, y) => rankOf(y) - rankOf(x));
  if (wantMore) {
    if (win.isNotEmpty) return trick.length == 3 ? win.first : win.last;
    return lose.last;
  }
  if (lose.isNotEmpty) return lose.first;
  return win.first;
}

class _Sim {
  final List<List<Bone>> hands;
  final List<int> bids, taken;
  List<TrickPlay> trick;
  int turn;
  final Set<Bone> known;
  _Sim(this.hands, this.bids, this.taken, this.trick, this.turn, this.known);

  void run(Bone? forceFirst) {
    var first = forceFirst;
    while (hands.any((h) => h.isNotEmpty)) {
      final p = turn;
      final t = first ?? greedyPlay(hands[p], trick, taken[p] < bids[p], known);
      first = null;
      hands[p].remove(t);
      known.add(t);
      trick.add(TrickPlay(p, t));
      if (trick.length == 4) {
        final w = trick[winningIndex(trick)].p;
        taken[w]++;
        trick = [];
        turn = w;
      } else {
        turn = (turn + 1) % 4;
      }
    }
  }
}

class Advisor {
  final Random rng;
  final int samples;
  Advisor(this.rng, {this.samples = 40});

  bool _fits(BidGame g, int q, Bone t) {
    if (g.noDoubles[q] && t.isDoubleLike) return false;
    if (t.isDouble && t.a > g.dblCap[q]) return false;
    return true;
  }

  /// Unknown tiles dealt at random to the opponents (respecting the inference).
  List<List<Bone>> _sampleHands(BidGame g, int p) {
    final mine = g.hands[p].toSet();
    final unknown = [for (final t in fullSet()) if (!mine.contains(t) && !g.played.contains(t)) t];
    List<List<Bone>>? best;
    for (var attempt = 0; attempt < 10; attempt++) {
      unknown.shuffle(rng);
      final pool = List.of(unknown);
      final out = <List<Bone>>[[], [], [], []];
      var ok = true;
      for (var q = 0; q < 4; q++) {
        if (q == p) {
          out[q] = List.of(g.hands[p]);
          continue;
        }
        for (var k = 0; k < g.hands[q].length; k++) {
          var idx = pool.indexWhere((t) => _fits(g, q, t));
          if (idx < 0) {
            ok = false;
            idx = 0;
          }
          out[q].add(pool.removeAt(idx));
        }
      }
      best = out;
      if (ok) break;
    }
    return best!;
  }

  int _quickBid(BidGame g) => max(g.minBid, g.n <= 2 ? 0 : (g.n / 4).round());

  List<int> _guessBids(BidGame g, int p, int myBid) => [for (var q = 0; q < 4; q++) q == p ? myBid : (g.bids[q] ?? _quickBid(g))];

  /// Expected score for every bid 0..n (bids below the minimum get −∞).
  List<double> bidValues(BidGame g, int p) {
    final n = g.n;
    final sums = List<double>.filled(n + 1, 0);
    for (var k = 0; k < samples; k++) {
      final hands = _sampleHands(g, p);
      for (var b = g.minBid; b <= n; b++) {
        final sim = _Sim([for (final h in hands) List.of(h)], _guessBids(g, p, b), [0, 0, 0, 0], [], g.starter, {...g.hands[p]});
        sim.run(null);
        sums[b] += scoreRound(n, b, sim.taken[p]);
      }
    }
    return [for (var b = 0; b <= n; b++) b < g.minBid ? double.negativeInfinity : sums[b] / samples];
  }

  int bestBid(BidGame g, int p) {
    final v = bidValues(g, p);
    var best = g.minBid;
    for (var b = g.minBid + 1; b < v.length; b++) {
      if (v[b] > v[best] + .01) best = b;
    }
    return best;
  }

  Map<String, double> playValues(BidGame g, int p) {
    final legal = g.legal(p);
    final out = <String, double>{};
    if (legal.isEmpty) return out;
    final bids = [for (final b in g.bids) b!];
    final sums = {for (final t in legal) t.id: 0.0};
    final per = legal.length == 1 ? 1 : samples;
    for (var k = 0; k < per; k++) {
      final hands = _sampleHands(g, p);
      for (final t in legal) {
        final sim = _Sim([for (final h in hands) List.of(h)], bids, List.of(g.taken), List.of(g.trick), g.turn, {...g.hands[p], ...g.played});
        sim.run(t);
        sums[t.id] = sums[t.id]! + scoreRound(g.n, bids[p], sim.taken[p]);
      }
    }
    sums.forEach((k, v) => out[k] = v / per);
    return out;
  }

  String bestPlay(BidGame g, int p) {
    final v = playValues(g, p);
    var bestK = v.keys.first;
    v.forEach((k, x) {
      if (x > v[bestK]! + .01) bestK = k;
    });
    return bestK;
  }

  // ---- easy bots ----
  int easyBid(BidGame g, int p) {
    final known = g.hands[p].toSet();
    var c = 0;
    for (final t in g.hands[p]) {
      if (beatersIfLed(t, known) <= 1) c++;
    }
    return min(max(c, g.minBid), g.n);
  }

  String easyPlay(BidGame g, int p) => greedyPlay(g.hands[p], g.trick, g.taken[p] < g.bids[p]!, {...g.hands[p], ...g.played}).id;

  int bid(BidGame g, int p, Bot level) => level == Bot.smart ? bestBid(g, p) : easyBid(g, p);
  String play(BidGame g, int p, Bot level) => level == Bot.smart ? bestPlay(g, p) : easyPlay(g, p);

  // ---- səp ----
  /// Should a bot that may səp do it? Golden səp — always (it wins those tricks anyway).
  /// Risky səp — only when it needs every remaining trick and few stronger tiles are unseen.
  bool wantSep(BidGame g, int p) {
    if (!g.canSep(p)) return false;
    if (g.sepSafe(p)) return true;
    final need = g.bids[p]! - g.taken[p];
    final h = g.hands[p].length;
    if (need != h) return false;
    final low = g.hands[p].map(rankOf).reduce(min);
    final unseen = fullSet().where((t) => rankOf(t) > low && !g.hands[p].contains(t) && !g.played.contains(t)).length;
    return unseen <= 1 || (unseen == 2 && rng.nextBool());
  }

  /// Does bot q hit the səp on the current double? Hit when an extra trick helps q,
  /// or when it hurts the səp player a lot for little cost.
  bool wantHit(BidGame g, int q) {
    final st = g.sep!;
    final s = st.player;
    final gain = scoreRound(g.n, g.bids[q]!, g.taken[q] + 1) - scoreRound(g.n, g.bids[q]!, g.taken[q]);
    final sAll = g.taken[s] + st.queue.length;
    final harm = scoreRound(g.n, g.bids[s]!, sAll) - scoreRound(g.n, g.bids[s]!, sAll - 1);
    final rival = g.scores[s] >= g.scores[q] ? 0.6 : 0.3;
    return gain + rival * harm > 0;
  }
}
