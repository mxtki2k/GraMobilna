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
