import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:stratehiya/engine/rules.dart';
import 'package:stratehiya/engine/ai.dart';

void main() {
  test('тисячі симульованих матчів: правила дотримано, без зависань', () {
    var matches = 0, rounds = 0;
    final wins = [0, 0];
    for (final mode in GameMode.values) {
      for (final deal in DealType.values) {
        for (var seed = 1; seed <= 200; seed++) {
          final s = createMatch(RulesConfig(mode: mode, dealType: deal), ['A', 'B', 'C', 'D'], [true, true, true, true], seed: seed);
          final rng = Random(seed);
          final lv = [BotLevel.smart, BotLevel.easy, BotLevel.smart, BotLevel.easy];
          var guard = 0;
          while (s.status != Status.matchOver) {
            startRound(s);
            rounds++;
            expect(s.players.fold<int>(0, (a, p) => a + p.hand.length), 28);
            while (s.status == Status.playing) {
              expect(++guard < 20000, true);
              final p = s.turn;
              final m = chooseMove(s, p, lv[p], rng);
              if (m != null) {
                play(s, p, m.tileId, m.side);
              } else {
                pass(s, p);
              }
              expect(s.played.length + s.players.fold<int>(0, (a, q) => a + q.hand.length), 28);
              int? prev = s.center?.a;
              for (final pc in s.left) {
                expect(pc.a, prev);
                prev = pc.b;
              }
              if (s.left.isNotEmpty) expect(prev, s.leftEnd);
              prev = s.center?.b;
              for (final pc in s.right) {
                expect(pc.a, prev);
                prev = pc.b;
              }
            }
            expect(s.scores.every((x) => x >= 0), true);
          }
          matches++;
          if (mode != GameMode.teams) wins[s.winnerSide! % 2]++;
        }
      }
    }
    // ignore: avoid_print
    print('matches=$matches rounds=$rounds smart/easy=$wins');
  });
}
