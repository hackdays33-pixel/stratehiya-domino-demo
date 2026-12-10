/*
 * «Стратегія» — рушій правил доміно (демо-концепт).
 * Чистий модуль без DOM: однаково працює в браузері і на сервері (Node.js).
 * У повній версії саме цей модуль виконується на авторитетному ігровому сервері.
 * Усі спецправила винесені в CONFIG і налаштовуються під правила замовника.
 */
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory();
  else root.DominoRules = factory();
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  var DEFAULT_CONFIG = {
    mode: 'standard',          // 'standard' | 'mandatory' | 'teams'
    targetScore: 101,          // ціль матчу
    handSize: 7,
    maxPip: 6,                 // дубль-шість (28 кісток)
    dealType: 'safe',          // 'safe' | 'risky'  (заглушка, налаштовується)
    safeRedealDoubles: 5,      // безпечна роздача: перероздати, якщо в когось ≥5 дублів
    riskyMultiplier: 2,        // ризикована роздача: без перероздачі, очки раунду ×2
    lastSeven: true,           // правило «останніх семи» (заглушка, налаштовується)
    lastSevenThreshold: 7,     // коли до цілі ≤7 очок — раунд треба закрити «доміно», «риба» не зараховується
    passPenalty: 0,            // штраф за пропуск ходу
    mandatoryDoubles: false,   // обов'язковий хід дублем, якщо він підходить
    blockedScoring: 'opponents', // 'opponents' — сума очок суперників; 'difference' — різниця
    roundTo5: false,           // округлення очок раунду до 5
    hintCost: 5                // мінус очок за підказку офіціанта Раміна
  };

  var MODE_PRESETS = {
    standard: { teams: false },
    mandatory: { teams: false, passPenalty: 5, mandatoryDoubles: true },
    teams: { teams: true }
  };

  function makeConfig(over) {
    over = over || {};
    var mode = over.mode || 'standard';
    var cfg = {};
    var k;
    for (k in DEFAULT_CONFIG) cfg[k] = DEFAULT_CONFIG[k];
    var preset = MODE_PRESETS[mode] || MODE_PRESETS.standard;
    for (k in preset) cfg[k] = preset[k];
    for (k in over) if (over[k] !== undefined) cfg[k] = over[k];
    cfg.mode = mode;
    cfg.teams = mode === 'teams';
    return cfg;
  }

  // ---- RNG (детермінований, щоб сервер міг відтворити роздачу) ----
  function mulberry32(seed) {
    var a = seed >>> 0;
    return function () {
      a = (a + 0x6D2B79F5) >>> 0;
      var t = a;
      t = Math.imul(t ^ (t >>> 15), t | 1);
      t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }

  // ---- Кістки ----
  function tileId(a, b) { return Math.min(a, b) + '-' + Math.max(a, b); }
  function makeTile(a, b) { var lo = Math.min(a, b), hi = Math.max(a, b); return { id: lo + '-' + hi, a: lo, b: hi }; }
  function isDouble(t) { return t.a === t.b; }
  function pips(t) { return t.a + t.b; }
  function handPips(hand) { var s = 0; for (var i = 0; i < hand.length; i++) s += pips(hand[i]); return s; }
  function hasValue(t, v) { return t.a === v || t.b === v; }

  function buildDeck(maxPip) {
    var d = [];
    for (var a = 0; a <= maxPip; a++) for (var b = a; b <= maxPip; b++) d.push(makeTile(a, b));
    return d;
  }
  function shuffle(arr, rng) {
    for (var i = arr.length - 1; i > 0; i--) {
      var j = Math.floor(rng() * (i + 1));
      var t = arr[i]; arr[i] = arr[j]; arr[j] = t;
    }
    return arr;
  }

  // ---- Сторони (гравець або команда) ----
  function sideOf(state, p) { return state.config.teams ? p % 2 : p; }
  function sideMembers(state, s) { return state.config.teams ? [s, s + 2] : [s]; }
  function sideCount(state) { return state.config.teams ? 2 : 4; }

  // ---- Матч ----
  function createMatch(configOver, playerDefs, seed) {
    var cfg = makeConfig(configOver);
    var players = [];
    for (var i = 0; i < 4; i++) {
      var d = (playerDefs && playerDefs[i]) || {};
      players.push({ index: i, name: d.name || ('Гравець ' + (i + 1)), isBot: !!d.isBot, hand: [], noValues: {} });
    }
    var state = {
      config: cfg,
      players: players,
      scores: cfg.teams ? [0, 0] : [0, 0, 0, 0],
      round: 0,
      center: null, left: [], right: [],
      leftEnd: null, rightEnd: null,
      boneyard: [],
      turn: 0, passes: 0, seq: 0,
      status: 'idle',          // idle | playing | roundOver | matchOver
      forcedOpening: null,
      lastRoundWinner: null,
      roundMultiplier: 1,
      redeals: 0,
      lastMove: null,
      roundResult: null,
      winnerSide: null,
      log: [],
      rng: mulberry32(seed == null ? (Date.now() & 0xffffffff) : seed)
    };
    return state;
  }

  function addLog(state, ev) { ev.round = state.round; state.log.push(ev); if (state.log.length > 400) state.log.shift(); return ev; }

  function startRound(state) {
    var cfg = state.config;
    state.round += 1;
    state.center = null; state.left = []; state.right = [];
    state.leftEnd = null; state.rightEnd = null;
    state.passes = 0; state.seq = 0; state.lastMove = null; state.roundResult = null;
    state.redeals = 0;
    var deal;
    for (var attempt = 0; attempt < 50; attempt++) {
      deal = shuffle(buildDeck(cfg.maxPip), state.rng);
      for (var p = 0; p < 4; p++) state.players[p].hand = deal.slice(p * cfg.handSize, (p + 1) * cfg.handSize);
      state.boneyard = deal.slice(4 * cfg.handSize);
      if (cfg.dealType !== 'safe') break;
      var bad = false;
      for (var q = 0; q < 4; q++) {
        var dbl = state.players[q].hand.filter(isDouble).length;
        if (dbl >= cfg.safeRedealDoubles) bad = true;
      }
      if (!bad) break;
      state.redeals++;
    }
    for (var r = 0; r < 4; r++) {
      state.players[r].noValues = {};
      state.players[r].hand.sort(function (x, y) { return (x.a - y.a) || (x.b - y.b); });
    }
    state.roundMultiplier = cfg.dealType === 'risky' ? cfg.riskyMultiplier : 1;

    // Хто починає: 1-й раунд (або після нічиєї) — власник найстаршого дубля і ходить ним.
    if (state.round === 1 || state.lastRoundWinner == null) {
      var best = null;
      for (var v = cfg.maxPip; v >= 0 && !best; v--) {
        for (var i = 0; i < 4; i++) {
          var h = state.players[i].hand;
          for (var j = 0; j < h.length; j++) if (h[j].a === v && h[j].b === v) best = { p: i, id: h[j].id };
        }
      }
      if (best) { state.turn = best.p; state.forcedOpening = best.id; }
      else { state.turn = 0; state.forcedOpening = null; }
    } else {
      state.turn = state.lastRoundWinner;  // переможець раунду ходить будь-якою кісткою
      state.forcedOpening = null;
    }
    state.status = 'playing';
    addLog(state, { type: 'roundStart', starter: state.turn, forced: state.forcedOpening, redeals: state.redeals, multiplier: state.roundMultiplier });
    return state;
  }

  // ---- Ходи ----
  function legalMovesForHand(state, hand) {
    var moves = [];
    if (state.center == null) {
      for (var i = 0; i < hand.length; i++) {
        if (state.forcedOpening && hand[i].id !== state.forcedOpening) continue;
        moves.push({ tileId: hand[i].id, side: 'center' });
      }
      return moves;
    }
    var L = state.leftEnd, R = state.rightEnd;
    for (var k = 0; k < hand.length; k++) {
      var t = hand[k];
      var canL = hasValue(t, L), canR = hasValue(t, R);
      if (L === R) {
        if (canL) moves.push({ tileId: t.id, side: state.left.length <= state.right.length ? 'left' : 'right' });
      } else {
        if (canL) moves.push({ tileId: t.id, side: 'left' });
        if (canR) moves.push({ tileId: t.id, side: 'right' });
      }
    }
    if (state.config.mandatoryDoubles) {
      var dbl = moves.filter(function (m) { var p = m.tileId.split('-'); return p[0] === p[1]; });
      if (dbl.length) moves = dbl;
    }
    return moves;
  }

  function legalMoves(state, p) {
    if (state.status !== 'playing' || p !== state.turn) return [];
    return legalMovesForHand(state, state.players[p].hand);
  }

  function anyoneCanPlay(state) {
    for (var p = 0; p < 4; p++) if (legalMovesForHand(state, state.players[p].hand).length) return true;
    return false;
  }

  function play(state, p, tileIdStr, side) {
    var moves = legalMoves(state, p);
    var mv = null;
    for (var i = 0; i < moves.length; i++) {
      if (moves[i].tileId === tileIdStr && (side == null || moves[i].side === side)) { mv = moves[i]; break; }
    }
    if (!mv) throw new Error('Недозволений хід: ' + tileIdStr + ' ' + side);
    var hand = state.players[p].hand;
    var idx = -1;
    for (var j = 0; j < hand.length; j++) if (hand[j].id === tileIdStr) idx = j;
    var t = hand.splice(idx, 1)[0];
    state.seq++;
    var piece = { id: t.id, double: isDouble(t), by: p, seq: state.seq };
    if (mv.side === 'center') {
      piece.a = t.a; piece.b = t.b;
      state.center = piece; state.leftEnd = t.a; state.rightEnd = t.b;
      state.forcedOpening = null;
    } else if (mv.side === 'left') {
      piece.a = state.leftEnd; piece.b = t.a === state.leftEnd ? t.b : t.a;
      state.left.push(piece); state.leftEnd = piece.b;
    } else {
      piece.a = state.rightEnd; piece.b = t.a === state.rightEnd ? t.b : t.a;
      state.right.push(piece); state.rightEnd = piece.b;
    }
    piece.side = mv.side;
    state.passes = 0;
    state.lastMove = { type: 'play', p: p, tileId: t.id, side: mv.side, double: piece.double };
    addLog(state, { type: 'play', p: p, tileId: t.id, side: mv.side });

    if (hand.length === 0) return endRound(state, 'domino', p);
    if (!anyoneCanPlay(state)) return endRound(state, 'blocked', null);
    state.turn = (state.turn + 1) % 4;
    return state;
  }

  function pass(state, p) {
    if (state.status !== 'playing' || p !== state.turn) throw new Error('Не ваш хід');
    if (legalMoves(state, p).length) throw new Error('Пропуск неможливий: є хід');
    var pl = state.players[p];
    if (state.leftEnd != null) { pl.noValues[state.leftEnd] = true; pl.noValues[state.rightEnd] = true; }
    state.passes++;
    var penalty = 0;
    if (state.config.passPenalty > 0) {
      var s = sideOf(state, p);
      penalty = Math.min(state.scores[s], state.config.passPenalty);
      state.scores[s] -= penalty;
    }
    state.lastMove = { type: 'pass', p: p, penalty: penalty };
    addLog(state, { type: 'pass', p: p, penalty: penalty });
    if (state.passes >= 4) return endRound(state, 'blocked', null);
    state.turn = (state.turn + 1) % 4;
    return state;
  }

  // Підказка Раміна коштує очок (механіка «зниження очок»)
  function chargeHint(state, p) {
    var s = sideOf(state, p);
    var c = Math.min(state.scores[s], state.config.hintCost);
    state.scores[s] -= c;
    addLog(state, { type: 'hint', p: p, cost: c });
    return c;
  }

  // ---- Кінець раунду ----
  function endRound(state, kind, dominoPlayer) {
    var cfg = state.config;
    var n = sideCount(state);
    var playerPips = state.players.map(function (pl) { return handPips(pl.hand); });
    var sidePips = [];
    for (var s = 0; s < n; s++) {
      var sum = 0; var mem = sideMembers(state, s);
      for (var m = 0; m < mem.length; m++) sum += playerPips[mem[m]];
      sidePips.push(sum);
    }
    var winnerSide = null, winnerPlayer = null, tie = false;
    if (kind === 'domino') {
      winnerSide = sideOf(state, dominoPlayer); winnerPlayer = dominoPlayer;
    } else {
      var min = Infinity;
      for (var k = 0; k < n; k++) if (sidePips[k] < min) min = sidePips[k];
      var mins = [];
      for (var k2 = 0; k2 < n; k2++) if (sidePips[k2] === min) mins.push(k2);
      if (mins.length === 1) {
        winnerSide = mins[0];
        var mem2 = sideMembers(state, winnerSide);
        winnerPlayer = mem2.reduce(function (best, q) { return playerPips[q] < playerPips[best] ? q : best; }, mem2[0]);
      } else tie = true;
    }
    var points = 0, note = null;
    if (winnerSide != null) {
      var opp = 0;
      for (var o = 0; o < n; o++) if (o !== winnerSide) opp += sidePips[o];
      points = opp;
      if (kind === 'blocked' && cfg.blockedScoring === 'difference') points = Math.max(0, opp - sidePips[winnerSide] * (n - 1));
      points *= state.roundMultiplier;
      if (cfg.roundTo5) points = Math.round(points / 5) * 5;
      if (kind === 'blocked' && cfg.lastSeven && state.scores[winnerSide] >= cfg.targetScore - cfg.lastSevenThreshold) {
        points = 0;
        note = 'lastSeven';
      }
      state.scores[winnerSide] += points;
    }
    state.lastRoundWinner = tie ? null : winnerPlayer;
    state.roundResult = {
      kind: kind, tie: tie, winnerSide: winnerSide, winnerPlayer: winnerPlayer, points: points, note: note,
      playerPips: playerPips, sidePips: sidePips,
      hands: state.players.map(function (pl) { return pl.hand.slice(); }),
      multiplier: state.roundMultiplier
    };
    addLog(state, { type: 'roundEnd', kind: kind, winnerSide: winnerSide, points: points, tie: tie, note: note });
    state.status = 'roundOver';
    if (winnerSide != null && state.scores[winnerSide] >= cfg.targetScore) {
      state.status = 'matchOver';
      state.winnerSide = winnerSide;
      addLog(state, { type: 'matchEnd', winnerSide: winnerSide });
    }
    return state;
  }

  // Усі зіграні кістки (для підрахунку ботами)
  function playedTiles(state) {
    var arr = [];
    if (state.center) arr.push(state.center);
    return arr.concat(state.left, state.right);
  }

  return {
    DEFAULT_CONFIG: DEFAULT_CONFIG, MODE_PRESETS: MODE_PRESETS, makeConfig: makeConfig,
    buildDeck: buildDeck, makeTile: makeTile, tileId: tileId, isDouble: isDouble, pips: pips, handPips: handPips, hasValue: hasValue,
    createMatch: createMatch, startRound: startRound, legalMoves: legalMoves, legalMovesForHand: legalMovesForHand,
    play: play, pass: pass, chargeHint: chargeHint, sideOf: sideOf, sideMembers: sideMembers, sideCount: sideCount,
    playedTiles: playedTiles, anyoneCanPlay: anyoneCanPlay, mulberry32: mulberry32
  };
});
