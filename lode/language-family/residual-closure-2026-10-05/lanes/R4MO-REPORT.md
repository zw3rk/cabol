# R4-MO — map operations census class: the ship-or-record lane report

lane: R4MO (WO `work-orders/WO-R4C-MO.md`; common laws
`work-orders/COMMON-LAWS.md`)
worktree: `/Users/angerman/Projects/zw3rk/cabol-r4mo-res01`, branch
`family/r4mo-res01`, base `e582c2e00` (controller HEAD at dispatch).
Commits: `0b9a6d71a` (the five cabol probes), `203bab430` (value-level
tests + the walker-value fix), `d4dea2ba0` (corpus posture sharpening +
dispositions).

## 1. Summary

**Outcome: the map-operations class closed per language on the R3 X-R
pattern — cabol SHIPPED the keyed datum-map operation family (five new
CALL probes riding the landed MAP-OF carrier, 13 value-level tests
green through the reference evaluator), karda / cardalog / pascard /
adabasic RECORD their terminal postures per their own registers (the
carriers that exist are named; the missing forms are named with
unblocking conditions). No artifact byte moved anywhere; no coverage
row flipped (none could — see §6); two karda recorded-gap notes
refreshed with the class finding (route-evidenced refusals).**

The class census (§2) lands at **218 bullets / 65 units** on the
faithful map-subject test (seed 45/25; dossier expectation 145) with
every exclusion named (§3).

## 2. Census (what was actually run)

1. **Seed** — `python3 scripts/test/family/gap_census.py` at this HEAD:
   `units: 154  bullets: 8122`; the `map-operations` class patterns
   (gap_census.py:60-61) hit **45 bullets / 25 units**
   (cabol 11, pascard 7, adabasic 12, karda 7, cardalog 8).
2. **Subject test (hand-applied to every candidate)** — IN iff the
   bullet's named blocked form is itself a MAP OPERATION (lookup/read,
   keys projection, insert/update/delete, size/count, membership,
   iteration/fold/enumeration, equality/shape) over an ASSOCIATIVE
   structure (Value / mint / redeemers / withdrawals / votes / datums /
   datum-carried AssocMap). Multi-blocker bullets count once (the
   R4-P3 §2 convention). OUT: "map(s) to" as a VERB; list-map
   combinators (list-traversal class); whole-Value algebra with no map
   form named (value-multi-asset class); purpose/parameter/off-chain/
   bytestring subjects; deviation and no-gap disclosures; route-status
   and terminal-state notes.
3. **Seed hand-verification** — 44 of 45 IN; one OUT named: CU-045
   karda "List machinery unspellable (filter/map/…)" (subject is list
   machinery — the iteration census class).
4. **Widening** — a structure-vocabulary net (352 candidates / 103
   units) hand-adjudicated in full: **174 supplementary IN / 133
   named-OUT**. The per-bullet admissible list is reproducible from
   this report's method; the full rulings were applied in-session over
   the printed candidates (all 307 non-seed candidates read and ruled;
   the extraction scripts and hit lists are outside the repo
   (scratch)).

**Final class: 218 bullets / 65 units — cabol 59, pascard 41, adabasic
45, karda 36, cardalog 37.**

## 3. Mesh edges vs the dossier's 145 (and vs the seed's 45)

The dossier's per-bullet rows are unpublished (GAP-ANALYSIS §1
frequency-signal meshes). My faithful mesh is WIDER than the dossier's
145 (218), the mirror image of R4-P3's strict-mesh-vs-dossier
relationship (there 69 vs 65). The named causes, in size order:

- **Value-map algebra split (largest).** My subject test keeps every
  bullet whose NAMED BLOCKER is a map operation even when the
  structure is the Value/mint map (assets.tokens, dict.get /
  dict.has_key / dict.is_empty / dict.to_list, token-map emptiness,
  minted-map exactness, asset-map enumeration) — these read as
  mint-field-views / value-multi-asset class bullets under a
  structure-partition reading. ~60 of the 218.
- **Context-map views kept per language cell.** redeemers-map /
  withdrawals-map / datums-dict / votes-map view bullets (KRD-15(5)/(6)
  residuals, ABA-08, PAS-15(8), CLG-11) are map-operations bullets on
  my test (the named blocked form is keyed membership / census /
  lookup); a purpose-class partition would move them. ~45.
- **Datum-carried map shapes** (AssocMap field types, Pairs keys,
  map literals, AssocMap insert/update) — map-form bullets whose
  carrier is the datum-schema/type class. ~20.
- The seed's 45 under-matched its own class by construction (its
  regexes require "map" within 40 chars of the operation word; they
  miss "dict.*", hyphenated "mint-map-size", "map-entry probe",
  "redeemers-map", "AssocMap", "KeyError subscript") — the
  supplementary adjudication is the honest count.

Concentration: the class's map-LEG density is highest in the
Plutarch-comparison units (CU-161..CU-167), the governance/currency
plutus-apps units (CU-137/CU-143/CU-214), and the DEX units
(CU-043/CU-044/CU-045/CU-115/CU-116/CU-129).

## 4. Per-language ship-or-record verdicts

| language | verdict | carrier (existing) | shipped this lane | recorded residual (named form + unblocking) |
|---|---|---|---|---|
| cabol | **SHIP** | MAP-OF KEY TO VALUE declarations + PERFORM VARYING K,V IN (landed grammar, CU-084 pilot); CALL probe catalogue (withdrawals/mint/value keyed probes own the UnMapData folds) | **5 keyed datum-map probes** (§5): `map-value-of-key`, `map-contains-key`, `map-entry-count`, `data-as-integer`, `data-as-bytestring` | loop-bound map ITERATION (PERFORM VARYING over a map-valued expression — refused at `transform_perform.ml:558-560`, the exact refusing path CU-084 records); keys-list projection; map construction/update (Data maps are immutable values); ScriptPurpose-keyed redeemers view (key shapes unpinned — the CU-059/CU-083 gap); votes view (Voter/GovActionId key shapes — CU-214) |
| karda | RECORD | KRD-20 checked TxInfo value views (keyed reads, absent-reads-0); KRD-08 boolean-vector reductions; KRD-17 contract comments | none (surface unchanged) | redeemers / datums-dict / withdrawals-map / votes views (KRD-15(5)/(6) keep them pre-lock); mint keyed by own policy (KRD-12 open decision); nested data-map traversal (KRD-15(5)). Unblocking: the KRD-15(5)/(6) view designs + a policy-id decision — controller-booked, not this class |
| cardalog | RECORD | keyed relation families: `tx_mint_asset/3` + `mint_policy_id/1` + `mint_asset_count/1`; `tx_pubkey_withdrawal/2` / `tx_script_withdrawal/2` + `withdrawal_count/1` (checked, reference-executed, A6 pending-route) | none (relation families are the keyed carriers; a redeemers family hits the same unpinned ScriptPurpose-key wall as cabol) | redeemers-map relations; data-carried map relations (CLG-11 opaque datum fields); datums dict; tx-map relations (CU-162 cardalog). Unblocking: a redeemers/purpose-key relation design |
| pascard | RECORD | flat forms only: no map type (PAS-15(9)), no Value ops (PAS-15(12)), no map lookups (PAS-15(8)); invented accessors barred (PAS-11) | none | the whole map-operations surface stays behind the PAS-15 register rows; unblocking = a sanctioned map-typed datum spelling, a language-contract change outside this lane's ACL |
| adabasic | RECORD | flat forms: no dict access (ABA-08), no iteration (ABA-13), value predicates pre-lock (ABA-20) | none | same-shape residual under the ABA register rows; unblocking = an ABA map-projection design |

The karda/cardalog/pascard/adabasic postures are CORRECT postures (the
goal's risk note: these rows may be correct, not bugs — proven here:
each unit's missing form is named by its own register row, and no
carrier exists to extend additively at this scale).

## 5. The cabol ship — semantics (all value-tested)

Five new CALL probes (`src/cps/transform.ml`, dispatch table; additive
— new names only, no existing spelling changed):

| probe | USING | RETURNING | semantics (value-tested) |
|---|---|---|---|
| `map-value-of-key` | map, key | per declared MAP-OF value type (INTEGER→UnIData, BYTESTRING→UnBData, DATA→raw Data, data-bound) else raw Data | strict FIRST-match keyed read (PEqualsData on raw key Data; the Map.lookup law — first == only on canonical unique-keyed maps). Absent key → **TError "map-value-of-key: key not found in map"** (the KeyError reading, fail-closed). Non-map operand → runtime fault (fail-closed) |
| `map-contains-key` | map, key | 1/0 integer | total membership predicate (the checked form — absence is an answer, not a failure) |
| `map-entry-count` | map | integer | entry census (PUnMapData + PListLength); 0 on empty; `len(mint[policy])` = lookup-into-inner + count |
| `data-as-integer` | data | integer | strict UnIData of a raw Data value; non-integer faults |
| `data-as-bytestring` | data | raw bytestring (PIC X discipline) | strict UnBData; non-bytestring faults |

Malformed use refuses with a typed LOCATED diagnostic at the CALL
statement (the V-C convention): e.g. "map-value-of-key requires (map,
key) and a RETURNING variable". The declared-type unwrap resolves the
operand against the same `ctx.map_fields` table the landed PERFORM
VARYING K,V iteration uses (plain or qualified names).

**Test evidence** (test/test_call_cps.ml, R4-MO block — 13 tests, all
through `Parse → Transform → compile_from_cps →
Eval_reference.evaluate_validator_with_data` on concrete V3 Data):

- accept: `test_mo_price_map_accepts_concrete_entries` — the CU-027
  shape: key-0 price read (≥ 50) + key-2 freshness read on a
  redeemer-carried `MAP-OF INTEGER TO INTEGER` map; membership and
  census legs in the same artifact.
- reject (semantic): below-floor price; stale timestamp; forbidden key
  present (contains=1); 3-entry census ≠ 2.
- reject (fail-closed): missing key faults the transaction (the strict
  KeyError reading — `test_mo_strict_lookup_fails_closed_on_missing_key`);
  `data-as-integer` on a Constr faults.
- composition: `test_mo_mint_shape_*` — two raw-Data maps in a Constr
  redeemer reached via `data-constr-field-data`; policy lookup → inner
  map → `map-entry-count == 1` (the CU-115 cardinality shape);
  token lookup → `data-as-integer ≥ 1`; bytestring value unwrap +
  raw-bytes equality ("marker").
- empty-map law: contains=0, count=0 (accept on empty; reject on a
  singleton).
- located diagnostics: all five probes' malformed uses assert exact
  message + `file:line:col` (`test_mo_map_probe_misuse_located`).

Real tail: `Ran: 265 tests in: 0.42 seconds. OK` (the suite's 13 new
cases included; run this session on the lane branch, multiple times).

Walker-note for the reviewer (honest root-cause record): the first cut
of `map-value-of-key` bound the result but returned `VUnit` from the
found body, so the walker's VALUE was unit and the compare faulted
("lessThanInteger: non-integer args" in the UPLC); fixed in
`203bab430` — the found body returns the unwrapped value (the
enclosing TLet re-binds the same RETURNING variable).

## 6. Corpus (P2 flip law — what was and was not flipped)

Per the controller ruling (e582c2e00) census lanes OWN their flips. The
flip scan over coverage.jsonl: the ONLY recorded-gap rows in the
class's units are ten KARDA rows (CU-043/052/083/084/104/113/115/129/
162/167), whose terminal blockers are the purpose combinators, library
postures, and the KRD-15(5)/(6) views — none is unblocked by a CABOL
probe (no karda surface change), so **zero flips exist**; forcing one
would be the identity smuggle the laws forbid. Two karda rows carry
map-shaped legs among their blockers and got NOTE REFRESHES with
route evidence (`R4MO-dispositions.json`, validator-shape-checked
against apply-dispositions.py rules read-only):

- CU-115 karda — route re-run exits 1, KARD-E2832 line 1 col 1
  (tri-purpose + KRD-15(2) minting; the withdrawals-map view stays
  KRD-15(6)-recorded; the class' cabol-only carrier named).
- CU-129 karda — route re-run exits 1, "karda vector: empty"
  (KRD-15(2) minting + the whole-map census view stays recorded).

Accepted rows stay byte-frozen: nine units gained a `## R4-MO
map-operations posture (2026-10-13, lane R4MO)` section sharpening
their cabol map bullets to the landed forms or the named residuals —
CU-027 (the map-entry probe exists; the WIN legs are expressible keyed
reads), CU-083 (the "MAP-OF DATA key typing" banner composition is now
exercised surface), CU-084 (loop-bound iteration residual stands at
`transform_perform.ml:558-560`; keyed substitute landed), CU-104
(minted-name enumeration residual; keyed inner-map reads landed),
CU-115 (cardinality + key-existence compositions landed), CU-116
(mint-keys membership landed; keys-list projection residual), CU-129
(lookup-first law named in the probe contract), CU-162 (the
ChangedParameters map read landed), CU-214 (votes view unblocking
condition). Each unit's VERIFICATION.md gained the `## R4 R4MO
provenance` heading. Zero artifact (.cabol/…) bytes moved anywhere in
the lane (git diff is insertions-only; §8).

## 7. Gates (all run this session, this worktree)

| gate | command | result |
|---|---|---|
| build | `DUNE_CACHE=enabled direnv exec . dune build -j 1` | exit 0 (before and after all edits) |
| full tests (forced) | `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` (full log kept at /tmp/r4mo/fulltest.log) | exit 1 with **17/18 base signatures reproduced** (all but `reg-c07-lexer-columns:15`, the recorded default-TMPDIR-sensitive case — its absence is a pass, not a new failure) |
| failure-set discrimination | rerun of the two NEW-signature suites on the same tree: `dune exec test/family_driver/test_driver_d2.exe --` → **`Ran: 50 tests … OK`**; `test_driver_d3.exe --` → **`Ran: 27 tests … OK`** | the 26 new prefixes (25 × driver-d2, 1 × driver-d3:22 — the family_driver process/temp-file substrate) are **contention flakes, discriminated by the one-rerun law**: the full run executed while the sibling R4RI lane ran karda plans on this host (visible in ps during the run); the substrate is untouched by the lane diff (CPS probes + tests + docs only). NOT recorded as new base signatures; flagged to the controller in case the record wants the d2 suite's contention sensitivity noted (it is the reg-c07 shared-temp-file class) |
| cabol sweep | `python3 scripts/test/family/route_sweep.py --langs cabol` | `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0` |
| fixture pins | `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}` | all five byte-identical to `fixture-pins-stage0.txt` before AND after (cabol e04afa5e…, pascard 3a8ae2ce…, abas 964b9604…, karda ad279f33…, clog a806be07…) |
| fixture routes | `dune exec {cabol,pascard,adabasic} -- parse …` / `{karda,cardalog} -- check …` | exit 0 ×5 before and after (QR-wave record; one pre-work invocation error — cardalog probed with a `.cardalog` filename — was corrected and re-run explicitly, exit 0) |
| disposition rows | `dune exec karda -- check` on CU-115 / CU-129 | exit 1 ×2 (KARD-E2832 / vector-empty — correct, recorded, evidenced) |
| probe suite | `dune exec test/test_call_cps.exe --` | `Ran: 265 tests … OK` (13 new) |

## 8. Diff scope

`git diff --stat e582c2e00..HEAD`: 21 files, **861 insertions, 0
deletions** — src/cps/transform.ml (+137), test/test_call_cps.ml
(+456), 9 × LIMITATIONS.md + 9 × VERIFICATION.md (posture sections +
provenance, append-only), lanes/R4MO-dispositions.json (new). No
artifact bytes, no ledgers (coverage/STATUS/migration), no register
files, no fixtures, no flake.nix.

## 9. Uncertainties / findings

1. The census is a faithful re-derivation, not a byte-match of the
   dossier's 145 (§3): my mesh is wider, with the split named per
   cluster. The controller can request the per-bullet ruling list
   (regenerable from §2's method; the supplementary admissible set was
   machine-checked to 174 rows over 64 units during the session).
2. The 26 driver-d2/d3 flake signatures are recorded here rather than
   silently dropped: they were discriminated by the prescribed
   one-rerun law on the same commit, but the controller should know
   the family_driver substrate flakes under same-host sibling-lane
   load (the reg-c07 lesson generalizes).
3. The probes read FIRST match on duplicate keys (the Map.lookup law,
   now named); the ledger never emits duplicates (CU-129's own note) —
   the census-vs-lookup divergence stays nameable, not hidden.
4. CU-214's votes residual needs a votes-VIEW design (pinned
   Voter/GovActionId key shapes) — the probes deliberately do NOT
   expose raw TxInfo field walks; that boundary is what keeps the
   surface fail-closed.
5. Ship scope honesty: the loop-bound PERFORM VARYING form (iterate a
   map-VALUED EXPRESSION, not a declared item) was scoped OUT of this
   lane — it is a statement-grammar change (~20 AST/exhaustiveness
   sites) whose corpus bullets already name the exact refusing line;
   recorded as the named residual with its unblocking form (§4/§6).

## 10. REGISTER PROPOSAL

Register tails verified this session: CBL-41 / PAS-26 / ABA-36 /
KRD-29 / CLG-28 are the current last rows (controller owns final
numbers; same-stage siblings may race).

**CBL-42 (as drafted) — Keyed datum-map operations (CALL probes).**

DO: read datum-carried Plutus maps through the keyed probe family —
`CALL "map-value-of-key" USING <map>, <key> RETURNING <v>.` (strict
first-match keyed read; the value unwraps at the declared `MAPOF KEY
TO VALUE` type — INTEGER, BYTESTRING, or raw Data; an absent key fails
the transaction), `CALL "map-contains-key" USING <map>, <key>
RETURNING <n>.` (1/0 membership — the checked form),
`CALL "map-entry-count" USING <map> RETURNING <n>.` (entry census; 0
on empty), and unwrap raw Data values with `CALL "data-as-integer"` /
`CALL "data-as-bytestring"`. The map operand is a declared `MAP-OF`
item or any raw `USAGE DATA` value holding a Map; keys compare as raw
Data (PEqualsData). len(mint[policy]) == 1 is spelled as
map-value-of-key into the inner map plus map-entry-count == 1.

```cobol
       05 PRICE-REDEEMER USAGE DATA MAP-OF INTEGER TO INTEGER.
      *    ...
           CALL "map-value-of-key" USING PRICE-REDEEMER 0
                RETURNING WS-PRICE.
           IF WS-PRICE IS LESS THAN 50
              REJECT BECAUSE "PRICE BELOW FLOOR"
           END-IF.
```

DON'T: read an optional key with `map-value-of-key` (it is strict —
absent keys fail the transaction; use `map-contains-key` for the
checked probe); enumerate keys or iterate a loop-bound map value with
the probes (lookups need known keys — enumeration over a loop-bound
map stays the recorded residual, the PERFORM VARYING requires a
declared MAP-OF item law); expect the probes to reach the CONTEXT
fields (mint/withdrawals/votes/redeemers views stay their own probe
designs — no raw TxInfo field walks); construct or rewrite map entries
(Data maps are immutable values — no insert/update spelling exists or
is sanctioned); or rely on duplicate keys (the probe reads the FIRST
match — the Map.lookup law; ledger-canonical serializers emit unique
keys).

Minimal DO/DON'T evidence: the DO block is `test_mo_price_map_*`
(value-tested accept/reject); the DON'T laws are
`test_mo_strict_lookup_fails_closed_on_missing_key` (strict miss),
`test_mo_map_probe_misuse_located` (located malformed use), and the
CU-084/CU-104 posture records (loop-bound iteration residual).

Amendments the controller may apply to existing rows: the CU-084
pilot's "inner-map iteration is not expressible" note can cite the
landed keyed substitute; the CU-137/CU-143 "map gap class" citations
in unit records can cite CBL-42 for their keyed-read halves.
Controller-owned files; not applied here.

## 11. Re-base onto the explicit-purpose landing (2026-10-13)

Per the steering law (no lane merge on old-base gates), this lane
merged `a0cb5da33` (the landed explicit-purpose head: CABOL purpose
paragraphs PURP001-6, TAG-word groups, the 154-corpus migration, the
PasCard ep_* compiler with the state machine deleted, cardalog locked
modules compiling, the new cabol fixture pin) into
`family/r4mo-res01`. Merge commit `e69354ade`
(parents `e59ebbb48` + `a0cb5da33`).

**Conflicts: zero text conflicts.** Only two files overlapped between
the lane diff (22 files) and the landing (524 files):
`src/cps/transform.ml` and `test/test_call_cps.ml` — the hunks were
spatially disjoint (lane: five probe functions inserted after
`data_equals` + dispatch rows in `transform_call_stmt`; landing:
MOVE raw-Data binding, `lowering_purpose` conversions, the
EVALUATE-MATCHING arm context, and the generate_v3_preamble M4
walker), so git auto-merged; both sides' content verified present in
the merged files. No lane artifact used the old TAG-number /
purpose-less forms (no `TAG <n>` and no SPENDING-INFO linkage in the
lane's added tests — the lane's sources already carried
`SCRIPT-PURPOSE. SPENDING.`), so no landing-rule migration was
needed; the landing migrated the nine lane CU units' `.cabol` files
while the lane had only touched their `LIMITATIONS.md` /
`VERIFICATION.md` docs (disjoint, merged clean).

**Gates re-run on the merged tree** (this worktree, serialized,
DUNE_CACHE=enabled):

| gate | command | result |
|---|---|---|
| build | `DUNE_CACHE=enabled direnv exec . dune build -j 1` | first run exit 1 with ONE error (`src/pascard/pascard_main.ml:124`: `Cabol_pascard.Product_compile` alias missing — transient, the rule ran while the private objs dir was mid-cache-restore after the ep_* module additions; lane touches no pascard file, sources byte-identical to the head); identical rerun **exit 0** |
| full tests (forced) | `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` (log `/tmp/r4mo-rebase/fulltest.log`) | exit 1 with **13/18 base signatures reproduced**; five absent — `adabasic-installed-api:{0,1,8}` and `pascard-pc03-installed-api:0` were FIXED UPSTREAM by the landing (ep-adabasic re-pinned the `syntax_ast.mli` digest, `test/adabasic/test_adabasic_installed_api.ml:170`; ep-pascard re-pinned the PC-03 CMI digests, `835ea774f`), and `reg-c07-lexer-columns:15`'s absence is the recorded default-TMPDIR sensitivity (a pass, same as §7) |
| driver flakes | run 1 held 34 non-record signatures, ALL in the family_driver substrate (`driver-d2` ×28, `driver-d3` ×6) while SIX census re-base workers ran full suites concurrently on this host (load 1 up to 91); `driver-d3` solo rerun **27/27 OK**; `driver-d2` solo rerun on a quiet host (load 1 = 6.55) **50/50 OK** (intermediate d2 reruns under load failed only on the suite's 1-second route timeouts / child.pid waits — the recorded contention sensitivity) | **0 NEW persistent signatures; the gate passes** |
| cabol sweep | `python3 scripts/test/family/route_sweep.py --langs cabol --out …/sweep-r4mo-rebase-merge.jsonl` | `sweep: 154 rows HOLD 154 IMPROVE 0 REGRESS 0`, exit 0 — the landing's 154-file purpose migration moved no recorded parse state |
| fixture pins | `shasum -a 256` on the five `test/family/locked_fc01/family_vesting_claim.*` | 5/5 match the record, incl. the NEW cabol pin `8d249a7e…` (the landed purpose-paragraph fixture text; §7's cabol `e04afa5e…` is the pre-landing pin, historical) |
| fixture routes | `dune exec {cabol,pascard,adabasic} -- parse …` / `{karda,cardalog} -- check …` | exit 0 ×5; the cabol route runs against the landed fixture (SCRIPT-PURPOSE paragraph + TAG SPENDING) |
| probe suite | `dune exec test/test_call_cps.exe --` | `Ran: 266 tests … OK` — the lane's 265 plus the landing's new "SP migrated samples pass the purpose validation" test |

The lane's ship (the five probes) and its recorded verdicts are
unchanged by the re-base: no flips, no new gaps, sweep state
identical to §7.
