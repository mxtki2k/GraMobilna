#!/usr/bin/env node
/* Buduje janusz_godot/render/scenes.gd z prototypes/janusz/scenes.js (transpiler tools/js2gd.js + ręczna stopka)
   i eksportuje dane scen ogólnych do janusz_godot/data/roboty_meta.json. Uruchamiane przez tests/run.sh. */
const fs = require('fs'), path = require('path'), { transpile } = require('./js2gd.js');
const ROOT = path.join(__dirname, '..');
const src = fs.readFileSync(path.join(ROOT, 'prototypes', 'janusz', 'scenes.js'), 'utf8'), footer = fs.readFileSync(path.join(__dirname, 'render', 'scenes_footer.gd'), 'utf8');
const gd = transpile(src, { name: 'prototypes/janusz/scenes.js', skip: ['px', 'has', 'draw', 'nightRGBA', 'job'], varOverrides: { GEN: 'JS.load_gen()' }, footer, selfPath: 'res://render/scenes.gd' });
fs.mkdirSync(path.join(ROOT, 'janusz_godot', 'render'), { recursive: true });
fs.writeFileSync(path.join(ROOT, 'janusz_godot', 'render', 'scenes.gd'), gd);
const G = require(path.join(ROOT, 'prototypes', 'janusz', 'roboty_gen.js'));
fs.writeFileSync(path.join(ROOT, 'janusz_godot', 'data', 'roboty_meta.json'), JSON.stringify(G.META));
console.log('render/scenes.gd: ' + gd.split('\n').length + ' linii; data/roboty_meta.json: ' + Object.keys(G.META).length + ' robót');
