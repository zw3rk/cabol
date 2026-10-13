# Verify: op-tables (gather op sequences) — independent extraction & diff

Verifier: `op-table-verifier` (fresh context, GLM-5.3), 2026-10-04.
Artifacts under review: `SCRATCH/midnight-membership-re-2026-10-04/analysis/op-tables.json`
and `analysis/op-tables.md` (authored by a different agent).
Raw code under test: `SCRATCH/midnight-membership-re-2026-10-04/contracts/{C0-scalar-control,C1-map-rw,C2-member-guard,C3-absent-read}/out/contract/index.js`.

## Verdict

**DISCREPANCIES FOUND — none semantic in the op tables themselves.** All 778
machine-checked fields of `op-tables.json` match my independent extraction (0 semantic
mismatches); all four controller claims (a)–(d) are confirmed against the raw code. The
discrepancies are: (1) **the ask's s5 premise is false** —
`scenarios/s5-c3-read-absent-fresh/transcript.json` does not exist, and **no popeq result
(null or value cell) is recorded anywhere for an absent-key read** because the gather
aborts before a transcript exists — this directly constrains the emission-spec claim;
(2) three minor documentation imprecisions in the artifacts (detailed in §5).

## 1. What I ran (all commands executed in this session)

1. Read all four `index.js` in full (C0: 236 lines; C1: 359; C2: 318; C3: 357).
2. Coverage enumeration — `grep -n "queryLedgerState" contracts/*/out/contract/index.js`:
   - C0: 154, 172, 185, 214 (4 sites)
   - C1: 173, 192, 212, 251, 273, 299, 328 (7 sites)
   - C2: 135, 154, 171, 210, 232, 258, 287 (7 sites)
   - C3: 165, 185, 205, 244, 266, 292, 321 (7 sites)

   These line lists are byte-for-byte the lists claimed in `op-tables.json` meta and
   `op-tables.md` lines 11–12. ✔
3. Independent machine extraction — `node reviews/verify-op-tables.extract.mjs`
   (balanced-span textual parser: no eval, no runtime import, no network). Output:
   `reviews/verify-op-tables.extraction.json`. All 25 sites parsed; zero UNPARSED ops.
4. Field-by-field diff vs `op-tables.json` — `node reviews/verify-op-tables.diff.mjs`.
   Result: **778 fields checked, 0 problems** (`reviews/verify-op-tables.diff.txt`).
   Compared per op: op name, verbatim `src` text, line span (start & end), `n`,
   `cached`, `pushPath`, `storage`, path elements (tag + toValue descriptor + argument +
   alignment descriptor), push value kind (cell/newMap) and `value_expr`, string-op
   value; per block: op count and block start/end lines; plus descriptor legend,
   ledger-field declarations, and every shape-classification instance line ref.
5. `grep -n "assert(!" contracts/C2-member-guard/out/contract/index.js` →
   `154: __compactRuntime.assert(!_descriptor_2.fromValue(__compactRuntime.queryLedgerState(context,` ✔
6. Ledger declarations read from each `out/compiler/contract-info.json`
   (C0: `value` Cell Uint<64> index 0; C1/C2/C3: `m` Map Bytes<32>→Uint<64> index 0) —
   matches `op-tables.json` `ledger_fields`. ✔
7. Byte-identity checks for the md's cross-block claims (node script inline; results in §4).

## 2. My independent extraction (canonical one-liners)

Notation: `d6`/`d0`/`d1` = `_descriptor_6` (Uint<8>), `_descriptor_0` (C0: Uint<64>; C1–C3: Bytes<32>), `_descriptor_1` (Uint<64>).

| Contract | Site (call line) | Op sequence (mine) |
|---|---|---|
| C0 | initialState L154 | push{storage:false,cell d6(0n)}; push{storage:true,cell d0(0n)}; ins{cached:false,n:1} |
| C0 | write L172 | push{storage:false,cell d6(0n)}; push{storage:true,cell d0(v_0)}; ins{cached:false,n:1} |
| C0 | read L185 | dup{n:0}; idx{cached:false,pushPath:false,path:[value d6(0n)]}; popeq{cached:false,result:undefined} |
| C0 | ledger().value L214 | dup{n:0}; idx{cached:false,pushPath:false,path:[value d6(0n)]}; popeq{cached:false,result:undefined} |
| C1 | initialState L173 | push{storage:false,cell d6(0n)}; push{storage:true,newMap}; ins{cached:false,n:1} |
| C1 | insert L192 | idx{cached:false,pushPath:true,path:[value d6(0n)]}; push{storage:false,cell d0(k_0)}; push{storage:true,cell d1(v_0)}; ins{cached:false,n:1}; ins{cached:true,n:1} |
| C1 | read L212 | dup{n:0}; idx{…[value d6(0n)]}; idx{…[value d0(k_0)]}; popeq{cached:false,result:undefined} |
| C1 | m.isEmpty L251 | dup{n:0}; idx{…[value d6(0n)]}; 'size'; push{storage:false,cell d1(0n)}; 'eq'; popeq{cached:true,result:undefined} |
| C1 | m.size L273 | dup{n:0}; idx{…[value d6(0n)]}; 'size'; popeq{cached:true,result:undefined} |
| C1 | m.member L299 | dup{n:0}; idx{…[value d6(0n)]}; push{storage:false,cell d0(key_0)}; 'member'; popeq{cached:true,result:undefined} |
| C1 | m.lookup L328 | dup{n:0}; idx{…[value d6(0n)]}; idx{…[value d0(key_0)]}; popeq{cached:false,result:undefined} |
| C2 | initialState L135 | push{storage:false,cell d6(0n)}; push{storage:true,newMap}; ins{cached:false,n:1} |
| C2 | guarded_insert guard L154 | dup{n:0}; idx{…[value d6(0n)]}; push{storage:false,cell d0(k_0)}; 'member'; popeq{cached:true,result:undefined} |
| C2 | guarded_insert insert L171 | idx{cached:false,pushPath:true,path:[value d6(0n)]}; push{storage:false,cell d0(k_0)}; push{storage:true,cell d1(v_0)}; ins{cached:false,n:1}; ins{cached:true,n:1} |
| C2 | m.isEmpty L210 / m.size L232 / m.member L258 / m.lookup L287 | identical to the C1 accessor ops (see §4 byte-identity) |
| C3 | initialState L165 | push{storage:false,cell d6(0n)}; push{storage:true,newMap}; ins{cached:false,n:1} |
| C3 | seed L185 | idx{cached:false,pushPath:true,path:[value d6(0n)]}; push{storage:false,cell d0(k_0)}; push{storage:true,cell d1(tmp_0)}; ins{cached:false,n:1}; ins{cached:true,n:1} — `tmp_0 = 1n` (index.js:184) |
| C3 | read_absent L205 | dup{n:0}; idx{…[value d6(0n)]}; idx{…[value d0(k_0)]}; popeq{cached:false,result:undefined} |
| C3 | m.isEmpty L244 / m.size L266 / m.member L292 / m.lookup L321 | identical to the C1 accessor ops |
| C1/C2/C3 | `[Symbol.iterator]` (C1 347-353, C2 306-312, C3 340-346) | **zero transcript ops** — body contains no `queryLedgerState`; reads `state.asArray()[0]` → `.asMap()` directly (machine-checked on the balanced body span) |

Every `idx` op in every block is `cached:false` with an explicit `pushPath` key; every
`dup` is `n:0`; every `ins` is `n:1`. (All machine-asserted, `verify-op-tables.diff.txt`.)

## 3. Controller claims (a)–(d) — all CONFIRMED against raw code

- **(a) map read = dup; idx(field as value path); idx(key as value path); popeq cached:false — CONFIRMED, 5 sites**:
  C1 read (index.js:215-229), C3 read_absent (208-222), C1 lookup (331-345),
  C2 lookup (290-304), C3 lookup (324-338). The field idx path element is
  `{ tag: 'value', value: { value: _descriptor_6.toValue(0n), … } }` (Uint<8> literal,
  "field as value path" ✔); the key idx path element is
  `{ tag: 'value', value: { value: _descriptor_0.toValue(k_0|key_0), … } }` (Bytes<32>,
  "key as value path" ✔); both idx `cached:false, pushPath:false`; final
  `popeq{cached:false, result:undefined}` ✔.
- **(b) member = dup; idx(field); push key cell; bare string member; popeq cached:true — CONFIRMED, 4 sites**:
  C2 guard block (157-169, wrapped in `assert(!…, 'key exists')` at index.js:154/170),
  C1 member (302-314), C2 member (261-273), C3 member (295-307). Key cell is
  `push{storage:false, newCell(d0.toValue(key))}`; `'member'` is a bare string op
  (C2 index.js:167, C1:312, C2:271, C3:305); final `popeq{cached:true,result:undefined}` ✔.
- **(c) insert = idx pushPath:true; push key; push value; ins cached:false; ins cached:true — CONFIRMED, 3 sites**:
  C1 insert (195-208), C2 guarded_insert block 2 (174-187), C3 seed (188-201).
  `idx{cached:false, pushPath:true, path:[value d6(0n)]}`; `push{storage:false,key cell}`;
  `push{storage:true,value cell}`; `ins{cached:false,n:1}`; `ins{cached:true,n:1}` ✔.
- **(d) ledger() accessors for map fields use 'size'/'eq' with popeq cached:true — CONFIRMED, 6 sites**:
  isEmpty ×3 (C1 254-267, C2 213-226, C3 247-260): `dup; idx; 'size'; push{storage:false, cell Uint<64> 0n}; 'eq'; popeq{cached:true}`;
  size ×3 (C1 276-285, C2 235-244, C3 269-278): `dup; idx; 'size'; popeq{cached:true}` ✔.

These site multisets are exactly the instance lists in `op-tables.json`
`shape_classification` (machine-compared, including every line ref). The remaining
shapes the artifacts flag as NOT in the controller prototype list — scalar write
(C0 write: push/push/ins{cached:false} only), the two initial-state shapes, the
size/isEmpty accessor shapes, and the zero-op iterator — all reproduce exactly in my
extraction, so the artifacts' anomaly list is also correct.

## 4. Byte-identity claims in op-tables.md — machine-checked

- initialState C1 = C2 = C3 (ops text): **IDENTICAL** ✔ (md line 45 "byte-identical").
- C2 insert block = C1 insert (ops text): **IDENTICAL** ✔ (md line 171-173).
- Accessor sets isEmpty/size/member/lookup C1 = C2 = C3 (ops text): **IDENTICAL** ✔ (md lines 179-184, 215-218).
- C1 `m.lookup` vs C1 circuit `read`, and C3 `m.lookup` vs `read_absent`: **DIFFER at
  byte level** — accessor uses argument `key_0`, circuit uses `k_0`
  (`_descriptor_0.toValue(key_0)` vs `_descriptor_0.toValue(k_0)`). Shape/sequence is
  identical. The md's word "byte-identical" (line 148) is therefore inaccurate; the
  JSON's phrasing "identical op sequence to circuit read" is accurate. Minor wording
  issue only — no semantic impact.

## 5. Minor artifact imprecisions (no semantic impact)

1. `op-tables.json` `src`/`value_expr` fields claim "whitespace/newline normalization
   only", but 31 of them (28 `src`, 3 `value_expr`) additionally insert a space before
   the `]` that closes an idx `path` array, or remove the spaces around the argument of
   `newMap( new StateMap() )`. Verified content-identical modulo whitespace
   (whitespace-stripped equality holds for all 31; zero other text differences).
2. `op-tables.md`/`.json` block range for the C2 guard block is 154-170; the
   `queryLedgerState` call and its ops end at line 169 — line 170 is the JS
   `assert(…, 'key exists');` wrapper's closing argument. Convention choice, not an
   error; ops-level line refs are all exact.
3. md line 148 "byte-identical" (see §4).

## 6. s5 popeq result shape — THE ASKED FILE DOES NOT EXIST; NO POPEQ RESULT EXISTS FOR AN ABSENT-KEY READ

The ask: "Report the EXACT popeq result shape recorded for the absent-key read in
`scenarios/s5-c3-read-absent-fresh/transcript.json` (null vs a value cell)".

**Fact: `scenarios/s5-c3-read-absent-fresh/transcript.json` does not exist.** The
directory contains only `driver.mjs` and `gather.log` (verified with
`find scenarios -type f` and `ls`). The s5 driver
(`scenarios/s5-c3-read-absent-fresh/driver.mjs:21-32`) calls
`read_absent(k3=0x33*32)` on the empty C3 map, catches the throw, records the verbatim
abort, and exits 1 — it writes no transcript. `gather.log:4-9` records:

```
GATHER ABORTED VERBATIM:
CompactError: Error: expected a cell, received null
    at Module.queryLedgerState (.../compact-runtime/dist/circuit-context.js:145:19)
    at Contract._read_absent_0 (.../contracts/C3-absent-read/out/contract/index.js:205:53)
```

So the throw happens inside the circuit's own `queryLedgerState` (index.js:205 — the
`dup; idx(field); idx(key); popeq` map-read block) **before any transcript/proofData
exists**. Neither a null popeq result nor a value-cell popeq result is recorded — **no
popeq result of any shape exists for the absent-key read.**

Corroboration, all read this session:

- `scenarios/s6-c3-read-absent-other-seeded/transcript.json` (the only C3-absent-read
  transcript that exists) contains the **seed** circuit transcript (idx/push/push/ins/ins —
  matching shape (c) exactly, with the runtime-materialized values) and for
  `read_absent` only the marker string
  `"<ABORTED: CompactError: Error: expected a cell, received null — no transcript exists>"`.
- `scenarios/s2-c1-insert-read-present/transcript.json` shows, for contrast, the
  **present-key** C1 read popeq result — a value cell:
  `{"popeq":{"cached":false,"result":{"value":[[42]],"alignment":[{"tag":"atom","value":{"tag":"bytes","length":8}}]}}}` —
  and the transcript ops match the emitted JS op-for-op.
- `scenarios/s3-c2-guarded-insert-absent/gather.log:4` shows the member-check popeq
  (`cached:true`) result `{"value":[[]],"alignment":[… length 1]}` (boolean false) —
  consistent with claim (b).
- `scenarios/s5-s6-ABSENT-SEMANTICS.md` documents the same finding with four
  reproductions, including that the runtime cannot even represent a null-valued map
  entry (`StateMap.insert(key, newNull())` → `Error: missing field 'value'`).

**Emission-spec consequence:** any emission-spec claim that an absent-key map read
produces a transcript whose final popeq result is null-shaped (or default-valued) is
**falsified** for this stack (compactc 0.31.1 / language 0.23.0 / runtime 0.16.0): the
gather aborts client-side in `idx` handling before `popeq` is reached. The only honest
absent-read transcript shapes are: (i) none (abort), or (ii) the guard-first pattern
(C2) where a `'member'` popeq{cached:true} boolean cell is the recorded result.

## 7. Verifier artifacts (this review)

- `reviews/verify-op-tables.extract.mjs` — extraction script (balanced-span textual parse).
- `reviews/verify-op-tables.extraction.json` — machine-readable extraction (25 sites + iterator facts + descriptors).
- `reviews/verify-op-tables.diff.mjs` — diff/invariant/claims script.
- `reviews/verify-op-tables.diff.txt` — machine-readable diff result (778 fields, 0 problems, deviations classified).
- This report: `reviews/verify-op-tables.md`.

Note on my own tooling: my extractor's container heuristic prints C2's guard site
(L154) as `_insert_0(` because `_guarded_insert_0(` contains that substring; the site is
the first block of `_guarded_insert_0` (confirmed by reading C2 index.js:153-170). This
affects only a label in my console output, not any parsed content.
