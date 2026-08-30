# Work order — Karda source-truth P0

## Objective

Remove the public Karda miscompile in which FC01 and FC05 source expressions
read datum operands but the emitted artifact uses caller-supplied specialization
values instead. Make an owned parse, check, or lowering error final. Make every
host-width conversion on the affected public routes fail closed.

This is the Karda part of FL-W-1-13 and FL-W-1-14. It is a correctness repair,
not the general Karda array-language programme in OX-G04 or FL-W6-04.

## Ownership and base

- Work only in `/Users/angerman/Projects/zw3rk/cabol-karda-source-truth-p0`.
- Branch: `family/karda-source-truth-p0`.
- Frozen base: controller `990c9c0d4`.
- Write ACL: `src/karda/**`, `test/karda/**`, `examples/karda/**`.
- Do not edit controller checklists, family evidence, other frontends,
  substrate, source-map goldens, or generated family documents.
- Do not push. Do not add attribution trailers.

## Verified defects

### FC01 and FC05 substitute specialization values

`Surface.compile_without_header` selects `Fc01_live` and `Fc05_live` from the
checked structural route, but the residual fragments still close over
`specialization.beneficiary`, `specialization.custodian`, and
`specialization.minimum`. The source reads `datum.beneficiary`,
`datum.custodian`, and `datum.amount`. `KARD-W2401` and `KARD-W2450` admit this
semantic mismatch; a warning does not make the artifact source-truthful.

The deadline is already decoded from the datum. Preserve that behavior.

### An owned error can fall through

`compile_without_header` can retry `parse_vector_sc_legs` after the canonical
parser/checker rejects a source. A malformed or unsupported canonical array
program must retain its own located error. A later scanner must not reinterpret
it as a different grammar or emit a weaker artifact.

### Public routes still contain unchecked conversions

The affected paths retain direct `Z.to_int` calls after checking arbitrary-
precision source values, notably in `Fc05_live` residual construction and
probe contexts. Audit the FC01/FC03/FC05 path from checked source through
artifact production. No source integer, bound, threshold, minimum, deadline,
or derived count may reach `Z.to_int` without a preceding exact domain check.

## Required semantic law

1. Parse and check one canonical source once. Its checked operations and
   operands determine the lowering route.
2. FC01 and FC05 emitted policy operands come from decoded runtime datum or
   context fields named by checked source. They do not come from CLI values,
   fixture values, filenames, binding names, comments, or policy labels.
3. The optional installed `fc01_specialization` and `fc05_specialization`
   parameters remain source-compatible in this slice. If retained for
   compatibility or off-artifact probes, changing them must not change UPLC,
   runtime policy semantics, or source-map associations.
4. Datum mutation changes the observed verdict without recompilation. The same
   artifact must accept and reject different datum values as the source says.
5. A checked source-operand mutation changes the artifact or behavior, or
   receives one final located unsupported-lowering diagnostic.
6. Once a route owns the source, its parse, type, bound, or lowering error is
   final. Do not retry vector, migration, narrowing, script-argument, family,
   or exact-policy recognizers.
7. Keep source integers as `Z.t`. Before any unavoidable host `int`
   conversion, check the exact domain and return one located diagnostic. Never
   raise `Z.Overflow`, substitute a value, emit success stdout, or publish a
   partial artifact.
8. Preserve the real six-purpose narrowing route. This P0 does not broaden or
   weaken its runtime purpose gates.
9. Preserve installed signatures. A breaking `compile_auto` result-type or CLI
   namespace change requires a separate approved compatibility decision.

## Implementation boundary

- Replace literal-key signer fragments in FC01/FC05 with bound-value variants
  fed by the datum decoder. Do the same for the paid-output beneficiary and
  minimum. Reuse the existing datum-bound deadline route.
- Decode each required datum field once per branch or through one shared
  decoded scope. Do not duplicate fragile raw `ScriptContext` indices in the
  frontend when a checked shared fragment exists.
- Keep FC05 claim/refund dispatch and branch noninterference intact. Claim uses
  datum beneficiary/minimum/deadline; Cancel uses datum custodian and ignores
  Claim-only fields after the datum shape is valid.
- Remove `KARD-W2401` and `KARD-W2450` only when their admitted baking is gone.
  Do not replace them with a quieter warning or hidden consistency check.
- Make canonical ownership explicit before fallback. Preserve the original
  structured code and exact source span. Do not choose an error by string
  severity or by filename/name inspection.
- Reuse existing checked conversion conventions:
  `KARD-E2424` for FC01/FC03 host-domain failures and `KARD-E2451` for FC05.
  A more specific existing checked code wins. Do not add an exception parser
  or a second diagnostic envelope merely for this slice.
- Preserve `Surface.compile_auto`, `Surface.compile_located`, narrowing,
  script-argument, family action dispatch, and installed module signatures.
- Successful CLI publication remains transactional. Any failure leaves
  pre-existing UPLC/map/Flat/double-CBOR bytes unchanged and no stage or backup
  files behind.

## Required retained RED tests

Commit focused failing tests before implementation.

1. Compile one FC01 source twice with different specialization beneficiary,
   minimum, and deadline values. Require identical UPLC and policy behavior.
   Evaluate one artifact against at least two datum sets and prove that the
   datum beneficiary, amount, and deadline—not either specialization—control
   the verdict.
2. Do the same for FC05. Exercise Claim and Cancel on one artifact. Mutate
   datum beneficiary, custodian, minimum, and deadline independently; prove
   branch-field noninterference and unknown-action rejection.
3. Mutate the checked source operand while keeping the source structurally
   valid. Require a changed artifact/verdict or one exact located unsupported
   diagnostic. A name-only, filename-only, comment, or caller-specialization
   mutation must not select semantics.
4. Give an owned canonical program a syntax error, a type error, a bad bound,
   an unsupported checked operation, and a malformed FC action expression.
   Require its first owned code and exact span through `compile_auto`,
   `compile_located`, and the CLI. Prove no vector/family fallback can compile
   it.
5. Exercise every affected integer at `min_int`, `max_int`, `min_int-1`,
   `max_int+1`, and very large positive and negative values. Cover FC01/FC03
   bounds and thresholds plus FC05 minimum, deadline, and bounds. Non-fitting
   values produce exactly one located `KARD-E2424` or `KARD-E2451`, empty
   success stdout, and no artifacts. No case raises `Z.Overflow`.
6. Pin wrong-purpose runtime negatives for the repaired FC01/FC05 artifacts.
   Do not infer purpose enforcement from metadata.
7. Add an installed consumer that compiles against the unchanged public
   signatures and proves specialization independence.
8. Add a real publication-failure test with a sentinel output and a requested
   sibling path made unusable. Require rollback, no temporary debris, and the
   original bytes intact.

## Source-map baseline boundary

At the frozen base, `make test-karda` is already red for the separate OX-I05
map reconciliation: nine main-suite `SMAP-E016` failures, FC03 residual source
metadata, output-mask map evidence, and three audit-plan JSON goldens. Do not
edit those assertions or maps in this P0.

Every newly repaired route must still validate its map against the exact
emitted UPLC. Report the inherited failures separately. A broad green claim is
invalid until OX-I05 is resolved with explicit approval.

## Independent final review — blocking corrections (2026-08-30)

A cleared GPT-5.6-sol xhigh review of merge base `64510ae0f` through candidate
`7ab1c1030` returned **REQUEST CHANGES**. Green focused suites do not override
the following three defects.

1. **One owned source still crosses repeated parse/check/lower pipelines.**
   `Surface.compile_without_header` parses and classifies, then
   `canonical_route_raw` classifies again. `Semantic_specialization.classify`
   checks independently for FC01, FC03, and FC05. FC01 and FC05 live lowering
   parse/check/lower again, and both repeat plan lowering or validation. The
   CLI also parses/classifies before calling `Surface`. Refactor the common
   installed compilation boundary around one prepared checked programme and
   one selected lowering route. The CLI must consume that same result. Add
   retained instrumentation or dependency-injected counters that fail if one
   public compile performs more than one parse, one check, or one owned
   lowering. Do not use caches, exception text, or a second classifier to make
   the counter pass.
2. **Two-file publication can leave a mixed generation.**
   `karda_main.ml` renames the map first and the UPLC second without rollback.
   The existing directory-target test fails during preflight and does not
   exercise failure after the first rename. Add a RED regression using the
   reviewed reachable case: a map destination symlink to a directory and the
   UPLC destination below that symlink. Preflight currently accepts it; the
   first rename replaces the symlink and the second rename fails. Implement a
   real two-output transaction with backups and rollback. On every injected
   failure, both old outputs must remain byte-identical and no stage or backup
   file may remain.
3. **Commit `a21d12b9e` crosses the frozen OX-I05 boundary.** Restore the five
   affected files to their pre-commit behavior in a normal forward commit:
   `src/karda/array_core.ml`, `src/karda/array_core.mli`,
   `test/karda/test_fc03_residual.ml`,
   `test/karda/test_output_mask_residual.ml`, and `test/karda/test_karda.ml`.
   Do not rewrite history. Do not compensate by refreshing any source-map or
   audit golden. The inherited OX-I05 failures remain a separately approved
   programme.

The reviewer separately confirmed that the six dirty FC01/FC03/FC05 audit
goldens contain only source-truth artifact byte-size changes
(`2029→2018`, `1585→1570`, `8786→8767`) with unchanged fingerprints and
mapping-segment counts. They remain approval-gated and unstaged. The native
identity failure is a stale controller fixture: it uses one amount as both the
datum requirement and paid output, so `4 >= 4` correctly accepts; that fixture
also remains approval-gated outside this lane.

## Corrected candidate and final review (2026-08-30)

The lane continued through controller commits `fb19d2e30` and `e213f5a39`.
The first commit makes the common public route parse, check, select, and lower
an owned FC01/FC03/FC05 source once; restores public Narrowing and
Script_argument exception contracts through a private domain-local boundary;
and puts FC03 prepared-source and structural-extraction seams behind
Dune-private core modules. The installed `Fc03_live` and `Fc03_residual` MLIs
are byte-identical to the committed candidate base. The second commit makes
the CLI honesty fixtures use `Z.t`, exact Conway field classes, and the
four-field FC05 datum without host-width conversion.

Fresh GPT-5.6-sol xhigh review returned **APPROVE**, then approved the exact
committed range `549f02039..e213f5a39`. The index is empty. Only the six
protected audit goldens remain dirty. Focused results are: source truth 9/9,
review blockers 3/3, owned overflow 5/5, semantic specialization 7/7,
installed boundary 2/2, CLI honesty 6/6, FC03 live 8/8, FC05 CLI 14/14,
narrowing 23/23, script arguments 14/14, the single-route handshake,
examples, `dune build @install`, and `git diff --check` all pass.

Do not integrate the branch until explicit approval permits these factual
existing-test corrections:

1. Give both FC05 branches a valid four-field datum envelope in the controller
   native-identity fixture; use datum minimum 5 and paid output 4 for the Claim
   negative.
2. Reconcile the K1D FC01 and K1E FC05 exact source-map site assertions with
   the new datum-owned sites.
3. Replace the stale FC03 residual raw mapping-prefix assertion with decoded
   Source Map v3 invariants.
4. Rebaseline the six FC01/FC03/FC05 audit goldens only through the approved
   OX-I05 source-map procedure.

## Commit sequence

Use small trailer-free commits with visible RED/GREEN boundaries:

1. `test(karda): expose FC01 and FC05 specialization substitution` (RED).
2. `fix(karda): bind FC01 and FC05 policy operands from datum` (GREEN).
3. `test(karda): expose owned-route fallthrough and integer overflow` (RED).
4. `fix(karda): make owned errors final and conversions checked` (GREEN).
5. `test(karda): preserve installed source-truth compatibility`.
6. A separate example migration commit only if a current example makes a
   false baked-semantics claim.

## Required gates

Run every command with a wall-clock bound:

```sh
timeout 1200 nix develop -c dune exec test/karda/test_ox_source_truth_p0.exe -- -runner sequential
timeout 1200 nix develop -c dune exec test/karda/test_ox_owned_overflow_p0.exe -- -runner sequential
timeout 1200 nix develop -c dune exec test/karda/test_installed_source_truth_client.exe -- -runner sequential
timeout 1200 nix develop -c make test-karda
timeout 1200 nix develop -c make examples-karda
timeout 1200 nix develop -c make test-family-portfolio
timeout 1200 nix develop -c make test-family-native-identity
timeout 1200 nix develop -c dune build @install
git diff --check
```

Report exact exits and counts. For `make test-karda`, distinguish new failures
from the frozen OX-I05 baseline. The final worktree must be clean, ACL-pure,
and free of attribution trailers.

## Non-goals

- OX-G04 general canonical expression lowering
- keyed/sparse arrays, group, join, align, scan, or higher-rank semantics
- OX-G05 apply-at-depth `.`
- OX-G06 bulk-array cost evidence
- OX-G07 process, publication, or CLI naming follow-ons beyond preserving
  existing atomic behavior
- changing `compile_auto` from exception to result
- general modules, functions, closures, mutation, Decimal, or floating point
- source-map rebaselines or audit-golden refreshes
- changing canonical V3 or the public action ABI
