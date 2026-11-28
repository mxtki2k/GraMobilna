/* Złote dane do testów parytetu JS ↔ GDScript (etap G0/G1 planu Godot).
   Użycie: node tools/golden.js [moduł ...]   (bez argumentów: wszystkie)
   Wynik: janusz_godot/tests/golden/<moduł>.json = { module, source, version, cases: [{ fn, args, out }] }.
   `fn` to nazwa funkcji w GDScript (snake_case), `out` to wynik z JS. Wersja to skrót pliku źródłowego. */
const fs = require('fs'), path = require('path'), crypto = require('crypto');
const ROOT = path.join(__dirname, '..'), SRC = path.join(ROOT, 'prototypes', 'janusz'), OUT = path.join(ROOT, 'janusz_godot', 'tests', 'golden');

function lcg(seed) { let s = seed >>> 0; return () => { s = (Math.imul(s, 1664525) + 1013904223) >>> 0; return s / 4294967296; }; }
const ver = file => crypto.createHash('sha1').update(fs.readFileSync(file)).digest('hex').slice(0, 12);
const jsPad = n => (n < 10 ? '0' : '') + n;
const clone = v => JSON.parse(JSON.stringify(v));
/* Argument {"$rng": ziarno} to generator: w JS funkcja lcg(ziarno), w Godocie obiekt Rng. */
const DATA_JS = { roboty: () => mod('jobs.js').JOBS, klienci: () => mod('jobs.js').CLIENTS };
/* {"$data": "roboty", "id": "kran"} to wpis z data/*.json (w Godocie ładowany z pliku, w JS brany z modułu). */
const rngify = a => (a && typeof a === 'object' && !Array.isArray(a) && '$rng' in a ? lcg(a.$rng) : (a && typeof a === 'object' && !Array.isArray(a) && '$data' in a ? clone(DATA_JS[a.$data]()[a.id]) : a));
const mod = (file) => require(path.join(SRC, file));
/* Dodaje przypadek: gd = nazwa funkcji w GDScript, js = nazwa w JS. Argumenty klonowane, żeby nic nie mutowało wzorca. */
const adder = (cases, M) => (gd, js, args) => cases.push({ fn: gd, args: clone(args), out: clone(M[js](...clone(args).map(rngify))) });
const snake = n => n.replace(/[A-Z]/g, c => '_' + c.toLowerCase());
const num = (r, lo, hi, dp) => { const v = lo + r() * (hi - lo); return dp == null ? v : +v.toFixed(dp); };

const MODULES = {
  czas() {
    const C = require(path.join(SRC, 'czas.js')), cases = [], r = lcg(2027);
    const clocks = [-1441, -1440, -1, 0, 1, 59, 60, 479, 480, 1439, 1440, 1441, 2879, 2880, 10079, 10080, 43200, 44639, 44640]; // minuty od startu
    for (let i = 0; i < 300; i++) clocks.push(Math.floor(r() * 10 * 365 * 1440));
    for (let i = 0; i < 30; i++) clocks.push(Math.floor(r() * 4000) + r()); // ułamki: Math.floor w dateOf
    clocks.push(366 * 1440 - 0.5, 1440 * 365, 1440 * 366, 1440 * (365 + 366 - 1), 1440 * 1000); // granice roku i 29 lutego 2028
    const add = (fn, js, args) => cases.push({ fn, args, out: C[js](...args) });
    for (const c of clocks) { add('date_of', 'dateOf', [c]); add('hm', 'hm', [c]); add('label', 'label', [c]); add('day_label', 'dayLabel', [c]); add('season', 'season', [c]); add('is_night', 'isNight', [c]); }
    for (let h = 0; h < 24; h++) add('is_night_hour', 'isNightHour', [h]);
    for (const k of ['2027-03', '2027-01', '2027-12', '2028-02', '2030-11']) add('month_name', 'monthName', [k]);
    for (const c of clocks.slice(0, 60)) for (const t of ['00:00', '06:00', '08:00', '12:30', '22:30', '23:59']) { add('next_at', 'nextAt', [c, t]); }
    for (const c of clocks.slice(0, 20)) { add('job_start', 'jobStart', [c, '10:15', 2]); add('job_start', 'jobStart', [c, '07:00', 0]); }
    for (const u of [0, 0.1, 0.2, 0.5, 1, 1.5, 2.5, 3.7, 6, 10, 12.5, 24, 99.9]) for (const n of [false, true]) { add('minutes', 'minutes', [u, n]); add('fmt_units', 'fmtUnits', [u, n]); }
    for (const m of [0, 0.4, 0.5, 1.5, 59.4, 59.5, 60, 61, 119.5, 120, 125, 599, 1000, 1440, 5000]) add('fmt_min', 'fmtMin', [m]);
    for (const n of [false, true]) add('mods', 'mods', [n]);
    for (let i = 0; i < 40; i++) add('days_between', 'daysBetween', [clocks[i], clocks[(i * 7 + 3) % clocks.length]]);
    add('start_clock', 'startClock', []);
    return { source: 'prototypes/janusz/czas.js', cases };
  },
  mathx() {
    const cases = [], rounds = [-3.5, -2.5, -1.5, -0.6, -0.5, -0.4, 0, 0.4, 0.5, 0.6, 1.5, 2.5, 3.5, 1e6 + 0.5, 99999.5, -99999.5, 0.49999999999999994];
    const money = [0, 1, 999, 1234, 9999, 10000, 12345, 99999, 100000, 1234567, 12345678, -1, -1234, -9999, -10000, -12345, -1234567, -0.4, -0.5, 0.5, 2.5, -2.5, 15000.6];
    for (const x of rounds) cases.push({ fn: 'round_js', args: [x], out: Math.round(x) });
    for (const x of money) cases.push({ fn: 'zl', args: [x], out: Math.round(x).toLocaleString('pl-PL') + ' zł' });
    for (const n of [0, 5, 9, 10, 59, 100]) cases.push({ fn: 'pad2', args: [n], out: jsPad(n) });
    for (const [a, b] of [[7, 2], [-7, 2], [-1, 1440], [-1440, 1440], [-1441, 1440], [1439, 1440], [0, 7], [100, 60]]) { cases.push({ fn: 'fdiv', args: [a, b], out: Math.floor(a / b) }); cases.push({ fn: 'pmod', args: [a, b], out: ((a % b) + b) % b }); }
    return { source: null, cases };
  },
  zmeczenie() {
    const M = mod('zmeczenie.js'), cases = [], add = adder(cases, M), F = [0, 3.5, 19.9, 20, 39.9, 40, 49.99, 50, 55.5, 69.9, 70, 85, 99.99, 100];
    for (const f of F) { add('acc_mod', 'accMod', [f]); add('time_mult', 'timeMult', [f]); add('nod_chance', 'nodChance', [f]); add('label', 'label', [f]); for (const m of [0, 15, 45, 60, 90, 300, 480]) for (const n of [false, true]) { add('gain', 'gain', [f, m, n]); add('rest', 'rest', [f, m, true, n]); add('rest', 'rest', [f, m, false, n]); } }
    return { source: 'prototypes/janusz/zmeczenie.js', cases };
  },
  wypalenie() {
    const M = mod('wypalenie.js'), cases = [], add = adder(cases, M);
    for (const b of [0, 10, 39.9, 40, 41, 60, 79.9, 80, 90, 100]) { add('acc_mod', 'accMod', [b]); add('time_mult', 'timeMult', [b]); add('miss_call', 'missCall', [b]); add('label', 'label', [b]); add('day_off', 'dayOff', [b]); for (const f of [0, 29.9, 30, 49.9, 50, 69.9, 70, 100]) for (const n of [false, true]) add('after_job', 'afterJob', [b, f, n]); }
    add('vacation', 'vacation', []);
    return { source: 'prototypes/janusz/wypalenie.js', cases };
  },
  ubezp() {
    const M = mod('ubezpieczenie.js'), cases = [], add = adder(cases, M);
    add('fresh', 'fresh', []);
    for (const h of [0, 0.25, 1, 2.5, 7, 9, 20]) for (const act of [false, true]) { const oc = { active: act, history: h }; add('premium', 'premium', [oc]); add('toggle', 'toggle', [oc, !act]); add('decay', 'decay', [oc]);
      for (const k of ['reklamacja', 'wypadek']) for (const amount of [0, 50, 100, 101, 250, 777, 4000]) add('cover', 'cover', [oc, { kind: k, amount }]); }
    return { source: 'prototypes/janusz/ubezpieczenie.js', cases };
  },
  terminy() {
    const M = mod('terminy.js'), cases = [], add = adder(cases, M);
    for (const kind of Object.keys(M.KINDS)) for (const u of [1, 6, 10.5, 24, 33.3, 50]) for (const n of [false, true]) add('make', 'make', [u, 600 + u * 7, kind, n]);
    for (const kind of Object.keys(M.KINDS)) for (const n of [false, true]) { const due = M.make(24, 800, kind, n); for (const mu of [0, 60, due.allowed * 0.5, due.allowed * 0.8, due.allowed * 0.81, due.allowed, due.allowed + 1, due.allowed + 14, due.allowed + 15, due.allowed + 16, due.allowed + 200, due.allowed * 5]) for (const pay of [0, 150, 487, 1200]) add('evaluate', 'evaluate', [due, mu, pay]); }
    add('evaluate', 'evaluate', [null, 100, 500]);
    for (let seed = 1; seed <= 60; seed++) for (const n of [false, true]) add('roll', 'roll', [{ $rng: seed }, n]);
    return { source: 'prototypes/janusz/terminy.js', cases };
  },
  umowa() {
    const M = mod('umowa.js'), J = mod('jobs.js'), cases = [], add = adder(cases, M);
    const clients = Object.values(J.CLIENTS).map(c => ({ name: c.name, attention: c.attention, strict: c.strict, expert: !!c.expert })).concat([{ name: 'Ekspert', attention: 0.9, strict: 0.5, expert: true }, { name: 'Surowy', attention: 0.1, strict: 1.2, expert: false }, { name: 'Luźny', attention: 0.0, strict: 0.0 }]);
    for (const c of clients) { add('needs_invoice', 'needsInvoice', [c]); add('detect_chance', 'detectChance', [c]);
      for (const invoice of [true, false]) for (const quote of ['fair', 'inflated', 'low']) for (const rush of [false, true]) for (const seed of [1, 2, 3, 9]) for (const dm of [undefined, 0, 0.6, 1.5, 3]) { const opts = dm === undefined ? {} : { detectMult: dm }; add('evaluate', 'evaluate', [{ invoice, quote, rush }, c, { $rng: seed }, opts]); } }
    add('evaluate', 'evaluate', [{}, clients[0], { $rng: 5 }, {}]); add('evaluate', 'evaluate', [{ quote: 'inflated' }, clients[1], { $rng: 7 }]);
    return { source: 'prototypes/janusz/umowa.js', cases };
  },
  klienci() {
    const M = mod('klienci.js'), cases = [], add = adder(cases, M), ids = ['mirek', 'karyna', 'sebix', 'grazyna', 'tesciowa', 'heniek'];
    add('fresh', 'fresh', []);
    const rels = [{}, { mirek: { trust: 60, jobs: 5 }, karyna: { trust: -60, jobs: 2 }, sebix: { trust: 25, jobs: 1 }, grazyna: { trust: -25, jobs: 3 }, tesciowa: { trust: 0, jobs: 0 }, heniek: { trust: 99, jobs: 12 } }];
    for (const rel of rels) { for (const id of ids) { add('get_rel', 'get', [rel, id]); for (let st = 0; st <= 6; st++) for (const g of [undefined, 0, 1, 1.5, 2]) add('after_job', 'afterJob', [rel, id, st, ...(g === undefined ? [] : [g])]); }
      for (let seed = 1; seed <= 40; seed++) add('pick', 'pick', [{ $rng: seed }, ids, rel]);
      for (const d of [0, 1, 7.5, 40]) for (const r of [undefined, null, 0, 0.25, 2]) add('decay', 'decay', [rel, d, ...(r === undefined ? [] : [r])]); }
    for (let t = -100; t <= 100; t += 7) { add('level', 'level', [t]); add('pay_mult', 'payMult', [t]); add('weight', 'weight', [t]); for (const [rp, str] of [[0, 0], [40, 10], [100, 5], [3, 80], [-50, 60]]) add('contest_chance', 'contestChance', [rp, str, t]); for (let seed = 1; seed <= 4; seed++) add('contest', 'contest', ['normal', t, { $rng: seed }]); }
    add('contest', 'contest', ['cut', 10, { $rng: 1 }]);
    return { source: 'prototypes/janusz/klienci.js', cases };
  },
  sezon() {
    const M = mod('sezon.js'), cases = [], add = adder(cases, M), r = lcg(11), clocks = [];
    for (let i = 0; i < 400; i++) clocks.push(Math.floor(r() * 3 * 365 * 1440));
    for (const d of [0, 9, 10, 24, 40, 56, 100, 121, 150, 213, 244, 270, 281, 289, 300, 305, 320, 335, 340, 345, 364, 365, 400, 700]) clocks.push(d * 1440 + 480);
    const jobs = ['kran', 'sciana', 'gniazdko', 'polka', 'syfon', 'drzwi', 'grzejnik', 'okno', 'malowanie', 'plytki', 'nieznany'];
    clocks.forEach((c, i) => { add('active', 'active', [c]); add('pay', 'pay', [c]); add('bus', 'bus', [c]); add('tool_price', 'toolPrice', [c]); add('clothes_price', 'clothesPrice', [c]); add('demand', 'demand', [c, jobs[i % jobs.length]]); });
    for (let m = 0; m < 12; m++) for (const d of [1, 10, 15, 22, 25, 26, 30, 31]) for (const e of M.EVENTS) add('in_range', 'inRange', [m, d, e.from, e.to]);
    return { source: 'prototypes/janusz/sezon.js', cases };
  },
  kalendarz() {
    const M = mod('kalendarz.js'), J = mod('jobs.js'), cases = [], add = adder(cases, M);
    for (const day of [-3, 0, 1, 2, 12, 13, 24, 25, 36, 37, 48, 49, 96, 97, 200, 1000]) add('season_of', 'seasonOf', [day]);
    for (const s of ['wiosna', 'lato', 'jesień', 'zima', 'kosmos']) for (const j of Object.keys(J.JOBS).concat(['nieznany'])) add('demand_mult', 'demandMult', [s, j]);
    for (const s of ['wiosna', 'lato', 'jesień', 'zima']) for (let seed = 1; seed <= 40; seed++) add('weather', 'weather', [s, { $rng: seed }]);
    for (const s of ['zima', 'lato']) for (const c of [0, 2.5, 10, 19.9, 20, 30]) add('mood_penalty', 'moodPenalty', [s, c]);
    return { source: 'prototypes/janusz/kalendarz.js', cases };
  },
  stawka() {
    const M = mod('stawka.js'), cases = [], add = adder(cases, M), r = lcg(5);
    const mk = () => ({ payout: num(r, 0, 900, 2), materials: num(r, 0, 200, 2), transport: num(r, 0, 120, 1), helper: num(r, 0, 150), tools: num(r, 0, 60), tax: num(r, 0, 90), penalty: num(r, 0, 100), overhead: num(r, 0, 60), minutes: num(r, 0, 400, 1) });
    for (let i = 0; i < 80; i++) add('job_economics', 'jobEconomics', [mk()]);
    for (const o of [{}, { payout: 100 }, { payout: 100, minutes: 0 }, { payout: -5, materials: -3 }, { payout: 333.335, materials: 12.345, minutes: 59.5 }, { payout: 0.005, minutes: 1 }, { payout: null, minutes: null }]) add('job_economics', 'jobEconomics', [o]);
    for (const wage of [0, 100, 250, 333, 401]) for (const n of [false, true]) { add('helper_share', 'helperShare', [{ wage }, n]); }
    add('helper_share', 'helperShare', [null, true]);
    for (const u of [0, 1, 2, 3, 100, 250, 401]) add('overhead_share', 'overheadShare', [u]); add('overhead_share', 'overheadShare', [null]);
    for (let i = 0; i < 40; i++) { const before = [1, 2, 3, 4].map(id => ({ id, v: num(r, 0, 300) })), after = [1, 3, 5].map(id => ({ id, v: num(r, 0, 300) })); cases.push({ fn: 'tool_wear_v', args: clone([before, after]), out: M.toolWear(clone(before), clone(after), x => x.v) }); }
    for (let i = 0; i < 80; i++) { const o = { base: num(r, 100, 900), payMult: r() < 0.2 ? 0 : num(r, 0.8, 2, 3), deadlineUnits: r() < 0.2 ? 0 : num(r, 5, 50, 1), night: r() < 0.5, helper: r() < 0.5 ? 0 : num(r, 10, 90), invoice: r() < 0.5 ? false : true, overhead: num(r, 0, 80), extraMinutes: r() < 0.3 ? 0 : 15 }; if (r() < 0.3) o.materials = 0; if (r() < 0.3) o.taxRate = 0.2; if (r() < 0.2) o.timeScale = 6; add('estimate', 'estimate', [o]); }
    add('estimate', 'estimate', [{ base: 300, invoice: true, taxRate: null, materials: null }]);
    return { source: 'prototypes/janusz/stawka.js', cases };
  },
  szkolenia() {
    const M = mod('szkolenia.js'), J = mod('jobs.js'), cases = [], add = adder(cases, M), ids = Object.keys(M.CERTS), jobs = Object.keys(J.JOBS).concat(['nieznany']);
    const sets = [{}, { sep: true }, { hydr: true, wyk: true }, Object.fromEntries(ids.map(i => [i, true])), { hydr: false }];
    for (const c of sets) for (const j of jobs) { add('for_job', 'forJob', [c, j]); add('mods_for', 'modsFor', [c, j]); }
    for (const c of sets) for (const id of ids.concat(['xxx'])) for (const money of [0, 249, 250, 899, 900, 5000]) add('buy', 'buy', [c, id, money]);
    return { source: 'prototypes/janusz/szkolenia.js', cases };
  },
  spec() {
    const M = mod('specjalizacje.js'), J = mod('jobs.js'), cases = [], add = adder(cases, M), areas = Object.keys(M.AREAS), jobs = Object.keys(J.JOBS).concat(['nieznany']);
    add('fresh', 'fresh', []);
    const certSets = [{}, { hydr: true }, { sep: true, wyk: true }, { hydr: true, sep: true, wyk: true, stol: true }];
    for (const a of areas) for (const xp of [0, 5, 14.9, 15, 30, 44.9, 45, 99.9, 100, 250]) for (const c of certSets) { add('level', 'level', [xp, a, c]); add('next', 'next', [{ [a]: xp }, c, a]); }
    for (const a of areas) add('level', 'level', [50, a, null]);
    for (const st of [0, 1, 2.5, 3, 4, 5]) for (const big of [false, true]) add('gain', 'gain', [st, big]);
    const states = [M.fresh(), { hydraulika: 20, elektryka: 50, wykonczenia: 99, stolarka: 120 }, { hydraulika: 14.5 }];
    for (const s of states) for (const j of jobs) { for (const c of certSets) add('mods', 'mods', [s, c, j]); for (const st of [1, 3, 5]) for (const big of [false, true]) add('add_xp', 'addXp', [s, j, st, big]); }
    return { source: 'prototypes/janusz/specjalizacje.js', cases };
  },
  bus() {
    const M = mod('bus.js'), cases = [], add = adder(cases, M), r = lcg(8);
    add('fresh', 'fresh', []);
    const buses = [0, 10, 24.9, 25, 39.9, 40, 49.5, 50, 69.9, 70, 74.9, 75, 94.9, 95, 100].map(c => ({ cond: c, broken: false, km: 3, breakdowns: 1 })).concat([{ cond: 30, broken: true, km: 9, breakdowns: 4 }, { cond: 96, broken: true, km: 0, breakdowns: 0 }]);
    for (const b of buses) { add('label', 'label', [b]); for (const lv of [0, 1, 2, 3, 4]) for (const n of [false, true]) { add('drive', 'drive', [b, lv, n]); for (const m of [undefined, 0, 1, 1.25]) add('chance', 'chance', [b, lv, n, ...(m === undefined ? [] : [m])]); }
      for (let seed = 1; seed <= 6; seed++) for (const n of [false, true]) add('roll_breakdown', 'rollBreakdown', [b, seed % 4, n, { $rng: seed }, 1.25]);
      for (const k of ['laweta', 'sam', 'kurier']) for (const n of [false, true]) for (let seed = 1; seed <= 5; seed++) add('resolve', 'resolve', [k, b, n, { $rng: seed }]);
      for (const k of ['przeglad', 'remont']) { add('service_cost', 'serviceCost', [b, k]); for (const money of [0, 89, 90, 200, 5000]) add('service', 'service', [b, k, money]); } }
    return { source: 'prototypes/janusz/bus.js', cases };
  },
  ksiega() {
    const M = mod('ksiega.js'), cases = [], add = adder(cases, M), r = lcg(21), cats = Object.keys(M.CATS), keys = ['2027-03', '2027-04', '2027-12', '2028-01'];
    add('fresh', 'fresh', []);
    let l = M.fresh();
    for (let i = 0; i < 70; i++) { const key = keys[Math.floor(r() * keys.length)], c = cats[Math.floor(r() * cats.length)], amt = r() < 0.1 ? 0 : num(r, -900, 900, 3);
      add('book', 'book', [l, key, c, amt]); l = M.book(l, key, c, amt);
      if (i % 5 === 0) { const net = num(r, -50, 400, 2), h = num(r, 0.2, 5, 2); add('note_job', 'noteJob', [l, key, net, h]); l = M.noteJob(l, key, net, h); } }
    add('keys', 'keys', [l]); add('keys', 'keys', [M.fresh()]);
    for (const key of keys.concat(['2030-01'])) { add('booked_total', 'bookedTotal', [l, key]); for (const u of [0, 12.34, -250.5, 0.004]) add('summary', 'summary', [l, key, u]); add('summary', 'summary', [l, key]); }
    return { source: 'prototypes/janusz/ksiega.js', cases };
  },
  rok() {
    const M = mod('rok.js'), K = mod('ksiega.js'), cases = [], add = adder(cases, M), r = lcg(33), cats = Object.keys(K.CATS);
    add('fresh_meta', 'freshMeta', []);
    const metas = [M.freshMeta(), { points: 50, spent: 0, perks: { kapital: 1, renoma: 5, znajomosci: 0, kursy: 3 }, games: 2, years: [] }, { points: 7, spent: 3, perks: { kapital: 3, renoma: 2, znajomosci: 1, kursy: 0 }, games: 1, years: [] }];
    for (const m of metas) { add('bonuses', 'bonuses', [m]); for (const id of Object.keys(M.PERKS).concat(['xxx'])) { if (id !== 'xxx') add('perk_cost', 'perkCost', [m, id]); add('buy', 'buy', [m, id]); } }
    let l = K.fresh();
    for (const y of ['2027', '2028']) for (let mo = 1; mo <= 12; mo++) { const key = y + '-' + String(mo).padStart(2, '0'); if (mo % 4 === 0 && y === '2028') continue; for (const c of cats.slice(0, 8)) l = K.book(l, key, c, num(r, -2000, 4000, 2)); for (let j = 0; j < 4; j++) l = K.noteJob(l, key, num(r, -20, 300, 2), num(r, 0.5, 6, 2)); }
    for (const y of ['2026', '2027', '2028']) add('summary', 'summary', [l, y]);
    const tie = K.book(K.book(K.fresh(), '2030-01', 'zlecenia', 500), '2030-02', 'zlecenia', 500); add('summary', 'summary', [tie, '2030']);
    const sums = [M.summary(l, '2027'), M.summary(l, '2028'), M.summary(K.fresh(), '2027'), { plus: 100, jobs: 5, perHour: 10 }, { plus: 40000, jobs: 200, perHour: 180 }];
    for (const s of sums) for (const rp of [0, 10, 45, 120]) for (const seed of [0, 1, 2027, 2028, 4294967295, -5]) add('ranking', 'ranking', [s, rp, seed]);
    const statSets = [{ avgStars: 4.5, claimsOpen: 0, avgIndex: 60, tendersWon: 1, contractsDone: 2 }, { avgStars: 1.2, claimsOpen: 3, avgIndex: null, tendersWon: 0, contractsDone: 0 }, { avgStars: 3, claimsOpen: 0, avgIndex: 54.9, tendersWon: 0 }, { avgStars: 4, claimsOpen: 0 }];
    for (const s of sums) for (const st of statSets) { add('awards', 'awards', [s, st]); const aw = M.awards(s, st); for (const rank of [1, 2, 3, 5, 6]) add('prestige', 'prestige', [s, st, aw, rank]); }
    return { source: 'prototypes/janusz/rok.js', cases };
  },
  fuszerka() {
    const M = mod('fuszerka.js'), J = mod('jobs.js'), cases = [], add = adder(cases, M), r = lcg(77), jobIds = Object.keys(J.JOBS), cl = Object.keys(J.CLIENTS);
    for (const x of [-5, 0, 14, 15, 39.9, 40, 69, 70, 100]) add('level_for', 'levelFor', [x]);
    const adjs = [undefined, {}, { time: 7, satBonus: 4, payMult: 1.25, hazardMult: 0.5, attentionMult: 0.75, defects: [{ label: 'bałagan ekipy', sev: 1.5, vis: 0.6 }, { label: 'iskra', sev: 3, vis: 0.2, hazard: 1.2 }] }, { time: -3, satBonus: -10, payMult: 0, hazardMult: 0, attentionMult: 0 }];
    const results = [];
    for (const id of jobIds) { const j = J.JOBS[id];
      const pat = [() => 'dobrze', () => 'skrot', () => 'fusz', i => (i % 2 ? 'skrot' : 'dobrze'), i => (i % 2 ? 'fusz' : 'dobrze'), () => ['dobrze', 'skrot', 'fusz'][Math.floor(r() * 3)], () => ['dobrze', 'skrot', 'fusz'][Math.floor(r() * 3)], () => ['dobrze', 'skrot', 'fusz'][Math.floor(r() * 3)]];
      pat.forEach((p, pi) => { const picks = j.steps.map((s, i) => { const o = { stepId: s.id, optionId: p(i) }; if (pi % 3 !== 0) o.accuracy = r() < 0.15 ? null : +r().toFixed(3); return o; });
        cl.forEach((c, ci) => { const adj = adjs[(pi + ci) % adjs.length]; const args = [{ $data: 'roboty', id }, picks, { $data: 'klienci', id: c }].concat(adj === undefined ? [] : [adj]); add('evaluate', 'evaluate', args);
          if (pi % 3 === 0 && ci % 3 === 0) results.push(clone(M.evaluate(clone(j), clone(picks), clone(J.CLIENTS[c]), adj ? clone(adj) : undefined))); }); }); }
    results.forEach((res, i) => { const c = cl[i % cl.length]; for (let seed = 1; seed <= 3; seed++) { add('roll_claim', 'rollClaim', [res, { $rng: seed }]); add('client_comment', 'clientComment', [{ $data: 'klienci', id: c }, res, { $rng: seed }]); } });
    return { source: 'prototypes/janusz/fuszerka.js', cases };
  },
  rng() {
    const cases = [];
    for (const seed of [0, 1, 2, 7, 42, 12345, 2147483648, 4294967295]) { const r = lcg(seed), out = []; for (let i = 0; i < 25; i++) out.push(r()); cases.push({ fn: 'sequence', args: [seed, 25], out }); }
    return { source: null, cases };
  },
};

function build(name) {
  const m = MODULES[name](), file = m.source ? path.join(ROOT, m.source) : __filename;
  return { module: name, source: m.source, version: ver(file), cases: m.cases };
}
if (require.main === module) {
  const names = process.argv.slice(2).length ? process.argv.slice(2) : Object.keys(MODULES);
  fs.mkdirSync(OUT, { recursive: true });
  for (const n of names) { if (!MODULES[n]) throw new Error('Nieznany moduł: ' + n); const g = build(n); fs.writeFileSync(path.join(OUT, n + '.json'), JSON.stringify(g)); console.log(n + ': ' + g.cases.length + ' przypadków (wersja ' + g.version + ')'); }
}
module.exports = { build, MODULES, lcg };
