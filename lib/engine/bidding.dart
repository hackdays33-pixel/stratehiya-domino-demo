// «Strateji» — rules engine of the client's trick-taking domino.
// Pure Dart, no UI: the same code can later run on a server for online rooms.
//
//  • 4 players, double-six set (28 tiles), a fresh deal every round.
//  • Rounds: 1→7 tiles, then 7-tile rounds until someone reaches the TARGET and
//    still is at/above it after the NEXT round → "Axırıncı Yeddi" (one more 7) →
//    6,5,4,3,2,1 → end. LOWEST score loses; a tie for lowest → 3,2,1 again (Merhamet).
//  • Ranking: Roker 1:0 > 6:6 > … > 0:0 > other tiles by pip sum; equal sum → the earlier one wins.
//  • Follow rule comes only from the first tile of the trick.
import 'dart:math';

class Bone {
  final int a, b; // a <= b
  Bone(int x, int y)
      : a = min(x, y),
        b = max(x, y);
  String get id => '$a-$b';
  bool get isDouble => a == b;
  bool get isRoker => a == 0 && b == 1;
  /// Roker counts as a double for the follow rule and for səp.
  bool get isDoubleLike => isDouble || isRoker;
  int get pips => a + b;
  int get rank => rankOf(this);
  @override
  String toString() => isRoker ? '[1|0★]' : '[$b|$a]';
  @override
  bool operator ==(Object o) => o is Bone && o.a == a && o.b == b;
  @override
  int get hashCode => a * 7 + b;
}

final roker = Bone(1, 0);

/// Strength of a tile: Roker 1000, doubles 100+v, others = pip sum.
int rankOf(Bone t) => t.isRoker ? 1000 : (t.isDouble ? 100 + t.a : t.a + t.b);

List<Bone> fullSet() => [
      for (var a = 0; a <= 6; a++)
        for (var b = a; b <= 6; b++) Bone(a, b)
    ];

Bone boneFromId(String id) {
  final p = id.split('-');
  return Bone(int.parse(p[0]), int.parse(p[1]));
}

void sortHand(List<Bone> h) => h.sort((x, y) {
      final d = rankOf(y) - rankOf(x);
      return d != 0 ? d : y.b - x.b;
    });

/// up: 1→7 · hold7: 7-tile rounds until target · last7: Axırıncı Yeddi · down: 6→1 · mercy: Merhamet 3,2,1
enum Phase { up, hold7, last7, down, mercy }

enum Stage { idle, bidding, playing, roundOver, matchOver }

const targetMin = 100, targetMax = 200, targetStep = 10, targetDefault = 150;

/// Coefficient of a round with N tiles: 1 → 30, 2 → 20, 3..7 → 10.
int pointsPerTrick(int n) => n == 1 ? 30 : (n == 2 ? 20 : 10);

/// Client's exact scoring.
///  PAS: 0 tricks → +5, otherwise +1 per trick.
///  Bid: exact → bid×coef; under → −coef per missing trick; over → +tricks taken (no coef).
int scoreRound(int n, int bid, int taken) {
  if (bid == 0) return taken == 0 ? 5 : taken;
  final per = pointsPerTrick(n);
  if (taken == bid) return bid * per;
  if (taken < bid) return -(bid - taken) * per;
  return taken;
}

/// exact | under | over | pass | passTook
String resultKind(int bid, int taken) {
  if (bid == 0) return taken == 0 ? 'pass' : 'passTook';
  if (taken == bid) return 'exact';
  return taken < bid ? 'under' : 'over';
}

/// event: armed (someone reached the target) · disarmed (nobody stayed at target) ·
/// last7 (next is Axırıncı Yeddi) · down (6→1 starts) · mercy (tie for lowest → 3,2,1)
typedef NextRound = ({Phase phase, int n, bool armed, String? event});

/// What comes after the round (phase, n) that just ended. null → the match is over.
NextRound? nextRoundAfter({required Phase phase, required int n, required bool armed, required List<int> scores, required int target}) {
  if (phase == Phase.up && n < 7) return (phase: Phase.up, n: n + 1, armed: false, event: null);
  if (phase == Phase.up || phase == Phase.hold7) {
    final reached = scores.any((s) => s >= target);
    if (armed) {
      return reached
          ? (phase: Phase.last7, n: 7, armed: false, event: 'last7')
          : (phase: Phase.hold7, n: 7, armed: false, event: 'disarmed');
    }
    return reached ? (phase: Phase.hold7, n: 7, armed: true, event: 'armed') : (phase: Phase.hold7, n: 7, armed: false, event: null);
  }
  if (phase == Phase.last7) return (phase: Phase.down, n: 6, armed: false, event: 'down');
  if (n > 1) return (phase: phase, n: n - 1, armed: false, event: null);
  final mn = scores.reduce(min);
  if (scores.where((s) => s == mn).length > 1) return (phase: Phase.mercy, n: 3, armed: false, event: 'mercy');
  return null;
}

class TrickPlay {
  final int p;
  final Bone bone;
  TrickPlay(this.p, this.bone);
}

/// Index (in plays) of the tile that currently wins: highest rank, ties → earlier.
int winningIndex(List<TrickPlay> plays) {
  if (plays.isEmpty) return -1;
  var best = 0;
  for (var i = 1; i < plays.length; i++) {
    if (rankOf(plays[i].bone) > rankOf(plays[best].bone)) best = i;
  }
  return best;
}

/// What the lead tile demands: free | double (play a double / Roker) | highestDouble (Roker led).
String leadRule(Bone lead) => lead.isRoker ? 'highestDouble' : (lead.isDouble ? 'double' : 'free');

List<Bone> legalFor(List<Bone> hand, List<TrickPlay> trick) {
  if (trick.isEmpty) return List.of(hand);
  final lead = trick.first.bone;
  if (lead.isRoker) {
    final d = hand.where((t) => t.isDouble).toList();
    if (d.isEmpty) return List.of(hand);
    d.sort((x, y) => y.a - x.a);
    return [d.first];
  }
  if (lead.isDouble) {
    final d = hand.where((t) => t.isDoubleLike).toList();
    return d.isEmpty ? List.of(hand) : d;
  }
  return List.of(hand);
}

enum RaminItem { cay, corba, viski, steak, qizilSteak, siqaret }

/// (ÖZÜMƏ, MASAYA) prices in points.
const raminPrices = <RaminItem, (int, int)>{
  RaminItem.cay: (5, 10),
  RaminItem.corba: (10, 20),
  RaminItem.viski: (15, 30),
  RaminItem.steak: (25, 50),
  RaminItem.qizilSteak: (50, 100),
  RaminItem.siqaret: (3, 6),
};

int raminPrice(RaminItem it, bool table) => table ? raminPrices[it]!.$2 : raminPrices[it]!.$1;

class RaminOrder {
  final int p, round, cost;
  final RaminItem item;
  final bool table, free;
  RaminOrder(this.p, this.round, this.item, this.table, this.cost, this.free);
}

class RoundRecord {
  final int round, n, starter;
  final Phase phase;
  final List<int> bids, taken, deltas, ramin, totals;
  final String? event;
  final bool last;
  final int? sepBy;
  final bool sepSafe;
  final Map<int, int?> hits; // victim → hitter (null: nobody in particular)
  RoundRecord(this.round, this.n, this.phase, this.starter, this.bids, this.taken, this.deltas, this.ramin, this.totals, this.event,
      this.last, this.sepBy, this.sepSafe, this.hits);
}

class SepState {
  final int player;
  final bool safe;
  final List<Bone> queue; // doubles, from biggest to smallest
  int hits = 0;
  SepState(this.player, this.safe, this.queue);
}

class BidGame {
  final Random rng;
  final int target;
  final bool mecbur;
  final List<int> scores = [0, 0, 0, 0];
  final List<List<Bone>> hands = [[], [], [], []];
  final List<int?> bids = [null, null, null, null];
  final List<int> taken = [0, 0, 0, 0];
  final List<RoundRecord> history = [];
  Phase phase = Phase.up;
  int n = 1;
  int round = 0;
  bool armed = false;
  int starter = 0; // leads the first trick, bids last
  int? _nextStarter;
  Stage stage = Stage.idle;
  int turn = 0;
  int trickNo = 0;
  List<TrickPlay> trick = [];
  List<TrickPlay>? lastTrick;
  int? lastTrickWinner;
  final List<Bone> played = [];
  // inference for bots: «no doubles / Roker left», «no double above v»
  final List<bool> noDoubles = [false, false, false, false];
  final List<int> dblCap = [6, 6, 6, 6];
  // vurmaq
  final Set<int> busted = {};
  final Map<int, int?> hitBy = {};
  List<int> lastBusts = [];
  // səp
  SepState? sep;
  int? _sepBy;
  bool _sepSafe = false;
  // Ramin
  final List<RaminOrder> orders = [];
  final List<int> raminRound = [0, 0, 0, 0];
  final List<int> raminTotal = [0, 0, 0, 0];
  final Set<int> freeTeaUsed = {};
  int? goldenSteakHost;

  BidGame({int? seed, this.target = targetDefault, this.mecbur = false}) : rng = Random(seed);

  int get firstBidder => (starter + 1) % 4;
  int get minBid => mecbur ? 1 : 0;
  bool get countingDown => phase == Phase.down || phase == Phase.mercy;

  void startRound() {
    if (stage == Stage.matchOver) throw StateError('Match is over');
    round++;
    starter = round == 1 ? rng.nextInt(4) : (_nextStarter ?? starter);
    final deck = fullSet()..shuffle(rng);
    for (var p = 0; p < 4; p++) {
      hands[p] = deck.sublist(p * n, (p + 1) * n);
      sortHand(hands[p]);
      bids[p] = null;
      taken[p] = 0;
      noDoubles[p] = false;
      dblCap[p] = 6;
    }
    trick = [];
    lastTrick = null;
    lastTrickWinner = null;
    played.clear();
    busted.clear();
    hitBy.clear();
    lastBusts = [];
    sep = null;
    _sepBy = null;
    _sepSafe = false;
    freeTeaUsed.clear();
    trickNo = 0;
    turn = firstBidder;
    stage = Stage.bidding;
    goldenSteakHost = null;
    if (phase == Phase.last7) {
      // the score leader treats the whole table to Ramin's golden steak — on the house
      final m = scores.reduce(max);
      final host = [for (var k = 0; k < 4; k++) (starter + k) % 4].firstWhere((p) => scores[p] == m);
      goldenSteakHost = host;
      orders.add(RaminOrder(host, round, RaminItem.qizilSteak, true, 0, true));
    }
  }

  void placeBid(int p, int bid) {
    if (stage != Stage.bidding || p != turn) throw StateError('Not your turn to bid');
    if (bid < minBid || bid > n) throw RangeError('Bid $minBid..$n');
    bids[p] = bid;
    turn = (turn + 1) % 4;
    if (bids.every((b) => b != null)) {
      stage = Stage.playing;
      turn = starter;
    }
  }

  Bone? get lead => trick.isEmpty ? null : trick.first.bone;

  List<Bone> legal(int p) {
    if (stage != Stage.playing || p != turn || sep != null) return const [];
    return legalFor(hands[p], trick);
  }

  /// A play. Returns the trick winner when the trick closes.
  int? playBone(int p, String id) {
    final t = boneFromId(id);
    if (!legal(p).contains(t)) throw StateError('Illegal play $t');
    if (trick.isNotEmpty) {
      final l = trick.first.bone;
      if (l.isDoubleLike && !t.isDoubleLike) noDoubles[p] = true;
      if (l.isRoker && t.isDouble) dblCap[p] = t.a;
    }
    hands[p].remove(t);
    trick.add(TrickPlay(p, t));
    played.add(t);
    if (trick.length < 4) {
      turn = (turn + 1) % 4;
      return null;
    }
    return _closeTrick(trick[winningIndex(trick)].p);
  }

  int _closeTrick(int w) {
    taken[w]++;
    trickNo++;
    lastTrick = trick;
    lastTrickWinner = w;
    trick = [];
    turn = w;
    _checkBusts(w);
    if (hands.every((h) => h.isEmpty)) _endRound();
    return w;
  }

  /// "Vuruldu": the bid can no longer be reached because others took the tricks.
  void _checkBusts(int w) {
    final left = hands[0].length;
    lastBusts = [];
    for (var p = 0; p < 4; p++) {
      final b = bids[p] ?? 0;
      if (b > 0 && !busted.contains(p) && taken[p] + left < b) {
        busted.add(p);
        hitBy[p] = w != p ? w : null;
        lastBusts.add(p);
      }
    }
  }

  /// none | pas | filling | made | over (orange, "yedi") | hit (red, "vuruldu")
  String ringState(int p) {
    final b = bids[p];
    if (b == null) return 'none';
    if (busted.contains(p)) return 'hit';
    if (taken[p] > b) return 'over';
    if (b == 0) return 'pas';
    return taken[p] == b ? 'made' : 'filling';
  }

  // ---------------- Səpmək ----------------
  bool canSep(int p) =>
      stage == Stage.playing && sep == null && turn == p && trick.isEmpty && hands[p].length >= 2 && hands[p].every((t) => t.isDoubleLike);

  /// Every tile stronger than my weakest double is already played (or mine) → golden səp.
  bool sepSafe(int p) {
    if (hands[p].isEmpty) return false;
    final low = hands[p].map(rankOf).reduce(min);
    for (final t in fullSet()) {
      if (rankOf(t) > low && !hands[p].contains(t) && !played.contains(t)) return false;
    }
    return true;
  }

  void startSep(int p) {
    if (!canSep(p)) throw StateError('Səp is not possible');
    final q = List.of(hands[p]);
    sortHand(q);
    sep = SepState(p, sepSafe(p), q);
    _sepBy = p;
    _sepSafe = sep!.safe;
  }

  Bone? get sepCurrent => (sep == null || sep!.queue.isEmpty) ? null : sep!.queue.first;

  Bone? beaterFor(int q, Bone d) {
    final b = hands[q].where((t) => rankOf(t) > rankOf(d)).toList()..sort((x, y) => rankOf(x) - rankOf(y));
    return b.isEmpty ? null : b.first;
  }

  /// Players (in seat order after the səp player) who hold a stronger tile than the current double.
  List<int> sepCandidates() {
    final d = sepCurrent;
    if (d == null) return const [];
    final s = sep!.player;
    return [
      for (var k = 1; k < 4; k++)
        if (beaterFor((s + k) % 4, d) != null) (s + k) % 4
    ];
  }

  /// Resolves one trick of the səp. [hitter] took it with his smallest stronger tile, or null → səp player takes it.
  int sepTrick(int? hitter) {
    final st = sep;
    final d = sepCurrent;
    if (st == null || d == null) throw StateError('No səp in progress');
    if (hitter != null && !sepCandidates().contains(hitter)) throw StateError('Player $hitter cannot hit');
    st.queue.removeAt(0);
    final s = st.player;
    final plays = <TrickPlay>[TrickPlay(s, d)];
    for (var k = 1; k < 4; k++) {
      final q = (s + k) % 4;
      Bone t;
      if (q == hitter) {
        t = beaterFor(q, d)!;
      } else {
        final h = List.of(hands[q])..sort((x, y) => rankOf(x) - rankOf(y));
        final soft = h.where((x) => rankOf(x) <= rankOf(d)).toList();
        t = soft.isNotEmpty ? soft.first : h.first;
      }
      plays.add(TrickPlay(q, t));
    }
    for (final tp in plays) {
      hands[tp.p].remove(tp.bone);
      played.add(tp.bone);
    }
    trick = plays;
    if (hitter != null) st.hits++;
    if (st.queue.isEmpty) sep = null;
    return _closeTrick(hitter ?? s);
  }

  // ---------------- Ramin ----------------
  /// Players with the most points (nobody while everyone is level).
  List<int> get leaders {
    final m = scores.reduce(max);
    if (scores.every((s) => s == m)) return const [];
    return [for (var p = 0; p < 4; p++) if (scores[p] == m) p];
  }

  bool get canOrder => stage != Stage.idle && stage != Stage.matchOver;
  bool freeTea(int p) => canOrder && leaders.contains(p) && !freeTeaUsed.contains(p);

  RaminOrder order(int p, RaminItem item, {bool table = false}) {
    if (!canOrder) throw StateError('Ramin is not serving now');
    final free = item == RaminItem.cay && !table && freeTea(p);
    final cost = free ? 0 : raminPrice(item, table);
    if (free) freeTeaUsed.add(p);
    scores[p] -= cost;
    raminRound[p] += cost;
    raminTotal[p] += cost;
    final o = RaminOrder(p, round, item, table, cost, free);
    orders.add(o);
    return o;
  }

  // ---------------- end of round ----------------
  void _endRound() {
    final deltas = [for (var p = 0; p < 4; p++) scoreRound(n, bids[p]!, taken[p])];
    for (var p = 0; p < 4; p++) {
      scores[p] += deltas[p];
    }
    final nx = nextRoundAfter(phase: phase, n: n, armed: armed, scores: scores, target: target);
    history.add(RoundRecord(round, n, phase, starter, [for (final b in bids) b!], List.of(taken), deltas, List.of(raminRound),
        List.of(scores), nx?.event, nx == null, _sepBy, _sepSafe, Map.of(hitBy)));
    for (var p = 0; p < 4; p++) {
      raminRound[p] = 0;
    }
    _nextStarter = lastTrickWinner;
    if (nx == null) {
      stage = Stage.matchOver;
    } else {
      phase = nx.phase;
      n = nx.n;
      armed = nx.armed;
      stage = Stage.roundOver;
    }
  }

  RoundRecord? get lastRecord => history.isEmpty ? null : history.last;

  /// The loser (unique lowest score) once the match is over.
  int? get loser {
    if (stage != Stage.matchOver) return null;
    final m = scores.reduce(min);
    final l = [for (var p = 0; p < 4; p++) if (scores[p] == m) p];
    return l.length == 1 ? l.first : null;
  }

  /// Seats sorted by score, best first.
  List<int> get standings => [0, 1, 2, 3]..sort((x, y) => scores[y] - scores[x]);
}
