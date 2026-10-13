# R4RI — reference-input census class: lane report

lane: R4RI (reference-input access, RESIDUAL-CLOSURE-2026-10-05 stage R4
census-class wave) · worktree `/Users/angerman/Projects/zw3rk/cabol-r4ri-res01`,
branch `family/r4ri-res01`, base `e582c2e00` (controller HEAD at dispatch).
WO `work-orders/WO-R4C-RI.md`; common laws `work-orders/COMMON-LAWS.md`;
goal `RESIDUAL-CLOSURE-2026-10-05.goal` §SS0.4 item 4 ("reference-input
access (126) … Terminal = shipped in the languages where a carrier exists
or closed by recorded posture").

Commits (this branch, in order): `a8f8f5506` (cabol census probes),
`f04a401be` (karda `reference_inputs` views), `033e3706f` (karda
reference-side fold), `57d40682a` (26-unit corpus records), plus the
report/dispositions commit at HEAD.

## 1. Summary

**Outcome: the class closed ship-or-record in all five languages —
cabol and karda SHIPPED the missing census forms (presence/count over
the reference-input set for cabol; the full presence/count/fold triad
as a new karda checked-view domain), pascard, adabasic, and cardalog
RECORDED with the exact missing form + unblocking condition per their
own registers (grounded in the ACL/substrate state, §4). Corpus: 135
class bullets across 26 units (§2) now carry a per-unit
`## R4RI reference-input census record` section (pure append, 52
files, zero artifact bytes); 7 flippable karda ledger rows carry the
R4RI note refresh in `R4RI-dispositions.json` (recorded-gap →
recorded-gap, standing blockers kept, routes re-verified exit 1).**

No corpus artifact bytes moved; no accepted flips (the shipped forms
do not re-express frozen artifacts this wave). The failure-set gate,
sweeps, fixture pins, and route exits: §6.

## 2. Census (WO bullet 1)

Method: `scripts/test/family/gap_census.py`'s `reference-input-access`
patterns (`\breference input`, `\breference-input\b`,
`inline datum … (reference|input)`) as the seed, extracted per
unit/language/bullet index over all 154 `LIMITATIONS.md`; then a
hand-verification pass (the WO's "hand-verify the gated bullets"):

- **Seed mesh: 122 bullets / 26 units.** (WO/goal expected ~126; the
  delta is mesh, not classification — see below.)
- **Loose-spelling sweep (false negatives): 23 further bullets** use
  spellings the seed misses — snake `reference_inputs`, plural
  `reference-inputs` (the seed's `\breference-input\b` cannot match
  the plural: no word boundary before `s`), CamelCase `RefInput`,
  `ref-input`. Hand-adjudicated on the R4P3 subject test (the
  reference-input form must itself be a named blocked form):
  **13 IN** (multi-blocker bullets naming the reference-inputs view
  among their blockers — CU-052 pascard #4, CU-052 karda #7, CU-059
  karda #3, CU-062 karda #5, CU-114 adabasic #1, CU-115 karda #10,
  CU-117 karda #4, CU-159 karda #3, CU-161 cabol #2, CU-161 karda #2,
  CU-226 pascard #2, CU-226 pascard #7, CU-226 cardalog #15),
  **10 OUT** with named reasons: CU-014 cardalog #7 (subject is the
  validity upper bound; the ref input is only the datum's location),
  CU-052 cabol #8 + cardalog #5 (`list.at(…, reference_inputs, index)`
  — the named blocker is positional indexing; the positional-io class
  owns them), CU-052 pascard #7 (wire positions `RefInput=0` — a
  redeemer constructor name, not input access), CU-052 karda #5
  (constructor dispatch), CU-052 cardalog #4 (redeemer-pattern clause
  heads), CU-053 adabasic #3 (`utxo_ref` input-spent resolution —
  find-input-by-ref, not reference inputs), CU-060 karda #7 (test
  scaffolding, host-side — no blocked form), CU-157 pascard #8
  (dead-code disclosure — a no-gap disclosure is not a blocking form,
  the R4P3 law), CU-161 karda #6 (positional traversals).
- **Faithful class: 135 bullets / 26 units** (every loose-IN unit is
  already a seed unit; no new units):

| language | bullets | units |
|---|---|---|
| cabol    | 23 | 17 |
| pascard  | 27 | 22 |
| adabasic | 31 | 23 |
| karda    | 24 | 22 |
| cardalog | 30 | 22 |
| **total** | **135** | **26 units** |

The goal/dossier's 126 sits inside the seed/faithful bracket; the
dossier never published per-bullet rows, so like R4-P3 the comparison
is mesh-edge disclosure, not a byte-match. Concentration matches the
seed exactly (26 shared units; the largest cells are CU-014 (9),
CU-213 (8), CU-081 (8)). The per-bullet list is committed verbatim in
each unit's `## R4RI reference-input census record` section and in
`/tmp/r4ri-census-bullets.txt` (regenerable from §2's patterns).

## 3. What shipped (value-level evidence)

### 3a. cabol — presence/count probes (commit `a8f8f5506`)

The cabol class triad is now complete: fold
`sum-reference-input-value-of-asset` (pre-existing, CBL-31), reads
`read-reference-input-datum-field-{int,bytes,data}` (pre-existing),
token-keyed selection `SELECT … ASSIGN TO REFERENCE-INPUT … CONTAINING
ASSET` (pre-existing), and NEW:

- `CALL "count-tx-reference-inputs"` — total count over
  `txInfo.reference_inputs` (V3 field 1); no credential filter
  (reference inputs are read, not spent).
- `CALL "count-tx-reference-inputs-at-script" USING <script-hash>` —
  counts reference inputs whose resolved output's payment credential
  is the Script credential (typed tag-1 equality) matching the hash.

Implementation (substrate reuse, not re-implementing):
`count_inputs_at_script_lookup` / `bounded_count_inputs_at_script_lookup`
gain an optional `?side` TxInfo field index, default
`Plutus_v3.TxInfo.inputs` — every existing call site unchanged, so the
lowering of existing programs is byte-identical
(`src/cps/transform_v3_helpers.ml:1125-1199` bounded variant,
`:1687-1784` unbounded); the two new lookups
(`count_reference_inputs_lookup` at `:1795`,
`count_reference_inputs_at_script_lookup` at `:1878`) and the
dispatch-table entries live in `src/cps/transform.ml:2859-2905,4215-4217`.
Declared
`FIELD-INDEX REFERENCE-INPUTS OCCURS n` LINKAGE bounds take the
bounded-scan path; undeclared, the complete fix-point walk (no numeric
cap). Usage refusals are located (`Error.raise_located`, the
withdrawals-family style).

Tests (test/test_call_cps.ml, the suite runs 258 OK): concrete
ScriptContext fixtures with real-shaped TxInInfo rows at field 1 —

- accepts: census total 2 + exactly-one at the config script
  (`test_r4ri_ref_count_accepts_exactly_one_at_config`);
- rejects: no reference input at the declared script credential
  (`…_at_script_rejects_absent_script`); empty reference-input set
  (`…_rejects_empty_reference_input_set`);
- a pubkey-credentialed reference input at the SAME hash bytes never
  counts at the script probe (typed credential equality;
  `…_pubkey_reference_inputs_do_not_count_at_script`);
- the declared `REFERENCE-INPUTS OCCURS 2` bound keeps the census
  value (`…_bounded_declaration_compiles_and_evaluates`);
- both usage refusals located at 18:8
  (`…_usage_refusals_are_located`).

### 3b. karda — the `reference_inputs` checked-view domain (commits `f04a401be`, `033e3706f`)

KRD-20's checked-view idiom extends to the missing domain — the
class's 24 karda bullets name "no referenceInputs view (KRD-15(6))"
as the blocker, and KRD-15(5) narrows exactly this way:

```
purpose: spending
refs: tx[`reference_inputs;`count_at("<56-hex>")]
refpaid: tx[`reference_inputs;`lovelace_at("<56-hex>")]
reflocked: tx[`reference_inputs;`asset_at("<56-hex>";"<cs>";"<tn>")]
referenced: tx[`reference_inputs;`asset("<cs>";"<tn>")]   # party-less fold
require["census"] refs >= 1
```

`View_reference_inputs` joins `view_side` (typed.ml/typed.mli); the
keys are the inputs-domain set plus the outputs-domain party-less
`asset` fold (`View_reference_asset`). Lowering reuses the value_view
machinery unchanged — `side_field_idx` arm (field
`Plutus_v3.TxInfo.reference_inputs` = 1), the TxInInfo-shaped walker
(`side_is_txininfo`), prefixed `vv_risum`/`vv_ricnt`/`vv_riany`;
`anywhere_asset_step` gained the required `~is_input` unwrap (the
outputs path emits its exact prior residual). Parties keep the KRD-20
law (typed credential tag + bytewise payload; `` `script `` admitted);
unknown keys refuse located with the domain named (KARD-E2700);
malformed ledger structure fails at the CEK; the audit plan names the
side (`view:reference_asset:…` arm in audit_plan.ml).

Tests (test/karda/test_value_views.ml, 14/14 OK; all 80 karda suites
green): count exact/two/short/foreign-party/empty-side; lovelace
split/short; asset exact/short; **the same token SPENT in `inputs`
does not satisfy the reference read** (the census is over the
reference side only); the party-less fold counts the token at another
party's reference input and rejects short; the unknown-key refusal
names `` `reference_inputs `` (KARD-E2700). The `typed.mli` digest
re-pin landed in `test/karda/installed_api_baseline.json`
(`fa64b52f39b9a8351791f3a2b078f60b` — the recorded KRD-20 merge-gate
mechanism), and `test_karda_validity_upper.ml`'s sanctioned-domains
enumeration extends with `` `reference_inputs `` (the same update
earlier domain landings made; assertion strength unchanged — the test
still pins the KARD-E2700 refusal naming every sanctioned domain).

### 3c. The named residual kept on both shipped languages

Reference-input DATUM reads (the inline-decode legs of the oracle
bullets) are NOT part of this wave's karda/cabol census claim for
karda — karda's datum views remain outputs-only (D-K); unblocking:
the datum-view extension over the reference side. cabol's
`read-reference-input-datum-field-*` already covers its read half
(pre-existing), and its `SELECT … WITH DATUM-FIELD …` filters carry
the typed reads.

## 4. Recorded postures (WO bullet 2's OR-branch), with grounds

- **pascard (27 bullets)** — missing form: a `Context.Tx.`
  reference-inputs guard on the PAS-24 value-predicate idiom (e.g.
  `ReferencesScriptAtLeast(cred, n)`). Grounds this session: the
  predicate family lowering (`src/pascard/value_predicates.ml`,
  the `outputs_list`/`inputs_list`/`mint_value` projections at
  `:1666-1684`; walks for outputs/inputs/mint/wdrl only); the teaching
  fixture hard-codes the reference-input side empty (`empty_list` at
  field 1 of `Sc_fixture.data_txinfo_stub`,
  `src/kernel/sc_fixture.ml:333`) —
  and `src/kernel/` is outside this lane's ACL (WO ACL names
  `src/<lang>/` + the cabol substrate list), so a new guard could not
  be value-verified through the canonical route this wave. A ship
  without value-level tests would violate the common laws, so the
  honest terminal is the record. Unblocking: the `?reference_inputs`
  fixture parameter (substrate item) + the predicate-family extension.
- **adabasic (31 bullets)** — missing form: an ABA-25-family REQUIRE
  predicate over reference inputs (e.g.
  `REFERENCE_INPUTS_AT_SCRIPT_AT_LEAST(cred, n)`); ABA-08 pins context
  access to `Ctx.Signers`/`Ctx.ValidityStart` until the register
  amends. Same shared-Sc_fixture unblocking as pascard (the same
  fixture builder feeds adabasic's route).
- **cardalog (30 bullets)** — missing form: the reference-input
  relation family on the XR/ML reserved-relation idiom
  (`tx_reference_input(script_hash::out)` semidet +
  `reference_input_count(integer::out)` det, fail-closed absent
  fixture) plus the `?reference_inputs` analyze-fixture threading
  (no reference-input fixture exists anywhere in
  `src/cardalog/cardano_relations.ml`'s `analyze_checked_impl`
  signature today). Scale ground: the XR additions were +504 lines in
  the one file (commit `0808d666f`), ML's mint family +335 across 3
  files (`13e984adf`), XL's governance families ~1,530 across 6 files
  (`2f8d4ae48`) — a carrier design at the relation-lane scale, named
  as such per WO bullet 4. Unblocking: a future relation-family lane.

Each of the 26 units' LIMITATIONS sections carries these five
terminals verbatim (§5).

## 5. Corpus (WO bullet 3)

- 26 units' `LIMITATIONS.md` gained `## R4RI reference-input census
  record (2026-10-13, lane R4RI)` — the unit's class bullets
  (lang #idx, verbatim) + the per-language terminal state (§3/§4).
  26 `VERIFICATION.md` gained `## R4 R4RI provenance`. **Pure append:
  52 files, +1695/−0 (git diff --stat at `57d40682a`); zero artifact
  bytes (accepted rows stay byte-frozen; recorded rows stay refused).**
- `R4RI-dispositions.json`: 7 karda rows (the flippable ledger rows
  whose cells carry class bullets — CU-043, CU-052, CU-060, CU-115,
  CU-160, CU-161, CU-226; dry-run-validated against
  `apply-dispositions.py` rules: flippable rows, unit_id match,
  terminal notes). Each note keeps the standing R4P2K terminal blocker
  and adds the R4RI finding; **route evidence re-run this session**:
  `dune exec karda -- check <artifact>` → exit 1 ×7 (CU-043
  KARD-E2826 unknown datum key `marketOpen`; the other six
  KARD-E2832 "this artifact applies none") — the recorded refusals
  reproduce at lane HEAD. The ledger itself was not touched
  (controller-only; the controller flips from this file, the R4P2K/R4P3
  pattern). No `accepted` flips: none of the class cells' artifacts
  were rewritten, so none can carry a `--verify`-clean route claim.

## 6. Gates (all run this session, this worktree)

| gate | command | result |
|---|---|---|
| build | `DUNE_CACHE=enabled direnv exec . dune build -j 1` | exit 0 at lane HEAD |
| failure-set | `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` | see §6a |
| sweep cabol | `python3 scripts/test/family/route_sweep.py --langs cabol` | see §6b |
| sweep karda | `python3 scripts/test/family/route_sweep.py --langs karda` | see §6b |
| fixture pins | `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}` | identical before/after (§6c) |
| five route exits | `dune exec {cabol,pascard,adabasic} -- parse …` / `{karda,cardalog} -- check …` | exit 0 ×5 before AND after |
| disposition routes | `dune exec karda -- check` ×7 class cells | exit 1 ×7, recorded diagnostics (§5) |

Process note (honesty): the route check tripped TWICE on invocation
shape — once BEFORE (at the very first gate capture) and once AFTER:
`dune exec -- <bin> <verb> …` and a loop-expansion that dropped the
`--` both exit 1 on all five fixtures; the recorded shape
(`dune exec <bin> -- <verb>`, repo-root-relative paths) exits 0 ×5 on
both sides. The pins were never in question (bytes identical, `git
diff` on the fixture dir empty throughout); only the exit-capture
invocation was. Recorded here because R4P3's report shows the same
trap.

### 6a. Failure-set gate

`DUNE_CACHE=enabled direnv exec . dune build -j 1` exit 0 at lane HEAD
`57d40682a`; `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force`
(`/tmp/r4ri-fulltest-run1.log`, 5,107 lines):

**Exactly the 18 base signatures, 0 NEW deterministic signatures** —
`a4g-fc05-residual:12`; `adabasic-installed-api:{0,1,8}`; `constant
provenance:{6,7}`; `CPS producer seams:{0,1,10,11,12,13}`;
`flagship-envelope:5`; `lsp_compile_helper:5`;
`pascard-pc03-installed-api:0`; `reg-c07-lexer-columns:15`;
`test_blaster_theorem_keywords:2`; `threshold-v2:15` — plus ONE extra
in the capture: **`driver-d2:{12,14,15,16,17,18,21,24,27,47}`**, the
recorded contended-timing flake class (R4-P0 §7 precedent: identities
vary under load; this round carried ten identities where R4P0's
carried `:33/:38/:18/:32/:29/:17` under the same sibling-lane
contention), discriminated this round: **`dune runtest -j 1 --force
test/family_driver/` rerun quiet → exit 0, `Ran: 27 tests … OK`**
(`/tmp/r4ri-d2-rerun.log`). Per the gate law (one rerun discriminates
flakes) the class is not a lane-introduced signature; the failure set
compares clean against the 18-record.

### 6b. Route sweeps

`python3 scripts/test/family/route_sweep.py --langs <lang> --out
/tmp/r4ri-sweep-<lang>.jsonl` — all five languages (the lane is
cross-language; the two shipped surfaces and the three recorded ones
all carried):

```
sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0   (cabol)
sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0   (karda)
sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0   (pascard)
sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0   (adabasic)
sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0   (cardalog)
```

0 REGRESS anywhere; no IMPROVE (expected — no corpus artifact was
rewritten, so no row's route outcome changes).

### 6c. Fixture pins (before = after)

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— `/tmp/r4ri-pins-before.txt` = `/tmp/r4ri-pins-after.txt` byte-identical
(`diff` empty; `git diff --stat test/family/locked_fc01/` empty):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Five route exits before AND after (repo-root-relative, recorded
invocation shape): cabol parse / pascard parse / adabasic parse /
karda check / cardalog check on
`test/family/locked_fc01/family_vesting_claim.*` — **exit 0 ×5 both
sides**.

## 7. Findings, uncertainties, disclosed limitations

1. **Census count vs the WO's 126**: seed 122, faithful 135 (§2) —
   mesh-edge disclosure, all 23 loose bullets adjudicated IN/OUT with
   named reasons.
2. **No accepted flips / no artifact re-expression this wave.** The
   ships add surface capability; the frozen artifacts keep their
   recorded postures (goal §0.7; the P2 re-expression law's flips
   would each need an artifact rewrite + provenance + route exit 0 —
   future work per row, now unblocked on the cabol/karda cells whose
   ONLY blocker was the census form).
3. **The karda `reference_inputs` datum-read gap stands** (§3c): the
   class's inline-decode legs (oracle datum reads) remain recorded for
   karda — the D-K exactly-one datum views are outputs-only. cabol's
   read half is pre-existing.
4. **Shared-fixture ACL boundary** drove the pascard/adabasic records
   (§4): the honest alternative — shipping unverifiable forms — was
   rejected per the common laws.
5. **CPS-shape pins for the cabol probes are the value-level tests
   only** — the sibling probes' suite also carries structural CPS
   pins; for the new probes the census semantics are pinned at the
   value level (concrete accept/reject through
   `compile_from_cps` + `Eval_reference`), and the bounded/unbounded
   scan split is exercised by the OCCURS test. A structural pin can be
   added on reviewer request.
6. Host contention during the gate window (sibling census-class lanes
   building concurrently) — timings inconclusive per the host-load
   law; all recorded results are correctness gates (exit codes /
   failure identities), not timings.

## 8. REGISTER PROPOSAL

(You propose, controller applies. Tails checked this session:
CBL-41 = SCRIPT-PARAMETERS SECTION + R4P2C amendment (cabol.md
tail), PAS-26 (parameters), ABA-36, KRD-29 (parameters), CLG-28
(parameters). Proposed numbers: CBL-42, KRD-30; pascard/adabasic/
cardalog take no new row — their class terminal is the existing
PAS-15(6)/(8), ABA-08/ABA-25, CLG-15 gap rows plus the per-unit R4RI
records.)

---

### CBL-42 — Reference-input census probes: count the read side,
### never guess presence from amounts.

**DO** — state reference-input presence/count as CALL probes (the
CBL-31 CALL-catalogue law; reference inputs are READ, never spent):
`count-tx-reference-inputs` (no USING — the transaction-level census)
and `count-tx-reference-inputs-at-script` (script-hash USING — the
count at that script's credential). Separate absence from zero by the
count-before-read convention (CBL-32's guard law): spell the count,
compare it to the policy bound, and only then read values.

```cobol
       PROCEDURE DIVISION.
           MAIN.
               CALL "count-tx-reference-inputs-at-script"
                    USING CONFIG-SCRIPT
                    RETURNING WS-CONFIG-REFS.
               IF WS-CONFIG-REFS IS NOT EQUAL TO 1
                  REJECT BECAUSE "config reference input not present exactly once"
               END-IF.
               CALL "sum-reference-input-value-of-asset"
                    USING CONFIG-POLICY CONFIG-NAME
                    RETURNING WS-CONFIG-AMOUNT.
               IF WS-CONFIG-AMOUNT IS LESS THAN 1
                  REJECT BECAUSE "config token not referenced"
               END-IF.
               ACCEPT.
```

DON'T: infer presence from a value sum (a sum of 0 is also a missing
 UTxO — count first, CBL-32's law on the read side); expect a
 pubkey-credentialed reference input to match the at-script probe
 (credential equality is typed — tag 1 Script only); spell
 `count-tx-reference-inputs USING …` (it takes none — located
 refusal); or count an unbounded runtime list when the LINKAGE
 declares `FIELD-INDEX REFERENCE-INPUTS OCCURS n` (the declared bound
 caps the scan; declare the bound or accept the complete walk).

---

### KRD-30 — The `reference_inputs` checked views: the read side of
### the ledger, never spent.

**DO** — read the reference inputs as checked views in the locked
index-at-depth idiom (KRD-20's law, over TxInfo field 1; reference
inputs are TxInInfo rows — read, never spent):

```
purpose: spending
refs: tx[`reference_inputs;`count_at("<56-hex>")]
refpaid: tx[`reference_inputs;`lovelace_at("<56-hex>")]
reflocked: tx[`reference_inputs;`asset_at("<56-hex>";"<56-hex cs>";"<hex tn>")]
referenced: tx[`reference_inputs;`asset("<56-hex cs>";"<hex tn>")]
require["settings referenced"] referenced >= 1
```

Keys: `count_at` / `lovelace_at` / `asset_at` at a party (the
inputs-domain set) plus the party-less `asset` fold (the outputs-key
mirror). Parties are KRD-20 parties (quoted 56-hex, or `` `script ``);
consumption is the KRD-20 law (require comparisons over views and
integer bounds, `&`/`|`, strict `>` per KRD-16). Absent parties and
absent assets read 0; malformed ledger structure fails the
transaction at the CEK; walks are complete (no numeric cap, KRD-10).
This amends KRD-15(5)/(6): the reference-input VALUE and PRESENCE
views are sanctioned; the reference-input DATUM read stays recorded
(the datum views are outputs-only).

DON'T: treat a reference input as spendable state (`` `inputs `` and
 `` `reference_inputs `` are distinct domains — a token SPENT in
 `inputs` never satisfies a `reference_inputs` read, pinned by test);
consume a view outside a require comparison; key a view at a token
name; or expect a pubkey-credentialed reference input to match a
script party (typed credential equality, KRD-20's law).

---

*Evidence files this session: `/tmp/r4ri-pins-{before,after}.txt`,
`/tmp/r4ri-census-bullets.txt`, `/tmp/r4ri-per-unit.json`,
`/tmp/r4ri-route-{cabol,pascard,adabasic,karda,cardalog}.txt` (before),
`/tmp/r4ri-disp-CU-*.txt` (disposition routes),
`/tmp/r4ri-fulltest-run1.log` (full capture),
`/tmp/r4ri-d2-rerun.log` (flake discrimination),
`/tmp/r4ri-sweep-{cabol,karda,pascard,adabasic,cardalog}.jsonl`. All
committed evidence is on this branch at HEAD.*

---

## 8. Re-base onto the explicit-purpose landing (2026-10-13)

Per the steering law (no lane merge on old-base gates), the lane branch
`family/r4ri-res01` (head `7ce6963e5`, base `e582c2e00`) merged the
landed head `a0cb5da33` (the explicit-purpose landing: CABOL purpose
paragraph PURP001-6 + TAG-word groups + the 154-corpus parameter-sample
migration; the PasCard ep_* compiler with the state machine deleted;
cardalog locked modules split out and compiling; the new cabol locked
fixture pin) and re-ran every gate on the merged tree.

**Conflicts: none textual.** Git auto-merged the four overlap files
(`src/cps/transform.ml`, `src/cps/transform_v3_helpers.ml`,
`src/karda/value_view.ml`, `test/test_call_cps.ml`); each was audited
against BOTH parents (merge result differs from each parent exactly by
the other side's content — both sides present):

- `src/karda/value_view.ml` — the landing's one semantic change here is
  the `ledger_context` migration (value_view.ml:126): since the
  explicit-purpose change `Ctx.empty_context` carries no purpose and
  every ledger read through it is refused, the two substrate lookups
  (`value_paid_to_pubkey_lookup`, `mint_asset_value_lookup`) now get
  `{ empty_context with script_purpose = Any_purpose }`. The lane's
  reference-input walkers are unaffected: they pass the transaction
  term explicitly (`H.value_of_asset_lookup` at
  src/cps/transform_v3_helpers.ml:598 takes `outer_pairs_term`; the
  lane's `txout_flds_of_head` at src/karda/value_view.ml:498 unfolds
  the row it is handed) — no transform-context read to migrate.
- `test/test_call_cps.ml` — the lane's probes were authored on
  `e582c2e00`, which already carried the cabol purpose grammar
  (`src/cabol` has a NET-ZERO diff across the whole merge range; the
  ep-cabol fix-ups arrived through the integration branch history).
  The lane's programs already state `SCRIPT-PURPOSE. SPENDING.`
  (`R4RI-REF-COUNT` at test/test_call_cps.ml:13293,
  `test-r4ri-malformed` at :13462); no TAG-number or purpose-less form
  needed migrating. The full suite ran both the landing's migrated
  CBL-41 samples and the lane's probes clean (no `Error:` signature
  from the call_cps tests).
- The lane touched NO corpus `.cabol` file (its `examples/` edits are
  LIMITATIONS.md/VERIFICATION.md records only), so the landing's
  154-file corpus purpose migration applies with nothing to re-apply;
  and the lane touched no PasCard machinery, so the state-machine
  deletion ports nothing.

**Gates re-run on the merged tree** (all this worktree; evidence paths
below):

| gate | command | result |
|---|---|---|
| build | `DUNE_CACHE=enabled direnv exec . dune build -j 1` | first run exit 1 (dune `cache store error` at the `test_l4_public_route_runner` link — the shared-cache/contended class under four sibling lanes building); **rerun exit 0** |
| failure-set | `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` (`/tmp/r4ri-rebase-fulltest-run1.log`, 6,012 lines) | **all 18-record signatures accounted for, 0 NEW deterministic** — 14 still fail (`a4g-fc05-residual:12`, `constant provenance:{6,7}`, `CPS producer seams:{0,1,10,11,12,13}`, `flagship-envelope:5`, `lsp_compile_helper:5`, `reg-c07-lexer-columns:15`, `test_blaster_theorem_keywords:2`, `threshold-v2:15`); **4 no longer fail** (`adabasic-installed-api:{0,1,8}`, `pascard-pc03-installed-api:0` — the landing's ep lanes re-pinned those digests; improvements, not regressions) |
| driver flake discrimination | first capture carried `driver-d2:*` ×30 + `driver-d3:*` ×14; rerun at load 1-min ≈ 50 (four sibling re-base workers gating concurrently) still carried 16 d2 identities → **inconclusive per the contended-timing law**, so classified then re-run in a quiet window: all 18 rerun failures are timing aborts (`route exceeded 1.000 seconds`, driver_d2_core.ml:1304, or a child.pid wait timeout — zero semantic assertion failures), driver sources byte-identical across lane/landing/merge (`git diff` over `test/family_driver/ src/family_driver/` empty), and the quiet-window rerun (`load 1-min = 11.5`): **`dune runtest -j 1 --force test/family_driver/` exit 0** — 58 + 50 + 27 tests OK, 0 errors (`/tmp/r4ri-rebase-driver-rerun2.log`). Per the gate law (one rerun discriminates flakes) the class is not lane-introduced |
| sweeps | `python3 scripts/test/family/route_sweep.py --langs <lang> --out /tmp/r4ri-rebase-sweep-<lang>.jsonl` ×5 | `sweep: 154 rows HOLD 154 IMPROVE 0 REGRESS 0` — **0 REGRESS all five languages**, exit 0 ×5 |
| fixture pins | `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}` | cabol = the NEW landed pin `8d249a7e6ba3…` (matches the merged `lane-merge.sh` and the landing's `manifest.json`); pascard/abas/karda/clog byte-identical to the §6c pins; the four non-cabol pins unchanged across the merge |
| five route exits | recorded shape `dune exec <bin> -- <verb> test/family/locked_fc01/family_vesting_claim.<ext>` | **exit 0 ×5** (cabol parse — proving the landed fixture, which now REQUIRES its purpose paragraph, parses clean under the purpose-requiring parser — pascard parse, adabasic parse, karda check, cardalog check) |

Process note (honesty, second instance of the §6 invocation trap): two
discarded exit-capture attempts before the recorded shape —
`dune exec ./cabol/cabol.exe -- …` (Program not found) and a zsh loop
whose `set -- $spec` does not word-split (dune received the whole spec
as the program name; both exit 1 on all five). The recorded public-name
shape exits 0 ×5. No fixture or route verdict was ever in question;
only the invocation capture was.

Evidence files this re-base: `/tmp/r4ri-rebase-build.log`,
`/tmp/r4ri-rebase-build2.log`, `/tmp/r4ri-rebase-fulltest-run1.log`,
`/tmp/r4ri-rebase-driver-rerun.log` (contended, inconclusive),
`/tmp/r4ri-rebase-driver-rerun2.log` (quiet-window discriminator),
`/tmp/r4ri-rebase-sweep-{cabol,karda,pascard,adabasic,cardalog}.jsonl`,
`/tmp/r4ri-rebase-exit3-{cabol,pascard,adabasic,karda,cardalog}.log`.
