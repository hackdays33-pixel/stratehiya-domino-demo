import 'dart:math';

/// Персонажі: офіціант Рамін і глядачі (SVG)
const raminSvg = '''<svg viewBox="0 0 120 150" xmlns="http://www.w3.org/2000/svg">
<defs><linearGradient id="rv" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#3b2416"/><stop offset="1" stop-color="#1c0f08"/></linearGradient>
<linearGradient id="rs" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#e9b48a"/><stop offset="1" stop-color="#d79a6e"/></linearGradient>
<linearGradient id="tea" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#d4462a"/><stop offset="1" stop-color="#8f1d0e"/></linearGradient>
<linearGradient id="gd" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#ffe9a8"/><stop offset="1" stop-color="#b9781f"/></linearGradient></defs>
<path d="M22 150c0-34 16-52 38-52s38 18 38 52z" fill="#f6efe2"/>
<path d="M22 150c0-30 10-46 24-50l14 30 14-30c14 4 24 20 24 50z" fill="url(#rv)"/>
<path d="M30 150c2-20 8-34 18-42M90 150c-2-20-8-34-18-42" stroke="url(#gd)" stroke-width="1.6" fill="none"/>
<path d="M52 104l8 6 8-6-8 10z" fill="#8e1b2b"/><circle cx="60" cy="108" r="2.4" fill="#e8b95a"/>
<circle cx="60" cy="124" r="1.8" fill="#e8b95a"/><circle cx="60" cy="134" r="1.8" fill="#e8b95a"/>
<path d="M92 118c8-6 12-14 13-22" stroke="#f6efe2" stroke-width="9" stroke-linecap="round" fill="none"/>
<circle cx="105" cy="95" r="5" fill="url(#rs)"/>
<ellipse cx="100" cy="90" rx="21" ry="4.6" fill="url(#gd)" stroke="#8a5a16" stroke-width="1.2"/>
<path d="M85 88c0-7 1-10 2.5-12h5c1.5 2 2.5 5 2.5 12z" fill="url(#tea)" stroke="#f3d79a" stroke-width=".9"/>
<path d="M95.5 88c0-7 1-10 2.5-12h5c1.5 2 2.5 5 2.5 12z" fill="url(#tea)" stroke="#f3d79a" stroke-width=".9"/>
<path d="M106 88c0-7 1-10 2.5-12h5c1.5 2 2.5 5 2.5 12z" fill="url(#tea)" stroke="#f3d79a" stroke-width=".9"/>
<path d="M90 72c-2-3 2-5 0-8M100.5 72c-2-3 2-5 0-8M111 72c-2-3 2-5 0-8" stroke="#fff" stroke-width="1.2" fill="none" opacity=".6" stroke-linecap="round"/>
<rect x="53" y="88" width="14" height="14" rx="5" fill="url(#rs)"/>
<ellipse cx="60" cy="62" rx="27" ry="30" fill="url(#rs)"/>
<ellipse cx="33" cy="64" rx="5" ry="7" fill="#d79a6e"/><ellipse cx="87" cy="64" rx="5" ry="7" fill="#d79a6e"/>
<path d="M34 50c0-20 12-28 26-28s26 8 26 28c-6-4-16-6-26-6s-20 2-26 6z" fill="#8e1b2b"/>
<path d="M34 50c6-4 16-6 26-6s20 2 26 6" stroke="url(#gd)" stroke-width="2.4" fill="none"/>
<path d="M40 40l4-6 4 6M56 34l4-6 4 6M72 40l4-6 4 6" stroke="#e8b95a" stroke-width="1.2" fill="none"/>
<path d="M41 54q7-5 14 0M65 54q7-5 14 0" stroke="#1c1410" stroke-width="3.4" fill="none" stroke-linecap="round"/>
<ellipse cx="48" cy="61" rx="3.2" ry="3.8" fill="#231a14"/><ellipse cx="72" cy="61" rx="3.2" ry="3.8" fill="#231a14"/>
<circle cx="49.2" cy="59.6" r="1.1" fill="#fff"/><circle cx="73.2" cy="59.6" r="1.1" fill="#fff"/>
<path d="M60 61c-3 8-4 12 0 13" stroke="#b97a52" stroke-width="2.4" fill="none" stroke-linecap="round"/>
<circle cx="42" cy="72" r="5" fill="#f08a7a" opacity=".35"/><circle cx="78" cy="72" r="5" fill="#f08a7a" opacity=".35"/>
<path d="M60 76c-6-4-14-4-20 2 6 0 10 2 13 2 3 0 5-1 7-2 2 1 4 2 7 2 3 0 7-2 13-2-6-6-14-6-20-2z" fill="#1c1410"/>
<path d="M51 82q9 7 18 0" stroke="#7a2e22" stroke-width="2.6" fill="none" stroke-linecap="round"/>
</svg>''';

class Face {
  final String color, hair;
  final bool long, beard;
  const Face(this.color, this.hair, {this.long = false, this.beard = false});
}

String faceSvg(Face o) => '''<svg viewBox="0 0 40 40" xmlns="http://www.w3.org/2000/svg">
<circle cx="20" cy="20" r="20" fill="${o.color}"/>
${o.long ? '<path d="M8 22c0-12 5-16 12-16s12 4 12 16v10H8z" fill="${o.hair}"/>' : ''}
<path d="M8 40c0-8 5-12 12-12s12 4 12 12z" fill="#f6efe2" opacity=".92"/>
<circle cx="20" cy="19" r="9" fill="#f1c19b"/>
<path d="M11 17c0-7 4-10 9-10s9 3 9 10c-2-3-5-5-9-5s-7 2-9 5z" fill="${o.hair}"/>
<circle cx="16.5" cy="19.5" r="1.3" fill="#222"/><circle cx="23.5" cy="19.5" r="1.3" fill="#222"/>
${o.beard ? '<path d="M13 22c1 6 4 8 7 8s6-2 7-8c-2 2-4 3-7 3s-5-1-7-3z" fill="${o.hair}"/>' : '<path d="M17 23.5q3 2.5 6 0" stroke="#a4553f" stroke-width="1.4" fill="none" stroke-linecap="round"/>'}
</svg>''';

const botFaces = [
  Face('#2f7f73', '#3a2416'),
  Face('#5a4a9c', '#151515', beard: true),
  Face('#b5562a', '#6b3a1e', long: true),
  Face('#2b5d8a', '#222'),
];

const spectators = [
  ('Оксана', Face('#a8435a', '#5b2a14', long: true)),
  ('Тарас', Face('#3d6f8e', '#2b1d14')),
  ('Ельдар', Face('#b08a2a', '#111', beard: true)),
];

const trophySvg = '''<svg viewBox="0 0 64 64" xmlns="http://www.w3.org/2000/svg">
<defs><linearGradient id="g" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#fff0c0"/><stop offset=".5" stop-color="#e8b95a"/><stop offset="1" stop-color="#9a6416"/></linearGradient></defs>
<path d="M18 8h28v10c0 10-6 18-14 18s-14-8-14-18z" fill="url(#g)"/>
<path d="M18 12H9c0 9 5 14 11 14M46 12h9c0 9-5 14-11 14" stroke="url(#g)" stroke-width="3.5" fill="none"/>
<rect x="28" y="35" width="8" height="10" fill="url(#g)"/>
<rect x="20" y="45" width="24" height="7" rx="2" fill="url(#g)"/>
<rect x="16" y="52" width="32" height="6" rx="2" fill="#5a3419"/>
<path d="M26 14l2 5 5 .5-4 3.5 1.2 5L26 25.5 21.8 28 23 23l-4-3.5 5-.5z" fill="#fff8e0" opacity=".85"/>
</svg>''';

final _rnd = Random();
const _lines = {
  'greet': ['Салам! Сідайте зручніше, чай уже несу.', 'Ласкаво просимо до «Стратегії»!', 'Гарної гри, друзі! Я поруч, якщо що.'],
  'double': ['Ого, дубль! Сильно.', 'Дубль на столі, тримайтеся!', 'Оце хід!'],
  'pass': ['Пас… буває.', 'Нема чим ходити? Ще чаю?', 'Пропуск. Не здавайтеся!'],
  'good': ['Гарний хід!', 'Красиво граєте.', 'Ось це стратегія!'],
  'hint': ['Тихенько… спробуйте оцю.', 'Між нами: ця кістка краща.'],
  'domino': ['Доміно! Браво!', 'Чистий стіл, вітаю!'],
  'blocked': ['Риба! Рахуємо очки…', 'Гру заблоковано, рахуємо руки.'],
  'lastSeven': ['Останні сім! Тепер лише «доміно».'],
  'win': ['Вітаю переможця! Чай за рахунок закладу.'],
  'lose': ['Нічого, наступного разу відіграєтеся!'],
};
String raminLine(String kind) {
  final a = _lines[kind] ?? _lines['good']!;
  return a[_rnd.nextInt(a.length)];
}

/// «Гнів Раміна»: червоне обличчя, зведені брови, пара з голови й таця з окропом
const raminAngrySvg = r'''<svg viewBox="0 0 120 150" xmlns="http://www.w3.org/2000/svg">
<defs><linearGradient id="rv" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#3b2416"/><stop offset="1" stop-color="#1c0f08"/></linearGradient>
<linearGradient id="rs" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#f29a76"/><stop offset="1" stop-color="#c9563c"/></linearGradient>
<linearGradient id="tea" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#d4462a"/><stop offset="1" stop-color="#8f1d0e"/></linearGradient>
<linearGradient id="gd" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#ffe9a8"/><stop offset="1" stop-color="#b9781f"/></linearGradient></defs>
<path d="M22 150c0-34 16-52 38-52s38 18 38 52z" fill="#f6efe2"/>
<path d="M22 150c0-30 10-46 24-50l14 30 14-30c14 4 24 20 24 50z" fill="url(#rv)"/>
<path d="M30 150c2-20 8-34 18-42M90 150c-2-20-8-34-18-42" stroke="url(#gd)" stroke-width="1.6" fill="none"/>
<path d="M52 104l8 6 8-6-8 10z" fill="#8e1b2b"/><circle cx="60" cy="108" r="2.4" fill="#e8b95a"/>
<circle cx="60" cy="124" r="1.8" fill="#e8b95a"/><circle cx="60" cy="134" r="1.8" fill="#e8b95a"/>
<path d="M92 118c8-6 12-14 13-22" stroke="#f6efe2" stroke-width="9" stroke-linecap="round" fill="none"/>
<circle cx="105" cy="95" r="5" fill="url(#rs)"/>
<ellipse cx="100" cy="90" rx="21" ry="4.6" fill="url(#gd)" stroke="#8a5a16" stroke-width="1.2"/>
<path d="M85 88c0-7 1-10 2.5-12h5c1.5 2 2.5 5 2.5 12z" fill="url(#tea)" stroke="#f3d79a" stroke-width=".9"/>
<path d="M95.5 88c0-7 1-10 2.5-12h5c1.5 2 2.5 5 2.5 12z" fill="url(#tea)" stroke="#f3d79a" stroke-width=".9"/>
<path d="M106 88c0-7 1-10 2.5-12h5c1.5 2 2.5 5 2.5 12z" fill="url(#tea)" stroke="#f3d79a" stroke-width=".9"/>
<path d="M90 72c-2-3 2-5 0-8M100.5 72c-2-3 2-5 0-8M111 72c-2-3 2-5 0-8" stroke="#ff8a3a" stroke-width="2.4" fill="none" opacity=".95" stroke-linecap="round"/>
<rect x="53" y="88" width="14" height="14" rx="5" fill="url(#rs)"/>
<ellipse cx="60" cy="62" rx="27" ry="30" fill="url(#rs)"/>
<ellipse cx="33" cy="64" rx="5" ry="7" fill="#d79a6e"/><ellipse cx="87" cy="64" rx="5" ry="7" fill="#d79a6e"/>
<path d="M34 50c0-20 12-28 26-28s26 8 26 28c-6-4-16-6-26-6s-20 2-26 6z" fill="#8e1b2b"/>
<path d="M34 50c6-4 16-6 26-6s20 2 26 6" stroke="url(#gd)" stroke-width="2.4" fill="none"/>
<path d="M40 40l4-6 4 6M56 34l4-6 4 6M72 40l4-6 4 6" stroke="#e8b95a" stroke-width="1.2" fill="none"/>
<path d="M39 49l16 7M81 49l-16 7" stroke="#1c1410" stroke-width="4.2" fill="none" stroke-linecap="round"/>
<ellipse cx="48" cy="61" rx="3.2" ry="3.8" fill="#5a0a0a"/><ellipse cx="72" cy="61" rx="3.2" ry="3.8" fill="#5a0a0a"/>
<circle cx="49.2" cy="59.6" r="1.1" fill="#fff"/><circle cx="73.2" cy="59.6" r="1.1" fill="#fff"/>
<path d="M60 61c-3 8-4 12 0 13" stroke="#b97a52" stroke-width="2.4" fill="none" stroke-linecap="round"/>
<circle cx="42" cy="72" r="5" fill="#e0301e" opacity=".7"/><circle cx="78" cy="72" r="5" fill="#e0301e" opacity=".7"/>
<path d="M60 76c-6-4-14-4-20 2 6 0 10 2 13 2 3 0 5-1 7-2 2 1 4 2 7 2 3 0 7-2 13-2-6-6-14-6-20-2z" fill="#1c1410"/>
<path d="M49 87q11 -8 22 0" stroke="#7a2e22" stroke-width="2.6" fill="none" stroke-linecap="round"/>
<path d="M24 34c-6-5 1-9-4-14M96 34c6-5-1-9 4-14M60 18c-4-5 3-8-1-14" stroke="#ffb070" stroke-width="3.2" fill="none" stroke-linecap="round" opacity=".9"/>
<path d="M88 40q4 3 0 7M96 40q-4 3 0 7M88 40q4-4 8 0M88 47q4 4 8 0" stroke="#ff2a2a" stroke-width="2" fill="none" stroke-linecap="round"/>
</svg>''';
