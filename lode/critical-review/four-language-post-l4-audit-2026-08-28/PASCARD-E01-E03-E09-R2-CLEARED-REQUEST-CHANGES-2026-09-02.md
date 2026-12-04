# REQUEST CHANGES

Reviewed exact base `ce064c609ffcab72eb949fe325699fc7a475dede` through exact candidate head `a43719fd5854d1098906d806b668d8aef9b0c8d2`.

## Findings

### High — Installed private CMIs still expose retired compile and parse routes

The normal public facade is correctly sealed. However, [src/pascard/dune](/Users/angerman/Projects/zw3rk/cabol-pascard-route-consolidation-r1/src/pascard/dune:51) moves the retired units into Dune `private_modules`. `dune build @install` installs them under `lib/cabol/pascard/.private`.

An installed client can add that directory to its include path:

```text
ocamlfind ocamlc/ocamlopt \
  -package cabol.pascard \
  -I <install>/lib/cabol/pascard/.private ...
```

Independent results:

- `Cabol_pascard__Parse.parse_fc05_recovery` compiled in bytecode and native modes.
- A native external client linked and parsed the canonical FC05 recovery vault: `private-parse-ok`.
- `Cabol_pascard__Smoke.compile_source_v1` linked and produced artifacts: `private-v1-artifacts`.
- `Parse_rd` and `Parse_rd_diag` CMIs are also installed in `.private`.

The implementation is at [parse.mli:74](/Users/angerman/Projects/zw3rk/cabol-pascard-route-consolidation-r1/src/pascard/parse.mli:74), despite its “Not installed” comment. The v1 compiler remains at [smoke.ml:1028](/Users/angerman/Projects/zw3rk/cabol-pascard-route-consolidation-r1/src/pascard/smoke.ml:1028).

The focused tests miss this route:

- The inventory checks only the package-root directory at [test_ox_e01_e03_e09_route_consolidation.ml:544](/Users/angerman/Projects/zw3rk/cabol-pascard-route-consolidation-r1/test/pascard/test_ox_e01_e03_e09_route_consolidation.ml:544) and [line 874](/Users/angerman/Projects/zw3rk/cabol-pascard-route-consolidation-r1/test/pascard/test_ox_e01_e03_e09_route_consolidation.ml:874).
- Negative compiler probes do not add `.private` to `-I` at [line 614](/Users/angerman/Projects/zw3rk/cabol-pascard-route-consolidation-r1/test/pascard/test_ox_e01_e03_e09_route_consolidation.ml:614).
- The recursive installed-tree test only forbids four unrelated names at [test_installed_elements_client.ml:143](/Users/angerman/Projects/zw3rk/cabol-pascard-route-consolidation-r1/test/pascard/test_installed_elements_client.ml:143).

Thus the GREEN result is a false green for the required installed-user boundary. The test-only `pascard_legacy_regression` library itself is not installed and is an acceptable seam.

### High — Portfolio has a new compile-time regression

At head, `make test-family-portfolio` does not compile:

```text
test/family/test_portfolio.ml:1318
Cabol_pascard.Parse.of_string
Error: module ...Parse ... is missing
```

The call is at [test_portfolio.ml:1318](/Users/angerman/Projects/zw3rk/cabol-pascard-route-consolidation-r1/test/family/test_portfolio.ml:1318).

At the exact base, the portfolio ran all 27 cases and retained its known result: 4 errors plus 8 failures, or 15/27 passing. Head therefore introduces a new build regression rather than retaining the baseline red. This consumer is outside the PasCard ACL, so it needs a coordinated controller-side migration before integration.

### Low — `git diff --check` fails

```text
src/pascard/surface_bridge.ml:665: new blank line at EOF.
```

## Public API and CMI comparison

The normal installed facade successfully removes:

- `compile_source_v1` and `compile_file_v1`
- `Pascard.Parse` and `Cabol_pascard.Parse`
- `Surface_bridge.of_string` and `Surface_bridge.parse_fc05_recovery`
- direct `Parse_rd`, `Parse_rd_diag`, `Smoke`, parser and lexer selectors
- `compile_surface_claim_when` and `eval_surface_claim_when`
- the `V2_teaching.RSS` alias

`Route_capability` is the approved public addition.

The explicit `Pascard.Ast` signature is exact. Its extracted source block has the same SHA-256 at base, `a65188463`, and head:

```text
54b04f20ccceb25fe9455fdce386edbd0a14aa4a96b6604458e964cda391d43c
```

Public CMI inventory:

- Base: 28
- Head: 21
- Public additions: none
- Public removals: `Lexer`, `Parse`, `Parse_rd`, `Parser`, `Residual_sc_surface`, `Smoke`, `Vesting_portfolio`

Private CMI inventory grows from 9 to 17. Added private units are:

```text
Lexer
Parse
Parse_rd
Parser
Residual_sc_surface
Route_capability
Smoke
Vesting_portfolio
```

`Parse_rd_diag` was private-installed at the base and remains so.

All 21 retained public CMIs change byte-for-byte. This is explained by transitive wrapped-library CRC churn: the generated `Cabol_pascard` wrapper CRC changes from `b6e8b749…` to `2ae70822…`, and wrapped units import that wrapper. For example, `Ast` changes from `bb7d77bf…` to `668fb40d…` despite its exact source signature remaining unchanged. The public source signatures show no unrelated semantic API drift, but the private installed additions violate the requested boundary.

## Test and baseline results

- RED `93d55cc9218a3cf835e983391c683370fa285612`: 18 cases, expected 2 failures for exposed `Surface_bridge.parse_fc05_recovery`.
- GREEN `a43719fd5854d1098906d806b668d8aef9b0c8d2`: focused suite 19/19.
- `dune build @install`: pass. This only staged install artifacts; no system installation was performed.
- `make test-pascard`: pass at base and head.
- `make examples-pascard`: pass, 7 examples.
- Purpose-leg truth: 27/27.
- Approved public routes and transactional publication: 5/5.
- FC07 datum arity: 1/1.
- E10: 42/42.
- E11: 28/28.
- PC03 installed API: 3/3.
- Installed-element clients: 6/6.
- Native identity: 4/4.
- L4 installed public compile: all four profiles pass.
- L4 route runner: 4/12 at both base and head; inherited failure set is unchanged.
- Portfolio: base 15/27; head fails to compile.

The focused regression now constructs the correct ScriptInfo tag/arity for all six purposes: Minting `0/1`, Spending `1/2`, Rewarding `2/1`, Certifying `3/2`, Voting `4/1`, and Proposing `5/2`. It compares all five ledger fields for all ten FC00–FC07 routes. I found no weakening in those assertions. Diagnostics, five-artifact transactional behavior, purpose refusals, FC07, and the ten-route capability ledger remain covered.

## Hygiene

- ACL: clean; all 41 changed files are under `src/pascard`, `test/pascard`, or `examples/pascard`.
- No golden or fixture changes.
- No attribution trailers.
- Worktree status: clean.
- `git diff --check`: fails only for the blank EOF line above.
- No edits, commits, pushes, or package installations were made during this review.

## Integration handoff

Do not integrate this head yet.

1. Move FC05 recovery and all v1 regression machinery into a genuinely test-only, non-installed library. Do not retain them as `private_modules` of `cabol.pascard`.
2. Add recursive installed-tree assertions for the retired CMIs and compile probes that explicitly try the `.private` include path.
3. Migrate the portfolio’s removed `Cabol_pascard.Parse` call through a controller-owned change, then restore at least its exact baseline behavior.
4. Remove the EOF whitespace and rerun the same matrix.
