# R4PI — positional I/O census class: ship-or-record lane report

lane: R4PI (positional-io-access, one cross-language class lane on the R3
X-R pattern; RESIDUAL-CLOSURE-2026-10-05 stage R4 census-class wave)
worktree: `/Users/angerman/Projects/zw3rk/cabol-r4pi-res01`, branch
`family/r4pi-res01`, base `e582c2e00` (controller HEAD at dispatch,
includes the census-class gate fixes).
binding method: `work-orders/COMMON-LAWS.md`; WO
`work-orders/WO-R4C-PI.md`; goal §0.4 (terminal = shipped in the
languages where a carrier exists per GAP-ANALYSIS §2 registers, or
closed by recorded posture).

## 1. Summary

**Outcome: recorded-posture — the class's sanctioned carriers all exist
and are register-documented; no language's register sanctions a new
positional surface form, so nothing new ships. The lane's work was (a)
the faithful class census (77 IN bullets / 65 rows / 29 units after
hand adjudication; 13 disclosed-corner EDGE bullets; 29 named
exclusions + mesh families), (b) value-level re-verification of the one
landed carrier the class has — cabol's runtime-indexed positional
probes `value-of-nth-{input,output}-asset` (CBL-31/32, VC lane,
gap-closure-2026-10-03) — now pinned at every index through the full
pipeline + reference CEK with concrete accept values and fail-closed
faults (3 new OUnit cases in `test/test_call_cps.ml`), and (c) six
stale cabol LIMITATIONS bullets (5 units) that still name the retired
"compile-time-literal-only index" blocker re-expressed to name the
landed carrier with the standing residual held under its owning class,
each with a `## R4PI provenance` note. Zero artifact bytes, zero
ledger/registry bytes, zero register bytes moved.**

Per-language terminal state:

| language | carrier for the class | verdict |
|---|---|---|
| cabol | runtime-indexed positional value reads `value-of-nth-{input,output}-asset` (CBL-31/32) + compile-time-literal `value-of-{input,output}-asset` + ordinal censuses (`count-tx-{inputs,outputs}-at-script[-with-asset]`, `count-{input,output,mint}-assets`) | **capability present** (verified value-level this session); remaining class bullets name the non-value probe family (address/datum at a runtime index), tx-level redeemers exposure, Data-list positional read + list-length intrinsic, positional map access — recorded (CBL-25/28) |
| karda | none (fold-style KRD-20 views; index-at-depth is a TxInfo checked view only, KRD-06) | recorded (KRD-15(5)/(6), KRD-13) — 9 recorded-gap rows' terminal notes verified naming their positional blockers |
| cardalog | none (relation families only; CLG-15: no positional `nth0/3`/`list.at` Horn spelling) | recorded |
| pascard | none (flat forms; PAS-15(6) iteration/positional access) | recorded |
| adabasic | none (flat forms; ABA-13/ABA-20/ABA-08) | recorded |

The gap-closure VC lane had already recorded the same shape for cabol
(`gap-closure-2026-10-03/lanes/VC-REPORT.md` §5: positional-io-access
"narrowed to near-retirement … Remaining in the class: positional
access to non-value TxOut fields (address, datum) at runtime indices —
a different probe family"); this lane's census confirms the corpus now
sits exactly there, and the six bullets that predated the VC landing
are re-expressed.

## 2. Census (what was actually run)

1. **Seed gate** — `scripts/test/family/gap_census.py`'s
   `positional-io-access` patterns over all 154 `LIMITATIONS.md`
   (8122 bullets; extraction via the script's own `bullets_by_language`):
   **40 seed hits** (cabol 8, pascard 5, adabasic 2, karda 11, cardalog
   14).
2. **Hand adjudication of the seed 40** under the stated subject test:
   *IN* iff the bullet names, as a blocked/absent/dropped/re-expressed
   shape, an indexed access over tx-level or ledger collections
   addressed by POSITION (nth input/output, `list.at`/`!!`/`xs[i]`/
   phead+pdrop, index-equality addressing, positional map-entry reads)
   — the goal's "nth input, output position writes, ordinal probes"
   shapes; multi-blocker bullets count once. **34 IN / 6 OUT** (named
   in §3).
3. **Verification net** (census-finding instrument, wider positional
   vocabulary: `list.at`, `!!`, `nth`, subscripts, `per-input`/
   `per-output`, `first-*`, index-at-depth, positional(ly), redeemers[,
   `inputs[0]`): 199 candidates total. Adjudicated additions to the
   class list under the same rule: +40 IN bullets (2 new rows:
   CU-104/cabol, CU-020/cabol — the stale-literal sharpen targets — and
   the mesh-edge IN rows of §3), +13 EDGE, +23 named OUT. A second
   widening sweep (own-input/one-shot/count vocabulary) was run to
   exhaustion and **frozen without absorption**: its additions are
   dominated by three families other classes own — own-input-by-out-ref
   identity lookups (credential/reference-input mesh, ~15 bullets),
   per-input folds/scans (list-traversal mesh, ~10), datum wire-ABI
   positions + parameter-relocation bullets (~10) — recorded here as
   the mesh-edge census finding, not adjudicated row-by-row. The class
   pervades the corpus well beyond the seed (the 2026-10-02 census's
   101 count sat between the seed's 40 and the net's saturation), and
   every seeded sibling lane faces the same boundary; the rule above is
   this lane's stated cut.

**Frozen class list: 77 IN bullets / 65 rows / 29 units** (cabol 16
bullets/12 rows, cardalog 24/21, karda 17/14, pascard 15/13, adabasic
5/5); **9 recorded-gap rows** (all karda: CU-043, CU-052, CU-083,
CU-084, CU-085, CU-087, CU-115, CU-161, CU-230 — every one carries a
terminal note that names its positional blocker: verified bullet-by-
bullet this session); **56 accepted rows**; 13 EDGE bullets
(disclosed positional-read semantics on terminal re-expressions —
sharp, no action); 29 named OUT exclusions. Full per-row dispositions:
`R4PI-dispositions.json` (65 objects, `unit_id`/`artifact`/
`disposition`/`note`/`provenance`).

### Named exclusions (seed OUT, 6)

| bullet | owner of the blocker |
|---|---|
| pascard CU-028 "Win redeemer payload (oracle input index) dropped" | redeemer-payload-binding (constructor payloads); index is payload data |
| cardalog CU-028 "oracleOut (reference-input index) unreachable" | redeemer-payload-binding (tag-only decode) |
| adabasic CU-037 "sha3_256(concat(tx id, decimal output index))" | bytestring-ops (hash/concat/int-to-string); index is an ingredient |
| karda CU-062 "redeeemer-carried input index — a reference the combinator ignores" | redeemer-payload/combinator; sibling net bullet carries the positional record |
| karda CU-203 "policy parameters (TX_ID, output index, …)" ×2 | script-parameterization/KRD-12 (identity values); index is instance data |

### EDGE bullets (13 — positional-read semantics disclosed on terminal rows)

cabol CU-083 ×2 (map-iteration re-expression; negative-index authored
guards), cabol CU-115 ×2 (weakened positionality; negative-index
fail-closed deviation), cabol CU-118 (indexed selection stood in by the
==1 census — stronger), cabol CU-161 (phead-error posture equivalence),
cabol CU-163 ×3 (pgetLovelace first-entry corner; punsafeCoerce
positional reads — strengthening; SIGNATORY(1) empty-list verdict).

## 3. Mesh edges (recorded, not owned)

- **redeemer-payload-binding** — bullets where an index is carried as
  payload data with the payload binding itself the named blocker
  (pascard/cardalog CU-028, pascard CU-052/061, cardalog CU-118).
- **reference-input-access** — CU-044/CU-045 cardalog (positional
  reference lookup named; the RI lane owns the reference-input exposure
  half).
- **list-traversal** — per-input folds/scans/walks (for-each semantics)
  and the CU-012/CU-116/CU-128/CU-225 family.
- **credential-identity-equality** — own-input-by-out-ref lookups
  (CU-001/024/026/030/037/038/050/064/081/094/110/164/211 and karda
  CU-211; position is never the addressing key).
- **map-operations** — dict-subscript KeyError semantics (karda CU-104,
  cabol CU-115 mint-key), positional map access inside CU-163.
- **bytestring-ops** — index consumed inside a hash/concat/slice
  derivation (adabasic CU-037, cardalog CU-045 license gate's byte
  half).
- **script-parameterization** — output index as instance data (karda
  CU-203/212, pascard CU-138/147/154).
- **non-spending-purposes** — constructor-field positional traversal
  inside certifying/voting contexts (karda CU-166).

## 4. Per-language outcomes and value-level evidence

### cabol — capability present (no new surface; carrier re-verified)

No new form ships: the register's carriers cover every sanctioned
shape, and the remaining class forms (non-value TxOut fields at runtime
indexes, redeemers exposure, Data-list positional read, positional map
access, list-length intrinsic) are CBL-25/CBL-28 records whose carrier
design is future-campaign work (WO SUBSTRATE clause). Evidence that the
carrier carries the class's expressible kernel, all run this session:

1. Existing suite (reused evidence, re-run):
   `DUNE_CACHE=enabled direnv exec . ./_build/default/test/test_call_cps.exe -runner sequential`
   → `Ran: 255 tests in: 1.09 seconds. OK` — includes the VC lane's
   `test_vc_nth_{input,output}_asset_runtime_index_cps` (lowered-form
   pins: `fix` walker, `PSub` decrement, exact fail-closed `TError`
   messages `value-of-nth-{input,output}-asset: {input,output} index
   out of range`, `PUnMapData` value decode, `PEqualsData` key compare)
   and `test_vc_compile_value_of_nth_{input,output}_asset` (end-to-end
   `compile_from_cps`, unbounded + bounded).
2. New concrete-case evaluation (this lane,
   `test/test_call_cps.ml` `test_pi_nth_*`, 3 cases; commit `c25e3ef7f`):
   datum-carried runtime index (the CBL-32 scenario) over chain-shaped
   TxInInfo/TxOut lists with Map Values, through the full pipeline +
   in-tree reference CEK:

```
$ DUNE_CACHE=enabled direnv exec . ./_build/default/test/test_call_cps.exe -runner sequential -only-test "CALL Statement CPS Tests:141:test_pi_nth_output_asset_concrete_value" -only-test "CALL Statement CPS Tests:142:test_pi_nth_output_asset_fail_closed" -only-test "CALL Statement CPS Tests:143:test_pi_nth_input_asset_concrete_value" -only-test "CALL Statement CPS Tests:126:test_vc_nth_input_asset_runtime_index_cps" -only-test "CALL Statement CPS Tests:127:test_vc_nth_output_asset_runtime_index_cps" -only-test "CALL Statement CPS Tests:139:test_vc_compile_value_of_nth_input_asset" -only-test "CALL Statement CPS Tests:140:test_vc_compile_value_of_nth_output_asset"
Ran: 255 tests in: 0.08 seconds.
OK: Cases: 255 Skip: 248
```

   - `test_pi_nth_output_asset_concrete_value` — outputs
     `[1000000; 4200000]`, datum index 1 halts on exactly `4200000`,
     index 0 on exactly `1000000` (positional selectivity at value
     level).
   - `test_pi_nth_output_asset_fail_closed` — index 2 (past end) and
     index -1 each fault (`Failure`); the probe never substitutes 0 for
     an absent position (CBL-32 DON'T).
   - `test_pi_nth_input_asset_concrete_value` — inputs side through the
     TxInInfo wrapper (`Constr 0 [TxOutRef, TxOut]`), index 0 halts on
     exactly `7000000`.

### karda / cardalog / pascard / adabasic — recorded posture

Each register's locked surface does not sanction positional surface
forms (KRD-13 "dossier and retired syntax are not surface" + KRD-15(5)
/(6) + KRD-06 checked-views-only; CLG-15; PAS-15(6)/(8); ABA-13/20/08),
and the goal's §0.4 terminal law ships only "in the languages where a
carrier exists (per the GAP-ANALYSIS §2 registers)". No carrier exists
in these four registers; inventing one is exactly what their
record-never-invent laws forbid. The 9 karda recorded-gap rows'
terminal notes name their positional blockers (verified bullet-by-
bullet this session — e.g. CU-230 "No positional list indexing (setup
!! 0 …); index-at-depth is a TxInfo checked view only (KRD-06)", CU-087
"Positional list.at + expect Some lookups are unattested on the locked
surface"); no note refresh was needed — R4P2K/R4P3/R1 already
sharpened them. Accepted rows' bullets already name the exact missing
form + register row; no re-expression is possible this wave
(accepted-row artifacts are byte-frozen, goal §0.7).

## 5. Corpus changes (with provenance)

Six bullets in five units' `LIMITATIONS.md` (cabol sections only),
each a one-line in-place re-expression tagged `R4PI 2026-10-13`; each
unit's `VERIFICATION.md` gained a `## R4PI provenance` note; **no
artifact bytes moved** (all five rows are accepted; goal §0.7):

| unit | bullet | change |
|---|---|---|
| CU-059 | "find_node_by_signature … arm 3's runtime output index … unrenderable (value-of-output-asset N is a compile-time literal)" | names `value-of-nth-output-asset` (CBL-31/32) as the covering carrier; census restatement stands as history |
| CU-059 | "auth_by_nft … no per-input policy-existence probes" | per-input existence now probe-readable at runtime indexes; leg still fails closed (address reads / value-map decomposition remain) |
| CU-103 | "License gate … redeemer-driven input index (value-of-input-asset N is integer-literal-only …)" | index leg no longer a blocker; gate fails closed as a whole (inner-map + slice/big-endian remainder) |
| CU-127 | "Leg 2 … has no runtime input index on this surface" | index no longer missing; accepted fail-open restatement stands as history |
| CU-104 | "Per-input exact-1 probe … requires an integer literal index" | index operand no longer literal-only; quantification still unexpressible (no input-count intrinsic, CBL-25) |
| CU-020 | "Product output's NFT leg … per-output probe addresses an output by compile-time integer-literal index" | runtime-index reads exist; still unexpressible (no carrier returns an output's index) |

## 6. Gates

- **Fixture pins** (before / after, identical):
```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```
- **Five route exits** — before AND after (identical): `dune exec --
  cabol parse family_vesting_claim.cabol` 0, `pascard parse …pascard` 0,
  `adabasic parse …abas` 0, `karda check …karda` 0, `cardalog check
  …clog` 0.
- **Failure-set gate** (real tails):
```
$ DUNE_CACHE=enabled direnv exec . dune build -j 1        # exit 0
$ DUNE_CACHE=enabled direnv exec . dune test -j 1 --force # exit 1 (base failures + flakes)
```
  Capture: 12 FAILED suite blocks. **17 of the 18 base signatures
  reproduce** (a4g-fc05-residual:12, adabasic-installed-api:{0,1,8},
  constant provenance:{6,7}, CPS producer seams:{0,1,10,11,12,13},
  flagship-envelope:5, lsp_compile_helper:5,
  pascard-pc03-installed-api:0, test_blaster_theorem_keywords:2,
  threshold-v2:15); `reg-c07-lexer-columns:15` did NOT reproduce in
  this environment (absence, not a violation — the gate demands no NEW
  signature). Two NEW names appeared and were **discriminated as
  load flakes by isolated reruns** (one rerun discriminates; the
  1-second route subprocess wall clock is the mechanism — cf. the
  reg-c07 environment ruling):
  - `driver-d2:{8,11,12,13,14,15,16,17,18,36}` — all
    `expected: … but got: route-timeout`; isolated
    `dune build -j 1 '@test/family_driver/runtest' --force` failed once
    on :18 then passed **3× consecutively** (`OK`, 50 cases).
  - `Equivalence Tests:4` (QCheck vesting equivalence) — isolated
    `dune build -j 1 '@test/equivalence/runtest' --force` →
    `Ran: 15 tests in: 21.69 seconds. OK`, exit 0.
  A stray `Unexpected token` stderr near the capture's end belongs to
  the midnight-product CLI's expected-diagnostics echo (its suites
  report `OK`; no oUnit failure carries it). **Verdict: 0 NEW
  persistent signatures.**
- **Route sweeps** (the lane touches corpus rows of all five
  languages, so all five):
```
$ python3 scripts/test/family/route_sweep.py --langs all --out /tmp/r4pi-sweep.jsonl
sweep: 770 rows  HOLD 770  IMPROVE 0  REGRESS 0
  adabasic  HOLD 154  IMPROVE   0  REGRESS   0
  cabol     HOLD 154  IMPROVE   0  REGRESS   0
  cardalog  HOLD 154  IMPROVE   0  REGRESS   0
  karda     HOLD 154  IMPROVE   0  REGRESS   0
  pascard   HOLD 154  IMPROVE   0  REGRESS   0
```
  **0 REGRESS.**

## 7. Semantics table (no new form — the verified carrier)

| Form (existing, CBL-31/32) | Lowering | Concrete semantics (value-level, this session) |
|---|---|---|
| `CALL "value-of-nth-input-asset" USING i policy name RETURNING v` | `fix` walker over `txInfo.inputs` decrementing i (`PEq`/`PSub`), per element the TxInInfo wrapper decode (`Constr 0 [TxOutRef, TxOut]`) then the bounds-aware `(policy,name)` lookup in the element's Map Value | datum-carried i=0 over a 1-element input list halts on exactly the element's lovelace (7000000); empty policy/name literals walk the `("","")` ADA key; out-of-range/negative faults (TError pinned) |
| `CALL "value-of-nth-output-asset" USING i policy name RETURNING v` | outputs-side mirror over `txInfo.outputs` (TxOut = `Constr 0 [address; value; datum; refScript]`) | datum-carried i selects exactly one of `[1000000; 4200000]` (i=0 → 1000000, i=1 → 4200000); i=2 and i=-1 fault; never a 0 substitution |

## 8. Uncertainties / findings

1. **Census boundary judgment (disclosed, not hidden).** The class's
   vocabulary saturates the corpus; the seed (40) and the 2026-10-02
   census (101) bracket the honest derivation. This lane states its cut
   explicitly (§2) and records the non-absorbed families (§3) so a
   reviewer can re-cut. The 9 recorded-gap rows and the 6 sharpened
   bullets are invariant to any reasonable re-cut (they are the
   class-defining bullets); a wider cut would only add accepted rows
   whose bullets are already sharp under their owning registers.
2. **No flips.** No row's disposition changed; the dispositions JSON
   records terminal states with refreshed/sharpened notes where this
   lane touched bullets. The "flips carry --verify-able route evidence"
   clause has no instances — there is no new form to re-express
   accepted artifacts with (byte-frozen this wave), and the recorded-gap
   rows' blockers (karda redeemers/positional views) are not unblocked
   by anything this wave landed.
3. **Evaluator scope.** The in-tree reference CEK (`Eval_reference`)
   is the same harness the MC/TC call-probe tests use; it is an
   in-tree reference, not a Plutus-conformance claim (BE-009). The
   concrete-value pins are exact integers at fixed indexes, so the
   positional semantics (not evaluator quirks) are what's asserted.
4. **CU-083 karda / CU-085 karda notes are R4P3-authored** (the
   callbacks lane) — this lane verified they name the positional fetch
   protocol as part of their blockers and left them byte-identical (no
   note refresh needed; avoiding a same-day note collision with a
   sibling lane's terminal text).

## 9. REGISTER PROPOSAL

Numbering continues the tails at this base (CBL-41 / PAS-26 / ABA-36 /
KRD-29 / CLG-28); the controller owns final numbers. These rows record
each register's positional-I/O posture so the next wave can cite them
instead of re-deriving; they sanction nothing new.

**CBL-42 — Positional I/O: runtime-indexed value reads are carried;
everything else positional is recorded.** DO: read the i-th side
element's asset quantity at any runtime index with
`CALL "value-of-nth-input-asset" USING <idx-operand> <policy> <name>
RETURNING WS-N.` (outputs-side mirror `value-of-nth-output-asset`),
guarding a datum-supplied index with a count probe first (CBL-32);
empty-string policy AND name literals read the element's lovelace.
These carry the class's expressible kernel: an exact-index element read
with fail-closed range behavior. DON'T: read a non-value TxOut field
(address, datum) at a runtime index, index the tx-level redeemers
list, or walk a Data list by position — no probe family exists
(CBL-25); record the gap instead of inventing a CALL name.

```cobol
       PROCEDURE DIVISION.
           MAIN.
               CALL "count-tx-inputs-at-script"
                    USING POOL-SCRIPT
                    RETURNING WS-COUNT.
               IF WS-COUNT IS LESS THAN WS-REQUESTED-INDEX
                  REJECT BECAUSE "requested input index out of range"
               END-IF.
               CALL "value-of-nth-input-asset"
                    USING WS-REQUESTED-INDEX POOL-POLICY POOL-NAME
                    RETURNING WS-AMOUNT.
               IF WS-AMOUNT IS LESS THAN 1
                  REJECT BECAUSE "pool input lacks the pool token"
               END-IF.
               ACCEPT.
```

DON'T counter-example: `CALL "address-of-nth-output" USING WS-I
RETURNING WS-ADDR.` — the name does not exist; the address read at a
runtime index is the recorded residual.

**PAS-27 — Positional I/O posture: flat forms only; indexed access is
a record.** DO: express presence/quantity policies through the flat
predicates (`ValuePaidToAtLeast`, `MintsExactlyOne`, `AuthoritySpent`)
and never address inputs/outputs by position — there is no list.at/!!
/indexed read on the locked surface (PAS-15(6)/(8)). DON'T: spell
`outputs[index]`, an `i`-th input probe, or an expect-Some positional
lookup — record the leg (PAS-19) naming the position it needed.

**ABA-37 — Positional I/O posture: no indexed context access.** DO:
bind the actually-spent UTxO through `SPENDING CONTEXT` and state
membership/count policies through the sanctioned projections
(`Ctx.Signers`, `Ctx.ValidityStart`); per-output/per-input legs are
recorded gaps (ABA-13/ABA-20/ABA-08). DON'T: subscript a context
collection or read `output[N]` — no such form exists on the locked
surface; the CASE-ELSE fail-closed shape is the honest rendering.

**KRD-30 — Positional I/O posture: index-at-depth is a TxInfo checked
view only.** DO: read ledger facts through the sanctioned checked views
(KRD-06/KRD-20) and count idioms (KRD-08); a positional read
(`list.at`, `!!`, `inputs[i]`, redeemers-by-index) has no locked
spelling — keep the source's fetch protocol as contract prose (KRD-17)
naming the position. DON'T: extend the view vocabulary with positional
keys (`tx[`inputs; 0]` refuses — unknown-key law, KRD-06) or guess a
redeemers view (KRD-15(6)).

**CLG-29 — Positional I/O posture: no positional Horn spelling.** DO:
state positional source logic as fail-closed clause absence (CLG-17)
naming the positional form in the recorded gap; the locked relation
families expose no `nth0/3`, no `safe_list_at`, no indexed context
access (CLG-15). DON'T: introduce a positional relation
(`transaction_input_at/3` is unattested) or decode a redeemer-carried
index against a list — tag facts record the constructor, never the
position.

## 10. Checks run for this report

All in this session, at this HEAD (commits `c25e3ef7f`, `4a30fc49b` +
this report): fixture `shasum -a 256` before/after (§6), the five route
exits before/after (§6), `dune build -j 1` (exit 0), the forced
full-suite capture + the two isolated discrimination reruns (§6), the
770-row five-language route sweep (§6), the 255-test call-cps suite
run, and the 7-test nth-only run (§4). The census extractor and the
adjudication table (§2) are re-runnable from the stated seed patterns
and rule over `gap_census.py`'s own bullet extraction.

## 11. Re-base 2026-10-13 onto the explicit-purpose landing (`a0cb5da33`)

Per the steering law (no lane merge on old-base gates), the lane branch
`family/r4pi-res01` merged `a0cb5da33` (the explicit-purpose landing:
CABOL purpose paragraphs PURP001-6 + TAG-word groups + the 154-corpus
migration; the PasCard ep_* compiler with the state machine deleted;
cardalog locked modules compiling; the new cabol fixture pin) as a
two-parent merge commit (`f0988e248`, parents `4cd0b2c40` + `a0cb5da33`)
and re-ran every gate on the merged tree.

**Conflicts: zero text conflicts.** The only file changed on both sides
was `test/test_call_cps.ml`, and the edits sit in disjoint regions, so
git auto-merged; verified both sides present post-merge: this lane's 3
`test_pi_nth_*` cases and suite entries, and upstream's `TAG SPENDING`
migration + `SCRIPT-PURPOSE.` paragraphs + the new
`test_sp_samples_pass_purpose_validation` case. This lane authored no
`.cabol` bytes; the five units whose `LIMITATIONS.md`/`VERIFICATION.md`
it edited (CU-020/059/103/104/127) took upstream's artifact migration
cleanly (a `SCRIPT-PURPOSE.` paragraph after the header comment and the
purpose-position TAG word — `TAG SPENDING`/`TAG MINTING`; datum
children keep `TAG 0`).

**Lane-artifact migration check:** this lane's own authored text (the
six R4PI 2026-10-13 sharpened bullets, the provenance notes, §5's
table, `R4PI-dispositions.json`, this report) names no TAG-number or
purpose-less form, and the `pi_nth_program` test source this lane added
was already authored in the new style (`SCRIPT-PURPOSE. SPENDING.`,
FILLER items per unread field, no numeric purpose TAG) — no
re-expression was needed anywhere.

**Drift observed, not this lane's text (recorded for the owning
lanes/reviewer, left byte-identical):** CU-020's pre-existing
`LIMITATIONS.md` bullet still says "reject at the MINTING-INFO TAG 0
boundary decode" and pins "artifact:186 / was artifact:163" — the
migration added exactly one line above that position (first
`USAGE DATA TAG` line: 186 pre-merge → 187 post-merge) and the
artifact now spells `TAG MINTING`.

**Gates on the merged tree (all re-run here):**

- `DUNE_CACHE=enabled direnv exec . dune build -j 1`: first pass
  FAILED on stale `_build` state (`Cabol_pascard.Product_compile` alias
  missing at `src/pascard/pascard_main.ml:124` — `src/pascard/` is
  byte-identical to `a0cb5da33`); after clearing the stale pascard
  build dirs (`rm -rf _build/default/src/pascard
  _build/install/default/lib/cabol_pascard _build/default/test/pascard`)
  the build exits 0. No source bytes changed.
- Failure-set gate `DUNE_CACHE=enabled direnv exec . dune test -j 1
  --force`: exit 1 (base failures + flakes, as at the pre-merge
  capture). **13 of the 18 base signatures reproduce** (a4g-fc05-residual:12,
  constant provenance:{6,7}, CPS producer seams:{0,1,10-13},
  flagship-envelope:5, lsp_compile_helper:5,
  test_blaster_theorem_keywords:2, threshold-v2:15). **5 absent**
  (absence, not violation): adabasic-installed-api:{0,1,8} and
  pascard-pc03-installed-api:0 — those suites were reworked/re-pinned
  upstream by the ep-adabasic/ep-pascard lanes — and
  reg-c07-lexer-columns:15 (the recorded environment class). **36 NEW
  raw signatures, all the known driver route-timeout flake class**
  (driver-d2:{33 cases}, driver-d3:{3}; every case carries the pinned
  mechanism "route exceeded 1.000 seconds"): under host load 30-68
  (sibling census lanes gating concurrently) isolated
  `@test/family_driver/runtest` reruns failed on exactly one random d2
  case each (d2:4, then d2:3) with d3 27/27 OK; once contention
  dropped (load 9), **driver-d2 passed 3× consecutively**
  (50/50 OK, 16.2/16.1/15.7 s) and driver-d3 27/27 OK — **0 NEW
  persistent signatures**. This lane's home suite `test_call_cps` (now
  256 cases: 255 + upstream's purpose-validation case) runs OK, exit 0.
- Route sweep `python3 scripts/test/family/route_sweep.py --langs all
  --out …/sweep-r4pi-rebase-merge.jsonl`: **770 rows, HOLD 770,
  IMPROVE 0, REGRESS 0**, exit 0 — identical to the pre-merge sweep.
- Fixture pins: **5/5 byte-exact** against `lane-merge.sh`, with cabol
  now the NEW landed pin `8d249a7e6ba3f89254539fdb643c9450851fdf458ae34a1efb48cd357ce84af5`
  (the landed fixture states its purpose:
  `SCRIPT-PURPOSE. SPENDING.` + `TAG SPENDING`); the other four pins
  unchanged. **Five route exits all 0** on the landed fixture
  (`cabol parse`/`pascard parse`/`adabasic parse`/`karda check`/
  `cardalog check`, installed binaries).
