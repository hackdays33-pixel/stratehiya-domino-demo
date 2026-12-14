// UI languages: AZ (default) / RU / UA. The choice is kept in localStorage.
import 'package:flutter/foundation.dart';
import 'util/web_bridge.dart';

const langs = ['az', 'ru', 'uk'];
const langLabels = {'ru': 'RU', 'az': 'AZ', 'uk': 'UA'};
final lang = ValueNotifier<String>(_initLang());

String _initLang() {
  final v = readPref('str_lang');
  return langs.contains(v) ? v! : 'az';
}

void setLang(String l) {
  lang.value = l;
  writePref('str_lang', l);
}

void cycleLang() => setLang(langs[(langs.indexOf(lang.value) + 1) % langs.length]);

int get _i => lang.value == 'ru' ? 0 : (lang.value == 'uk' ? 1 : 2);

const Map<String, List<String>> _t = {
  // key: [ru, uk, az]
  'brand': ['Strateji', 'Strateji', 'Strateji'],
  'subtitle': ['ДОМИНО НА ЗАКАЗ · 4 ИГРОКА', 'ДОМІНО НА ЗАМОВЛЕННЯ · 4 ГРАВЦІ', 'SİFARİŞLİ DOMİNO · 4 OYUNÇU'],
  'chayxana': ['БАКИНСКАЯ ЧАЙХАНА', 'БАКИНСЬКА ЧАЙХАНА', 'BAKI ÇAYXANASI'],
  'play': ['Играть с ботами', 'Грати з ботами', 'Botlarla oyna'],
  'rules': ['Правила', 'Правила', 'Qaydalar'],
  'language': ['Язык', 'Мова', 'Dil'],
  'bots': ['Боты', 'Боти', 'Botlar'],
  'easy': ['Простые', 'Прості', 'Sadə'],
  'smart': ['Умные', 'Розумні', 'Ağıllı'],
  'mode': ['Режим игры', 'Режим гри', 'Oyun tərzi'],
  'modeNormal': ['Обычный', 'Звичайний', 'Adi'],
  'modeMecbur': ['Məcbur', 'Məcbur', 'Məcbur'],
  'mecburNote': ['Məcbur: паса нет, каждый заказывает минимум 1.', 'Məcbur: пасу немає, кожен замовляє щонайменше 1.', 'Məcbur: PAS yoxdur, hər kəs ən azı 1 deyir.'],
  'normalNote': ['Обычный: можно сказать ПАС или 1…N.', 'Звичайний: можна сказати ПАС або 1…N.', 'Adi: PAS və ya 1…N demək olar.'],
  'target': ['Цель (очки)', 'Ціль (очки)', 'Hədəf (xal)'],
  'targetNote': ['от 100 до 200, шаг 10 · по умолчанию 150', 'від 100 до 200, крок 10 · за замовчуванням 150', '100-dən 200-ə qədər, 10-10 · seçilməsə 150'],
  'menuGreet': ['Салам! Я Рамин, чайчи. Садитесь — чай в армуду уже несу.', 'Салам! Я Рамін, чайчі. Сідайте — чай в армуду вже несу.', 'Salam! Mən Ramin, çaycıyam. Buyurun, əyləşin — armudu stəkanda çay gəlir.'],
  'menuRules': ['Туры 1→7, дальше по 7 до цели, «Axırıncı Yeddi», затем 6→1. Меньше всех очков — проиграл.', 'Тури 1→7, далі по 7 до цілі, «Axırıncı Yeddi», потім 6→1. Найменше очок — програв.', 'Turlar 1→7, sonra hədəfə qədər 7 daşla, «Axırıncı Yeddi», sonra 6→1. Xalı ən az olan uduzur.'],
  'phase_up': ['↑ 1→7', '↑ 1→7', '↑ 1→7'],
  'phase_hold7': ['7 до цели', '7 до цілі', '7 · hədəfə qədər'],
  'phase_last7': ['Axırıncı Yeddi', 'Axırıncı Yeddi', 'Axırıncı Yeddi'],
  'phase_down': ['↓ 6→1', '↓ 6→1', '↓ 6→1'],
  'phase_mercy': ['Merhamet 3·2·1', 'Merhamet 3·2·1', 'Mərhəmət 3·2·1'],
  'targetChip': ['Цель {t}', 'Ціль {t}', 'Hədəf {t}'],
  'round': ['Тур {r}', 'Тур {r}', 'Tur {r}'],
  'trick': ['Взятка {k}/{n}', 'Взятка {k}/{n}', 'Əl {k}/{n}'],
  'bidShort': ['Заказ', 'Замов.', 'Sifariş'],
  'takenShort': ['Взял', 'Взяв', 'Aldı'],
  'pas': ['ПАС', 'ПАС', 'PAS'],
  'thinking': ['думает…', 'думає…', 'düşünür…'],
  'bidding': ['заказ…', 'замовляє…', 'sifariş…'],
  'yourBid': ['Ваш заказ: сколько взяток возьмёте?', 'Ваше замовлення: скільки взяток візьмете?', 'Sifarişiniz: neçə əl alacaqsınız?'],
  'yourBidShort': ['Ваш заказ', 'Ваше замовлення', 'Sifarişiniz'],
  'yourTurn': ['Ваш ход', 'Ваш хід', 'Sizin gedişiniz'],
  'turnOf': ['Ход: {name}', 'Хід: {name}', 'Gediş: {name}'],
  'bidOf': ['Заказывает: {name}', 'Замовляє: {name}', 'Sifariş deyir: {name}'],
  'roundOver': ['Тур завершён', 'Тур завершено', 'Tur bitdi'],
  'leadAny': ['Вы заходите: любая костяшка', 'Ви заходите: будь-яка кістка', 'Siz başlayırsınız: istənilən daş'],
  'rule_highestDouble': ['Зашли Рокером: кладите самый большой дубль', 'Зайшли Рокером: кладіть найбільший дубль', 'Roker gəldi: ən böyük cütünüzü atın'],
  'rule_double': ['Зашли дублем: нужен дубль (Рокер тоже дубль)', 'Зайшли дублем: потрібен дубль (Рокер теж дубль)', 'Cüt gəldi: cüt atmalısınız (Roker də cütdür)'],
  'rule_free': ['Не дубль: можно любую, Рокер тоже', 'Не дубль: можна будь-яку, Рокер теж', 'Cüt deyil: istənilən daş, Roker də olar'],
  'rule_none': ['Дубля нет — любая костяшка', 'Дубля немає — будь-яка кістка', 'Cütünüz yoxdur — istənilən daş'],
  'chipFree': ['Свободный ход', 'Вільний хід', 'Sərbəst'],
  'chipDouble': ['Нужен дубль', 'Потрібен дубль', 'Cüt lazımdır'],
  'chipHighest': ['Старший дубль', 'Найбільший дубль', 'Ən böyük cüt'],
  'notLegal': ['Эту костяшку сейчас класть нельзя', 'Цю кістку зараз класти не можна', 'Bu daşı indi atmaq olmaz'],
  'trickWon': ['{name} забирает взятку', '{name} забирає взятку', '{name} əli aldı'],
  'youTook': ['Взятка ваша!', 'Взятка ваша!', 'Əl sizindir!'],
  'roundStart': ['Тур {r}: {n}. Первый ход: {name}', 'Тур {r}: {n}. Перший хід: {name}', 'Tur {r}: {n}. İlk gediş: {name}'],
  'last7Start': ['AXIRINCI YEDDİ! Последняя семёрка', 'AXIRINCI YEDDİ! Остання сімка', 'AXIRINCI YEDDİ!'],
  'starter': ['1-й ход', '1-й хід', '1-ci gediş'],
  'ev_armed': ['Цель {t} достигнута! Если в конце следующего тура кто-то будет на цели — «Axırıncı Yeddi».', 'Ціль {t} досягнуто! Якщо наприкінці наступного туру хтось буде на цілі — «Axırıncı Yeddi».', 'Hədəf {t} xala çatıldı! Növbəti turu kimsə hədəfdə bitirsə — «Axırıncı Yeddi».'],
  'ev_disarmed': ['Никто не удержался на цели — играем дальше по 7.', 'Ніхто не втримався на цілі — граємо далі по 7.', 'Hədəfdə qalan olmadı — 7 daşla davam edirik.'],
  'ev_last7': ['Следующий тур — «Axırıncı Yeddi»! Потом 6→1.', 'Наступний тур — «Axırıncı Yeddi»! Потім 6→1.', 'Növbəti tur — «Axırıncı Yeddi»! Sonra 6→1.'],
  'ev_down': ['Теперь обратно: 6, 5, 4, 3, 2, 1.', 'Тепер назад: 6, 5, 4, 3, 2, 1.', 'İndi geriyə: 6, 5, 4, 3, 2, 1.'],
  'ev_mercy': ['Merhamet! Ничья внизу — ещё раз 3, 2, 1.', 'Merhamet! Нічия внизу — ще раз 3, 2, 1.', 'Mərhəmət! Ən az xalda bərabərlik — yenə 3, 2, 1.'],
  'roundEnd': ['Итоги тура', 'Підсумки туру', 'Turun nəticələri'],
  'colPlayer': ['Игрок', 'Гравець', 'Oyunçu'],
  'colBid': ['Заказ', 'Замов.', 'Dedi'],
  'colTaken': ['Взял', 'Взяв', 'Aldı'],
  'colDelta': ['Очки', 'Очки', 'Xal'],
  'colTotal': ['Итого', 'Разом', 'Cəmi'],
  'k_exact': ['точно', 'точно', 'dəqiq'],
  'k_under': ['недобор', 'недобір', 'əskik'],
  'k_over': ['перебор', 'перебір', 'artıq yedi'],
  'k_pass': ['пас', 'пас', 'pas'],
  'k_passTook': ['пас, взял', 'пас, взяв', 'pas, aldı'],
  'k_hit': ['вурулду', 'вурулду', 'vuruldu'],
  'nextRound': ['Следующий тур', 'Наступний тур', 'Növbəti tur'],
  'nextIs': ['Дальше: {n} · {phase}', 'Далі: {n} · {phase}', 'Növbəti: {n} · {phase}'],
  'youLost': ['Вы проиграли — счёт за чай ваш!', 'Ви програли — рахунок за чай ваш!', 'Uduzdunuz — çayın hesabı sizdən!'],
  'loserIs': ['Проиграл: {name}', 'Програв: {name}', 'Uduzan: {name}'],
  'loserSub': ['Меньше всех очков — он и платит Рамину.', 'Найменше очок — він і платить Раміну.', 'Xalı ən az olan — Raminin hesabını o ödəyir.'],
  'matchSummary': ['ИТОГ · МЕНЬШЕ ВСЕХ ОЧКОВ — ПРОИГРАЛ', 'ПІДСУМОК · НАЙМЕНШЕ ОЧОК — ПРОГРАВ', 'NƏTİCƏ · XALI ƏN AZ OLAN UDUZUR'],
  'again': ['Ещё партия', 'Ще партія', 'Yenə oyna'],
  'menu': ['Меню', 'Меню', 'Menyu'],
  'scoreboard': ['Таблица очков', 'Таблиця очок', 'Xal cədvəli'],
  'close': ['Закрыть', 'Закрити', 'Bağla'],
  'noRounds': ['Пока нет сыгранных туров', 'Ще немає зіграних турів', 'Hələ oynanmış tur yoxdur'],
  'sbHint': ['в ячейке: заказ/взял · очки · итог', 'у клітинці: замовлення/взяв · очки · разом', 'xanada: dedi/aldı · xal · cəmi'],
  'raminRow': ['Рамин', 'Рамін', 'Ramin'],
  'totalRow': ['Итого', 'Разом', 'Cəmi'],
  'stay': ['Играть дальше', 'Грати далі', 'Davam et'],
  'leave': ['Выйти в меню', 'Вийти в меню', 'Menyuya çıx'],
  'sound': ['Звук', 'Звук', 'Səs'],
  'back': ['Назад', 'Назад', 'Geri'],
  'wrath': ['ГНЕВ РАМИНА!', 'ГНІВ РАМІНА!', 'RAMİNİN QƏZƏBİ!'],
  'perTrick': ['коэф. {p}', 'коеф. {p}', 'əmsal {p}'],
  'wrathWho': ['{name}: заказ {b} — уже не выполнить!', '{name}: замовлення {b} — уже не виконати!', '{name}: sifariş {b} — artıq alınmayacaq!'],
  'wrathWhoHit': ['{hitter} вурду {name}! Заказ {b} не выполнить', '{hitter} вурду {name}! Замовлення {b} не виконати', '{hitter} {name}-i vurdu! Sifariş {b} alınmayacaq'],
  'tilesWord1': ['костяшка', 'кістка', 'daş'],
  'tilesWord2': ['костяшки', 'кістки', 'daş'],
  'tilesWord5': ['костяшек', 'кісток', 'daş'],
  'rulesTitle': ['Правила «Strateji»', 'Правила «Strateji»', 'Qaydalar: «Strateji»'],
  'sepBtn': ['SƏP', 'SƏP', 'SƏP'],
  'sepGoldBtn': ['ЗОЛОТОЙ SƏP', 'ЗОЛОТИЙ SƏP', 'QIZIL SƏP'],
  'sepSubSafe': ['все оставшиеся взятки ваши', 'усі решта взяток ваші', 'qalan əllərin hamısı sizindir'],
  'sepSubRisky': ['рискованно: у кого-то может быть старше', 'ризиковано: у когось може бути старша', 'riskli: kimdəsə daha böyük ola bilər'],
  'sepGolden': ['{name} — ЗОЛОТОЙ SƏP!', '{name} — ЗОЛОТИЙ SƏP!', '{name} — QIZIL SƏP!'],
  'sepRisky': ['{name} делает SƏP — «всё моё»!', '{name} робить SƏP — «усе моє»!', '{name} SƏP etdi — «hamısı mənimdir»!'],
  'sepHit': ['{name} вурду səp {who}!', '{name} вурду səp {who}!', '{name} {who}-in səpini vurdu!'],
  'sepAskTitle': ['{name} сделал SƏP!', '{name} зробив SƏP!', '{name} SƏP etdi!'],
  'sepAskBody': ['На столе {d}. У вас старше: {t}. Вурмак (забрать эту взятку) или отпустить?', 'На столі {d}. У вас старша: {t}. Вурмак (забрати цю взятку) чи відпустити?', 'Yerdə {d}. Sizdə daha böyüyü var: {t}. Vurursunuz (bu əli alırsınız), yoxsa buraxırsınız?'],
  'sepAskYou': ['Ваш заказ {b}, взято {k}.', 'Ваше замовлення {b}, взято {k}.', 'Sifarişiniz {b}, alınıb {k}.'],
  'hitBtn': ['Вурмак!', 'Вурмак!', 'Vur!'],
  'letBtn': ['Отпустить', 'Відпустити', 'Burax'],
  'raminMenu': ['Заказ у Рамина', 'Замовлення в Раміна', 'Ramindən sifariş'],
  'raminMenuSub': ['Очки списываются сразу и пишутся в таблицу строкой «Рамин».', 'Очки списуються одразу й пишуться в таблицю рядком «Рамін».', 'Xal dərhal çıxılır və cədvəldə «Ramin» kimi yazılır.'],
  'ozume': ['ÖZÜMƏ · себе', 'ÖZÜMƏ · собі', 'ÖZÜMƏ'],
  'masaya': ['MASAYA · всем', 'MASAYA · всім', 'MASAYA'],
  'freeTea': ['Вы лидер: один чай за тур — бесплатно', 'Ви лідер: один чай за тур — безкоштовно', 'Liderisiniz: hər turda bir çay PULSUZ'],
  'free': ['бесплатно', 'безкоштовно', 'pulsuz'],
  'raminSpent': ['Вы потратили у Рамина: {p}', 'Ви витратили в Раміна: {p}', 'Ramində xərcləmisiniz: {p} xal'],
  'item_cay': ['Чай', 'Чай', 'Çay'],
  'item_corba': ['Суп', 'Суп', 'Çorba'],
  'item_viski': ['Виски', 'Віскі', 'Viski'],
  'item_steak': ['Стейк', 'Стейк', 'Steyk'],
  'item_qizilSteak': ['Золотой стейк', 'Золотий стейк', 'Qızıl steyk'],
  'item_siqaret': ['Сигарета', 'Цигарка', 'Siqaret'],
  'servedSelf': ['{name}: {item}! Сейчас принесу. −{p}', '{name}: {item}! Зараз принесу. −{p}', '{name}: {item}! Bu dəqiqə. −{p}'],
  'servedTable': ['{name} угощает стол: {item} всем! −{p}', '{name} пригощає стіл: {item} усім! −{p}', '{name} masaya qonaq edir: hamıya {item}! −{p}'],
  'servedFree': ['Лидеру чай за счёт заведения, {name}!', 'Лідеру чай за рахунок закладу, {name}!', 'Liderə çay müəssisədən, {name}!'],
  'servedSelfYou': ['{item} для вас! Сейчас принесу. −{p}', '{item} для вас! Зараз принесу. −{p}', '{item} sizə! Bu dəqiqə. −{p}'],
  'servedTableYou': ['Вы угощаете стол: {item} всем! −{p}', 'Ви пригощаєте стіл: {item} усім! −{p}', 'Masaya qonaq edirsiniz: hamıya {item}! −{p}'],
  'servedFreeYou': ['Лидеру чай за счёт заведения — прошу!', 'Лідеру чай за рахунок закладу — прошу!', 'Liderə çay müəssisədən — buyurun!'],
  'goldenSteak': ['{name} угощает всех золотым стейком! Ням… и я кусочек!', '{name} пригощає всіх золотим стейком! Ням… і я шматочок!', '{name} hamını qızıl steykə qonaq edir! Mən də bir loxma…'],
  'raminBtn': ['Рамин', 'Рамін', 'Ramin'],
  'sbRamin': ['☕ строка «Рамин» — заказы у чайчи', '☕ рядок «Рамін» — замовлення в чайчі', '☕ «Ramin» sətri — çaycıya sifarişlər'],
};

const Map<String, List<List<String>>> _lists = {
  'botNames': [
    ['Вы', 'Эльвин', 'Айсель', 'Камран'],
    ['Ви', 'Ельвін', 'Айсель', 'Камран'],
    ['Siz', 'Elvin', 'Aysel', 'Kamran'],
  ],
  'guests': [
    ['Мехди-эми', 'Эдик', 'Пеле', 'Худу', 'Шамиль', 'Меги'],
    ['Мехді-емі', 'Едік', 'Пеле', 'Худу', 'Шаміль', 'Мегі'],
    ['Mehdi əmi', 'Edik', 'Pele', 'Xudu', 'Şamil', 'Meqi'],
  ],
  'wrathLines': [
    ['Заказал — отвечай! Чай остыл от вашего недобора!', 'Э, уважаемый! Тут чайхана, а не благотворительность!', 'Столько заказать и не взять? Даже сахар покраснел!', 'Ещё один такой заказ — и чай будет без лимона!'],
    ['Замовив — відповідай! Чай вистиг від вашого недобору!', 'Е, шановний! Тут чайхана, а не благодійність!', 'Стільки замовити й не взяти? Навіть цукор почервонів!', 'Ще одне таке замовлення — і чай буде без лимона!'],
    ['Sifariş verdin — cavab ver! Çay sənin əskiyindən soyudu!', 'Ay qardaş! Bura çayxanadır, xeyriyyə deyil!', 'Bu qədər deyib almamaq? Qənd də qızardı!', 'Bir də belə sifariş — çayı limonsuz içəcəksən!'],
  ],
  'greet': [
    ['Салам! Заказывайте с умом — я всё записываю.', 'Добро пожаловать! Чай горячий, взятки — ещё горячее.'],
    ['Салам! Замовляйте з розумом — я все записую.', 'Ласкаво просимо! Чай гарячий, взятки — ще гарячіші.'],
    ['Salam! Ağılla deyin — hamısını yazıram.', 'Xoş gəlmisiniz! Çay isti, əllər daha isti.'],
  ],
  'exact': [
    ['Точно в заказ! Вот это стратегия.', 'Слово сдержали — уважаю!'],
    ['Точно в замовлення! Оце стратегія.', 'Слово дотримали — поважаю!'],
    ['Düz sifarişə! Budur strategiya.', 'Sözünüzün üstündə durdunuz — hörmət!'],
  ],
  'over': [
    ['Перебор! Не вурулду — «артыг йеди», очки только за взятки.', 'Лишние взятки — копейки, а не очки.'],
    ['Перебір! Не вурулду — «артиг йеді», очки лише за взятки.', 'Зайві взятки — копійки, а не очки.'],
    ['Vurulmadı, artıq yedi! Yalnız aldığı əllər qədər xal.', 'Artıq əllər — qəpik-quruş.'],
  ],
  'win': [
    ['Партия окончена! Проигравший платит за чай.'],
    ['Партію завершено! Той, хто програв, платить за чай.'],
    ['Oyun bitdi! Uduzan çayın pulunu verir.'],
  ],
  'lose': [
    ['Эх… Сегодня чай за ваш счёт. В следующий раз отыграетесь!'],
    ['Ех… Сьогодні чай за ваш рахунок. Наступного разу відіграєтеся!'],
    ['Eh… Bu gün çay sizdən. Növbəti dəfə qisas alarsınız!'],
  ],
  'specHit': [
    ['{hitter} вурду {name}! Без жалости!', 'Ай-ай, {name}, тебя вурдули как мальчишку!', '{hitter}, ты зачем так с {name}? Красиво!', 'Вот это удар! {name}, держись.'],
    ['{hitter} вурду {name}! Без жалю!', 'Ай-ай, {name}, тебе вурдули як хлопчика!', '{hitter}, навіщо ти так з {name}? Красиво!', 'Оце удар! {name}, тримайся.'],
    ['{hitter} {name}-i vurdu! Rəhm etmədi!', 'Ay-ay, {name}, səni uşaq kimi vurdular!', '{hitter}, {name}-ə niyə belə etdin? Gözəl!', 'Budur zərbə! {name}, möhkəm ol.'],
  ],
  'specMiss': [
    ['{name}, сказал — а взять забыл?', '{name}, заказ большой, а руки короткие!', 'Слово дал, {name}, а взятки где?'],
    ['{name}, сказав — а взяти забув?', '{name}, замовлення велике, а руки короткі!', 'Слово дав, {name}, а взятки де?'],
    ['{name}, dedin — almağı unutdun?', '{name}, sifariş böyük, əl qısa!', 'Söz verdin, {name}, bəs əllər hanı?'],
  ],
  'specBehind': [
    ['{name}, ты так отстал, что тебя уже не видно!', '{name}, может, ещё чаю? Думать помогает.', '{name}, не спеши домой — догоняй!'],
    ['{name}, ти так відстав, що тебе вже не видно!', '{name}, може, ще чаю? Думати допомагає.', '{name}, не поспішай додому — наздоганяй!'],
    ['{name}, elə geri qaldın ki, görünmürsən!', '{name}, bəlkə bir çay da? Fikirləşməyə kömək edir.', '{name}, evə tələsmə — çat bizə!'],
  ],
  'quipHit': [
    ['Извини, {name}, ничего личного!', 'Это тебе за прошлый тур, {name}!', 'Чай остыл, {name}? Мой — горячий!'],
    ['Вибач, {name}, нічого особистого!', 'Це тобі за минулий тур, {name}!', 'Чай вистиг, {name}? Мій — гарячий!'],
    ['Bağışla, {name}, şəxsi heç nə yoxdur!', 'Bu keçən tura görə, {name}!', 'Çayın soyudu, {name}? Mənimki isti!'],
  ],
  'quipSad': [
    ['Эх… Рамин, неси валидол.', 'Ну всё, я обиделся.', 'Это была стратегия. Сложная.'],
    ['Ех… Рамін, неси валідол.', 'Ну все, я образився.', 'Це була стратегія. Складна.'],
    ['Eh… Ramin, validol gətir.', 'Hə, mən incidim.', 'Bu strategiya idi. Mürəkkəb.'],
  ],
  'quipExact': [
    ['Как часы!', 'Сказал — сделал.', 'Учитесь, пока я жив.'],
    ['Як годинник!', 'Сказав — зробив.', 'Вчіться, поки я живий.'],
    ['Saat kimi!', 'Dedim — etdim.', 'Öyrənin, nə qədər ki, sağam.'],
  ],
  'quipSep': [
    ['Səp! Кто смелый — вурмак!', 'Всё моё, если никто не против…'],
    ['Səp! Хто сміливий — вурмак!', 'Усе моє, якщо ніхто не проти…'],
    ['Səp! Kim cəsurdursa — vursun!', 'Hamısı mənimdir, etiraz yoxdursa…'],
  ],
  'quipSepGold': [
    ['Золотой! Не спорьте.', 'Всё моё. Рамин, записывай.'],
    ['Золотий! Не сперечайтеся.', 'Усе моє. Раміне, записуй.'],
    ['Qızıl səp! Mübahisə etməyin.', 'Hamısı mənimdir. Ramin, yaz.'],
  ],
};

const Map<String, List<List<String>>> rulesText = {
  'sections': [
    [
      '1. Общее|«Strateji» — 4 игрока (вы + 3 бота), набор дубль-шесть (28 костяшек), новая раздача каждый тур. Режимы: обычный и Məcbur.',
      '2. Ход игры|Туры: 1, 2, 3, 4, 5, 6, 7 костяшек. Дальше играем по 7, пока кто-то не наберёт ЦЕЛЬ (100–200, по умолчанию 150). Если и следующий тур кто-то закончит на цели или выше — играется «Axırıncı Yeddi» (ещё один тур на 7), потом обратно 6, 5, 4, 3, 2, 1. После тура на 1 костяшку игра окончена: у кого МЕНЬШЕ всех очков — проиграл.',
      '3. Старшинство|Рокер 1:0 (со звездой) старше всех, потом дубли 6:6 > 5:5 > … > 0:0, потом остальные по сумме очков. При равной сумме старше та, что положена РАНЬШЕ.',
      '4. Обязательный ход|Смотрят только на ПЕРВУЮ костяшку взятки. Рокер → каждый кладёт свой самый большой дубль. Другой дубль → нужно положить дубль (Рокер тоже считается дублем); нет дубля — любая. Не дубль → можно любую, Рокер тоже. Взятку берёт самая старшая костяшка, взявший заходит следующим.',
      '5. Заказ|ПАС или от 1 до числа костяшек. Первый тур начинает случайный игрок; дальше начинает тот, кто взял ПОСЛЕДНЮЮ взятку прошлого тура, а заказывать первым начинает следующий за ним игрок.',
      '7. Вурмак и йемек|Кольцо над игроком — его заказ, долька за взятку, заполняется по мере взяток. Если соперники забрали взятки и заказ уже не выполнить — игрока «вурдули», кольцо КРАСНОЕ. Взявший больше заказа не «вурулду» — «артыг йеди», кольцо ОРАНЖЕВОЕ.',
      '8. Режим Məcbur|Паса нет: каждый тур каждый заказывает минимум 1. Остальное как обычно. Выбирается в главном меню.',
      '10. Səpmək|Если ваш заход и у вас остались ТОЛЬКО дубли (Рокер тоже дубль), минимум 2, — жмите золотую «Səp»: «всё моё». Если все дубли старше ваших и Рокер уже вышли — ЗОЛОТОЙ səp, все оставшиеся взятки ваши. Иначе это риск: у кого есть костяшка старше, тот сам решает — вурмак (забрать эту взятку) или отпустить. Вурмак не всегда выгоден: если свой заказ уже взял — будет перебор. Неудачный səp считается как обычно.',
      '11. Axırıncı Yeddi|Считается, только если после достижения цели сыгран ещё один тур и кто-то закончил его на цели. Если достигшего цели «вурдули» и на цели никого не осталось — играем дальше по 7. В «Axırıncı Yeddi» лидер угощает всех золотым стейком Рамина.',
      '12. Merhamet|Если после тура на 1 костяшку у двух и более игроков одинаково меньше всех очков — снова 3, 2, 1 (очки как обычно), пока проигравший не определится.',
      '13. Заказы у Рамина|Кнопка-стакан у вашего места. У каждого блюда две цены: ÖZÜMƏ (себе) и MASAYA (всем, вдвое дороже): чай 5/10, суп 10/20, виски 15/30, стейк 25/50, золотой стейк 50/100, сигарета 3/6. Очки списываются сразу, в таблице — строка «Рамин». Лидеру раз за тур чай бесплатно.',
      '14. Гости|Мехди-эми, Эдик, Пеле, Худу, Шамиль и Меги смотрят игру и шутят, когда кого-то вурдули, кто-то не взял заказ или сильно отстал.',
    ],
    [
      '1. Загальне|«Strateji» — 4 гравці (ви + 3 боти), набір дубль-шість (28 кісток), нова роздача щотуру. Режими: звичайний і Məcbur.',
      '2. Перебіг гри|Тури: 1, 2, 3, 4, 5, 6, 7 кісток. Далі граємо по 7, доки хтось не набере ЦІЛЬ (100–200, за замовчуванням 150). Якщо й наступний тур хтось закінчить на цілі або вище — грається «Axırıncı Yeddi» (ще один тур на 7), потім назад 6, 5, 4, 3, 2, 1. Після туру на 1 кістку гра закінчена: у кого НАЙМЕНШЕ очок — програв.',
      '3. Старшинство|Рокер 1:0 (із зіркою) старший за всіх, далі дублі 6:6 > 5:5 > … > 0:0, далі решта за сумою очок. За рівної суми старша та, що покладена РАНІШЕ.',
      '4. Обовʼязковий хід|Дивляться лише на ПЕРШУ кістку взятки. Рокер → кожен кладе свій найбільший дубль. Інший дубль → треба покласти дубль (Рокер теж вважається дублем); немає дубля — будь-яка. Не дубль → можна будь-яку, Рокер теж. Взятку бере найстарша кістка, хто взяв — заходить наступним.',
      '5. Замовлення|ПАС або від 1 до кількості кісток. Перший тур починає випадковий гравець; далі починає той, хто взяв ОСТАННЮ взятку минулого туру, а замовляти першим починає наступний за ним гравець.',
      '7. Вурмак і йемек|Кільце над гравцем — його замовлення, долька за взятку, заповнюється зі взятками. Якщо суперники забрали взятки й замовлення вже не виконати — гравця «вурдули», кільце ЧЕРВОНЕ. Хто взяв більше замовлення, не «вурулду» — «артиг йеді», кільце ПОМАРАНЧЕВЕ.',
      '8. Режим Məcbur|Пасу немає: щотуру кожен замовляє щонайменше 1. Решта як звичайно. Обирається в головному меню.',
      '10. Səpmək|Якщо ваш захід і у вас лишилися ЛИШЕ дублі (Рокер теж дубль), щонайменше 2, — тисніть золоту «Səp»: «усе моє». Якщо всі дублі, старші за ваші, і Рокер уже вийшли — ЗОЛОТИЙ səp, усі решта взяток ваші. Інакше це ризик: у кого є старша кістка, той сам вирішує — вурмак (забрати цю взятку) чи відпустити. Вурмак не завжди вигідний: якщо своє замовлення вже взяв — буде перебір. Невдалий səp рахується як звичайно.',
      '11. Axırıncı Yeddi|Рахується, лише якщо після досягнення цілі зіграно ще один тур і хтось закінчив його на цілі. Якщо того, хто досяг цілі, «вурдули» й на цілі нікого не лишилося — граємо далі по 7. В «Axırıncı Yeddi» лідер пригощає всіх золотим стейком Раміна.',
      '12. Merhamet|Якщо після туру на 1 кістку у двох і більше гравців однаково найменше очок — знову 3, 2, 1 (очки як звичайно), доки той, хто програв, не визначиться.',
      '13. Замовлення в Раміна|Кнопка-склянка біля вашого місця. У кожної страви дві ціни: ÖZÜMƏ (собі) і MASAYA (усім, удвічі дорожче): чай 5/10, суп 10/20, віскі 15/30, стейк 25/50, золотий стейк 50/100, цигарка 3/6. Очки списуються одразу, у таблиці — рядок «Рамін». Лідеру раз за тур чай безкоштовно.',
      '14. Гості|Мехді-емі, Едік, Пеле, Худу, Шаміль і Мегі дивляться гру й жартують, коли когось вурдули, хтось не взяв замовлення або сильно відстав.',
    ],
    [
      '1. Ümumi|«Strateji» — 4 oyunçu (siz + 3 bot), düşeş dəsti (28 daş), hər turda yeni paylanma. Rejimlər: adi və Məcbur.',
      '2. Oyunun axışı|Turlar: 1, 2, 3, 4, 5, 6, 7 daş. Sonra kimsə HƏDƏF xala (100–200, seçilməsə 150) çatana qədər 7 daşla davam edilir. Biri hədəfə çatıb SONRAKİ turu da hədəfdə və ya üstündə bitirsə, AXIRINCI YEDDİ oynanır, sonra 6, 5, 4, 3, 2, 1 daşla geri qayıdılır. 1 daşlı turdan sonra oyun bitir: xalı ən AZ olan UDUZUR.',
      '3. Daşların böyüklüyü|Roker 1:0 (ulduzlu daş) ən böyükdür, sonra cütlər 6:6 > 5:5 > … > 0:0, sonra qalanları toplamına görə. Toplamı bərabər olanlardan ƏVVƏL atılan böyükdür.',
      '4. Şərt|Yalnız gedişin İLK daşına baxılır. Roker → hər kəs əlindəki ƏN BÖYÜK cütü atır. Başqa cüt → cüt atmaq məcburidir (Roker də cüt sayılır); cüt yoxdursa — istənilən. Cüt deyil → istənilən daş, Roker də. Əli ən böyük daşı atan alır və növbəti gedişə o başlayır.',
      '5. Sifariş|PAS və ya 1-dən əldəki daş sayına qədər. 1-ci turu təsadüfi oyunçu başlayır; sonrakı turlarda əvvəlki turun SON əlini alan başlayır, ilk sözü isə ondan SONRAKİ oyunçu deyir.',
      '7. Vurmaq və yemək|Oyunçunun üstündəki HALQA — sifarişidir: hər dilim bir əl, aldıqca dolur. Rəqiblər əlləri alıb sifariş artıq alınmırsa — oyunçu VURULDU, halqa QIRMIZI. Dediyindən çox alan vurulmur — ARTIQ YEYİR, halqa NARINCI.',
      '8. Məcbur rejimi|PAS yoxdur: hər turda hər kəs ən azı 1 deyir. Qalan qaydalar eynidir. Ana səhifədə seçilir.',
      '10. Səpmək|Gediş sizdədirsə və əlinizdə YALNIZ cütlər qalıbsa (Roker də cütdür, ən azı 2 daş) — qızıl «Səp» düyməsini basın: «hamısı mənimdir». Sizin cütlərdən böyük cütlər və Roker artıq oynanıbsa — QIZIL SƏP, qalan əllərin hamısı sizindir. Yoxsa risklidir: sizinkindən böyük daş kimdədirsə, O ÖZÜ seçir — vurub o əli alır, ya da buraxır. Vurmaq həmişə sərfəli deyil: sifarişini tutmuş oyunçu vursa, artıq yeyər. Səhv səp adi qaydada hesablanır.',
      '11. Axırıncı Yeddi|Yalnız hədəfə çatandan sonra daha bir tur oynanıb kimsə onu hədəfdə bitirəndə sayılır. Hədəfə çatan vurulub düşərsə və hədəfdə heç kim qalmazsa — 7 daşla davam edilir. Axırıncı Yeddidə xalı ən çox olan hamını Raminin qızıl steykinə qonaq edir.',
      '12. Mərhəmət|1 daşlı turdan sonra 2 və ya daha çox oyunçunun xalı ən az və bərabərdirsə, oyun bitmir: yenə 3, 2, 1 daşla oynanır (xallar həmişəki kimi), uduzan bəlli olana qədər.',
      '13. Ramindən sifariş|Yerinizin yanındakı stəkan düyməsi. Hər sifarişin 2 qiyməti var: ÖZÜMƏ (yalnız sizə) və MASAYA (hamıya, iki qat): çay 5/10, çorba 10/20, viski 15/30, steyk 25/50, qızıl steyk 50/100, siqaret 3/6. Xal dərhal çıxılır və cədvəldə «Ramin» kimi görünür. Lider hər turda bir çayı PULSUZ alır.',
      '14. Masanın qonaqları|Mehdi əmi, Edik, Pele, Xudu, Şamil və Meqi arxadan baxır: kimsə vurulanda, dediyini ala bilməyəndə və ya çox geri qalanda zarafat edirlər.',
    ],
  ],
  'scoring': [
    [
      'Коэффициент|1 костяшка — 30 · 2 костяшки — 20 · 3–7 костяшек — 10',
      'Взял ровно заказ|заказ × коэффициент: 3 из 3 в туре на 3 → +30 · 2 из 2 в туре на 4 → +20',
      'Взял меньше|−коэффициент за каждую недостающую: заказ 3, взял 2 → −10 · 4 и 2 → −20 · тур на 2: заказ 2, взял 1 → −20',
      'Взял больше|без коэффициента, только число взятых: заказ 2, взял 3 → +3 · 4 и 5 → +5',
      'ПАС|ничего не взял → +5 · взял → +1 за взятку (ПАС, взял 2 → +2)',
    ],
    [
      'Коефіцієнт|1 кістка — 30 · 2 кістки — 20 · 3–7 кісток — 10',
      'Взяв рівно замовлення|замовлення × коефіцієнт: 3 з 3 у турі на 3 → +30 · 2 з 2 у турі на 4 → +20',
      'Взяв менше|−коефіцієнт за кожну відсутню: замовлення 3, взяв 2 → −10 · 4 і 2 → −20 · тур на 2: замовлення 2, взяв 1 → −20',
      'Взяв більше|без коефіцієнта, лише кількість взятих: замовлення 2, взяв 3 → +3 · 4 і 5 → +5',
      'ПАС|нічого не взяв → +5 · взяв → +1 за взятку (ПАС, взяв 2 → +2)',
    ],
    [
      'Əmsal|1 daşlı tur — 30 · 2 daşlı tur — 20 · 3–7 daşlı tur — 10',
      'Dediyini tam alırsa|dediyi × əmsal: 3 dedi 3 aldı 3 daşlı turda → +30 · 2 dedi 2 aldı 4 daşlı turda → +20',
      'Dediyindən AZ alırsa|hər əskik əl üçün −əmsal: 3 dedi 2 aldı → −10 · 4 dedi 2 aldı → −20 · 2 daşlı turda 2 dedi 1 aldı → −20',
      'Dediyindən ÇOX alırsa|əmsal YOX, yalnız aldığı əl sayı: 2 dedi 3 aldı → +3 · 4 dedi 5 aldı → +5',
      'PAS|heç nə almasa → +5 · alarsa → hər əl üçün +1 (PAS dedi 2 aldı → +2)',
    ],
  ],
};

String tr(String key, [Map<String, Object>? args]) {
  var s = _t[key]?[_i] ?? key;
  args?.forEach((k, v) => s = s.replaceAll('{' + k + '}', v.toString()));
  return s;
}

List<String> trList(String key) => _lists[key]![_i];
List<String> rulesList(String key) => rulesText[key]![_i];

String tilesN(int n) {
  if (lang.value == 'az') return '$n daş';
  final m10 = n % 10, m100 = n % 100;
  final w = (m10 == 1 && m100 != 11) ? 'tilesWord1' : ((m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)) ? 'tilesWord2' : 'tilesWord5');
  return '$n ' + tr(w);
}
