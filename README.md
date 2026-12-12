# «Strategiya / Стратегія» — sifarişli domino (Flutter web)

Живе демо: https://hackdays33-pixel.github.io/stratehiya-domino-demo/
Мови: AZ (за замовчуванням) · RU · UA — перемикач у верхній панелі.

Правила замовника (4 гравці, 28 кісток):
- Раунди ↑ 1→7, далі по 7, доки хтось не набере 100+, потім ↓ 7→6→…→1 і кінець; перемагає найбільший рахунок.
- Замовлення: Pas (0) або 1..N. Взятки: масть = старше число першої кістки, треба ходити в масть; б'є дубль масті, інакше старше друге число.
- Очки: 1 кістка 30/взятку, 2 кістки 20, 3–7 кісток 10. Точно → bid×ціна, недобір → −(bid−taken)×ціна, перебір («Vurulmayıb, yayıb yeyib») → +taken, Pas: 0 → +5, інакше +taken.

Код:
- `lib/engine/bidding.dart` — рушій (роздача, замовлення, взятки, підрахунок, фази up / hold7 / down).
- `lib/engine/bid_ai.dart` — боти й «Підказка Раміна» (Монте-Карло під точну формулу очок).
- `lib/game/trick_controller.dart`, `lib/ui/screens/trick_screen.dart` — гра, «Гнів Раміна», таблиця очок.
- `lib/i18n.dart` — тексти AZ / RU / UA.
- `tool/engine_js.dart` — експорт рушія в JS для Node-тестів (`dart compile js`).

Збірка: `flutter build web --release --base-href /stratehiya-domino-demo/` → гілка `gh-pages`.
