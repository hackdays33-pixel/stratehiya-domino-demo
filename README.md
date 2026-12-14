# Strateji — sifarişli domino (Flutter web)

Live: https://hackdays33-pixel.github.io/stratehiya-domino-demo/
Languages: AZ (default) · RU · UA — switch in the top bar.

Full single-player version: you + 3 bots, strictly by the client's rules (sections 1–8, 10–14 of the spec).
Online rooms and the Cütlük 2×2 mode are a separate stage and are not part of this build.

Rules implemented
- Rounds 1→7, then 7-tile rounds until someone reaches the TARGET (100–200, step 10, default 150).
  If someone is still at/above the target after the NEXT round → «Axırıncı Yeddi» (one more 7) → 6,5,4,3,2,1 → end.
  The LOWEST score loses; a tie for lowest → 3,2,1 again (Mərhəmət) until the loser is clear.
- Ranking: Roker 1:0 (star) > 6:6 > … > 0:0 > others by pip sum; equal sum → the earlier tile wins.
- Follow rule from the first tile only: Roker → everyone plays his highest double; another double → a double
  (Roker counts as a double), otherwise anything; non-double → anything.
- Bids: PAS or 1..N (Məcbur mode: min 1). Round 1 starter is random; later the winner of the last trick
  leads, and bidding starts with the player after him (the starter bids last).
- Scoring: coef 30 / 20 / 10. Exact → bid×coef; under → −coef per missing trick; over → +tricks; PAS → +5 or +tricks.
- Bid rings (red = vuruldu, orange = artıq yedi), Səpmək (golden / risky, hit-or-let-go decisions),
  Ramin's orders (ÖZÜMƏ / MASAYA, «Ramin» row in the score table, free tea for the leader, golden steak in
  Axırıncı Yeddi), table guests' jokes, Raminin qəzəbi.

Code
- `lib/engine/bidding.dart` — rules engine (pure Dart, server-ready).
- `lib/engine/bid_ai.dart` — bots (Monte Carlo under the exact scoring formula), səp / hit decisions.
- `lib/game/trick_controller.dart` — game flow, timings, Ramin, guests.
- `lib/ui/screens/*` — menu, table, rules. `lib/i18n.dart` — AZ / RU / UA texts.
- `test/engine_test.dart` — rules, scoring examples, flow, Mərhəmət, Məcbur, səp, Ramin, full bot matches.

QA hooks (`window.__dominoTargets`, auto-play) exist only with `?qa=1` and are invisible in normal use.

Build: `flutter test && flutter build web --release --base-href /stratehiya-domino-demo/` → copy `build/web` to the `gh-pages` branch.
