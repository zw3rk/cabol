# Cleared review: UPLC occurrence provenance

Date: 2026-09-08

Candidate: `/Users/angerman/Projects/zw3rk/cabol-uplc-provenance-20260908`

Reviewed range: `d04902ed6..5abfea9271b542b43183e5f4b9a51becee52ff38`

Verdict: **REQUEST CHANGES**

## Blocking finding

### High: identity elimination loses the result-use provenance of a variable replacement

`src/uplc/optimize.ml:35-38` recognizes an identity body through its
`TLocated` wrapper, then returns `arg` unchanged. This differs from the
candidate's beta-substitution policy at `src/uplc/optimize.ml:15-22` and
`:80-83`, which transfers the bound-variable use location to a replacement
when that replacement remains a variable.

This is reachable through ordinary candidate codegen. The following located
CPS term is sufficient:

```ocaml
C.TLocated
  (loc 20,
   C.TLet
     ("x", C.TLocated (loc 10, C.TVar "ctx"), C.THalt (C.TVar "x")))
```

`src/uplc/codegen_textual.ml:258-265` lowers it to the equivalent of:

```ocaml
Apply
  (Lambda (x, TLocated (line20, Var x)),
   TLocated (line10, Var ctx))
```

The remaining variable after eliminating the binding represents the result
use at line 20. `Optimize.beta_reduce` produces `TLocated (line20, Var ctx)`,
which is consistent with the documented use-site relocation policy.
`Optimize.optimize_identity_applications` instead produces
`TLocated (line10, Var ctx)`. Because identity elimination runs first at every
enabled optimization level, O1, O2, and O3 all render the surviving `ctx`
mapping at line 10. The line-20 occurrence is lost. O0 contains both the
line-20 bound-variable occurrence and the line-10 argument occurrence.

This violates the candidate's central guarantee that nearest-enclosing CPS
variable occurrence provenance survives optimization. It is not an arbitrary
structural-wrapper case: codegen itself emits this variable-leaf-only shape.

Required correction: when the viewed identity body is a located variable,
apply that variable-use location to an argument that optimizes to a variable,
using the same replacement rule as beta substitution. Keep constants and
compound arguments unwrapped so optimizer redexes remain visible. Add a
codegen-through-O0/O1/O2/O3 regression for the CPS term above, including the
line-20 retained-use assertion and compact text equality against the unlocated
term.

## Other inspected paths

The isolated probe found no additional blocker in the bounded checks:

- `alpha_freshen` preserves outer and nested wrappers while refreshing binder
  uniques.
- Eta reduction removes the eliminated bound-variable occurrence and retains
  the function variable's wrapper.
- Substitution of a compound expression does not wrap it, and the resulting
  arithmetic redex still folds.
- CSE is location-transparent for comparison, avoids the wrapper-induced
  self-reference reported in the handoff, and produces the same compact UPLC
  as the unlocated input when the fresh-name supply is reset equally.
- The printer and reference evaluator treat wrappers as semantically and
  textually transparent for the codegen invariant.

The intended byte-equivalence boundary is correctly narrower than arbitrary
public wrapper placement. This review assessed generated variable-leaf
wrappers and does not require optimizers to expose redexes hidden by arbitrary
structural `TLocated` placement.

## Public source and rebuild boundary

The only public source API change in this range is the additive
`Uplc_ast.term` constructor `TLocated`. It is source-breaking for exhaustive
pattern matches and therefore requires affected clients to add an unwrap case
and rebuild. The immutable candidate alone does not pass `dune build @all`:
the preserved log
`/private/tmp/cabol-completion-20260908/uplc-provenance-all-build-final.log`
shows the introduced UPLC exhaustiveness error at
`test/pascard/test_l_p2_properties.ml:223`; its other reported `TLocated`
errors are pre-existing CPS-client composition gaps at the candidate base.
This is an explicit composition/rebuild boundary, not a hidden claim that the
standalone range is globally buildable.

Filename qualification and declaration-only backend caller composition are
outside this candidate by design. I did not report their absence as a finding.
The authoritative composition rule used for this review is: with
`source_map_locs=None`, matching nonempty source paths may derive origins; with
no qualifying source, output retains the empty skeleton.

## Reproduction and terminal outcomes

Probe clone and source:

`/private/tmp/cabol-uplc-cleared-probe.G3thPK/test/backend/test_uplc_review_probe.ml`

The immutable candidate and controller worktree were not edited.

1. `git -C /Users/angerman/Projects/zw3rk/cabol-uplc-provenance-20260908 rev-parse HEAD`
   returned `5abfea9271b542b43183e5f4b9a51becee52ff38`.
2. `git -C /Users/angerman/Projects/zw3rk/cabol-uplc-provenance-20260908 status --short`
   returned no output.
3. `git diff --check d04902ed6..5abfea9271b542b43183e5f4b9a51becee52ff38`
   exited 0.
4. `timeout 60 nix develop -c dune exec ./test/backend/test_uplc_review_probe.exe -- -runner sequential -no-output-file`
   in the probe clone exited 1. It ran 6 cases: 5 passed and the identity
   provenance case failed with `expected: 20 but got: 10`. The same run printed
   O1/O2/O3 `ctx lines=10`.
5. `timeout 60 nix develop -c dune exec ./test/backend/test_uplc_review_probe.exe -- -runner sequential -only-test 'cleared provenance probe:5:CSE' -no-output-file`
   exited 0: the CSE case passed and the other five were skipped.

No network or service calls were made. No broad gate was repeated after the
blocking counterexample was reproduced.
