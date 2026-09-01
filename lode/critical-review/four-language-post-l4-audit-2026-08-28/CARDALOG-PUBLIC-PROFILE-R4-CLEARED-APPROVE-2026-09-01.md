# CardaLog public-profile R4 cleared review — APPROVE — 2026-09-01

## Review identity

- Verdict: **APPROVE**
- Review mode: cleared, independent, read-only, GPT-5.6-sol xhigh
- API lineage base: `cad86352cd8c9f539b420f7ecfdc8b05e4acda52`
- R4 implementation base: `717d20232cb2a692a9d940904511c044064f19e6`
- Approved head: `975aae9ce730105fef660dada682ea95826a9160`
- Approved tree: `de3a3da8ef9bb75e0660e4191adf8fd1b8238714`
- Worktree: clean

The review made no source, test, example, or build-system change.

## Findings

No blocking findings. R4 closes the inferred-interface defect and preserves
the complete R3 runtime boundary.

### Installed API proof

- Public CMI inventory is exact: 40 at the lineage base and head.
- The private inventory contains only
  `cabol_cardalog__Cardalog_public_private.cmi`.
- Findlib omits `.private`, and an installed client cannot reach the private
  module.
- Twenty-four existing explicit `.mli` files are byte-identical to the base.
- `cardalog_tooling.mli` has only the approved
  `compile_public_structured` addition.
- All 15 formerly inferred public interfaces match the base after normalized
  `ocamlc -i` comparison.
- In particular, `Family_ports`, `Residual_sc_narrowing`, and `Surface` have
  their exact base interface digests again.

### Runtime preservation

- The exact route parses and checks once, then carries the checked program,
  output identity, and optimization through private domain-local context.
- Legacy calls keep their prior parse/check/validation behavior and O1 defaults.
- All 50 artifacts for the ten census routes are byte-identical between R3
  and R4 at the same paths; both versions are silent.
- The full diagnostic, artifact, alias, rollback, invariance, and contained
  `pluc` boundary remains green.

## TDD history

- RED `e7fef5a92d9cae3ad65dac0362587e968a915664` is tests-only and fails on the
  exposed `family_ports.ml` inferred interface.
- GREEN `755105547e40b17d28690be6911f3494aa577b68` provides the private
  implementation and compatibility interface.
- Follow-up `975aae9ce` retains the CMI check inside the existing API case and
  preserves the 667-case census.

## Gate evidence

- `dune build @install`: pass.
- Prescribed focused gate: 10/10.
- Atomic publication: 15/15.
- Installed API/client: 2/2.
- `make test-cardalog`: 667/667; pass.
- Five examples: pass.
- Family portfolio: 27/27.
- Native identity: 4/4.
- L4 route runner: 12/12.
- Clean archive: install, 10/10, 15/15, 2/2, 667/667, and examples pass.
- Aggregate public compile passes CardaLog and reaches the unchanged external
  Karda `--source` blocker.
- ACL, `git diff --check`, and prohibited-trailer scans pass.

One initial full-lane run had a non-reproduced `posix_spawn` failure for an
existing `pluc` binary. Two subsequent worktree runs and the clean-archive full
lane passed, so the independent reviewer did not classify it as an R4 finding.

## Decision

Approve `975aae9ce730105fef660dada682ea95826a9160` for controller integration.
