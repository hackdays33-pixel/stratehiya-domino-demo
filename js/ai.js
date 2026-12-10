/*
 * Боти для «Стратегії». Бачать лише публічну інформацію: стіл, кількість кісток,
 * хто на яке число пасував, і власну руку.
 *  - easy:  простий — випадковий хід з легкою перевагою «важких» кісток
 *  - smart: розумний — рахує кістки, блокує суперників, береже партнера в 2 на 2
 */
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory(require('./rules.js'));
  else root.DominoAI = factory(root.DominoRules);
})(typeof self !== 'undefined' ? self : this, function (R) {
  'use strict';

  function tileById(hand, id) { for (var i = 0; i < hand.length; i++) if (hand[i].id === id) return hand[i]; return null; }

  function endsAfter(state, t, side) {
    if (side === 'center') return [t.a, t.b];
    if (side === 'left') return [t.a === state.leftEnd ? t.b : t.a, state.rightEnd];
    return [state.leftEnd, t.a === state.rightEnd ? t.b : t.a];
  }

  // Скільки кісток із числом v ще «невідомо де» з точки зору гравця p
  function unseenCount(state, p, v, handAfter) {
    var seen = 0;
    var played = R.playedTiles(state);
    for (var i = 0; i < played.length; i++) if (played[i].a === v || played[i].b === v) seen++;
    for (var j = 0; j < handAfter.length; j++) if (R.hasValue(handAfter[j], v)) seen++;
    return 7 - seen; // для дубль-шість кожне число є на 7 кістках
  }

  function scoreMove(state, p, mv, rng) {
    var hand = state.players[p].hand;
    var t = tileById(hand, mv.tileId);
    var after = hand.filter(function (x) { return x.id !== t.id; });
    if (after.length === 0) return 1000;
    var ends = endsAfter(state, t, mv.side);
    var s = R.pips(t) * 1.2;
    if (R.isDouble(t)) s += 4;
    // Наскільки зручно буде ходити далі
    var playable = 0, values = {};
    for (var i = 0; i < after.length; i++) {
      if (R.hasValue(after[i], ends[0]) || R.hasValue(after[i], ends[1])) playable++;
      values[after[i].a] = 1; values[after[i].b] = 1;
    }
    s += playable * 2.2 + Object.keys(values).length * 0.6;
    // Блокування: наступні гравці, які вже пасували на ці числа
    var teams = state.config.teams;
    for (var k = 1; k <= 3; k++) {
      var q = (p + k) % 4;
      var partner = teams && (q % 2 === p % 2);
      var nv = state.players[q].noValues;
      var lacks = (nv[ends[0]] ? 1 : 0) + (nv[ends[1]] ? 1 : 0);
      var weight = k === 1 ? 1 : 0.5;
      if (partner) s -= lacks * 3 * weight;
      else s += (lacks === 2 ? 7 : lacks * 2.5) * weight;
    }
    // Підрахунок кісток: контроль числа, якого ні в кого більше немає
    for (var e = 0; e < 2; e++) {
      var v = ends[e];
      var unseen = unseenCount(state, p, v, after);
      var mine = after.filter(function (x) { return R.hasValue(x, v); }).length;
      if (unseen === 0 && mine > 0) s += 3;
      if (unseen <= 1 && mine === 0) s += 1.5; // перекриваємо кінець суперникам
    }
    // «Риба»: якщо хід блокує гру — добре лише коли в нас мало очок
    var myPips = R.handPips(after);
    if (unseenCount(state, p, ends[0], after) === 0 && unseenCount(state, p, ends[1], after) === 0 &&
        !after.some(function (x) { return R.hasValue(x, ends[0]) || R.hasValue(x, ends[1]); })) {
      s += myPips <= 10 ? 8 : -8;
    }
    return s + (rng ? rng() * 0.5 : 0);
  }

  function chooseMove(state, p, level, rng) {
    rng = rng || Math.random;
    var moves = R.legalMoves(state, p);
    if (!moves.length) return null;
    if (level === 'easy') {
      if (rng() < 0.45) return moves[Math.floor(rng() * moves.length)];
      var hand = state.players[p].hand;
      return moves.slice().sort(function (m1, m2) {
        return R.pips(tileById(hand, m2.tileId)) - R.pips(tileById(hand, m1.tileId));
      })[0];
    }
    var best = null, bestS = -Infinity;
    for (var i = 0; i < moves.length; i++) {
      var sc = scoreMove(state, p, moves[i], rng);
      if (sc > bestS) { bestS = sc; best = moves[i]; }
    }
    return best;
  }

  return { chooseMove: chooseMove, scoreMove: scoreMove };
});
