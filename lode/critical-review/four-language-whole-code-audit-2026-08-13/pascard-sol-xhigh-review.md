# PasCard whole-language audit

Audit target: `5f40788edb7e6ed84c21f1c2f4b8d67dd7d4ad18` on `audit/2026-06-17-findings`.

This was a read-only, cleared-context review of the tracked PasCard implementation, tests, examples, CLI, current completion ledgers, and language dossier. I made no repository changes.

## Executive verdict

PasCard is a credible research compiler with three strong, narrow Spending validator routes and a broad teaching/compatibility surface. It is not yet the complete Pascal-family Cardano language described in the dossier or the current full-completion definition.

The bounded v2 FC01, FC03, and FC05 paths have valuable properties: located parsing, typed PasCore, arbitrary-precision source integers until checked lowering, real source maps, runtime positive/negative evidence, bounded collection traversal, and deterministic compilation tests. The v1 recovery-vault route is also substantive.

However:

- A release-critical shared ABI defect accepts the wrong `ScriptInfo` purpose tag.
- The default language is still a minimal, mostly untyped compatibility IR with extensive host folding.
- Pascal assignment, declared types, definite assignment, modules, bounded surface loops, and five purposes are not implemented as specified.
- General v1 source maps lack source identity, and an unsupported map request leaves a UPLC file after returning failure.
- Versioned artifact metadata is wrong for v2.
- The public cost and blueprint operations can wait forever on `pluc`.
- The repository’s own `make check-pascard` target fails.

My candid classification is:

- **Research preview for explicitly documented bounded routes:** good.
- **“True to form” as a complete PasCard language:** no.
- **Production on-chain release:** no-go until the shared `ScriptInfo` defect is fixed and the artifact/version guarantees are corrected.

The current live ledger agrees that final closure is open and that historical bounded completion must not be read as whole-language completion (`lode/FULL-COMPLETION-STATUS.md:3-8,39,174-181`).

## Verification performed

- `timeout 1200 nix develop -c make test-pascard`
  - PASS.
  - 458 tests: `362 + 15 + 4 + 17 + 16 + 17 + 22 + 5`.
- `timeout 600 nix develop -c make examples-pascard`
  - PASS.
  - 38 files compiled; one fixture-bound example was skipped by policy.
- `timeout 600 nix develop -c make check-pascard`
  - FAIL.
  - The target stops on `test/pascard/fixtures/c01_live_case.pascard`.
  - Direct enumeration gave 13 passing and 3 failing fixtures.
- Public CLI probes reproduced:
  - wrong v2 artifact version;
  - v1 source maps with no source files;
  - UPLC partial write on failed `--source-map`;
  - case-sensitive v1 identifiers;
  - acceptance of `boolean := integer`;
  - acceptance of assignment to `ctx`.

## Findings

### 1. Critical — Shared Spending decoder does not validate `ScriptInfo`

Classification: verified defect; release blocker.

`with_decoded_context` validates the outer `ScriptContext` constructor and exact arity, and it validates `TxInfo`. It deliberately extracts only fields 0 and 1:

```ocaml
~fields:[ (P.ScriptContext.txinfo_idx, txinfo_k, txinfo);
          (P.ScriptContext.redeemer_idx, redeemer_k, redeemer) ]
```

The adjacent comment says the second field—`ScriptInfo`—“is never decoded” (`src/backend/residual_sc_fragment.ml:1063-1073`). The second shared decoder path has the same omission (`src/backend/residual_sc_fragment.ml:1330-1339`).

PasCard v2 FC03 and FC01 use this decoder directly (`src/pascard/canonical_v2.ml:680-694,705-734`).

The live authority records a reproduced baseline of `Success(unit)` for invalid `ScriptInfo` tag 0, where canonical Spending requires tag 1 with arity 2. Two fixes were rejected because they breached fixed size and structure gates (`lode/FULL-COMPLETION-STATUS.md:39,119`).

Impact: a validator can accept a malformed or wrong-purpose context if its inspected `TxInfo` and redeemer fields satisfy the business predicates. Even if the ledger normally constructs valid contexts, this violates the compiler’s fail-closed ABI contract and invalidates malformed-input soundness evidence.

Required fix: one shared, size-conscious canonical Spending `ScriptInfo` validator must run before business logic on every relevant residual path. Tests must cover wrong tag, arities 0/1/3, non-constructor data, and the canonical positive for v1 FC01/FC03/FC05 and v2 FC01/FC03/FC05.

### 2. High — The shipped compiler is two narrow languages, not the dossier language

Classification: verified missing feature and architectural debt.

The default AST describes itself as a “Minimal PasCard host IR” and explicitly says it is not a full language (`src/pascard/ast.mli:1-13`). Its expression language contains literals, variables, comparisons, addition, calls, and special patterns only (`src/pascard/ast.mli:15-47`). Records are identity metadata, not general values (`src/pascard/ast.mli:103-117`). Redeemer and spending fields are also documented as metadata (`src/pascard/ast.mli:129-144`).

The additive v2 language is a separate, exact grammar for bounded sets, a fixed action form, and four predicate forms (`src/pascard/surface_ast.mli:154-233`). Its public flagship classifier recognizes only exact FC01 and FC03 statement sequences (`src/pascard/canonical_v2.ml:157-163`); FC05 is admitted as one special `case` shape. Compilation rejects every non-Spending purpose (`src/pascard/canonical_v2.ml:652-657`).

Missing or non-general features relative to the dossier include:

- units, interfaces, implementations, imports, and locked module dependencies;
- general records and record field access;
- full nominal primitives and conversions;
- typed function parameters and results;
- multiplication, division, Boolean operators, and normal expression breadth;
- real mutable locals lowered to SSA;
- general procedures and return semantics;
- bounded `for`/collection loops from source;
- complete real validators for Minting, Certifying, Rewarding, Voting, and Proposing;
- schema-lock and manifest artifacts.

The intended pipeline includes module checking, ABI collection, nominal typing, exhaustion, definite assignment, bound analysis, PasCore, SSA, and all artifacts (`lode/language-family/dossier/07-PASCARD-LANGUAGE-PLAN.md:745-761`). The current full definition of done likewise requires the complete grammar, nominal types, shared-context C01/C06, on-chain bounded loops, six-purpose examples, maps, blueprint/manifest, and CLI/cost tooling (`lode/language-family/GOAL-FOUR-LANGUAGES-COMPLETE.md:177-189`).

This is not a hidden defect: the source and current live ledger acknowledge the split. It is nevertheless the main reason PasCard is not a complete language.

### 3. High — Default Wirth typing and assignment semantics are unsound

Classification: verified semantic defect relative to the declared language.

The Wirth parser turns every variable declaration into an initialized binding: integer gets 0 and Boolean gets false (`src/pascard/parser.mly:648-664`). Assignment becomes another lexical `Bind`/`Let`, not mutable assignment (`src/pascard/parser.mly:928-935`). Tests explicitly expect:

```text
Let (x, Int 0, Let (x, Int 1, Accept))
```

(`test/pascard/test_pascard.ml:4970-4995`).

The “definite assignment” pass therefore checks name availability in a string set, not whether a declared variable was assigned before use. Its branch intersection is structurally reasonable, but declared Wirth variables are already assigned by construction (`src/pascard/assign.ml:32-61`).

Public probes found:

- `var x: boolean; x := 1; accept` compiles successfully.
- `ctx := 1; accept` compiles successfully.
- Changing a use of `seed` to `SEED` fails as an unbound variable.

Thus the default route does not enforce declared types, immutable parameters, or Pascal assignment semantics. The dossier requires a static nominal type system, definite assignment, immutable parameters, mutable locals, and SSA lowering (`lode/language-family/dossier/07-PASCARD-LANGUAGE-PLAN.md:196-208`).

A better typed resolver exists and correctly rejects immutable assignment (`src/pascard/surface_resolve.ml:371-400`), but it serves only the narrow located typed seam; it is not the semantic foundation of the broad default Wirth surface.

### 4. High — General v1 source maps are not source maps, and map failure leaves output behind

Classification: verified artifact defects.

The v1 file route reads a file and then calls `compile_source` without passing the filename or output path (`src/pascard/smoke.ml:824-843`). Ordinary v1 lowering uses synthetic filenames such as `pascard:<program>` (`src/pascard/lower.ml:28-29`). Backend input has `source_files = []` and no source locations (`src/pascard/smoke.ml:61-72`).

Public compilation of `always_accept.pascard --source-map` and `c02_msig_threshold.pascard --source-map` produced nonempty maps whose contents included:

```json
"file": "unknown.uplc",
"sources": []
```

The existing CLI test checks only file existence and nonempty text (`test/pascard/test_pascard.ml:2840-2868`). It therefore passes maps that cannot identify the source file. Some v1 canonical residuals correctly report maps as unavailable (`test/pascard/test_flagship_envelope.ml:38-81`), and recovery-vault/v2 routes have real maps; the defect is not universal.

There is also a transactional write bug. The CLI writes UPLC before checking whether the requested map exists (`src/pascard/pascard_main.ml:135-162`). Probe:

```text
pascard compile examples/pascard/vault_s3_cancel.pascard \
  -o /tmp/.../vault_s3_cancel.uplc --source-map
```

Result:

```text
exit=1 uplc=yes map=no
pascard compile: --source-map requested but backend returned no source_map_v3
```

A failed command must not leave a newly generated artifact. CardaLog’s corresponding issue is already treated as a product defect in the live ledger (`lode/FULL-COMPLETION-STATUS.md:34`).

### 5. High — The public cost and blueprint paths use unbounded child processes

Classification: verified reliability and availability defect.

`pluc_costs` calls `Sys.command` without a timeout, output cap, process-group supervision, or bounded read (`src/pascard/smoke.ml:3282-3374`). `pluc_flat_encode` has the same problem (`src/pascard/smoke.ml:3429-3460`).

This is especially inconsistent because PasCard already contains a bounded `Flagship_process` abstraction, and its focused tests cover timeout, TERM/KILL, and output behavior. The CLI-facing helpers do not use it.

Consequences:

- `pascard compile --cost-report` can hang forever.
- `pascard compile --blueprint` can hang forever.
- A noisy or faulty tool can consume unbounded temporary output.
- Behavior depends on whichever `pluc` appears first on `PATH`.

When flat encoding fails, blueprint generation returns a JSON stub with empty code, and the compile command still exits successfully if the compiler artifact exists (`src/pascard/smoke.ml:3465-3491`; `src/pascard/pascard_main.ml:112-124,163-169`). This behavior is documented, but it does not satisfy a release-grade blueprint guarantee.

### 6. Medium — v2 artifacts are reported as language version `0.1.0-rc1`

Classification: verified provenance defect.

The v1 facade constant is fixed at `0.1.0-rc1` (`src/pascard/smoke.ml:9-14`). The v2 backend correctly stamps language version `"2"` (`src/pascard/canonical_v2.ml:762-775`), but `cost_report_json` and blueprint rendering use the global v1 constant (`src/pascard/smoke.ml:3386-3427,3479-3489`).

Public v2 FC01 probe:

```json
{
  "ok": true,
  "language_id": "pascard",
  "language_version": "0.1.0-rc1",
  "uplc_chars": 50093
}
```

The v2 blueprint likewise reports `"version":"0.1.0-rc1"`.

This breaks artifact provenance and can cause consumers to associate v2 code, maps, costs, or script hashes with the wrong surface/ABI version.

### 7. Medium — Version selection is ambiguous and incomplete

Classification: intentional compatibility boundary with material product risk.

Only `compile` accepts `--language-version`; `parse` and `check` always use v1 (`src/pascard/pascard_main.ml:18-26,87-99,171-189,191-234`).

The same `canonical_claim_v2.pascard` source:

- passes default `check`;
- compiles as v1 to 24,245 bytes;
- compiles with `--language-version 2` to 50,094 bytes;
- produces different UPLC while both commands print `stamp=[RESIDUAL-SC] ok`.

Thus “check passed” does not mean “the selected v2 program passed,” and the source suffix/name does not determine the compiler route.

The live approval ledger correctly recommends deferring a default switch: the broad corpus and five purposes have no v2 replacement, and parse/check cannot select v2 (`lode/FULL-COMPLETION-STATUS.md:115`). The missing piece is a complete explicit version contract across every command and artifact.

### 8. Medium — Canonical v1 identity still depends on magic program names and values

Classification: architectural debt.

The v1 dispatcher recognizes FC01 only when the program is named `CanonicalClaim`, uses signer `ben`, deadline 1000, and payment `ben`/40. FC03 likewise requires `CanonicalThreshold`, threshold 2, and exactly `a1/a2/a3` (`src/pascard/smoke.ml:644-677`).

The route then reparses through a more strongly typed bridge. Other successfully parsed programs use recovery-vault recognition, the general lowerer, or the residual compatibility classifier (`src/pascard/smoke.ml:774-819`).

This does not make the canonical artifacts fake; their runtime evidence is real. It does mean the best semantic path is selected by specimen identity rather than a general checked-language rule. The parser-error compatibility scanner also remains privileged after normal parse failure.

Recommended direction: select lowering from checked semantic shape and explicit language version, never from flagship program names or literal fixture values.

### 9. Medium — Bounded collections are not connected to the source language

Classification: verified missing feature.

The public collection module starts as a host integer reference model (`src/pascard/bound_coll.mli:1-19`). Fixed-size sum routes are unrolled. A recursive Z-combinator residual exists and has good positive/negative tests, but it is a library API over a closed list constant. The interface explicitly says the frontend does not lower a surface loop into it (`src/pascard/bound_coll.mli:73-94`; `src/pascard/pascard.mli:1054-1077`).

The example documentation is honest: no surface `FOR EACH` lowering exists (`examples/pascard/README.md:137-161`).

This is useful substrate evidence, but it does not satisfy the dossier’s bounded collection and loop surface. The recursive API is also bounded only by the evaluator budget, not by a source-declared static maximum.

### 10. Medium — Purpose coverage is largely syntactic or teaching-only

Classification: verified scope limitation.

The lexer accepts all six purpose words (`src/pascard/lexer.mll:84-89`), but the located v2 compiler supports only Spending (`src/pascard/canonical_v2.ml:652-657`).

The default route can stamp other purposes, and there are Minting fixtures. The user-facing Minting Wirth example explicitly says it is a constant teaching form, not a ledger-complete policy (`examples/pascard/wirth_minting_scalar.pascard:1-4`). The main README also documents non-Spending examples as `No_fields` or limited residual axes (`examples/pascard/README.md:65-85,125-131`).

There are no comparable real Certifying, Rewarding, Voting, or Proposing validators in the PasCard example corpus. Syntax recognition and purpose metadata should not be reported as full purpose implementation.

### 11. Medium — `make check-pascard` is red on the checked-in tree

Classification: verified project-driver defect.

The Makefile describes `check-pascard` as checking all `test/pascard/fixtures/*.pascard` files (`Makefile:145-150`). It fails at the second fixture.

Direct enumeration:

```text
pass=13 fail=3
```

Failures:

- `c01_live_case.pascard`
- `c01_live_sc.pascard`
- `c06_live_sc.pascard`

Each fails because `redeemer_tag` is unbound. These fixtures require a test-side ScriptContext injection path and are not valid bare CLI inputs.

The target must either:

- use the correct fixture-aware public operation;
- move these files outside the generic fixture glob; or
- maintain an explicit, justified skip list like `examples-pascard`.

A central documented Make target must not knowingly fail on the repository’s own fixtures.

### 12. Medium — v1 scalar compilation has mutable global naming state

Classification: verified concurrency hazard; no observed failure in this audit.

The lowerer has a module-global `name_counter`, resets it per compilation, and increments it during lowering (`src/pascard/lower.ml:34-41,655-660`). `compile_program` does not serialize access to it.

The parser has a global mutex because both parsers also retain mutable state (`src/pascard/parse.ml:200-207`). This makes parsing deterministic but serial. It does not protect two concurrent `compile_program` calls over already parsed ordinary scalar ASTs.

The v2 and typed resolver suites contain concurrency evidence, but I found no equivalent stress test for ordinary v1 scalar lowering. The counter should become construction-local before the API can promise thread-safe deterministic compilation.

### 13. Low — Identifier case rules are inconsistent and not frozen

Classification: documented open decision plus user-facing ambiguity.

The dossier leaves identifier sensitivity open (`lode/language-family/dossier/07-PASCARD-LANGUAGE-PLAN.md:114-118`). v2 nominal resolution is ASCII case-insensitive (`src/pascard/surface_resolve.ml:21-40`). v1 keywords are case-insensitive, but identifiers are string-sensitive.

Changing `seed` to `SEED` in `wirth_arithmetic_gate.pascard` produces:

```text
[PC-LOWER] ... unbound variable "SEED"
```

The README says “Case-insensitive” without limiting that claim to keywords (`examples/pascard/README.md:36-42`). Freeze one rule per language version and make the documentation precise.

### 14. Low — The public facade and implementation are hard to maintain

Classification: maintainability debt.

Examples:

- `Pascard` includes the entire 3,499-line `Smoke` module (`src/pascard/pascard.ml:13`).
- The public interface is 1,138 lines and exports about 100 top-level values, many of them fixture or audit helpers.
- `parser.mly` is 1,303 lines.
- `parse_rd.ml` is 1,739 lines.
- `test_pascard.ml` is 9,316 lines.
- There are two parsers plus compatibility scanners and multiple parallel AST/core representations.
- Menhir semantic actions use global type and bound tables (`src/pascard/parser.mly:137-143`).
- Parse errors are wrapped into broad `PC-PARSE`; lower errors are mostly broad `PC-LOWER`.

The layering was useful for incremental delivery. It now makes it difficult to know which representation defines the language and which APIs are product contracts.

### 15. Low — Live documentation and examples have drifted

Classification: verified documentation defects.

- `LANGUAGE-READINESS.md` reports 430 PasCard tests (`lode/language-family/LANGUAGE-READINESS.md:36-43`); the current gate runs 458.
- It reports v2 FC01 as 49,469/33,949/map 19,550/Flat 562/double-CBOR 568 with CPU 16,906,834 and memory 67,755 (`lode/language-family/LANGUAGE-READINESS.md:31`). The current suite reports:
  - 50,093 pretty;
  - 33,397 compact;
  - 19,338 map;
  - Flat 584;
  - double-CBOR 590;
  - CPU 17,652,642;
  - memory 70,552.
- The corpus currently has 39 top-level `.pascard` files, not the 38 used in the D-P census.
- `wirth_accept.pascard` says Wirth `begin/end` remains deferred even though `wirth_begin_end.pascard` ships it (`examples/pascard/wirth_accept.pascard:1-4`).
- `AUDIT-FREEZE.md` has a duplicated line and mixed historical/current statements (`examples/pascard/AUDIT-FREEZE.md:100-102,119-150`).

Historical evidence should remain frozen, but live matrices need regeneration or explicit dates and commit IDs.

## Coverage matrix

| Area | Default/v1 | Explicit v2 | Audit result |
|---|---|---|---|
| Lexer/parser | Menhir plus RD fallback; line DSL plus partial Wirth | Located manual token parser | Broad syntax exists, but neither is the full dossier grammar |
| Types | Mostly erased strings and machine `int` | Typed narrow PasCore with `Z.t` | Strong v2 seam; no general static type system |
| Assignment/DA | Default initialization plus lexical `Let` | Resolver can enforce types/immutability | v1 semantics do not match Pascal |
| Records/variants | Records mostly metadata; one residual variant field path | Exact action and set forms | Useful demonstrations, not general nominal data |
| Functions | Untyped parameters, narrow expression/block inlining | Not general | Partial |
| Collections | Host model, fixed unroll, library recursive residual | Exact bounded signer set | No general surface loop/fold |
| Purposes | Six tokens; limited teaching/residual routes | Spending only | Five purposes lack full typed v2 validators |
| ScriptContext ABI | Real residual decoding on key paths | Real shared residual decoding | Critical `ScriptInfo` validation missing |
| UPLC lowering | Real CPS/backend, but much host folding | Real residual backend | Strong bounded routes; broad surface often compile-time |
| Source maps | Skeleton/absent for many routes; real recovery map | Real located maps | General v1 artifact contract fails |
| Diagnostics | Coarse `PC-PARSE`/`PC-LOWER`, synthetic source identity | Stable codes and spans | Good narrow v2; weak general v1 |
| Determinism | Parser serialized; scalar lowerer has global counter | Parallel tests | v1 compile concurrency unproven |
| Cost/Flat | Real PluC where available | Same | Public subprocess path unbounded |
| Blueprint | Real code when PluC works, empty successful stub otherwise | Version mislabeled | Not release-grade |
| Examples | Many host-fold/directive teaching programs | Three canonical Spending forms | Honest but not representative of full language |
| Tests | 458 pass | Strong exact-route evidence | Large suite, but artifact false-greens and red Make check remain |
| IDE/LSP | Absent by explicit deferral | Absent | Not a current defect |

## What is genuinely strong

The audit should not obscure the real accomplishments:

- FC01 and FC03 v2 use located typed source and real shared residual predicates.
- FC05 v2 has real Claim/Cancel/unknown-action behavior and retained-artifact evidence.
- Runtime signer duplicate handling and live-list bounds are tested.
- Source/typed semantic agreement and provenance checks exist for v2 FC05.
- Source maps on v2 and recovery-vault routes are decoded and checked, not just string-presence assertions.
- PluC failure to validate the FC05 Flat candidate is reported honestly.
- The examples README is unusually candid about host folds, fixture-bound routes, missing field access, and missing surface loops.
- Compatibility/default migration is explicitly approval-gated.
- The full suite is fast and currently green.

These are solid foundations for a language, but they do not remove the gaps above.

## Ordered remediation plan

### P0 — Close shared ABI soundness

Owner: controller/substrate.  
ACL: `src/backend/residual_sc_fragment.{ml,mli}` plus backend/family tests.  
Risk: high because of strict artifact ceilings.

- Add one canonical Spending `ScriptInfo` guard.
- Run it once per decoded context before callback business logic.
- Add malformed tag/arity/type tests to all shared decoder paths.
- Preserve fixed size gates; do not raise caps to make the fix pass.
- Rerun backend, all four frontends, examples, family portfolio, native identity, and real PluC.

### P1 — Repair public artifacts and tooling

Owner split: PasCard lane for frontend/CLI; controller only where Makefile or shared tooling requires it.  
Effort: small to medium.

- Compute all outputs before writing any destination.
- Write UPLC/map/blueprint atomically through temporary siblings and rename.
- Pass actual filename and output filename through v1 compilation.
- Reject or explicitly label source maps with empty `sources`.
- Derive artifact language version from the compiled artifact, not the facade constant.
- Replace CLI `Sys.command` calls with bounded process supervision and output caps.
- Make blueprint failure an explicit nonzero outcome unless the user requests a stub.
- Fix `make check-pascard`.

Required red tests:

- unsupported map leaves existing output/map sentinels unchanged;
- v1 maps cite the actual input;
- v2 cost and blueprint report version 2;
- fake PluC timeout is bounded;
- no-tool blueprint policy has exact exit/stdout/stderr behavior.

### P2 — Establish one semantic language core

Owner: PasCard FE worktree only.  
ACL: `src/pascard`, `test/pascard`, `examples/pascard`.  
Effort: large.

- Select one located surface AST and one checked PasCore as the product route.
- Retain legacy syntax behind explicit v1 compatibility admission.
- Remove magic flagship names and values from semantic route selection.
- Move all identifier lookup, duplicate checks, types, mutability, and flow checks into the resolver.
- Make compiler state construction-local.
- Retire parser globals and narrow the RD fallback until it cannot accept syntax rejected by the product grammar.

Acceptance tests must include:

- Boolean/integer mismatch rejection;
- immutable parameter assignment rejection;
- uninitialized local use;
- correct branch-merge assignment;
- nominal mismatch;
- duplicate names under the selected case policy;
- exhaustive and non-exhaustive cases;
- deterministic concurrent ordinary Wirth compilation.

### P3 — Implement the dossier’s scalar and nominal language

Effort: large.

- General records, variants, enums, constructors, and field access.
- Full scalar primitives and checked operations.
- Typed functions, procedures, parameters, results, and recursion policy.
- Real SSA lowering for mutable locals.
- General `require` with stable diagnostic codes.
- Schema lock emission and compatibility checking.

### P4 — Connect bounded collections and all purposes

Effort: large; depends on P2/P3.

- Add source-declared bounded list/set types.
- Lower surface loops/folds through trusted bounded builders.
- Prove overflow failure and cost formulas.
- Implement real typed examples for all six purposes.
- Replace mnemonic byte strings such as `"ben"` with validated ledger-domain literals in production examples.
- Emit manifest, schema lock, blueprint, source map, and cost evidence from the same retained artifact.

### P5 — Rebuild the corpus and truth documents

Effort: medium.

- Add non-flagship, non-host-fold contracts for each major language feature.
- Make examples assert runtime results, not compilation alone.
- Balance positive and negative outcomes for generated syntax shapes.
- Regenerate live test totals and artifact envelopes from commands.
- Keep historical snapshots frozen but clearly dated.
- Update the stale Wirth example comments and case-sensitivity wording.
- Finish with a cleared-context whole-tree review.

## Final acceptance gates

At minimum:

```sh
timeout 1200 nix develop -c make test-pascard
timeout 600 nix develop -c make examples-pascard
timeout 600 nix develop -c make check-pascard
timeout 600 nix develop -c make test-backend
timeout 600 nix develop -c make test-validity-arity-pluc
timeout 600 nix develop -c make test-family-portfolio
timeout 600 nix develop -c make test-family-native-identity
```

Also require:

- exact public CLI receipt tests from a clean checkout;
- no-write sentinel tests for every failing artifact command;
- real PluC positive and malformed-context negative matrices;
- same-artifact source/map/cost/Flat/blueprint identity;
- serial and parallel determinism for ordinary and canonical programs;
- O0–O3 differential execution where the harness exists;
- a fresh skeptical review of the integrated tree.

No files were edited, committed, or pushed during this audit.
