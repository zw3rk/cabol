# VP-REPORT — lane V-P (pascard value/token predicates)

Worktree `cabol-vp-gap01`, branch `family/vp-gap01` (base `0de2afb39`).
Work order: `work-orders/WO-VP.md`; laws: `work-orders/COMMON-LAWS.md`.

## 1. Summary

Five sanctioned value/token predicates on the canonical route (PAS-17 shells
1/2), spelled in the evidenced `require Context.Tx.<Name>(…);` family
(mirroring `ValuePaidToAtLeast` / `MintsExactlyOne` / `AuthoritySpent` at
`surface_bridge.ml`), lowered by a new pascard-side residual builder
(`src/pascard/value_predicates.ml`, sealed `private_modules`) through
`Canonical_v2.check_typed` / `compile_typed` route dispatch, gated by the
shared backend S-02 purpose gate, with derived source maps from per-leg
`TLocated` spans.

| Form (canonical spelling) | Meaning |
|---|---|
| `Context.Tx.OutputPaysAssetAtLeast(party, cs, tn, n)` | SOME output paid to `party` carries ≥ n of asset (cs, tn) |
| `Context.Tx.AssetPaidToAtLeast(party, cs, tn, bound)` | Σ over DISTINCT outputs paid to `party` ≥ bound |
| `Context.Tx.OutputPaysLovelaceAtLeast(party, n)` | lovelace-only existence twin |
| `Context.Tx.MintsAssetAtLeast(cs, tn, bound)` | TxInfo.mint (field 4) quantity of (cs, tn) ≥ bound |
| `Context.Tx.SpendsAssetAtLeast(cs, tn, bound)` | Σ over DISTINCT inputs' TxOut values ≥ bound |

Files touched (all inside the ACL):

- `src/pascard/surface_ast.{ml,mli}` — five `v2_requirement` constructors.
- `src/pascard/surface_bridge.ml` — canonical token-walk parse of the five
  spellings (`v2_context_requirement`), fixed operand order.
- `src/pascard/surface_resolve.ml` — operand resolution: party via the
  existing `expect_bytes_operand` (consts / quoted 56-hex / `Datum.<field>`
  / teaching idents); cs/tn via a new `expect_asset_bytes_operand`
  (quoted even-length hex ≤ 32 bytes, consts, `Datum.<field>` typed
  `PaymentKeyHash`, teaching idents, hex-shaped idents refuse); bounds via
  `expect_int_operand` + the non-negative law (PASC-P5-E009).
- `src/pascard/pascore.{ml,mli}` — five typed `v2_predicate` constructors
  + equality.
- `src/pascard/value_predicates.ml` (new, `private_modules`) — CPS walks;
  scan/check/compile program entry points; placement scan; datum prologue.
- `src/pascard/canonical_v2.ml` — route dispatch (value programs route to
  `Value_predicates`; misplacement/mixing refuses located), requirement
  pretty-printer, predicate-span retention.
- `src/pascard/datum_bound_core.ml`, `v2_teaching_core.ml`, `v2_teaching.ml`
  — total matches for the new constructors (value programs never reach the
  teaching routes; the arms are fail-closed refusals).
- `src/pascard/dune` — module registration; `value_predicates` in
  `private_modules` (installed CMI inventory unchanged — see §6).
- `test/pascard/test_vp_value_predicates.ml` (new) + `test/pascard/dune`
  stanza — the value-level test suite.

Commits on `family/vp-gap01`:

- `546713ee0` gap-closure(vp): pascard value/token predicate family (5 forms)
- `575133ff8` gap-closure(vp): seal value_predicates as a private module

Round-2 (review-fix) commits on the same branch:

- `098170f9b` gap-closure(vp, r2): F-1 — declared purpose refuses located on
  the value route
- `548fa53d7` gap-closure(vp, r2): F-3 — negative-bound guard on the two
  existence legs
- `9df81e503` gap-closure(vp, r2): F-2 — a second cs-identical Value entry
  rejects

## 2. Semantics table

Value walks decode the real Plutus V3 ledger shapes (mirroring
`src/backend/residual_sc_fragment.mli`'s documented ABI): ScriptContext =
Constr 0 [TxInfo; Redeemer; ScriptInfo]; TxInfo inputs=0, outputs=2,
mint=4; TxInInfo = Constr 0 [TxOutRef, TxOut]; TxOut = Constr 0
[Address, Value, …]; Address = Constr 0 [Credential, …]; Credential =
Constr 0 [PubKeyHash] | Constr 1 [ScriptHash]; Value = Map CurrencySymbol
(Map TokenName Integer); Ada = ("", ""). Programs ride the S-02 Spending
purpose gate; the EFFECTIVE purpose is source-wins (round-2 F-1): the
program's own `purpose` declaration wins over any caller override, and a
program that declares none defaults to Spending — exactly
`admit_canonical_typed`. A non-Spending effective purpose refuses located
(PASC-P5-E013) at check and compile — so a source-declared `purpose
minting` with value predicates refuses instead of silently compiling a
Spending-gated residual (the canonical route is Spending-only; the
PASC-P5-E013 law stands).

| Form | Argument types | Return | Lowering (one sentence) | Absent / malformed |
|---|---|---|---|---|
| `OutputPaysAssetAtLeast` | party: bytes op; cs, tn: bytes ops; n: int op | require guard (Bool) | `fix` loop over TxInfo.outputs; per output: TxOut/Address tag checks, credential bytes (PubKey tag 0 OR Script tag 1) equal `party`, then the Value-map lookup qty ≥ n short-circuits to the next leg; the negative-bound guard is hoisted before the walk (round-2 F-3) | absent asset = 0 for that output; non-Constr shapes / non-Map Value / non-bytes key / non-int qty error the UPLC builtin (fail closed); WRONG tags reject before projection; a negative live (datum) quantity rejects before the walk |
| `AssetPaidToAtLeast` | same, bound: int op | require guard | same walk threaded with (sum, seen-list): sums qty over party-matching outputs, skipping `PEqualsData`-identical serialized outputs (the backend's documented Set semantics for the same-class lovelace walk), then `bound ≤ sum` | absent = 0 (bound 0 accepts); duplicate matching entries reject at both map levels (a second matching token within one token map; a second cs-identical symbol entry — the backend mint-walk law, round-2 F-2); negative datum bound rejects at run time (`PLt` guard), negative literal bound refuses at check time (PASC-P5-E009) |
| `OutputPaysLovelaceAtLeast` | party: bytes op; n: int op | require guard | the existence walk with the asset pair ("", ""); same hoisted negative-bound guard (round-2 F-3) | absent lovelace = 0; malformed as above; a negative live (datum) quantity rejects before the walk |
| `MintsAssetAtLeast` | cs, tn: bytes ops; bound: int op | require guard | projects TxInfo field 4 and applies the shared Value-map lookup, then `bound ≤ qty` | absent entry = 0; malformed mint Value fails closed; duplicate matching entries reject at both map levels (round-2 F-2) |
| `SpendsAssetAtLeast` | cs, tn: bytes ops; bound: int op | require guard | `fix` loop over TxInfo.inputs (field 0); per TxInInfo (Constr 0 [TxOutRef, TxOut]): dedup by serialized TxInInfo, then the TxOut's Value-map lookup accumulates the sum, then `bound ≤ sum` | absent = 0; malformed TxInInfo fails closed; no party filter (any input owner counts) |

Operand policy (policy-visible, per WO §Design 4):

- **Absent-as-0**: missing (cs, tn) entries count as quantity 0, so bound 0
  always accepts and bounds ≤ 0 reject only via the negative-bound guard —
  which round 2 applies on every leg (round-1 F-3): the three sum legs at
  the threshold, the two existence legs hoisted before the walk. Literal
  negative bounds refuse at check time (PASC-P5-E009); a negative live
  (datum) bound rejects at run time on every leg.
- **Reject-on-malformed**: wrong constructor tags (TxOut/Address/TxInInfo
  not Constr 0, Credential tag ∉ {0,1}) reject the leg; non-Constr /
  non-Map / non-bytes / non-Integer payloads error the UPLC builtin — the
  validator fails closed either way.
- **Duplicates reject at both map levels** (round-2 F-2): a second
  matching token name within one token map, and a second symbol entry
  identical to the queried symbol, reject the leg — the backend mint-walk
  law ("a second entry for our own policy is rejected rather than
  merged"; `Residual_sc_fragment.ml`: "reject it rather than letting the
  first match stand"). Reachable only with hand-forged Value Data
  (ledger-legal Values have unique map keys); round 1 scanned only the
  FIRST cs-identical entry, so the round-1 report's reject claim
  overstated the code — the walk now continues after a cs match and
  rejects the duplicate.
- **Party matching** is raw byte equality against either credential kind —
  a party may be a key hash (28 B) or a script hash (28 B). Quoted
  party literals must be exactly 56-hex (the `decode_quoted_pkh` law);
  teaching ident parties bake raw ASCII bytes (same as `SignedBy(ben)`).
- **Hex discipline for cs/tn**: quoted literals decode from even-length
  hex, ≤ 32 bytes (ledger cap; "" is the empty name); bare identifiers
  stay teaching raw-byte spellings; hex-shaped identifiers refuse located
  (the PAS-08 "unquoted hex must not become a UTF-8 teaching atom" law).
- **Bounds**: `Integer` literal, integer const, or `Datum.<int-field>`
  (the `>=`-only comparison law, PAS-15(11) — no other operator exists).
  Datum byte operands (`cs`/`tn`/party) must index into the single
  declared record carrying the field; ambiguous/undeclared fields refuse
  located (PASC-P5-E025).

## 3. Test evidence

All commands serialized (`-j 1`, `DUNE_CACHE=enabled`, `direnv exec .`),
run in this worktree during this lane.

- `dune build -j 1` → exit 0 (full project).
- New suite `test/pascard/test_vp_value_predicates` (12 cases after round 2,
  OUnit, sequential): **OK, 12/12** —
  `Ran: 12 tests in: 3.26 seconds. OK`.
  Coverage: parse-positive across both canonical shells and all operand
  spellings (teaching idents, quoted hex incl. empty token name,
  `Datum.<field>`, composite two-leg program, `purpose spending` shell);
  concrete-case accept/reject through
  `Canonical_v2.compile_source` + `Eval_reference.evaluate_validator_with_data`
  on `Sc_fixture` chain shapes (quantity/policy/token/party opposites,
  script-credential party match, distinct-vs-identical dedup, datum-bound
  bounds incl. minimum 13 = sum (inclusive ≥) and negative minimum reject,
  absent-asset = 0, quoted-hex/teaching equivalence); residual structure
  markers (`unMapData`, `unBData`, `equalsByteString`, `unIData`,
  `unConstrData`) + `residual_mode = Residual` + source-map-v3 present;
  located diagnostics (PASC-P5-E010 arity at `file:8`, PASC-P5-E005 bad /
  odd / hex-shaped operands at `file:8`, PASC-P5-E009 negative bound,
  PASC-P5-E025 case placement at `file:11` and legacy-mixing at `file:8`);
  FC05 vault additivity (still compiles).
- Round-2 review-fix tests (three new cases): **declared purpose
  source-wins** — a shell-2 program declaring `purpose minting` with a
  value predicate refuses with a located PASC-P5-E013 (primary at the
  program keyword, line 1) and compiles no artifacts; the same shape
  declaring `purpose spending` admits and evaluates (F-1). **Duplicate
  Value entries reject at both map levels** — hand-forged
  `[(cs,{(tn,5)}), (cs,{(tn,7)})]` mint with bound 5 rejects (round 1
  accepted 5), duplicate tn within one map rejects, single entries 5/7
  accept, an unrelated second policy is skipped, and the same law holds on
  the output route (F-2). **Existence legs negative datum bound** —
  `OutputPaysAssetAtLeast(…, Datum.minimum)` rejects at minimum −5 with the
  output carrying the asset (positive minimums 5/11 keep the existence
  semantics); the lovelace twin rejects at −5 too (F-3).
- Non-vacuity check (round-2 evidence): the three new tests were run
  against the ROUND-1 tree (`git worktree add --detach` at the pre-fix
  commit `edbcb88bd`, round-1 `value_predicates.ml` + the new test file):
  `FAILED: Cases: 12 Tried: 12 … Failures: 3` — exactly the three new
  cases, with `second cs-identical entry rejects: expected failure; got
  Success(unit)`, `datum minimum -5 rejects: expected failure; got
  Success(unit)`, and `declared minting purpose refuses located: expected
  PASC-P5-E013; got [BE-UPLC-STRUCT-W warnings]` (the silently compiled
  Spending-gated residual the review's probe saw). Scratch worktree
  removed afterwards.
- Round-2 gate re-run (this worktree, after the review-fix commits):
  `dune build -j 1` → exit 0; `dune test -j 1 ./test/pascard --force` →
  exit 1 with `Ran:`-lines 56 suites, 53 OK, 3 FAILED — the identical
  three pre-existing failures (`flagship-envelope:5:native artifact and
  sizes`, `threshold-v2:15:v2 size and cost envelopes`,
  `pascard-pc03-installed-api:0:Lower and Pascard CMI digests match
  approved PC-03`); the VP suite runs 12/12 OK inside it. Fixture pins
  re-hashed: all five digests byte-identical to §4; all five route exits
  still 1 with the recorded baseline diagnostics (`PASC-E2001` at
  `:2:5`, `[ABAS-E2101]`, karda syntax 1:1, `CLOG-LC2-E-PARSE`). The
  round-1 FULL-project `dune test -j 1 --force` record below was NOT
  re-run this round (the round-2 brief scopes the gates to the serialized
  build, the language-scoped suite, the fixture pins, and the
  ruling-specific tests; the round-1 full run plus its at-base
  verification remains the standing evidence that no full-tree failure
  is attributable to this lane).
- `dune test -j 1 ./test/pascard --force` (round 1) → exit 1 with **exactly
  the same three failures as the base commit**, verified by re-running the
  suite at `0de2afb39` in a scratch worktree: `flagship-envelope:5`,
  `pascard-pc03-installed-api:0` (approved CMI digest pins),
  `threshold-v2:15` (size envelopes). OK-count: 53 suites green on my
  branch vs 52 at base (the +1 is the new VP suite). Zero new failures.
- Full `dune test -j 1 --force` (whole project, round 1) → 338 suites OK;
  every failing case was re-run at base and fails there too, or is
  contention-flaky and passes isolated on my branch: backend
  `constant provenance` / `CPS producer seams` (fail at base),
  adabasic `a4g-fc05-residual` incl. `:12:source map references` (fails at
  base), `test_blaster_theorem_keywords:2` (fails at base), family
  `driver-d2` (fails at base) and `driver-d3` (passes isolated on my
  branch, 27/27 OK in 49.63 s). **No failure is attributable to this
  lane.** (The full run's Blaster segment ran inside the harness's own
  3600 s wall-clock bound; no unbounded lake was started.)

## 4. Fixture pin check

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— before and after **identical**:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  …cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  …pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  …abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  …karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  …clog
```

Route exits (before → after, all unchanged; the exit-1 diagnostics are the
recorded pre-lock baseline):

| Route | Before | After |
|---|---|---|
| `cabol parse …cabol` | 1 | 1 |
| `pascard parse …pascard` | 1 (`:2:5 [PASC-E2001]`) | 1 (`:2:5 [PASC-E2001]`, same message) |
| `adabasic parse …abas` | 1 (`[ABAS-E2101]`) | 1 (`[ABAS-E2101]`) |
| `karda check …karda` | 1 (syntax line 1 col 1) | 1 (same) |
| `cardalog check …clog` | 1 (`CLOG-LC2-E-PARSE`) | 1 (same) |

## 5. GAP-class retirement claim

Census `census-stage0.json` (stage 0):

- **`value-multi-asset`** (pascard 74 bullets; TOTAL 364) — retired for the
  output-existence, output-sum, mint and input quantities on the canonical
  surface: a translation can now state "output to party carries ≥ n of
  (cs, tn)", "party receives ≥ bound of (cs, tn) in total", "minted ≥
  bound", "spent ≥ bound". This unblocks the LIMITATIONS-bullet shape
  "value reads on outputs" / "asset quantities across outputs, inputs and
  the mint field" for W4/W7-class AMM/lending rows (fee/reserve/balance
  comparisons against datum bounds).
- **`mint-field-views`** (pascard 32 bullets) — narrowed: the
  spending-context view of TxInfo.mint is now a sanctioned predicate
  (`MintsAssetAtLeast`); exact-quantity and negative (burn) views remain
  gaps (only ≥ bounds ship).
- **`list-traversal`** (pascard 19) — narrowed implicitly: the walks are
  sanctioned bounded traversals of outputs/inputs/maps, so rows whose only
  list need was "scan outputs/inputs for an asset" are expressible; general
  collection iteration (PAS-15(6)) remains closed.
- Not claimed: `reference-input-access`, `positional-io-access`,
  `credential-identity-equality` (no new reference-input or positional
  surface; party equality rides the existing byte-equality convention).

Net acceptance relation per predicate: strictly stronger than the previous
surface (which could not express these policies at all) and exactly the
WO-fixed semantics (see §2); every malformed-data path fails closed, so
the new surface never accepts a transaction the old artifact class would
have rejected on shape grounds.

## 6. Uncertainties / findings

1. **ACL boundary (the design consequence reviewers should scrutinize):**
   the backend fragment module (`Cabol_backend.Residual_sc_fragment`) is
   closed — no raw-term constructor is exposed — and `src/backend` is
   outside this lane's ACL. The five walks are therefore composed in
   `src/pascard/value_predicates.ml` with `Cps_builder`/`Cps_ast` directly
   (the `Residual_list_rec` / `Bound_coll.to_recursive_sum_cps` idiom) and
   mirrored the backend's ABI documentation line by line. Consequences:
   (a) a value predicate cannot compose in one program with a legacy
   fragment leg (`SignedBy` etc.) — the program refuses located
   (PASC-P5-E025) rather than lowering a partial conjunction; (b) case /
   function placement refuses located for the same reason. Both refusals
   are findings for substrate work (exposing a fragment-from-term seam in
   `src/backend` would let a later lane wire composition), not semantics
   decisions.
2. **Pre-existing suite failures.** Three pascard suites fail at the base
   commit `0de2afb39` exactly as on my branch (approved CMI-digest pins and
   size envelopes: `flagship-envelope:5`, `pascard-pc03-installed-api:0`,
   `threshold-v2:15`), plus backend/adabasic/blaster/driver failures all
   verified at base; `driver-d2`/`driver-d3` pass isolated on my branch
   (contention-flaky fault-injection suites). Not fixed inside this lane —
   unrelated code, unrelated language.
3. **`value_predicates` sealed `private_modules`** so the OX-E09 installed
   CMI inventory pin stays byte-identical; the module is internal to the
   library (sole consumer `canonical_v2`), matching the existing
   `product_compile`/`lexer`/`parser` convention. No approved pin or test
   assertion was edited anywhere in this lane.
4. **Artifact size observation.** The five walks are fix-loop recursive
   (O(1) program size in ledger entries; CEK cost O(entries)); the pretty
   residual for a two-leg program measures ~1.19 MB vs ~245 KB for the
   three-leg FC01 fragment route — per-leg code is larger than the
   backend's shared-helper walks because each walk inlines its own
   projections. The backend emits structural warnings (deep nesting,
   builtin applications) on both routes. If the reviewer wants fragment-grade
   sizes, the fragment-seam substrate item in (1) is the unblock; no
   ceiling test was weakened.
5. **Source map**: derived from the per-leg `TLocated` spans via the
   backend's derived-locations path (loc_map supplied carries only
   `output_file`); the test asserts a non-empty Source Map v3 ships with
   the residual. Per-predicate spans are exact; inner generated binders
   attribute to the enclosing require line.
6. **Menhir route (PAS-17 shells 3/4) not extended — controller ruling
   (round-2 F-4): route-landing (Q-R) scope, disclosed limitation, no code
   change.** The script-record grammar (`parser.mly`) does not accept the
   new spellings; corpus artifacts on shells 3/4 keep rejecting them
   (additive: a previously rejected program stays rejected). Controller
   ruling 2026-10-03: shells 3/4 support for the predicate family lands
   with the route-landing (Q-R) work — which also needs the backend
   fragment seam those plans lower through — not in this lane. Shells 1/2
   are the route-register shells the corpus campaign translates to
   (PAS-17).
7. Datum byte operands are typed `PaymentKeyHash` in the declared record
   (the only evidenced byte field type on this surface, PAS-04); a 28-byte
   currency symbol reads naturally as a `Datum.<field>`, token names
   longer than 28 bytes must be literals.
8. **Round-2 review dispositions** (dossier
   `lode/critical-review/gap-closure-w1/vp/REVIEW.md`, verdict REVISE):
   - **F-1 (blocking) — fixed** (`098170f9b`): the value route computes
     the effective purpose source-wins (mirroring
     `Canonical_v2.admit_canonical_typed`) and refuses a non-Spending
     effective purpose located (PASC-P5-E013) at check and compile; the
     missing located-diagnostic test is added and was verified to fail on
     the round-1 tree. No substrate/ACL-exception change was needed.
   - **F-2 — fixed** (`9df81e503`): the reject option, aligned with the
     backend law the report cites — the walk continues after a cs match
     and a second cs-identical symbol entry rejects (plus the pre-existing
     within-map duplicate rejection, now actually exercised by a test);
     report/comments restated to the implemented law.
   - **F-3 — fixed** (`548fa53d7`): the extend option — `guard_non_negative`
     now wraps the two existence legs (hoisted before the walk); report
     updated to say the guard applies on every leg.
   - **F-4 — recorded, no code change** (item 6 above): controller ruling
     puts shells 3/4 support in route-landing (Q-R) scope; the report's
     §2 semantics-table purpose line the finding contradicted is
     rewritten (source-wins effective purpose, refuses located).

## 7. REGISTER PROPOSAL

Verbatim-ready amendment for
`lode/language-family/corpus-translation-2026-09-17/sections/pascard.md`.
PAS-15(12) is amended; a new positive rule is inserted after PAS-14.

---

### PAS-15(12) (amended — was "Value operations (`covers`, `Value.Zero`, `Value.Singleton`) — does not exist")

12. `Value` *constructor/comparison expressions* (`covers`, `Value.Zero`,
    `Value.Singleton`, `Context.Tx.Mint = Expected` value arithmetic)
    (dossier §9.1, §11.1) — still never written; the sanctioned value
    surface is the predicate family of PAS-22, not value expressions.

### PAS-22 — Value/token predicates (sanctioned forms, exact spellings)

**DO** — state asset quantities as `require` guards in the evidenced
`Context.Tx.<Name>(…)` family, one per line (PAS-07), operands a datum
field (`Datum.x`) or a literal (hex in quotes for byte operands, `Integer`
for quantities — PAS-14); `>=` bounds only (PAS-15(11)):

```pascard
  require Context.Tx.OutputPaysAssetAtLeast(Datum.buyer, "c0ffee00c0ffee00c0ffee00c0ffee00c0ffee00c0ffee00c0ffee00c0ffee00", "544f4b454e", Datum.one_token);
  require Context.Tx.AssetPaidToAtLeast(Datum.buyer, policy_id, token_name, Datum.price);
  require Context.Tx.OutputPaysLovelaceAtLeast(Datum.buyer, 2000000);
  require Context.Tx.MintsAssetAtLeast(policy_id, token_name, 1);
  require Context.Tx.SpendsAssetAtLeast(policy_id, token_name, Datum.reserve);
```

Semantics (fixed; do not re-negotiate per artifact): `OutputPaysAssetAtLeast`
= some single output paid to the party carries ≥ n; `AssetPaidToAtLeast` =
sum over DISTINCT outputs paid to the party (serialized-identical outputs
count once); `OutputPaysLovelaceAtLeast` = lovelace-only existence twin
(Ada is ("", "")); `MintsAssetAtLeast` = the TxInfo mint field;
`SpendsAssetAtLeast` = across spent inputs. Party matches a PubKey or
Script credential by raw bytes. Absent asset = 0; malformed ledger shapes
fail closed; duplicate matching map entries reject (either map level).
The guards are Spending-only: a program declaring another purpose refuses
(PASC-P5-E013).

**DON'T** — no value expressions or arithmetic (`Value.Singleton(…) + …`,
`mint = expected`, PAS-15(12)); no other comparison direction (`<`, `=`,
`<=` — split or restate the datum instead); no invented names
(`ValuePaidToAsset`, `TokenPresent`, `HasToken(…)`); no unquoted
hex-shaped identifiers as cs/tn (`MintsAssetAtLeast(c0ffee…, 544f…, 1)`
refuses — quote them); no loops or manual output scans to reimplement the
walks (PAS-15(6)); and do not place the guards inside `case` arms — value
predicates are flat-body guards (PAS-07); a program that also needs a
legacy predicate leg records the composition as a capability gap
(PAS-15) until the routes compose.

---

## 8. integration (V-P x R-P)

Merge of the sibling redeemer-fields lane into this branch, and the
type-level fallout it has in the V-P lowering.

**Merge.** `git merge --no-ff family/rp-gap01` →
`33af458dda9eedf286c2baa9728e7ca2d566e03a` ("Merge branch
'family/rp-gap01' into family/vp-gap01"). Clean text merge (ort strategy),
no conflicts — R-P's diff touches pascard files additively
(`pascore.{ml,mli}`, `surface_*`, `canonical_v2.ml`, `v2_teaching*.ml`,
`src/backend/residual_sc_fragment.{ml,mli}`, its lane test and reviews).

**What R-P added.** `Bytes_redeemer_field {index; index_span}` on
`P.bytes_operand`; `Int_redeemer_field {index; index_span}` and
`Int_redeemer_tag span` on `P.int_operand` (`src/pascard/pascore.ml`,
`src/pascard/pascore.mli`). The V-P operand matches in
`src/pascard/value_predicates.ml` did not cover the new variants.

**Sites fixed (6; the controller-merge count was 3 — this worktree
surfaced 6 via warning 8, all in `src/pascard/value_predicates.ml`):**

1. `value_predicates.ml:433` — `bytes_operand_term`: `Bytes_redeemer_field`
   arm → `Error (unsupported_redeemer ~field:(Some index))`.
2. `value_predicates.ml:450-452` — `int_operand_term`:
   `Int_redeemer_field` and `Int_redeemer_tag` arms, same channel.
3. `value_predicates.ml:1147` — `datum_needs.bytes_op`:
   `Bytes_redeemer_field _ -> ()`. This collector is unit-returning (it
   only accumulates datum-decode slots); a redeemer read consumes no datum
   slot, so `()` is the only type-correct arm — the refusal itself is
   `check_datum_operands`'s (site 5/6), which runs at check time.
4. `value_predicates.ml:1152` — `datum_needs.int_op`: same for
   `Int_redeemer_field _ | Int_redeemer_tag _`.
5. `value_predicates.ml:1195-1197` — `check_datum_operands.check_bytes`:
   located refusal, span = the operand's `index_span`.
6. `value_predicates.ml:1207-1212` — `check_datum_operands.check_int`:
   located refusals for field and tag, span = `index_span`.

Sites 1–4 share a new message helper `unsupported_redeemer`
(`value_predicates.ml:412`) so the refusal wording lives in one place.

**Refusal semantics.** A value predicate consuming a redeemer operand is
not yet supported — the lanes' recorded composition posture. No mixed
lowering is attempted (substrate composition is W2's S-C lane). The
refusal reuses each site's existing diagnostic channel:

- The operand builders' `Error` string, which `operand_bytes` /
  `operand_int` (`value_predicates.ml:799-811`) already wrap into a
  located diagnostic with the route's placement channel
  (`PASC-P5-E025`, `B.Diagnostic.Lowering`) — so a redeemer operand that
  somehow reaches lowering refuses located rather than failing
  pattern-match.
- `check_datum_operands`' `B.Diagnostic.t list`, surfaced at check before
  any CPS assembly (`compile_program` lowers only when purpose/placement/
  datum checks are all empty), located at the operand's `index_span` —
  R-P's located-at-the-read posture (the field exists to locate the read;
  R-P's own teaching-route arms refuse `Unsupported index_span`,
  `v2_teaching_core.ml:186-191`).

Message (both channels): `redeemer field <n> is unsupported in this
position: value predicates cannot consume redeemer operands (unsupported
teaching lowering)` / the `the redeemer tag …` twin — the documented
PASC-P5-E022 posture wording. Provenance note: through V-P's placement
channel the emitted *code* is `PASC-P5-E025` (the ask directed reusing the
builders' existing Error path); the literal `PASC-P5-E022` code is emitted
by R-P's canonical/teaching routes (`v2_teaching_core.ml:23`).

**Gate evidence** (all run in this worktree, serialized, `-j 1`,
`DUNE_CACHE=enabled`):

- `dune build -j 1` — green (was failing with 6 × warning 8
  [partial-match] before the fix).
- `dune test -j 1 test/pascard/ --force` — 56 runners; 53 OK. Exactly the
  three recorded pre-existing failures: `flagship-envelope:5`,
  `threshold-v2:15`, and `pascard-pc03-installed-api:0`, the last one
  failing as the expected `Cabol_pascard__Lower CMI digest must match
  PC-03` digest mismatch after R-P's `.mli` changes. The PC-03 pin was
  NOT touched here — re-pinning is the controller's job at merge.
- `dune exec -j 1 test/pascard/test_vp_value_predicates.exe` — 12 tests, OK.
- `dune exec -j 1 test/pascard/test_rp_redeemer_fields.exe` — 18 tests, OK.

---
