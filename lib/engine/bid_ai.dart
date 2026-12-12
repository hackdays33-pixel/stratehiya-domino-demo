// Боти та «Підказка Раміна» для замовного доміно.
// smart — Монте-Карло: розкладає невідомі кістки суперникам (з урахуванням відомих «нема масті»),
// програє раунд до кінця жадібною стратегією й обирає замовлення / кістку з найбільшим очікуваним рахунком
// саме за формулою замовника (точне попадання в замовлення важливіше за зайві взятки).
import 'dart:math';
import 'bidding.dart';

enum Bot { easy, smart }

/// Скільки ще невідомих кісток можуть побити цю кістку, якщо нею зайти.
int _beaters(Bone t, Set<Bone> known) {
  final s = t.high;
  final pw = trickPower(t, s);
  var c = 0;
  for (var o = 0; o <= 6; o++) {
    final x = Bone(s, o);
    if (x == t || known.contains(x)) continue;
    if (trickPower(x, s) > pw) c++;
  }
  return c;
}

Bone _greedy(List<Bone> hand, List<TrickPlay> trick, bool wantMore, Set<Bone> known) {
  final legal = legalFor(hand, trick);
  if (legal.length == 1) return legal.first;
  if (trick.isEmpty) {
    legal.sort((x, y) {
      final d = _beaters(x, known) - _beaters(y, known);
      return d != 0 ? d : (y.a + y.b) - (x.a + x.b);
    });
    return wantMore ? legal.first : legal.last;
  }
  final suit = leadSuitOf(trick.first.bone);
  final cur = trickPower(trick[winningIndex(trick)].bone, suit);
  final win = legal.where((t) => trickPower(t, suit) > cur).toList()
    ..sort((x, y) => trickPower(x, suit) - trickPower(y, suit));
  final lose = legal.where((t) => trickPower(t, suit) <= cur).toList()
    ..sort((x, y) {
      final d = trickPower(y, suit) - trickPower(x, suit);
      return d != 0 ? d : (y.a + y.b) - (x.a + x.b);
    });
  if (wantMore) {
    if (win.isNotEmpty) return trick.length == 3 ? win.first : win.last;
    lose.sort((x, y) => (x.a + x.b) - (y.a + y.b));
    return lose.first;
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

  /// Грає до кінця раунду. [forceFirst] — перша кістка гравця, що ходить зараз.
  void run(Bone? forceFirst) {
    var first = forceFirst;
    while (hands.any((h) => h.isNotEmpty)) {
      final p = turn;
      final t = first ?? _greedy(hands[p], trick, taken[p] < bids[p], known);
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
  Advisor(this.rng, {this.samples = 48});

  /// Невідомі для гравця p кістки, розкладені суперникам випадково (з повагою до «нема масті»).
  List<List<Bone>> _sampleHands(BidGame g, int p) {
    final mine = g.hands[p].toSet();
    final unknown = [for (final t in fullSet()) if (!mine.contains(t) && !g.played.contains(t)) t];
    List<List<Bone>>? best;
    for (var attempt = 0; attempt < 12; attempt++) {
      unknown.shuffle(rng);
      final pool = List.of(unknown);
      final out = <List<Bone>>[[], [], [], []];
      var ok = true;
      for (var q = 0; q < 4; q++) {
        if (q == p) {
          out[q] = List.of(g.hands[p]);
          continue;
        }
        final need = g.hands[q].length;
        for (var k = 0; k < need; k++) {
          var idx = pool.indexWhere((t) => !g.voids[q].any((s) => t.has(s)));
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

  List<int> _guessBids(BidGame g, int p, int myBid) => [
        for (var q = 0; q < 4; q++)
          q == p ? myBid : (g.bids[q] ?? _quickBid(g.hands[q].length == g.n ? g.n : g.hands[q].length, g.n))
      ];

  int _quickBid(int handLen, int n) => n <= 2 ? 0 : (n / 4).round();

  /// Очікуваний рахунок кожного замовлення 0..n (тільки на етапі замовлень).
  List<double> bidValues(BidGame g, int p) {
    final n = g.n;
    final sums = List<double>.filled(n + 1, 0);
    for (var k = 0; k < samples; k++) {
      final hands = _sampleHands(g, p);
      for (var b = 0; b <= n; b++) {
        final sim = _Sim([for (final h in hands) List.of(h)], _guessBids(g, p, b), [0, 0, 0, 0], [], g.firstSeat, {...g.hands[p]});
        sim.run(null);
        sums[b] += scoreRound(n, b, sim.taken[p]);
      }
    }
    return [for (final s in sums) s / samples];
  }

  int bestBid(BidGame g, int p) {
    final v = bidValues(g, p);
    var best = 0;
    for (var b = 1; b < v.length; b++) {
      if (v[b] > v[best] + .01) best = b;
    }
    return best;
  }

  /// Очікуваний рахунок кожної дозволеної кістки (етап взяток).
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
        final sim = _Sim([for (final h in hands) List.of(h)], bids, List.of(g.taken), List.of(g.trick), g.turn,
            {...g.hands[p], ...g.played});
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

  // ---- прості боти ----
  int easyBid(BidGame g, int p) {
    final known = g.hands[p].toSet();
    var c = 0;
    for (final t in g.hands[p]) {
      if (_beaters(t, known) <= 1) c++;
    }
    return min(c, g.n);
  }

  String easyPlay(BidGame g, int p) {
    final bid = g.bids[p]!;
    return _greedy(g.hands[p], g.trick, g.taken[p] < bid, {...g.hands[p], ...g.played}).id;
  }

  int bid(BidGame g, int p, Bot level) => level == Bot.smart ? bestBid(g, p) : easyBid(g, p);
  String play(BidGame g, int p, Bot level) => level == Bot.smart ? bestPlay(g, p) : easyPlay(g, p);
}
