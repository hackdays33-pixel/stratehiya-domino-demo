// Node-тести рушія «Замовного доміно» (скомпільований з Dart рушій, той самий код, що в грі).
globalThis.self = globalThis;
require('./engine.js');
let pass = 0, fail = 0;
function eq(name, got, exp) {
  if (JSON.stringify(got) === JSON.stringify(exp)) { pass++; }
  else { fail++; console.log('FAIL', name, 'got', got, 'expected', exp); }
}
setTimeout(() => {
  const S = globalThis.dScore;
  // --- 1 кістка (30 за взятку)
  eq('1: bid1 took1 = +30', S(1,1,1), 30);
  eq('1: bid1 took0 = -30', S(1,1,0), -30);
  eq('1: pas took0 = +5', S(1,0,0), 5);
  eq('1: pas took1 = +1', S(1,0,1), 1);
  // --- 2 кістки (20)
  eq('2: bid2 took2 = +40', S(2,2,2), 40);
  eq('2: bid2 took1 = -20', S(2,2,1), -20);
  eq('2: bid2 took0 = -40', S(2,2,0), -40);
  eq('2: bid1 took1 = +20', S(2,1,1), 20);
  eq('2: bid1 took0 = -20', S(2,1,0), -20);
  eq('2: bid1 took2 = +2 (перебір)', S(2,1,2), 2);
  eq('2: pas took0 = +5', S(2,0,0), 5);
  eq('2: pas took1 = +1', S(2,0,1), 1);
  eq('2: pas took2 = +2', S(2,0,2), 2);
  // --- 3..7 (10)
  eq('3: bid3 took3 = +30', S(3,3,3), 30);
  eq('3: bid3 took2 = -10', S(3,3,2), -10);
  eq('3: bid2 took3 = +3', S(3,2,3), 3);
  eq('5: bid4 took5 = +5', S(5,4,5), 5);
  eq('3: pas took0 = +5', S(3,0,0), 5);
  eq('5: pas took2 = +2', S(5,0,2), 2);
  eq('7: bid7 took7 = +70', S(7,7,7), 70);
  eq('7: bid5 took1 = -40', S(7,5,1), -40);
  eq('6: bid2 took2 = +20', S(6,2,2), 20);
  eq('4: bid1 took0 = -10', S(4,1,0), -10);
  // exhaustive formula check
  for (let n = 1; n <= 7; n++) for (let b = 0; b <= n; b++) for (let t = 0; t <= n; t++) {
    const per = n === 1 ? 30 : n === 2 ? 20 : 10;
    const exp = b === 0 ? (t === 0 ? 5 : t) : t === b ? b * per : t < b ? -(b - t) * per : t;
    eq('formula n'+n+' b'+b+' t'+t, S(n,b,t), exp);
  }
  // --- переходи раундів
  const N = globalThis.dNext;
  for (let n = 1; n < 7; n++) eq('up '+n+'→'+(n+1), N('up', n, 50), 'up:'+(n+1)+':false');
  eq('up 7, <100 → hold7', N('up', 7, 99), 'hold7:7:false');
  eq('hold7 <100 → hold7', N('hold7', 7, 99), 'hold7:7:false');
  eq('up 7, >=100 → down 7', N('up', 7, 100), 'down:7:true');
  eq('hold7 >=100 → down 7', N('hold7', 7, 104), 'down:7:true');
  eq('up 4 >=100 → down 7', N('up', 4, 120), 'down:7:true');
  for (let n = 7; n > 1; n--) eq('down '+n+'→'+(n-1), N('down', n, 130), 'down:'+(n-1)+':false');
  eq('down 1 → END', N('down', 1, 130), 'END');
  eq('down ignores new 100', N('down', 3, 50), 'down:2:false');
  // --- взятки
  const W = globalThis.dWinner;
  eq('lead [5|3]: suit 5, [5|5] wins', W('3-5,5-5,5-6,0-0'), 1);
  eq('lead [5|3]: [6|5] beats [4|5]', W('3-5,4-5,5-6,1-2'), 2);
  eq('off-suit cannot win', W('1-2,6-6,2-3,3-3'), 2);
  eq('lead double [4|4] wins suit 4', W('4-4,4-6,0-4,5-5'), 0);
  eq('nobody follows → leader', W('0-6,1-1,2-2,3-3'), 0);
  const L = globalThis.dLegal;
  eq('must follow suit 5', L('5-6,1-2,0-5', '3-5'), '5-6,0-5');
  eq('no suit → any', L('1-2,0-0', '3-5'), '1-2,0-0');
  eq('lead → any', L('1-2,0-0', ''), '1-2,0-0');
  // --- повні матчі
  const seqOK = (rounds) => {
    const ns = rounds.map(r => r.phase + ':' + r.n);
    const up = ['up:1','up:2','up:3','up:4','up:5','up:6','up:7'];
    let i = 0, errs = [];
    const trig = rounds.findIndex(r => r.triggered);
    if (trig < 0) return 'no trigger';
    const maxAt = k => Math.max(...rounds[k].totals);
    for (let k = 0; k <= trig; k++) {
      const exp = k < 7 ? up[k] : 'hold7:7';
      if (ns[k] !== exp) errs.push('k'+k+' '+ns[k]+'≠'+exp);
      if (k < trig && maxAt(k) >= 100) errs.push('missed trigger at '+k);
    }
    if (maxAt(trig) < 100) errs.push('trigger <100');
    const down = ns.slice(trig + 1);
    if (JSON.stringify(down) !== JSON.stringify(['down:7','down:6','down:5','down:4','down:3','down:2','down:1'])) errs.push('down '+down.join(' '));
    if (!rounds[rounds.length-1].last) errs.push('no last flag');
    return errs.length ? errs.join('; ') : 'ok';
  };
  let matches = 0, hold7Seen = 0, earlyTrig = 0, totalRounds = 0;
  for (let seed = 1; seed <= 300; seed++) {
    const smart = seed <= 40;
    const r = JSON.parse(globalThis.dSimulate(seed, smart, 400));
    eq('match '+seed+' over', r.over, true);
    eq('match '+seed+' legal', r.illegal, []);
    eq('match '+seed+' sequence', seqOK(r.rounds), 'ok');
    const last = r.rounds[r.rounds.length-1];
    const mx = Math.max(...r.scores);
    eq('match '+seed+' winner = max', r.winners.every(w => r.scores[w] === mx), true);
    matches++; totalRounds += r.rounds.length;
    if (r.rounds.some(x => x.phase === 'hold7')) hold7Seen++;
    const t = r.rounds.findIndex(x => x.triggered); if (t < 6) earlyTrig++;
  }
  const dj = JSON.parse(globalThis.dDemoJump(7));
  eq('demo jump starts at 7 tiles', dj.seq[0], dj.seq[0].endsWith(':7') ? dj.seq[0] : 'x:7');
  eq('demo jump ends with down 1', dj.seq[dj.seq.length-1], 'down:1');
  console.log('Matches simulated:', matches, '| avg rounds', (totalRounds/matches).toFixed(1), '| with hold7 phase:', hold7Seen, '| 100 reached before 7-tile round:', earlyTrig);
  console.log('Demo-jump sequence:', dj.seq.join(' '));
  console.log('PASSED', pass, 'FAILED', fail);
  process.exit(fail ? 1 : 0);
}, 0);
