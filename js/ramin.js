/* Персонажі: офіціант Рамін і глядачі (SVG) */
window.Characters = (function () {
  var RAMIN = '' +
  '<svg viewBox="0 0 120 150" xmlns="http://www.w3.org/2000/svg" class="ramin-art">' +
  '<defs><linearGradient id="rv" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#2b2f3a"/><stop offset="1" stop-color="#151821"/></linearGradient>' +
  '<linearGradient id="rs" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#e9b48a"/><stop offset="1" stop-color="#d79a6e"/></linearGradient>' +
  '<linearGradient id="tea" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#d4462a"/><stop offset="1" stop-color="#8f1d0e"/></linearGradient></defs>' +
  // тіло
  '<path d="M22 150c0-34 16-52 38-52s38 18 38 52z" fill="#fff"/>' +
  '<path d="M22 150c0-30 10-46 24-50l14 30 14-30c14 4 24 20 24 50z" fill="url(#rv)"/>' +
  '<path d="M52 104l8 6 8-6-8 10z" fill="#c8102e"/><circle cx="60" cy="108" r="2.4" fill="#8a0b1f"/>' +
  '<circle cx="60" cy="124" r="1.6" fill="#d9b25a"/><circle cx="60" cy="134" r="1.6" fill="#d9b25a"/>' +
  // рука з тацею
  '<g class="ramin-arm"><path d="M92 118c8-6 12-14 13-22" stroke="#fff" stroke-width="9" stroke-linecap="round" fill="none"/>' +
  '<circle cx="105" cy="94" r="5" fill="url(#rs)"/>' +
  '<ellipse cx="104" cy="88" rx="17" ry="4" fill="#cfd3da" stroke="#9aa1ac" stroke-width="1.2"/>' +
  '<path d="M98 86c0-8 1-12 3-14h6c2 2 3 6 3 14z" fill="url(#tea)" opacity=".92" stroke="#f3d79a" stroke-width="1"/>' +
  '<rect x="100" y="71" width="8" height="2.2" rx="1" fill="#f3d79a"/>' +
  '<path class="steam" d="M102 66c-2-3 2-5 0-8M106 66c-2-3 2-5 0-8" stroke="#fff" stroke-width="1.4" fill="none" opacity=".7" stroke-linecap="round"/></g>' +
  // шия і голова
  '<rect x="53" y="88" width="14" height="14" rx="5" fill="url(#rs)"/>' +
  '<ellipse cx="60" cy="62" rx="27" ry="30" fill="url(#rs)"/>' +
  '<ellipse cx="33" cy="64" rx="5" ry="7" fill="#d79a6e"/><ellipse cx="87" cy="64" rx="5" ry="7" fill="#d79a6e"/>' +
  // волосся
  '<path d="M33 56c-2-22 12-32 27-32s30 8 28 32c-4-10-10-14-16-15-6 6-18 8-30 6-4 2-7 5-9 9z" fill="#1c1410"/>' +
  // брови й очі
  '<path d="M41 52q7-5 14 0M65 52q7-5 14 0" stroke="#1c1410" stroke-width="3.4" fill="none" stroke-linecap="round"/>' +
  '<g class="ramin-eyes"><ellipse cx="48" cy="60" rx="3.2" ry="3.8" fill="#231a14"/><ellipse cx="72" cy="60" rx="3.2" ry="3.8" fill="#231a14"/>' +
  '<circle cx="49.2" cy="58.6" r="1.1" fill="#fff"/><circle cx="73.2" cy="58.6" r="1.1" fill="#fff"/></g>' +
  // ніс, щоки
  '<path d="M60 60c-3 8-4 12 0 13" stroke="#b97a52" stroke-width="2.4" fill="none" stroke-linecap="round"/>' +
  '<circle cx="42" cy="72" r="5" fill="#f08a7a" opacity=".35"/><circle cx="78" cy="72" r="5" fill="#f08a7a" opacity=".35"/>' +
  // вуса й усмішка
  '<path d="M60 76c-6-4-14-4-20 2 6 0 10 2 13 2 3 0 5-1 7-2 2 1 4 2 7 2 3 0 7-2 13-2-6-6-14-6-20-2z" fill="#1c1410"/>' +
  '<path class="ramin-mouth" d="M51 82q9 7 18 0" stroke="#7a2e22" stroke-width="2.6" fill="none" stroke-linecap="round"/>' +
  '</svg>';

  var SPECTATORS = [
    { name: 'Оксана', color: '#ff8fab', hair: '#5b2a14', long: true },
    { name: 'Тарас', color: '#7cc6ff', hair: '#2b1d14', long: false },
    { name: 'Ельдар', color: '#ffd166', hair: '#111', long: false, beard: true }
  ];

  function face(o, size) {
    size = size || 40;
    return '<svg viewBox="0 0 40 40" width="' + size + '" height="' + size + '" xmlns="http://www.w3.org/2000/svg">' +
      '<circle cx="20" cy="20" r="20" fill="' + o.color + '"/>' +
      (o.long ? '<path d="M8 22c0-12 5-16 12-16s12 4 12 16v10H8z" fill="' + o.hair + '"/>' : '') +
      '<path d="M8 40c0-8 5-12 12-12s12 4 12 12z" fill="#fff" opacity=".9"/>' +
      '<circle cx="20" cy="19" r="9" fill="#f1c19b"/>' +
      '<path d="M11 17c0-7 4-10 9-10s9 3 9 10c-2-3-5-5-9-5s-7 2-9 5z" fill="' + o.hair + '"/>' +
      '<circle cx="16.5" cy="19.5" r="1.3" fill="#222"/><circle cx="23.5" cy="19.5" r="1.3" fill="#222"/>' +
      (o.beard ? '<path d="M13 22c1 6 4 8 7 8s6-2 7-8c-2 2-4 3-7 3s-5-1-7-3z" fill="' + o.hair + '"/>' : '<path d="M17 23.5q3 2.5 6 0" stroke="#a4553f" stroke-width="1.4" fill="none" stroke-linecap="round"/>') +
      '</svg>';
  }

  var BOT_AVATARS = [
    { color: '#2ec4b6', hair: '#3a2416' },
    { color: '#9b8cff', hair: '#151515', beard: true },
    { color: '#ff9f43', hair: '#6b3a1e', long: true },
    { color: '#4cc9f0', hair: '#222' }
  ];

  var LINES = {
    greet: ['Салам! Сідайте зручніше, чай уже несу ☕', 'Ласкаво просимо до «Стратегії»!', 'Гарної гри, друзі! Я поруч, якщо що.'],
    double: ['Ого, дубль! Сильно 💪', 'Дубль на столі, тримайтеся!', 'Оце хід!'],
    pass: ['Пас… буває 🙂', 'Нема чим ходити? Чаю?', 'Пропуск. Не здавайтеся!'],
    good: ['Гарний хід!', 'Красиво граєте.', 'Ось це стратегія!'],
    hint: ['Тихенько… спробуйте оцю 😉', 'Між нами: ця кістка краща.'],
    domino: ['Доміно! Браво! 👏', 'Чистий стіл, вітаю!'],
    blocked: ['Риба! Рахуємо очки…', 'Гру заблоковано, рахуємо руки.'],
    lastSeven: ['Останні сім! Тепер лише «доміно» 🔥'],
    win: ['Вітаю переможця! Чай за рахунок закладу 🏆'],
    lose: ['Нічого, наступного разу відіграєтеся!']
  };

  function line(kind) { var a = LINES[kind] || LINES.good; return a[Math.floor(Math.random() * a.length)]; }

  return { RAMIN: RAMIN, SPECTATORS: SPECTATORS, BOT_AVATARS: BOT_AVATARS, face: face, line: line };
})();
