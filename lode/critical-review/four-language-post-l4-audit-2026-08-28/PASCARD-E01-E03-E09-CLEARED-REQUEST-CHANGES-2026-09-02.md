# PasCard E01/E03/E09 — cleared GPT-5.6-sol xhigh review

**Review date:** 2026-09-02  
**Reviewer:** cleared GPT-5.6-sol xhigh context  
**Base:** `ce064c609ffcab72eb949fe325699fc7a475dede`  
**Head:** `62e52606b81db9980ba89eea14f2af5a6969eed8`  
**Verdict:** **REQUEST CHANGES**

The response below is preserved verbatim.

---

# REQUEST CHANGES

Reviewed exact base `ce064c609ffcab72eb949fe325699fc7a475dede` through exact head `62e52606b81db9980ba89eea14f2af5a6969eed8`.

## Blocking findings

1. The installed `Pascard` facade publicly exports the retired v1 compiler.

   [pascard.mli](/Users/angerman/Projects/zw3rk/cabol-pascard-route-consolidation-r1/src/pascard/pascard.mli:834) exposes both `compile_source_v1` and `compile_file_v1`. An installed native client called `Pascard.compile_source_v1` successfully and reported `artifacts=true, errors=false`.

   Public helpers also reach v1 directly: [smoke.ml](/Users/angerman/Projects/zw3rk/cabol-pascard-route-consolidation-r1/src/pascard/smoke.ml:3502) routes `compile_surface_claim_when` and `eval_surface_claim_when` through `compile_source_v1`.

   This violates the required boundary that retained v1 support must be private and reachable only by internal residual regression tests.

2. A legacy parser and RD diagnostic fallback remain installed and public.

   [pascard.mli](/Users/angerman/Projects/zw3rk/cabol-pascard-route-consolidation-r1/src/pascard/pascard.mli:387) exports `Pascard.Parse`. The separate installed `Cabol_pascard.Parse` unit also remains public. [parse.ml](/Users/angerman/Projects/zw3rk/cabol-pascard-route-consolidation-r1/src/pascard/parse.ml:5) delegates to `Parse_checked`, whose [fallback path](/Users/angerman/Projects/zw3rk/cabol-pascard-route-consolidation-r1/src/pascard/parse_checked.ml:408) still invokes `Parse_rd` and `Parse_rd_diag`.

   Installed probes returned `Ok` from both `Pascard.Parse.menhir_of_string` and `Cabol_pascard.Parse.menhir_of_string` for legacy line-oriented input.

3. The focused six-purpose test does not exercise four of the six purposes.

   [context_of_purpose](/Users/angerman/Projects/zw3rk/cabol-pascard-route-consolidation-r1/test/pascard/test_ox_e01_e03_e09_route_consolidation.ml:184) maps Rewarding, Certifying, Voting, and Proposing to Minting data. The loop therefore labels Minting inputs as four different purposes. The ledger comparison also checks only route ID and required purpose, not the remaining ledger fields.

   An independent installed-runtime probe did confirm correct product behavior across all 10 routes and five wrong purposes each: `50/50` expected refusals. The defect is in the regression proof, not the current runtime purpose gate.

## Gate results

- RED `fd7277c33f644a3619412c468fa3114262967244`: focused test failed as intended, 7 failures from 15 cases.
- GREEN `62e52606b81db9980ba89eea14f2af5a6969eed8`: focused test passed, 15/15.
- `dune build @install`: pass.
- `make test-pascard`: pass.
- `make examples-pascard`: pass, 7/7.
- Installed clients and PC03 installed API: pass, including PC03 3/3.
- Native identity: pass, 4/4.
- All four installed public profiles: pass.
- L4 public compile: pass.
- Purpose-leg truth: pass, 27/27.
- E10 subranges: pass, 42/42.
- E11 exclusions: pass, 28/28.
- Legacy CLI parse/check/compile refusal: pass; exit 1, empty stdout, no artifacts, located `PASC-P5-E010`.
- Diagnostics, five-artifact refusal, atomic UPLC/map publication and rollback: pass.
- L4 route runner: red, 4/12.
- Portfolio: red, 15/27.

The FC ledger remains exact: 10 enrolled FC00–FC07 routes, including all three FC01 legs. FC04 requires Minting; the other enrolled routes require Spending. Route availability and runtime purpose enforcement are separate.

## Baseline and API comparison

At the exact base:

- PasCard tests, examples, native identity, installed public profiles, and install build also passed.
- L4 route runner was already 4/12.
- Portfolio was already 15/27.
- Normalized failure-event comparisons between base and head were identical for both red family gates. The range introduced no new failures there.

Approved D-P retirements were correctly limited to PasCard:

- Removed public `surface_version` and selectors.
- Sealed direct `Parse_rd`, `Residual_sc_surface`, and `Smoke` CMIs.
- Removed the RSS teaching alias.
- Added `Route_capability`.

However, the head also introduces public v1 compile functions and leaves the public `Parse` seam. Therefore the installed API does not satisfy E01/E03/E09/I01 or public-module sealing. Unrelated source signatures were otherwise stable.

## Hygiene

- ACL: only `src/pascard`, `test/pascard`, and `examples/pascard`.
- No fixture or golden files changed.
- `git diff --check`: clean for the range and worktree.
- No attribution trailers.
- Final status: clean.
- No edits, commits, or pushes were made.

## Integration handoff

Do not integrate this head yet. Return it to the PasCard lane to:

1. Remove v1 compile functions and all public v1-dependent helpers from the installed facade, or move them into a test-only private library.
2. Remove or constrain the public `Parse` facade so no installed API can select legacy parsing or RD fallback.
3. Extend the installed negative-symbol probe to cover `compile_source_v1`, `compile_file_v1`, `Pascard.Parse`, and `Cabol_pascard.Parse`.
4. Fix the focused purpose test to construct the exact ScriptInfo tag and arity for all six purposes and compare the complete capability-ledger entries.
5. Rerun the same matrix. The inherited L4 runner and portfolio failures also need a separate controller decision before a fully green integration.
