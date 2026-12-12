import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../engine/bidding.dart';
import '../engine/bid_ai.dart';
import '../i18n.dart';
import '../util/web_bridge.dart';

class TStats {
  int matches = 0, rounds = 0, tricks = 0, wraths = 0;
  final List<String> errors = [];
  Map<String, Object> toJson() => {'matches': matches, 'rounds': rounds, 'tricks': tricks, 'wraths': wraths, 'errors': errors};
}

final tstats = TStats();
void publishTStats() => publish('__dominoStats', tstats.toJson());

class TrickController extends ChangeNotifier {
  final bool auto, fast;
  TrickController({this.auto = false, this.fast = false});

  BidGame? game;
  Bot level = Bot.smart;
  List<String>? customNames;
  final _rnd = Random();
  late Advisor advisor = Advisor(_rnd);
  final List<Timer> _timers = [];
  int token = 0;
  int matchId = 0;

  List<TrickPlay> table = []; // кістки на столі (поточна або щойно закрита взятка)
  int? sweepTo; // анімація: взятка летить до гравця
  final Map<int, String> status = {};
  String? toast;
  int toastId = 0;
  String? ramin;
  int raminId = 0;
  bool showResult = false, showScore = false, showMenu = false;
  int? hintBid;
  String? hintTile;
  // «Гнів Раміна»
  int wrathId = 0;
  bool wrathOn = false;
  String wrathWho = '';
  String wrathLine = '';
  final Set<int> _wrathed = {};

  List<String> get names {
    final base = trList('botNames');
    final c = customNames;
    return c == null ? base : [base[0], ...c];
  }

  bool get humanBid => !auto && game?.stage == Stage.bidding && game!.turn == 0 && !wrathOn;
  bool get humanPlay => !auto && game?.stage == Stage.playing && game!.turn == 0 && table.length < 4 && sweepTo == null && !wrathOn;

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

  void startMatch({Bot? lvl, List<String>? botNames, bool demo = false, bool wrathPreview = false}) {
    stop();
    matchId++;
    if (lvl != null) level = lvl;
    customNames = botNames;
    final g = BidGame(_rnd.nextInt(1 << 30));
    if (demo) g.demoJump();
    game = g;
    advisor = Advisor(g.rng, samples: fast ? 10 : 40);
    showResult = false;
    showScore = false;
    showMenu = false;
    wrathOn = false;
    _newRound();
    say(_pick('greet'));
    if (wrathPreview) _later(_ms(1300), () => triggerWrath([1], preview: true));
  }

  void leave() {
    stop();
    matchId++;
    wrathOn = false;
    showMenu = false;
    showResult = false;
    notifyListeners();
  }

  String _pick(String k) {
    final l = trList(k);
    return l[_rnd.nextInt(l.length)];
  }

  void _newRound() {
    final g = game!;
    g.startRound();
    tstats.rounds++;
    publishTStats();
    table = [];
    sweepTo = null;
    status.clear();
    _wrathed.clear();
    hintBid = null;
    hintTile = null;
    showResult = false;
    showToast(tr('roundStart', {'r': g.round, 'n': tilesN(g.n), 'name': names[g.firstSeat]}));
    notifyListeners();
    _later(_ms(900), _step);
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
    if (wrathOn) {
      _later(_ms(400), () {
        if (tok == token) _step();
      });
      return;
    }
    if (g.stage == Stage.roundOver || g.stage == Stage.matchOver) {
      _later(_ms(500), () {
        if (tok == token) _showRoundEnd();
      });
      notifyListeners();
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
        final b = advisor.bid(g, p, p == 0 ? Bot.smart : level);
        _doBid(p, b);
      });
    } else {
      status[p] = tr('thinking');
      notifyListeners();
      _later(fast ? 10 : 550 + _rnd.nextInt(500), () {
        if (tok != token || g != game || g.stage != Stage.playing || g.turn != p) return;
        _doPlay(p, advisor.play(g, p, p == 0 ? Bot.smart : level));
      });
    }
  }

  void _doBid(int p, int b) {
    final g = game!;
    g.placeBid(p, b);
    status.remove(p);
    hintBid = null;
    tone(b == 0 ? 330 : 440 + b * 40.0, .09, type: 'sine', vol: .04);
    notifyListeners();
    _later(_ms(250), _step);
  }

  void humanBidTap(int b) {
    if (!humanBid) return;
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
    hintTile = null;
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
    tstats.tricks++;
    table = List.of(g.lastTrick!);
    notifyListeners();
    _later(_ms(950), () {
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
        _checkBusts();
        notifyListeners();
        _step();
      });
    });
  }

  /// Хто вже не може виконати замовлення — «Гнів Раміна».
  void _checkBusts() {
    final g = game!;
    final left = g.hands[0].length;
    final busted = <int>[];
    for (var p = 0; p < 4; p++) {
      final b = g.bids[p] ?? 0;
      if (b > 0 && !_wrathed.contains(p) && g.taken[p] + left < b) busted.add(p);
    }
    if (busted.isEmpty) return;
    _wrathed.addAll(busted);
    busted.sort((a, b) => a == 0 ? -1 : (b == 0 ? 1 : a - b));
    triggerWrath(busted);
  }

  void triggerWrath(List<int> who, {bool preview = false}) {
    final g = game;
    if (g == null) return;
    final id = ++wrathId;
    tstats.wraths++;
    publishTStats();
    wrathOn = true;
    wrathWho = [
      for (final p in who) tr('wrathWho', {'name': names[p], 'b': g.bids[p] ?? (preview ? 3 : 0)})
    ].join('\n');
    wrathLine = _pick('wrathLines');
    ramin = null;
    wrathSound();
    notifyListeners();
    // окремий таймер: не скасовується stop(), тож гнів ніколи не «зависає»
    Timer(Duration(milliseconds: fast ? 300 : 3400), () {
      if (wrathId != id) return;
      wrathOn = false;
      notifyListeners();
    });
  }

  void hint() {
    final g = game;
    if (g == null) return;
    if (humanBid) {
      final v = advisor.bidValues(g, 0);
      var best = 0;
      for (var b = 1; b < v.length; b++) {
        if (v[b] > v[best] + .01) best = b;
      }
      hintBid = best;
      final ev = v[best];
      say(tr('hintBid', {'b': best == 0 ? tr('pas') : best, 'ev': (ev >= 0 ? '+' : '') + ev.toStringAsFixed(1)}));
    } else if (humanPlay) {
      final id = advisor.bestPlay(g, 0);
      hintTile = id;
      final t = boneFromId(id);
      say(tr('hintPlay', {'t': '[' + t.b.toString() + '|' + t.a.toString() + ']'}));
    }
    notifyListeners();
  }

  void _showRoundEnd() {
    final g = game!;
    if (showResult) return;
    showResult = true;
    final r = g.lastRecord!;
    if (r.triggered) {
      chimeSound();
      showToast(tr('countdown'));
    }
    if (g.stage == Stage.matchOver) {
      tstats.matches++;
      say(_pick(g.winners.contains(0) ? 'win' : 'lose'));
      if (auto) _later(80, () => startMatch());
    } else {
      final d0 = r.deltas[0];
      if (r.bids[0] > 0 && r.taken[0] == r.bids[0]) say(_pick('exact'));
      if (r.bids[0] > 0 && r.taken[0] > r.bids[0]) say(_pick('over'));
      if (d0 > 0 && !r.triggered) tone(660, .12, type: 'sine', vol: .04);
      if (auto) _later(30, nextRound);
    }
    publishTStats();
    notifyListeners();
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
