# Work order — AdaBasic source-truth P0

## Objective

Eliminate the public AdaBasic semantic miscompile in which a contract name
selects a frozen policy and the compiler ignores the checked validator body.
The artifact must depend on checked source semantics, never on the contract or
file name.

This is the AdaBasic part of FL-W-1-13 and the semantic prerequisite for
OX-F04. It is separate from OX-F05 mandatory `END IF`, source-level local
rebinding lowered to SSA, and general `Basic_core` lowering.

## Ownership and base

- Work only in a fresh isolated AdaBasic worktree.
- Suggested worktree:
  `/Users/angerman/Projects/zw3rk/cabol-adabasic-source-truth-p0`.
- Suggested branch: `family/adabasic-fl-w1-13-source-truth-p0`.
- Base: controller `master` at dispatch time.
- Write ACL: `src/adabasic/**`, `test/adabasic/**`,
  `examples/adabasic/**`.
- Do not edit controller checklists, generated family evidence, other
  frontends, or substrate.
- Do not push. Do not add attribution trailers.

## Reproduced P0 defect

The public compiler currently accepts this source and emits the frozen paid-to
residual even though the validator unconditionally rejects:

```basic
CONTRACT SharedPaidTo
TARGET Cardano.PlutusV3
VALIDATOR Main SPENDING
REJECT "always reject"
END VALIDATOR
END CONTRACT
```

At the reviewed baseline, replacing `REJECT` with `ACCEPT` produces identical
UPLC and source-map hashes. The implementation causes are:

- `try_family_shared` dispatches four shared policies by contract name and
  supplies frozen operands;
- `try_fc_dispatch` contains more name-selected policy routes, including
  `FamilyAlwaysAccept`;
- `compile_source` can discard a route error and try another semantic
  compiler.

The full evidence and implementation preflight are preserved in
`lode/critical-review/adabasic-next-slices-preflight-2026-08-29.md`.

The fresh implementation re-audit adds two defects to this same P0 route
repair:

- an accepted `VALIDATOR ... MINTING` teaching program can be lowered and
  stamped as Spending because `compile_teaching_validator` does not check the
  declared purpose and `compile_from_fragment` hardcodes Spending;
- the teaching validity path calls `Z.to_int` on a checked arbitrary-precision
  `PosixTime`; oversized values terminate with uncaught `Z.Overflow`.

## Required semantic law

1. A canonical source is parsed and checked once. Its checked statement and
   context structure determines the lowering route.
2. A contract name is metadata only. Renaming a supported contract must not
   change its artifact or behavior.
3. Once the current checked route owns a source and returns a parse, check, or
   lowering error, that error is final. Do not fall through to another
   compiler that recognizes a name or weaker shape.
4. Every policy operand in an enrolled artifact comes from checked source or
   an explicit typed compile parameter declared by that source route. Do not
   inject `ben`, `1000`, `40`, `a1`–`a3`, or any other frozen business value
   because of a name.
5. An unsupported checked validator fails with one stable, located lowering
   diagnostic. It emits no success stdout and writes no UPLC, map, Flat, or
   double-CBOR artifact. A pre-existing output sentinel remains byte-identical.
6. Keep installed legacy modules and explicitly parameterized policy APIs
   intact in this slice. Removing installed APIs belongs to the separate
   compatibility-retirement work.
7. For every successful public compile, require
   `checked validator purpose = backend purpose = emitted runtime guard`.
   Implement an honestly supported purpose or return a stable located
   unsupported-purpose diagnostic. Never substitute Spending.
8. Keep checked integers arbitrary precision. Before any unavoidable host
   `int` conversion, test the exact domain and return one located diagnostic
   with no artifacts. `max_int+1`, `min_int-1`, and very large positive and
   negative values must never raise `Z.Overflow` or reach a substitute value.

## Implementation boundary

- Remove `try_family_shared` from the enrolled canonical compile route.
- Remove every contract-name semantic branch from the enrolled
  `try_fc_dispatch` route, including `FamilyAlwaysAccept`.
- Route only through checked structural lowerers. Reuse
  `Basic_context_residual` where the source already declares the required
  context and operands.
- Do not replace name dispatch with a filename check, source substring scan,
  comment marker, or another frozen recognizer.
- Add a located lowering outcome. Freeze these public fields unless an
  existing stronger convention requires a compatible spelling:
  - outer code: `ABAS-LOWER`;
  - inner stable code: `ABAS-E2401`;
  - origin: lowering;
  - message: `checked validator body has no supported AdaBasic lowering`;
  - primary: the first unsupported statement.
- Migrate current `examples/adabasic/shared_*.abas` sources only when they can
  state their real policy honestly. A name-selected example must not remain a
  product example. If a policy has no checked structural lowerer, keep its
  source and tests explicitly check-only/historical pending the general
  lowering work; do not preserve a false compile claim.

## TDD and commits

Make one focused trailer-free RED commit before implementation. It must retain
at least these public-route regressions:

1. `SharedPaidTo` with `REJECT "always reject"` fails lowering and cannot emit
   the paid-to artifact.
2. `FamilyAlwaysAccept` with a rejecting body cannot compile as accept-all.
3. Renaming an honestly supported contract preserves artifact and behavior.
4. Mutating a source credential, amount, deadline, action, or terminal changes
   the artifact/observed behavior or produces a located error.
5. A comment or unused-binding mutation does not change supported behavior.
6. An owned structural-lowering error cannot reach a later route.
7. `compile -o OUT --source-map` failure leaves every requested artifact absent
   and preserves pre-existing sentinels.
8. A valid source-purpose mutation changes the runtime guard and observed
   wrong-purpose behavior, or returns the located unsupported-purpose error.
9. Host-width boundary and huge `PosixTime` inputs return exactly one stable
   located diagnostic, empty success stdout, and no artifact changes.

Then make focused GREEN commits. Source/example migrations must be separate
from compiler-route implementation when they are large enough to obscure the
semantic diff. Do not change assertions merely to bless the old name-selected
behavior; preserve their intent against an honest source route or relabel the
fixture as check-only/historical.

## Required probes

Negative:

```sh
adabasic compile hostile-shared-paid-to.abas \
  -o hostile.uplc --source-map
```

Expected: exit 1, empty stdout, one located lowering diagnostic at the
`REJECT` statement, and no artifact changes.

Positive:

```sh
adabasic compile \
  examples/family/contracts/FC05-vault-claim-cancel/adabasic/port.abas \
  -o honest-paid-to.uplc --source-map
```

Expected: exit 0 through a checked source-owned route. A contract-name-only
mutation preserves policy behavior.

## Required gates

Run with wall-clock bounds:

```sh
timeout 1200 nix develop -c dune exec test/adabasic/test_ox_source_truth_p0.exe -- -runner sequential
timeout 1200 nix develop -c dune exec test/adabasic/test_purpose_overflow_p0.exe -- -runner sequential
timeout 1200 nix develop -c make test-adabasic
timeout 1200 nix develop -c make examples-adabasic
timeout 1200 nix develop -c make test-family-portfolio
timeout 1200 nix develop -c make test-family-native-identity
git diff --check
```

Report exact commands, exit codes, test counts, affected examples, commit
range, and any route that remains check-only. The final worktree must be clean.

## Non-goals

- OX-F04 command-namespace retirement
- OX-F05 mandatory `END IF`
- `DIM` rebinding, definite-assignment, and SSA-lowering changes
- General functions, records, collections, or `Basic_core` lowering
- Installed legacy API/module removal
- Frontend-independent evidence regeneration
