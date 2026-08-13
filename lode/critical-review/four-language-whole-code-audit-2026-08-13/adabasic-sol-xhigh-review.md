# AdaBasic independent audit

## Executive verdict

AdaBasic is not yet the complete language defined by the dossier. At HEAD `5f40788edb7e6ed84c21f1c2f4b8d67dd7d4ad18`, it is a recognizably BASIC-shaped, statically checked canonical subset plus a separate legacy teaching DSL. The canonical path has three production-like, exact Spending templates: FC01, FC03, and FC05.

Within that bounded claim, much of the implementation is good. It has strong source locations, case-insensitive names, nominal types, definite-assignment checks, bounded iteration, recursion rejection, deterministic retained evaluation, real source maps, and extensive tests. It is not yet a general AdaBasic-to-CPS/UPLC compiler, a complete Cardano ABI, or an audit-preview release.

The most urgent defect is outside the AdaBasic frontend: the shared retained residual compiler does not validate `ScriptInfo`. An AdaBasic validator can therefore accept a context whose script-purpose tag or shape is invalid. The live programme status already records this as S-02 and approves a fix.

## Verification performed

All commands completed successfully unless noted:

- `timeout 1200 make test-adabasic`
  - Passed.
  - 446 OUnit tests ran.
  - Ten top-level legacy examples compiled.
  - The three canonical identity examples are also direct Dune test dependencies.
- `timeout 600 make test-backend test-family-native-identity`
  - Passed.
  - Backend: 106 tests.
  - Native identity: 4 tests.
- `dune exec -- adabasic version`
  - Reported `adabasic 0.0.0 (language_id=adabasic)`.
- Manual checker/evaluator probes:
  - A second assignment to the same `DIM` variable was accepted by `check`/`explain`.
  - Runtime evaluation rejects that assignment.
  - A non-exhaustive enum `SELECT` with a trailing `ACCEPT` was accepted.
  - Duplicate `CASE Claim` arms were accepted.
- Legacy atomicity probe:
  - `dune exec -- adabasic compile examples/adabasic/map_sum.abas -o /tmp/adabasic-audit-map-5f40788.uplc --source-map`
  - Exited 1 with `backend returned no source_map_v3`.
  - It nevertheless left the 1,559-byte UPLC output behind.
  - The temporary output was removed.
- The audited AdaBasic paths had no tracked changes. Existing unrelated untracked files were preserved.

## Coverage summary

| Area | Assessment |
|---|---|
| BASIC lexical identity and formatting | Strong |
| Static typing and definite assignment | Strong subset; repeated assignment and enum-selection gaps |
| Type system and data ABI | Partial |
| Structured control and functions | Partial |
| Cardano context and script purposes | Template-specific |
| Lowering to shared backend | Strong for three exact templates; no general lowering |
| Diagnostics, explain, and source maps | Strong locations/maps; partial stable diagnostics and schema output |
| Artifact publication | Good rollback within the canonical installer; no same-destination lock or complete receipt |
| Tests and determinism | Strong, but missing `ScriptInfo` negatives and mixed-generation concurrency |
| Examples and documentation | Useful but split across two dialects; some claims and metrics are stale |
| LINQ-style work | Intentionally deferred; not a defect |

## What is implemented well

AdaBasic carries real BASIC identity rather than only using BASIC-like filenames. It has line-oriented declarations and statements, `DIM`, `CONST`, `IF`, `SELECT CASE`, `FOR EACH`, comments, case-insensitive identifiers, and a formatter.

The Ada influence is also meaningful:

- Nominal enum and record types.
- No implicit coercions.
- Definite-assignment checks.
- Bounded collection sizes and iteration.
- Recursion rejection.
- Structured control flow.
- Terminal validator-flow checking.

Ada packages and tasks are not required by the language plan. Their absence is not a defect. Semantic modules and imports are planned, however, and remain absent.

The canonical examples are genuine retained programs rather than empty placeholders:

- FC01 checks signer and validity conditions.
- FC03 implements an exact multisignature DNF.
- FC05 implements a bounded output walk for Claim and Cancel.
- Tests cover success and failure evaluation, malformed outer context and `TxInfo`, source-map evidence, artifact rollback, repeatability, and cost measurement.

The canonical PluC measurement path is bounded and caps captured output. The canonical artifact installer also has useful preflight checks, staging, backups, rollback, and symlink rejection.

## Ranked findings

### 1. Critical: invalid `ScriptInfo` is accepted

The shared decoder validates the outer `ScriptContext` constructor and `TxInfo`, but it leaves field 2, `ScriptInfo`, raw and unchecked. The decoded context does not retain or validate that field.

This affects AdaBasic because all three canonical residual validators use this shared path. The present malformed-context tests mutate the outer context, `TxInfo`, signers, validity range, and related lists, but do not mutate the script-purpose constructor.

The live completion status records a reproduced fail-open result: an invalid `ScriptInfo` tag 0 evaluates to `Success(unit)`. This is the current release blocker.

Required fix:

- Validate the expected `ScriptInfo` constructor and arity in shared substrate code.
- Add exact negative tests for wrong tag, wrong arity, and non-constructor values.
- Run those negatives against retained FC01, FC03, and FC05 artifacts.
- Re-run flat-size, double-CBOR, structural, and cost gates.

This belongs to the controller-owned backend/substrate, not the AdaBasic frontend lane.

### 2. High: the checker accepts programs that the evaluator rejects

`Basic_check` accepts a second assignment to an already assigned `DIM` variable. `Basic_eval` then reports a runtime error for the same operation.

That violates a basic accepted-program invariant: a successfully checked program should not fail because the checker omitted a static rule already enforced by the evaluator. It also conflicts with the dossier’s intended single-assignment/SSA treatment.

The exact FC01/03/05 lowerers fence off this case today, so it does not directly alter those retained artifacts. It is still a frontend semantic defect.

Recommended short-term rule:

- Reject a second assignment statically.
- Add paired checker and evaluator tests before the fix.
- Implement true SSA conversion later if mutable BASIC assignment is meant to remain in the source language.

Changing accepted source behavior is potentially breaking and should follow the project’s approval rule.

### 3. High: canonical publication can mix concurrent generations

The canonical installer stages files and rolls back failures, but it has no exclusive lock for a destination bundle. Final installation is a sequence of renames.

Two producers targeting the same output base can interleave those renames. The final UPLC, source map, policy identity, explanation, and cost files can therefore come from different generations even though each individual write is atomic.

Current parallel tests use distinct worker output paths. They do not test same-destination contention.

Required work:

- Lock one complete destination bundle.
- Publish a versioned manifest or receipt containing hashes of every artifact.
- Test concurrent producers with deliberately distinguishable generations.
- Assert that the final bundle is complete and internally consistent.

### 4. High completeness gap: only three exact Spending templates lower

The public canonical compiler dispatches to three special lowerers. Each recognizes an exact contract structure and body:

- FC01 authorization.
- FC03 multisignature threshold.
- FC05 vesting Claim/Cancel.

The parser and checker recognize all six Plutus V3 purposes, but the public lowerers do not provide a general `BasicCore → shared semantics → CPS → UPLC` path. They specialize only Spending examples.

This is consistent with the live “bounded canonical route” claim. It is not consistent with the complete language dossier. New well-typed AdaBasic contracts cannot generally compile.

### 5. Medium: enum `SELECT` has no exhaustiveness or duplicate-case analysis

The checker explicitly defers exhaustive analysis. It accepts:

- A missing enum case.
- Duplicate cases.
- Fall-through when there is no `CASE ELSE`.

Terminal-flow analysis still rejects a validator with no eventual terminal action, so this is not automatically an unrestricted accept. It can nevertheless hide a missing variant when a later statement, including `ACCEPT`, becomes the unintended default behavior.

The dossier requires checked enums to be exhaustive and says `CASE ELSE` must not conceal a missing typed variant.

Required rules:

- Reject duplicate enum cases.
- Require every enum constructor exactly once, or define and document a deliberate `CASE ELSE` rule.
- Emit the planned stable diagnostic at the selection site.
- Preserve the present terminal-flow check as a separate rule.

### 6. Medium: legacy `--source-map` failure is not atomic

The legacy compiler writes the UPLC file before it discovers that the backend returned no `source_map_v3`. It exits with failure but leaves a new output file behind.

This was reproduced with `map_sum.abas`. A failed command should not publish a partial requested artifact set.

The fix is small:

- Preflight all requested artifacts before writing any final path.
- Or use the canonical staging/rollback installer for legacy output.
- Add sentinel tests that verify both pre-existing outputs and absent outputs remain unchanged after failure.

### 7. Medium: planned diagnostic and ABI features are missing

`REQUIRE` currently carries only a condition. It cannot express the dossier’s stable error code and message. Runtime failure therefore uses a generic message.

Other substantial planned features remain absent:

- `DATA`, `CHOICE`, options, sets, and much of the Cardano type vocabulary.
- Datum, redeemer, and context declarations.
- Semantic module/import locks.
- Schema and complete artifact manifests.
- Stable blueprint output for the canonical route.
- LSP, general `test`, and general `run` tooling.

These are completeness gaps, not all immediate bugs.

### 8. Medium: version and provenance are not release-grade

The public language version remains `0.0.0`. Internal specializations use ad hoc identifiers such as `a4h-fc01-live`.

Policy identities and explanation source digests use OCaml `Digest`, which is MD5. These values may be acceptable as test labels, but they should not serve as collision-resistant provenance or artifact trust anchors.

A release path should use:

- A documented semantic language version.
- SHA-256 or stronger content hashes.
- A complete signed or hash-linked artifact receipt.
- Schema and compiler-version locks.

### 9. Medium: arbitrary-precision source integers narrow to machine integers

The source parser and core use Zarith integers, matching the dossier’s arbitrary-precision intent. The CPS representation uses `int`, and public CLI configuration converts values through platform integers.

This creates a semantic boundary that the source type system does not express. The CLI rejects sufficiently large otherwise valid values.

Either carry arbitrary-precision integers through CPS and lowering, or make bounded integer ranges part of the language contract with located diagnostics.

### 10. Low: example gates and documentation have drifted

The Makefile compiles only `examples/adabasic/*.abas`. It excludes `examples/adabasic/identity/*.abas`. Dune tests happen to depend on the identity files, so the canonical examples are still exercised, but the example gate does not mean what its glob suggests.

The examples README:

- Lists only part of the tracked example set.
- Says `parse` pretty-prints when it currently prints a summary.
- Describes every `.abas` under the tree as covered by a gate that only scans the top directory.

The readiness document also has stale counts and measurements. Current retained results differ for FC01 and FC05 Claim, while FC03 and FC05 Cancel still match the recorded values.

This is evidence drift, not a compiler failure. Metrics should be generated from retained receipts rather than copied manually.

## Intentional exclusions and non-findings

The following should not be reported as regressions:

- Ada-style tasking is not part of the intended language.
- LINQ-style work is explicitly deferred.
- Switching the default command from the legacy route to canonical parsing is approval-gated.
- Mandatory `END IF` is also an explicit design decision, not an assumed missing fix.
- The legacy host-folded teaching examples are deliberately separate from the retained canonical examples, although the two-world model needs clearer versioning.

## Remediation plan

1. Fix S-02 in shared substrate first.
   - Add wrong-tag, wrong-arity, and non-constructor `ScriptInfo` tests.
   - Apply the expected-purpose guard to all retained validators.
   - Re-run size, structure, cost, backend, and family identity gates.
   - Estimated effort: 3–7 days, with output-size risk.

2. Repair frontend semantic soundness in the isolated AdaBasic lane.
   - Add red tests for repeated assignment, duplicate cases, and missing enum variants.
   - Reject repeated assignment until SSA conversion exists.
   - Implement enum coverage analysis and stable diagnostics.
   - Estimated effort: 2–4 days.

3. Make artifact publication transactional across processes.
   - Add an exclusive destination lock.
   - Add a complete SHA-256 manifest or receipt.
   - Reuse staged publication for legacy compilation.
   - Test same-destination concurrency and late failure rollback.
   - Estimated effort: 3–6 days.

4. Converge the two public routes without changing the default yet.
   - Add explicit, complete `program` and `contract` command families.
   - Document their grammar and artifact contracts.
   - Assign real version numbers.
   - Preserve the current default until the approved migration point.
   - Estimated effort: 1–2 weeks.

5. Implement a general BasicCore lowering path.
   - Start with scalars, functions, `IF`, `SELECT`, and `REQUIRE`.
   - Add bounded lists and records.
   - Add Cardano data decoding and all six script-purpose ABIs.
   - Keep exact templates only as optional optimized specializations.
   - Estimated effort: 4–8 weeks.

6. Complete ABI and tooling.
   - Add data/choice/option/set types, datum/redeemer/context declarations, schema locks, blueprints, complete receipts, and stable diagnostics.
   - Add parser/checker/lowering differential and fuzz tests.
   - Estimated effort: another 4–8 weeks, overlapping general lowering.

7. Refresh evidence.
   - Use a recursive or explicit example manifest.
   - Generate counts, hashes, sizes, and costs from current retained artifacts.
   - Run a cleared-context external review and the planned human diagnostics study.

## Release acceptance gates

AdaBasic should not be called complete until all of these hold:

- Every canonical validator rejects malformed `ScriptInfo` purpose values.
- Checker, evaluator, and lowered behavior agree for assignment and `SELECT`.
- Concurrent publication to one destination can never mix generations.
- A non-flagship, well-typed AdaBasic program compiles through the general public path.
- All six Plutus V3 purposes have positive and negative ABI tests.
- Schema, language version, compiler version, source map, hashes, and costs are in one complete receipt.
- The full recursive example corpus is part of the normal gate.
- `make test-adabasic`, `make test-backend`, and `make test-family-native-identity` pass from a clean checkout.
- Real PluC measurements and an independent cleared-context review pass.

In short: AdaBasic has a solid bounded core and good test discipline, but the shared `ScriptInfo` fail-open must be fixed before any security claim. After that, the main task is to turn three exact retained templates into one coherent, versioned, general compiler.
