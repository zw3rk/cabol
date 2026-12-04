# WORK ORDER — CardaLog source operands and public-route coherence

## Objective

Repair the public CardaLog source-authority defects that remain outside the
H11 semantic-source-map work:

- the paid-to family port ignores its source beneficiary and substitutes
  `"ben"`;
- public `check` and public `compile` accept different languages;
- an owned checked/planner/family error can lose to a later recognizer;
- source-controlled integers can reach unchecked `Z.to_int` and raise
  `Z.Overflow`.

## Dependency, ownership, and base

- Start only after the CardaLog H11 branch is integrated or explicitly
  superseded. Do not mix an unreviewed map repair with this semantic slice.
- Work only in a fresh isolated CardaLog worktree from then-current controller
  `master`.
- Suggested worktree:
  `/Users/angerman/Projects/zw3rk/cabol-cardalog-source-truth-p0`.
- Suggested branch: `family/cardalog-source-truth-p0`.
- Write ACL: `src/cardalog/**`, `test/cardalog/**`,
  `examples/cardalog/**`.
- Do not edit substrate, other frontends, controller evidence, or source-map
  goldens. Do not push or add attribution trailers.

## Reproduced defects

1. `family_ports.try_paid_sum` substitutes `"ben"` instead of extracting the
   beneficiary term from the checked `tx_output(Beneficiary, Amount)` goal.
   Replacing `ben` with `alice` produced byte-identical UPLC.
2. Shipped `shared_paid_to.clog`, `shared_signer_count.clog`, and
   `shared_valid_from.clog` fail public `cardalog check` but pass public
   `cardalog compile`.
3. `try_typed_residual` and default tooling can discard an owned error and try
   a weaker exact family recognizer.
4. Multiple family ports convert source integers without checked bounds.

## Required semantic laws

1. Parse and check once. A checked/planned source has one authoritative
   lowering result. An owned error is final.
2. `check` is static and accepts every source that `compile` can lower.
   Compilation success implies static-check success for the same bytes and
   public language version.
3. Extract beneficiary, threshold, time, amount, digest, and other business
   operands from checked terms. Predicate names select declarations, not
   hidden business values. No route may inject `ben` or another fixture value.
4. Changing `ben` to `alice` changes the artifact and runtime beneficiary
   behavior. Consistently renaming a predicate or logic variable does not.
5. A missing, extra, reordered, ill-moded, ill-typed, or unground operand
   returns one stable located diagnostic and no artifacts; it cannot fall
   through to another recognizer.
6. Check every source-to-host numeric conversion. Boundary and huge values
   return a located domain/range diagnostic, never an exception or substitute
   integer.
7. Machine diagnostics retain the authoritative closed D-DIAG schema. CLI
   failure is atomic and preserves output sentinels.

## TDD and commits

Make one trailer-free RED commit before implementation. Cover:

1. exact `ben` versus `alice` artifact and retained-behavior sensitivity;
2. variable and predicate renaming invariance;
3. all shipped compile sources passing the same static check;
4. owned-error dominance over every later recognizer;
5. `max_int+1`, `min_int-1`, and huge signed values at every family-port
   conversion seam;
6. exact structured diagnostics, empty success stdout, and sentinel-preserving
   no-artifact failure.

Then make focused GREEN commits. Do not replace one spelling recognizer with
another filename, comment, formatted-message, or source-substring check.

## Required gates

```sh
timeout 1200 nix develop -c dune exec test/cardalog/test_source_truth_p0.exe -- -runner sequential
timeout 1200 nix develop -c make test-cardalog
timeout 600 nix develop -c make test-family-portfolio
timeout 600 nix develop -c make test-family-native-identity
timeout 1200 nix develop -c dune build @install
git diff --check
```

Request a fresh GPT-5.6-sol xhigh review of the complete RED/GREEN range. The
final worktree must be clean.

## Non-goals

- Generic finite-Datalog lowering beyond the currently owned checked plans
- Positive recursion or bounded closure
- H11 source-map implementation
- Canonical-V3 frozen-vector migration
- Source-map golden rebaseline
- Other frontend or substrate changes
