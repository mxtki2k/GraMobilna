#!/usr/bin/env node
/* Transpiler podzbioru JavaScriptu (kod rysujący sceny pixel art) do GDScripta, oparty na drzewie z acorn.
   Użycie: node tools/js2gd.js <plik.js> <wyjście.gd> [--skip nazwa,nazwa] [--runtime res://render/jsrt.gd] [--pix res://render/pix.gd]
   Zakres: moduł UMD z fabryką, funkcje, pętle for/for-of, if/else, tablice, obiekty, wyrażenia warunkowe i logiczne,
   lambdy, destrukturyzacja tablic w for-of i deklaracjach. Dynamiczne typy JS zastępuje biblioteka render/jsrt.gd (JS.*).
   Wszystko, czego narzędzie nie rozumie, kończy się błędem z numerem linii (zamiast cichej pomyłki). */
const fs = require('fs'), path = require('path'), acorn = require('acorn');

const GD_RESERVED = new Set(['var', 'func', 'class', 'match', 'in', 'is', 'as', 'self', 'signal', 'const', 'enum', 'static', 'pass', 'await', 'trait', 'extends', 'super', 'breakpoint', 'preload', 'assert', 'and', 'or', 'not', 'if', 'elif', 'else', 'for', 'while', 'return', 'break', 'continue', 'true', 'false', 'null', 'void', 'int', 'float', 'bool', 'String', 'Array', 'Dictionary', 'range', 'min', 'max', 'abs', 'floor', 'ceil', 'round', 'sin', 'cos', 'len', 'str', 'print', 'name', 'type', 'seed', 'pow', 'sqrt', 'log', 'exp', 'lerp', 'clamp', 'sign', 'randi', 'randf', 'load', 'owner', 'get', 'set', 'to', 'size']);
const MATH1 = { floor: 'JS.floor', round: 'JS.round', abs: 'abs', sin: 'sin', cos: 'cos', sqrt: 'sqrt', ceil: 'JS.ceil', hypot: 'JS.hypot', min: 'min', max: 'max', atan2: 'atan2', trunc: 'JS.trunc' };
const METHODS = new Set(['map', 'some', 'every', 'filter', 'split', 'slice', 'join', 'replace', 'indexOf', 'includes', 'concat', 'charCodeAt', 'has', 'add', 'fill', 'reduce', 'push', 'toUpperCase', 'toLowerCase', 'startsWith', 'trim']);

function transpile(src, o) {
  o = o || {};
  const skip = new Set(o.skip || []);
  const ast = acorn.parse(src, { ecmaVersion: 2022, locations: true });
  const lineOf = n => (n.loc ? n.loc.start.line : '?');
  const fail = (n, msg) => { throw new Error('js2gd: ' + msg + ' (linia ' + lineOf(n) + ', typ ' + n.type + ')'); };
  // fabryka: drugi argument wywołania IIFE
  const iife = ast.body[0].expression; let factory = null;
  for (const a of iife.arguments) if (a.type === 'FunctionExpression') factory = a;
  if (!factory) fail(iife, 'brak fabryki UMD');
  const topFuncs = new Set(), topVars = new Set(); const decls = [];
  for (const st of factory.body.body) {
    if (st.type === 'FunctionDeclaration') topFuncs.add(st.id.name);
    else if (st.type === 'VariableDeclaration') for (const d of st.declarations) { if (d.init && (d.init.type === 'ArrowFunctionExpression' || d.init.type === 'FunctionExpression')) topFuncs.add(d.id.name); else if (d.id.type === 'Identifier') topVars.add(d.id.name); }
  }
  for (const k of (o.extraFuncs || [])) topFuncs.add(k);
  for (const k of skip) topFuncs.add(k);
  const out = []; let uid = 0;

  // ---- zakresy zmiennych ----
  function Scope(parent, fnCtx) { this.parent = parent; this.map = new Map(); this.fn = fnCtx || (parent && parent.fn); }
  Scope.prototype.lookup = function (n) { for (let s = this; s; s = s.parent) if (s.map.has(n)) return s.map.get(n); return null; };
  Scope.prototype.declare = function (n) {
    let g = n === '_' ? 'unused' : n; if (GD_RESERVED.has(g) || topFuncs.has(g) || topVars.has(g)) g = g + '_';
    let k = g, i = 2; while (this.fn.used.has(k)) k = g + '_' + (i++);
    this.fn.used.add(k); this.map.set(n, k); return k;
  };
  const ind = n => '\t'.repeat(n);

  // ---- wyrażenia ----
  function isBoolExpr(n) {
    if (n.type === 'BinaryExpression') return ['==', '===', '!=', '!==', '<', '>', '<=', '>=', 'in', 'instanceof'].includes(n.operator);
    if (n.type === 'UnaryExpression') return n.operator === '!';
    if (n.type === 'LogicalExpression') return isBoolExpr(n.left) && isBoolExpr(n.right);
    if (n.type === 'Literal') return typeof n.value === 'boolean';
    return false;
  }
  function test(n, sc, ctx) {
    if (isBoolExpr(n)) return boolOf(n, sc, ctx);
    if (n.type === 'LogicalExpression') return '(' + test(n.left, sc, ctx) + (n.operator === '&&' ? ' and ' : ' or ') + test(n.right, sc, ctx) + ')';
    if (n.type === 'UnaryExpression' && n.operator === '!') return '(not ' + test(n.argument, sc, ctx) + ')';
    return 'JS.t(' + expr(n, sc, ctx) + ')';
  }
  function boolOf(n, sc, ctx) {
    if (n.type === 'LogicalExpression') return '(' + test(n.left, sc, ctx) + (n.operator === '&&' ? ' and ' : ' or ') + test(n.right, sc, ctx) + ')';
    if (n.type === 'UnaryExpression') return '(not ' + test(n.argument, sc, ctx) + ')';
    return expr(n, sc, ctx);
  }
  function strLit(s) { return JSON.stringify(s); }
  function params(list, sc, ctx, pre) {
    return list.map(p => {
      if (p.type === 'Identifier') return sc.declare(p.name) + ' = null';
      if (p.type === 'ArrayPattern' && pre) { const tmp = sc.declare('_p' + (++uid)); p.elements.forEach((el, i) => { if (el) pre.push('var ' + sc.declare(el.name) + ' = JS.at(' + tmp + ', ' + i + ')'); }); return tmp + ' = null'; }
      fail(p, 'wzorzec parametru');
    }).join(', ');
  }
  // lambda: zwraca nazwę zmiennej lokalnej (hoisting) albo jednolinijkowy literał
  function lambda(n, sc, ctx) {
    const inner = new Scope(sc, sc.fn), dpre = [];
    const ps = params(n.params, inner, ctx, dpre);
    if (n.body.type !== 'BlockStatement' && !dpre.length) return '(func(' + ps + '): return ' + expr(n.body, inner, ctx) + ')';
    const name = '_fn' + (++uid), lines = [], innerCtx = { pre: [], loop: null };
    lines.push('var ' + name + ' = func(' + ps + '):');
    for (const d of dpre) lines.push(ind(1) + d);
    let body;
    if (n.body.type === 'BlockStatement') body = block(n.body.body, inner, 1, innerCtx);
    else { const e = expr(n.body, inner, innerCtx); body = [...innerCtx.pre.splice(0).map(p => ind(1) + p), ind(1) + 'return ' + e]; }
    lines.push(...(body.length || dpre.length ? body : [ind(1) + 'pass']));
    ctx.pre.push(...lines);
    return name;
  }
  function call(n, sc, ctx) {
    const c = n.callee, args = n.arguments;
    if (args.some(a => a.type === 'SpreadElement')) {
      if (c.type !== 'Identifier') fail(n, 'spread w wywołaniu metody');
      const parts = []; let cur = [];
      for (const a of args) { if (a.type === 'SpreadElement') { if (cur.length) parts.push('[' + cur.join(', ') + ']'); cur = []; parts.push(expr(a.argument, sc, ctx)); } else cur.push(expr(a, sc, ctx)); }
      if (cur.length) parts.push('[' + cur.join(', ') + ']');
      const arr = parts.join(' + '), loc = sc.lookup(c.name);
      if (loc) return loc + '.callv(' + arr + ')';
      if (topFuncs.has(c.name)) return c.name + '.callv(' + arr + ')';
      fail(n, 'spread: nieznana funkcja ' + c.name);
    }
    const A = args.map(a => expr(a, sc, ctx));
    if (c.type === 'Identifier') {
      const loc = sc.lookup(c.name);
      if (!loc && topFuncs.has(c.name)) return c.name + '(' + A.join(', ') + ')';
      if (loc) return loc + '.call(' + A.join(', ') + ')';
      if (c.name === 'String') return 'str(' + A.join(', ') + ')';
      if (c.name === 'clamp') return 'clamp(' + A.join(', ') + ')';
      fail(n, 'nieznana funkcja ' + c.name);
    }
    if (c.type === 'MemberExpression') {
      const obj = c.object, prop = c.computed ? null : c.property.name;
      if (obj.type === 'Identifier' && obj.name === 'Math') {
        if (prop === 'min' || prop === 'max') { if (A.length < 2) fail(n, 'Math.min/max z jednym argumentem'); return prop + '(' + A.join(', ') + ')'; }
        if (!MATH1[prop]) fail(n, 'Math.' + prop);
        return MATH1[prop] + '(' + A.join(', ') + ')';
      }
      if (obj.type === 'Identifier' && obj.name === 'Pix') return 'Pix.' + prop + '(' + A.join(', ') + ')';
      if (obj.type === 'Identifier' && obj.name === 'Object') return 'JS.obj_' + prop + '(' + A.join(', ') + ')';
      if (obj.type === 'Identifier' && obj.name === 'Array') return 'JS.arr_' + prop + '(' + A.join(', ') + ')';
      if (prop === 'forEach') return 'JS.m_forEach(' + expr(obj, sc, ctx) + ', ' + A.join(', ') + ')';
      if (prop === 'replace' && args[0].type === 'Literal' && args[0].regex) return 'JS.m_replace_all(' + [expr(obj, sc, ctx)].concat(A).join(', ') + ')';
      if (prop && METHODS.has(prop)) return 'JS.m_' + prop + '(' + [expr(obj, sc, ctx)].concat(A).join(', ') + ')';
      if (c.computed || !prop) { fail(n, 'wywołanie metody przez obliczoną własność'); }
      // wywołanie funkcji z obiektu: JOB_SCENES[id](...)
      fail(n, 'nieznana metoda ' + prop);
    }
    // wywołanie wyniku wyrażenia: JOB_SCENES[id](T, f, o)
    return expr(c, sc, ctx) + '.call(' + A.join(', ') + ')';
  }
  function member(n, sc, ctx) {
    const obj = n.object;
    if (obj.type === 'Identifier' && obj.name === 'Pix' && !n.computed) return 'Pix.' + n.property.name;
    if (obj.type === 'Identifier' && obj.name === 'Math' && !n.computed) { if (n.property.name === 'PI') return 'PI'; fail(n, 'Math.' + n.property.name); }
    if (n.computed) return 'JS.at(' + expr(obj, sc, ctx) + ', ' + expr(n.property, sc, ctx) + ')';
    if (n.property.name === 'length') return 'JS.len(' + expr(obj, sc, ctx) + ')';
    return 'JS.prop(' + expr(obj, sc, ctx) + ', ' + strLit(n.property.name) + ')';
  }
  function expr(n, sc, ctx) {
    switch (n.type) {
      case 'Literal': if (n.regex) return strLit(n.regex.pattern); if (n.value === null) return 'null'; if (typeof n.value === 'string') return strLit(n.value); if (typeof n.value === 'boolean') return n.value ? 'true' : 'false'; if (typeof n.value === 'number') return Number.isInteger(n.value) && !/[.eE]/.test(n.raw) ? String(n.value) : (/^\d*\.\d+$|^\d+\.\d*$|[eE]/.test(n.raw) ? (n.raw.startsWith('.') ? '0' + n.raw : n.raw) : String(n.value)); fail(n, 'literał');
      case 'Identifier': {
        if (n.name === 'undefined') return 'null'; if (n.name === 'Infinity') return 'INF'; if (n.name === 'NaN') return 'NAN';
        const l = sc.lookup(n.name); if (l) return l;
        if (topFuncs.has(n.name)) return n.name;
        if (topVars.has(n.name)) return n.name === 'W' || n.name === 'H' ? n.name : n.name;
        if (n.name === 'Pix') return 'Pix';
        fail(n, 'nieznany identyfikator ' + n.name);
      }
      case 'ArrayExpression': {
        if (n.elements.some(e => e && e.type === 'SpreadElement')) { // [...a, b]
          return 'JS.arr_concat_all([' + n.elements.map(e => (e.type === 'SpreadElement' ? expr(e.argument, sc, ctx) : '[' + expr(e, sc, ctx) + ']')).join(', ') + '])';
        }
        return '[' + n.elements.map(e => (e ? expr(e, sc, ctx) : 'null')).join(', ') + ']';
      }
      case 'ObjectExpression': return '{' + n.properties.map(p => {
        if (p.type !== 'Property') fail(p, 'spread w obiekcie');
        const k = p.computed ? expr(p.key, sc, ctx) : (p.key.type === 'Identifier' ? strLit(p.key.name) : strLit(String(p.key.value)));
        return k + ': ' + expr(p.value, sc, ctx);
      }).join(', ') + '}';
      case 'UnaryExpression':
        if (n.operator === '!') return test(n, sc, ctx);
        if (n.operator === '-') return '(-' + expr(n.argument, sc, ctx) + ')';
        if (n.operator === '+') return 'float(' + expr(n.argument, sc, ctx) + ')';
        if (n.operator === '~') return '(~int(' + expr(n.argument, sc, ctx) + '))';
        fail(n, 'operator ' + n.operator);
      case 'BinaryExpression': {
        const a = expr(n.left, sc, ctx), b = expr(n.right, sc, ctx), op = n.operator;
        if (op === '/') return 'JS.div(' + a + ', ' + b + ')';
        if (op === '%') return 'JS.mod(' + a + ', ' + b + ')';
        if (op === '===' || op === '==') return '(' + a + ' == ' + b + ')';
        if (op === '!==' || op === '!=') return '(' + a + ' != ' + b + ')';
        if (op === '+') { const strish = x => x.type === 'Literal' && typeof x.value === 'string'; if (strish(n.left) || strish(n.right)) return '(str(' + a + ') + str(' + b + '))'; return '(' + a + ' + ' + b + ')'; }
        if (['<', '>', '<=', '>='].includes(op)) { const w = (x, c) => (x.type === 'MemberExpression' || x.type === 'LogicalExpression' ? 'JS.num(' + c + ')' : c); return '(' + w(n.left, a) + ' ' + op + ' ' + w(n.right, b) + ')'; }
        if (['-', '*'].includes(op)) return '(' + a + ' ' + op + ' ' + b + ')';
        if (op === '&' || op === '|' || op === '^' || op === '<<' || op === '>>') return '(int(' + a + ') ' + op + ' int(' + b + '))';
        if (op === '>>>') return '((int(' + a + ') & 0xFFFFFFFF) >> int(' + b + '))';
        fail(n, 'operator ' + op);
      }
      case 'LogicalExpression': { // wartość (nie warunek): a || b, a && b
        const a = expr(n.left, sc, ctx), b = expr(n.right, sc, ctx);
        return n.operator === '||' ? '(' + a + ' if JS.t(' + a + ') else ' + b + ')' : '(' + b + ' if JS.t(' + a + ') else ' + a + ')';
      }
      case 'ConditionalExpression': return '(' + expr(n.consequent, sc, ctx) + ' if ' + test(n.test, sc, ctx) + ' else ' + expr(n.alternate, sc, ctx) + ')';
      case 'MemberExpression': return member(n, sc, ctx);
      case 'CallExpression': return call(n, sc, ctx);
      case 'NewExpression': if (n.callee.name === 'Set') return 'JS.new_set(' + n.arguments.map(a => expr(a, sc, ctx)).join(', ') + ')'; fail(n, 'new ' + n.callee.name);
      case 'ArrowFunctionExpression': case 'FunctionExpression': return lambda(n, sc, ctx);
      case 'AssignmentExpression': fail(n, 'przypisanie wewnątrz wyrażenia');
      case 'UpdateExpression': fail(n, 'inkrementacja wewnątrz wyrażenia');
      case 'SequenceExpression': fail(n, 'sekwencja w wyrażeniu');
      default: fail(n, 'wyrażenie');
    }
  }
  function lvalue(n, sc, ctx) {
    if (n.type === 'Identifier') { const l = sc.lookup(n.name); if (l) return l; if (topVars.has(n.name)) return n.name; fail(n, 'przypisanie do nieznanej ' + n.name); }
    if (n.type === 'MemberExpression') { const obj = expr(n.object, sc, ctx); return obj + '[' + (n.computed ? expr(n.property, sc, ctx) : strLit(n.property.name)) + ']'; }
    fail(n, 'lvalue');
  }

  // ---- instrukcje ----
  function exprStatement(e, sc, depth, ctx) {
    const lines = [];
    const push = s => { for (const p of ctx.pre.splice(0)) lines.push(ind(depth) + p); lines.push(ind(depth) + s); };
    if (e.type === 'AssignmentExpression') {
      const lhs = lvalue(e.left, sc, ctx);
      if (e.operator === '=') { const r = expr(e.right, sc, ctx); push(lhs + ' = ' + r); }
      else if (['+=', '-=', '*='].includes(e.operator)) { const r = expr(e.right, sc, ctx); push(lhs + ' ' + e.operator + ' ' + r); }
      else if (e.operator === '/=') { const r = expr(e.right, sc, ctx); push(lhs + ' = JS.div(' + lhs + ', ' + r + ')'); }
      else fail(e, 'operator przypisania ' + e.operator);
    } else if (e.type === 'UpdateExpression') { push(lvalue(e.argument, sc, ctx) + (e.operator === '++' ? ' += 1' : ' -= 1')); }
    else if (e.type === 'SequenceExpression') { for (const x of e.expressions) lines.push(...exprStatement(x, sc, depth, ctx)); }
    else if (e.type === 'LogicalExpression') { // a && f() jako instrukcja
      const t = test(e.left, sc, ctx); const pre = ctx.pre.splice(0).map(p => ind(depth) + p); lines.push(...pre);
      lines.push(ind(depth) + (e.operator === '&&' ? 'if ' + t + ':' : 'if not ' + t + ':'));
      const sub = exprStatement(e.right, sc, depth + 1, ctx); lines.push(...sub);
    } else if (e.type === 'ConditionalExpression') {
      const t = test(e.test, sc, ctx); lines.push(...ctx.pre.splice(0).map(p => ind(depth) + p));
      lines.push(ind(depth) + 'if ' + t + ':'); lines.push(...exprStatement(e.consequent, sc, depth + 1, ctx)); lines.push(ind(depth) + 'else:'); lines.push(...exprStatement(e.alternate, sc, depth + 1, ctx));
    } else if (e.type === 'CallExpression') {
      const c = e.callee;
      if (c.type === 'MemberExpression' && !c.computed && c.property.name === 'forEach' && e.arguments.length === 1 && /Function/.test(e.arguments[0].type)) return forEachLoop(c.object, e.arguments[0], sc, depth, ctx);
      if (c.type === 'MemberExpression' && !c.computed && c.property.name === 'push') { const r = e.arguments.map(a => expr(a, sc, ctx)); push(expr(c.object, sc, ctx) + '.append(' + r[0] + ')'); }
      else push(expr(e, sc, ctx));
    } else fail(e, 'instrukcja wyrażeniowa');
    return lines;
  }
  function forEachLoop(arrNode, fn, sc, depth, ctx) {
    const lines = [], inner = new Scope(sc, sc.fn), it = '_it' + (++uid), dpre = [], first = fn.params[0];
    let itemName; if (first.type === 'Identifier') itemName = inner.declare(first.name); else { itemName = inner.declare(it); first.elements.forEach((el, i) => { if (el) dpre.push('var ' + inner.declare(el.name) + ' = JS.at(' + itemName + ', ' + i + ')'); }); }
    const idxName = fn.params.length > 1 ? inner.declare(fn.params[1].name) : null, idx = idxName ? '_ix' + uid : null;
    lines.push(...ctx.pre.splice(0).map(p => ind(depth) + p));
    if (idx) lines.push(ind(depth) + 'var ' + idx + ' = 0');
    lines.push(ind(depth) + 'for ' + itemName + ' in ' + expr(arrNode, sc, ctx) + ':');
    const bctx = { pre: ctx.pre, loop: { kind: 'foreach', update: idx ? idx + ' += 1' : null } };
    for (const d of dpre) lines.push(ind(depth + 1) + d);
    if (idx) lines.push(ind(depth + 1) + 'var ' + idxName + ' = ' + idx);
    const body = fn.body.type === 'BlockStatement' ? block(fn.body.body, inner, depth + 1, bctx) : exprStatement(fn.body, inner, depth + 1, bctx);
    lines.push(...(body.length || idx || dpre.length ? body : [ind(depth + 1) + 'pass']));
    if (idx) lines.push(ind(depth + 1) + idx + ' += 1');
    return lines;
  }
  function declStatement(n, sc, depth, ctx) {
    const lines = [];
    for (const d of n.declarations) {
      if (d.id.type === 'Identifier') {
        const initv = d.init ? expr(d.init, sc, ctx) : 'null'; lines.push(...ctx.pre.splice(0).map(p => ind(depth) + p));
        const nm = sc.declare(d.id.name); lines.push(ind(depth) + 'var ' + nm + ' = ' + initv);
      } else if (d.id.type === 'ArrayPattern') {
        const tmp = '_d' + (++uid), initv = expr(d.init, sc, ctx); lines.push(...ctx.pre.splice(0).map(p => ind(depth) + p)); lines.push(ind(depth) + 'var ' + tmp + ' = ' + initv);
        d.id.elements.forEach((el, i) => { if (el) { const nm = sc.declare(el.name); lines.push(ind(depth) + 'var ' + nm + ' = JS.at(' + tmp + ', ' + i + ')'); } });
      } else fail(d, 'wzorzec deklaracji');
    }
    return lines;
  }
  function stmt(n, sc, depth, ctx) {
    switch (n.type) {
      case 'VariableDeclaration': return declStatement(n, sc, depth, ctx);
      case 'ExpressionStatement': return exprStatement(n.expression, sc, depth, ctx);
      case 'IfStatement': {
        const lines = []; let cur = n, first = true;
        while (cur) {
          const t = test(cur.test, sc, ctx); lines.push(...ctx.pre.splice(0).map(p => ind(depth) + p));
          lines.push(ind(depth) + (first ? 'if ' : 'elif ') + t + ':');
          const body = branch(cur.consequent, sc, depth + 1, ctx); lines.push(...(body.length ? body : [ind(depth + 1) + 'pass']));
          first = false;
          if (cur.alternate && cur.alternate.type === 'IfStatement') { cur = cur.alternate; continue; }
          if (cur.alternate) { lines.push(ind(depth) + 'else:'); const eb = branch(cur.alternate, sc, depth + 1, ctx); lines.push(...(eb.length ? eb : [ind(depth + 1) + 'pass'])); }
          cur = null;
        }
        return lines;
      }
      case 'ForStatement': return forLoop(n, sc, depth, ctx);
      case 'ForOfStatement': {
        const inner = new Scope(sc, sc.fn), lines = []; const it = n.left.declarations[0].id;
        const iter = expr(n.right, sc, ctx); lines.push(...ctx.pre.splice(0).map(p => ind(depth) + p));
        if (it.type === 'Identifier') { const nm = inner.declare(it.name); lines.push(ind(depth) + 'for ' + nm + ' in ' + iter + ':'); }
        else { const tmp = '_it' + (++uid); lines.push(ind(depth) + 'for ' + tmp + ' in ' + iter + ':'); it.elements.forEach((el, i) => { if (el) { const nm = inner.declare(el.name); lines.push(ind(depth + 1) + 'var ' + nm + ' = JS.at(' + tmp + ', ' + i + ')'); } }); }
        const body = branch(n.body, inner, depth + 1, { pre: ctx.pre, loop: { kind: 'forof' } }); lines.push(...(body.length ? body : [ind(depth + 1) + 'pass']));
        return lines;
      }
      case 'BlockStatement': return block(n.body, new Scope(sc, sc.fn), depth, ctx);
      case 'ReturnStatement': { if (ctx.loop && ctx.loop.kind === 'foreach') return [...(ctx.loop.update ? [ind(depth) + ctx.loop.update] : []), ind(depth) + 'continue'];
        if (!n.argument) return [ind(depth) + 'return null']; const v = expr(n.argument, sc, ctx); return [...ctx.pre.splice(0).map(p => ind(depth) + p), ind(depth) + 'return ' + v]; }
      case 'BreakStatement': return [ind(depth) + 'break'];
      case 'ContinueStatement': {
        if (ctx.loop && ctx.loop.kind === 'for') return [...(ctx.loop.update || []).map(u => ind(depth) + u), ind(depth) + 'continue'];
        if (ctx.loop && ctx.loop.kind === 'foreach') return [...(ctx.loop.update ? [ind(depth) + ctx.loop.update] : []), ind(depth) + 'continue'];
        return [ind(depth) + 'continue'];
      }
      case 'EmptyStatement': return [];
      case 'FunctionDeclaration': { const lines = []; const nm = sc.declare(n.id.name); const inner = new Scope(sc, { used: sc.fn.used }); const ps = params(n.params, inner, ctx); const body = block(n.body.body, inner, depth + 1, { pre: [], loop: null }); lines.push(ind(depth) + 'var ' + nm + ' = func(' + ps + '):'); lines.push(...(body.length ? body : [ind(depth + 1) + 'pass'])); return lines; }
      default: fail(n, 'instrukcja');
    }
  }
  function branch(n, sc, depth, ctx) { return n.type === 'BlockStatement' ? block(n.body, new Scope(sc, sc.fn), depth, ctx) : stmt(n, new Scope(sc, sc.fn), depth, ctx); }
  function block(list, sc, depth, ctx) { const lines = []; for (const s of list) lines.push(...stmt(s, sc, depth, ctx)); return lines; }
  function forLoop(n, sc, depth, ctx) {
    const inner = new Scope(sc, sc.fn), lines = [];
    if (n.init) { if (n.init.type === 'VariableDeclaration') lines.push(...declStatement(n.init, inner, depth, ctx)); else lines.push(...exprStatement(n.init, inner, depth, ctx)); }
    const t = n.test ? test(n.test, inner, ctx) : 'true'; lines.push(...ctx.pre.splice(0).map(p => ind(depth) + p));
    const upd = n.update ? exprStatement(n.update, inner, 0, { pre: [], loop: null }).map(s => s.trim()) : [];
    lines.push(ind(depth) + 'while ' + t + ':');
    const body = branch(n.body, inner, depth + 1, { pre: ctx.pre, loop: { kind: 'for', update: upd } });
    lines.push(...body); for (const u of upd) lines.push(ind(depth + 1) + u);
    if (!body.length && !upd.length) lines.push(ind(depth + 1) + 'pass');
    return lines;
  }

  // ---- moduł ----
  const hdr = ['extends RefCounted', '## WYGENEROWANE przez tools/js2gd.js z ' + (o.name || 'źródła JS') + '. Nie edytuj ręcznie: popraw JS albo transpiler.', 'const JS = preload("' + (o.runtime || 'res://render/jsrt.gd') + '")', 'const Pix = preload("' + (o.pix || 'res://render/pix.gd') + '")', 'static func self_script():', '\treturn load("' + (o.selfPath || 'res://render/scenes.gd') + '")', ''];
  out.push(...hdr);
  const setup = [];
  for (const st of factory.body.body) {
    if (st.type === 'FunctionDeclaration') {
      if (skip.has(st.id.name)) continue;
      const fnCtx = { used: new Set() }, sc = new Scope(null, fnCtx);
      const dpre = [], ps = params(st.params, sc, { pre: [] }, dpre);
      const body = [...dpre.map(d => ind(1) + d), ...block(st.body.body, sc, 1, { pre: [], loop: null })];
      out.push('static func ' + st.id.name + '(' + ps + '):'); out.push(...(body.length ? body : [ind(1) + 'pass'])); out.push('');
    } else if (st.type === 'VariableDeclaration') {
      for (const d of st.declarations) {
        const name = d.id.name; if (skip.has(name)) continue;
        if (d.init && (d.init.type === 'ArrowFunctionExpression' || d.init.type === 'FunctionExpression')) {
          const fnCtx = { used: new Set() }, sc = new Scope(null, fnCtx), ps = params(d.init.params, sc, { pre: [] });
          if (d.init.body.type === 'BlockStatement') { const body = block(d.init.body.body, sc, 1, { pre: [], loop: null }); out.push('static func ' + name + '(' + ps + '):'); out.push(...(body.length ? body : [ind(1) + 'pass'])); }
          else { const ctx = { pre: [] }; const e = expr(d.init.body, sc, ctx); out.push('static func ' + name + '(' + ps + '):'); out.push(...ctx.pre.map(p => ind(1) + p)); out.push(ind(1) + 'return ' + e); }
          out.push('');
        } else {
          const fnCtx = { used: new Set() }, sc = new Scope(null, fnCtx), ctx = { pre: [] };
          if (d.id.type !== 'Identifier') fail(d, 'wzorzec na poziomie modułu');
          if (!d.init) { out.push('static var ' + name + ' = null'); continue; }
          const ov = (o.varOverrides || {})[name]; if (ov !== undefined) { out.push('static var ' + name + ' = ' + ov); continue; }
          const e = expr(d.init, sc, ctx); if (ctx.pre.length) { out.push('static func _init_' + name + '():'); out.push(...ctx.pre.map(p => ind(1) + p)); out.push(ind(1) + 'return ' + e); out.push('static var ' + name + ' = _init_' + name + '()'); } else out.push('static var ' + name + ' = ' + e);
        }
      }
    } else if (st.type === 'ReturnStatement') { /* eksporty pomijamy */ }
    else { // instrukcje poziomu modułu: rejestracje w tabelach
      const fnCtx = { used: new Set() }, sc = new Scope(null, fnCtx);
      setup.push(...stmt(st, sc, 1, { pre: [], loop: null }));
    }
  }
  if (setup.length) { out.push('static var _setup_done := false'); out.push('static func setup():'); out.push(ind(1) + 'if _setup_done:'); out.push(ind(2) + 'return'); out.push(ind(1) + '_setup_done = true'); out.push(...setup); out.push(''); }
  return out.join('\n') + '\n' + (o.footer || '');
}
module.exports = { transpile };
if (require.main === module) {
  const [, , inp, outp, ...rest] = process.argv; const opts = { name: path.basename(inp) };
  for (let i = 0; i < rest.length; i += 2) { if (rest[i] === '--skip') opts.skip = rest[i + 1].split(','); if (rest[i] === '--runtime') opts.runtime = rest[i + 1]; if (rest[i] === '--pix') opts.pix = rest[i + 1]; if (rest[i] === '--self') opts.selfPath = rest[i + 1]; if (rest[i] === '--footer') opts.footer = fs.readFileSync(rest[i + 1], 'utf8'); if (rest[i] === '--gen') opts.varOverrides = { GEN: 'JS.load_gen()' }; }
  fs.writeFileSync(outp, transpile(fs.readFileSync(inp, 'utf8'), opts)); console.log('js2gd: ' + inp + ' -> ' + outp);
}
