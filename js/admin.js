/* Адмін-панель «Стратегії» — демо з тестовими даними */
(function () {
  'use strict';
  var $ = function (s) { return document.querySelector(s); };
  var rng = (window.DominoRules && window.DominoRules.mulberry32) ? window.DominoRules.mulberry32(42) : Math.random;
  function ri(a, b) { return a + Math.floor(rng() * (b - a + 1)); }
  var NICKS = ['Олег_77', 'Ірина', 'Сергій К.', 'Аня', 'Ельдар', 'Max_UA', 'Тарас', 'Оксана', 'Domino_King', 'Вітя', 'Наталя', 'Ruslan', 'Lesia', 'Богдан Р.', 'Kostya', 'Марина', 'Артем', 'Юля', 'Рома', 'Дмитро'];
  var MODES = { standard: 'Стандарт', mandatory: "Обов'язковий", teams: '2 на 2' };
  var modeKeys = Object.keys(MODES);
  function dateAgo(days, h) { var d = new Date(2026, 11, 10, h || 12, ri(0, 59)); d.setDate(d.getDate() - days); return d; }
  function fmt(d) { return d.toLocaleDateString('uk-UA', { day: '2-digit', month: '2-digit' }) + ' ' + d.toLocaleTimeString('uk-UA', { hour: '2-digit', minute: '2-digit' }); }

  var users = NICKS.map(function (n, i) {
    var games = ri(4, 420), wins = Math.floor(games * (0.25 + rng() * 0.35));
    return { id: 10231 + i * 17, nick: n, games: games, wins: wins, rating: 1000 + ri(-150, 900), chips: ri(0, 25000), status: i === 7 ? 'ban' : (i % 6 === 0 ? 'vip' : 'ok'), last: dateAgo(ri(0, 9), ri(8, 23)) };
  });
  var rooms = [];
  for (var r = 0; r < 9; r++) {
    var m = modeKeys[r % 3];
    rooms.push({ id: 'R-' + (5120 + r * 3), name: ['Вечірня партія', 'Профі 2 на 2', "Обов'язковий для своїх", 'Новачки', 'Кавʼярня «Рамін»', "Турнір п'ятниці", 'Нічна риба', 'Сімейна', 'Ліга 151'][r], mode: m, players: ri(1, 4), target: [61, 101, 151][ri(0, 2)], specs: ri(0, 12), state: r % 3 === 1 ? 'live' : 'wait', host: NICKS[ri(0, NICKS.length - 1)] });
  }
  rooms.forEach(function (x) { if (x.players === 4) x.state = 'live'; });
  var history = [];
  for (var h = 0; h < 24; h++) {
    var mode = modeKeys[ri(0, 2)];
    var pl = [];
    while (pl.length < 4) { var nn = NICKS[ri(0, NICKS.length - 1)]; if (pl.indexOf(nn) < 0) pl.push(nn); }
    var target = [61, 101, 151][ri(0, 2)];
    history.push({ id: 'G-' + (88120 - h * 7), date: dateAgo(Math.floor(h / 3), ri(9, 23)), mode: mode, players: pl, winner: mode === 'teams' ? pl[0] + ' + ' + pl[2] : pl[ri(0, 3)], score: target + ri(0, 25) + ' : ' + ri(10, target - 5), rounds: ri(3, 11), dur: ri(9, 41) + ' хв' });
  }

  // ---- Overview ----
  var totalGames = users.reduce(function (s, u) { return s + u.games; }, 0);
  $('#kpis').innerHTML = [
    ['Гравців', users.length * 64 + 7, '+12% за тиждень'],
    ['Онлайн зараз', 1284, 'пік 1 902'],
    ['Ігор сьогодні', 3417, '+8%'],
    ['Активних кімнат', rooms.length * 31, 'live: ' + (rooms.filter(function (x) { return x.state === 'live'; }).length * 31)]
  ].map(function (k) { return '<div class="kpi"><small>' + k[0] + '</small><b>' + k[1].toLocaleString('uk-UA') + '</b><em>' + k[2] + '</em></div>'; }).join('');
  var days = [];
  for (var d = 13; d >= 0; d--) days.push({ d: dateAgo(d), v: 1800 + ri(0, 1600) + (13 - d) * 60 });
  var max = Math.max.apply(null, days.map(function (x) { return x.v; }));
  $('#chart').innerHTML = days.map(function (x) {
    return '<div class="col" title="' + x.v + '"><i style="height:' + Math.round(x.v / max * 100) + '%"></i><small>' + x.d.getDate() + '</small></div>';
  }).join('');
  var shares = { standard: 46, mandatory: 21, teams: 33 };
  $('#modes').innerHTML = modeKeys.map(function (k) { return '<div class="mode-row">' + MODES[k] + ' · ' + shares[k] + '%<div class="bar"><i style="width:' + shares[k] + '%"></i></div></div>'; }).join('') +
    '<div class="mode-row" style="margin-top:16px;color:var(--muted)">Середня партія: 23 хв · 7,4 раунду</div>';
  var acts = [
    ['Ірина створила кімнату «Профі 2 на 2»', '2 хв тому'], ['Domino_King виграв матч до 151 (+600 фішок)', '5 хв тому'],
    ['Скарга на гравця Оксана → блокування', '18 хв тому'], ['Оновлено правило «останніх семи» (поріг 7)', '1 год тому'],
    ['Новий рекорд онлайну: 1 902', 'вчора']
  ];
  $('#activity').innerHTML = acts.map(function (a) { return '<div class="act"><div>' + a[0] + '</div><span>' + a[1] + '</span></div>'; }).join('');

  // ---- Users ----
  function renderUsers(q) {
    q = (q || '').toLowerCase();
    var rows = users.filter(function (u) { return !q || u.nick.toLowerCase().indexOf(q) >= 0 || String(u.id).indexOf(q) >= 0; });
    $('#users-tbl').innerHTML = '<tr><th>ID</th><th>Нік</th><th>Ігор</th><th>Перемог</th><th>Рейтинг</th><th>Фішки</th><th>Остання гра</th><th>Статус</th><th></th></tr>' +
      rows.map(function (u) {
        var st = u.status === 'ban' ? '<span class="badge ban">заблокований</span>' : u.status === 'vip' ? '<span class="badge vip">VIP</span>' : '<span class="badge ok">активний</span>';
        return '<tr><td>#' + u.id + '</td><td><b>' + u.nick + '</b></td><td>' + u.games + '</td><td>' + u.wins + ' (' + Math.round(u.wins / u.games * 100) + '%)</td><td>' + u.rating + '</td><td>' + u.chips.toLocaleString('uk-UA') + '</td><td>' + fmt(u.last) + '</td><td>' + st + '</td>' +
          '<td><button class="btn small ghost" data-ban="' + u.id + '">' + (u.status === 'ban' ? 'Розблокувати' : 'Заблокувати') + '</button></td></tr>';
      }).join('');
  }
  renderUsers();
  $('#user-search').addEventListener('input', function (e) { renderUsers(e.target.value); });
  $('#users-tbl').addEventListener('click', function (e) {
    var b = e.target.closest('[data-ban]'); if (!b) return;
    var u = users.filter(function (x) { return String(x.id) === b.dataset.ban; })[0];
    u.status = u.status === 'ban' ? 'ok' : 'ban';
    renderUsers($('#user-search').value); toast('Демо: статус гравця ' + u.nick + ' змінено');
  });

  // ---- Rooms ----
  function renderRooms() {
    $('#rooms-tbl').innerHTML = '<tr><th>ID</th><th>Назва</th><th>Режим</th><th>Гравці</th><th>Глядачі</th><th>Гра до</th><th>Господар</th><th>Стан</th><th></th></tr>' +
      rooms.map(function (x, i) {
        return '<tr><td>' + x.id + '</td><td><b>' + x.name + '</b></td><td>' + MODES[x.mode] + '</td><td>' + x.players + '/4</td><td>' + x.specs + '</td><td>' + x.target + '</td><td>' + x.host + '</td><td>' +
          (x.state === 'live' ? '<span class="badge live">● LIVE</span>' : '<span class="badge wait">очікує</span>') + '</td><td><button class="btn small ghost" data-close="' + i + '">Закрити</button></td></tr>';
      }).join('');
  }
  renderRooms();
  $('#rooms-tbl').addEventListener('click', function (e) {
    var b = e.target.closest('[data-close]'); if (!b) return;
    var x = rooms.splice(+b.dataset.close, 1)[0]; renderRooms(); toast('Демо: кімнату «' + x.name + '» закрито');
  });

  // ---- History ----
  $('#hist-tbl').innerHTML = '<tr><th>ID</th><th>Дата</th><th>Режим</th><th>Гравці</th><th>Переможець</th><th>Рахунок</th><th>Раундів</th><th>Тривалість</th></tr>' +
    history.map(function (g) {
      return '<tr><td>' + g.id + '</td><td>' + fmt(g.date) + '</td><td>' + MODES[g.mode] + '</td><td>' + g.players.join(', ') + '</td><td><b>' + g.winner + '</b></td><td>' + g.score + '</td><td>' + g.rounds + '</td><td>' + g.dur + '</td></tr>';
    }).join('');

  // ---- Rules form ----
  var cfg = window.DominoRules.makeConfig({ mode: 'standard' });
  var fields = [
    ['targetScore', 'Ціль матчу (очок)', 'number'], ['passPenalty', 'Штраф за пропуск ходу', 'number'],
    ['dealType', 'Тип роздачі', 'select', [['safe', 'Безпечна'], ['risky', 'Ризикована']]],
    ['riskyMultiplier', 'Множник ризикованої роздачі', 'number'],
    ['safeRedealDoubles', 'Перероздача, якщо дублів ≥', 'number'],
    ['lastSevenThreshold', '«Останні сім»: поріг', 'number'],
    ['blockedScoring', 'Очки за «рибу»', 'select', [['opponents', 'Сума очок суперників'], ['difference', 'Різниця']]],
    ['hintCost', 'Ціна підказки Раміна (очок)', 'number']
  ];
  $('#rules-form').innerHTML = fields.map(function (f) {
    var v = cfg[f[0]];
    if (f[2] === 'select') return '<label>' + f[1] + '<select>' + f[3].map(function (o) { return '<option value="' + o[0] + '"' + (o[0] === v ? ' selected' : '') + '>' + o[1] + '</option>'; }).join('') + '</select></label>';
    return '<label>' + f[1] + '<input type="number" value="' + v + '"></label>';
  }).join('') + '<div class="full"><button class="btn primary" id="save-rules">Зберегти правила</button></div>';
  $('#save-rules').addEventListener('click', function () { toast('Демо: у повній версії правила зберігаються на сервері й діють для нових ігор'); });

  // ---- Tabs ----
  $('#adm-nav').addEventListener('click', function (e) {
    var b = e.target.closest('button'); if (!b) return;
    document.querySelectorAll('#adm-nav button').forEach(function (x) { x.classList.toggle('on', x === b); });
    document.querySelectorAll('.tab').forEach(function (t) { t.classList.toggle('on', t.id === 'tab-' + b.dataset.tab); });
  });
  var tt;
  function toast(t) { var el = $('#adm-toast'); el.textContent = t; el.classList.add('show'); clearTimeout(tt); tt = setTimeout(function () { el.classList.remove('show'); }, 2200); }
  var qtab = new URLSearchParams(location.search).get('tab');
  if (qtab) { var btn = document.querySelector('#adm-nav [data-tab="' + qtab + '"]'); if (btn) btn.click(); }
})();
