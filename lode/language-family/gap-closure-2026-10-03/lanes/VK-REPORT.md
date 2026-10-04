# LANE REPORT — V-K (karda checked value views)

Worktree `/Users/angerman/Projects/zw3rk/cabol-vk-gap01`, branch
`family/vk-gap01` (base `15406823b` + controller commits to `0de2afb39`).
Work order: `work-orders/WO-VK.md`; laws: `work-orders/COMMON-LAWS.md`.

## 1. Summary

The locked karda surface's context access is the checked view
`` tx[`validity;`from] ``. This lane gives the same shape to TxInfo value
reads: a **checked value view** expression
`` tx[`domain;`key(args)] `` on the canonical array route (the route
`karda check` owns today for array programs), typed at access, and lowered
by a new karda-owned route that fuses a require's view comparisons into one
residual program of complete, no-cap ledger walks over the V3 ScriptContext.

View set shipped (8 forms over 3 domains):

```
tx[`outputs;`lovelace_at("pkh56")]         Scalar Lovelace
tx[`outputs;`asset_at("pkh56";"cs";"tn")]  Scalar Integer
tx[`outputs;`asset("cs";"tn")]             Scalar Integer (any output)
tx[`outputs;`count_at("pkh56")]            Scalar Integer
tx[`inputs;`lovelace_at("pkh56")]          Scalar Lovelace
tx[`inputs;`asset_at("pkh56";"cs";"tn")]   Scalar Integer
tx[`inputs;`count_at("pkh56")]             Scalar Integer
tx[`mint;`asset("cs";"tn")]                Scalar Integer
```

Files touched (all inside the ACL):

- `src/karda/syntax.ml` / `syntax.mli` — `Value_view` expression, parser
  (additive: `tx` followed by `[` was previously a trailing-token parse
  refusal), serializer, validator.
- `src/karda/typed.ml` / `typed.mli` — `resolved_view`, `Checked_value_view`,
  checked-at-access rules (KARD-E2700..E2705), program-level `tx`-shadowing
  pass, strict `>` typed only with a view operand (KRD-16).
- `src/karda/array_ir.ml` / `.mli` — `Value_view` / `Greater_than` IR nodes
  (host IR evaluator and audit refuse them; the view route consumes them).
- `src/karda/value_view.ml` / `.mli` (new) — the lowering route.
- `src/karda/surface.ml` / `.mli` — `` `Value_view `` canonical-route case
  (dispatch by mention, after flagship / minting-array ownership).
- `src/karda/dune` — module registration.
- tree-scan consumers taught the new constructors without behavior change:
  `family_policy_impl.ml`, `narrowing_impl.ml`, `script_argument_impl.ml`,
  `semantic_specialization.ml`, `compatibility.ml`, `audit_plan.ml`.
- `test/karda/test_value_views.ml` (new, 12 suites); `test/karda/dune`;
  exhaustiveness arms in `test_k1a_serializer_core.ml`, `test_karda.ml`,
  `test_fc03_residual.ml`, `test_ox_owned_overflow_p0.ml`.

Commits (on `family/vk-gap01`, no attribution trailers):

1. `6f886c520` — karda value views: grammar + checked-at-access typing.
2. `ab71835dd` — karda value views: the lowering route.
3. `0d52875ff` — karda value views: value-level tests + input-walker WF fix.
4. `7e6ae2bec` — round-1 lane review dossier (REVISE,
   `lode/critical-review/gap-closure-w1/vk/REVIEW.md`).
5. `0c3acb32a` — round-2 fix: pin refusals for both `asset` arity arms,
   the mint-domain unknown-key branch, and one inputs-side spelling,
   with exact line/column spans (review findings 1–2).
6. this commit — report updated for the round-2 fix.

## 2. Semantics table

| Surface spelling | Argument types | Return | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|
| `` tx[`outputs;`lovelace_at(p)] `` | p = quoted 56-hex payment credential | Scalar Lovelace | substrate `value_paid_to_pubkey` fix-walk over `txInfo.outputs` with the ADA `("","")` asset refs; compared `PLte/PLt literal` in require | malformed address/value Data → CEK failure (reject); absent party → 0 |
| `` tx[`outputs;`asset_at(p;"cs";"tn")] `` | p 56-hex credential; cs 56-hex; tn even-length hex 1..32 bytes | Scalar Integer | same walker with the `(cs,tn)` asset refs | malformed Value map → CEK failure; absent (party, asset) → 0 |
| `` tx[`outputs;`asset("cs";"tn")] `` | as above, no party | Scalar Integer | lane-owned no-address-filter sum walker over every output | malformed Value map → CEK failure; absent → 0 |
| `` tx[`outputs;`count_at(p)] `` | p 56-hex credential | Scalar Integer | lane-owned count walker (delta 0/1 per output at p) | malformed Address → CEK failure; absent party → 0 |
| `` tx[`inputs;`lovelace_at(p)] `` | p 56-hex credential | Scalar Lovelace | same as outputs-lovelace but over `txInfo.inputs`, reading the resolved TxOut at TxInInfo field 1 | malformed TxInInfo/TxOut → CEK failure; absent → 0 |
| `` tx[`inputs;`asset_at(p;"cs";"tn")] `` | as outputs-asset-at | Scalar Integer | same over inputs | as above |
| `` tx[`inputs;`count_at(p)] `` | p 56-hex credential | Scalar Integer | count walker over inputs | as above |
| `` tx[`mint;`asset("cs";"tn")] `` | cs 56-hex; tn even-length hex | Scalar Integer | substrate `mint_asset_value_lookup` two-level pair lookup over `txInfo.mint` | malformed mint field → CEK failure (`unMapData` of non-Map); absent token → 0; burn reads negative |

Consumption law: a view is a **read, not a fold** — the only attested
consumption is a require comparison `view >= integer-literal` (or the
attested strict `>` of KRD-16), composed with `&` / `|`; anything else is a
located `KARD-E2704` (sums over views, equality, membership, `where`,
arrays all refuse with their own existing codes). Views type with the
route's unit discipline (KRD-09): `lovelace_at` is Lovelace, everything else
Integer; literals take the other operand's unit. Comparisons short-circuit
through letconts; a REACHED view is accessed whole, and malformed ledger
structure fails the CEK — fail-closed, mirroring the validity view's
rejection of malformed bounds. Walks are complete fix-point traversals (no
numeric cap, KRD-10's law); nothing is truncated.

Keys are lowercase underscore-spelled backtick symbols (`lovelace_at`, not
`lovelace-at`): the canonical lexer reads `-` outside identifiers as a
signed-integer start, so hyphenated keys would change existing parses
(additive-only law).

## 3. Test evidence

All commands run serialized (`DUNE_CACHE=enabled`, `-j 1`) in the lane
worktree.

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` — green (final run
  after the last commit: no diagnostics).
- `DUNE_CACHE=enabled direnv exec . dune exec test/karda/test_value_views.exe`
  — `Ran: 12 tests in: 1.03 seconds. OK`. The 12 suites: outputs
  lovelace/asset-at/asset-anywhere sums, inputs lovelace+asset, mint
  quantity, count-at, strict-after (KRD-16 boundary: `> 999` accepts at
  1000, `> 1000` rejects), conjunction/disjunction, malformed-structure
  fail-closed + short-circuit accept, lowered-residual structure
  (`headList`/`unMapData`/`lessThanEqualsInteger` present, stamp
  `[RESIDUAL-SC]`), check-positive matrix (9 minimal module files), located
  diagnostics (E2700 key/domain — including the mint-domain unknown-key
  branch — E2701 arity on `asset_at` and on the no-party `asset` key
  through BOTH the outputs and the mint match arms, E2702 hex width on
  outputs and inputs, E2703 `tx` shadowing, E2705 `script` party, E2704
  non-attested consumption, E2002 non-fold, E2013 units, E2206
  non-Boolean require, E2511 for non-view `>`; the round-2 additions pin
  exact line/column spans, e.g. `line 2, column 22-line 2, column 27`,
  rather than line-level substrings), plus the lowercase parse refusal.
  Semantic tests evaluate
  compiled residuals with `Eval_reference.evaluate_validator_with_data` on
  concrete V3 Data fixtures (accept = unit success, reject = failure).

  Round-2 revision evidence (after review, at `0c3acb32a`): the same
  commands re-run serialized — `dune exec test/karda/test_value_views.exe`
  → `Ran: 12 tests in: 0.20 seconds. OK` (12 suites; the four new
  refusal pins live inside `located diagnostics for malformed uses`);
  `dune build -j 1` → exit 0; `dune test -j 1 test/karda/` → exit 0;
  full `dune test -j 1` → exit 1 with the identical 13 pre-existing
  failures / 7 suites listed in §6.3, none karda (failures captured:
  `constant provenance:6/:7`, `CPS producer seams:13/:12/:11/:10/:1/:0`,
  `threshold-v2:15`, `flagship-envelope:5`, `a4g-fc05-residual:12`,
  `test_blaster_theorem_keywords:2`, `pascard-pc03-installed-api:0`).
  Round-2 diff: `git diff --name-only 7e6ae2bec..HEAD` →
  `test/karda/test_value_views.ml` only. The four new pins were captured
  verbatim from `dune exec karda -- check` probes before writing them:

        KARD-E2701 line 2, column 22-line 2, column 27: checked view `outputs;asset takes 2 arguments, got 1
        KARD-E2701 line 2, column 19-line 2, column 24: checked view `mint;asset takes 2 arguments, got 1
        KARD-E2700 line 2, column 18-line 2, column 26: unknown checked-view key `count_at` for `mint`; the sanctioned key is `asset` — unknown keys fail checking, there is no fallback (KRD-06)
        KARD-E2702 line 2, column 32-line 2, column 38: checked-view party credential must be exactly 56 hexadecimal characters (28 bytes), got 4 characters
- CLI smoke: `dune exec karda -- check` exits 0 on a view module and prints
  `ok:`; `dune exec karda -- compile … -o out.uplc --map-output out.uplc.map`
  emits `[RESIDUAL-SC] ok` plus a Source Map v3 with the view names.
- `DUNE_CACHE=enabled direnv exec . dune test -j 1` (full suite, both in my
  worktree at HEAD and on a clean checkout of the base `0de2afb39`):
  exit 1 in BOTH, with the **identical** set of 13 failing tests (7 suites,
  all PasCard / AdaBasic / cabol-substrate — see §6). No karda suite fails;
  my suite contributes zero failures. (Dune prints only failing suites; the
  passing suites — including the value-view suite — are silent.)

## 4. Fixture pin check

`shasum -a 256` before (at `0de2afb39`, pre-change) and after (at HEAD):

| fixture | sha256 (identical before/after) |
|---|---|
| `family_vesting_claim.cabol` | `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` |
| `family_vesting_claim.pascard` | `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` |
| `family_vesting_claim.abas` | `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` |
| `family_vesting_claim.karda` | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` |
| `family_vesting_claim.clog` | `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` |

Route exits — all five exit 1 before and after (the recorded baseline):

- `cabol -- parse …cabol` → 1; `pascard -- parse …pascard` → 1;
  `adabasic -- parse …abas` → 1; `cardalog -- check …clog` → 1.
- `karda -- check …karda` → 1 with the byte-identical baseline diagnostic
  `karda syntax line 1, column 1-line 1, column 1: unexpected character`.

Additive-only held: the locked surface still rejects exactly as recorded.

Round-2 re-check (at `0c3acb32a`): all five digests re-hashed —
identical to the table above and to `git show 0de2afb39:<fixture>`; all
five route exits re-run — exit 1 with the same recorded diagnostics
(cabol `:10:36`, pascard `PASC-E2001`, adabasic `ABAS-E2101`, karda the
byte-identical `line 1, column 1` baseline, cardalog `CLOG-LC2-E-PARSE
…:1:33-1:33: invalid character '['`).

## 5. GAP-class retirement claim

Census (`census-stage0.json`): class **value-multi-asset**, karda column
**57 limitation-bullet hits**. Register rows KRD-15(5) ("ledger traversal
views — output/value sums, … attested only on the pre-lock route; not in
the locked contract") and KRD-15(6) ("mint/policy/redeemer inspection …
TxInfo views beyond the documented ones are unsanctioned guesses").

- **Retired (the output/input/mint value-sum and presence/count core)**:
  output-side lovelace and (cs,tn) sums at a party and anywhere, input-side
  sums, minted quantity, party output/input counts — the bullet shapes of
  the form "sum of X across outputs/inputs", "quantity of (cs,tn)
  minted", "number of outputs at a contract" become expressible with
  sanctioned, checked-at-access spellings. A corpus translation that
  records KRD-15(5)/(6) for these shapes can now translate instead.
- **Narrowed (not retired)**: (a) the `script`-party variants — own-script
  identity is refused with `KARD-E2705` naming the I-* dependency (finding
  below), so "value at the running script" bullets remain recorded gaps;
  (b) redeemers / `script_info` inspection (KRD-15(6) remainder) is out of
  this lane's scope; (c) bounded-arity caveats do not apply (walks are
  uncapped), but value *equality* of two sides still expresses only
  through quantity comparisons, per the family rule.

## 6. Uncertainties / findings

1. **Own-script identity (recorded dependency, never approximated).** The
   `` `script `` party parses and checks but refuses at typing with
   `KARD-E2705` naming the I-* substrate lane, exactly per WO-VK
   constraint 4. The pubkey-keyed variants are the sanctioned spellings
   today; when I-* lands, `value_view.ml` is the single integration point
   (the walkers already take the credential as a Data term, so a
   context-derived own-credential variable drops in without grammar
   change).
2. **The locked four-part skeleton is not checkable in this lane's
   scope.** The DoD's "(a) check-positive test on a minimal module file
   (locked four-part skeleton)" cannot mean the imports:/combinator/
   export skeleton: that route does not exist yet (locked fixture rejects
   at line 1), landing it is Q-R's route-landing lane (which merges late
   and consumes these forms), and COMMON-LAWS require the locked fixture
   to KEEP rejecting. The check-positive tests therefore use minimal
   canonical-route module files (`purpose:` + bindings + `require`) — the
   route `karda check` owns today — and every form is CLI-verified
   (`ok:` + residual + map). Q-R can lift these programs into the locked
   skeleton unchanged.
3. **Pre-existing breakage (demonstrated, not fixed).** Full
   `dune test -j 1` exits 1 at my branch HEAD and identically at the base
   `0de2afb39` (clean worktree checkout, `diff` of the failing-test name
   sets = empty). The 13 failures / 7 suites: `constant provenance`
   (2), `CPS producer seams` (6), `threshold-v2:15` (pascard), 
   `flagship-envelope:5` (pascard), `a4g-fc05-residual:12` (adabasic),
   `pascard-pc03-installed-api:0`, `test_blaster_theorem_keywords:2`.
   All outside this lane's ACL; none karda.
4. **Semantics notes.** Comparisons short-circuit (substrate-fragment
   shape): a view walks only where the boolean evaluation reaches it;
   a reached view is accessed whole and fails closed. Strict `>` is typed
   only with a view operand — every other route keeps `KARD-E2511`, so no
   existing rejection changed. Declared-purpose headers are not gated
   here (views read TxInfo only, which exists for every purpose).
5. **No golden `.uplc` corpus exists for karda** (`test/karda/*.golden`
   are audit JSON rows), so none was extended; the structural assertions
   (primops, stamp, Source Map v3 emission) stand in per COMMON-LAWS'
   "assert the lowered CPS primops and/or the golden UPLC output".
   WO-VK does not flag codegen impact, so `make test-golden-uplc` /
   `make compile-examples` were not run (the karda changes cannot touch
   cabol goldens; the karda-golden question is moot as above).
6. **`karda eval` CLI is not wired to the route.** The teaching-fixture
   evaluation is exercised at the library level (the gen-5 house pattern);
   `cmd_eval` still exits 3 for view programs. Wiring it is a small
   follow-up once route fixtures exist; recorded, not hidden.
7. **Diagnostic-layer consumers extended mechanically.** Adding the
   `Syntax.expr` / `Typed.checked_form` / `Array_ir.node` constructors
   required exhaustiveness arms in six karda scan/serialize modules and
   four test files; each arm is behavior-neutral for view-free programs
   (views refuse in those routes exactly as before via E2219/E2213/E2511
   or their existing recognizers).
8. **Round-2 revision (W1 lane review applied).** The round-1 review
   (`lode/critical-review/gap-closure-w1/vk/REVIEW.md`, GLM-5.3,
   verdict REVISE) had two actionable findings, both applied in
   `0c3acb32a`:
   - Finding 1 (blocking, tests only): `test_located_diagnostics` had
     no malformed-use case through the no-party `asset` key on either
     match branch, none through the mint-domain unknown-key branch, and
     no inputs-side spelling. Added four `assert_refusal` cases —
     `asset` arity on the outputs arm, `asset` arity on the mint arm
     (distinct match branches in `Typed.infer`), the mint-domain
     unknown-key branch, and an inputs-side hex-width spelling. The
     review had probe-verified the refusals themselves correct; these
     tests pin them against regression.
   - Finding 2 (minor): the four new cases pin exact line/column spans
     captured from `karda check` probes, not line-level substrings.
   - Finding 3 (BE-UPLC-STRUCT-W structure warnings on the emitted
     residual): no action in this lane per the controller ruling —
     flagged to the optimization lanes.
   No round-1 work was refactored; the diff is tests-only
   (`test/karda/test_value_views.ml`, +34/−1).

## 7. REGISTER PROPOSAL

Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/karda.md`
(controller applies; numbering continues KRD-01..KRD-19):

---

**KRD-20 — Checked TxInfo value views (`` tx[`domain;`key(args)] ``).**
DO: read TxInfo value quantities as checked views in the locked
index-at-depth idiom, and consume them only in `require` comparisons
against integer literals (composed with `&` / `|`):
```
purpose: spending
paid: tx[`outputs;`lovelace_at("<56-hex payment credential>")]
locked: tx[`outputs;`asset_at("<56-hex>";"<56-hex policy>";"<hex token name>")]
anywhere: tx[`outputs;`asset("<56-hex policy>";"<hex token name>")]
spent: tx[`inputs;`lovelace_at("<56-hex>")]
minted: tx[`mint;`asset("<56-hex policy>";"<hex token name>")]
mine: tx[`outputs;`count_at("<56-hex>")]
require["funded"] (paid >= 2000000) & (locked >= 1)
```
Keys are lowercase underscore backtick symbols (`lovelace_at`, `asset_at`,
`asset`, `count_at` over `outputs` / `inputs` / `mint`); identities are
quoted hex (56-hex credentials and policies, even-length hex token names ≤
32 bytes) checked at access — unknown keys and malformed identities are
located refusals with no fallback (extends KRD-06 to value domains).
`lovelace_at` views are Lovelace and compare only with Lovelace or integer
literals (KRD-09); all other views are Integer. Strict `>` is sanctioned
over views with KRD-16's helper-pinned mappings. Absent assets and absent
parties read 0; malformed ledger structure fails the transaction (fail-
closed); walks traverse the complete list with no numeric cap (KRD-10).
DON'T: treat a view as a fold (`+/ tx[...]` refuses — views are reads, not
user-code traversals), key a view at `` `script `` (own-script identity is
unsanctioned until the I-* substrate lands — record the gap per KRD-15),
spell keys with hyphens or uppercase (`` `lovelace-at ``, `` `Outputs ``
refuse), or consume a view outside a require comparison (equality,
membership, `where`, array literals refuse).

**Amendment to KRD-15(5)/(6)** (rows narrowed by KRD-20): ledger traversal
views for output/input/mint value sums and presence/count are now
sanctioned as KRD-20 views; the remaining unsanctioned traversal shapes in
(5) are the `where`-mask folds over pre-lock vector syntax, `credential'` /
`lovelace'` / `int'` / `sha256'` in-policy operators, and views keyed at
the running script (own-script identity); in (6), redeemers and
`script_info` inspection remain pre-lock only.

---

## 8. MERGE-GATE FIX (2026-10-03)

**Finding** (controller merge gate, fl-w2-installed-client cases 1 and 8 on
the merged tree): this lane's `Value_view` addition to `canonical_route`
(`src/karda/surface.mli:103-104`) left the fl-w2 api-compat client's
exhaustive route match without an arm
(`test/karda/clients/ox_fl_w2_api_compat_client.ml:210-212` — the only
`canonical_route` match in the client; grep-confirmed), so the client
compile fails with warning 8 (partial-match). Case 8 (`public API delta`)
also failed because `test/karda/installed_api_baseline.json` lacked
`src/karda/value_view.mli` entirely (the suite's `digest_of` hard-fails on
a missing entry, `test/karda/test_fl_w2_installed_client.ml:530-534`, and
the `.mli`-set equality check at lines 556-558 rejects the new file).

**Fix** (commit `cdafa229d`, both files under `test/karda/`):

- Added `` `Value_view `` to the client's route-match arm
  (`ox_fl_w2_api_compat_client.ml:212`).
- Added `value_view.mli` to `installed_filenames` and a `digests` entry
  (`8d368de4660db4840183545c78ed49bf` — `Digest.to_hex (Digest.string …)`
  of the `.mli` bytes, i.e. `md5 -q`, verified to reproduce existing
  manifest entries for `array_core.mli` and `compile_stage_probe.mli`).
- While rerunning the suite, three further stale digests surfaced — the
  same case-8 manifest mechanism, all from this lane's own WO-VK commits
  (`6f886c520`, `ab71835dd`) touching `array_ir.mli` / `syntax.mli` /
  `typed.mli` without reconciliation. Updated all three in the same
  manifest (`7efdd8b3d47a0c6c2e65c821ea4877e2`,
  `1a101bc6ca09f2ec41afe8afbd70442a`, `a1bb300bf801d46067fb74224e667e33`).

**Evidence** (lane worktree, serialized as required):

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` — exit 0, no
  diagnostics (api-compat client is a dep of `test_fl_w2_installed_client`,
  `test/karda/dune:224`, so it compiles in this build).
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/karda/ --force` —
  exit 0, every suite `OK`; `fl-w2-installed-client` included: `Ran: 10
  tests in: 9.33 seconds. OK` (the identical 10-test suite failed
  `Failures: 1` on the pre-fix manifest). No `FAILED`/`Error:` lines in
  the run log.
