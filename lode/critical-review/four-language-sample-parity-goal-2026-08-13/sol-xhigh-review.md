## Verdict

The new draft is directionally strong, but it should not run unchanged. It combines remediation Waves R1–R3 into one very large goal, omits two prerequisite workstreams, and risks another monolithic evidence-schema attempt.

I recommend two goals:

1. **Next goal:** close sample-parity correctness, route, artifact, receipt, and driver prerequisites.
2. **Follow-up goal:** promote the sixteen public cells to `example`.

Keep 16/16 as the programme target. Do not promise it as the likely result of the next bounded goal. If any fixed prerequisite fails, record an exact `DEFERRED` boundary; do not call parity complete.

## Verified current boundary

The shared corpus is substantive:

| Contract | Current honest evidence |
|---|---|
| FC00 | Ports in all four; several are teaching approximations with documented defects. |
| FC01 | Claim/refund sources and residual observations in all four. Claim and refund are separate artifacts. |
| FC02 | Signer-only approximations in all four; message equality remains unimplemented. |
| FC03 | Real 2-of-3 residual ports in all four. |
| FC04 | No four-language port. |
| FC05 | Claim/cancel sources in all four; strong library/native tests exist. |
| FC06 | No four-language port. |
| FC07 | Signer gift ports and positive/negative library observations in all four. |

This does not establish public sample parity:

- The JSON has sixteen `test-only` cells and zero `example` cells.
- All sixteen samples have `public_command: null`.
- The current example targets use non-recursive top-level globs, compile only, and write predictable `/tmp` names. See [Makefile](/Users/angerman/Projects/zw3rk/cabol/Makefile:125).
- AdaBasic’s canonical identity sources are below `examples/adabasic/identity/` and are omitted by the public target.
- CardaLog and Karda FC sources are in the supplemental family corpus and are omitted by their public targets.
- [test_portfolio.ml](/Users/angerman/Projects/zw3rk/cabol/test/family/test_portfolio.ml:40) uses library APIs. Its FC03 cases cover 2-of-3 and 1-of-3, but not duplicate or over-bound vectors. Its FC05 portfolio tests cover only PasCard, although broader in-memory identity tests exist.
- [test_native_identity.ml](/Users/angerman/Projects/zw3rk/cabol/test/family/test_native_identity.ml:452) proves useful checked/library routes, not public human examples.

I independently ran:

- `timeout 1200 make test-language-sample-parity-self-test` — PASS.
- `timeout 1200 make test-language-sample-parity-audit` — PASS.
- `timeout 1200 make test-language-sample-parity` — expected exit 2, exactly sixteen RED cells.

## Required changes to the draft goal

The draft at [GOAL-FOUR-LANGUAGE-PUBLIC-SAMPLE-PARITY-REMEDIATION-2026-08-13.md](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/GOAL-FOUR-LANGUAGE-PUBLIC-SAMPLE-PARITY-REMEDIATION-2026-08-13.md:1) needs these corrections.

### 1. Add the omitted FE P1 work

Stage 1 contains frontend P0 repairs, and Stage 2 jumps directly to the shared receipt. That is insufficient. The receipt cannot make unsafe compiler publication trustworthy.

Add explicit language-owned P1 lanes before real receipts:

- PasCard: atomic UPLC/map/blueprint publication, real source names, correct v2 metadata, bounded PluC execution.
- AdaBasic: same-destination bundle lock, generation manifest, legacy map-failure rollback, SHA-256 identities.
- CardaLog/Karda: remaining transactional output, version, process, and diagnostic hardening.

This dependency is explicit in the whole-code plan’s Wave R2 at [lines 611–614](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/FOUR-LANGUAGE-WHOLE-CODE-REMEDIATION-PLAN-2026-08-13.md:611).

### 2. Add CardaLog L-C3 and Karda K2

The draft reads their evidence but never schedules their repairs.

Both are required before the affected public cells:

- L-C3 must use strict `Success Unit`/actual `Failure` classification, require reference/retained agreement, and prove reference and UPLC mutation sensitivity separately.
- K2 must expose live retained-artifact eval/cost without changing legacy command variants or diagnostics. It needs bounded JSON/Data parsing and canonical ScriptInfo fixtures.

Both wait for S-02. See [FULL-COMPLETION-STATUS.md](/Users/angerman/Projects/zw3rk/cabol/lode/FULL-COMPLETION-STATUS.md:33) and [the dependency plan](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/FOUR-LANGUAGE-WHOLE-CODE-REMEDIATION-PLAN-2026-08-13.md:206).

### 3. Do not freeze final route profiles in Stage 0

Stage 0 can freeze invariant receipt types and provisional route candidates. It cannot freeze final route/version profiles before P0/P1 repairs establish trustworthy public routes.

Freeze the final closed registry only after:

- each public selector is accepted;
- version and purpose labels are correct;
- artifact publication is transactional;
- output/map provenance is stable.

### 4. Split receipt and driver work into small vertical slices

The draft’s Stage 2 collects receipt parsing, filesystem threats, process supervision, same-target concurrency, signals, and clean rebuilds into one candidate. This resembles the rejected M-V3–M-V8 monoliths.

Use separate reviewed slices:

1. Closed route registry and typed raw-byte receipt parser.
2. Artifact-group origin and digest binding.
3. Runtime outcome and typed input binding.
4. Cost/Flat state binding.
5. Clean-rebuild comparison.
6. Recursive manifest and discovery.
7. Process supervision and signal cleanup.

No generic exported “digest arbitrary dictionary” API should exist. A vector must bind an actual validated artifact-group object, not a caller-supplied 64-hex digest.

### 5. Make vector cardinality exact

Current test-only entries combine cases such as “early-or-wrong” and “one-or-duplicate-or-over-bound.” Promotion must execute each canonical ID separately:

- FC01: 3 runtime vectors.
- FC03: 4 runtime vectors.
- FC05: 5 runtime vectors.
- Native: 2 runtime vectors.
- Plus a route-owned located invalid source for every promoted cell.

No vector lending or combined negative can satisfy a cell.

## Correct dependency order

```text
Independent Wave R1
├── Controller: S-02 canonical ScriptInfo
├── PasCard P0
├── AdaBasic P0
├── CardaLog P0
└── Karda P0

Wave R2
├── Per-language P1 artifact/process repairs
└── Closed public route/version registry
        └── Typed receipt
              └── Recursive example driver

After S-02
├── CardaLog L-C3
├── Karda K2
└── Canonical FC01/FC03/FC05 live-context evidence

After each language P0/P1 + receipt/driver
└── Native-showcase lane for that language

After all relevant dependencies
└── Four isolated public sample lanes
      └── Per-cell promotion
            └── 16/16 final integrated review
```

Native source and invalid-source preparation can run before S-02 when the native runtime does not consume ScriptContext. Such work remains `test-only` until receipt and driver gates pass.

## Delegation

The draft’s controller/frontend split is basically correct.

- Controller owns S-02, route registry, receipt, driver, matrix integration, and status.
- One language-lane middle-manager owns each isolated FE worktree.
- The manager uses Luna for inventory/work-order assistance and dispatches GLM for frontend implementation, as required by the repository law.
- The manager inspects the full worker output and diff, runs the lane gates independently, and reports only reviewed commits.
- Sol xhigh remains read-only. Use it for initial architecture, S-02, semantic corrections, receipt/driver trust boundaries, each completed language portfolio, and the final integrated claim.
- Never share an implementer cwd.

Explicitly give each new goal its own attempt budget. Old M-V3–M-V8 budgets and rejected source grant no reusable attempt or implementation.

## Exact TDD gates

### S-02

Red first:

- wrong ScriptInfo tag currently accepts;
- arities 0, 1, and 3;
- non-constructor ScriptInfo;
- each of the three shared decoder paths.

Green controls:

- canonical Spending tag 1/arity 2;
- retained positive and business-negative FC01/FC03/FC05 outcomes;
- all four language routes.

Structural gates:

- one closed validator binding per final fragment;
- validation after field 2 and before business logic;
- fresh private binders only;
- decode-once and private-name inventories;
- deterministic output;
- compact `< 50,000`, pretty `<= 120,000`.

Then run focused backend, `make test-backend`, all FE/example gates, family portfolio, native identity, and real PluC validity.

### Frontend P0/P1

Use the exact audit cases:

- PasCard type mismatch, immutable assignment, uninitialized paths, branch merge, concurrent determinism, fixture-aware `check-pascard`, publication rollback, map provenance, v2 version, bounded PluC.
- AdaBasic repeated assignment, duplicate/missing enum cases, trailing-accept control, two producers to one destination, manifest-last publication, legacy map failure with pre-existing sentinels.
- CardaLog arbitrary-precision boundary cases, comments versus mode, oversized literals, missing/unreadable/unwritable files, no partial output.
- Karda stdout-only UPLC parse, stderr status, forward references, malformed-row mixtures, controlled I/O, argv-based bounded PluC.

Each lane needs focused red/green, full FE, full examples, ACL, diff/trailer scan, manager review, and fresh Sol review.

### Receipt

Require positive and negative tests for:

- duplicate, missing, unknown, and wrongly typed fields;
- nominal language/route/version/purpose swaps;
- source and artifact mutation before/after execution;
- pretty/compact/map byte and digest mismatch;
- strict `Success Unit`, actual `Failure`, fatal `Unsupported`, and non-Unit success;
- numeric cost only when measured;
- distinct raw Flat, validated Flat, and double-CBOR states;
- exact integer schema fields—no `2.0` normalization;
- artifact-group/vector binding to validated objects;
- serial, parallel, and clean-rebuild identity.

### Driver

Require:

- checked recursive manifest;
- explicit positive, negative, and invalid classes;
- omission and unexpected-file failure;
- private output directories;
- parallel runs with no shared artifact;
- PATH resolution once;
- relative and absolute path controls;
- HUP/INT/TERM, timeout, descendant, and cleanup controls;
- proof that cleanup never signals the parent process.

### Cell promotion

A cell changes atomically from `test-only` to `example` only if all of these pass together:

- human source;
- public check/compile/runtime commands;
- every exact vector;
- located invalid source;
- coherent retained receipt;
- strict runtime classification;
- serial and parallel determinism;
- full language and shared gates;
- fresh review.

## Claim boundaries

Retain these statements verbatim in substance:

- Shared ports prove semantic and test coverage, not public sample parity.
- FC01 claim/refund are separate residual artifacts.
- FC03 current family evidence does not yet cover duplicate and over-bound cases.
- FC05 exists across all four, but much of its evidence is library/test-only.
- FC07 is supporting four-language evidence, not one of the sixteen cells.
- FC02 is partial; FC04 and FC06 are absent.
- Privileged residual lines and exact canonical flagships remain bounded specializations.
- `Uncosted` and `Unavailable` are valid typed facts, not green measurements.
- 16/16 sample parity would not prove full language-dossier or release completion.

## Stop conditions

Continue independent lanes after an unrelated lane fails, but stop dependent work when:

- S-02 misses either size cap or structural review;
- a language P0/P1 defect remains;
- route identity or version is not frozen;
- receipt or driver admits a demonstrated false green;
- runtime returns `Unsupported` or non-Unit success;
- publication, cleanup, timeout, or determinism fails;
- a candidate fails manager or Sol review;
- a required change crosses D-P, D-A, D-C, or D-K without approval;
- the attempt budget is consumed without a materially different design.

At any such point, keep the affected cell `test-only`, record the first exact frontier, and do not promote from partial evidence.

## Recommended goal boundary

The next `/goal` should finish when S-02, four P0/P1 routes, the typed receipt, recursive driver, L-C3, and K2 are either accepted or precisely deferred. Its output should be an evidence-ready matrix, not a forced 16/16 claim.

Only launch the final 16-cell promotion goal if those prerequisites pass. If the project keeps the current single giant draft, its `VALID-SCOPED` result must still require 16/16; any lesser outcome must remain `DEFERRED`.

No files were edited by this review.
