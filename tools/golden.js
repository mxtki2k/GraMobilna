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
const DATA_JS = { przetargi: () => mod('przetargi.js').TENDERS, kontrakty: () => (mod('przetargi.js'), mod('kontrakty.js').CONTRACTS), roboty: () => mod('jobs.js').JOBS, klienci: () => mod('jobs.js').CLIENTS, kandydaci: () => Object.fromEntries(mod('ekipa.js').CANDIDATES.map(c => [c.id, c])) };
/* {"$data": "roboty", "id": "kran"} to wpis z data/*.json (w Godocie ładowany z pliku, w JS brany z modułu). */
const rngify = a => (a && typeof a === 'object' && !Array.isArray(a) && '$rng' in a ? lcg(a.$rng) : (a && typeof a === 'object' && !Array.isArray(a) && '$data' in a ? clone(a.id === undefined ? DATA_JS[a.$data]() : DATA_JS[a.$data]()[a.id]) : a));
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
  finanse() {
    const M = mod('finanse.js'), cases = [], add = adder(cases, M), r = lcg(91), L = Object.keys(M.LENDERS);
    add('fresh', 'fresh', []);
    const fins = [M.fresh()]; let f = M.fresh();
    for (const [lid, amt] of [['kuzyn', 800], ['gienek', 1200], ['bank', 3000], ['gienek', 500], ['kuzyn', 600]]) { f = M.takeLoan(f, lid, amt, 3).fin; fins.push(f); }
    f = M.addDebt(f, 'gienek', 2500); fins.push(f); const poor = JSON.parse(JSON.stringify(f)); poor.loans.forEach(l => { l.missed = 2; }); fins.push(poor);
    for (const x of fins) { add('debt', 'debt', [x]); x.loans.forEach(l => { add('min_pay', 'minPay', [l]); add('collection', 'collection', [l]); for (const ms of [0, 1, 2, 3, 4]) add('collection', 'collection', [Object.assign({}, l, { missed: ms })]); });
      for (const money of [0, 5, 100, 400, 999.5, 5000]) { add('settle', 'settle', [x, money]); for (const lo of x.loans) { add('repay', 'repay', [x, lo.id, 300, money]); } add('repay', 'repay', [x, 99, 10, money]); add('pay_tax', 'payTax', [Object.assign(JSON.parse(JSON.stringify(x)), {}), money]); }
      add('upkeep', 'upkeep', [x]); add('hire_accountant', 'hireAccountant', [x, 100.5]); add('hire_accountant', 'hireAccountant', [x, 2000]); add('decay_risk', 'decayRisk', [x]); }
    for (const lid of L.concat(['xxx'])) for (const amt of [0, 100, 1000, 1500, 1501, 3000, 5000, 6000]) for (const rt of [0, 2.4, 2.5, 5]) for (const x of [fins[0], fins[3], fins[6]]) add('take_loan', 'takeLoan', [x, lid, amt, rt]);
    for (const lid of L) add('add_debt', 'addDebt', [fins[2], lid, 777]);
    for (let i = 0; i < 40; i++) { const x = JSON.parse(JSON.stringify(M.fresh())); x.tax = { risk: num(r, 0, 100, 1), unreported: num(r, 0, 5000, 1), due: num(r, 0, 900, 1), accountant: r() < 0.5 };
      for (const payout of [0, 100, 333.3, 800]) for (const inv of [true, false]) add('add_income', 'addIncome', [x, payout, inv]);
      for (const mods of [undefined, {}, { cover: true }, { force: true }, { cover: true, force: true }]) { add('audit_chance', 'auditChance', mods ? [x, mods] : [x]); for (let seed = 1; seed <= 3; seed++) add('roll_audit', 'rollAudit', [x, mods || {}, { $rng: seed + i }]); } }
    return { source: 'prototypes/janusz/finanse.js', cases };
  },
  osiedle() {
    const M = mod('osiedle.js'), cases = [], add = adder(cases, M), r = lcg(55), ids = Object.keys(M.CONTACTS);
    add('fresh', 'fresh', []);
    const oss = [M.fresh(), { contacts: { urzad: { trust: 20, owes: 0 }, hurt: { trust: 50, owes: 2 }, sasiad: { trust: 5, owes: 3 } }, gossip: 70, rival: { name: 'Bogdan-Bud', power: 60, grudge: 40 } }, { contacts: { policja: { trust: 99, owes: 1 } }, gossip: 3, rival: { name: 'Bogdan-Bud', power: 5, grudge: 0 } }];
    for (const os of oss) { add('owed_contact', 'owedContact', [os]); add('gossip_mult', 'gossipMult', [os]);
      for (const id of ids.concat(['xxx'])) for (const money of [0, 49.5, 50, 100, 150, 999]) { add('meet', 'meet', [os, id, money]); add('repay_favor', 'repayFavor', [os, id, money]); } for (const id of ids.concat(['xxx'])) add('use_favor', 'useFavor', [os, id]);
      for (const st of [1, 2, 3, 4, 5]) for (const g of [undefined, 0.4, 1.6]) for (const sc of [false, true]) add('update_gossip', 'updateGossip', [os, Object.assign({ stars: st, scandal: sc }, g === undefined ? {} : { gossipy: g })]);
      for (const ctx of [{ rating: 2.2, tier: 0 }, { rating: 4.5, tier: 5 }, { rating: 3, tier: 2 }]) { add('strength', 'strength', [ctx]); add('undercut', 'undercut', [os, ctx]); }
      for (let seed = 1; seed <= 25; seed++) { const crew = [0, 1, 2].map(i => ({ id: 'w' + i, mood: num(r, 5, 90, 0) })); add('tick_rival', 'tickRival', [os, { rating: 3, tier: 1, crew }, { $rng: seed }]); add('tick_rival', 'tickRival', [os, { rating: 3, tier: 1 }, { $rng: seed }]); } }
    return { source: 'prototypes/janusz/osiedle.js', cases };
  },
  ekipa() {
    const M = mod('ekipa.js'), cases = [], add = adder(cases, M), r = lcg(14), cand = M.CANDIDATES;
    for (const c of cand) add('new_worker', 'newWorker', [{ $data: 'kandydaci', id: c.id }]);
    for (const m of [0, 19, 20, 39.9, 40, 59, 60, 79.9, 80, 100]) { add('mood_label', 'moodLabel', [m]); add('mood_emoji', 'moodEmoji', [m]); }
    const mk = () => { const w = M.newWorker(cand[Math.floor(r() * cand.length)]); w.mood = num(r, 0, 100, 0); w.owed = r() < 0.5 ? 0 : num(r, 0, 500, 0); w.strikes = Math.floor(r() * 3); w.grudge = r() < 0.3 ? 0 : num(r, 0, 100, 0); w.gratitude = r() < 0.5 ? 0 : num(r, 0, 100, 0); if (r() < 0.2) { delete w.diligence; } return w; };
    const states = ['trzezwy', 'kac', 'po-piwie', 'pijany', 'xxx', undefined];
    for (let i = 0; i < 60; i++) { const w = mk();
      add('risk', 'risk', [w]); add('risk', 'risk', [w, { night: true }]); for (let seed = 1; seed <= 3; seed++) { add('attendance', 'attendance', [w, { $rng: seed + i }, {}]); add('attendance', 'attendance', [w, { $rng: seed + i }, { night: true }]); add('walks_out', 'walksOut', [w, { $rng: seed + i }]); }
      for (const s of states) { add('helper_effect', 'helperEffect', s === undefined ? [w] : [w, s]); add('sloppy', 'sloppy', [w, s === undefined ? null : s, { $rng: i + 1 }]); }
      for (const o of ['dobrze', 'skrot', 'fusz']) add('moral_friction', 'moralFriction', [w, o]);
      add('demand', 'demand', [w]); add('quits', 'quits', [w]); for (const acc of [true, false]) add('answer_demand', 'answerDemand', [w, acc, 120]); }
    for (let i = 0; i < 50; i++) { const ws = [mk(), mk(), mk()].map((w, k) => Object.assign(w, { id: 'w' + k })), pay = {}; ws.forEach(w => { const x = r(); pay[w.id] = x < 0.15 ? 0 : x < 0.5 ? w.wage : x < 0.8 ? w.wage + w.owed : Math.round(w.wage * 1.5 + w.owed); }); if (r() < 0.2) delete pay.w1;
      add('apply_pay', 'applyPay', [ws, pay, r() < 0.5 ? {} : { patienceBonus: num(r, -5, 15, 1) }]); add('default_pay', 'defaultPay', [ws, Math.floor(r() * 900)]); for (let seed = 1; seed <= 3; seed++) add('side_gigs', 'sideGigs', [ws, { $rng: seed + i }]); }
    return { source: 'prototypes/janusz/ekipa.js', cases };
  },
  swiat() {
    const M = mod('swiat.js'), cases = [], add = adder(cases, M), r = lcg(63), cand = mod('ekipa.js').CANDIDATES, E = mod('ekipa.js');
    add('new_world', 'newWorld', []);
    const mk = () => { const w = E.newWorker(cand[Math.floor(r() * cand.length)]); w.mood = num(r, 0, 100, 0); w.alcohol = r() < 0.15 ? undefined : num(r, 0, 1, 2); w.license = r() < 0.5; if (r() < 0.2) w.licenseStrikes = 1; w.driving = r() < 0.15 ? undefined : num(r, 0, 1, 2); return w; };
    const worlds = [{ heat: 0.25 }, { heat: 0.7, night: true }, { heat: 0.05, accMult: 0.55 }, { heat: 0.4, accMult: 0.8, night: true }, { heat: 0.9, night: false, accMult: 1.4 }];
    for (let i = 0; i < 40; i++) { const w = mk();
      for (const ctx of [{}, { paydayEve: true }, { night: true }, { paydayEve: true, night: true }]) for (let seed = 1; seed <= 3; seed++) add('roll_state', 'rollState', [w, ctx, { $rng: seed + i }]);
      for (const world of worlds) for (const st of ['trzezwy', 'kac', 'po-piwie', 'pijany']) { for (const mode of ['worker', 'owner', 'courier']) add('drive_risk', 'driveRisk', [w, st, world, mode]);
        for (let seed = 1; seed <= 4; seed++) for (const mode of ['worker', 'owner', 'courier']) add('resolve_drive', 'resolveDrive', [mode === 'worker' ? w : (mode === 'owner' ? null : null), st, world, mode, { $rng: seed * 7 + i }]); }
      for (let seed = 1; seed <= 8; seed++) add('resolve_drive', 'resolveDrive', [w, ['trzezwy', 'kac', 'po-piwie', 'pijany'][seed % 4], worlds[seed % 5], 'worker', { $rng: seed + i * 13 }]); }
    for (const p of [0, 0.079, 0.08, 0.19, 0.2, 0.5]) add('band', 'band', [p]);
    for (let i = 0; i < 40; i++) { const w = mk(); for (let seed = 1; seed <= 12; seed++) { const st = ['trzezwy', 'kac', 'po-piwie', 'pijany'][seed % 4], res = M.resolveDrive(JSON.parse(JSON.stringify(w)), st, worlds[seed % 5], 'worker', lcg(seed + i * 5)); if (seed === 1) add('aftermath_options', 'aftermathOptions', [w, res]); if (res.incident) { add('aftermath_options', 'aftermathOptions', [w, res]); for (const ch of ['kryj', 'potracaj', 'ostrzez', 'zwolnij', 'xxx']) add('apply_aftermath', 'applyAftermath', [w, ch, res]); } } }
    add('aftermath_options', 'aftermathOptions', [null, { incident: true, cost: 100 }]);
    for (const h of [0.05, 0.25, 0.6, 0.9]) for (const d of [undefined, 0, 0.1, -0.2]) add('tick_world', 'tickWorld', d === undefined ? [{ heat: h }] : [{ heat: h }, d]);
    add('tick_workers', 'tickWorkers', [[{ id: 'a', outJobs: 2 }, { id: 'b', outJobs: 0 }, { id: 'c', outJobs: 1 }]]);
    return { source: 'prototypes/janusz/swiat.js', cases };
  },
  siedziba() {
    const M = mod('siedziba.js'), cases = [], add = adder(cases, M), r = lcg(37);
    add('fresh', 'fresh', []);
    const hqs = [M.fresh()]; for (let i = 0; i < 40; i++) { const hq = M.fresh(); hq.tier = Math.floor(r() * 6); Object.keys(hq.up).forEach(k => { hq.up[k] = Math.floor(r() * 4); }); hq.assets.bus = Math.floor(r() * 4); hqs.push(hq); }
    for (const hq of hqs) { add('clone', 'clone', [hq]); add('next_tier', 'nextTier', [hq]); add('effects', 'effects', [hq]); add('loot_value', 'lootValue', [hq]);
      for (const ex of [undefined, 0, 500, 3000]) { add('attractiveness', 'attractiveness', ex === undefined ? [hq] : [hq, ex]); add('theft_chance', 'theftChance', ex === undefined ? [hq] : [hq, ex]); }
      for (const money of [0, 99.5, 250, 1000, 50000, 1e6]) { add('buy_tier', 'buyTier', [hq, money]); for (const [g, ks] of [['up', Object.keys(hq.up)], ['assets', ['bus']]]) for (const k of ks) { add('next_level', 'nextLevel', [g, k, hq]); add('buy', 'buy', [hq, g, k, money]); } }
      for (let seed = 1; seed <= 6; seed++) for (const ex of [undefined, 0, 800]) add('resolve_theft', 'resolveTheft', ex === undefined ? [hq, { $rng: seed }] : [hq, { $rng: seed }, ex]);
      const hist = [{ index: 10 }, { index: 55 }, { index: 30 }, { index: 80 }], ratings = [5, 4, 3, 5, 2, 4, 4, 5, 3, 1, 5, 4];
      for (const [h, rt, oc, ts] of [[[], [], 0, 0], [hist, ratings, 2, 0.5], [hist.slice(0, 2), ratings.slice(0, 3), 0, 1], [hist, [], 5, 2]]) add('rating', 'rating', [hq, h, rt, oc, ts]); }
    for (const st of [1, 2, 2.5, 3.7, 5]) for (const d of [undefined, 0, 6, 12]) add('payout_mult', 'payoutMult', d === undefined ? [st] : [st, d]);
    return { source: 'prototypes/janusz/siedziba.js', cases };
  },
  fabula() {
    const M = mod('fabula.js'), cases = [], add = adder(cases, M), ids = M.BEATS.map(b => b.id);
    add('fresh', 'fresh', []);
    const ctxs = []; for (const done of [0, 1, 2, 4, 5, 7, 8, 12, 18, 30]) for (const extra of [{}, { crew: ['kacper'], flags: { kacper_prawko: true } }, { crew: ['kacper'], accountant: true, taxRisk: 40, owedContact: 'urzad', rating: 3, tier: 1, gossip: 70 }, { crew: [], rating: 2.0, tier: 0, flags: { sprzedane: true }, fusz: 10 }, { rating: 4.5, fusz: 20, tier: 3 }, { rating: 3.0, tier: 3, fusz: 50 }]) ctxs.push(Object.assign({ done, crew: [], flags: {} }, extra));
    const stories = [M.fresh(), { fired: ['spadek'], flags: {}, log: [], ending: null }, { fired: ['spadek', 'gienek', 'bogdan'], flags: { gienek_rata: true }, log: [{ beat: 'spadek', title: 'x', choice: 'y' }], ending: null }, { fired: ids, flags: {}, log: [], ending: null }];
    for (const c of ctxs) { add('ending', 'ending', [c]); for (const s of stories) add('due', 'due', [s, c]); for (let seed = 1; seed <= 3; seed++) add('roll_mystery', 'rollMystery', [c, { $rng: seed }]); }
    for (const s of stories) for (const b of M.BEATS) b.choices.forEach((ch, i) => { add('resolve', 'resolve', [s, b.id, i]); for (const gos of [0, 59, 60, 100]) cases.push({ fn: 'choice_available', args: [b.id, i, { gossip: gos }], out: M.choiceAvailable(ch, { gossip: gos }) }); });
    for (const idx of [0, 15, 16, 39, 40, 99]) add('resolve_mystery', 'resolveMystery', [{ index: idx }]);
    return { source: 'prototypes/janusz/fabula.js', cases };
  },
  ubrania() {
    const M = mod('ubrania.js'), J = mod('jobs.js'), cases = [], add = adder(cases, M), r = lcg(48), outfits = Object.keys(M.OUTFITS), clients = Object.keys(M.TASTE).concat(['nieznany']), jobs = Object.keys(J.JOBS).concat(['nieznana']);
    add('fresh', 'fresh', []); for (const j of jobs) add('messy', 'messy', [j]);
    const items = []; for (const id of outfits) for (const cond of [100, 60, 5]) for (const dirty of [false, true]) for (const smell of [false, true]) items.push({ uid: 1 + items.length, id, cond, dirty, smell });
    for (const it of items) for (const c of clients) for (const ctx of [undefined, {}, { formal: true }, { job: 'malowanie' }, { formal: true, job: 'kran' }]) { add('impression', 'impression', ctx === undefined ? [it, c] : [it, c, ctx]); add('effect', 'effect', ctx === undefined ? [it, c] : [it, c, ctx]); }
    const wards = [M.fresh(), { owned: [{ uid: 1, id: 'wlasne', cond: 100, dirty: false, smell: false }, { uid: 2, id: 'garnitur', cond: 80, dirty: false, smell: false }, { uid: 3, id: 'dres', cond: 12, dirty: true, smell: true }], worn: 2, nextUid: 4, crew: { a: { id: 'tshirt', cond: 90 }, b: { id: 'kurtka', cond: 25 }, c: { id: 'kombinezon', cond: 10 } } }, { owned: [{ uid: 1, id: 'wlasne', cond: 100, dirty: false, smell: false }, { uid: 5, id: 'lux', cond: 3, dirty: true, smell: false }], worn: 5, nextUid: 6, crew: {} }];
    for (const w of wards) { add('current', 'current', [w]); for (const j of jobs) for (let seed = 1; seed <= 4; seed++) add('after_job', 'afterJob', [w, j, { $rng: seed }]);
      for (const uid of [1, 2, 3, 5, 99]) { add('wash', 'wash', [w, uid, 20]); add('wash', 'wash', [w, uid, 5]); add('wear', 'wear', [w, uid]); add('sell', 'sell', [w, uid]); }
      for (const id of outfits.concat(['xxx'])) for (const money of [0, 100, 5000]) { add('buy', 'buy', [w, id, money]); add('buy', 'buy', [w, id, money, 0.75]); add('buy', 'buy', [w, id, money, 1, { price: 33, cond: 55, smell: true }]); add('buy', 'buy', [w, id, money, 1, {}]); }
      for (const id of Object.keys(M.UNIFORMS).concat(['xxx'])) for (const money of [0, 100, 5000]) add('buy_uniform', 'buyUniform', [w, 'z', id, money]);
      const crew = [{ id: 'a' }, { id: 'b' }, { id: 'c' }, { id: 'd' }];
      for (const wid of ['a', 'b', 'c', 'd']) { add('uniform_of', 'uniformOf', [w, wid]); for (const sg of [undefined, 0, 1, 3, 9]) { add('uniform_cred', 'uniformCred', sg === undefined ? [w, wid] : [w, wid, sg]); add('crew_sat', 'crewSat', sg === undefined ? [w, wid] : [w, wid, sg]); } for (const j of jobs.slice(0, 5)) add('uniform_after_job', 'uniformAfterJob', [w, wid, j]); }
      for (const cr of [[], crew, crew.slice(0, 2), [{ id: 'd' }]]) { add('bhp_ok', 'bhpOk', [w, cr]); add('crew_mood', 'crewMood', [w, cr]); for (const sg of [undefined, 2]) add('crew_cred', 'crewCred', sg === undefined ? [w, cr] : [w, cr, sg]); } }
    for (const d of [0, 1, 2, 7, 30, 100, 365, 1000, 123456]) add('lumpeks', 'lumpeks', [d]);
    for (const s of [undefined, 0, 1, 2, 3, 5]) add('logo_mult', 'logoMult', s === undefined ? [] : [s]);
    return { source: 'prototypes/janusz/ubrania.js', cases };
  },
  kontrakty() {
    const Pr = mod('przetargi.js'), M = mod('kontrakty.js'), J = mod('jobs.js'), F = mod('fuszerka.js'), cases = [], add = adder(cases, M), r = lcg(19), ids = Object.keys(M.CONTRACTS), JOBS_REF = { $data: 'roboty' }, clients = J.CLIENTS;
    void Pr;
    add('fresh', 'fresh', []);
    for (const t of [0, 1, 2, 3, 4, 5, 6]) add('slots', 'slots', [t]);
    for (const id of ids) { const c = M.CONTRACTS[id]; add('premium_of', 'premiumOf', [c]); add('tranche_of', 'trancheOf', [c]); add('quote', 'quote', [c, JOBS_REF]); }
    for (const d of [0, 3, 4, 8, 14, 22, 32, 99]) add('available', 'available', [d]);
    let states = [M.fresh()];
    for (const id of ids.slice(0, 6)) for (const clock of [480, 1920, 5000, 20000.5]) for (const limit of [undefined, 1, 2, 3]) for (const opts of [undefined, {}, { priceMult: 0.85, wadium: 400 }]) {
      const s0 = states[Math.floor(r() * states.length)], args = [s0, id, clock, JOBS_REF, opts || {}].concat(limit === undefined ? [] : [limit]);
      add('accept', 'accept', args); const out = M.accept(clone(s0), id, clock, clone(J.JOBS), opts || {}, limit); if (out.ok && states.length < 40) states.push(out.state); }
    for (const s of states) { add('count_active', 'countActive', [s]); for (const lim of [undefined, 1, 2, 3]) add('can_accept', 'canAccept', lim === undefined ? [s] : [s, lim]); add('promote', 'promote', [s]); for (const id of ids) add('switch_to', 'switchTo', [s, id]); if (s.active) add('cancel', 'cancel', [s]); }
    const running = states.filter(s => s.active);
    for (const s of running) for (const clock of [480, s.active.acceptedAt + 2000, s.active.acceptedAt + 20000]) add('stage_level', 'stageLevel', [s, clock]);
    for (let i = 0; i < 60; i++) { const s = clone(running[i % running.length]), a = s.active, c = M.CONTRACTS[a.id]; if (a.stage >= c.stages.length) continue;
      const job = J.JOBS[c.stages[a.stage].job], picks = job.steps.map(stp => ({ stepId: stp.id, optionId: ['dobrze', 'skrot', 'fusz'][Math.floor(r() * 3)], accuracy: +r().toFixed(3) })), res = F.evaluate(clone(job), picks, clone(clients[c.client]));
      add('record_stage', 'recordStage', [s, res, res.payout]); add('record_stage', 'recordStage', [s, res]); }
    for (const id of ids) for (let seed = 1; seed <= 12; seed++) { const rr = lcg(seed * 31), c = M.CONTRACTS[id]; let s = M.accept(M.fresh(), id, 480, clone(J.JOBS), seed % 2 ? {} : { wadium: 300, priceMult: 1.1 }, 1).state;
      for (const stg of c.stages) { const job = J.JOBS[stg.job], picks = job.steps.map(stp => ({ stepId: stp.id, optionId: ['dobrze', 'skrot', 'fusz'][Math.floor(rr() * 3)], accuracy: +rr().toFixed(3) })); const res = F.evaluate(clone(job), picks, clone(clients[c.client])); s = M.recordStage(s, res, res.payout).state; }
      const cl = Object.keys(clients)[seed % 6]; for (const late of [0, 1440 * 3, 1440 * 12]) add('final', 'final', [s, s.active.deadlineAt + late - 1439, { $data: 'klienci', id: cl }, { $rng: seed }]); }
    return { source: 'prototypes/janusz/kontrakty.js', cases };
  },
  scen() {
    const K = mod('kontrakty.js'), Pr = mod('przetargi.js'), J = mod('jobs.js'), F = mod('fuszerka.js'), Cz = mod('czas.js'), Ks = mod('ksiega.js'), cases = []; void Pr;
    function run(seed, cid) {
      const rng = lcg(seed), jobs = clone(J.JOBS), clients = clone(J.CLIENTS); let state = K.fresh(), clock = Cz.startClock(), money = 1000, ledger = Ks.fresh();
      const key = Cz.dateOf(clock).monthKey, acc = K.accept(state, cid, clock, jobs, {}, 1); state = acc.state; money += acc.deposit; ledger = Ks.book(ledger, key, 'zlecenia', acc.deposit);
      const log = [], stages = K.CONTRACTS[cid].stages.length;
      while (state.active && state.active.stage < stages) {
        const lv = K.stageLevel(state, clock); clock = lv.startAt; const job = jobs[lv.job];
        const picks = job.steps.map(s => { const x = rng(), a = rng(); return { stepId: s.id, optionId: x < 0.55 ? 'dobrze' : x < 0.85 ? 'skrot' : 'fusz', accuracy: Math.round(a * 1000) / 1000 }; });
        const j = Object.assign({}, job, { base: Math.round(job.base * lv.mult) }), r = F.evaluate(j, picks, clients[lv.client], { payMult: lv.priceMult });
        clock += Cz.minutes(r.time, lv.slot === 'noc'); money += r.payout - r.cost; ledger = Ks.book(ledger, key, 'zlecenia', r.payout); ledger = Ks.book(ledger, key, 'materialy', -r.cost);
        const rs = K.recordStage(state, r, r.payout); state = rs.state; log.push({ level: lv, stars: r.stars, index: r.index, payout: r.payout, cost: r.cost, hidden: rs.result.hidden.length, last: rs.last });
      }
      clock += 1440 * 2; const cl = clients[K.CONTRACTS[cid].client], f = K.final(state, clock, cl, rng); state = f.state; money += f.net + f.wadiumBack;
      ledger = Ks.book(ledger, key, 'zdarzenia', f.bonus); ledger = Ks.book(ledger, key, 'reklamacje', -f.rework); ledger = Ks.book(ledger, key, 'kary', -(f.latePenalty + f.auditPenalty));
      const fi = Object.assign({}, f); delete fi.state;
      return { log, final: fi, money, month: Ks.summary(ledger, key, 0), clock, done: state.done, active: state.active };
    }
    for (const id of Object.keys(K.CONTRACTS)) for (let seed = 1; seed <= 12; seed++) cases.push({ fn: 'kontrakt_do_konca', args: [seed, id], out: clone(run(seed, id)) });
    return { source: 'prototypes/janusz/kontrakty.js', cases };
  },
  przetargi() {
    const M = mod('przetargi.js'), K = mod('kontrakty.js'), J = mod('jobs.js'), cases = [], add = adder(cases, M), ids = Object.keys(M.TENDERS), r = lcg(23); void K;
    for (const id of ids) add('cid', 'cid', [id]);
    const ctxs = []; for (const stars of [1, 2.25, 2.5, 2.75, 3.05, 3.3, 3.95, 4.5]) for (const tier of [0, 1, 2, 3, 4]) ctxs.push({ stars, tier, spec: { hydraulika: Math.floor(r() * 4), wykonczenia: Math.floor(r() * 4), stolarka: Math.floor(r() * 4), elektryka: Math.floor(r() * 4) } });
    ctxs.push({ stars: 5, tier: 5, spec: { hydraulika: 3, wykonczenia: 3, stolarka: 3, elektryka: 3 } }, { stars: 0.5, tier: 0, spec: {} });
    for (const id of ids) for (const ctx of ctxs) add('missing', 'missing', [{ $data: 'przetargi', id }, ctx]);
    const wins = []; for (const stars of [1, 2.5, 3, 4, 5]) for (const trust of [undefined, 0, 50, -40]) for (const rp of [undefined, 0, 10, 25, 90]) for (const outfit of [undefined, 0, 0.1, -0.05]) wins.push(Object.assign({ stars }, trust === undefined ? {} : { trust }, rp === undefined ? {} : { rivalPower: rp }, outfit === undefined ? {} : { outfit }));
    for (const w of wins) for (const b of ['low', 'std', 'high']) add('win_chance', 'winChance', [b, w]);
    for (let seed = 1; seed <= 40; seed++) for (const b of ['low', 'std', 'high']) add('bid', 'bid', [b, wins[seed * 7 % wins.length], { $rng: seed }]);
    for (const id of ids) for (const b of ['low', 'std', 'high']) add('terms', 'terms', [{ $data: 'przetargi', id }, b, { $data: 'roboty' }]);
    for (const cool of [{}, { blok: 3 }, { blok: 0 }]) for (const day of [0, 3, 9, 10, 11, 100]) add('cooldown_ok', 'cooldownOk', [cool, 'blok', day]);
    return { source: 'prototypes/janusz/przetargi.js', cases };
  },
  zlecenia_ekipy() {
    const M = mod('zlecenia_ekipy.js'), J = mod('jobs.js'), E = mod('ekipa.js'), F = mod('fuszerka.js'), Cz = mod('czas.js'), cases = [], add = adder(cases, M), r = lcg(29), jobIds = Object.keys(J.JOBS), cl = Object.keys(J.CLIENTS);
    const mk = () => { const w = E.newWorker(E.CANDIDATES[Math.floor(r() * 4)]); w.skill = num(r, 0.1, 1, 2); w.mood = num(r, 0, 100, 0); if (r() < 0.6) w.xp = { hydraulika: num(r, 0, 120, 1), wykonczenia: num(r, 0, 60, 1), stolarka: num(r, 0, 30, 1), elektryka: num(r, 0, 110, 1) }; if (r() < 0.15) delete w.diligence; return w; };
    const certSets = [undefined, {}, { hydr: true }, { sep: true, wyk: true, stol: true, hydr: true }];
    for (const id of cl.concat(['x'])) add('district_of', 'districtOf', [id]); for (const id of jobIds.concat(['x'])) add('difficulty', 'difficulty', [id]);
    for (const a of ['baza', 'osiedle', 'centrum', 'wies', 'xxx']) for (const b of ['baza', 'osiedle', 'centrum', 'wies', 'yyy']) add('travel', 'travel', [a, b]);
    for (const t of [undefined, null, 0, 1, 3, 5, 9]) add('board_size', 'boardSize', t === undefined ? [] : [t]);
    for (let i = 0; i < 40; i++) { const w = mk(), st = ['trzezwy', 'kac', 'po-piwie', 'pijany', undefined][i % 5]; for (const j of jobIds) for (const c of certSets) { add('lvl', 'lvl', c === undefined ? [w, j] : [w, j, c]); add('can_do', 'canDo', c === undefined ? [w, j] : [w, j, c]); }
      for (const j of jobIds.slice(0, 6)) { const offer = { job: j, client: cl[i % 6], district: 'osiedle', mult: 1.2 }; for (const c of certSets) { add('quality', 'quality', c === undefined ? [w, st === undefined ? null : st, offer] : [w, st === undefined ? null : st, offer, c]); add('accuracy', 'accuracy', c === undefined ? [w, st === undefined ? null : st, offer] : [w, st === undefined ? null : st, offer, c]); }
        for (const half of [false, true]) for (const stars of [1, 3, 5]) add('add_xp', 'addXp', [w, j, stars, half]); add('preview', 'preview', [w, st === undefined ? null : st, offer, Object.assign({}, i % 3 === 2 ? {} : { from: ['baza', 'wies'][i % 3] }, certSets[i % 4] === undefined ? {} : { certs: certSets[i % 4] })]); } }
    for (let seed = 1; seed <= 30; seed++) for (const n of [undefined, 4, 9]) add('make_board', 'makeBoard', [seed * 3, { $rng: seed }, [undefined, 2.5, 4.5, 0][seed % 4], jobIds, cl].concat(n === undefined ? [] : [n]).map(x => x === undefined ? null : x));
    const deps = { evaluate: F.evaluate, rollClaim: F.rollClaim, minutes: u => Cz.minutes(u, false), jobs: J.JOBS, clients: J.CLIENTS };
    for (let i = 0; i < 60; i++) { const w = mk(), st = ['trzezwy', 'kac', 'po-piwie', 'pijany'][i % 4], offer = { job: jobIds[i % jobIds.length], client: cl[i % 6], district: ['osiedle', 'centrum', 'wies'][i % 3], mult: 1 + (i % 5) * 0.2, id: i, day: 2 };
      const ctx = Object.assign({ clock: 600 + i * 37, from: ['baza', 'wies', 'centrum'][i % 3] }, i % 2 ? { payMult: 1.1 + i / 100, satBonus: i % 7 } : {}, i % 3 === 0 ? { certs: { hydr: true, sep: true } } : {});
      cases.push({ fn: 'simulate', args: clone([w, st, offer, { $rng: i + 1 }, ctx]), out: clone(M.simulate(clone(w), st, clone(offer), lcg(i + 1), deps, clone(ctx))) }); }
    const items = [{ row: 'Ty', start: 100, end: 400, label: 'a', kind: 'kontrakt' }, { row: 'Jan', start: -50, end: 60, label: 'b', kind: 'ekipa' }, { row: 'Jan', start: 1400, end: 1500, label: 'c', kind: 'dojazd' }, { row: 'Ty', start: 2000, end: 2100, label: 'd', kind: 'ekipa' }, { row: 'Z', start: 200, end: 200, label: 'e', kind: 'ekipa' }];
    for (const ds of [0, 1440, -1440, 1000]) add('build_plan', 'buildPlan', [ds, items]);
    return { source: 'prototypes/janusz/zlecenia_ekipy.js', cases };
  },
  alledrogo() {
    const M = mod('alledrogo.js'), cases = [], add = adder(cases, M), r = lcg(41);
    for (const t of Object.keys(M.TYPES)) for (const tier of [1, 2, 3]) add('new_price', 'newPrice', [t, tier]);
    for (const c of [0, 24.9, 25, 54.9, 55, 89.9, 90, 100]) for (const b of [false, true]) add('class_for_cond', 'classForCond', [c, b]);
    for (const seed of [0, 1, 2, 7, 13, 100, 7919 * 5 + 13, 4294967295, 12345678]) for (const count of [0, 1, 8, 30]) for (const start of [undefined, 0, 40]) add('gen_listings', 'genListings', start === undefined ? [seed, count] : [seed, count, start]);
    const markets = [null, { day: 5, listings: [{ id: 1 }, { id: 2 }], nextId: 8 }, { day: 5, listings: [{ id: 1 }, { id: 2 }, { id: 3 }, { id: 4 }], nextId: 12 }, { day: 1, listings: [], nextId: 0 }];
    for (const m of markets) for (const day of [1, 3, 5, 6, 8, 20]) for (const f of [undefined, false, true]) add('refresh', 'refresh', f === undefined ? [m, day] : [m, day, f]);
    const lists = M.genListings(77, 40, 0); add('remove_listing', 'removeListing', [{ day: 1, listings: lists.slice(0, 5), nextId: 5 }, 3]);
    for (let i = 0; i < lists.length; i++) { const l = lists[i]; for (let seed = 1; seed <= 3; seed++) add('ask', 'ask', [l, { $rng: seed + i }]);
      for (const money of [0, l.price + l.shipping - 1, l.price + l.shipping, 99999]) add('buy_now', 'buyNow', [l, money]);
      for (const mb of [1, l.price * 0.6, l.price * 1, l.price * 1.5]) for (const money of [10, 99999]) for (let seed = 1; seed <= 2; seed++) add('bid', 'bid', [l, mb, money, { $rng: seed + i }]); }
    // przedmioty: z zamówień po dostawie, potem modyfikowane stany
    const items = []; lists.slice(0, 30).forEach((l, i) => { const o = M.buyNow(l, 1e6); if (!o.ok) return; for (let seed = 1; seed <= 4; seed++) { const t = M.tickOrders([Object.assign({}, o.order, { eta: 1 })], lcg(seed * 11 + i)); t.arrived.forEach(a => { if (!a.lost) items.push(a.item); }); } });
    const orders = lists.slice(0, 20).map(l => M.buyNow(l, 1e6)).filter(x => x.ok).map((x, i) => Object.assign(x.order, { eta: 1 + (i % 3) }));
    for (let seed = 1; seed <= 25; seed++) add('tick_orders', 'tickOrders', [orders, { $rng: seed }]); add('tick_orders', 'tickOrders', [[], { $rng: 1 }]);
    const extra = items.slice(0, 20).map((it, i) => Object.assign({}, it, { status: i % 4 === 0 ? 'zepsute' : 'sprawny', cond: [100, 70, 40, 20, 5][i % 5], life: [30, 3, 1, 0][i % 4], uses: i % 3, hidden: i % 2 === 0, fake: i % 5 === 0 }));
    const all = items.concat(extra);
    for (const it of all) { add('unbox', 'unbox', [it]); add('bonus', 'bonus', [it]); add('fail_chance', 'failChance', [it]); add('break_item', 'breakItem', [it]); add('wear', 'wear', [it]); add('value', 'value', [it]); add('repair_cost', 'repairCost', [it]);
      for (let seed = 1; seed <= 3; seed++) { add('dispute', 'dispute', [it, { $rng: seed }]); for (const mode of ['honest', 'lie']) add('sell', 'sell', [it, mode, { $rng: seed }]); for (const money of [0, 50, 500]) add('repair', 'repair', [it, money, { $rng: seed }]); } }
    for (const o of orders) add('refund_lost', 'refundLost', [o]);
    for (const jid of Object.keys(mod('jobs.js').JOBS)) { add('for_job', 'forJob', [all, jid]); add('total_bonus', 'totalBonus', [M.forJob(all, jid)]); }
    for (let k = 0; k < 15; k++) { const inv = all.filter((_, i) => (i + k) % 3 === 0).slice(0, 4 + (k % 6)); add('inventory_value', 'inventoryValue', [inv]); add('coverage', 'coverage', [inv]); add('tool_score', 'toolScore', [inv]); }
    add('inventory_value', 'inventoryValue', [[]]); add('tool_score', 'toolScore', [[]]); add('total_bonus', 'totalBonus', [[]]);
    add('make_item', 'makeItem', [{ id: 5 }]); add('make_item', 'makeItem', [{ id: 9, type: 'wiertarka', cond: 50, tier: 3 }]);
    return { source: 'prototypes/janusz/alledrogo.js', cases };
  },
  roboty() {
    const J = mod('jobs.js'), cases = [], add = adder(cases, J), jobIds = Object.keys(J.JOBS);
    for (const id of jobIds) { const n = J.JOBS[id].steps.length; for (let step = -1; step <= n; step++) for (let seed = 1; seed <= 8; seed++) add('roll_surprise', 'rollSurprise', [id, step, { $rng: seed * 5 + step }]); for (const s of (J.SURPRISES[id] || [])) add('get_surprise', 'getSurprise', [id, s.id]); add('get_surprise', 'getSurprise', [id, 'nie-ma']); }
    add('get_surprise', 'getSurprise', ['nie-ma-roboty', 'x']);
    for (const night of [false, true]) for (const st of [undefined, null, 0, 1.5, 2.5, 3.5, 5]) for (const w of [undefined, null, 0, 1, 3, 5, 9]) add('call_chance', 'callChance', [night, st === undefined ? null : st, w === undefined ? null : w]);
    for (let seed = 1; seed <= 80; seed++) for (const st of [undefined, 2, 3.3, 4.5]) for (const night of [false, true]) add('roll_call', 'rollCall', [{ $rng: seed }, st === undefined ? null : st, night]);
    return { source: 'prototypes/janusz/jobs.js', cases };
  },
  silnik() {
    const Silnik = mod('silnik.js'), Alle = mod('alledrogo.js'), Cz = mod('czas.js'), Um = mod('umowa.js'), K = mod('kontrakty.js'), J = mod('jobs.js'), Ek = mod('ekipa.js'), Ks = mod('ksiega.js'), Pr = mod('przetargi.js'), Ub = mod('ubrania.js'), Sp = mod('specjalizacje.js'), Sz = mod('szkolenia.js'); void Pr;
    const cases = [], W = i => Ek.newWorker(Ek.CANDIDATES[i]);
    const pv = E => { if (!E.pending) return null; const p = E.pending.prompt; return { kind: p.kind === undefined ? null : p.kind, title: p.title, text: p.text, choices: p.choices.map(c => String(c.id)) }; };
    function playJob(E, level, call, mode, helperIdx) {
      const cur = E.newJob(level === null || level === undefined ? -1 : level, call || undefined);
      cur.umowa = Um.evaluate(cur.terms, cur.client, E.rnd); cur.deadline = Math.round(cur.job.deadline * cur.umowa.deadlineFactor);
      if (helperIdx >= 0 && E.ST.crew.length > helperIdx) { cur.helper = E.ST.crew[helperIdx]; cur.helperOn = true; cur.helperPaid = 50; }
      let res = {}, guard = 0;
      while (guard++ < 30) { const step = cur.job.steps[cur.step], want = mode === 'cycle' ? ['dobrze', 'skrot', 'fusz'][cur.step % 3] : mode, opt = step.options.find(o => o.id === want) || step.options[0]; res = E.applyOption(cur, opt, 0.6); if (res.done) break; }
      const out = E.settleJob(cur);
      return { stars: out.r.stars, index: out.r.index, payout: out.r.payout, cost: out.r.cost, net: out.eco.net, minutes: out.minutes, saved: out.saved.minutes, notes: cur.notes, night: cur.night };
    }
    function drain(E) { const steps = [];
      for (let i = 0; i < 24; i++) {
        if (E.pending) { const c = pv(E); steps.push('answer:' + c.kind); E.answer(c.choices[0]); continue; }
        if (E.collectCrew()) steps.push('crew'); else if (!E.ST.pendingMonths.length && E.checkYear()) steps.push('year'); else if (E.checkContractFinal()) steps.push('final'); else if (E.checkMonthReport()) steps.push('month');
        else if (E.ST.done >= E.ST.nextPay) { const p = E.startPayday(); steps.push('payday:' + p.kind); if (p.kind === 'crew') E.confirmPay(p.pay); }
        else if (E.checkClaims()) steps.push('claims'); else if (E.checkDemands()) steps.push('demands'); else break;
      }
      return { steps };
    }
    function setPath(o, path, v) { const p = path.split('.'); let c = o; for (let i = 0; i < p.length - 1; i++) c = c[p[i]]; c[p[p.length - 1]] = v; }
    function run(seed, script) {
      Alle.setSeq(100000);
      const started = [], ev = []; let E = Silnik.create({ rnd: lcg(seed), storage: (() => { const m = {}; return { getItem: k => (k in m ? m[k] : null), setItem: (k, v) => { m[k] = String(v); } }; })(),
        view: { menu() { ev.push('menu'); }, top() { ev.push('top'); }, screen(n) { ev.push('screen:' + n); }, prompt(p) { ev.push('prompt:' + (p.kind === undefined ? '' : p.kind)); } } });
      const startJob = (i, call) => { started.push({ i, call: clone(call) }); }, snaps = [];
      script.forEach((c, idx) => {
        let ret = null; const ev0 = ev.length;
        switch (c.c) {
          case 'set': setPath(E.ST, c.k, clone(c.v)); break;
          case 'setMeta': setPath(E.META, c.k, clone(c.v)); break;
          case 'call': { const a = c.a || [];
            switch (c.f) { case 'sleepNow': E.sleepNow(); break; case 'dayOffNow': E.dayOffNow(); break; case 'vacationNow': E.vacationNow(); break; case 'ensureBoard': E.ensureBoard(); break; case 'checkYear': ret = E.checkYear(); break; case 'collectCrew': ret = E.collectCrew(); break;
              case 'checkContractFinal': ret = E.checkContractFinal(); break; case 'checkClaims': ret = E.checkClaims(); break; case 'checkDemands': ret = E.checkDemands(); break; case 'checkMonthReport': ret = E.checkMonthReport(); break; case 'askCancel': E.askCancel(); break; case 'askNewGamePlus': E.askNewGamePlus(); break; case 'saveNow': E.save(); break;
              case 'advanceClock': E.advanceClock(a[0]); break; case 'askContract': E.askContract(a[0]); break; case 'askTender': E.askTender(a[0]); break; case 'pickWorkerFor': E.pickWorkerFor(a[0]); break; case 'switchContract': E.switchContract(a[0]); break; case 'buyPerk': ret = E.buyPerk(a[0]); break;
              case 'wardrobeCmd': ret = E.wardrobeCmd(a[0], a[1]); break; case 'monthReport': E.monthReport(a[0]); break; case 'weekly': ret = E.weekly(); break; case 'cash': ret = E.cash(a[0], a[1]); break; default: throw new Error('komenda ' + c.f); } break; }
          case 'wait': { const n0 = started.length; E.waitHour(startJob); ret = { prompt: pv(E), started: started.length - n0 }; break; }
          case 'waitUntilCall': { let rounds = 0; while (!E.pending && rounds < c.max) { rounds++; E.waitHour(startJob); } ret = { rounds };
            if (E.pending) { const ids = pv(E).choices; ret.prompt = pv(E); const n1 = started.length; E.answer(ids[Math.min(c.answer, ids.length - 1)]); ret.started = started.length - n1; if (started.length > n1) ret.job = playJob(E, null, started[started.length - 1].call, c.mode || 'dobrze', -1); } break; }
          case 'answer': { ret = { prompt: pv(E) }; if (E.pending) { const ids = pv(E).choices; ret.answered = E.answer(ids[c.i]); } break; }
          case 'answerId': ret = E.answer(c.id); break;
          case 'job': ret = playJob(E, c.level === undefined ? null : c.level, null, c.mode || 'dobrze', c.helper === undefined ? -1 : c.helper); break;
          case 'contractStages': { const logs = []; while (E.ST.contracts.active && E.ST.contracts.active.stage < K.CONTRACTS[E.ST.contracts.active.id].stages.length) { const lv = K.stageLevel(E.KT(), E.ST.clock); E.ST.clock = lv.startAt; logs.push(playJob(E, null, lv, c.mode || 'dobrze', c.helper === undefined ? -1 : c.helper)); } ret = logs; break; }
          case 'crewDispatch': { E.ensureBoard(); const o = E.ST.board.offers.find(x => E.crewFree(x).length); ret = { offer: o ? o.id : null }; if (o) { E.pickWorkerFor(o.id); const cv = pv(E); ret.prompt = cv; if (cv) E.answer(cv.choices[c.i || 0]); } break; }
          case 'crewFinish': { let last = E.ST.clock; E.ST.crewJobs.forEach(j => { last = Math.max(last, j.endAt); }); E.advanceClock(last + 1); ret = { collected: E.collectCrew(), prompt: pv(E) }; if (E.pending) E.answer('ok'); break; }
          case 'drain': ret = drain(E); break;
          case 'payday': { const p = E.startPayday(); ret = { plan: p }; if (p.kind === 'crew') ret.pay = E.confirmPay(p.pay); break; }
          default: throw new Error('komenda ' + c.c);
        }
        const snap = { i: idx, ret: clone(ret === undefined ? null : ret), prompt: pv(E), events: ev.slice(ev0), modal: E.ui.modalOpen };
        if (c.snap) { snap.state = clone(E.ST); snap.meta = clone(E.META); } snaps.push(snap);
      });
      return { snaps: clone(snaps), state: clone(E.ST), meta: clone(E.META), started: started.length };
    }
    const add = (seed, script) => cases.push({ fn: 'run', args: [seed, script], out: run(seed, clone(script)) });
    const setMeta = (k, v) => ({ c: 'setMeta', k, v }), S = k => ({ c: 'set', k, v: null }), set = (k, v) => ({ c: 'set', k, v }), snap = o => Object.assign({ snap: true }, o), job = (level, mode, extra) => snap(Object.assign({ c: 'job', level, mode }, extra || {})), call = (f, a) => snap({ c: 'call', f, a }), answer = i => snap({ c: 'answer', i }); void S;
    for (const seed of [3, 11]) {
      add(seed, [set('money', 2000), set('ledgerMoney', 2000), job(0, 'dobrze'), job(1, 'skrot'), job(2, 'fusz'), call('sleepNow'), call('dayOffNow'), set('money', 5000), set('ledgerMoney', 5000), call('vacationNow'),
        snap({ c: 'call', f: 'wardrobeCmd', a: ['buy', 'robocze'] }), job(3, 'cycle'), job(4, 'dobrze'), call('saveNow'), snap({ c: 'drain' })]);
      add(seed + 100, [set('money', 800), set('ledgerMoney', 800), snap({ c: 'waitUntilCall', max: 40, answer: 0, mode: 'dobrze' }), snap({ c: 'waitUntilCall', max: 40, answer: 0, mode: 'skrot' }), set('os.rival.power', 90), set('hq.tier', 0), snap({ c: 'waitUntilCall', max: 60, answer: 1, mode: 'cycle' }),
        snap({ c: 'waitUntilCall', max: 60, answer: 2 }), set('burnout', 95), snap({ c: 'waitUntilCall', max: 60, answer: 0 }), snap({ c: 'drain' })]);
      add(seed + 200, [set('done', 12), set('money', 9000), set('ledgerMoney', 9000), set('hq.tier', 2), call('askContract', ['lazienka']), answer(0), snap({ c: 'contractStages', mode: 'cycle' }), call('advanceClock', [20000]), call('checkContractFinal'), answer(0), call('askContract', ['kuchnia']), answer(0), call('askCancel'), answer(0), snap({ c: 'drain' })]);
      const ratings = Array(20).fill(5), certsAll = Object.fromEntries(Object.keys(Sz.CERTS).map(k => [k, true])), xpHigh = Object.fromEntries(Object.keys(Sp.AREAS).map(k => [k, 500]));
      add(seed + 300, [set('done', 40), set('money', 40000), set('ledgerMoney', 40000), set('hq.tier', 4), set('ratings', ratings), set('certs', certsAll), set('xp', xpHigh), call('askTender', ['blok']), answer(1), snap({ c: 'contractStages', mode: 'dobrze' }), call('advanceClock', [30000]), call('checkContractFinal'), answer(0),
        call('askTender', ['przychodnia']), answer(0), call('askTender', ['szkola']), answer(2), snap({ c: 'drain' })]);
      add(seed + 400, [set('money', 4000), set('ledgerMoney', 4000), set('done', 10), set('hq.tier', 2), set('crew', [W(0), W(1), W(2)]), snap({ c: 'crewDispatch', i: 0 }), snap({ c: 'crewFinish' }), snap({ c: 'crewDispatch', i: 1 }), snap({ c: 'crewDispatch', i: 0 }), snap({ c: 'crewFinish' }), job(0, 'dobrze', { helper: 0 }), job(1, 'cycle', { helper: 1 }), snap({ c: 'drain' })]);
      let led = Ks.fresh(); for (const k of ['2027-05', '2027-09', '2027-12']) { led = Ks.book(led, k, 'zlecenia', 9000); led = Ks.book(led, k, 'materialy', -2500); for (let i = 0; i < 60; i++) led = Ks.noteJob(led, k, 120, 1); }
      add(seed + 500, [set('money', 8000), set('ledgerMoney', 8000), set('ledger', led), set('ratings', [5, 5, 4, 5, 4, 5, 5, 4]), set('hist', [{ index: 15 }]), set('pendingYears', ['2027']), call('checkYear'), answer(1), snap({ c: 'call', f: 'buyPerk', a: ['kapital'] }), setMeta('points', 100), snap({ c: 'call', f: 'buyPerk', a: ['kapital'] }), snap({ c: 'call', f: 'buyPerk', a: ['renoma'] }), snap({ c: 'call', f: 'buyPerk', a: ['xxx'] }),
        call('askNewGamePlus'), answer(0), job(0, 'dobrze')].map(x => (x.c === 'setMeta' ? snap(x) : x)));
      add(seed + 600, [set('money', 3000), set('ledgerMoney', 3000), set('done', 6), set('nextPay', 3), set('crew', [W(0), W(3)]), set('oc.active', true), set('oc.history', 3), set('fin', { loans: [{ id: 1, lender: 'gienek', principal: 900, rate: 0.18, missed: 2 }, { id: 2, lender: 'kuzyn', principal: 400, rate: 0.05, missed: 0 }], tax: { risk: 60, unreported: 800, due: 120, accountant: false }, nextId: 3 }),
        set('claims', [{ client: 'Karyna', due: 5, kind: 'reklamacja', defect: 'cieknie pod zlewem', amount: 400 }, { client: 'Mirek', due: 6, kind: 'wypadek', defect: 'upadek z drabiny', amount: 1500 }]), snap({ c: 'payday' }), snap({ c: 'call', f: 'checkClaims' }), answer(0), snap({ c: 'call', f: 'checkClaims' }), answer(1),
        set('crew.0.mood', 10), set('crew.0.owed', 200), snap({ c: 'call', f: 'checkDemands' }), answer(0), call('advanceClock', [50000]), snap({ c: 'drain' })]);
      add(seed + 700, [set('money', 6000), set('ledgerMoney', 6000), snap({ c: 'call', f: 'wardrobeCmd', a: ['buy', 'dres'] }), snap({ c: 'call', f: 'wardrobeCmd', a: ['buy', 'garnitur'] }), job(0, 'dobrze'), job(5, 'dobrze'), snap({ c: 'call', f: 'wardrobeCmd', a: ['wash', 2] }), snap({ c: 'call', f: 'wardrobeCmd', a: ['wear', 1] }), snap({ c: 'call', f: 'wardrobeCmd', a: ['lump', 21] }), snap({ c: 'call', f: 'wardrobeCmd', a: ['sell', 2] }),
        set('crew', [W(1)]), snap({ c: 'call', f: 'wardrobeCmd', a: ['uni', 'zbyszek:kombinezon'] }), snap({ c: 'call', f: 'wardrobeCmd', a: ['uni', 'zbyszek:xxx'] }), job(2, 'cycle', { helper: 0 }), job(3, 'fusz', { helper: 0 })]);
      const kit = () => Alle.makeItem({ type: 'wiertarka', tier: 2, brand: 'Hammer-Max', cond: 60, life: 6 }), items = [Alle.makeItem({ id: 7001, type: 'zestaw', tier: 2 }), Alle.makeItem({ id: 7002, type: 'klucze', tier: 3, cond: 90, life: 30 }), Alle.makeItem({ id: 7003, type: 'probnik', tier: 1, cond: 30, life: 2, hidden: true }), Alle.makeItem({ id: 7004, type: 'szpachle', tier: 2, cond: 50, life: 9, fake: true })]; void kit;
      add(seed + 800, [set('money', 7000), set('ledgerMoney', 7000), set('inv', items), set('crew', [W(2), W(0)]), set('done', 8), job(3, 'cycle', { helper: 0 }), job(4, 'dobrze', { helper: 1 }), job(8, 'fusz'), job(9, 'cycle', { helper: 0 }), job(12, 'dobrze'), snap({ c: 'drain' })]);
    }
    const longScript = []; for (let i = 0; i < 16; i++) { longScript.push(job(i % 20, ['dobrze', 'skrot', 'fusz', 'cycle'][i % 4], i % 3 === 0 ? { helper: 0 } : {})); longScript.push(snap({ c: 'drain' })); if (i % 5 === 4) longScript.push(call('sleepNow')); }
    for (const seed of [5, 17, 29]) add(seed, [set('money', 30000), set('ledgerMoney', 30000), set('crew', [W(1), W(2)]), set('unlocked', 40), set('hq.tier', 1)].concat(longScript));
    return { source: 'prototypes/janusz/silnik.js', cases, gd: 'res://engine/scenariusz.gd' };
  },
  scenes() {
    const Sc = mod('scenes.js'), J = mod('jobs.js').JOBS, ids = Object.keys(J), cases = [], rows = grid => grid.map(r => r.join('')), md5 = im => crypto.createHash('md5').update(Buffer.from(im.data.buffer, im.data.byteOffset, im.data.length)).digest('hex');
    const r = lcg(2024), rnd = n => Math.floor(r() * n), tokensFor = id => { const t = r() < 0.7 ? ['broken'] : []; for (const st of J[id].steps) if (r() < 0.85) t.push(st.options[rnd(st.options.length)].fx); return t.filter(Boolean); };
    const tools = Object.keys(Sc.TOOLS), looks = Object.keys(Sc.LOOK), moods = ['happy', 'worry', 'angry', 'meh'];
    for (const id of ids) {
      for (let k = 0; k < 8; k++) { const tk = tokensFor(id), f = rnd(8); cases.push({ fn: 'golden_job', args: [id, tk, f, {}], out: rows(Sc.job(id, tk, f, {})) }); }
      for (let k = 0; k < 2; k++) { const tk = tokensFor(id), f = rnd(8), light = k ? [rnd(100) + 10, rnd(60) + 10, 14 + rnd(10), 36 + rnd(14)] : null; cases.push({ fn: 'golden_night', args: [id, tk, f, light], out: md5(Sc.nightRGBA(Sc.job(id, tk, f), light)) }); }
      for (let k = 0; k < 3; k++) { const tk = tokensFor(id), f = rnd(8), o = { at: Sc.TARGETS[id] ? (Sc.TARGETS[id][rnd(Sc.TARGETS[id].length)] || [64, 36]) : [64, 36], frame: f, working: !!rnd(2), outfit: looks[rnd(looks.length)], client: ['karyna', 'mirek', 'x' + k][rnd(3)], mood: moods[rnd(4)], helper: !!rnd(2) }; cases.push({ fn: 'golden_people', args: [id, tk, f, o], out: rows(Sc.people(Sc.job(id, tk, f), o)) }); }
      const tk = tokensFor(id), f = rnd(8), kind = tools[rnd(tools.length)], t = [0.1, 0.4, 0.62, 0.9][rnd(4)], at = [20 + rnd(90), 10 + rnd(50)]; cases.push({ fn: 'golden_action', args: [id, tk, f, kind, t, at], out: rows(Sc.action(Sc.job(id, tk, f), kind, t, at)) });
    }
    for (const kind of tools) for (const t of [0, 0.3, 0.8, 1]) { const at = [40 + rnd(40), 30 + rnd(20)]; cases.push({ fn: 'golden_action', args: ['kran', [], 0, kind, t, at], out: rows(Sc.action(Sc.job('kran', [], 0), kind, t, at)) }); }
    const ups = ['alarm', 'dach', 'drzwi', 'kamery', 'ochrona', 'ogrz', 'okna', 'szyld'];
    for (let k = 0; k < 24; k++) { const up = {}; for (const u of ups) if (r() < 0.5) up[u] = 1 + rnd(3); const o = { tier: k % 4, up, assets: { bus: rnd(4) }, season: ['wiosna', 'lato', 'jesień', 'zima'][k % 4], night: k % 3 === 0 }, f = rnd(8);
      cases.push({ fn: 'golden_hq', args: [o, f], out: rows(Sc.hq(o, f)) }); if (k % 6 === 0) cases.push({ fn: 'golden_hq_night', args: [o, f], out: md5(Sc.nightRGBA(Sc.hq(o, f))) }); }
    return { source: 'prototypes/janusz/scenes.js', cases, gd: 'res://render/scenes.gd' };
  },
  rng() {
    const cases = [];
    for (const seed of [0, 1, 2, 7, 42, 12345, 2147483648, 4294967295]) { const r = lcg(seed), out = []; for (let i = 0; i < 25; i++) out.push(r()); cases.push({ fn: 'sequence', args: [seed, 25], out }); }
    return { source: null, cases };
  },
};

function build(name) {
  const m = MODULES[name](), file = m.source ? path.join(ROOT, m.source) : __filename;
  return { module: name, source: m.source, version: ver(file), cases: m.cases, gd: m.gd };
}
if (require.main === module) {
  const names = process.argv.slice(2).length ? process.argv.slice(2) : Object.keys(MODULES);
  fs.mkdirSync(OUT, { recursive: true });
  for (const n of names) { if (!MODULES[n]) throw new Error('Nieznany moduł: ' + n); const g = build(n); fs.writeFileSync(path.join(OUT, n + '.json'), JSON.stringify(g)); console.log(n + ': ' + g.cases.length + ' przypadków (wersja ' + g.version + ')'); }
}
module.exports = { build, MODULES, lcg };
