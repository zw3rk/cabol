# APPROVE

I approve head `bc48a2d560cca27bb3b9be3c46c8e46f0f01d983` and all four protected expectation changes. I found no implementation blocker. No implementation follow-up is required.

## Checked identity

- Branch: `family/cardalog-ox-h11`
- Base: `b2c6ec6ca2d0a47cd985f0abc296e07f9bd8a423`
- Repair intake: `9977bf421bbc5fd763c3bdfaeb6d3ee333499b1b`
- HEAD: `bc48a2d560cca27bb3b9be3c46c8e46f0f01d983`
- HEAD tree: `20652d96bfe501d4c727ffdab75d12de8c820a9e`
- Ancestry: base → intake → HEAD
- Worktree: clean
- Author: `Moritz Angermann <moritz.angermann@gmail.com>`

## Critical evidence

1. Error ownership and structural precedence are correct.

   Parse, checked, planner, recursion, bounded-auth, I/O, and surface failures are final. Only a specialization miss reaches fallback at [cardalog_tooling.ml:1626](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/cardalog_tooling.ml:1626). Planner failure precedes recursion classification at [bounded_auth_plan.ml:460](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/bounded_auth_plan.ml:460).

   The protected `CLOG-LC2-E-DERIVED` exception is structural and name-neutral except for the ledger relation `tx_signatory`. It checks declaration roles and signatures, facts, the exact rule body, queries, and the single recursive component at [bounded_auth_plan.ml:358](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/bounded_auth_plan.ml:358). Renaming and near-miss tests are at [test_ox_h11_derived_precedence.ml:118](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/test/cardalog/test_ox_h11_derived_precedence.ml:118).

2. The fifth and sixth map blockers are closed.

   Every fragment route now constructs one CPS program, supplies the real source bytes and genuine fragment locations, and generates UPLC plus Source Map v3 in one backend call at [family_ports.ml:421](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/family_ports.ml:421). The old cross-document map replacement route is absent.

   The complete retained route inventory is explicit at [family_ports.ml:1853](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/family_ports.ml:1853). Exact inventory, declaration, fact, recursion, negation, and body checks are enforced at [family_ports.ml:348](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/family_ports.ml:348).

   Tests decode all generated coordinates, validate line bounds, exact input paths, exact source bytes, named semantic sites, and builtin token positions at [test_ox_h11_prolog_nongoals.ml:1690](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/test/cardalog/test_ox_h11_prolog_nongoals.ml:1690) and [test_ox_h11_prolog_nongoals.ml:1777](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/test/cardalog/test_ox_h11_prolog_nongoals.ml:1777). All retained salvage routes are table-driven at [test_ox_h11_prolog_nongoals.ml:2039](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/test/cardalog/test_ox_h11_prolog_nongoals.ml:2039), with deterministic repeat compilation at [test_ox_h11_prolog_nongoals.ml:2292](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/test/cardalog/test_ox_h11_prolog_nongoals.ml:2292) and hostile-filename coverage at [test_ox_h11_prolog_nongoals.ml:2326](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/test/cardalog/test_ox_h11_prolog_nongoals.ml:2326).

3. Exact predicate spans are implemented.

   FC05 and signer-count use `source.predicate.span` at [family_ports.ml:445](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/family_ports.ml:445) and [family_ports.ml:493](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/family_ports.ml:493). The parser records the identifier span separately from the full atom span at [syntax.ml:525](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/syntax.ml:525).

4. Public API and CLI publication are sound.

   The installed public `error` remains the original three-field record. Phase data is additive through `structured_error` at [bounded_auth_plan.mli:11](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/bounded_auth_plan.mli:11). The source MLI exactly matches the installed MLI, and the external client pins both `Plan.error` and `Cps.error` at [ox_h11_bounded_auth_api_client.ml:10](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/test/cardalog/fixtures/ox_h11_bounded_auth_api_client.ml:10).

   CLI outputs are staged before replacement and rolled back on a later rename failure at [cardalog_main.ml:129](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/cardalog_main.ml:129). The success stamp is delayed until publication succeeds at [cardalog_main.ml:225](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/cardalog/cardalog_main.ml:225). The regression invokes the real CLI subprocess at [test_ox_h11_cli_atomic_publication.ml:40](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/test/cardalog/test_ox_h11_cli_atomic_publication.ml:40) and verifies both failure preservation and successful replacement at [test_ox_h11_cli_atomic_publication.ml:98](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/test/cardalog/test_ox_h11_cli_atomic_publication.ml:98).

## Protected approvals

| Protected row | Decision | Evidence |
|---|---|---|
| VLQ negative decode | Approve `lnot magnitude` → `-magnitude` | The local decoder is wrong at [test_ox_h11_prolog_nongoals.ml:1593](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/test/cardalog/test_ox_h11_prolog_nongoals.ml:1593). The authoritative decoder uses `Z.neg magnitude` at [source_map_v3_reader.ml:149](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/src/backend/source_map_v3_reader.ml:149). |
| `fc05_cancel` | Approve `7:1-11` | Exact 11-character identifier; current stale row is at [test_ox_h11_prolog_nongoals.ml:1916](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/test/cardalog/test_ox_h11_prolog_nongoals.ml:1916). |
| `present` | Approve `9:1-7` | Exact 7-character identifier; current stale row is at [test_ox_h11_prolog_nongoals.ml:1934](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/test/cardalog/test_ox_h11_prolog_nongoals.ml:1934). |
| `threshold_met` | Approve `10:1-13` | Exact 13-character identifier; current stale row is at [test_ox_h11_prolog_nongoals.ml:1947](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h11/test/cardalog/test_ox_h11_prolog_nongoals.ml:1947). |

OCaml’s continued string literals strip the displayed indentation. These predicates start at column 1, not column 4. The sixth review independently reached the same span corrections at [rejection report:506](/Users/angerman/Projects/zw3rk/cabol/lode/critical-review/ox-h11-cardalog-prolog-nongoals-review-2026-08-29.md:506).

## Gates and history

- Current H11 executable: 60 cases, 49 pass, 11 protected failures. Two stop at the stale span rows. The other nine show false builtin-name associations caused by the incorrect negative VLQ decode. No unrelated failure appeared.
- Independent current checks: native identity 4/4; family portfolio 27/27; FC03/FC04 exact bindings 5/5; 19 selected pure H11 controls passed; all ten positive retained CLI examples compiled.
- Sixth-review baseline was focused 47/49 and full 613/615, with only the then-known protected span failures; native 4/4, portfolio 27/27, and FC03/FC04 5/5 [report:519](/Users/angerman/Projects/zw3rk/cabol/lode/critical-review/ox-h11-cardalog-prolog-nongoals-review-2026-08-29.md:519).
- Exact focused/full rebuild attempts were blocked before execution because the read-only sandbox denied the Nix fetcher lock. Bare `dune` was unavailable outside Nix. This is an environment limitation, not a code failure.
- Required TDD order is present: test-only RED `8f7435bca`, followed by source-only GREEN `bc48a2d56`. Earlier retained-map RED commits precede `f9bc1956d`, `cbe497057`, `bee361b5e`, and intake `9977bf421`.
- All lane-authored, first-parent, non-merge changes stay under `src/cardalog` or `test/cardalog`. Merge `89ad3dde8` imports the controller-owned shared source-map writer and controller history; it is not a lane-authored ACL escape.
- No prohibited attribution trailers were found.
- `git diff --check 9977bf421..bc48a2d56` and the full CardaLog ACL-scoped range both exit 0. The unscoped range exits 2 only for Markdown hard-break whitespace imported through the controller merge.

Implementation follow-up: **No**.

Required closeout: apply the four approved test-only corrections, then rerun focused H11 and full `make test-cardalog` in a writable Nix environment.
