# CardaLog whole-code audit — 2026-08-13

## Verdict

CardaLog is a strong finite-relational research implementation with several product-quality specialized validators. It is not yet one coherent, general CardaLog compiler.

The internal rich pipeline has real strengths: located syntax, nominal types, mode scheduling, stratification, exact bounds, aggregate evaluation, proof provenance, negative witnesses, deterministic planning, and genuine residual ScriptContext evaluation. However, the public command currently exposes three disconnected products:

1. A small legacy fact/threshold language.
2. A fixed bounded-authorization schema.
3. Exact-source flagship programs.

The rich `Syntax -> Checked -> Planner -> Reference` language is not generally lowered to UPLC. Several promised semantics remain explicitly deferred. The default compiler also has one confirmed arithmetic correctness defect and weak malformed-input handling.

I would not declare CardaLog release-ready or mark the four-language goal complete. Narrow deployment of the exact audited native/flagship routes remains plausible only after the shared ScriptInfo decoder defect is closed and the artifact identity gates pass.

## Scope and verification

I reviewed every tracked file under:

- `src/cardalog/`
- `test/cardalog/`
- `examples/cardalog/`

I deep-read the public interfaces, CLI routing, syntax/checking/planning/reference execution, RelCore lowering, live Cardano routes, source maps, examples, Make targets, and current status documents. I also checked test bodies by suite and feature coverage.

Current HEAD:

```text
5f40788edb7e6ed84c21f1c2f4b8d67dd7d4ad18
```

Primary verification:

```text
timeout 1200 nix develop -c make test-cardalog
```

Result: PASS.

- 20 executable test suites
- 469 reported test cases
- All eight checked-in examples compiled
- Live FC03 artifact remained within the recorded size/cost gates:
  - pretty UPLC: 54,448 bytes
  - compact UPLC: 34,628 bytes
  - source map: 19,409 bytes
  - flat bytes: 609
  - double-CBOR bytes: 615
  - CPU: 27,172,012
  - memory: 115,202

Other checks:

```text
nix develop -c dune exec -- cardalog --help
nix develop -c dune exec -- cardalog version
```

Both completed. The reported version is still:

```text
cardalog 0.0.0 (language_id=cardalog)
```

## Coverage assessment

| Area | Assessment | Evidence |
|---|---|---|
| Rich syntax | Strong library implementation, but not the default product syntax | `syntax.ml`, `syntax.mli`; facade separation in `cardalog.mli:35-37` |
| Static types | Nominal integer, string, and named types are checked; compound runtime support is deferred | `checked.mli:130-139`, reference limitations |
| Modes | Real `IN`/`OUT` scheduling and validation | `planner.ml:798-939` |
| Determinism | Four determinism classes exist; full duplicate-proof/rule-solution enforcement is deferred | `syntax.mli:23-103`, `planner.ml:930-938` |
| Finite bounds | Strong exact-bound and catalog planning | `planner.ml:798-939` |
| Stratified negation | Real ground, lower-stratum negative reasoning in the reference runtime | `reference_runtime.ml:584-654` |
| Set semantics | Extensional set deduplication works and preserves discarded proof information | `fact_catalog.ml:259-326`, `reference_runtime.ml:813-877` |
| Bag semantics | Extensional bags work; rule-head bag multiplicity remains unsupported | `reference_executor.ml:370-465` |
| Aggregates | Count and sum are implemented; mixed negation/aggregate execution and broader aggregate claims remain incomplete | `reference_executor.ml:370-465` |
| Recursion | Planner analysis exists, but general positive recursive execution/lowering is deferred | `planner.mli:22-25`; fixed helper in `relcore.ml:2236-2258` |
| Planner/reference | Substantial and deterministic | `planner.ml`, `reference_runtime.ml`, `reference_executor.ml` |
| Generic UPLC lowering | Missing | Public compilation recognizes legacy, bounded-auth, or exact canonical sources |
| Cardano ABI | Real Spending-context residual paths exist; ScriptInfo validation is incomplete | `residual_sc_fragment.ml:948-1104` |
| Diagnostics | Rich pipeline is located and useful; legacy CLI has uncaught malformed-input paths | Reproductions below |
| Source maps | Strong for native/flagship paths | `cardalog_tooling.ml:1037-1066` |
| Cost/artifacts | Selector-specific and incomplete; native costs remain `Uncosted` | `cardalog_tooling.ml:1121-1132` |
| Query tooling | Planned but no general public query command or LSP | Dossier 09; `cardalog_main.ml:35-49` |
| Examples | Eight compile successfully, but all use the default legacy route and are compile-only | `Makefile:197-202`, examples README |
| Release status | Advanced prototype, not full completion | Current live ledger and findings below |

## Strengths

- The rich parser keeps integer literals as arbitrary-precision values rather than machine integers.
- Planner scheduling is deterministic and reports exact finite bounds.
- SCC and stratum analysis is substantive, not a label-only implementation.
- Reference execution records positive proofs, negative absence evidence, and discarded derivations.
- Set semantics correctly deduplicate extensional rows while retaining provenance.
- Native bounded authorization and flagship routes use genuine shared ScriptContext decoding and on-chain decisions.
- Artifact generation retains source, plan, UPLC, and map provenance.
- The test suite includes malformed syntax, arity/type failures, scheduling, strata, aggregates, provenance, mutation checks, live validators, maps, and repeated parallel determinism checks.
- The current status process correctly rejected the recent false-green L-C3 candidate instead of promoting its additional test count.

## Ranked findings

### 1. High — live Cardano routes do not validate ScriptInfo

The shared decoder validates the outer ScriptContext constructor and its three fields. It extracts TxInfo and redeemer, but does not decode or validate the third ScriptInfo field.

Evidence:

- `src/backend/residual_sc_fragment.ml:948-1104`
- In particular, `:1063-1073` retains the second field and proceeds without interpreting the ScriptInfo value.

This affects CardaLog bounded-auth and all current live flagship routes because they use this decoder. A context with an unexpected ScriptInfo constructor, arity, or purpose can reach Spending-specific logic.

The test suite mutates other context fields and preserves ScriptInfo, but I found no CardaLog red tests for:

- Wrong ScriptInfo constructor tag
- Wrong ScriptInfo arity
- Non-constructor ScriptInfo
- Non-Spending purpose supplied to a Spending validator

Classification: confirmed shared compiler/ABI defect. This is already accurately tracked as active S-02.

Required gate:

- Add strict ScriptInfo tag/arity/purpose validation in the shared backend.
- Add failure-classifier tests for every malformed case.
- Re-run backend tests, CardaLog tests, all language-family tests, examples, and size gates.

Ownership: controller/shared substrate, not the CardaLog frontend lane.

### 2. High — legacy host-fold can emit a mathematically wrong validator

The legacy parser converts integers with OCaml `int_of_string` and host-fold sums them using machine `int` addition:

- `src/cardalog/surface.ml:169-177`
- `src/cardalog/surface.ml:760-777`

This can overflow silently. I reproduced it with two valid maximum OCaml integers and a threshold of one.

Host-fold source emitted:

```uplc
(lam ctx (error))
```

and reported:

```text
stamp=[HOST-FOLD] ok
```

The same facts through residual compilation produced an on-chain integer comparison with both success and failure branches. UPLC integer arithmetic is unbounded, so the mathematical sum is above the threshold. The host-fold result is therefore wrong.

This route can also be selected by raw source substring scanning:

- `src/cardalog/surface.ml:1085-1169`

For example, adding this comment changes compilation mode:

```text
% mode: host-fold
```

The parser otherwise discards comments at `surface.ml:503-523`. A comment should not silently change validator semantics.

Classification: confirmed legacy compiler correctness defect.

Required red tests:

- Maximum positive integers whose sum exceeds the machine range
- Maximum negative values
- Mixed-sign boundary cases
- Comment-invariance tests
- Explicit mode-selection tests

Recommended resolution:

- Stop using OCaml `int` for language integer semantics.
- Use `Z.t` throughout legacy folding, or remove host-fold from the public path.
- Replace substring-based source scanning with an explicit CLI selector or parsed directive.
- Treat any default-route change as the already-recorded D-C breaking decision and obtain user approval first.

### 3. High — the public compiler does not compile the general rich language

The facade documents that the rich `Syntax` model is deliberately disconnected from `Surface` and RelCore compilation:

- `src/cardalog/cardalog.mli:35-37`

Public routing currently selects:

- Default legacy compiler
- Native bounded-auth compiler
- Flagship exact-source planner/compiler

The flagship path requires the source bytes to match a canonical source after parsing and checking:

- `src/cardalog/cardalog_tooling.ml:1146-1200`
- `src/cardalog/cardalog_tooling.ml:1244-1256`

The canonical programs contain fixed identities, thresholds, and deadlines:

- `fc01_live_plan.ml:49-67`
- `fc03_live_plan.ml:59-77`
- `fc05_claim_plan.ml:64-81`
- `fc05_cancel_plan.ml:45-56`
- `fc05_dispatch_plan.ml:59-76`

Therefore a semantically equivalent CardaLog program with harmless source changes cannot use the flagship lowering path. The default legacy path is explicitly a small threshold language, not full Datalog:

- `src/cardalog/surface.ml:1-45`

Classification: planned architecture/product gap, not a hidden miscompile.

This is the main reason the implementation cannot yet be called a true-to-form complete CardaLog compiler.

### 4. High — core relational features remain reference-only or explicitly deferred

The planner is substantially ahead of the executable product.

Explicitly deferred or unsupported items include:

- Positive recursive query execution
- General recursive lowering
- Source query execution
- Compound values
- Mixed aggregate and negation execution
- Bag-valued rule heads
- Complete rule-solution multiplicity and duplicate-proof determinism

Evidence:

- `src/cardalog/planner.mli:22-25`
- `src/cardalog/planner.ml:930-938`
- `src/cardalog/reference_executor.ml:370-465`
- `src/cardalog/reference_executor.ml:697-709`

The bounded-closure code in RelCore is a fixed host fixture and compiles a precomputed decision:

- `src/cardalog/relcore.ml:2236-2258`

It is useful evidence for bounded reasoning, but it is not general recursive CardaLog execution.

Classification: missing planned CLOG-1/CLOG-3/CLOG-5/CLOG-6/CLOG-7 product work. These limitations are mostly represented honestly in the code.

### 5. Medium — legacy CLI exposes uncaught exceptions for malformed input and I/O

Missing file reproduction:

```text
nix develop -c dune exec -- cardalog compile /tmp/does-not-exist-cabol-cardalog.clog
```

Result:

```text
Fatal error: exception Sys_error(...)
```

Exit status: 2.

Oversized integer reproduction:

```text
Fatal error: exception Failure("int_of_string")
```

Exit status: 2.

Cause:

- `src/cardalog/cardalog_main.ml:54-62` uses a throwing file read.
- Legacy compile catches only `Invalid_argument` at `cardalog_main.ml:122-182`.
- `surface.ml:169-177` does not translate `int_of_string` failure into a located diagnostic.

The native and flagship helpers have better error conversion, so public behavior varies by route.

Classification: confirmed API robustness defects.

Required behavior:

- Stable nonzero CLI status, preferably the documented user-error status
- No `Fatal error: exception`
- Filename, line, column, offending token, and actionable message where available
- No partial artifact writes

### 6. Medium — Cardano coverage is Spending-only

All current CardaLog CPS entry routes declare Spending purpose. I found no CardaLog implementation or tests for:

- Minting
- Certifying
- Rewarding
- Voting
- Proposing

This does not invalidate the implemented Spending validators. It does mean the dossier’s all-purpose release/testing criterion is not met and purpose-mismatch behavior is under-tested.

Classification: planned release-coverage gap.

### 7. Medium — tooling and artifacts are selector-specific and incomplete

The common language tooling dossier calls for a uniform set of commands such as parse, check, format, IR, compile, run, test, explain, blueprint, manifest, cost, and version.

CardaLog currently has pieces of these under different selectors, but not a uniform general-language workflow:

- No general rich-language compilation or run command
- No public query command
- No LSP
- No general blueprint/schema output
- Native cost is always `Uncosted` at `cardalog_tooling.ml:1121-1132`
- Version remains `0.0.0`
- Default legacy compilation does not provide the same source-map/product behavior as native routes

Path-bearing source-map and manifest fields also prevent byte-identical relocation unless a reproducible-path mode is introduced.

Classification: release/tooling debt and planned work.

### 8. Medium — examples validate only the small legacy front door

`make examples-cardalog` invokes:

```text
cardalog compile "$f"
```

without a native or flagship selector:

- `Makefile:197-202`

Thus all eight examples exercise the legacy surface. They do not demonstrate:

- Rich syntax/check/planner compilation
- Native bounded authorization
- Flagship live lowering
- Accept and reject evaluation
- Source-map validation
- Cost output
- Purpose mismatch handling

They are useful smoke examples, but they do not substantiate the full product promise.

### 9. Low — public documentation and interface comments are stale or contradictory

Examples:

- `cardalog.mli:1-5` still describes a package skeleton with no product semantics.
- `src/cardalog/dune:1-3` calls the package a prototype vertical smoke.
- `examples/cardalog/README.md:87-91` says `FORBID` wins if both selectors occur.
- The implementation rejects conflicting selectors at `surface.ml:608-628`.
- The README still points readers to older audit freeze/preview documents.
- Older audit files contain unchecked external-review and cost items and must not override the current live status ledger.

Classification: documentation debt. The selector contradiction should be fixed promptly because it affects user expectations.

## Recommended remediation sequence

1. Close shared S-02 first.

   Validate ScriptInfo structure and purpose in the backend. Add malformed ScriptInfo and purpose-mismatch red tests. Preserve all size and outcome gates.

2. Harden the legacy public boundary in the CardaLog lane.

   Add stable file and numeric diagnostics. Replace machine-integer folding. Remove comment-controlled semantic routing. Preserve compatibility until the D-C default-switch decision is approved.

3. Establish one explicit front door.

   Add `--legacy` before changing the default. Route normal CardaLog through:

   ```text
   Syntax -> Checked -> Planner -> Reference/specializer -> RelCore/CPS -> UPLC
   ```

   Semantic shape should select supported specialization. Exact source bytes should not.

4. Complete relational semantics in dependency order.

   - Rule-result multiplicity and determinism checks
   - General set/bag rule behavior and explicit distinct
   - Aggregate/ground-negation combinations
   - Bounded recursive syntax, termination evidence, and execution
   - Query CLI and proof explanation
   - On-chain witness rechecking for specialized paths

5. Complete artifacts and tooling.

   Add uniform parse/check/format/IR/run/test/explain/manifest/blueprint/cost flows, atomic outputs, reproducible path handling, and a release version.

6. Upgrade examples and release tests.

   Add checked-in native and flagship examples with both outcomes. Add malformed-input, property, metamorphic, and bounded-resource tests. Complete independent external review before claiming CLOG-7.

## Effort and risk

| Work item | Effort | Risk |
|---|---:|---:|
| Shared ScriptInfo validation | Medium | High, because all live languages can be affected |
| CLI exception translation | Small | Low |
| Arbitrary-precision legacy fold | Small–Medium | Medium |
| Explicit selector/default migration | Small–Medium | Medium compatibility risk |
| Generic checked-program specialization | Extra large | High |
| Remaining relational semantics | Large–Extra large | High |
| Uniform tooling/artifacts | Large | Medium |
| Documentation reconciliation | Small | Low |

Per repository law:

- Shared decoder work belongs to the controller substrate.
- Changes under `src/cardalog`, `test/cardalog`, and `examples/cardalog` must be dispatched to the isolated CardaLog worktree and reviewed before merge.
- The default-language switch requires explicit approval.
- Documentation/status updates can be coordinated from the controller after verified implementation.

No CardaLog files were edited, committed, or pushed during this audit. The preceding PasCard audit was preserved verbatim at:

`lode/critical-review/four-language-whole-code-audit-2026-08-13/pascard-sol-xhigh-review.md`
