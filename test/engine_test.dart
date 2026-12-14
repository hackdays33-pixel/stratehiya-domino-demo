import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:stratehiya/engine/bidding.dart';
import 'package:stratehiya/engine/bid_ai.dart';

Bone b(int x, int y) => Bone(x, y);
List<TrickPlay> tr(List<Bone> l) => [for (final (i, t) in l.indexed) TrickPlay(i, t)];

/// Plays a full match with bots; returns the game.
BidGame playMatch(int seed, {bool mecbur = false, int target = targetDefault, Bot level = Bot.easy, int samples = 6}) {
  final g = BidGame(seed: seed, target: target, mecbur: mecbur);
  final ai = Advisor(Random(seed), samples: samples);
  final rnd = Random(seed * 7 + 1);
  var guard = 0;
  while (g.stage != Stage.matchOver) {
    expect(++guard < 400, true, reason: 'too many rounds');
    g.startRound();
    expect(g.hands.every((h) => h.length == g.n), true);
    expect({for (final h in g.hands) ...h}.length, 4 * g.n);
    if (rnd.nextInt(10) == 0) g.order(rnd.nextInt(4), RaminItem.values[rnd.nextInt(6)], table: rnd.nextBool());
    while (g.stage == Stage.bidding) {
      final p = g.turn;
      final v = ai.bid(g, p, level);
      expect(v >= g.minBid && v <= g.n, true);
      g.placeBid(p, v);
    }
    expect(g.turn, g.starter);
    var moves = 0;
    while (g.stage == Stage.playing) {
      expect(++moves < 200, true);
      final p = g.turn;
      if (g.sep == null && ai.wantSep(g, p)) g.startSep(p);
      if (g.sep != null) {
        int? hitter;
        for (final q in g.sepCandidates()) {
          if (ai.wantHit(g, q)) {
            hitter = q;
            break;
          }
        }
        g.sepTrick(hitter);
        continue;
      }
      g.playBone(p, ai.play(g, p, level));
    }
    final r = g.lastRecord!;
    expect(r.taken.reduce((a, c) => a + c), r.n);
  }
  return g;
}

void main() {
  group('ranking', () {
    test('Roker is the highest, then doubles, then pip sum', () {
      expect(rankOf(b(1, 0)) > rankOf(b(6, 6)), true);
      expect(rankOf(b(6, 6)) > rankOf(b(5, 5)), true);
      expect(rankOf(b(0, 0)) > rankOf(b(6, 5)), true);
      expect(rankOf(b(6, 5)) > rankOf(b(6, 4)), true);
      expect(rankOf(b(5, 4)), rankOf(b(6, 3)));
      expect(rankOf(b(2, 0)) < rankOf(b(2, 1)), true);
    });
    test('equal sum → the earlier tile wins', () {
      expect(winningIndex(tr([b(5, 4), b(6, 3), b(1, 1), b(2, 3)])), 2); // double wins
      expect(winningIndex(tr([b(5, 4), b(6, 3), b(4, 3), b(2, 3)])), 0); // 9 vs 9 → first
      expect(winningIndex(tr([b(4, 3), b(6, 3), b(5, 4), b(2, 3)])), 1);
      expect(winningIndex(tr([b(6, 6), b(1, 0), b(0, 0), b(5, 5)])), 1); // Roker beats 6:6
    });
  });

  group('follow rules (only the first tile matters)', () {
    final hand = [b(1, 0), b(5, 5), b(2, 2), b(6, 4)];
    test('Roker led → must play the highest double', () {
      expect(legalFor([b(5, 5), b(2, 2), b(6, 4)], tr([b(1, 0)])).map((t) => t.id), ['5-5']);
      expect(legalFor([b(6, 4), b(3, 1)], tr([b(1, 0)])).length, 2);
    });
    test('double led → a double or Roker', () {
      expect(legalFor(hand, tr([b(3, 3)])).map((t) => t.id).toSet(), {'0-1', '5-5', '2-2'});
      expect(legalFor([b(1, 0), b(6, 4)], tr([b(3, 3)])).map((t) => t.id), ['0-1']);
      expect(legalFor([b(6, 4), b(2, 1)], tr([b(3, 3)])).length, 2);
    });
    test('non-double led → anything, Roker included', () {
      expect(legalFor(hand, tr([b(6, 5)])).length, 4);
      expect(legalFor(hand, tr([b(6, 5), b(3, 3)])).length, 4); // the second tile does not matter
    });
  });

  group('scoring (client examples)', () {
    test('exact', () {
      expect(scoreRound(3, 3, 3), 30);
      expect(scoreRound(4, 2, 2), 20);
      expect(scoreRound(1, 1, 1), 30);
      expect(scoreRound(2, 2, 2), 40);
    });
    test('under', () {
      expect(scoreRound(5, 3, 2), -10);
      expect(scoreRound(5, 4, 2), -20);
      expect(scoreRound(2, 2, 1), -20);
      expect(scoreRound(1, 1, 0), -30);
    });
    test('over', () {
      expect(scoreRound(4, 2, 3), 3);
      expect(scoreRound(7, 4, 5), 5);
    });
    test('PAS', () {
      expect(scoreRound(3, 0, 0), 5);
      expect(scoreRound(3, 0, 2), 2);
      expect(scoreRound(1, 0, 1), 1);
    });
  });

  group('round flow', () {
    NextRound? nx(Phase p, int n, bool armed, List<int> s, [int t = 150]) => nextRoundAfter(phase: p, n: n, armed: armed, scores: s, target: t);
    test('1→7 then 7s', () {
      for (var n = 1; n < 7; n++) {
        expect(nx(Phase.up, n, false, [500, 0, 0, 0])!.n, n + 1);
      }
      final a = nx(Phase.up, 7, false, [40, 0, 0, 0])!;
      expect((a.phase, a.n, a.armed), (Phase.hold7, 7, false));
    });
    test('target reached → one more 7 → still there → Axırıncı Yeddi → 6..1', () {
      final a = nx(Phase.hold7, 7, false, [150, 0, 0, 0])!;
      expect((a.phase, a.armed, a.event), (Phase.hold7, true, 'armed'));
      final b2 = nx(Phase.hold7, 7, true, [10, 152, 0, 0])!; // anyone at target counts
      expect((b2.phase, b2.n, b2.event), (Phase.last7, 7, 'last7'));
      final c = nx(Phase.last7, 7, false, [0, 0, 0, 0])!;
      expect((c.phase, c.n), (Phase.down, 6));
      for (var n = 6; n > 1; n--) {
        expect(nx(Phase.down, n, false, [1, 2, 3, 4])!.n, n - 1);
      }
      expect(nx(Phase.down, 1, false, [1, 2, 3, 4]), null);
    });
    test('hit below the target → Axırıncı Yeddi does not count', () {
      final a = nx(Phase.hold7, 7, true, [140, 120, 0, 0])!;
      expect((a.phase, a.armed, a.event), (Phase.hold7, false, 'disarmed'));
    });
    test('reaching the target at the end of round 7 arms too', () {
      expect(nx(Phase.up, 7, false, [151, 0, 0, 0])!.armed, true);
    });
    test('target is configurable', () {
      expect(nx(Phase.hold7, 7, false, [105, 0, 0, 0], 100)!.armed, true);
      expect(nx(Phase.hold7, 7, false, [105, 0, 0, 0], 200)!.armed, false);
    });
  });

  group('Merhamet', () {
    test('tie for lowest → 3,2,1 again until a loser is clear', () {
      var r = nextRoundAfter(phase: Phase.down, n: 1, armed: false, scores: [10, 10, 50, 60], target: 150)!;
      expect((r.phase, r.n, r.event), (Phase.mercy, 3, 'mercy'));
      r = nextRoundAfter(phase: Phase.mercy, n: 3, armed: false, scores: [10, 10, 50, 60], target: 150)!;
      expect(r.n, 2);
      r = nextRoundAfter(phase: Phase.mercy, n: 1, armed: false, scores: [20, 20, 50, 60], target: 150)!;
      expect((r.phase, r.n), (Phase.mercy, 3));
      expect(nextRoundAfter(phase: Phase.mercy, n: 1, armed: false, scores: [25, 20, 50, 60], target: 150), null);
    });
    test('tie at the top is not a problem', () {
      expect(nextRoundAfter(phase: Phase.down, n: 1, armed: false, scores: [60, 60, 50, 10], target: 150), null);
    });
  });

  group('bidding & Məcbur', () {
    test('bidding starts after the starter, starter leads', () {
      final g = BidGame(seed: 3)..startRound();
      expect(g.turn, (g.starter + 1) % 4);
      for (var k = 0; k < 4; k++) {
        g.placeBid(g.turn, 0);
      }
      expect(g.stage, Stage.playing);
      expect(g.turn, g.starter);
    });
    test('Məcbur: no PAS', () {
      final g = BidGame(seed: 3, mecbur: true)..startRound();
      expect(() => g.placeBid(g.turn, 0), throwsRangeError);
      g.placeBid(g.turn, 1);
      final ai = Advisor(Random(1), samples: 4);
      expect(ai.bestBid(g, g.turn) >= 1, true);
      expect(ai.easyBid(g, g.turn) >= 1, true);
    });
    test('next round is started by the winner of the last trick', () {
      final g = BidGame(seed: 5)..startRound();
      while (g.stage == Stage.bidding) {
        g.placeBid(g.turn, 0);
      }
      while (g.stage == Stage.playing) {
        g.playBone(g.turn, g.legal(g.turn).first.id);
      }
      final w = g.lastTrickWinner!;
      g.startRound();
      expect(g.starter, w);
      expect(g.turn, (w + 1) % 4);
    });
  });

  group('vurmaq / rings', () {
    test('bust is recorded with the hitter, overtricks are orange', () {
      final g = BidGame(seed: 1);
      g.n = 2;
      g.startRound();
      g.hands[0] = [b(6, 6), b(5, 5)];
      g.hands[1] = [b(1, 0), b(4, 4)];
      g.hands[2] = [b(2, 1), b(3, 1)];
      g.hands[3] = [b(3, 2), b(4, 1)];
      g.starter = 0;
      g.stage = Stage.playing;
      g.turn = 0;
      g.bids.setAll(0, [2, 0, 1, 0]);
      g.playBone(0, '6-6');
      g.playBone(1, '0-1'); // Roker hits
      g.playBone(2, '1-2');
      g.playBone(3, '2-3');
      expect(g.busted.contains(0), true);
      expect(g.hitBy[0], 1);
      expect(g.ringState(0), 'hit');
      expect(g.ringState(1), 'over'); // PAS but took
      expect(g.ringState(2), 'filling');
    });
  });

  group('səp', () {
    BidGame setup() {
      final g = BidGame(seed: 2);
      g.n = 3;
      g.startRound();
      g.stage = Stage.playing;
      g.starter = 0;
      g.turn = 0;
      g.bids.setAll(0, [3, 1, 0, 0]);
      return g;
    }

    test('only doubles (Roker counts), at least 2 tiles, on your lead', () {
      final g = setup();
      g.hands[0] = [b(6, 6), b(1, 0), b(3, 3)];
      expect(g.canSep(0), true);
      g.hands[0] = [b(6, 6), b(5, 4), b(3, 3)];
      expect(g.canSep(0), false);
      g.hands[0] = [b(6, 6)];
      expect(g.canSep(0), false);
    });
    test('golden səp: nothing stronger is out → all tricks are mine', () {
      final g = setup();
      g.hands[0] = [b(6, 6), b(1, 0), b(5, 5)];
      g.hands[1] = [b(4, 4), b(2, 1), b(3, 1)];
      g.hands[2] = [b(3, 2), b(4, 1), b(5, 1)];
      g.hands[3] = [b(6, 1), b(6, 2), b(6, 3)];
      expect(g.sepSafe(0), true);
      g.startSep(0);
      expect(g.sep!.safe, true);
      while (g.sep != null) {
        expect(g.sepCandidates(), isEmpty);
        g.sepTrick(null);
      }
      expect(g.taken[0], 3);
      expect(g.stage, Stage.roundOver);
      expect(g.lastRecord!.deltas[0], 30);
      expect(g.lastRecord!.sepBy, 0);
    });
    test('risky səp: the holder of a stronger tile may hit', () {
      final g = setup();
      g.hands[0] = [b(5, 5), b(4, 4), b(2, 2)];
      g.hands[1] = [b(6, 6), b(2, 1), b(3, 1)];
      g.hands[2] = [b(3, 2), b(4, 1), b(5, 1)];
      g.hands[3] = [b(6, 1), b(6, 2), b(6, 3)];
      g.played.clear();
      expect(g.sepSafe(0), false);
      g.startSep(0);
      expect(g.sepCurrent, b(5, 5));
      expect(g.sepCandidates(), [1]);
      final ai = Advisor(Random(1));
      expect(ai.wantHit(g, 1), true); // bid 1, needs a trick
      g.sepTrick(1);
      expect(g.taken[1], 1);
      expect(g.busted.contains(0), true);
      expect(g.sepCandidates(), isEmpty);
      g.sepTrick(null);
      g.sepTrick(null);
      expect(g.taken[0], 2);
      expect(g.lastRecord!.deltas[0], -10);
      expect(g.lastRecord!.deltas[1], 10);
    });
    test('a satisfied player lets it go when hitting would only help the səp player', () {
      final g = setup();
      g.n = 4;
      g.bids.setAll(0, [2, 1, 0, 0]);
      g.taken[1] = 1;
      g.hands[0] = [b(5, 5), b(4, 4), b(2, 2)];
      g.hands[1] = [b(6, 6), b(2, 1), b(3, 1)];
      g.hands[2] = [b(3, 2), b(4, 1), b(5, 1)];
      g.hands[3] = [b(6, 1), b(6, 2), b(6, 3)];
      g.startSep(0);
      // player 1 already has his 1 trick: hitting = overtrick (+2 instead of +10),
      // and it would even give the səp player his exact 2 instead of an overtrick
      expect(Advisor(Random(1)).wantHit(g, 1), false);
    });
    test('a PAS player hits a səp that needs every trick when the swing is big', () {
      final g = setup();
      g.bids.setAll(0, [3, 0, 0, 0]);
      g.hands[0] = [b(5, 5), b(4, 4), b(2, 2)];
      g.hands[1] = [b(6, 6), b(2, 1), b(3, 1)];
      g.hands[2] = [b(3, 2), b(4, 1), b(5, 1)];
      g.hands[3] = [b(6, 1), b(6, 2), b(6, 3)];
      g.startSep(0);
      expect(Advisor(Random(1)).wantHit(g, 1), true); // −4 for him, −40 for the səp player
    });
  });

  group('Ramin', () {
    test('prices ÖZÜMƏ / MASAYA and immediate deduction', () {
      expect(raminPrice(RaminItem.cay, false), 5);
      expect(raminPrice(RaminItem.cay, true), 10);
      expect(raminPrice(RaminItem.corba, true), 20);
      expect(raminPrice(RaminItem.viski, false), 15);
      expect(raminPrice(RaminItem.steak, true), 50);
      expect(raminPrice(RaminItem.qizilSteak, true), 100);
      expect(raminPrice(RaminItem.siqaret, false), 3);
      final g = BidGame(seed: 1)..startRound();
      g.order(2, RaminItem.viski, table: true);
      expect(g.scores[2], -30);
      expect(g.raminTotal[2], 30);
    });
    test('leader gets one free tea per round', () {
      final g = BidGame(seed: 1)..startRound();
      g.scores.setAll(0, [40, 10, 0, 0]);
      expect(g.freeTea(0), true);
      expect(g.freeTea(1), false);
      expect(g.order(0, RaminItem.cay).cost, 0);
      expect(g.order(0, RaminItem.cay).cost, 5);
      expect(g.scores[0], 35);
    });
    test('Axırıncı Yeddi: the leader treats the table to a free golden steak', () {
      final g = BidGame(seed: 1);
      g.phase = Phase.last7;
      g.n = 7;
      g.round = 12;
      g.scores.setAll(0, [10, 160, 30, 0]);
      g.startRound();
      expect(g.goldenSteakHost, 1);
      expect(g.orders.last.item, RaminItem.qizilSteak);
      expect(g.orders.last.cost, 0);
      expect(g.scores[1], 160);
    });
  });

  group('full matches with bots', () {
    test('easy bots: 150 matches, normal + Məcbur, valid sequence, a loser', () {
      for (var seed = 1; seed <= 150; seed++) {
        final g = playMatch(seed, mecbur: seed.isEven, target: 100 + (seed % 11) * 10);
        expect(g.loser, isNotNull);
        final seq = g.history.map((r) => r.n).toList();
        expect(seq.take(7).toList(), [1, 2, 3, 4, 5, 6, 7]);
        final l7 = g.history.indexWhere((r) => r.phase == Phase.last7);
        expect(l7 > 7, true);
        expect(g.history.sublist(l7 + 1, l7 + 7).map((r) => r.n).toList(), [6, 5, 4, 3, 2, 1]);
        for (final r in g.history.skip(l7 + 7)) {
          expect(r.phase, Phase.mercy);
        }
        if (seed.isEven) {
          for (final r in g.history) {
            expect(r.bids.every((x) => x >= 1), true);
          }
        }
      }
    });
    test('smart bots: 6 matches', () {
      for (var seed = 1; seed <= 6; seed++) {
        final g = playMatch(seed, level: Bot.smart, mecbur: seed == 3, samples: 6);
        expect(g.loser, isNotNull);
      }
    });
  });
}
