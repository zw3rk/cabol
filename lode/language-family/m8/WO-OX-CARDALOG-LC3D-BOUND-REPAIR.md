# WORK ORDER — OX-H08 CardaLog L-C3D bound repair

**Lane:** CardaLog  
**Worktree:** `/Users/angerman/Projects/zw3rk/cabol-cardalog-lc3d-r2`  
**Branch:** `family/cardalog-lc3d-r2`  
**Base:** `19ad430c7401cc8e687d1e3e3aa0a75d6f2ca409`  
**Owner:** the existing single Cursor writer  
**Expanded ACL (write only):**

- `src/cardalog/bounded_auth_plan.ml`;
- `src/cardalog/bounded_auth_cps.ml`;
- `test/cardalog/test_bounded_auth.ml`.

## Trigger

The one-file property lane in
`m6/WO-CARDALOG-LC3D-PROPERTY-CLOSURE-LUNA.md` found two production
counterexamples and correctly stopped instead of weakening the tests.

1. Nine eligible allow rows must reject at the finite derived-relation bound
   with `CLOG-E2615`. Current build injects all eligible rows as synthetic
   `tx_signatory` fixtures, so the ninth fixture fails earlier with
   `CLOG-E2511` at the signatory bound.
2. The retained program must fail closed when a runtime context has a ninth
   signatory. Current lowering passes no `max_signatories`, so a qualifying
   signer among nine can still return Unit success.

These are product defects. The prior test-only ACL did not permit their repair.

## Frozen policy

- Author allow and deny tables are not universally capped at eight.
- The derived eligible relation is capped at eight.
- Runtime `tx_signatory` input is capped at eight.
- Nine total allow facts with one denied overlap and eight eligible rows is
  admitted and must preserve reference/retained agreement.
- Nine eligible rows reject with `CLOG-E2615`, located at the authorization
  rule head, before an artifact is published.
- Nine runtime signatories reject in both the independent reference path and
  the retained UPLC path. The retained evaluator class is exactly
  `Eval_reference.Failure`.
- Duplicate and overlap semantics remain unchanged.

## Required repair

### Admission bound

After computing `eligible_keys`, enforce the existing derived finite bound
directly. Return `CLOG-E2615` with the same stable finite-derived-bound meaning
as `Reference_runtime.add_derivation`. Do not manufacture more than eight
synthetic signatory fixtures merely to make the reference executor rediscover
the already-known cardinality. Do not replace `CLOG-E2615` with the observed
`CLOG-E2511`.

The direct admission check must not cap either source table. The nine-total /
one-overlap case must reach reference construction with exactly eight eligible
fixtures and remain admitted.

### Retained runtime bound

Pass the plan-owned signatory bound to
`bounded_authorized_signer_count_at_least_in_context`. Do not leave
`max_signatories` absent. The candidate is rebuilt and validated before
lowering; convert only the validated value. Keep the existing overflow site and
`LC2 signatory bound exceeded` failure.

Do not change the general shared backend fragment or other CardaLog routes in
this lane.

## TDD and commits

1. Preserve the current ACL-only property matrix as the coherent RED commit.
   It must fail for both counterexamples above. Remove temporary probes and any
   expectation changed merely to match current behavior before committing.
2. Make one GREEN commit limited to the two production files.
3. Add a reviewed follow-up only for a real review finding.
4. No attribution, sign-off, generated, or review trailers. Never use
   `git commit --trailer`. Do not push.

## Required gates

Use bounded commands and keep live output visible:

```sh
timeout 600 nix develop -c dune build test/cardalog/test_bounded_auth.exe
timeout 600 nix develop -c dune exec test/cardalog/test_bounded_auth.exe -- -runner sequential
timeout 1200 nix develop -c make test-cardalog
timeout 600 nix develop -c make examples-cardalog
timeout 600 nix develop -c make test-family-native-identity
timeout 600 nix develop -c make test-family-portfolio
timeout 600 nix develop -c dune build @install
git diff --check 19ad430c7401cc8e687d1e3e3aa0a75d6f2ca409..HEAD
```

Also prove the exact base fails the two new boundary tests for the recorded
reasons. The current CardaLog H11 candidate is separate. Do not attribute its
protected expectations to this lane, and do not merge H11 into this worktree.

## Fixed handoff

Return base, RED, GREEN, head and tree SHAs; exact ACL diff; public API
comparison; focused/full/examples/native/portfolio/install gates; base-failure
comparison; `git diff --check`; trailer scan; clean status; and remaining
blockers. Do not request cleared review until the complete original property
work order plus this repair order is green.

## Non-goals

- generic retained Horn lowering, aggregate expansion, or Wave 6;
- CardaLog H11 integration or protected Source Map expectations;
- changing table capacity policy;
- weakening the exact reference/retained/mutant property matrix;
- edits outside the expanded ACL.
