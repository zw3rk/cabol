// Diff: my independent extraction (reviews/verify-op-tables.extraction.json) vs the other
// agent's analysis/op-tables.json — field-by-field, op-by-op, block line-ranges, descriptor
// legend, shape-classification instance refs. Plus controller claims (a)-(d) and the
// cross-cutting invariants asserted by op-tables.md, all recomputed from MY extraction.
import * as fs from 'node:fs';
import * as path from 'node:path';

const ROOT = '/Users/angerman/Projects/zw3rk/cabol/SCRATCH/midnight-membership-re-2026-10-04';
const mine = JSON.parse(fs.readFileSync(path.join(ROOT, 'reviews', 'verify-op-tables.extraction.json'), 'utf8'));
const art = JSON.parse(fs.readFileSync(path.join(ROOT, 'analysis', 'op-tables.json'), 'utf8'));
const collapse = (s) => s.replace(/\s+/g, ' ').trim();
const problems = [];
const srcDeviations = [];
const blockEndDeviations = [];
let checkedFields = 0;
const ok = (cond, msg) => { checkedFields++; if (!cond) problems.push(msg); };

const SITE_MAP = {
  'C0-scalar-control': { initialState: 154, write: 172, read: 185, 'ledger().value': 214 },
  'C1-map-rw': { initialState: 173, insert: 192, read: 212, 'ledger().m.isEmpty': 251, 'ledger().m.size': 273, 'ledger().m.member': 299, 'ledger().m.lookup': 328, 'ledger().m[Symbol.iterator]': null },
  'C2-member-guard': { initialState: 135, 'guarded_insert [block 1/2: member guard]': 154, 'guarded_insert [block 2/2: insert]': 171, 'ledger().m.isEmpty': 210, 'ledger().m.size': 232, 'ledger().m.member': 258, 'ledger().m.lookup': 287, 'ledger().m[Symbol.iterator]': null },
  'C3-absent-read': { initialState: 165, seed: 185, read_absent: 205, 'ledger().m.isEmpty': 244, 'ledger().m.size': 266, 'ledger().m.member': 292, 'ledger().m.lookup': 321, 'ledger().m[Symbol.iterator]': null },
};

const VOE = /value: (_descriptor_\d+)\.toValue\(([^)]*)\), alignment: (_descriptor_\d+)\.alignment\(\)/;
const parseArtLines = (l) => { const m = l.match(/index\.js:(\d+)(?:-(\d+))?/); return [Number(m[1]), Number(m[2] ?? m[1])]; };

for (const c of art.contracts) {
  const name = c.contract;
  const my = mine.contracts[name];
  ok(!!my, `contract ${name} missing in my extraction`);
  if (!my) continue;
  ok(c.blocks.length === Object.keys(SITE_MAP[name]).length, `${name}: artifact block count ${c.blocks.length} != expected ${Object.keys(SITE_MAP[name]).length}`);
  for (const b of c.blocks) {
    const line = SITE_MAP[name][b.circuit];
    if (line === null) {
      const it = my.iteratorBodies[0];
      ok((b.ops ?? []).length === 0, `${name} ${b.circuit}: artifact ops not empty`);
      ok(!!it && it.hasQueryLedgerState === false && it.readsStateDirectly === true, `${name} ${b.circuit}: iterator check disagrees`);
      const [bs, be] = parseArtLines(b.block);
      ok(bs === it.startLine && be === it.endLine, `${name} ${b.circuit}: block range ${b.block} vs my ${it.startLine}-${it.endLine}`);
      continue;
    }
    const site = my.sites.find((s) => s.callLine === line);
    ok(!!site, `${name} ${b.circuit}: no my-site at callLine ${line}`);
    if (!site) continue;
    ok(b.ops.length === site.ops.length, `${name} ${b.circuit}: op count artifact=${b.ops.length} mine=${site.ops.length}`);
    const [bs, be] = parseArtLines(b.block);
    ok(bs === site.callStart, `${name} ${b.circuit}: artifact block start ${bs} != my call line ${site.callStart}`);
    if (be !== site.opLines.at(-1).end) blockEndDeviations.push(`${name} ${b.circuit}: artifact block end ${be} vs my last-op end ${site.opLines.at(-1).end}`);
    for (let i = 0; i < Math.min(b.ops.length, site.ops.length); i++) {
      const A = b.ops[i], M = site.ops[i], ML = site.opLines[i], tag = `${name} ${b.circuit} op#${i + 1}`;
      ok(A.op === M.op, `${tag}: op name artifact=${A.op} mine=${M.op}`);
      if (A.src) {
        const strict = collapse(A.src.replace(/,$/, '')) === collapse(M.src);
        if (!strict) {
          // loose: allow the artifact's two observed cosmetic edits — a space inserted
          // before `]` closing a path, and spaces removed inside newMap( ... )
          const loose = A.src.replace(/,$/, '').replace(/\s+/g, '') === M.src.replace(/\s+/g, '');
          srcDeviations.push({ tag, kind: loose ? 'cosmetic-whitespace' : 'REAL', art: collapse(A.src), mine: collapse(M.src) });
          if (!loose) problems.push(`${tag}: src text differs beyond cosmetic whitespace\n  ART: ${collapse(A.src)}\n  MIN: ${collapse(M.src)}`);
        }
      }
      const [ls, le] = parseArtLines(A.lines);
      ok(ls === ML.start, `${tag}: line start artifact=${ls} mine=${ML.start}`);
      ok(le === ML.end, `${tag}: line end artifact=${le} mine=${ML.end}`);
      switch (M.op) {
        case 'dup': ok(A.n === M.n, `${tag}: n ${A.n} vs ${M.n}`); break;
        case 'idx': {
          ok(A.cached === M.cached, `${tag}: cached ${A.cached} vs ${M.cached}`);
          ok(A.pushPath === M.pushPath, `${tag}: pushPath ${A.pushPath} vs ${M.pushPath}`);
          ok((A.path ?? []).length === M.path.length, `${tag}: path len ${A.path?.length} vs ${M.path.length}`);
          (A.path ?? []).forEach((pe, j) => {
            const vm = pe.value_obj_expr.match(VOE);
            ok(!!vm, `${tag} path[${j}]: cannot parse artifact value_obj_expr`);
            if (vm) {
              ok(pe.tag === M.path[j].tag, `${tag} path[${j}]: tag ${pe.tag} vs ${M.path[j].tag}`);
              ok(vm[1] === M.path[j].toValueDesc, `${tag} path[${j}]: toValue desc ${vm[1]} vs ${M.path[j].toValueDesc}`);
              ok(collapse(vm[2]) === M.path[j].arg, `${tag} path[${j}]: arg ${vm[2]} vs ${M.path[j].arg}`);
              ok(vm[3] === M.path[j].alignmentDesc, `${tag} path[${j}]: alignment desc ${vm[3]} vs ${M.path[j].alignmentDesc}`);
            }
          });
          break;
        }
        case 'push': {
          ok(A.storage === M.storage, `${tag}: storage ${A.storage} vs ${M.storage}`);
          if (A.value_expr && collapse(A.value_expr) !== collapse(M.valueExpr)) {
            const loose = A.value_expr.replace(/\s+/g, '') === M.valueExpr.replace(/\s+/g, '');
            srcDeviations.push({ tag, kind: loose ? 'cosmetic-whitespace' : 'REAL', field: 'value_expr', art: collapse(A.value_expr), mine: collapse(M.valueExpr) });
            if (!loose) problems.push(`${tag}: value_expr differs\n  ART: ${collapse(A.value_expr)}\n  MIN: ${collapse(M.valueExpr)}`);
          }
          if (M.kind === 'cell') ok(/newCell/.test(A.value_expr ?? ''), `${tag}: mine=cell but artifact value_expr is not a newCell`);
          else if (M.kind === 'newMap') ok(/newMap/.test(A.value_expr ?? ''), `${tag}: mine=newMap but artifact value_expr is not a newMap`);
          else problems.push(`${tag}: mine push kind OTHER: ${M.valueExpr}`);
          break;
        }
        case 'ins':
          ok(A.cached === M.cached, `${tag}: cached ${A.cached} vs ${M.cached}`);
          ok(A.n === M.n, `${tag}: n ${A.n} vs ${M.n}`);
          break;
        case 'popeq':
          ok(A.cached === M.cached, `${tag}: cached ${A.cached} vs ${M.cached}`);
          ok(String(A.result) === M.result, `${tag}: result ${A.result} vs ${M.result}`);
          break;
        case 'string':
          ok(A.value === M.value, `${tag}: string value ${A.value} vs ${M.value}`);
          break;
      }
    }
  }
}

// ---- descriptor legend vs headers ----
const EXP_DESC = {
  'C0-scalar-control': {
    _descriptor_0: 'new __compactRuntime.CompactTypeUnsignedInteger(18446744073709551615n, 8)',
    _descriptor_6: 'new __compactRuntime.CompactTypeUnsignedInteger(255n, 1)',
  },
  'C1-map-rw': {
    _descriptor_0: 'new __compactRuntime.CompactTypeBytes(32)',
    _descriptor_1: 'new __compactRuntime.CompactTypeUnsignedInteger(18446744073709551615n, 8)',
    _descriptor_6: 'new __compactRuntime.CompactTypeUnsignedInteger(255n, 1)',
  },
};
EXP_DESC['C2-member-guard'] = EXP_DESC['C1-map-rw'];
EXP_DESC['C3-absent-read'] = EXP_DESC['C1-map-rw'];
for (const [c, exp] of Object.entries(EXP_DESC))
  for (const [d, e] of Object.entries(exp))
    ok(mine.contracts[c].descriptors[d] === collapse(e), `descriptor legend: ${c} ${d}: legend says ${e}, header says ${mine.contracts[c].descriptors[d]}`);

// ---- shape-classification instance line refs ----
const CONTRACT_BY_TAG = { C0: 'C0-scalar-control', C1: 'C1-map-rw', C2: 'C2-member-guard', C3: 'C3-absent-read' };
for (const [shape, sc] of Object.entries(art.shape_classification)) {
  for (const inst of sc.instances ?? []) {
    const m = inst.match(/^(C\d).*?index\.js:(\d+)-(\d+)/);
    if (!m) { problems.push(`shape "${shape}" instance "${inst}": unparseable ref`); continue; }
    const cname = CONTRACT_BY_TAG[m[1]];
    const st = Number(m[2]), en = Number(m[3]);
    const hit = mine.contracts[cname].sites.find((x) => x.opLines[0].start === st && x.opLines.at(-1).end === en);
    ok(!!hit, `shape "${shape}" instance "${inst}": no my-site with op span ${st}-${en}`);
  }
}

// ---- controller claims (a)-(d), recomputed from MY extraction ----
const allSites = Object.entries(mine.contracts).flatMap(([c, v]) => v.sites.map((s) => ({ c, ...s })));
const RX_FIELD_IDX = /idx\{cached:false,pushPath:false,path:\[value _descriptor_6\(0n\)\]\}/;
const claims = {};
claims.a_mapRead = allSites.filter((s) =>
  /^dup\{n:0\}; idx\{cached:false,pushPath:false,path:\[value _descriptor_6\(0n\)\]\}; idx\{cached:false,pushPath:false,path:\[value _descriptor_0\((k_0|key_0)\)\]\}; popeq\{cached:false,result:undefined\}$/.test(s.oneLiner)
).map((s) => `${s.c} L${s.callLine} ${s.container}`);
claims.b_member = allSites.filter((s) =>
  /^dup\{n:0\}; idx\{cached:false,pushPath:false,path:\[value _descriptor_6\(0n\)\]\}; push\{storage:false,cell _descriptor_0\((k_0|key_0)\)\}; 'member'; popeq\{cached:true,result:undefined\}$/.test(s.oneLiner)
).map((s) => `${s.c} L${s.callLine} ${s.container}`);
claims.c_insert = allSites.filter((s) =>
  /^idx\{cached:false,pushPath:true,path:\[value _descriptor_6\(0n\)\]\}; push\{storage:false,cell _descriptor_0\(k_0\)\}; push\{storage:true,cell _descriptor_1\((v_0|tmp_0)\)\}; ins\{cached:false,n:1\}; ins\{cached:true,n:1\}$/.test(s.oneLiner)
).map((s) => `${s.c} L${s.callLine} ${s.container}`);
claims.d_sizeEqAccessors = allSites.filter((s) =>
  /^dup\{n:0\}; idx\{cached:false,pushPath:false,path:\[value _descriptor_6\(0n\)\]\}; 'size'; (push\{storage:false,cell _descriptor_1\(0n\)\}; 'eq'; )?popeq\{cached:true,result:undefined\}$/.test(s.oneLiner)
).map((s) => `${s.c} L${s.callLine} ${s.container} (${s.oneLiner.includes("'eq'") ? "size+eq" : "size"})`);

// ---- cross-cutting invariants asserted by op-tables.md lines 240-246 ----
const inv = {};
inv['every idx cached:false with explicit pushPath'] = allSites.every((s) => s.ops.filter((o) => o.op === 'idx').every((o) => o.cached === false && typeof o.pushPath === 'boolean'));
inv['every dup n:0'] = allSites.every((s) => s.ops.filter((o) => o.op === 'dup').every((o) => o.n === 0));
inv['popeq cached:false sites = 7 (value-producing lookups)'] = allSites.filter((s) => s.ops.some((o) => o.op === 'popeq' && o.cached === false)).length;
inv['popeq cached:true sites = 10 (member/size/isEmpty/C2 guard)'] = allSites.filter((s) => s.ops.some((o) => o.op === 'popeq' && o.cached === true)).length;
inv['map inserts ending ins(false);ins(true) = 3'] = allSites.filter((s) => /ins\{cached:false,n:1\}; ins\{cached:true,n:1\}$/.test(s.oneLiner)).length;
inv['C0 non-read sites with only ins{cached:false} = 2 (initialState + write)'] = allSites.filter((s) => s.c === 'C0-scalar-control' && /ins\{cached:false,n:1\}$/.test(s.oneLiner) && !/ins\{cached:true/.test(s.oneLiner)).length;
inv['first idx of every block is the field index _descriptor_6(0n)'] = allSites.every((s) => {
  const idxs = s.ops.filter((o) => o.op === 'idx');
  return idxs.length === 0 || (idxs[0].path.length === 1 && idxs[0].path[0].toValueDesc === '_descriptor_6' && idxs[0].path[0].arg === '0n');
});
inv['any second idx is the map key _descriptor_0(k)'] = allSites.every((s) => {
  const idxs = s.ops.filter((o) => o.op === 'idx');
  return idxs.length <= 1 || (idxs[1].path.length === 1 && idxs[1].path[0].toValueDesc === '_descriptor_0' && /^(k_0|key_0)$/.test(idxs[1].path[0].arg));
});
inv['every ins n:1'] = allSites.every((s) => s.ops.filter((o) => o.op === 'ins').every((o) => o.n === 1));
inv['sites containing bare-string ops = 10 (3 isEmpty + 3 size + 3 member + C2 guard)'] = allSites.filter((s) => s.ops.some((o) => o.op === 'string')).length;

const claimCounts = {
  'a_mapRead expected 5': claims.a_mapRead.length === 5,
  'b_member expected 4': claims.b_member.length === 4,
  'c_insert expected 3': claims.c_insert.length === 3,
  'd_sizeEqAccessors expected 6 (3 size+eq isEmpty + 3 size)': claims.d_sizeEqAccessors.length === 6 && claims.d_sizeEqAccessors.filter((x) => x.includes('size+eq')).length === 3,
};
for (const [k, v] of Object.entries(claimCounts)) if (!v) problems.push(`claim count check failed: ${k}`);
const report = { checkedFields, problems, srcDeviations, blockEndDeviations, claims, claimCounts, invariants: inv };
fs.writeFileSync(path.join(ROOT, 'reviews', 'verify-op-tables.diff.txt'), JSON.stringify(report, null, 1));
console.log('fields checked:', checkedFields);
console.log('problems:', problems.length);
problems.forEach((p) => console.log('  PROBLEM:', p));
console.log('\nclaims (a)-(d) matched sites (from MY extraction):');
for (const [k, v] of Object.entries(claims)) console.log(`  ${k} [${v.length}]:\n    ${v.join('\n    ')}`);
console.log('\ninvariants (value === expected means PASS):');
for (const [k, v] of Object.entries(inv)) console.log(`  ${JSON.stringify(v)}  ${k}`);
process.exit(problems.length ? 1 : 0);
