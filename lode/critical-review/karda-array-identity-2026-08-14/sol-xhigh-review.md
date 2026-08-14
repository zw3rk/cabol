## Karda audit verdict

Block Karda promotion. The current implementation still has three public languages behind one entry point:

1. Exact FC01/FC03/FC05 graph recognition.
2. A privileged line scanner for signer/value directives.
3. The deprecated TABLE/ROW/SCHEMA dialect.

It does not yet provide a generic canonical array route. The approved array-language decision therefore remains unimplemented.

I made no source changes, commits, pushes, or deployments.

### 1. Baseline and drift proof

Facts:

- Controller: `audit/2026-06-17-findings` at `14512b7ab91e9261d899180385b71b755b47170e`.
- Karda lane: `family/karda-dev` at `6c34d334298109ba795a053aaafd3842770f02dd`.
- The lane is dirty: 394 inserted/deleted lines across `flagship_envelope.ml`, `syntax.ml`, `syntax.mli`, and `test_k1_serializer.ml`. No active ZCode/GLM process owns that dirt.
- `timeout 1200 nix develop -c make test-karda` passed all 19 test executables. The emitted totals sum to 440 cases, not the documented 403.
- The approved decision requires TABLE/ROW/SCHEMA rejection and a real array route ([goal](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/GOAL-FOUR-LANGUAGE-COMPLETE-CONTRACT-COVERAGE-BEFORE-OPTIMIZATION-2026-08-14.goal:26)).
- The installed interface still describes and exports the table surface and host table APIs ([karda.mli](/Users/angerman/Projects/zw3rk/cabol/src/karda/karda.mli:1)).
- Readiness still calls the exact-policy implementation “done” and generic K/q a non-goal ([LANGUAGE-READINESS.md](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/LANGUAGE-READINESS.md:34)). That statement is superseded by the approved goal.

The dirty Karda lane is a hard pre-dispatch stop. Its owner must first identify and resolve those changes. Do not clean, reset, overwrite, or absorb them into this repair.

### 2. Actual route inventory

| Input | Current route | Finding |
|---|---|---|
| Canonical FC01 | `Syntax.parse → Semantic_specialization.classify → Fc01_live` | Exact policy route; specialization input required |
| Canonical FC03 | `Syntax.parse → classify → Fc03_live` | Exact six-statement graph |
| Canonical FC05 | `Syntax.parse → classify → Fc05_live` | Exact policy route; specialization input required |
| Other valid canonical array program | `Typed.check_program → KARD-E2213` | No generic lowering |
| Malformed canonical input | Directive scanner, then TABLE parser | Parse errors can be masked by fallback |
| SIGNER/PAID-TO directives | Line scanner → `Residual_sc_pred` | Privileged compatibility route, not parser/typed Array IR |
| TABLE/ROW/SCHEMA | `Surface.parse → Array_core` | Deprecated route remains public |
| Direct package API | `Table`, `Array_core`, exact FC modules | Installed/public through Dune |

The decisive code is [surface.ml](/Users/angerman/Projects/zw3rk/cabol/src/karda/surface.ml:1165): classification calls `Semantic_specialization`, unsupported canonical programs fail at lines 1257–1264, and parse failures fall through to directives and tables at lines 1265–1285.

`Array_ir.lower` is also FC03-specific. It calls `Typed.validate_checked_plan`, then demands bindings named `authorized`, `signed`, `votes`, `count`, and `enough` ([array_ir.ml](/Users/angerman/Projects/zw3rk/cabol/src/karda/array_ir.ml:119)).

### 3. Breaking tabular removal

Recommendation:

- Add token-aware tabular detection to the normal located parser.
- Reserve `KARD-E1900` for this migration.
- Use one message:

  `tabular syntax is not Karda; TABLE, ROW, SCHEMA, table constraints, and SUM(column) belong to possible future CardaSQL work`

- Detect `TABLE`, `ROW`, `SCHEMA`, `THRESHOLD`, `CONSTRAINT`, tabular `ASSERT`, and `SUM(column)`.
- Ignore occurrences inside comments and strings.
- Never fall through after this diagnostic.
- Preserve source span and exact file path.
- On CLI failure, create no output. Preserve existing UPLC/map sentinels. The current CLI already delays and atomically renames paired outputs ([karda_main.ml](/Users/angerman/Projects/zw3rk/cabol/src/karda/karda_main.ml:125)).

Dormant table code and old fixtures may remain as private migration material. They must be unreachable from installed library and CLI routes.

### 4. Public API decision

Add `surface.mli`. There is none now, so every definition in `surface.ml` is exposed.

The public API should contain only structured canonical entry points, for example:

```ocaml
val compile_canonical :
  path:string ->
  string ->
  (Cabol_backend.Compile.compile_outcome, error) result
```

Recommendations:

- Hide raw legacy `Surface.parse` and `Surface.compile`.
- Remove `Karda.Table` and `Karda.Array_core` from [karda.mli](/Users/angerman/Projects/zw3rk/cabol/src/karda/karda.mli:75).
- Make `table` and the current mixed table/array `array_core` private in [dune](/Users/angerman/Projects/zw3rk/cabol/src/karda/dune:5). Later expose a narrow, table-free array library if one is needed.
- Keep `Syntax`, `Typed`, `Array_ir`, and the canonical `Surface` API public.
- Remove `Array_ir.For_testing` from the installed interface or move it to a test-only library.
- Stop re-exporting exact FC modules from the facade. Their frozen tests may remain as internal reference tests.

### 5. Directive compatibility

The signer/value directives are not the approved tabular break. Removing their default behavior would be a second breaking default migration, which the goal does not authorize ([goal](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/GOAL-FOUR-LANGUAGE-COMPLETE-CONTRACT-COVERAGE-BEFORE-OPTIMIZATION-2026-08-14.goal:61)).

Therefore:

- Retain them temporarily as a clearly tagged compatibility route.
- Never count them as Karda L1–L4, native syntax, or canonical examples.
- Ensure canonical parse/type errors never fall into the directive scanner.
- Add a strict `compile_canonical` library route now.
- A later change that makes directives opt-in through `--compat-directives` needs separate user approval.

### 6. Smallest honest generic lowering

Implement:

```text
Syntax.parse
  → Typed.check_program with a bounded public array schema
  → Array_ir.lower_program
  → operator-driven Array_backend lowering
  → shared CPS/backend
```

Required properties:

- `Array_ir.lower_program` traverses arbitrary checked bindings and terminal `require`.
- It must not call `validate_checked_plan`.
- It must not depend on binding names, exact statement counts, or order beyond data dependencies.
- It must not import `Semantic_specialization` or any `Fc01/Fc03/Fc05_*` module.
- Every unsupported operator returns a located diagnostic. It never changes route.
- Use a generic public schema with the existing eight-signer cap. Do not inherit the unbounded default schema.
- Preserve node spans through backend sites and source maps.

The first supported dynamic operator closure can be:

- string/integer constants and arrays;
- `tx.signatories`;
- references and lets;
- vector membership;
- Boolean-to-integer each;
- sum;
- scalar `>=`;
- `require`.

Implement each operator as a semantic descriptor. The backend may fuse the resulting membership/map/sum/threshold graph into the shared bounded signer fragment. Fusion must inspect `Array_ir.node` structure and operands, not source names or a complete policy template. The existing shared fragment already provides live bounded signatories, duplicate-safe authorized counting, and real map sites ([residual_sc_fragment.mli](/Users/angerman/Projects/zw3rk/cabol/src/backend/residual_sc_fragment.mli:133)).

A literal `[2; 3; 5] → +/ → >=` is only a low-level residual smoke. It is not an acceptable public showcase because constant folding could make it theatrical.

### 7. Public array showcase

Use a checked-in, live-context source that the exact FC03 classifier does not accept:

```k
auth: ["alice"; "bob"; "carol"]
present: auth in tx.signatories
votes: int' present
total: +/ votes
quorum: 2
allow: total >= quorum
require["two authorized signers required"] allow
```

This is recognizably K/APL-shaped, uses dynamic `ScriptContext` input, renames every historical FC03 binding, and introduces a referenced `quorum` binding.

Required mutations:

- `alice,bob` accepts.
- `alice` rejects.
- `alice,alice` does not inflate the count.
- `alice,mallory` rejects.
- A ninth runtime signer fails closed.
- Changing `quorum: 2` to `quorum: 3` changes the outcome.
- Changing `auth` changes the outcome without changing compiler code.
- Renaming bindings and adding an irrelevant well-typed binding does not change semantics.

Malformed mates:

```k
total: +/
```

must give a located parse error, and:

```k
votes: int' auth
```

must give a located type error. Neither may reach directives/tables or modify artifacts.

### 8. TDD and frozen controls

Commit the RED tests before implementation. Freeze their source bytes and expected diagnostics.

The control set must cover:

- Every removed tabular keyword, lowercase variants, mixed table forms, and false positives in comments/strings.
- One exact `KARD-E1900` diagnostic and span policy.
- No-artifact and preserved-sentinel behavior.
- Malformed canonical input cannot fall back.
- The generic showcase and all runtime mutations above.
- Renamed bindings, extra bindings, threshold references, and legal forward references.
- A forbidden-dependency guard against `Semantic_specialization` and `Fc*` use by the generic route.
- Same retained artifact used for accept and reject inputs.
- Residual live signatory operations in emitted UPLC.
- Real map sites for membership, each, reduction, threshold, and `require`.
- Serial/parallel byte identity.
- Bounds zero through eight and ninth-element rejection.

Do not weaken these controls after implementation. A changed expectation requires a separate manager finding.

### 9. Old-test migration boundary

Authorized changes:

- Convert former positive TABLE/SCHEMA tests into exact `KARD-E1900` migration tests.
- Move six tabular examples into an inventoried deprecated-fixture directory.
- Move the four directive examples into compatibility fixtures.
- Keep old residual kernel tests only as private substrate tests. Label them “legacy/private”; do not count them as Karda surface coverage.
- Keep exact FC01/03/05 tests as frozen regression/reference evidence. They do not prove the generic route.
- Change `examples/karda/*.karda` so the glob contains only current canonical array examples.

Do not rebrand old table tests as CardaSQL tests. CardaSQL is out of scope.

### 10. Stages, ACL, gates, and stop conditions

1. **P0 — census and RED controls**
   - Record lane base/dirt.
   - Freeze route, migration, malformed, mutation, map, and atomicity controls.
   - Stop if tests do not fail for the intended missing behavior.

2. **P1 — public removal**
   - Add `surface.mli`.
   - Add `KARD-E1900`.
   - Remove tabular public reachability.
   - Preserve directive compatibility.
   - Stop if any public TABLE source compiles or canonical parse error falls back.

3. **P2 — generic IR route**
   - Add `lower_program` and operator backend descriptors.
   - Stop on exact-policy imports, direct AST construction, host-result precomputation, or unbounded live arrays.

4. **P3 — dynamic showcase**
   - Add valid source, malformed mate, live vectors, maps, and deterministic artifact evidence.
   - Stop unless the same artifact gives both accept and reject outcomes.

5. **P4 — controller-owned truth repair**
   - Update family contracts, parity registry, HTML, readiness, and coverage.
   - Obtain a fresh Sol xhigh review before any Karda cell promotion.

GLM ACL:

```text
src/karda/**
test/karda/**
examples/karda/**
```

Controller-owned follow-up paths such as `Makefile`, `docs/family-site/**`, `examples/family/**`, `test/family/**`, and `lode/**` are outside the lane ACL.

Verification:

```bash
timeout 1200 nix develop -c make test-karda
timeout 1200 nix develop -c make test-karda-examples
timeout 1200 nix develop -c dune build @test/karda/runtest --force
git diff --check
```

### 11. Coverage and documentation conflicts

The current claims must not survive unchanged:

- `LANGUAGE-READINESS.md` says Karda is done and has 403 tests plus ten examples ([lines 34–43](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/LANGUAGE-READINESS.md:34)). The current suite passed 440 cases, but case count is not language coverage.
- `FOUR-COMPLETE-STATUS.md` repeats the exact-specialization closure ([line 33](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/FOUR-COMPLETE-STATUS.md:33)).
- The public site identifies Karda as TABLE/ROW/THRESHOLD ([karda.html](/Users/angerman/Projects/zw3rk/cabol/docs/family-site/karda.html:23), [index.html](/Users/angerman/Projects/zw3rk/cabol/docs/family-site/index.html:90)).
- The parity registry labels directive files as canonical FC01/03/05 sources ([JSON](/Users/angerman/Projects/zw3rk/cabol/test/family/language_sample_parity.json:864)).
- Its native showcase and `native-syntax=covered` evidence point to `schema_constraint.karda` ([JSON](/Users/angerman/Projects/zw3rk/cabol/test/family/language_sample_parity.json:997)).
- Current family Karda ports are TABLE or directive sources, not normal canonical array programs.

Until P4 finishes:

- TABLE-shaped FC00 is L0.
- Directive FC01/03/05 files are compatibility evidence only.
- Do not promote any Karda cell.
- Do not claim “10 examples” as current Karda examples.

### 12. Paste-ready Luna middle-manager work order

```text
You are the Luna middle-manager for the Karda public-array repair.

Read completely:
- ~/.config/ai/AGENTS.md
- repository CLAUDE.md
- ~/.grok/skills/glm-lane/SKILL.md
- its middle-manager protocol and work-order template
- lode/language-family/GOAL-FOUR-LANGUAGE-COMPLETE-CONTRACT-COVERAGE-BEFORE-OPTIMIZATION-2026-08-14.goal

You manage and review. You do not implement Karda frontend code. Actual
implementation must be performed by GLM in:

  /Users/angerman/Projects/zw3rk/cabol-karda
  branch family/karda-dev

ACL for GLM:
  src/karda/**
  test/karda/**
  examples/karda/**

Never edit outside this ACL. Never push. Never add attribution trailers.

PRE-DISPATCH HARD STOP:
The lane was observed dirty at 6c34d334 with tracked modifications in:
- src/karda/flagship_envelope.ml
- src/karda/syntax.ml
- src/karda/syntax.mli
- test/karda/test_k1_serializer.ml

Record fresh status, HEAD, processes, and diffstat. If unexplained tracked dirt
remains, stop and report it. Do not reset, clean, stash, overwrite, commit, or
incorporate it.

Once clean and ownership is resolved, capture a fresh KARD_BASE. Freeze a
bounded GLM work order implementing:

1. RED migration and route controls first.
2. Stable located KARD-E1900 rejection for TABLE/ROW/SCHEMA/table
   THRESHOLD/CONSTRAINT/ASSERT/SUM(column), with no fallback and no artifacts.
3. surface.mli and removal of public tabular Table/Array_core reachability.
4. Directive syntax retained only as labelled compatibility evidence; do not
   change default directive behavior without new user approval.
5. Generic route:
     Syntax.parse
       -> Typed.check_program under bounded public array schema
       -> Array_ir.lower_program
       -> operator-driven shared backend
   It must not use Semantic_specialization, Fc01/Fc03/Fc05 exact dispatch,
   filename/comment routing, direct AST construction, or host answers.
6. First dynamic operator closure:
   constants/arrays, tx.signatories, references/lets, membership, int each,
   sum, >=, require.
7. Checked-in showcase:

     auth: ["alice"; "bob"; "carol"]
     present: auth in tx.signatories
     votes: int' present
     total: +/ votes
     quorum: 2
     allow: total >= quorum
     require["two authorized signers required"] allow

8. Malformed parse and typed mates, live accept/reject mutations, duplicate
   handling, ninth-signer rejection, source maps, sentinel atomicity, and
   serial/parallel determinism.
9. Move old table examples to deprecated test fixtures and directive examples
   to compatibility fixtures. Do not call either current Karda examples.
10. Make small semantic commits. Commit RED controls separately from the fix.

Dispatch actual GLM with the skill scripts:

  KARD_CWD=/Users/angerman/Projects/zw3rk/cabol-karda
  KARD_BASE=$(git -C "$KARD_CWD" rev-parse HEAD)
  KARD_LOG_ROOT=$(mktemp -d /tmp/cabol-karda-array.XXXXXX)
  KARD_WO="$KARD_CWD/.glm-wo/WO-KARDA-PUBLIC-ARRAY.md"

  bash ~/.grok/skills/glm-lane/scripts/glm-dispatch.sh \
    --cwd "$KARD_CWD" \
    --lane karda-public-array \
    --wo "$KARD_WO" \
    --logdir "$KARD_LOG_ROOT"

  bash ~/.grok/skills/glm-lane/scripts/glm-wait.sh \
    --meta "$KARD_LOG_ROOT/karda-public-array.meta.env" \
    --timeout 1800

If wait times out, verify the exact PID and command from the generated metadata
before terminating only that GLM process. Do not leave it running unbounded.

Prepare the review dossier without its tail-only test wrapper:

  bash ~/.grok/skills/glm-lane/scripts/glm-review-prep.sh \
    --cwd "$KARD_CWD" \
    --base "$KARD_BASE" \
    --log "$KARD_LOG_ROOT/karda-public-array.log" \
    --out "$KARD_LOG_ROOT/review.md"

Inspect the complete GLM log, all commits, full diff, status, and ACL. Confirm
there are no attribution trailers and no edits outside the ACL.

Run independent gates with live logs:

  set -o pipefail
  timeout 1200 nix develop -c make test-karda \
    2>&1 | tee "$KARD_LOG_ROOT/test-karda.log"
  timeout 1200 nix develop -c make test-karda-examples \
    2>&1 | tee "$KARD_LOG_ROOT/test-karda-examples.log"
  git -C "$KARD_CWD" diff --check "$KARD_BASE..HEAD"

Reject the result if:
- TABLE syntax still compiles publicly;
- malformed canonical syntax reaches a fallback;
- the generic route imports Semantic_specialization or Fc* dispatch;
- lowering depends on exact names/count/order;
- the public showcase is host-constant or fixture-only;
- accept/reject do not use the same artifact;
- real source-map sites are absent;
- any ACL path is violated;
- tests were weakened instead of migrated under the approved break.

You may issue at most two materially different GLM repair orders. After that,
stop with an evidence-backed handover.

Report:
- base and final tip;
- commits;
- ACL verdict;
- exact commands and outcomes;
- controls satisfied or missing;
- remaining controller-owned documentation/registry work;
- whether the lane is ready for integration.

Do not claim Karda promotion. Final acceptance requires controller integration
and a fresh Sol xhigh read-only review.
```
