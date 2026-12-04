# Lane M2b/accessors REPORT — ledger() map accessors (M2a REVIEW L2)

**Lane:** M2b (cell `accessors`) — add the compactc map accessors to the JS
`ledger()` surface. **Date:** 2026-10-05.
**Branch:** `integration/corpus-idiomatic-translation-20260917` (working tree).
**ACL used:** `src/midnight/midnight_js_package.ml` and this report dir —
nothing else. No git mutations, no docker, no network, no test execution,
no golden edits, no `test/test_midnight.ml` edits (the transcript cell is
its single writer this run).

## 1. Sources read (this session)

- `SCRATCH/midnight-membership-re-2026-10-04/analysis/op-tables.md` in
  full — esp. "Accessors for map `m`" (:115–154), the C1/C2/C3 accessor
  line refs, the shape-classification table (:224–231) and cross-cutting
  invariants (:242–248: `popeq` is `cached:true` for boolean/accessor
  results; every `idx` is `cached:false` with explicit `pushPath`; `dup`
  is always `n:0`; field index always the `Uint<8>` `0n` cell).
- `SCRATCH/midnight-membership-re-2026-10-04/lanes/M2a/REVIEW.md` —
  finding L2 (the recorded limitation this lane closes) and the M2a
  conventions the new code must match (`cabol-compact-executor:`
  conventions, `cellPathEntry`/`valuePathEntry` shapes, phase-2-style
  digest discipline).
- **Byte-captured compactc output read directly** (the fidelity oracle,
  not just the tables):
  `SCRATCH/midnight-membership-re-2026-10-04/contracts/C1-map-rw/out/contract/index.js`
  lines 232–356 — the auto-generated `ledger()` surface: `isEmpty`
  (:251–267), `size` (:273–285), `member` (:299–314), `lookup`
  (:328–345), `[Symbol.iterator]` (:347–353), including each method's
  arg-count `CompactError` and member's `typeError('member',
  'argument 1', …)` key check.
- **Harness runtime API verified by reading** (not assumed):
  `build/midnight-direct/executor/node_modules/@midnight-ntwrk/compact-runtime/package.json`
  → version **0.16.0** (same family as the capture's runtime 0.16.0);
  `…/onchain-runtime-v3/onchain-runtime-v3.d.ts` (3.1.1):
  `StateValue.asArray(): StateValue[]`, `.asMap(): StateMap|undefined`,
  `.asCell(): AlignedValue`, `StateMap.keys(): AlignedValue[]` (an Array —
  `.map` valid), `StateMap.get(AlignedValue): StateValue|undefined`, and
  the `Op<R>` union carrying `'eq'`, `'size'`, `'member'`,
  `{popeq:{cached,result}}`, `{dup}`, `{idx}`, `{push}`, `{ins}` — the
  exact vocabulary the accessor programs use.
- Current code: `src/midnight/midnight_js_package.ml` in full (ledger()
  getter at (pre-edit) :614–635, M2a's `mapInitProgram`/`mapReadProgram`/
  `mapInsertProgram`/`cellPathEntry`/`valuePathEntry`, the `strip_module_syntax`
  bundler at :853–883).

## 2. Changes (all inside `src/midnight/midnight_js_package.ml`)

### 2a. runner.mjs (embedded executor) — accessor op programs

- **Canonical accessor codecs** (:419–422): `mapCountType =
  new RT.CompactTypeUnsignedInteger(18446744073709551615n, 8)` and
  `mapPredicateType = RT.CompactTypeBoolean`.
- **`mapMemberProgram(cell, key, dkey, dcell)`** (:424–441): `dup{n:0}`;
  `idx{cached:false,pushPath:false,path:[value dcell fieldIdx]}`;
  `push{storage:false, Cell(dkey-encoded key)}`; `'member'`;
  `popeq{cached:true}` — C1 `member` verbatim (op-tables :299–314).
- **`mapSizeProgram(cell, dcell)`** (:443–459): `dup{n:0}`; `idx{path:[value
  field]}`; `'size'`; `popeq{cached:true}` — C1 `size` (:273–285).
- **`mapIsEmptyProgram(cell, dcell)`** (:461–486): size's program with
  `push{storage:false, Cell(Uint<64> 0n)}` + `'eq'` inserted before the
  popeq — C1 `isEmpty` (:251–267), where the captured zero cell is
  `_descriptor_1.toValue(0n)`.

### 2b. contract.mjs (embedded executor) — ledger() surface

- Import line gains the five new names (:643), kept **single-line** (see
  §4, self-caught bundler hazard).
- `ledger()` map branch (:706–766): for a cell whose descriptor
  `kind === 'map'`, the getter now returns compactc's accessor object —
  built once per `ledger()` call exactly like compactc's emitted
  `{ m: { … } }`, `enumerable` via the same `Object.defineProperty` shape
  as the scalar getters:
  - `isEmpty()` → `mapIsEmptyProgram` through `RT.queryLedgerState`,
    result `mapPredicateType.fromValue` (:723–729);
  - `size()` → `mapSizeProgram`, result `mapCountType.fromValue`
    (:731–737);
  - `member(k)` → key validated `checkValue(dkey, args[0], 'member',
    'argument 1', where)` (the captured who/what; `where` is
    `ledger cell N` — the established no-`.compact`-line-numbers
    convention), then `mapMemberProgram`, result
    `mapPredicateType.fromValue` (:739–747);
  - `[Symbol.iterator]()` (compactc's "iter") → **zero transcript ops**:
    `state.asArray()[cell.index]`, then
    `self.asMap().keys().map(key => [dkey.rt.fromValue(key.value),
    dvalue.rt.fromValue(self.asMap().get(key).asCell().value)])
    [Symbol.iterator]()` — compactc's C1 iter verbatim (:347–353) with
    `cell.index` generalized the same way `readProgram`/`writeProgram`
    already do (:749–761);
  - every method carries compactc's exact arg-count guard (captured bare
    message shape `` `isEmpty: expected 0 arguments, received ${n}` ``
    etc.; iter's says `iter:` per the capture).
  Scalar cells fall through to the unchanged scalar getter; the
  fail-closed map codec in descriptors.mjs is no longer reachable from
  `ledger()` (M2a L2 closed).

### 2c. descriptors.mjs (embedded executor) — comment-only

- The map arm's "touched ONLY through the query-map-read/query-map-insert
  op programs (Lane M2a)" claim now reads "… (Lane M2a) and the ledger()
  map accessors (Lane M2b)" (:50–54). Behavior unchanged; the claim stays
  true.

### 2d. Digests

Header comment updated (:25–30) with the sha256 of each embedded literal
(`python3` `hashlib`, cross-checked with `shasum -a 256` on independently
extracted literal files — both methods agreed):

- **descriptors.mjs:** `5720b3c61c83142c93937a7401f011f646afb68a6a3a1009d00a2c5cc59d8ed9`
- **runner.mjs:** `af4e9e7849bf2322a4f30516f410b78be0dd01f0ec8d8bf653bf0409dcf45ed4`
- **contract.mjs:** `e8e56e390aa050dbd6c27e3b1c2de21994f8574968094e118a506acd406f23de`

Per the ask's division of labor, the header comment only;
`executor_source_digests` (the OCaml list in the same file) and
`midnight_package_executor_pins` (test) are **deliberately left at the
M2a values** for the phase-2 cell to apply (verified untouched by regex
re-read after all edits).

## 3. Fidelity notes and judgment calls (all documented in code comments)

1. **size/isEmpty decodes ride canonical codecs, not the value
   descriptor.** The C1 capture decodes `size` via `_descriptor_1.fromValue`
   and compares isEmpty against `_descriptor_1.toValue(0n)` — `_descriptor_1`
   is `Uint<64>`, which in C1 is *also* the map's value type, so the capture
   cannot distinguish "value-typed" from "count-typed". A count is never
   value-typed (a `Map<K, Bytes<32>>.size()` still returns a `Uint<64>`), so
   the canonical `mapCountType`/`mapPredicateType` are capture-exact for C1
   and correct for every other value type.
2. **"iter" is `[Symbol.iterator]`.** compactc's iter is the
   `[Symbol.iterator]` method (op-tables :152–154; C1 :347–353);
   replicating compactc means that property, not a plain `iter` alias.
   Zero transcript ops, direct `state.asArray()[cell.index]` read, as
   captured.
3. **`lookup` is NOT exposed.** compactc's accessor surface also has
   `lookup` (C1 :328–345), but the ask's surface names exactly
   member/size/isEmpty/iter, matching M2a L2's list. Recorded here as the
   one deliberate surface gap; trivially addable later (it is
   `mapReadProgram` + `dvalue.rt.fromValue`, i.e. the query-map-read
   program).
4. **Arg-count guards replicated verbatim**, including their bare
   (unprefixed) `CompactError` message shape — they are captured compactc
   surface bytes, not executor diagnostics.
5. **Accessor object identity** matches compactc: built once per
   `ledger()` call (its `get` returns the same object), not per access.

## 4. Self-caught hazard fixed in-lane

My first contract.mjs edit formatted the runner import multi-line. The
bundler `strip_module_syntax` drops imports **by line prefix**
(midnight_js_package.ml:864: `starts_with ~prefix:"import "`), so the
continuation lines would have been silently kept in the bundled
`contract/index.js` as bare `mapCountType,` lines — a corruption that
would only have surfaced as a phase-2 package-golden byte mismatch.
Reverted to the single-line import convention (:643) and verified
statically (below).

## 5. Verification (all commands run this session)

| Check | Command | Result |
|---|---|---|
| Build (the ask's check) | `direnv exec . dune build -j 1 --build-dir _build-m2b2 src/midnight/` | exit 0, run twice (after initial edit and after the import fix); the only warnings are the pre-existing menhir shift/reduce + never-reduced warnings from `src/parser/parser.mly` (cold dep build); nothing from `src/midnight` |
| Digest computation | `python3` `hashlib.sha256` over each extracted `{|…|}` literal (first-`\|\}`-terminated, same rule as the OCaml lexer) | the three values in §2d; all three differ from the pinned M2a values |
| Digest cross-check | `shasum -a 256 /tmp/m2b2-executor_*.literal` on independently extracted literal files | identical to the hashlib values |
| Header consistency | python re-read of the final file: header pins vs recomputed literals | 3× MATCH |
| Pin-list discipline | python regex over the final file | `executor_source_digests` still carries the three M2a values (phase-2 applies) |
| Bundler shape (static) | python simulation of `strip_module_syntax` over the three final literals | no import/export residue in any bundle; runner bundle contains all three program builders + `'member'`/`'size'`/`'eq'` + `popeq{cached:true}`; contract bundle contains the four accessor methods, the direct-state iter, and the three program call sites |

**Not run — deferred by the ask:** no test execution of any kind (no test
binary, no dune runtest/@runtest) and **no golden regeneration**. The
phase-2 transcript cell/script owns: applying the §2d digests to
`executor_source_digests` and `midnight_package_executor_pins`,
regenerating the two `package.index.js.golden` +
`package.contract-info.minor1.json.golden` files (their `index.js` bytes
WILL change — new accessor code in the bundled sources — plus the forced
`executorDigestSha256` bump in contract-info; `execIrDigestSha256` is
unaffected), and running/executing whatever suite exercises the accessors
(the runtime behaviors of `'size'`/`'member'`/`'eq'` and the direct-state
iter have NOT been executed in this lane; they are capture- and
.d.ts-verified, not runtime-verified here).

## 6. Expected phase-2 fallout (so it is not mistaken for a defect)

- Suite 611 (`midnight-js package emitted`) and the digest-pin asserts
  will FAIL until the §2d digests are applied to the module list and test
  pins — by construction of this lane's split.
- Both `package.index.js.golden` files change (bundled runner/contract
  sources grow the accessor code; descriptors grows two comment lines).
- The pre-existing paren "imbalance" in the runner literal (close-count
  one higher than open-count, from a `)` in prose) is unchanged from HEAD
  (verified: HEAD's runner literal has the same 241/242 counts) and is
  textual, not structural.

## 7. Not done / out of scope

- `lookup` accessor (§3.3) — outside the ask's named surface.
- Any executor-side step kinds, emitter changes, or fixture work — the
  accessors are a `ledger()`-surface feature only; no exec-IR step
  consumes them.
- Suite/test authorship — transcript cell's lane.
