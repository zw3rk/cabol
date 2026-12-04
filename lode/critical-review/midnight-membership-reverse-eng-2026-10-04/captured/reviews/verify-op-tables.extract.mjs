// Independent verifier extraction — op-tables re-derivation (op-table-verifier, 2026-10-04).
// Parses every __compactRuntime.queryLedgerState(...) call site in each contract's
// out/contract/index.js, splits the third argument (the ops array) into elements with a
// balanced-paren scanner (no eval, no imports of the runtime), and derives a canonical
// semantic view per op purely textually. Output: reviews/verify-op-tables.extraction.json
import * as fs from 'node:fs';
import * as path from 'node:path';

const ROOT = '/Users/angerman/Projects/zw3rk/cabol/SCRATCH/midnight-membership-re-2026-10-04';
const CONTRACTS = ['C0-scalar-control', 'C1-map-rw', 'C2-member-guard', 'C3-absent-read'];

const collapse = (s) => s.replace(/\s+/g, ' ').trim();
const lineAt = (text, offset) => text.slice(0, offset).split('\n').length;

// Balanced-span scanner starting at the opening delimiter; returns index just past its match.
function matchDelim(text, start) {
  const open = text[start];
  const close = { '(': ')', '[': ']', '{': '}' }[open];
  let depth = 0, i = start, q = null;
  while (i < text.length) {
    const c = text[i];
    if (q) { if (c === '\\') i++; else if (c === q) q = null; }
    else if (c === "'" || c === '"' || c === '`') q = c;
    else if (c === open) depth++;
    else if (c === close) { depth--; if (depth === 0) return i + 1; }
    i++;
  }
  throw new Error(`unbalanced from ${start}`);
}

// Split a bracketed/parenthesised interior on top-level commas.
function splitTop(text, start, end) {
  const out = [];
  let depth = 0, i = start, q = null, cur = start;
  while (i < end) {
    const c = text[i];
    if (q) { if (c === '\\') i++; else if (c === q) q = null; }
    else if (c === "'" || c === '"' || c === '`') q = c;
    else if ('([{'.includes(c)) depth++;
    else if (')]}'.includes(c)) depth--;
    else if (c === ',' && depth === 0) { out.push([cur, i]); cur = i + 1; }
    i++;
  }
  out.push([cur, end]);
  return out;
}

const PATH_EL = /tag: '(\w+)', value: \{ value: (_descriptor_\d+)\.toValue\(([^)]*)\), alignment: (_descriptor_\d+)\.alignment\(\) \}/g;

function parseOp(collapsed) {
  const bare = collapsed.match(/^'([a-z]+)'$/);
  if (bare) return { op: 'string', value: bare[1], src: collapsed };
  const head = collapsed.match(/^\{ (\w+): \{(.*)\} \},?$/);
  if (!head) return { op: 'UNPARSED', src: collapsed };
  const [, name, inner] = head;
  const body = inner.trim();
  const base = { op: name, src: collapsed.replace(/,$/, '') };
  if (name === 'dup') {
    base.n = Number(body.match(/n: (\d+)/)[1]);
  } else if (name === 'idx') {
    base.cached = body.match(/cached: (\w+)/)[1] === 'true';
    base.pushPath = body.match(/pushPath: (\w+)/)[1] === 'true';
    base.path = [...body.matchAll(PATH_EL)].map((m) => ({ tag: m[1], toValueDesc: m[2], arg: collapse(m[3]), alignmentDesc: m[4] }));
  } else if (name === 'push') {
    base.storage = body.match(/storage: (\w+)/)[1] === 'true';
    const value = body.replace(/^.*?value: /, '').trim();
    base.valueExpr = value;
    const cell = value.match(/^__compactRuntime\.StateValue\.newCell\(\{ value: (_descriptor_\d+)\.toValue\(([^)]*)\), alignment: (_descriptor_\d+)\.alignment\(\) \}\)\.encode\(\)$/);
    if (cell) { base.kind = 'cell'; base.toValueDesc = cell[1]; base.arg = collapse(cell[2]); base.alignmentDesc = cell[3]; }
    else if (/^__compactRuntime\.StateValue\.newMap\( new __compactRuntime\.StateMap\(\) \)\.encode\(\)$/.test(value)) { base.kind = 'newMap'; }
    else base.kind = 'OTHER';
  } else if (name === 'ins') {
    base.cached = body.match(/cached: (\w+)/)[1] === 'true';
    base.n = Number(body.match(/n: (\d+)/)[1]);
  } else if (name === 'popeq') {
    base.cached = body.match(/cached: (\w+)/)[1] === 'true';
    base.result = body.match(/result: (\w+)/)?.[1] ?? 'ABSENT';
  } else {
    base.unparsedInner = body;
  }
  return base;
}

// Canonical one-liner, my own notation, from my own parse.
function oneLiner(ops) {
  return ops.map((o) => {
    switch (o.op) {
      case 'string': return `'${o.value}'`;
      case 'dup': return `dup{n:${o.n}}`;
      case 'idx': return `idx{cached:${o.cached},pushPath:${o.pushPath},path:[${o.path.map((p) => `${p.tag} ${p.toValueDesc}(${p.arg})`).join('; ')}]}`;
      case 'push': return `push{storage:${o.storage},${o.kind === 'cell' ? `cell ${o.toValueDesc}(${o.arg})` : o.kind}}`;
      case 'ins': return `ins{cached:${o.cached},n:${o.n}}`;
      case 'popeq': return `popeq{cached:${o.cached},result:${o.result}}`;
      default: return `UNPARSED<${o.src}>`;
    }
  }).join('; ');
}

const CONTAINERS = ['initialState(', '_write_0(', '_read_0(', '_insert_0(', '_guarded_insert_0(', '_seed_0(', '_read_absent_0(', 'isEmpty(', 'size(', 'member(', 'lookup(', '[Symbol.iterator](', 'get value('];

function containerOf(text, callOffset) {
  let best = null, bestPos = -1;
  for (const tok of CONTAINERS) {
    let from = 0;
    for (;;) {
      const p = text.indexOf(tok, from);
      if (p === -1 || p >= callOffset) break;
      if (p > bestPos) { bestPos = p; best = tok; }
      from = p + 1;
    }
  }
  return best;
}

const out = { generated: '2026-10-04', extractor: 'reviews/verify-op-tables.extract.mjs (balanced-span textual parse; no eval)', contracts: {} };

for (const c of CONTRACTS) {
  const file = path.join(ROOT, 'contracts', c, 'out', 'contract', 'index.js');
  const text = fs.readFileSync(file, 'utf8');
  const descriptors = {};
  for (const m of text.matchAll(/^const (_descriptor_\d+) = (.*);$/gm)) descriptors[m[1]] = collapse(m[2]);
  const sites = [];
  let from = 0;
  for (;;) {
    const p = text.indexOf('queryLedgerState(', from);
    if (p === -1) break;
    const open = p + 'queryLedgerState'.length; // at '('
    const close = matchDelim(text, open);
    const args = splitTop(text, open + 1, close - 1);
    const opsSpan = args[2];
    const opsArrOpen = text.indexOf('[', opsSpan[0]);
    const opsArrClose = matchDelim(text, opsArrOpen) - 1;
    const ops = splitTop(text, opsArrOpen + 1, opsArrClose)
      .map(([s, e]) => ({ raw: text.slice(s, e), off: s, end: e }))
      .filter((o) => collapse(o.raw).length > 0);
    sites.push({
      callLine: lineAt(text, p),
      callStart: lineAt(text, p),
      callEnd: lineAt(text, close - 1),
      container: containerOf(text, p),
      ops: ops.map((o) => parseOp(collapse(o.raw))),
      opLines: ops.map((o) => {
        const lead = o.raw.length - o.raw.trimStart().length;
        const startOff = o.off + lead;
        return { start: lineAt(text, startOff), end: lineAt(text, o.end - 1) };
      }),
      oneLiner: oneLiner(ops.map((o) => parseOp(collapse(o.raw)))),
    });
    from = close;
  }
  // iterator bodies: confirm no queryLedgerState inside [Symbol.iterator] and direct state read
  const iterFacts = [];
  for (const m of text.matchAll(/\[Symbol\.iterator\]\(\.\.\.args_0\) \{/g)) {
    const open = text.indexOf('{', m.index);
    const close = matchDelim(text, open);
    const body = text.slice(open, close);
    iterFacts.push({
      startLine: lineAt(text, m.index),
      endLine: lineAt(text, close - 1),
      hasQueryLedgerState: body.includes('queryLedgerState'),
      readsStateDirectly: /state\.asArray\(\)\[0\]/.test(body),
    });
  }
  out.contracts[c] = { file, descriptors, sites, iteratorBodies: iterFacts };
}

fs.writeFileSync(path.join(ROOT, 'reviews', 'verify-op-tables.extraction.json'), JSON.stringify(out, null, 1));
console.log('sites per contract:', Object.fromEntries(Object.entries(out.contracts).map(([c, v]) => [c, v.sites.length])));
for (const [c, v] of Object.entries(out.contracts)) {
  console.log(`\n== ${c}`);
  for (const s of v.sites) console.log(`  L${s.callLine} ${s.container} :: ${s.oneLiner}`);
  for (const it of v.iteratorBodies) console.log(`  iterator L${it.startLine}-${it.endLine}: queryLedgerState=${it.hasQueryLedgerState}, directStateRead=${it.readsStateDirectly}`);
}
