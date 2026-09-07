# PasCard route-consolidation fresh review — 2026-09-08

## Verdict

**FAIL / REQUEST CHANGES**

Reviewed candidate: `/Users/angerman/Projects/zw3rk/cabol-pascard-route-consolidation-r1` at exact clean SHA `f5a74b7dffa3389f8a56fcdda24368824fc6290d`.

The two candidate-side defects from the 2026-09-02 R2 rejection are repaired: retired route CMIs are absent from the public and private install trees, and `git diff --check` is clean. The full PasCard lane suite and examples pass. The controller consumer still needs a migration. More importantly, fresh route-ownership review found that the supported FC07 script-record source is accepted by `check` and `compile`, but rejected by the public `parse` command. The candidate is therefore not ready to integrate as the final route-consolidation result.

No review change was made to the candidate worktree. A disposable detached worktree at `/private/tmp/cabol-pascard-route-review-f5` was used to validate the controller migration. It contains only the already-existing controller migration commit plus a local validation edit.

## Blocking findings

### 1. Public `parse` does not own the same current syntax as `check` and `compile`

`Product_compile.compile_source_v2` and `Product_compile.check_source` make the same deterministic current-route choice. Sources with script-argument features use `Parse_checked.menhir_of_string_detailed` and the `Script_record` validation/lowering path. Other current v2 sources use `Canonical_v2`. There is no fallback after the selected current parser rejects, and no retired parser is reachable from these product entry points.

The public CLI `cmd_parse` bypasses that dispatcher and calls `Pascard.Canonical_v2.parse` directly. This rejects the supported current FC07 source:

```text
$ pascard check examples/family/contracts/FC07-gift-simple/pascard/port.pascard
ok: examples/family/contracts/FC07-gift-simple/pascard/port.pascard
CHECK_RC=0

$ pascard parse examples/family/contracts/FC07-gift-simple/pascard/port.pascard
PASC-P5-E010: examples/family/contracts/FC07-gift-simple/pascard/port.pascard:2:1: expected params
PARSE_RC=1
```

This also means the current interface comments that describe one singular Menhir v2 product route do not match the implementation. The actual product accepts two current v2 syntax/lowering families selected by one deterministic dispatcher.

Required FE repair:

- Give syntax-only public parse the same current route-selection ownership as `check` and `compile`.
- Keep parsing syntax-only. Do not implement parse by calling `check_source` or `compile_source` and hiding semantic/compile work.
- Add a RED test and correct positive counterpart showing that the supported FC07 script-record source is accepted by public parse, while a malformed source on that route is rejected with the owned diagnostic.
- Keep the existing canonical current source positive and malformed negative coverage.
- Do not restore any retired fallback or expose an unapproved installed compilation unit/API.

### 2. The controller portfolio migration is required; `1d71359bf` is insufficient

Without a controller migration, `make test-family-portfolio` does not compile because `test/family/test_portfolio.ml` calls removed `Cabol_pascard.Parse.of_string`.

The existing controller-side commit `1d71359bf20...` removes that call and uses only `Cabol_pascard.Canonical_v2.parse`. It compiles, but it gives a false grammar census: it omits `FC07-gift-simple/pascard`, the same supported source rejected by public `parse`.

The smallest accurate controller predicate is:

```ocaml
let diagnostics =
  Cabol_pascard.Pascard.check_source ~filename:"<input>" src
in
not (Cabol_backend.Diagnostic.has_error diagnostics)
```

This exact edit was validated in the disposable worktree. The grammar census then contains `FC07-gift-simple/pascard`; only the unrelated `FC07-gift-simple/cardalog` cell remains absent. The overall portfolio result remains the inherited pre-integration baseline, 15/27, with 4 errors and 8 failures. The edit fixes the consumer contract and does not claim to close those unrelated family failures.

The better long-term contract is a dedicated current-syntax admission API that shares the product route selector. Until such an API is approved, the public `check_source` error predicate is the existing installed API that covers both supported current routes.

## R2 repair verification

### Installed public CMIs

The exact public set after `dune build @install` is 21 CMIs:

```text
cabol_pascard.cmi
cabol_pascard__Assign.cmi
cabol_pascard__Ast.cmi
cabol_pascard__Bound_coll.cmi
cabol_pascard__Canonical_v2.cmi
cabol_pascard__Datum_bound.cmi
cabol_pascard__Family_fc_residual.cmi
cabol_pascard__Flagship_envelope.cmi
cabol_pascard__Host_codec.cmi
cabol_pascard__Host_eval.cmi
cabol_pascard__Lower.cmi
cabol_pascard__Pascard.cmi
cabol_pascard__Pascore.cmi
cabol_pascard__Pretty.cmi
cabol_pascard__Recovery_vault.cmi
cabol_pascard__Residual_sc.cmi
cabol_pascard__Script_record.cmi
cabol_pascard__Surface_ast.cmi
cabol_pascard__Surface_bridge.cmi
cabol_pascard__Surface_resolve.cmi
cabol_pascard__V2_teaching.cmi
```

### Installed private CMIs

The exact `.private` set is 11 CMIs:

```text
cabol_pascard__Flagship_process.cmi
cabol_pascard__Lexer.cmi
cabol_pascard__Measurement_tools.cmi
cabol_pascard__Nongoal.cmi
cabol_pascard__Parse_checked.cmi
cabol_pascard__Parse_diag.cmi
cabol_pascard__Parse_type_meta.cmi
cabol_pascard__Parser.cmi
cabol_pascard__Product_compile.cmi
cabol_pascard__Route_capability.cmi
cabol_pascard__Subrange_typing.cmi
```

There is no public or private installed CMI for `Parse`, `Smoke`, `Parse_rd`, `Parse_rd_core`, `Parse_rd_diag`, `Residual_sc_surface`, or `Vesting_portfolio`. The recursive installed-tree scan also found no `compile_source_v1`, `compile_file_v1`, `parse_fc05_recovery`, `compile_surface_claim_when`, or `eval_surface_claim_when` symbol string.

The retired implementations now live only in `test/pascard/legacy_regression`, whose Dune library has no `public_name`. This preserves regression evidence without installing the retired units.

## Public API delta and negative evidence

The reviewed range intentionally removes these previously reachable surfaces under the approved surface-retirement policy:

- facade `Pascard.Parse`;
- direct installed units `Parse`, `Parse_rd`, `Smoke`, `Residual_sc_surface`, and `Vesting_portfolio`;
- direct public `Lexer` and `Parser` CMIs, which remain current private implementation units;
- `surface_version = V1 | V2` and the related optional arguments;
- `compile_source_v1` and `compile_file_v1`;
- `Surface_bridge.of_string` and `Surface_bridge.parse_fc05_recovery`;
- `compile_surface_claim_when` and `eval_surface_claim_when`;
- `V2_teaching.RSS`;
- `Recovery_vault.plan.typed : Pascore.program`, replaced by the current v2 program type.

The facade adds the approved route-capability ledger through `Pascard.Route_capability`; its direct implementation CMI stays private. The explicit copied `Pascard.Ast` signature is retained. PC03 exhaustive installed-client coverage remains present and passes after its expected CMI digests were updated for the route-consolidated module graph.

The focused route suite provides negative compile probes for the retired symbols and units, exact installed public/private CMI inventories, deterministic current-route checks, and positive compilation/evaluation coverage. It does not currently catch the CLI parse mismatch described above.

## PC03 status

Approved PC03 head `48405d3eb` is not a Git ancestor of `f5a74b7df`, but all five approved PC03 commits are included patch-equivalently before the route candidate base:

```text
b6257a00f == 5784dd0fa
25f796622 == 3d3f19ed7
ba39e9794 == e91c11b03
a5faef59e == 1bd75e2ba
48405d3eb == 817d565cb
```

Each pair has the same stable patch ID. `script_record.ml` is byte-identical between approved PC03 head and the candidate. Do not cherry-pick `48405d3eb` separately when integrating a base that already contains the equivalent sequence.

If the controller cherry-picks only the route-consolidation range, approved PC03 is a prerequisite because it is before the candidate base and is not included in that range.

## Merge dependencies and exact range

R2 candidate head was `a43719fd5`. The private-install repair is exactly:

```text
726dfb626 test(pascard): RED reject installed private legacy routes
f5a74b7df fix(pascard): move retired routes to test-only library
```

The complete route-consolidation range after its prepared base is:

```text
ce064c609ffcab72eb949fe325699fc7a475dede..f5a74b7dffa3389f8a56fcdda24368824fc6290d
```

It contains these 11 commits, in order:

```text
fd7277c33 62e52606b 379bb223f 52c0366f5 afbef6cb2 317a37825
a65188463 93d55cc92 a43719fd5 726dfb626 f5a74b7df
```

Do not merge the whole divergent branch blindly. Its merge base with the controller line is old, and the branch carries other language/family history outside this PasCard range.

Required integration order:

1. Integrate approved PC03 `b6257a00f..48405d3eb`, or confirm its patch-equivalent sequence is already present. Do not apply both forms.
2. Reconcile the source-truth/family dependencies represented in candidate base `ce064c609`, including the PasCard family sources used by route tests. Use the already approved controller dependency merges where they exist; do not duplicate candidate-side equivalents.
3. Apply the FE parse-ownership repair on top of `f5a74b7df` and review its RED/GREEN commits.
4. Apply the controller family consumer migration using the current-route-aware predicate above.
5. Cherry-pick the exact 11-commit route range onto the reconciled integration line, preserving order, or merge an already reconciled branch that contains the same changes once.
6. Run the full integrated PasCard lane suite and family portfolio. Treat the known family baseline separately from new PasCard regressions.

## Commands and outcomes

All heavyweight commands used Nix and a wall-clock timeout.

```text
nix develop -c timeout 1200 dune build @install
PASS

PASCARD_PUBLIC_CLI=_build/default/src/pascard/pascard_main.exe \
  nix develop -c timeout 600 \
  dune exec test/pascard/test_ox_e01_e03_e09_route_consolidation.exe -- -runner sequential
PASS: 21/21, 0 skips

nix develop -c timeout 1200 make test-pascard
PASS: exit 0; main suite 407/407 and all focused PasCard stanzas passed

nix develop -c timeout 600 make examples-pascard
PASS: all seven top-level examples

git diff --check ce064c609..f5a74b7df
PASS

# Disposable worktree with existing 1d71359bf only
nix develop -c timeout 1200 make test-family-portfolio
EXPECTED INTEGRATION-BASE FAILURE: 15/27; 4 errors, 8 failures;
grammar census missing FC07/cardalog and FC07/pascard

# Disposable worktree with current-route-aware PasCard predicate above
nix develop -c timeout 1200 make test-family-portfolio
EXPECTED INTEGRATION-BASE FAILURE: 15/27; 4 errors, 8 failures;
grammar census missing only FC07/cardalog; FC07/pascard restored
```

## Review result block

```text
LANE: PasCard
VERDICT: FAIL / REQUEST CHANGES
CANDIDATE_SHA: f5a74b7dffa3389f8a56fcdda24368824fc6290d
R2_REPAIR_RANGE: a43719fd5..f5a74b7df
ROUTE_RANGE: ce064c609ffcab72eb949fe325699fc7a475dede..f5a74b7dffa3389f8a56fcdda24368824fc6290d
TEST_PASCARD: PASS
EXAMPLES_PASCARD: PASS
INSTALL_PUBLIC_PRIVATE_RETIREMENT: PASS
DIFF_CHECK: PASS
PC03: INCLUDED PATCH-EQUIVALENTLY BEFORE ROUTE BASE; PREREQUISITE FOR RANGE-ONLY INTEGRATION
BLOCKER_1: public parse rejects supported FC07 script-record source accepted by check/compile
BLOCKER_2: controller consumer migration required; 1d71359bf Canonical_v2-only predicate is incomplete
PUSHES: NONE
```
