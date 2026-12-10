# «Стратегія» — демо-концепт онлайн-доміно (Flutter + Flame)

Живе демо: https://hackdays33-pixel.github.io/stratehiya-domino-demo/
Адмін-панель (макет): https://hackdays33-pixel.github.io/stratehiya-domino-demo/admin.html

Стек демо: **Flutter (web) + Flame** — один код для Android, iOS і вебу, рендеринг на GPU.

- `lib/engine/rules.dart` — рушій правил без UI (роздача, ходи, пропуски, «доміно», «риба», очки, ціль, режими). Спецправила замовника задаються в `RulesConfig`.
- `lib/engine/ai.dart` — боти: прості та розумні (підрахунок кісток, блокування, гра на партнера).
- `lib/game/board_game.dart` — стіл на Flame: анімації кісток, автомасштаб «змійки».
- `lib/game/layout.dart` — розкладка ланцюжка з автопідбором ширини рядків.
- `lib/ui/` — меню, гра, лобі (макет), правила; стиль «нічна чайхана».
- `test/engine_test.dart` — тисячі симульованих матчів на перевірку правил.
- `web/admin.html` — макет адмін-панелі з тестовими даними.

Збірка: `flutter build web --release --base-href /stratehiya-domino-demo/` → гілка `gh-pages`.
Спецправила (безпечна/ризикована роздача, «останні сім», «Обов'язковий») — заглушки, налаштовуються під правила замовника.
