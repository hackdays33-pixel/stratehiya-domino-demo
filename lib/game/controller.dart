import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../engine/rules.dart' as r;
import '../engine/rules.dart' show MatchState, Tile, Move, GameMode, DealType, RulesConfig, Status;
import '../engine/ai.dart';
import '../ui/characters.dart';
import '../util/web_bridge.dart';

class Settings {
  GameMode mode;
  int target;
  BotLevel level;
  DealType deal;
  int bet;
  bool lastSeven;
  Settings({this.mode = GameMode.standard, this.target = 101, this.level = BotLevel.smart, this.deal = DealType.safe, this.bet = 50, this.lastSeven = true});
  Settings copy() => Settings(mode: mode, target: target, level: level, deal: deal, bet: bet, lastSeven: lastSeven);
  RulesConfig toConfig() => RulesConfig(mode: mode, targetScore: target, dealType: deal, lastSeven: lastSeven);
}

const modeNames = {GameMode.standard: 'Стандарт', GameMode.mandatory: "Обов'язковий", GameMode.teams: '2 на 2'};

class Selection {
  final Tile tile;
  final List<String> sides;
  Selection(this.tile, this.sides);
}

class Stats {
  int matches = 0, rounds = 0, moves = 0;
  final List<String> errors = [];
  Map<String, Object> toJson() => {'matches': matches, 'rounds': rounds, 'moves': moves, 'errors': errors};
}

final stats = Stats();
void publishStats() => publish('__dominoStats', stats.toJson());

class GameController extends ChangeNotifier {
  final bool auto, fast;
  GameController({this.auto = false, this.fast = false});

  static const turnSeconds = 20;
  MatchState? state;
  List<String> names = const ['Ви', 'Андрій', 'Марта', 'Богдан'];
  Settings settings = Settings();
  Selection? selected;
  Move? hintMove;
  int boardVersion = 0;
  int turnToken = 0;
  final List<Timer> _timers = [];
  Timer? _tick;
  double timeLeft = turnSeconds.toDouble();
  bool timerOn = false;
  String? toast;
  int toastId = 0;
  String? ramin;
  int raminId = 0;
  final Map<int, String> status = {};
  int reactSeq = 0, reactIndex = 0;
  IconData reactIcon = Icons.favorite;
  bool showResult = false;
  bool showExit = false;
  int wallet = readWallet();
  int? lastPayout;
  int matchId = 0;
  final _rnd = Random();

  bool get humanTurn => state != null && state!.status == Status.playing && state!.turn == 0 && !auto;

  void _later(int ms, void Function() fn) {
    late Timer t;
    t = Timer(Duration(milliseconds: ms), () {
      _timers.remove(t);
      try {
        fn();
      } catch (e, st) {
        stats.errors.add('$e\n$st');
        consoleError('$e');
        publishStats();
      }
    });
    _timers.add(t);
  }

  void stopTimers() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    _tick?.cancel();
    _tick = null;
    timerOn = false;
  }

  void startMatch(Settings s, {List<String>? botNames}) {
    stopTimers();
    matchId++;
    settings = s.copy();
    names = ['Ви', ...(botNames ?? const ['Андрій', 'Марта', 'Богдан'])];
    state = r.createMatch(settings.toConfig(), names, [false, true, true, true], seed: _rnd.nextInt(1 << 30));
    showResult = false;
    showExit = false;
    lastPayout = null;
    _newRound();
    say(raminLine('greet'));
  }

  void leave() {
    stopTimers();
    matchId++;
    turnToken++;
    showExit = false;
    showResult = false;
    notifyListeners();
  }

  void _newRound() {
    turnToken++;
    r.startRound(state!);
    stats.rounds++;
    publishStats();
    selected = null;
    hintMove = null;
    status.clear();
    showResult = false;
    boardVersion++;
    final s = state!;
    if (s.redeals > 0) {
      showToast('Безпечна роздача: перероздано ${s.redeals} раз(и)');
    } else if (s.forcedOpening != null) {
      showToast('${names[s.turn]} починає з дубля ${s.forcedOpening!.replaceAll('-', ':')}');
    } else {
      showToast('Раунд ${s.round}: починає ${names[s.turn]}');
    }
    notifyListeners();
    _later(fast ? 30 : 900, _nextTurn);
  }

  void nextRound() {
    if (state == null || state!.status != Status.roundOver) return;
    _newRound();
  }

  void _nextTurn() {
    final s = state!;
    final tok = ++turnToken;
    _tick?.cancel();
    timerOn = false;
    if (s.status == Status.roundOver || s.status == Status.matchOver) {
      _later(fast ? 30 : 750, () {
        if (tok != turnToken) return;
        _showRoundEnd();
      });
      notifyListeners();
      return;
    }
    final p = s.turn;
    final moves = r.legalMoves(s, p);
    if (moves.isEmpty) {
      notifyListeners();
      _later(fast ? 20 : (p == 0 ? 900 : 800), () {
        if (tok != turnToken || s != state || s.turn != p || s.status != Status.playing) return;
        turnToken++;
        r.pass(s, p);
        final pen = s.lastMove!.penalty;
        status[p] = pen > 0 ? 'пас −$pen' : 'пас';
        showToast((p == 0 ? 'Ви пропускаєте хід' : '${names[p]}: пас') + (pen > 0 ? ' (−$pen очок)' : ''));
        if (_rnd.nextDouble() < .35) say(raminLine('pass'));
        tone(240, .1, type: 'sine', vol: .04);
        _afterAction();
      });
      return;
    }
    if (p == 0 && !auto) {
      _startHumanTimer();
      notifyListeners();
      return;
    }
    status[p] = 'думає…';
    notifyListeners();
    final level = p == 0 ? BotLevel.smart : settings.level;
    _later(fast ? 15 : 650 + _rnd.nextInt(650), () {
      if (tok != turnToken || s != state || s.turn != p || s.status != Status.playing) return;
      final mv = chooseMove(s, p, level, _rnd);
      if (mv == null) return;
      turnToken++;
      _doPlay(p, mv.tileId, mv.side);
    });
  }

  void _startHumanTimer() {
    final deadline = DateTime.now().add(const Duration(seconds: turnSeconds));
    timerOn = true;
    timeLeft = turnSeconds.toDouble();
    final mid = matchId;
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(milliseconds: 200), (t) {
      final s = state;
      if (mid != matchId || s == null || s.turn != 0 || s.status != Status.playing) {
        t.cancel();
        return;
      }
      timeLeft = max(0, deadline.difference(DateTime.now()).inMilliseconds / 1000);
      if (timeLeft <= 0) {
        t.cancel();
        final mv = chooseMove(s, 0, BotLevel.easy, _rnd);
        showToast('Час вийшов: хід зроблено автоматично');
        if (mv != null) humanPlay(mv.tileId, mv.side);
      }
      notifyListeners();
    });
  }

  // ---------- Дії гравця ----------
  void tapHandTile(Tile t) {
    final s = state;
    if (s == null || !humanTurn) return;
    final moves = r.legalMoves(s, 0).where((m) => m.tileId == t.id).toList();
    if (moves.isEmpty) {
      showToast('Ця кістка не підходить');
      tone(140, .12, type: 'sawtooth', vol: .025);
      return;
    }
    if (selected?.tile.id == t.id) {
      selected = null;
      boardVersion++;
      notifyListeners();
      return;
    }
    if (moves.length == 1) {
      humanPlay(t.id, moves.first.side);
      return;
    }
    selected = Selection(t, [for (final m in moves) m.side]);
    boardVersion++;
    clickSound();
    showToast('Оберіть кінець: торкніться підсвіченого місця');
    notifyListeners();
  }

  void chooseSide(String side) {
    final sel = selected;
    if (sel == null) return;
    humanPlay(sel.tile.id, side);
  }

  void humanPlay(String id, String side) {
    final s = state;
    if (s == null || s.turn != 0 || s.status != Status.playing) return;
    if (!r.legalMoves(s, 0).contains(Move(id, side))) return;
    turnToken++;
    _tick?.cancel();
    timerOn = false;
    selected = null;
    hintMove = null;
    _doPlay(0, id, side);
  }

  void hint() {
    final s = state;
    if (s == null || !humanTurn) return;
    final mv = chooseMove(s, 0, BotLevel.smart, _rnd);
    if (mv == null) return;
    final cost = r.chargeHint(s, 0);
    hintMove = mv;
    say(raminLine('hint') + (cost > 0 ? ' (−$cost очок)' : ''));
    notifyListeners();
  }

  void _doPlay(int p, String id, String side) {
    final s = state!;
    r.play(s, p, id, side);
    stats.moves++;
    status.remove(p);
    boardVersion++;
    clackSound();
    final lm = s.lastMove!;
    if (lm.isDouble && _rnd.nextDouble() < .6) {
      say(raminLine('double'));
    } else if (p == 0 && _rnd.nextDouble() < .18) {
      say(raminLine('good'));
    }
    if (_rnd.nextDouble() < .22) react();
    _afterAction();
  }

  void _afterAction() {
    final s = state!;
    if (s.status != Status.playing) {
      final rr = s.roundResult!;
      say(raminLine(rr.note == 'lastSeven' ? 'lastSeven' : rr.kind == 'domino' ? 'domino' : 'blocked'));
      if (rr.kind == 'domino') react(icon: Icons.thumb_up);
    }
    notifyListeners();
    _later(fast ? 10 : 420, _nextTurn);
  }

  void _showRoundEnd() {
    final s = state!;
    if (showResult) return;
    showResult = true;
    if (s.status == Status.matchOver) {
      stats.matches++;
      final won = s.winnerSide == 0;
      final payout = s.config.teams ? settings.bet : settings.bet * 3;
      lastPayout = won ? payout : -settings.bet;
      wallet = max(0, wallet + lastPayout!);
      writeWallet(wallet);
      say(raminLine(won ? 'win' : 'lose'));
      if (auto) _later(60, () => startMatch(settings));
    } else if (auto) {
      _later(30, _newRound);
    }
    publishStats();
    notifyListeners();
  }

  // ---------- Рамін, глядачі, тости ----------
  void say(String text) {
    ramin = text;
    final id = ++raminId;
    notifyListeners();
    Timer(Duration(milliseconds: fast ? 400 : 3400), () {
      if (raminId == id) {
        ramin = null;
        notifyListeners();
      }
    });
  }

  void showToast(String text) {
    toast = text;
    final id = ++toastId;
    Timer(Duration(milliseconds: fast ? 300 : 1900), () {
      if (toastId == id) {
        toast = null;
        notifyListeners();
      }
    });
  }

  void react({IconData? icon}) {
    reactSeq++;
    reactIndex = _rnd.nextInt(3);
    const icons = [Icons.favorite, Icons.local_fire_department, Icons.thumb_up, Icons.star, Icons.celebration];
    reactIcon = icon ?? icons[_rnd.nextInt(icons.length)];
  }

  String sideLabel(int sd) {
    final s = state!;
    if (s.config.teams) return sd == 0 ? 'Ваша команда' : 'Суперники';
    return sd == 0 ? 'Ви' : names[sd];
  }
}
