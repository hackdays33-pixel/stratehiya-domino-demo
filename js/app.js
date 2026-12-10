/* «Стратегія» — інтерфейс демо. Вся логіка правил у rules.js, боти в ai.js. */
(function () {
  'use strict';
  var R = window.DominoRules, AI = window.DominoAI, C = window.Characters;
  var qs = new URLSearchParams(location.search);
  var AUTO = qs.get('auto') === '1';           // автогра для тестів
  var FAST = AUTO || qs.get('fast') === '1';
  var $ = function (s, el) { return (el || document).querySelector(s); };
  var $$ = function (s, el) { return Array.prototype.slice.call((el || document).querySelectorAll(s)); };

  var settings = { mode: 'standard', target: 101, level: 'smart', deal: 'safe', bet: 50, lastSeven: true };
  var BOT_NAMES = ['Андрій', 'Марта', 'Богдан'];
  var MODE_NAMES = { standard: 'Стандарт', mandatory: "Обов'язковий", teams: '2 на 2' };
  var MODE_HINTS = {
    standard: 'Класика: кожен сам за себе, очки за «доміно» та «рибу».',
    mandatory: "Підходить дубль — ходиш ним; пропуск ходу знімає 5 очок. Правила налаштовуються під ваші.",
    teams: 'Двоє на двоє: партнер сидить навпроти, очки командні.'
  };
  var TURN_SECONDS = 20;

  var G = { turnToken: 0, state: null, players: null, timers: [], selected: null, hintMove: null, turnDeadline: 0, sound: !AUTO, busy: false, matchId: 0 };
  window.__domino = { G: G, settings: settings, errors: [], stats: { matches: 0, rounds: 0 } };

  // ---------------- Wallet ----------------
  function getWallet() { var v = parseInt(localStorage.getItem('str_wallet') || '1000', 10); return isNaN(v) ? 1000 : v; }
  function setWallet(v) { localStorage.setItem('str_wallet', String(v)); $('#wallet-balance').textContent = v.toLocaleString('uk-UA'); }

  // ---------------- Screens ----------------
  function go(name) {
    $$('.screen').forEach(function (s) { s.classList.toggle('active', s.id === 'screen-' + name); });
    if (name !== 'game') stopTimers();
    if (name === 'lobby') renderLobby();
    if (name === 'rules') $('#cfg-code').textContent = configPreview();
    window.scrollTo(0, 0);
  }
  $$('[data-go]').forEach(function (b) { b.addEventListener('click', function () { go(b.dataset.go); }); });

  function configPreview() {
    var cfg = R.makeConfig(buildConfig(settings));
    return '// Конфігурація рушія правил (приклад для режиму «' + MODE_NAMES[settings.mode] + '»)\n' + JSON.stringify(cfg, null, 2);
  }

  // ---------------- Menu ----------------
  function bindSeg(root, onChange) {
    $$('.seg', root).forEach(function (seg) {
      seg.addEventListener('click', function (e) {
        var b = e.target.closest('button'); if (!b) return;
        $$('button', seg).forEach(function (x) { x.classList.toggle('on', x === b); });
        onChange(seg.dataset.setting, b.dataset.value);
      });
    });
  }
  bindSeg($('#screen-menu'), function (k, v) {
    if (k === 'target' || k === 'bet') v = parseInt(v, 10);
    settings[k] = v;
    if (k === 'mode') $('#mode-hint').textContent = MODE_HINTS[v];
    click();
  });
  $('#mode-hint').textContent = MODE_HINTS.standard;
  $('#opt-lastseven').addEventListener('change', function (e) { settings.lastSeven = e.target.checked; });
  $('#btn-play').addEventListener('click', function () { G.lastSettings = Object.assign({}, settings); G.lastNames = null; startMatch(G.lastSettings, null); });
  $('#btn-lobby').addEventListener('click', function () { go('lobby'); });
  $('#btn-rules').addEventListener('click', function () { go('rules'); });
  $('#menu-ramin').innerHTML = C.RAMIN;
  setWallet(getWallet());

  function buildConfig(s) {
    return { mode: s.mode, targetScore: s.target, dealType: s.deal, lastSeven: s.lastSeven };
  }

  // ---------------- Sound ----------------
  var actx = null;
  function tone(freq, dur, type, vol) {
    if (!G.sound) return;
    try {
      actx = actx || new (window.AudioContext || window.webkitAudioContext)();
      var o = actx.createOscillator(), g = actx.createGain();
      o.type = type || 'triangle'; o.frequency.value = freq;
      g.gain.setValueAtTime(vol || 0.08, actx.currentTime);
      g.gain.exponentialRampToValueAtTime(0.0001, actx.currentTime + dur);
      o.connect(g); g.connect(actx.destination); o.start(); o.stop(actx.currentTime + dur);
    } catch (e) { /* без звуку */ }
  }
  function click() { tone(520, 0.06, 'sine', 0.04); }
  function clack() { tone(180, 0.09, 'square', 0.05); setTimeout(function () { tone(320, 0.05, 'triangle', 0.04); }, 25); }
  $('#btn-sound').addEventListener('click', function () {
    G.sound = !G.sound; $('#btn-sound').classList.toggle('muted', !G.sound); if (G.sound) click();
  });

  // ---------------- Tiles ----------------
  var PIPS = { 0: [], 1: [4], 2: [0, 8], 3: [0, 4, 8], 4: [0, 2, 6, 8], 5: [0, 2, 4, 6, 8], 6: [0, 2, 3, 5, 6, 8] };
  function halfHTML(v) {
    var s = '<div class="half v' + v + '">';
    PIPS[v].forEach(function (p) { s += '<i class="p' + p + '"></i>'; });
    return s + '</div>';
  }
  function tileHTML(top, bottom, extra) {
    return '<div class="tile ' + (top === bottom ? 'dbl ' : '') + (extra || '') + '">' + halfHTML(top) + '<span class="mid"></span>' + halfHTML(bottom) + '</div>';
  }

  // ---------------- Board layout (змійка) ----------------
  function layoutChain(state, LIM, ghosts) {
    var out = [];
    if (!state.center) return out;
    var c = state.center;
    var cEdgeR, cEdgeL;
    if (c.double) { out.push({ piece: c, cx: 0, cy: 0, o: 'v', v1: c.a, v2: c.b }); cEdgeR = 0.5; cEdgeL = -0.5; }
    else { out.push({ piece: c, cx: 0, cy: 0, o: 'h', v1: c.a, v2: c.b }); cEdgeR = 1; cEdgeL = -1; }
    function branch(pieces, sigma, edge) {
      var x = edge, y = 0, dir = sigma, vd = sigma;
      pieces.forEach(function (pc) {
        var len = pc.double ? 1 : 2;
        var limit = pc.double ? LIM + 0.6 : LIM;
        if (Math.abs(x + dir * len) > limit) {
          // кут: вертикальна кістка, далі рядок у зворотний бік
          var cx = x + dir * 0.5, cy = y + 0.5 * vd;
          var top = vd > 0 ? pc.a : pc.b, bot = vd > 0 ? pc.b : pc.a;
          out.push({ piece: pc, cx: cx, cy: cy, o: 'v', v1: top, v2: bot });
          x = x + dir; y = y + 2 * vd; dir = -dir;
        } else if (pc.double) {
          out.push({ piece: pc, cx: x + dir * 0.5, cy: y, o: 'v', v1: pc.a, v2: pc.b });
          x += dir;
        } else {
          var l = dir > 0 ? pc.a : pc.b, r = dir > 0 ? pc.b : pc.a;
          out.push({ piece: pc, cx: x + dir, cy: y, o: 'h', v1: l, v2: r });
          x += dir * 2;
        }
      });
    }
    var L = state.left.slice(), Rt = state.right.slice();
    if (ghosts && ghosts.left) L.push(ghosts.left);
    if (ghosts && ghosts.right) Rt.push(ghosts.right);
    branch(Rt, 1, cEdgeR);
    branch(L, -1, cEdgeL);
    return out;
  }

  function renderBoard(animateSeq, fromSeat) {
    var wrap = $('#board-wrap'), board = $('#board');
    var st = G.state;
    var W = wrap.clientWidth, H = wrap.clientHeight;
    if (!W || !H) return;
    var u0 = Math.min(40, W / 12);
    var LIM = Math.max(3.5, Math.floor(W / u0 / 2) - 1.5);
    var ghosts = null;
    if (G.selected && G.selected.sides.length > 1) {
      ghosts = {};
      var t = G.selected.tile;
      G.selected.sides.forEach(function (side) {
        var end = side === 'left' ? st.leftEnd : st.rightEnd;
        ghosts[side] = { id: 'ghost-' + side, ghost: side, double: t.a === t.b, a: end, b: t.a === end ? t.b : t.a };
      });
    }
    var items = layoutChain(st, LIM, ghosts);
    var html = '';
    if (!items.length) {
      board.style.width = W + 'px'; board.style.height = H + 'px';
      board.innerHTML = '<div class="board-empty">' + (st.forcedOpening ? 'Перший хід: дубль ' + st.forcedOpening.replace('-', ':') : 'Перший хід — будь-якою кісткою') + '</div>';
      return;
    }
    var minX = Infinity, maxX = -Infinity, minY = Infinity, maxY = -Infinity;
    items.forEach(function (it) {
      var w = it.o === 'h' ? 2 : 1, h = it.o === 'h' ? 1 : 2;
      minX = Math.min(minX, it.cx - w / 2); maxX = Math.max(maxX, it.cx + w / 2);
      minY = Math.min(minY, it.cy - h / 2); maxY = Math.max(maxY, it.cy + h / 2);
    });
    // симетрія відносно центру, щоб стіл не «стрибав»
    var spanX = 2 * Math.max(Math.abs(minX), Math.abs(maxX)), spanY = 2 * Math.max(Math.abs(minY), Math.abs(maxY));
    var u = Math.min(44, W / 7, (W - 12) / spanX, (H - 12) / spanY);
    board.style.width = W + 'px'; board.style.height = H + 'px';
    var ox = W / 2, oy = H / 2;
    var fx = { 0: [0, 260], 1: [-260, 0], 2: [0, -260], 3: [260, 0] };
    items.forEach(function (it) {
      var pc = it.piece;
      var cls = 'bt' + (pc.ghost ? ' ghost' : '') + (pc.seq === animateSeq ? ' fly' : '') + (pc.seq === st.seq && !pc.ghost ? ' last' : '');
      var f = fx[fromSeat] || [0, 0];
      var style = 'left:' + (ox + it.cx * u) + 'px;top:' + (oy + it.cy * u) + 'px;--u:' + u + 'px;--fx:' + f[0] + 'px;--fy:' + f[1] + 'px';
      html += '<div class="' + cls + '" style="' + style + '"' + (pc.ghost ? ' data-side="' + pc.ghost + '"' : '') + '>' +
        tileHTML(it.v1, it.v2, it.o === 'h' ? 'rot' : '') + (pc.ghost ? '<span class="ghost-label">' + (pc.ghost === 'left' ? 'сюди' : 'сюди') + '</span>' : '') + '</div>';
    });
    board.innerHTML = html;
  }

  // ---------------- Seats / scoreboard ----------------
  function seatName(i) { return G.players[i].name; }
  function renderSeats() {
    var st = G.state;
    for (var i = 1; i <= 3; i++) {
      var pl = st.players[i];
      var el = $('#seat-' + i);
      var backs = '';
      var n = pl.hand.length;
      for (var k = 0; k < n; k++) backs += '<span class="back"></span>';
      var partner = st.config.teams && i === 2;
      el.className = 'seat seat-' + (i === 1 ? 'left' : i === 2 ? 'top' : 'right') + (st.turn === i && st.status === 'playing' ? ' active' : '') + (partner ? ' partner' : '');
      el.innerHTML = '<div class="ava-wrap"><div class="ava">' + C.face(C.BOT_AVATARS[i], 44) + '</div><div class="ring"></div></div>' +
        '<div class="seat-meta"><div class="seat-name">' + pl.name + (partner ? ' <em>партнер</em>' : '') + '</div>' +
        '<div class="seat-sub"><span class="cnt">' + n + '</span> кіст.' + '<span class="status" id="status-' + i + '"></span></div>' +
        (i === 2 ? '<div class="backs">' + backs + '</div>' : '') + '</div>' +
        (i !== 2 ? '<div class="backs">' + backs + '</div>' : '');
    }
    var me = $('#seat-0');
    me.className = 'seat-self' + (st.turn === 0 && st.status === 'playing' ? ' active' : '');
    me.innerHTML = '<div class="ava-wrap"><div class="ava">' + C.face(C.BOT_AVATARS[0], 36) + '</div><div class="ring"></div></div>' +
      '<div><div class="seat-name">' + G.players[0].name + '</div><div class="seat-sub"><span class="status" id="status-0"></span>' +
      (st.turn === 0 && st.status === 'playing' ? '<b class="your-turn">Ваш хід</b>' : 'очок на руці: ' + R.handPips(st.players[0].hand)) + '</div></div>';
  }
  function renderScores() {
    var st = G.state, html = '';
    if (st.config.teams) {
      var t0 = st.turn % 2 === 0;
      html += '<div class="sc team' + (t0 ? ' act' : '') + '"><span>Ми</span><b>' + st.scores[0] + '</b></div>';
      html += '<div class="sc team' + (!t0 ? ' act' : '') + '"><span>Вони</span><b>' + st.scores[1] + '</b></div>';
    } else {
      for (var i = 0; i < 4; i++) {
        html += '<div class="sc' + (st.turn === i ? ' act' : '') + (i === 0 ? ' me' : '') + '"><span>' + (i === 0 ? 'Ви' : G.players[i].name) + '</span><b>' + st.scores[i] + '</b></div>';
      }
    }
    $('#scoreboard').innerHTML = html;
    $('#round-label').textContent = 'Раунд ' + st.round;
    $('#target-label').textContent = MODE_NAMES[st.config.mode] + ' · до ' + st.config.targetScore;
    var ends = st.center ? 'Кінці: <b>' + st.leftEnd + '</b> · <b>' + st.rightEnd + '</b>' : '';
    if (st.roundMultiplier > 1) ends += (ends ? ' · ' : '') + '<span class="mult">×' + st.roundMultiplier + '</span>';
    $('#ends-info').innerHTML = ends;
  }
  function setStatus(i, text, cls) {
    var el = $('#status-' + i); if (!el) return;
    el.textContent = text ? ' · ' + text : ''; el.className = 'status ' + (cls || '');
  }

  // ---------------- Hand ----------------
  function renderHand() {
    var st = G.state, hand = st.players[0].hand;
    var moves = st.turn === 0 && st.status === 'playing' && !AUTO ? R.legalMoves(st, 0) : [];
    var playable = {};
    moves.forEach(function (m) { (playable[m.tileId] = playable[m.tileId] || []).push(m.side); });
    var el = $('#hand');
    var W = el.clientWidth || 360;
    var n = Math.max(hand.length, 1);
    var u = Math.max(24, Math.min(40, (W - 10 - n * 8) / n));
    var html = '';
    hand.forEach(function (t) {
      var can = !!playable[t.id];
      var cls = 'ht' + (moves.length ? (can ? ' can' : ' cannot') : '') + (G.selected && G.selected.tile.id === t.id ? ' sel' : '') + (G.hintMove && G.hintMove.tileId === t.id ? ' hinted' : '');
      html += '<button class="' + cls + '" data-id="' + t.id + '" style="--u:' + u + 'px" aria-label="Кістка ' + t.a + ':' + t.b + '">' + tileHTML(t.a, t.b) + '</button>';
    });
    if (!hand.length) html = '<div class="hand-empty">Порожньо</div>';
    el.innerHTML = html;
    $('#btn-hint').disabled = !moves.length || G.busy;
  }

  $('#hand').addEventListener('click', function (e) {
    var b = e.target.closest('.ht'); if (!b) return;
    var st = G.state; if (st.turn !== 0 || st.status !== 'playing' || G.busy) return;
    var id = b.dataset.id;
    var moves = R.legalMoves(st, 0).filter(function (m) { return m.tileId === id; });
    if (!moves.length) { b.classList.remove('shake'); void b.offsetWidth; b.classList.add('shake'); toast('Ця кістка не підходить'); tone(140, 0.12, 'sawtooth', 0.03); return; }
    if (G.selected && G.selected.tile.id === id) { G.selected = null; renderHand(); renderBoard(); return; }
    var tile = st.players[0].hand.filter(function (t) { return t.id === id; })[0];
    if (moves.length === 1) { humanPlay(id, moves[0].side); return; }
    G.selected = { tile: tile, sides: moves.map(function (m) { return m.side; }) };
    click();
    renderHand(); renderBoard();
    toast('Оберіть кінець: торкніться підсвіченого місця');
  });
  $('#board').addEventListener('click', function (e) {
    var g = e.target.closest('.bt.ghost'); if (!g || !G.selected) return;
    humanPlay(G.selected.tile.id, g.dataset.side);
  });
  $('#btn-hint').addEventListener('click', function () {
    var st = G.state; if (st.turn !== 0 || st.status !== 'playing') return;
    var mv = AI.chooseMove(st, 0, 'smart');
    if (!mv) return;
    var cost = R.chargeHint(st, 0);
    G.hintMove = mv;
    raminSay(C.line('hint') + (cost ? ' (−' + cost + ' очок)' : ''));
    renderScores(); renderHand();
  });

  // ---------------- Game flow ----------------
  function stopTimers() { G.timers.forEach(clearTimeout); G.timers = []; clearInterval(G.tick); G.tick = null; }
  function later(fn, ms) { var id = setTimeout(function () { try { fn(); } catch (err) { reportError(err); } }, ms); G.timers.push(id); return id; }
  function reportError(err) { console.error(err); window.__domino.errors.push(String(err && err.stack || err)); }

  function startMatch(s, names) {
    stopTimers();
    G.matchId++;
    var bots = names || BOT_NAMES;
    G.players = [{ name: 'Ви' }].concat(bots.map(function (n) { return { name: n, isBot: true }; }));
    G.level = s.level || 'smart';
    G.bet = s.bet || 0;
    G.state = R.createMatch(buildConfig(s), G.players, (Math.random() * 1e9) | 0);
    G.selected = null; G.hintMove = null;
    go('game');
    hideOverlay();
    renderSpectators();
    $('#ramin-svg').innerHTML = C.RAMIN;
    newRound();
    raminSay(C.line('greet'));
  }

  function newRound() {
    G.turnToken++;
    R.startRound(G.state);
    window.__domino.stats.rounds++;
    G.selected = null; G.hintMove = null;
    renderAll();
    var st = G.state;
    if (st.redeals) toast('Безпечна роздача: перероздано ' + st.redeals + ' раз(и)');
    else if (st.forcedOpening) toast(seatName(st.turn) + ' починає з дубля ' + st.forcedOpening.replace('-', ':'));
    else toast('Раунд ' + st.round + ': починає ' + seatName(st.turn));
    later(nextTurn, FAST ? 30 : 900);
  }

  function renderAll(animSeq, fromSeat) { renderScores(); renderSeats(); renderBoard(animSeq, fromSeat); renderHand(); }

  function nextTurn() {
    var st = G.state;
    var tok = ++G.turnToken;
    clearInterval(G.tick); G.tick = null;
    if (st.status === 'roundOver' || st.status === 'matchOver') { return later(function () { if (tok === G.turnToken) showRoundEnd(); }, FAST ? 30 : 700); }
    var p = st.turn;
    var moves = R.legalMoves(st, p);
    renderSeats(); renderScores(); renderHand();
    if (!moves.length) {
      return later(function () {
        if (tok !== G.turnToken || st !== G.state || st.turn !== p || st.status !== 'playing') return;
        G.turnToken++;
        R.pass(st, p);
        var pen = st.lastMove.penalty;
        setStatusAfterRender(p, 'пас' + (pen ? ' −' + pen : ''), 'pass');
        toast((p === 0 ? 'Ви пропускаєте хід' : seatName(p) + ': пас') + (pen ? ' (−' + pen + ' очок)' : ''));
        if (Math.random() < 0.35) raminSay(C.line('pass'));
        tone(240, 0.1, 'sine', 0.04);
        afterAction();
      }, FAST ? 20 : (p === 0 ? 900 : 800));
    }
    if (p === 0 && !AUTO) { startHumanTimer(); return; }
    var level = p === 0 ? 'smart' : G.level;
    startBotRing(p);
    later(function () {
      if (tok !== G.turnToken || st !== G.state || st.turn !== p || st.status !== 'playing') return;
      var mv = AI.chooseMove(st, p, level);
      if (!mv) return;
      G.turnToken++;
      doPlay(p, mv.tileId, mv.side);
    }, FAST ? 15 : 650 + Math.random() * 650);
  }

  function setStatusAfterRender(p, text, cls) { renderSeats(); setStatus(p, text, cls); }

  function startBotRing(p) { setStatus(p, 'думає…', 'think'); }

  function startHumanTimer() {
    G.turnDeadline = Date.now() + TURN_SECONDS * 1000;
    var ring = $('#timer-ring'), num = $('#timer-num');
    var C2 = 2 * Math.PI * 15.5;
    ring.style.strokeDasharray = C2;
    $('#timer').classList.add('on');
    var mid = G.matchId;
    function upd() {
      if (mid !== G.matchId || G.state.turn !== 0 || G.state.status !== 'playing') { clearInterval(G.tick); return; }
      var left = Math.max(0, G.turnDeadline - Date.now());
      num.textContent = Math.ceil(left / 1000);
      ring.style.strokeDashoffset = C2 * (1 - left / (TURN_SECONDS * 1000));
      $('#timer').classList.toggle('warn', left < 5000);
      if (left <= 0) {
        clearInterval(G.tick); G.tick = null;
        var mv = AI.chooseMove(G.state, 0, 'easy');
        toast('Час вийшов: хід зроблено автоматично');
        humanPlay(mv.tileId, mv.side);
      }
    }
    upd();
    G.tick = setInterval(upd, 250);
  }

  function humanPlay(id, side) {
    var st = G.state;
    if (st.turn !== 0 || st.status !== 'playing') return;
    if (!R.legalMoves(st, 0).some(function (m) { return m.tileId === id && m.side === side; })) return;
    G.turnToken++;
    clearInterval(G.tick); G.tick = null;
    $('#timer').classList.remove('on', 'warn');
    G.selected = null; G.hintMove = null;
    doPlay(0, id, side);
  }

  function doPlay(p, id, side) {
    var st = G.state;
    R.play(st, p, id, side);
    clack();
    renderAll(st.seq, p);
    var lm = st.lastMove;
    if (lm.double && Math.random() < 0.6) raminSay(C.line('double'));
    else if (p === 0 && Math.random() < 0.18) raminSay(C.line('good'));
    if (Math.random() < 0.22) spectatorReact();
    afterAction();
  }

  function afterAction() {
    var st = G.state;
    if (st.status !== 'playing') {
      var rr = st.roundResult;
      raminSay(C.line(rr.note === 'lastSeven' ? 'lastSeven' : rr.kind === 'domino' ? 'domino' : 'blocked'));
      if (rr.kind === 'domino') spectatorReact('👏');
    }
    later(nextTurn, FAST ? 10 : 380);
  }

  // ---------------- Round / match end ----------------
  function sideLabel(s) {
    var st = G.state;
    if (st.config.teams) return s === 0 ? 'Ваша команда' : 'Команда суперників';
    return s === 0 ? 'Ви' : G.players[s].name;
  }
  function showRoundEnd() {
    var st = G.state, rr = st.roundResult;
    window.__domino.stats.lastRound = rr.kind;
    var title = rr.kind === 'domino' ? 'Доміно!' : rr.tie ? 'Риба: нічия' : 'Риба!';
    var sub = rr.tie ? 'Очок порівну, ніхто не отримує очок.' :
      sideLabel(rr.winnerSide) + (st.config.teams ? ' отримує ' : (rr.winnerSide === 0 ? ' отримуєте ' : ' отримує ')) + '<b>+' + rr.points + '</b>' + (rr.multiplier > 1 ? ' (×' + rr.multiplier + ', ризикована роздача)' : '');
    if (rr.kind === 'blocked' && !rr.tie) sub = 'Гру заблоковано. Найменше очок на руках: ' + sideLabel(rr.winnerSide) + '. ' + sub;
    if (rr.note === 'lastSeven') sub += '<div class="note">Правило «останніх семи»: до цілі ≤ 7 очок, тож «риба» не зараховується. Потрібне «доміно».</div>';
    var rows = '';
    for (var i = 0; i < 4; i++) {
      var tiles = rr.hands[i].map(function (t) { return '<span class="mini" style="--u:11px">' + tileHTML(t.a, t.b) + '</span>'; }).join('');
      rows += '<div class="rr-row' + (rr.winnerPlayer === i ? ' win' : '') + '"><div class="rr-name">' + G.players[i].name + (st.config.teams ? ' <small>' + (i % 2 === 0 ? 'Ми' : 'Вони') + '</small>' : '') + '</div><div class="rr-tiles">' + (tiles || '<span class="clean">чисто ✓</span>') + '</div><div class="rr-pips">' + rr.playerPips[i] + '</div></div>';
    }
    var totals = '';
    for (var s = 0; s < st.scores.length; s++) {
      var pct = Math.min(100, st.scores[s] / st.config.targetScore * 100);
      totals += '<div class="tot"><span>' + sideLabel(s) + '</span><div class="bar"><i style="width:' + pct + '%"></i></div><b>' + st.scores[s] + '</b></div>';
    }
    if (st.status === 'matchOver') return showMatchEnd(title, sub, rows, totals);
    showOverlay('<div class="sheet-ico">' + (rr.kind === 'domino' ? '🁫' : '🐟') + '</div><h2>' + title + '</h2><p class="sub">' + sub + '</p>' +
      '<div class="rr-head"><span>Гравець</span><span>На руках</span><span>Очки</span></div>' + rows +
      '<h4>Рахунок · гра до ' + st.config.targetScore + '</h4>' + totals +
      '<button class="btn primary big" id="btn-next-round">Наступний раунд</button>');
    $('#btn-next-round').addEventListener('click', function () { hideOverlay(); newRound(); });
    if (AUTO) later(function () { hideOverlay(); newRound(); }, 30);
  }

  function showMatchEnd(title, sub, rows, totals) {
    var st = G.state;
    window.__domino.stats.matches++;
    var won = st.winnerSide === 0;
    var payout = st.config.teams ? G.bet : G.bet * 3;
    var wallet = getWallet() + (won ? payout : -G.bet);
    if (wallet < 0) wallet = 0;
    setWallet(wallet);
    var who = st.config.teams ? (won ? 'Перемогла ваша команда!' : 'Перемогла команда суперників') : (won ? 'Ви перемогли!' : 'Переможець: ' + G.players[st.winnerSide].name);
    raminSay(C.line(won ? 'win' : 'lose'));
    showOverlay('<div class="confetti" id="confetti"></div><div class="trophy">🏆</div><h2 class="win-title">' + who + '</h2>' +
      '<p class="sub">Останній раунд: ' + title + ' ' + sub + '</p>' +
      (G.bet ? '<div class="bet-res ' + (won ? 'plus' : 'minus') + '">' + (won ? '+' + payout : '−' + G.bet) + ' фішок</div>' : '') +
      '<h4>Підсумок матчу</h4>' + totals +
      '<div class="menu-row"><button class="btn primary" id="btn-again">Ще партія</button><button class="btn ghost" id="btn-to-menu">Меню</button></div>');
    if (won) confetti();
    $('#btn-again').addEventListener('click', function () { startMatch(G.lastSettings || settings, G.lastNames); });
    $('#btn-to-menu').addEventListener('click', function () { hideOverlay(); go('menu'); });
    if (AUTO) later(function () { startMatch(G.lastSettings || settings, G.lastNames); }, 50);
  }

  function showOverlay(html) { $('#sheet').innerHTML = html; $('#overlay').classList.add('show'); }
  function hideOverlay() { $('#overlay').classList.remove('show'); }

  function confetti() {
    var el = $('#confetti'); if (!el) return;
    var colors = ['#f5c451', '#2ec4b6', '#ff6b6b', '#fff', '#9b8cff'];
    var h = '';
    for (var i = 0; i < 60; i++) {
      h += '<i style="left:' + (Math.random() * 100) + '%;background:' + colors[i % colors.length] + ';animation-delay:' + (Math.random() * 0.8) + 's;animation-duration:' + (1.6 + Math.random() * 1.6) + 's;transform:rotate(' + (Math.random() * 360) + 'deg)"></i>';
    }
    el.innerHTML = h;
  }

  $('#btn-exit').addEventListener('click', function () {
    showOverlay('<h2>Вийти з гри?</h2><p class="sub">Прогрес цієї партії буде втрачено.</p><div class="menu-row"><button class="btn ghost" id="btn-stay">Грати далі</button><button class="btn primary" id="btn-leave">Вийти в меню</button></div>');
    $('#btn-stay').addEventListener('click', hideOverlay);
    $('#btn-leave').addEventListener('click', function () { hideOverlay(); stopTimers(); G.matchId++; go('menu'); });
  });

  // ---------------- Ramin & spectators ----------------
  var bubbleTimer = null;
  function raminSay(text) {
    var b = $('#ramin-bubble'); if (!b) return;
    b.textContent = text; b.classList.add('show');
    $('#ramin-table').classList.remove('nod'); void b.offsetWidth; $('#ramin-table').classList.add('nod');
    clearTimeout(bubbleTimer);
    bubbleTimer = setTimeout(function () { b.classList.remove('show'); }, FAST ? 300 : 3200);
  }
  function renderSpectators() {
    var h = '<span class="spec-label" title="Глядачі">👁 ' + C.SPECTATORS.length + '</span>';
    C.SPECTATORS.forEach(function (s, i) { h += '<span class="spec" data-i="' + i + '" title="' + s.name + '">' + C.face(s, 28) + '</span>'; });
    $('#spectators').innerHTML = h;
  }
  function spectatorReact(emoji) {
    var specs = $$('#spectators .spec'); if (!specs.length) return;
    var s = specs[Math.floor(Math.random() * specs.length)];
    var e = document.createElement('span');
    e.className = 'react'; e.textContent = emoji || ['👏', '😮', '🔥', '😄', '🤔'][Math.floor(Math.random() * 5)];
    s.appendChild(e);
    setTimeout(function () { e.remove(); }, 1600);
  }

  // ---------------- Toast ----------------
  var toastTimer = null;
  function toast(text) {
    var t = $('#toast'); t.textContent = text; t.classList.add('show');
    clearTimeout(toastTimer); toastTimer = setTimeout(function () { t.classList.remove('show'); }, FAST ? 200 : 1800);
  }

  window.addEventListener('resize', function () { if (G.state && $('#screen-game').classList.contains('active')) { renderBoard(); renderHand(); } });

  // ---------------- Lobby (макет) ----------------
  var ROOMS = [
    { name: 'Вечірня партія', host: 'Олег', mode: 'standard', target: 101, players: 3, bet: 50, live: false },
    { name: 'Профі 2 на 2', host: 'Ірина', mode: 'teams', target: 151, players: 4, bet: 200, live: true },
    { name: 'Обов\'язковий для своїх', host: 'Сергій К.', mode: 'mandatory', target: 101, players: 2, bet: 0, live: false, priv: true },
    { name: 'Новачки, заходьте', host: 'Аня', mode: 'standard', target: 61, players: 1, bet: 0, live: false },
    { name: 'Кавʼярня «Рамін»', host: 'Ельдар', mode: 'teams', target: 101, players: 4, bet: 50, live: true },
    { name: 'Турнір п\'ятниці', host: 'Max_UA', mode: 'mandatory', target: 151, players: 3, bet: 200, live: false }
  ];
  var roomFilter = 'all';
  function renderLobby() {
    $('#lobby-list-view').hidden = false; $('#lobby-wait-view').hidden = true;
    var h = '';
    ROOMS.forEach(function (r, i) {
      if (roomFilter !== 'all' && r.mode !== roomFilter) return;
      var seats = '';
      for (var k = 0; k < 4; k++) seats += '<span class="slot' + (k < r.players ? ' full' : '') + '">' + (k < r.players ? C.face(C.BOT_AVATARS[(i + k) % 4], 22) : '') + '</span>';
      var full = r.players >= 4;
      h += '<div class="room"><div class="room-top"><div><div class="room-name">' + (r.priv ? '🔒 ' : '') + r.name + '</div><div class="room-host">Створив: ' + r.host + '</div></div>' +
        (r.live ? '<span class="live">● LIVE</span>' : '<span class="wait">очікує</span>') + '</div>' +
        '<div class="room-tags"><span class="pill tag">' + MODE_NAMES[r.mode] + '</span><span class="pill tag">до ' + r.target + '</span><span class="pill tag">ставка ' + r.bet + '</span></div>' +
        '<div class="room-bottom"><div class="slots">' + seats + '<small>' + r.players + '/4</small></div>' +
        '<button class="btn small ' + (full ? 'ghost' : 'primary') + '" data-room="' + i + '">' + (full ? 'Дивитися' : 'Приєднатися') + '</button></div></div>';
    });
    $('#rooms').innerHTML = h || '<p class="hint">Немає кімнат у цьому режимі</p>';
  }
  $('#room-filter').addEventListener('click', function (e) {
    var b = e.target.closest('.pill'); if (!b) return;
    roomFilter = b.dataset.f; $$('#room-filter .pill').forEach(function (x) { x.classList.toggle('on', x === b); }); renderLobby();
  });
  $('#rooms').addEventListener('click', function (e) {
    var b = e.target.closest('[data-room]'); if (!b) return;
    var r = ROOMS[+b.dataset.room];
    if (r.players >= 4) { showSpectateNote(r); return; }
    openWaiting({ name: r.name, mode: r.mode, target: r.target, bet: r.bet, host: r.host, existing: r.players });
  });
  $('#btn-quick').addEventListener('click', function () { openWaiting({ name: 'Швидка гра', mode: settings.mode, target: settings.target, bet: settings.bet, host: 'Ви', existing: 0 }); });
  $('#btn-create-room').addEventListener('click', function () {
    var lv = $('#lobby-wait-view'); $('#lobby-list-view').hidden = true; lv.hidden = false;
    lv.innerHTML = '<div class="card"><h3>Нова кімната</h3>' +
      '<div class="field-label">Назва</div><input class="inp" id="room-name" value="Кімната Дмитра" maxlength="32">' +
      '<div class="field-label">Режим</div><div class="seg" data-setting="mode"><button data-value="standard" class="on">Стандарт</button><button data-value="mandatory">Обов\'язковий</button><button data-value="teams">2 на 2</button></div>' +
      '<div class="field-label">Гра до</div><div class="seg small" data-setting="target"><button data-value="61">61</button><button data-value="101" class="on">101</button><button data-value="151">151</button></div>' +
      '<label class="toggle-row"><input type="checkbox" id="room-private" checked><span class="tgl"></span><span>Приватна (лише за запрошенням)</span></label>' +
      '<div class="menu-row"><button class="btn ghost" id="room-cancel">Скасувати</button><button class="btn primary" id="room-create">Створити</button></div></div>';
    var rs = { mode: 'standard', target: 101 };
    bindSeg(lv, function (k, v) { rs[k] = k === 'target' ? parseInt(v, 10) : v; });
    $('#room-cancel').addEventListener('click', renderLobby);
    $('#room-create').addEventListener('click', function () {
      openWaiting({ name: $('#room-name').value || 'Моя кімната', mode: rs.mode, target: rs.target, bet: settings.bet, host: 'Ви', existing: 0, priv: $('#room-private').checked });
    });
  });
  function showSpectateNote(r) {
    var lv = $('#lobby-wait-view'); $('#lobby-list-view').hidden = true; lv.hidden = false;
    lv.innerHTML = '<div class="card center"><div class="spec-big">' + C.SPECTATORS.map(function (s) { return C.face(s, 46); }).join('') + '</div><h3>Режим глядача</h3><p class="hint">«' + r.name + '»: гра вже йде. У повній версії тут буде трансляція столу в реальному часі, чат і реакції глядачів. Дозволи на перегляд видає господар кімнати.</p><button class="btn ghost" id="spec-back">До списку кімнат</button></div>';
    $('#spec-back').addEventListener('click', renderLobby);
  }
  var waitTimers = [];
  function openWaiting(room) {
    waitTimers.forEach(clearTimeout); waitTimers = [];
    var lv = $('#lobby-wait-view'); $('#lobby-list-view').hidden = true; lv.hidden = false;
    var code = Math.random().toString(36).slice(2, 8).toUpperCase();
    var link = location.origin + location.pathname.replace(/[^/]*$/, '') + '?room=' + code;
    var seats = [{ name: 'Ви', you: true }];
    var friends = ['Олег', 'Ірина', 'Сергій К.'];
    for (var k = 0; k < room.existing && seats.length < 4; k++) seats.push({ name: friends[k] });
    lv.innerHTML = '<div class="card"><div class="wait-head"><div><h3>' + room.name + '</h3><div class="room-tags"><span class="pill tag">' + MODE_NAMES[room.mode] + '</span><span class="pill tag">до ' + room.target + '</span>' + (room.priv ? '<span class="pill tag">🔒 приватна</span>' : '') + '</div></div><span class="wait pulse">очікуємо гравців</span></div>' +
      '<div class="field-label">Запросити друзів</div><div class="invite"><input class="inp" id="invite-link" readonly value="' + link + '"><button class="btn small primary" id="btn-copy">Копіювати</button></div>' +
      '<div class="wait-seats" id="wait-seats"></div>' +
      '<p class="hint">Порожні місця можна заповнити ботами. У повній версії друзі заходять за посиланням з будь-якого пристрою.</p>' +
      '<div class="menu-row"><button class="btn ghost" id="btn-fill">Заповнити ботами</button><button class="btn primary" id="btn-start-room" disabled>Почати гру</button></div>' +
      '<button class="btn ghost wide" id="btn-leave-room">Вийти з кімнати</button></div>';
    function drawSeats() {
      var h = '';
      for (var i = 0; i < 4; i++) {
        var s = seats[i];
        var label = room.mode === 'teams' ? (i % 2 === 0 ? 'Команда А' : 'Команда Б') : 'Місце ' + (i + 1);
        h += '<div class="wseat' + (s ? ' full' : '') + '">' + (s ? C.face(C.BOT_AVATARS[i], 40) : '<span class="empty-ava">?</span>') + '<b>' + (s ? s.name + (s.bot ? ' 🤖' : '') : 'Очікуємо…') + '</b><small>' + label + '</small></div>';
      }
      $('#wait-seats').innerHTML = h;
      $('#btn-start-room').disabled = seats.length < 4;
    }
    drawSeats();
    if (seats.length < 3) waitTimers.push(setTimeout(function () { if (seats.length < 4) { seats.push({ name: friends[seats.length - 1] || 'Гість' }); drawSeats(); } }, FAST ? 50 : 1800));
    $('#btn-copy').addEventListener('click', function () {
      var inp = $('#invite-link');
      var done = function () { $('#btn-copy').textContent = 'Скопійовано ✓'; setTimeout(function () { var b = $('#btn-copy'); if (b) b.textContent = 'Копіювати'; }, 1500); };
      if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(inp.value).then(done, function () { inp.select(); document.execCommand('copy'); done(); });
      else { inp.select(); document.execCommand('copy'); done(); }
    });
    $('#btn-fill').addEventListener('click', function () {
      var bn = ['Бот Андрій', 'Бот Марта', 'Бот Богдан'], j = 0;
      while (seats.length < 4) seats.push({ name: bn[j++], bot: true });
      drawSeats();
    });
    $('#btn-start-room').addEventListener('click', function () {
      waitTimers.forEach(clearTimeout);
      var s = { mode: room.mode, target: room.target, level: settings.level, deal: settings.deal, bet: room.bet, lastSeven: settings.lastSeven };
      var names = seats.slice(1).map(function (x) { return x.name; });
      G.lastSettings = s; G.lastNames = names;
      startMatch(s, names);
      raminSay('Кімнату «' + room.name + '» відкрито. Демо: суперники тут — боти.');
    });
    $('#btn-leave-room').addEventListener('click', function () { waitTimers.forEach(clearTimeout); renderLobby(); });
  }

  // глобальний перехоплювач помилок для тестів
  window.addEventListener('error', function (e) { window.__domino.errors.push(String(e.message)); });

  if (qs.get('screen')) go(qs.get('screen'));
  if (AUTO) {
    if (qs.get('mode')) settings.mode = qs.get('mode');
    if (qs.get('level')) settings.level = qs.get('level');
    if (qs.get('deal')) settings.deal = qs.get('deal');
    if (qs.get('target')) settings.target = parseInt(qs.get('target'), 10);
    G.lastSettings = Object.assign({}, settings);
    startMatch(settings, null);
  }
  window.__domino.startMatch = startMatch;
  window.__domino.go = go;
})();
