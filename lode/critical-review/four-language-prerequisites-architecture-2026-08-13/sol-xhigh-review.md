# Cleared-context architecture review

## Verdict

**FAIL as written; conditionally executable after bounded architectural corrections.**

The goal has the correct honesty boundary: it keeps the matrix at 0/16, separates prerequisite qualification from cell promotion, requires independent review, and preserves the frontend ownership law. However, it is not safe to dispatch unchanged. The main blocker is a route-registry dependency cycle. A second blocker places live determinism inside the receipt before the public driver exists.

These are goal-architecture defects, not implementation defects. They can be corrected without changing the mission.

Reviewed controller HEAD: `4144ea43729d21211735d19b40c7ccde04d66ce7`.

## Blocking findings

### 1. The closed route registry is circular

The goal says:

- do not freeze final profiles until P0/P1 repairs, and freeze the closed registry only after every selected public route is correct (`pasted-text-1.txt:198-200`);
- implement the closed registry as the first receipt slice (`:323-326`);
- do not implement the sixteen cells or their smallest public-route additions until the later promotion goal (`:374-381`).

Several required future cell routes do not exist now:

- PasCard exposes compile/check/parse/version but no public eval route; check is also fixed to v1 while only compile accepts `--language-version` ([src/pascard/pascard_main.ml:18](/Users/angerman/Projects/zw3rk/cabol/src/pascard/pascard_main.ml:18), [src/pascard/pascard_main.ml:171](/Users/angerman/Projects/zw3rk/cabol/src/pascard/pascard_main.ml:171), [src/pascard/pascard_main.ml:191](/Users/angerman/Projects/zw3rk/cabol/src/pascard/pascard_main.ml:191)).
- CardaLog flagships have compile and plan, but public eval/cost apply only to `--native bounded-auth` ([src/cardalog/cardalog_main.ml:35](/Users/angerman/Projects/zw3rk/cabol/src/cardalog/cardalog_main.ml:35), [src/cardalog/cardalog_main.ml:330](/Users/angerman/Projects/zw3rk/cabol/src/cardalog/cardalog_main.ml:330)).
- Karda’s current eval/cost use dummy `Unit`, are explicitly not truthful live-context routes, and treat `Unsupported` as a successful exit ([src/karda/karda_main.ml:241](/Users/angerman/Projects/zw3rk/cabol/src/karda/karda_main.ml:241), [src/karda/karda_main.ml:275](/Users/angerman/Projects/zw3rk/cabol/src/karda/karda_main.ml:275), [src/karda/karda_main.ml:284](/Users/angerman/Projects/zw3rk/cabol/src/karda/karda_main.ml:284)).
- All sixteen current manifest entries have `public_command: null`; the checker requires this for `test-only` cells ([scripts/test/family/check_language_sample_parity.py:787](/Users/angerman/Projects/zw3rk/cabol/scripts/test/family/check_language_sample_parity.py:787)).

Smallest correction:

- Define a **provisional cell-route plan** in Stage 0. It may name planned profiles but cannot mark them executable.
- Define an **accepted prerequisite-profile registry** after P0/P1, L-C3, and K2. It is closed only over the routes that this prerequisites goal actually accepts.
- Let the promotion goal add missing cell profiles atomically with the frontend routes that implement them.
- Change final `closed route registry` wording to `closed accepted prerequisite-profile registry`. Planned entries must never satisfy executable-profile or receipt-live-evidence gates.

### 2. Receipt slice 5 depends on the later driver

Receipt slice 5 requires “serial, parallel, and clean-rebuild identity” (`pasted-text-1.txt:323-329`). The recursive driver is explicitly implemented only after all receipt slices pass (`:351-358`).

Live serial, parallel, same-target, and clean-rebuild checks require the process runner, private output directories, cleanup, and supervision that the driver owns. Implementing them first would either duplicate that trust boundary or use an unqualified runner.

Smallest correction:

- Receipt slices 1–4 remain pure parsing, type, object-binding, and publication work.
- Receipt slice 5 becomes a **pure receipt-comparison API** over already captured bundles.
- Move live serial/parallel/same-target/clean-rebuild execution to a post-driver integration slice.
- That integration slice must invoke the qualified driver and feed its raw receipt bytes to the strict receipt parser. It must not build a second execution path.

### 3. S-04’s scope is ambiguous

The current S-04 evidence concerns replacing the root CABOL `.cabol` corpus loop and shared `/tmp/_cabol_example.uplc` ([Makefile:86](/Users/angerman/Projects/zw3rk/cabol/Makefile:86), [lode/FULL-COMPLETION-STATUS.md:41](/Users/angerman/Projects/zw3rk/cabol/lode/FULL-COMPLETION-STATUS.md:41)). The new goal calls it a “recursive public example driver,” but the later matrix needs arbitrary four-language compile/check/eval/version/cost profiles.

The scope must be explicit:

- S-04 is a generic, manifest-driven public-route execution engine.
- `compile-examples` becomes one adapter over that engine.
- The parity checker and receipt integration use the same engine.
- The engine must accept full argv templates. It must not assume one selector token at a fixed position.

The current parity checker cannot be reused unchanged. It requires `argv[5] == selector` and assumes direct `compile`, `check`, `eval`, and `version` selectors ([scripts/test/family/check_language_sample_parity.py:337](/Users/angerman/Projects/zw3rk/cabol/scripts/test/family/check_language_sample_parity.py:337), [scripts/test/family/check_language_sample_parity.py:376](/Users/angerman/Projects/zw3rk/cabol/scripts/test/family/check_language_sample_parity.py:376)). That cannot represent AdaBasic’s canonical nested `contract compile/check/eval/cost` commands ([src/adabasic/adabasic_main.ml:624](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/adabasic_main.ml:624)).

Use an opaque `RouteProfileId` whose accepted registry owns the complete argv template and operation kind. Do not infer route identity from argv position.

### 4. L-C3 is assigned to the wrong public-cell dependency

The goal says L-C3 and K2 evidence are prerequisites for “the affected public FC cells” (`pasted-text-1.txt:296-313`).

K2 can provide retained-artifact live routes for Karda FC01/03/05. L-C3 cannot provide equivalent CardaLog flagship routes. Its frozen ACL is only `test/cardalog/test_bounded_auth.ml`; production routes, CLI behavior, examples, and flagships are forbidden ([WO-CARDALOG-LC3D-PROPERTY-CLOSURE-LUNA.md:25](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/m6/WO-CARDALOG-LC3D-PROPERTY-CLOSURE-LUNA.md:25)). It proves reference/retained agreement for the native bounded-authorization route.

Smallest correction:

- L-C3 is a semantic prerequisite for the **CardaLog native-showcase profile** only.
- It may be supporting evidence for the evaluator classifier, but it does not close CardaLog FC01/03/05 public runtime routes.
- CardaLog flagship eval/cost or equivalent retained-runtime adapters remain explicit promotion work orders.

### 5. Route identity is under-specified

The receipt fields conflate public language version, route, specialization, and selector (`pasted-text-1.txt:331-339`). Current manifest labels already mix these concepts, such as `0.0.0 / fc01-live` and internal milestone names.

Require separate nominal types:

- `LanguageId`
- `LanguageVersion`
- `RouteProfileId`
- `CellId`
- `Purpose`
- optional typed specialization/configuration
- `Operation` such as compile, check, eval, cost, version

Route profiles must own the full argv template, required outputs, public parser/checker/domain-IR/backend route, exit policy, and capabilities. Nominal fields must not share interchangeable string aliases.

## Corrected dependency graph

Use this acceptance DAG:

```text
S-02 ───────────────► L-C3
  │                  (CardaLog native semantics)
  └─────────────────► K2
                     (Karda FC live eval/cost)

PasCard P0 ─► PasCard P1 ─┐
AdaBasic P0 ─► AdaBasic P1 ├─► accepted prerequisite-profile registry
CardaLog P0 ─► CardaLog P1 ┤       ▲
Karda P0 ─► Karda P1 ──────┘       ├── accepted L-C3 profile facts
                                    └── accepted K2 profile facts

accepted registry ─► receipt R1 parser/types
                  ─► R2 artifact groups
                  ─► R3 runtime input/outcomes
                  ─► R4 cost/serialization states
                  ─► R5 pure bundle comparison/publication

R1–R5 ─► driver D1 manifest/discovery/path rules
      ─► driver D2 process supervision/cleanup
      ─► D3 live receipt integration and serial/parallel/race/rebuild tests

all accepted prerequisites
      ─► provisional 16-cell promotion work orders
      ─► final prerequisite review
```

P0 and P1 implementation may overlap only where ACLs do not overlap. Their accepted integration order should be P0 before P1, or P1 must be rebased and fully requalified after P0. Final route profiles require both.

## Required receipt constraints

The clean-room receipt work orders should require:

- Opaque validated objects. Callers must not construct them through public records.
- ID-only route lookup. No caller-supplied profile objects.
- Raw UTF-8 JSON parsing with duplicate-, unknown-, and missing-field rejection.
- Exact integer parsing. Reject booleans as integers, floats, and exponent forms.
- `FileFact` with exact path policy, bytes, length, and SHA-256.
- `ArtifactGroup` with exact named roles. FC05 must support distinct Claim and Cancel artifact groups where the language emits distinct residual programs.
- Exact retained pretty UPLC, compact UPLC, source-map, and source bytes. Compare bytes and digests.
- Source-map `file` and `sources` equality against retained provenance.
- Typed runtime inputs, including file, arguments, unit, and Plutus Data forms.
- Strict runtime outcomes:
  - `SuccessUnit`
  - `ValidatorFailure`
  - `EvidenceError`
  
  `Unsupported` and non-unit success are evidence errors, not rejection.
- Tagged cost state: `Measured {cpu; memory}` or `Uncosted {reason}`.
- Separate raw Flat, validated Flat, and double-CBOR states. Each must be explicitly available or unavailable with a nonempty reason.
- Compiler/tool versions and exact route-profile digest.
- Canonical rendering independent of checkout path, temporary path, PID, timestamp, process order, or random value.
- No generic “digest arbitrary dictionary” function.
- A runtime vector refers to a validated artifact-group object, never a digest string supplied by the caller.
- No free-form evidence field that substitutes for typed runtime, cost, or serialization state.
- Atomic publication of the receipt/evidence bundle. Failure must preserve all old destinations.

Frontend P1 owns transactional compiler artifacts. The receipt harness must observe and bind those artifacts; it must not repair, rewrite, or republish frontend output.

## Required driver constraints

Do not reuse the current checker supervisor unchanged. It installs signal handlers in the caller, unconditionally calls group termination in `finally`, and does not prove process-group disappearance or descendant cleanup ([scripts/test/family/check_language_sample_parity.py:885](/Users/angerman/Projects/zw3rk/cabol/scripts/test/family/check_language_sample_parity.py:885)).

The driver work order must require:

- Resolve a bare executable once through `PATH`.
- Define slash-relative paths relative to the initial invocation directory.
- Define absolute-path behavior explicitly.
- Use argv execution only.
- Run supervisor signal tests inside a subprocess so the test parent cannot be signalled.
- Normalize HUP, INT, and TERM to exits 129, 130, and 143.
- Apply output and wall-clock caps.
- Make process status dominate output parsing.
- On failure: TERM, bounded grace, KILL, direct-child reap, and verified process-group disappearance.
- Track ordinary descendants and prove their cleanup.
- State the escaped-session boundary explicitly. Do not claim containment of a descendant that escapes before observation.
- Use private per-run artifact directories.
- Reject omissions, unexpected files, stale snapshots, malformed manifests, unsafe symlinks, duplicate destinations, and path escape.
- Fail closed on setup/open/write/rename/receipt errors.
- Never use shared `/tmp/_cabol_example.uplc`.
- Feed exact raw receipt bytes to the qualified parser.
- Use one engine for corpus compilation, future parity probes, and live receipt integration.

## Provisional route plan

These are route candidates, not accepted profiles.

| Language | Cell | Current usable boundary | Required frontier |
|---|---|---|---|
| PasCard | FC01/FC03 | Public v2 compile exists | P0/P1, version-aware check, retained live-context runtime adapter |
| PasCard | FC05 | Default v1 public compile and test-only canonical v2 route differ | Select one explicit public version after P0/P1; add matching check/runtime |
| PasCard | native | Public v1 compile/check | Add strict live runtime evidence or keep profile planned |
| AdaBasic | FC01/03/05 | Canonical `contract compile/check/eval/cost` exists | Freeze nested canonical argv after P0/P1; do not use compatibility `compile-contract` as the preferred profile |
| AdaBasic | native | `program compile` exists; generic commands use compatibility behavior | Prove same-retained-artifact runtime or add a bounded adapter |
| CardaLog | FC01/03/05 | Public `compile --flagship` and plan exist | Add retained flagship eval/cost or equivalent public runtime adapters |
| CardaLog | native | `--native bounded-auth` has compile/check/eval/cost/map | P0/P1 plus accepted L-C3 |
| Karda | FC01/03/05 | Public compile exists | Accepted redesigned K2 with exact frozen argv and no public command-variant widening |
| Karda | native | Legacy compile/eval/cost exist but runtime and residual label are not trustworthy | P0/P1 correction or an explicit honest native profile |

No provisional profile may be executable in the registry until its exact argv, public language version, map policy, publication policy, runtime classification, and route provenance pass review.

## Atomic cell-promotion rules for the follow-on goal

Each cell promotion must be one coherent transaction containing:

- actual checked-in human source files;
- one or more accepted executable route profiles;
- exact public compile, check, eval, cost/version commands as applicable;
- parser/checker/typed-IR/backend route evidence;
- exact source, artifact-group, and map identities;
- exact canonical vector cardinality:
  - FC01: 3
  - FC03: 4
  - FC05: 5
  - native-showcase: 2
- one distinct checked-in input per vector;
- byte-identical vector inputs across all four languages for the same canonical vector;
- one cell-owned located invalid source;
- strict accept/reject/evidence-error outcomes;
- cost or honest `Uncosted`;
- separate raw/validated/double-CBOR states;
- serial, parallel, same-target, and clean-rebuild checks through the qualified driver;
- receipt publication;
- language gates, manager review, and fresh Sol review;
- manifest state and generated report update in the same accepted commit.

No combined negative, vector lending, borrowed artifact group, borrowed cost result, or test-generated source counts. A failed publication or review leaves the cell `test-only` and leaves the accepted registry unchanged.

## Attempt-budget law

Replace “per lane” with an exact definition:

- Each logical implementation work order gets one initial implementation dispatch and at most two materially different repair dispatches.
- For controller harness work, those are direct Luna implementation attempts.
- For frontend work, those are GLM implementation dispatches made by the Luna middle-manager.
- Middle-manager inspection, local verification, and read-only Sol reviews do not consume an implementation attempt.
- A repair attempt must respond to recorded evidence and change the defective design or implementation. Re-running the same candidate is not a new repair.
- Rejected worktrees are forensic evidence only unless a later work order explicitly permits review of a bounded seam.
- After three failed implementation dispatches, classify that work order `DEFERRED`. Do not weaken a gate or silently start a replacement lane with a reset budget.

## Exact stop conditions

- S-02 failure blocks L-C3, K2, and live ScriptInfo-dependent integration. It does not block independent frontend P0/P1 or pure receipt-schema work.
- A language P0 failure blocks final profiles and all future cells for that language.
- A language P1 failure blocks receipts and promotion for routes whose artifact publication it owns.
- L-C3 failure blocks CardaLog native-showcase semantic qualification. It does not claim to block or close CardaLog flagship routes.
- K2 failure blocks Karda FC01/03/05 live-route profiles.
- A route-profile failure blocks only that profile and its dependent cells. Planned profiles cannot satisfy accepted-profile gates.
- Receipt R1 failure blocks R2–R5. A later receipt-slice failure preserves earlier accepted slices but blocks receipt acceptance.
- Driver D1 failure blocks D2 and D3. D2 failure blocks all live integration and future promotion.
- `Unsupported`, non-unit success, ambiguous output, timeout, unverified cleanup, or an unbound artifact group is an evidence error and blocks the affected vector.
- Exhausted attempt budget produces `DEFERRED`.
- Do not promote any cell in this goal.
- `PREREQUISITES-PASS` requires every named prerequisite, the accepted prerequisite-profile registry, receipt, driver, D3 integration, all bounded gates, and final Sol review.
- Otherwise return `DEFERRED` with the first exact frontier per affected profile and cell.

## Final assessment

The goal is strong enough to repair. It should not be discarded. The required changes are limited to:

1. split provisional cell plans from the accepted executable registry;
2. move live identity execution after the driver;
3. define S-04 as the shared four-language route engine;
4. narrow L-C3 to CardaLog native-showcase evidence;
5. freeze nominal receipt types and full argv route profiles;
6. add the corrected dependency, attempt-budget, and stop-condition laws above.

No files were changed. No builds or tests were run; this was a read-only architecture and source review.
