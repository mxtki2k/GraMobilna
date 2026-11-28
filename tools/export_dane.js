#!/usr/bin/env node
/* Zrzuca dane z JS do janusz_godot/data/*.json (jedno źródło prawdy: prototyp). Uruchamiane przez tests/run.sh przed parytetem. */
const fs = require('fs'), path = require('path');
const ROOT = path.join(__dirname, '..'), SRC = path.join(ROOT, 'prototypes', 'janusz'), OUT = path.join(ROOT, 'janusz_godot', 'data');
fs.mkdirSync(OUT, { recursive: true });
const K = require(path.join(SRC, 'kalendarz.js'));
fs.writeFileSync(path.join(OUT, 'popyt.json'), JSON.stringify(K.DEMAND));
console.log('data/popyt.json: ' + Object.keys(K.DEMAND).length + ' robót');
const Sz = require(path.join(SRC, 'szkolenia.js')), Sp = require(path.join(SRC, 'specjalizacje.js'));
fs.writeFileSync(path.join(OUT, 'kursy.json'), JSON.stringify(Sz.CERTS)); console.log('data/kursy.json: ' + Object.keys(Sz.CERTS).length + ' kursów');
fs.writeFileSync(path.join(OUT, 'obszary.json'), JSON.stringify(Sp.AREAS)); console.log('data/obszary.json: ' + Object.keys(Sp.AREAS).length + ' obszarów');
const Jb = require(path.join(SRC, 'jobs.js'));
fs.writeFileSync(path.join(OUT, 'roboty.json'), JSON.stringify(Jb.JOBS)); console.log('data/roboty.json: ' + Object.keys(Jb.JOBS).length + ' robót');
fs.writeFileSync(path.join(OUT, 'klienci.json'), JSON.stringify(Jb.CLIENTS)); console.log('data/klienci.json: ' + Object.keys(Jb.CLIENTS).length + ' klientów');
const Ek = require(path.join(SRC, 'ekipa.js')), Si = require(path.join(SRC, 'siedziba.js')), Os = require(path.join(SRC, 'osiedle.js')), Fa = require(path.join(SRC, 'fabula.js')), Ub = require(path.join(SRC, 'ubrania.js'));
fs.writeFileSync(path.join(OUT, 'kandydaci.json'), JSON.stringify(Object.fromEntries(Ek.CANDIDATES.map(c => [c.id, c]))));
fs.writeFileSync(path.join(OUT, 'siedziba.json'), JSON.stringify({ TIERS: Si.TIERS, UPGRADES: Si.UPGRADES, ASSETS: Si.ASSETS }));
fs.writeFileSync(path.join(OUT, 'osiedle.json'), JSON.stringify({ CONTACTS: Os.CONTACTS, GOSSIP: Os.GOSSIP }));
fs.writeFileSync(path.join(OUT, 'fabula.json'), JSON.stringify(Fa.BEATS));   // funkcje (when, requires) JSON pomija: warunki są w fabula.gd
fs.writeFileSync(path.join(OUT, 'ubrania.json'), JSON.stringify({ OUTFITS: Ub.OUTFITS, UNIFORMS: Ub.UNIFORMS, TASTE: Ub.TASTE, MESSY: Ub.MESSY }));
console.log('data: kandydaci, siedziba, osiedle, fabula (' + Fa.BEATS.length + ' scen), ubrania');
const Al = require(path.join(SRC, 'alledrogo.js')), Pr = require(path.join(SRC, 'przetargi.js')), Kt = require(path.join(SRC, 'kontrakty.js'));
fs.writeFileSync(path.join(OUT, 'alledrogo.json'), JSON.stringify({ TYPES: Al.TYPES, ALL_JOBS: Al.ALL_JOBS, CLASSES: Al.CLASSES, SELLERS: Al.SELLERS, DESC: Al.DESC }));
fs.writeFileSync(path.join(OUT, 'przetargi.json'), JSON.stringify(Pr.TENDERS));
fs.writeFileSync(path.join(OUT, 'kontrakty.json'), JSON.stringify(Kt.CONTRACTS));   // po wczytaniu przetargów: zawiera też p_*
fs.writeFileSync(path.join(OUT, 'niespodzianki.json'), JSON.stringify(Jb.SURPRISES));
fs.writeFileSync(path.join(OUT, 'poziomy.json'), JSON.stringify(Jb.LEVELS));
console.log('data: alledrogo, przetargi (' + Object.keys(Pr.TENDERS).length + '), kontrakty (' + Object.keys(Kt.CONTRACTS).length + '), niespodzianki, poziomy (' + Jb.LEVELS.length + ')');
