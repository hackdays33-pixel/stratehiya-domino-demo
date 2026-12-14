import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../engine/bidding.dart';
import '../engine/bid_ai.dart';
import '../i18n.dart';
import '../util/web_bridge.dart';

/// Counters published to window.__dominoStats — only in QA mode (?qa=1).
class TStats {
  int matches = 0, rounds = 0, tricks = 0, wraths = 0, seps = 0, orders = 0;
  final List<String> errors = [];
  Map<String, Object> toJson() =>
      {'matches': matches, 'rounds': rounds, 'tricks': tricks, 'wraths': wraths, 'seps': seps, 'orders': orders, 'errors': errors};
}

final tstats = TStats();
bool qaMode = false;
void publishTStats() {
  if (qaMode) publish('__dominoStats', tstats.toJson());
}

/// An order Ramin is carrying to the table right now.
class Served {
  final int id, seat;
  final RaminItem item;
  Served(this.id, this.seat, this.item);
}

class TrickController extends ChangeNotifier {
  final bool auto, fast;
  TrickController({this.auto = false, this.fast = false});

  BidGame? game;
  Bot level = Bot.smart;
  int target = targetDefault;
  bool mecbur = false;
  final _rnd = Random();
  late Advisor advisor = Advisor(_rnd);
  final List<Timer> _timers = [];
  int token = 0;
  int matchId = 0;

  List<TrickPlay> table = [];
  int? sweepTo;
  final Map<int, String> status = {};
  final Map<int, String> quip = {}; // bots' joke lines
  String? toast;
  int toastId = 0;
  String? ramin;
  int raminId = 0;
  bool showResult = false, showScore = false, showMenu = false, showOrder = false;
  // Raminin qəzəbi
  int wrathId = 0;
  bool wrathOn = false;
  String wrathWho = '';
  String wrathLine = '';
  // spectators
  int? specWho;
  String? specLine;
  int specId = 0;
  final Map<int, int> _behindSaid = {};
  // Ramin's service
  final List<Served> served = [];
  int _servedId = 0;
  bool biteOn = false;
  // səp: a human decision is pending
  ({List<int> cands, int i})? sepAsk;
  bool sepFlash = false;

  /// QA only (?qa=1&rig=sep): the first 3-tile round deals you Roker + 6:6 + 5:5 and you lead — a golden səp.
  String? rig;
  bool _rigged = false;

  List<String> get names => trList('botNames');

  bool get _busy => wrathOn || sepAsk != null;
  bool get humanBid => !auto && game?.stage == Stage.bidding && game!.turn == 0 && !_busy;
  bool get humanPlay =>
      !auto && game?.stage == Stage.playing && game!.sep == null && game!.turn == 0 && table.length < 4 && sweepTo == null && !_busy;
  bool get humanCanSep => humanPlay && game!.canSep(0);

  void _later(int ms, void Function() fn) {
    late Timer t;
    t = Timer(Duration(milliseconds: ms), () {
      _timers.remove(t);
      try {
        fn();
      } catch (e, st) {
        tstats.errors.add('$e\n$st');
        consoleError('$e');
        publishTStats();
      }
    });
    _timers.add(t);
  }

  int _ms(int normal) => fast ? max(10, normal ~/ 25) : normal;

  void stop() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    token++;
  }

  void startMatch() {
    stop();
    matchId++;
    final g = BidGame(seed: _rnd.nextInt(1 << 30), target: target, mecbur: mecbur);
    game = g;
    advisor = Advisor(g.rng, samples: fast ? 10 : 40);
    showResult = showScore = showMenu = showOrder = false;
    wrathOn = false;
    sepAsk = null;
    served.clear();
    quip.clear();
    specLine = null;
    _behindSaid.clear();
    _newRound();
    say(_pick('greet'));
  }

  void leave() {
    stop();
    matchId++;
    wrathOn = false;
    sepAsk = null;
    showMenu = showResult = showOrder = false;
    notifyListeners();
  }

  String _pick(String k) {
    final l = trList(k);
    return l[_rnd.nextInt(l.length)];
  }

  void _newRound() {
    final g = game!;
    g.startRound();
    if ((rig == 'sep' || rig == 'sepask') && g.n == 3 && !_rigged) _rigSep(g);
    tstats.rounds++;
    publishTStats();
    table = [];
    sweepTo = null;
    status.clear();
    sepAsk = null;
    showResult = false;
    if (g.phase == Phase.last7) {
      showToast(tr('last7Start'));
      _goldenSteak();
    } else {
      showToast(tr('roundStart', {'r': g.round, 'n': tilesN(g.n), 'name': names[g.starter]}));
    }
    _botOrders();
    notifyListeners();
    _later(_ms(900), _step);
  }

  void _rigSep(BidGame g) {
    _rigged = true;
    if (rig == 'sepask') {
      // QA: Elvin leads with only doubles and səps; you hold 6:6; the Roker is out of the deal
      _rigHand(g, 1, [Bone(5, 5), Bone(4, 4), Bone(3, 3)]);
      _rigHand(g, 0, [Bone(6, 6)]);
      final dealt = {for (final h in g.hands) ...h};
      final spare = fullSet().firstWhere((t) => !dealt.contains(t) && !t.isDoubleLike);
      for (final h in g.hands) {
        final i = h.indexOf(Bone(1, 0));
        if (i >= 0) h[i] = spare;
      }
      g.starter = 1;
      g.turn = 2;
    } else {
      _rigHand(g, 0, [Bone(1, 0), Bone(6, 6), Bone(5, 5)]);
      g.starter = 0;
      g.turn = 1;
    }
    for (final h in g.hands) {
      sortHand(h);
    }
  }

  void _rigHand(BidGame g, int seat, List<Bone> wants) {
    for (final want in wants) {
      if (g.hands[seat].contains(want)) continue;
      final give = g.hands[seat].firstWhere((t) => !wants.contains(t));
      final i = g.hands[seat].indexOf(give);
      for (var q = 0; q < 4; q++) {
        final j = g.hands[q].indexOf(want);
        if (j >= 0) g.hands[q][j] = give;
      }
      g.hands[seat][i] = want;
    }
  }

  void nextRound() {
    final g = game;
    if (g == null || g.stage != Stage.roundOver) return;
    stop();
    _newRound();
  }

  void _step() {
    final g = game!;
    final tok = ++token;
    if (_busy) {
      if (wrathOn) {
        _later(_ms(400), () {
          if (tok == token) _step();
        });
      }
      notifyListeners();
      return;
    }
    if (g.stage == Stage.roundOver || g.stage == Stage.matchOver) {
      _later(_ms(500), () {
        if (tok == token) _showRoundEnd();
      });
      notifyListeners();
      return;
    }
    if (g.sep != null) {
      _later(_ms(700), () {
        if (tok == token) _sepResolve(g.sepCandidates(), 0);
      });
      return;
    }
    final p = g.turn;
    if (p == 0 && !auto) {
      notifyListeners();
      return;
    }
    if (g.stage == Stage.bidding) {
      status[p] = tr('bidding');
      notifyListeners();
      _later(fast ? 10 : 650 + _rnd.nextInt(600), () {
        if (tok != token || g != game || g.stage != Stage.bidding || g.turn != p) return;
        _doBid(p, advisor.bid(g, p, p == 0 ? Bot.smart : level));
      });
    } else {
      status[p] = tr('thinking');
      notifyListeners();
      _later(fast ? 10 : 550 + _rnd.nextInt(500), () {
        if (tok != token || g != game || g.stage != Stage.playing || g.turn != p) return;
        if (advisor.wantSep(g, p) || (rig == 'sepask' && g.canSep(p))) return _startSep(p);
        _doPlay(p, advisor.play(g, p, p == 0 ? Bot.smart : level));
      });
    }
  }

  void _doBid(int p, int b) {
    final g = game!;
    g.placeBid(p, b);
    status.remove(p);
    tone(b == 0 ? 330 : 440 + b * 40.0, .09, type: 'sine', vol: .04);
    notifyListeners();
    _later(_ms(250), _step);
  }

  void humanBidTap(int b) {
    if (!humanBid || b < game!.minBid) return;
    token++;
    clickSound();
    _doBid(0, b);
  }

  void tapHandTile(String id) {
    final g = game;
    if (g == null || !humanPlay) return;
    if (!g.legal(0).any((t) => t.id == id)) {
      showToast(tr('notLegal'));
      tone(140, .12, type: 'sawtooth', vol: .025);
      notifyListeners();
      return;
    }
    token++;
    _doPlay(0, id);
  }

  void _doPlay(int p, String id) {
    final g = game!;
    final w = g.playBone(p, id);
    status.remove(p);
    clackSound();
    if (w == null) {
      table = List.of(g.trick);
      notifyListeners();
      _later(_ms(380), _step);
      return;
    }
    _trickClosed(w, null);
  }

  void _trickClosed(int w, int? hitter) {
    final g = game!;
    tstats.tricks++;
    table = List.of(g.lastTrick!);
    final busts = List.of(g.lastBusts);
    notifyListeners();
    _later(_ms(hitter != null ? 1300 : 950), () {
      sweepTo = w;
      if (w == 0) {
        winTrickSound();
        showToast(tr('youTook'));
      } else {
        showToast(tr('trickWon', {'name': names[w]}));
      }
      notifyListeners();
      _later(_ms(520), () {
        table = [];
        sweepTo = null;
        if (busts.isNotEmpty) _onBusts(busts);
        notifyListeners();
        _step();
      });
    });
  }

  // ---------------- vurmaq: Raminin qəzəbi + spectators + bot jokes ----------------
  void _onBusts(List<int> busts) {
    final g = game!;
    busts.sort((a, b) => a == 0 ? -1 : (b == 0 ? 1 : a - b));
    final v = busts.first;
    final h = g.hitBy[v];
    if (h != null && h != 0) _quip(h, 'quipHit', {'name': names[v]});
    for (final p in busts) {
      if (p != 0) _quip(p, 'quipSad', {});
    }
    _later(_ms(3600), () => spectate(h == null ? 'specMiss' : 'specHit', {'name': names[v], 'hitter': h == null ? '' : names[h]}));
    triggerWrath(busts);
  }

  void triggerWrath(List<int> who) {
    final g = game;
    if (g == null) return;
    final id = ++wrathId;
    tstats.wraths++;
    publishTStats();
    wrathOn = true;
    wrathWho = [for (final p in who) tr(g.hitBy[p] != null ? 'wrathWhoHit' : 'wrathWho', {'name': names[p], 'b': g.bids[p] ?? 0, 'hitter': g.hitBy[p] == null ? '' : names[g.hitBy[p]!]})].join('\n');
    wrathLine = _pick('wrathLines');
    ramin = null;
    wrathSound();
    notifyListeners();
    // separate timer: not cancelled by stop(), so the wrath never hangs
    Timer(Duration(milliseconds: fast ? 300 : 3400), () {
      if (wrathId != id) return;
      wrathOn = false;
      notifyListeners();
    });
  }

  void _quip(int p, String key, Map<String, Object> args) {
    if (p == 0) return;
    final l = trList(key);
    var s = l[_rnd.nextInt(l.length)];
    args.forEach((k, v) => s = s.replaceAll('{' + k + '}', v.toString()));
    quip[p] = s;
    notifyListeners();
    Timer(Duration(milliseconds: fast ? 300 : 3200), () {
      if (quip[p] == s) {
        quip.remove(p);
        notifyListeners();
      }
    });
  }

  /// One of the six table guests says something (Mehdi əmi, Edik, Pele, Xudu, Şamil, Meqi).
  void spectate(String key, Map<String, Object> args) {
    final l = trList(key);
    var s = l[_rnd.nextInt(l.length)];
    args.forEach((k, v) => s = s.replaceAll('{' + k + '}', v.toString()));
    specWho = _rnd.nextInt(6);
    specLine = s;
    final id = ++specId;
    notifyListeners();
    Timer(Duration(milliseconds: fast ? 400 : 4200), () {
      if (specId == id) {
        specLine = null;
        notifyListeners();
      }
    });
  }

  // ---------------- Səpmək ----------------
  void humanSep() {
    if (!humanCanSep) return;
    token++;
    clickSound();
    _startSep(0);
  }

  void _startSep(int p) {
    final g = game!;
    g.startSep(p);
    status.remove(p);
    tstats.seps++;
    publishTStats();
    final safe = g.sep!.safe;
    sepFlash = true;
    chimeSound();
    showToast(tr(safe ? 'sepGolden' : 'sepRisky', {'name': names[p]}));
    if (p != 0) _quip(p, safe ? 'quipSepGold' : 'quipSep', {});
    notifyListeners();
    Timer(Duration(milliseconds: fast ? 200 : 1600), () {
      sepFlash = false;
      notifyListeners();
    });
    _later(_ms(1100), () => _sepResolve(g.sepCandidates(), 0));
  }

  /// Asks the players with a stronger tile, in seat order, whether they hit.
  void _sepResolve(List<int> cands, int i) {
    final g = game!;
    if (g.sep == null) return _step();
    if (i >= cands.length) return _sepPlay(null);
    final q = cands[i];
    if (q == 0 && !auto) {
      sepAsk = (cands: cands, i: i);
      notifyListeners();
      return;
    }
    if (advisor.wantHit(g, q)) return _sepPlay(q);
    _sepResolve(cands, i + 1);
  }

  void humanSepAnswer(bool hit) {
    final a = sepAsk;
    if (a == null) return;
    sepAsk = null;
    clickSound();
    if (hit) {
      _sepPlay(0);
    } else {
      notifyListeners();
      _sepResolve(a.cands, a.i + 1);
    }
  }

  void _sepPlay(int? hitter) {
    final g = game!;
    final s = g.sep!.player;
    final w = g.sepTrick(hitter);
    clackSound();
    if (hitter != null) {
      showToast(tr('sepHit', {'name': names[hitter], 'who': names[s]}));
      _quip(hitter, 'quipHit', {'name': names[s]});
    }
    _trickClosed(w, hitter);
  }

  // ---------------- Ramin ----------------
  void openOrder() {
    if (game?.canOrder != true) return;
    clickSound();
    showOrder = true;
    notifyListeners();
  }

  void orderRamin(RaminItem item, bool tableWide) {
    final g = game;
    if (g == null || !g.canOrder) return;
    final o = g.order(0, item, table: tableWide);
    showOrder = false;
    _serve(o);
    say(tr(o.free ? 'servedFreeYou' : (tableWide ? 'servedTableYou' : 'servedSelfYou'), {'item': tr('item_' + item.name), 'p': o.cost}));
    notifyListeners();
  }

  void _serve(RaminOrder o) {
    tstats.orders++;
    publishTStats();
    tone(880, .08, type: 'sine', vol: .035);
    final seats = o.table ? [0, 1, 2, 3] : [o.p];
    final ids = <int>[];
    for (final s in seats) {
      final id = ++_servedId;
      ids.add(id);
      served.add(Served(id, s, o.item));
    }
    Timer(Duration(milliseconds: fast ? 400 : 5200), () {
      served.removeWhere((x) => ids.contains(x.id));
      notifyListeners();
    });
  }

  void _botOrders() {
    final g = game!;
    if (g.phase == Phase.last7) return;
    for (var p = 1; p < 4; p++) {
      final free = g.freeTea(p);
      if (free ? _rnd.nextInt(100) < 35 : (_rnd.nextInt(100) < 7 && g.scores[p] > 25)) {
        final item = free ? RaminItem.cay : [RaminItem.cay, RaminItem.cay, RaminItem.siqaret, RaminItem.corba, RaminItem.viski][_rnd.nextInt(5)];
        final tableWide = !free && _rnd.nextInt(5) == 0;
        _later(_ms(1500 + _rnd.nextInt(5000)), () {
          if (game != g || !g.canOrder) return;
          final o = g.order(p, item, table: tableWide);
          _serve(o);
          say(tr(o.free ? 'servedFree' : (tableWide ? 'servedTable' : 'servedSelf'), {'item': tr('item_' + item.name), 'name': names[p], 'p': o.cost}));
          notifyListeners();
        });
      }
    }
  }

  void _goldenSteak() {
    final g = game!;
    final h = g.goldenSteakHost;
    if (h == null) return;
    _serve(g.orders.last);
    biteOn = true;
    say(tr('goldenSteak', {'name': names[h]}));
    Timer(Duration(milliseconds: fast ? 300 : 3200), () {
      biteOn = false;
      notifyListeners();
    });
  }

  // ---------------- end of round ----------------
  void _showRoundEnd() {
    final g = game!;
    if (showResult) return;
    showResult = true;
    final r = g.lastRecord!;
    if (r.event == 'last7' || r.event == 'armed' || r.event == 'mercy') chimeSound();
    if (g.stage == Stage.matchOver) {
      tstats.matches++;
      say(_pick(g.loser == 0 ? 'lose' : 'win'));
      if (auto) _later(80, startMatch);
    } else {
      if (r.bids[0] > 0 && r.taken[0] == r.bids[0]) say(_pick('exact'));
      if (r.bids[0] > 0 && r.taken[0] > r.bids[0]) say(_pick('over'));
      for (var p = 1; p < 4; p++) {
        if (r.bids[p] > 0 && r.taken[p] == r.bids[p] && _rnd.nextInt(3) == 0) _quip(p, 'quipExact', {});
      }
      _commentRound(r);
      if (auto) _later(30, nextRound);
    }
    publishTStats();
    notifyListeners();
  }

  void _commentRound(RoundRecord r) {
    final g = game!;
    final lead = g.scores.reduce(max);
    for (final p in [0, 1, 2, 3]..shuffle(_rnd)) {
      if (lead - g.scores[p] >= 60 && (g.round - (_behindSaid[p] ?? -9)) >= 4) {
        _behindSaid[p] = g.round;
        spectate('specBehind', {'name': names[p]});
        return;
      }
    }
    final miss = [for (var p = 0; p < 4; p++) if (r.bids[p] > 0 && r.taken[p] < r.bids[p] && !r.hits.containsKey(p)) p];
    if (miss.isNotEmpty) spectate('specMiss', {'name': names[miss.first]});
  }

  void say(String text) {
    ramin = text;
    final id = ++raminId;
    notifyListeners();
    Timer(Duration(milliseconds: fast ? 400 : 3600), () {
      if (raminId == id) {
        ramin = null;
        notifyListeners();
      }
    });
  }

  void showToast(String text) {
    toast = text;
    final id = ++toastId;
    Timer(Duration(milliseconds: fast ? 300 : 2000), () {
      if (toastId == id) {
        toast = null;
        notifyListeners();
      }
    });
  }

  String phaseLabel(Phase p) => tr('phase_' + p.name);
}
