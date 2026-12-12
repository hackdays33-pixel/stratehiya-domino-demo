// «Стратегія» — рушій «Замовного доміно на взятки» за правилами замовника.
// Чистий Dart без UI: той самий код можна запустити на сервері.
//  • 4 гравці, набір дубль-шість (28 кісток), нова роздача щораунду.
//  • Раунди: ↑ 1→7, далі 7 поки ніхто не має 100+, потім ↓ 7→6→…→1 і кінець.
//  • Замовлення: Пас (0) або 1..N. Взятки: масть ходу = старше число першої кістки.
import 'dart:math';

class Bone {
  final int a, b; // a <= b
  Bone(int x, int y)
      : a = min(x, y),
        b = max(x, y);
  String get id => '$a-$b';
  bool get isDouble => a == b;
  bool has(int v) => a == v || b == v;
  int get high => b;
  int other(int v) => a == v ? b : a;
  @override
  String toString() => '[$b|$a]';
  @override
  bool operator ==(Object o) => o is Bone && o.a == a && o.b == b;
  @override
  int get hashCode => a * 7 + b;
}

List<Bone> fullSet() => [
      for (var a = 0; a <= 6; a++)
        for (var b = a; b <= 6; b++) Bone(a, b)
    ];

Bone boneFromId(String id) {
  final p = id.split('-');
  return Bone(int.parse(p[0]), int.parse(p[1]));
}

enum Phase { up, hold7, down }

enum Stage { idle, bidding, playing, roundOver, matchOver }

/// Очки за взятку в раунді з N кісток: 1 → 30, 2 → 20, 3..7 → 10.
int pointsPerTrick(int n) => n == 1 ? 30 : (n == 2 ? 20 : 10);

/// Точна формула замовника.
///  Пас: 0 взяток → +5, інакше +взяті.
///  Замовлення: рівно → +bid×ціна; недобір → −(bid−taken)×ціна; перебір → +taken.
int scoreRound(int n, int bid, int taken) {
  if (bid == 0) return taken == 0 ? 5 : taken;
  final per = pointsPerTrick(n);
  if (taken == bid) return bid * per;
  if (taken < bid) return -(bid - taken) * per;
  return taken;
}

/// Тип результату для підписів: exact | under | over | pass | passTook
String resultKind(int bid, int taken) {
  if (bid == 0) return taken == 0 ? 'pass' : 'passTook';
  if (taken == bid) return 'exact';
  return taken < bid ? 'under' : 'over';
}

/// Наступний раунд після завершення раунду (phase, n) з максимальним рахунком maxScore.
/// Повертає null, якщо матч завершено.
({Phase phase, int n, bool triggered})? nextRoundAfter(Phase phase, int n, int maxScore) {
  if (phase == Phase.down) {
    if (n <= 1) return null;
    return (phase: Phase.down, n: n - 1, triggered: false);
  }
  if (maxScore >= 100) return (phase: Phase.down, n: 7, triggered: true);
  if (phase == Phase.up && n < 7) return (phase: Phase.up, n: n + 1, triggered: false);
  return (phase: Phase.hold7, n: 7, triggered: false);
}

class TrickPlay {
  final int p;
  final Bone bone;
  TrickPlay(this.p, this.bone);
}

/// Сила кістки у взятці з мастю [suit]: −1 — не в масть (не може виграти),
/// 100 — дубль масті (б'є все), інакше — друге число кістки.
int trickPower(Bone t, int suit) {
  if (!t.has(suit)) return -1;
  if (t.isDouble) return 100;
  return t.other(suit);
}

int leadSuitOf(Bone t) => t.high;

/// Індекс (у списку plays) кістки, що зараз виграє взятку.
int winningIndex(List<TrickPlay> plays) {
  if (plays.isEmpty) return -1;
  final suit = leadSuitOf(plays.first.bone);
  var best = 0;
  var bp = trickPower(plays.first.bone, suit);
  for (var i = 1; i < plays.length; i++) {
    final pw = trickPower(plays[i].bone, suit);
    if (pw > bp) {
      bp = pw;
      best = i;
    }
  }
  return best;
}

List<Bone> legalFor(List<Bone> hand, List<TrickPlay> trick) {
  if (trick.isEmpty) return List.of(hand);
  final suit = leadSuitOf(trick.first.bone);
  final follow = hand.where((t) => t.has(suit)).toList();
  return follow.isEmpty ? List.of(hand) : follow;
}

class RoundRecord {
  final int round, n;
  final Phase phase;
  final List<int> bids, taken, deltas, totals;
  final bool triggered; // після цього раунду стартував зворотний відлік
  final bool last;
  RoundRecord(this.round, this.n, this.phase, this.bids, this.taken, this.deltas, this.totals, this.triggered, this.last);
  Map<String, Object> toJson() => {
        'round': round,
        'n': n,
        'phase': phase.name,
        'bids': bids,
        'taken': taken,
        'deltas': deltas,
        'totals': totals,
        'triggered': triggered,
        'last': last,
      };
}

class BidGame {
  final Random rng;
  final List<int> scores = [0, 0, 0, 0];
  final List<List<Bone>> hands = [[], [], [], []];
  final List<int?> bids = [null, null, null, null];
  final List<int> taken = [0, 0, 0, 0];
  final List<RoundRecord> history = [];
  Phase phase = Phase.up;
  int n = 1;
  int round = 0;
  int dealer = 3; // перший раунд: замовляє і ходить першим гравець 0
  Stage stage = Stage.idle;
  int turn = 0;
  int trickNo = 0;
  List<TrickPlay> trick = [];
  List<TrickPlay>? lastTrick;
  int? lastTrickWinner;
  final List<Bone> played = []; // усі зіграні кістки раунду
  final List<Set<int>> voids = [{}, {}, {}, {}]; // відомо, що масті немає
  int countdownStartRound = 0;

  BidGame([int? seed]) : rng = Random(seed);

  int get firstSeat => (dealer + 1) % 4;
  bool get countingDown => phase == Phase.down;

  void startRound() {
    if (stage == Stage.matchOver) throw StateError('Матч завершено');
    round++;
    dealer = (dealer + 1) % 4;
    final deck = fullSet()..shuffle(rng);
    for (var p = 0; p < 4; p++) {
      hands[p] = deck.sublist(p * n, (p + 1) * n)..sort((x, y) => x.b != y.b ? y.b - x.b : y.a - x.a);
      bids[p] = null;
      taken[p] = 0;
      voids[p].clear();
    }
    trick = [];
    lastTrick = null;
    lastTrickWinner = null;
    played.clear();
    trickNo = 0;
    turn = firstSeat;
    stage = Stage.bidding;
  }

  void placeBid(int p, int bid) {
    if (stage != Stage.bidding || p != turn) throw StateError('Не ваша черга замовляти');
    if (bid < 0 || bid > n) throw RangeError('Замовлення 0..$n');
    bids[p] = bid;
    turn = (turn + 1) % 4;
    if (bids.every((b) => b != null)) {
      stage = Stage.playing;
      turn = firstSeat;
    }
  }

  int? get leadSuit => trick.isEmpty ? null : leadSuitOf(trick.first.bone);

  List<Bone> legal(int p) {
    if (stage != Stage.playing || p != turn) return const [];
    return legalFor(hands[p], trick);
  }

  /// Хід. Повертає переможця взятки, якщо взятку закрито.
  int? playBone(int p, String id) {
    final t = boneFromId(id);
    if (!legal(p).contains(t)) throw StateError('Недозволений хід $t');
    hands[p].remove(t);
    if (trick.isNotEmpty && !t.has(leadSuit!)) voids[p].add(leadSuit!);
    trick.add(TrickPlay(p, t));
    played.add(t);
    if (trick.length < 4) {
      turn = (turn + 1) % 4;
      return null;
    }
    final w = trick[winningIndex(trick)].p;
    taken[w]++;
    trickNo++;
    lastTrick = trick;
    lastTrickWinner = w;
    trick = [];
    turn = w;
    if (hands.every((h) => h.isEmpty)) _endRound();
    return w;
  }

  void _endRound() {
    final deltas = [for (var p = 0; p < 4; p++) scoreRound(n, bids[p]!, taken[p])];
    for (var p = 0; p < 4; p++) {
      scores[p] += deltas[p];
    }
    final maxS = scores.reduce(max);
    final nx = nextRoundAfter(phase, n, maxS);
    history.add(RoundRecord(round, n, phase, [for (final b in bids) b!], List.of(taken), deltas, List.of(scores),
        nx?.triggered ?? false, nx == null));
    if (nx == null) {
      stage = Stage.matchOver;
    } else {
      if (nx.triggered) countdownStartRound = round + 1;
      phase = nx.phase;
      n = nx.n;
      stage = Stage.roundOver;
    }
  }

  RoundRecord? get lastRecord => history.isEmpty ? null : history.last;

  List<int> get winners {
    final m = scores.reduce(max);
    return [for (var p = 0; p < 4; p++) if (scores[p] == m) p];
  }

  /// Демо-помічник: одразу до 7 кісток і ~95 очок, щоб перевірити зворотний відлік.
  void demoJump() {
    scores.setAll(0, [95, 82, 74, 61]);
    phase = Phase.hold7;
    n = 7;
    round = 9;
    history.clear();
    stage = Stage.roundOver;
  }
}
