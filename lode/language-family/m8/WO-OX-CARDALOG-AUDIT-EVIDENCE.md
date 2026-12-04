# WORK ORDER — CardaLog / prepare CLOG-7 external-review evidence

**Lane:** `cardalog`
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-cardalog-audit-evidence-r1`
**Branch:** `family/cardalog-audit-evidence-r1`
**ACL (write only):** `test/cardalog` only, including its Dune file and existing audit docs
**Test target:** `make test-cardalog`
**Planning base:** `f1153f91`; re-pin the reviewed lane tip before dispatch
**Dispatch state:** final lane slice; reviewer and protocol must be frozen first

## Required review freeze

Do not dispatch until the user names an independent reviewer competent in
Datalog/Mercury semantics and Cardano/UPLC, and freezes the intended base,
route categories, commands, skip policy, join/cardinality and cost schema, and
per-section PASS/FAIL rules. After evidence preparation, the middle-manager
freezes the exact candidate commit and pack root/hash; only then does the
reviewer rerun it. A missing PluC run cannot close a cost box.

## Goal

Prepare reproducible evidence for the eight empty CLOG-7 external-review
sections. Update the stale self-authored audit candidate, but leave every
external sign-off box empty for the independent reviewer.

## Acceptance (must all hold)

1. Inventory every reachable public route: legacy compile/explain; exact
   flagship; bounded-auth prepare/check/format/plan/explain/eval/cost/map/
   compile; checked Horn parse/check/plan/reference execution; and every public
   RelCore/residual entry exposed by `cabol.cardalog`.
2. Record exact revision, re-derived language/tool versions, argv, timeouts, source and
   artifact hashes, schemas/purposes, route/specialization stamp, retained
   vectors, map/fingerprint, Flat/double-CBOR state, and exact tool/cost state.
   Recompute suite/example counts and the surface description; do not copy the
   stale 106/114 counts. The honestly re-derived version may remain `0.0.0`.
3. Add a deterministic generated adversarial/property corpus with persisted
   seeds and reproducers. Cover stratification, modes/determinism, witness
   revalidation, duplicates, bounds, malformed contexts, all supported
   purposes, late rejects, and independent reference-versus-retained
   outcomes. A timeout is distinct from rejection.
4. Add a written operational-semantics deliverable with source/test
   traceability for finite joins and relation multiplicity; mode/groundness
   scheduling; saturation and `Converged`/`HitBound`; ground closed-world NAF
   and stratification; aggregates; and the finite-specialization/on-chain
   lowering boundary. Separately provide exact evidence for no on-chain
   relational engine, modes/determinism, witness revalidation, and bounded
   folds rather than relying on a generic “eight sections” claim.
5. Produce input/join cardinality and cost facts for every retained path.
   Accepting normal/max runs require complete actual PluC CPU/memory.
   Compile-time max+1 refusal records cost as not applicable plus the enforced-
   bound evidence. Rejecting PluC runs without complete costs record typed
   `Uncosted` with exact exit/log evidence; never fabricate numbers. Label
   every limit as enforced or observational.
6. Update the existing `AUDIT-FREEZE.md` and `AUDIT-PREVIEW.md` from generated
   evidence. State that this is compiler/preparer evidence, not independent
   review. Add a machine validator for referenced paths, hashes, typed
   unavailable reasons, bounded commands, and stale claims.
7. Leave all eight external boxes empty in the preparer commit. GLM, the lane
   middle-manager, and the controller cannot self-sign. Hand off one immutable
   pack root/hash and the exact rerun command to the named reviewer.
8. Require PluC and run the exact bounded gate below. Commit the preparation
   pack when green. A source/example defect is a stop-and-route-back finding;
   do not widen this evidence-only ACL.

```sh
timeout 1200 nix develop -c dune exec test/cardalog/test_audit_evidence.exe -- --require-pluc
timeout 1200 nix develop -c make test-cardalog
timeout 600 nix develop -c make examples-cardalog
timeout 600 nix develop -c make test-family-native-identity
timeout 600 nix develop -c make test-family-portfolio
timeout 1800 nix develop -c make test
git diff --check
```

## Independent closeout

The named reviewer reruns the frozen protocol at the exact commit, records one
PASS/FAIL plus evidence for each of the eight boxes, and returns immutable
reviewer-authored material. The controller preserves it under
`lode/critical-review/`.
Every finding is resolved and the protocol reruns before the FE audit document
may link the review and check a box. Green OUnit output alone is insufficient.

## Non-goals

- Generated-agent or self-authored external sign-off
- Hiding unavailable cost, unsupported execution, or skipped routes
- New language semantics during the audit-preparation slice
- Production/source/example changes; route any defect back to a new exact ACL
- Editing controller-owned `lode/` evidence from the FE lane
- Co-authored-by or generated attribution trailers

## Handoff back to middle-manager

Leave the frozen reviewer/protocol, exact commands/outcomes, pack root/hash,
source-tree hash, tool versions, changed paths, commit hash, open review
questions, and final `git status --short` output.
