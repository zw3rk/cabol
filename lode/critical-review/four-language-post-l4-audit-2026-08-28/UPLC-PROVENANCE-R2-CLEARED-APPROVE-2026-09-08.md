# Cleared re-review: UPLC identity provenance repair

Date: 2026-09-08

Candidate: `/Users/angerman/Projects/zw3rk/cabol-cps-located-phase-b-20260908`

Reviewed RED-to-GREEN range:
`0f2650501..93347f504af6774b68768cab9f5333e5bb0b140d`

Verdict: **PASS / APPROVE focused repair**

The repair at `93347f504` discharges the blocking identity-elimination finding
from the cleared review of `5abfea927`. The original `5abfea927` verdict
remains **REQUEST CHANGES**; this approval applies to the repaired code at the
exact hash above.

## Findings

No blocking or non-blocking defect was found in the focused repair.

`nearest_variable_origin` descends through the identity body's chain of
`TLocated` wrappers and returns the wrapper directly around the variable. The
identity guard already proves that the body is such a wrapper chain ending in
the bound variable, so the helper's narrow shape is correct. For nested
wrappers, it selects the innermost origin.

The identity pass first optimizes the argument. It then uses the existing
`relocate_variable_use` policy:

- a variable replacement loses its old argument wrapper and receives the
  identity body's retained-use origin;
- an unlocated identity body leaves the argument provenance unchanged;
- a constant or compound replacement remains unwrapped, so structural redexes
  stay visible to later passes.

This matches beta substitution and restores the intended provenance without
changing serialized UPLC. Nested identities resolve from the inner retained
use to the outer retained use as each identity is eliminated.

## Independent evidence

The independent probe used ordinary CPS codegen for the original failure and
direct UPLC terms for the edge controls. All 11 cases passed:

- original located CPS `TLet` at O0, O1, O2, and O3;
- source-map rendering of the retained `ctx` use at line 20;
- compact UPLC equality against the same unlocated input;
- identity output agreement with direct beta reduction;
- nested body wrappers select the innermost location;
- nested identities leave the outermost retained-use location;
- an unlocated identity body preserves the argument location;
- constant and compound arguments remain unwrapped;
- the compound arithmetic argument remains foldable;
- alpha-freshening preserves nested wrappers;
- eta reduction retains the function variable origin;
- compound substitution remains foldable;
- location-transparent CSE remains byte-equivalent and does not recreate the
  prior self-reference issue.

The candidate's focused provenance suite also passed 10/10. The RED commit was
independently checked and failed exactly the retained-use identity case, while
the GREEN hash passed it.

## Scope and boundaries

This repair adds one private optimizer helper and changes no public API. It
does not add a new source or rebuild boundary. The broader provenance
candidate still contains the previously disclosed additive public
`Uplc_ast.term` constructor, so exhaustive external clients still require an
unwrap case and rebuild. This focused approval does not erase that existing
composition boundary.

Per the re-review request, I did not audit unrelated Phase B filename
qualification, source-map composition, frontend code, or newer integration
changes. The manager's reported broader gate results were treated as context,
not as substitutes for the independent focused probes.

## Commands and terminal outcomes

1. `git status --short` in the immutable candidate returned no output.
2. `git rev-parse HEAD` returned
   `93347f504af6774b68768cab9f5333e5bb0b140d`.
3. `git diff --check 0f2650501..93347f504` exited 0.
4. In the RED clone `/private/tmp/cabol-uplc-r2-red.GfvjSp`,
   `timeout 180 nix develop -c dune exec ./test/backend/test_uplc_provenance.exe -- -runner sequential -no-output-file`
   exited 1: 10 cases ran, 9 passed, and
   `identity keeps retained use O1..O3` failed.
5. In the immutable GREEN candidate, the same bounded command exited 0:
   10 cases ran and all passed.
6. In the independent probe clone
   `/private/tmp/cabol-uplc-r2-cleared-probe.yGLeI9`,
   `timeout 300 nix develop -c dune exec ./test/backend/test_uplc_r2_review_probe.exe -- -runner sequential -no-output-file`
   exited 0: 11 cases ran and all passed.

Independent probe source:
`/private/tmp/cabol-uplc-r2-cleared-probe.yGLeI9/test/backend/test_uplc_r2_review_probe.ml`

The immutable candidate and controller worktree were not edited. No network,
service, model, or frontend calls were made.
