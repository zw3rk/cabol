Continue the source-language identity repair programme for PasCard, AdaBasic,
CardaLog, and Karda. Carefully audit the implementations that exist at current
HEAD, determine how faithfully each public language resembles its intended
language, write a detailed evidence-backed improvement plan for each language,
then implement the highest-value additive non-breaking slices. Use four named
frontend lane subagents, one per isolated language worktree, and require each
lane manager to use gpt-5.6-luna as its implementation workhorse. Continue
autonomously through audit, planning, bounded implementation, review,
integration, and verification. Do not mark the goal complete merely because
the current tests pass or the shared residual backend works.

REPOSITORY AND AUTHORITY

- Controller cwd: /Users/angerman/Projects/zw3rk/cabol
- Controller branch: audit/2026-06-17-findings
- First inspect the actual branch, HEAD, worktree status, worktree registry,
  lane branches, and recent commits. Current executable evidence is
  authoritative over historical prose.
- Read completely before making task changes:
  - AGENTS.md / CLAUDE.md and every applicable nested instruction file
  - lode/language-family/HANDOFF-CODEX-W11-B-C.md
  - lode/language-family/GOAL-PROMPT-FOUR-LANGUAGE-IDENTITY-2026-08-08.md
  - lode/language-family/FOUR-COMPLETE-STATUS.md
  - lode/language-family/LANGUAGE-READINESS.md
  - lode/language-family/GOAL-FOUR-LANGUAGES-COMPLETE.md
  - lode/language-family/dossier/04-SHARED-COMPILER-ARCHITECTURE.md
  - lode/language-family/dossier/07-PASCARD-LANGUAGE-PLAN.md
  - lode/language-family/dossier/08-ADABASIC-LANGUAGE-PLAN.md
  - lode/language-family/dossier/09-CARDALOG-LANGUAGE-PLAN.md
  - lode/language-family/dossier/10-KARDA-LANGUAGE-PLAN.md
- Treat HANDOFF-CODEX-W11-B-C.md as historical continuity, not a claim that
  its once-uncommitted state still exists. Verify W11-B/W11-C at current HEAD
  and preserve it if already landed. Begin with make test-backend as the
  handoff requests, then run the smallest relevant lane gates.
- The frozen residual/full-WP completion record and the active source-language
  identity programme are different boundaries. The active identity programme
  remains incomplete until its anti-theater gates are genuinely met.
- Preserve all unrelated tracked and untracked user work. Never reset, clean,
  overwrite, or stage unrelated paths. Never push without explicit permission.

PRIMARY OUTCOME

Produce and execute four language-specific plans based on current code rather
than stale assumptions. For each language, the plan must identify:

1. The shipped public entry points and exact route from source bytes through
   lexer/parser, located AST, checker/resolver, language-owned typed IR,
   shared semantic kernel/CPS/backend, artifacts, evaluation, and costing.
2. Which routes are canonical, legacy, compatibility aliases, privileged
   residual scanners, exact finite specializations, or test-only/native APIs.
3. What is genuinely idiomatic to the intended language and what remains a
   backend-shaped policy DSL, magic directive, host precomputation, ignored
   source, synthetic artifact, or alternate compiler path.
4. Verified defects and limitations with severity, exact file/function/test
   citations, positive and negative reproductions, and whether the defect is
   public, native-only, legacy-only, or documentation-only.
5. Intended language boundaries and explicit non-goals. Do not demand ISO
   Pascal, unrestricted BASIC, a general on-chain Prolog runtime, or a full
   K/q clone.
6. A phased implementation plan with dependencies, exact likely files,
   proposed native surface examples, red/green tests, compatibility policy,
   cost/map/artifact gates, and a definition of done for every phase.
7. Approval boundaries. Any breaking default, removal, syntax incompatibility,
   version bump, public API break, or semantic reversal of an intentional test
   pauses for explicit user approval. Additive canonical syntax and
   characterized compatibility adapters are authorized.
8. The smallest first additive work order that materially advances language
   identity without pretending the whole plan is complete.

Do not create four speculative plans from documentation alone. Inspect and run
the current implementation first. Treat all defect lists in the 2026-08-08
goal prompt as hypotheses: mark each confirmed, already fixed, partially fixed,
misstated, or no longer applicable, with evidence.

HARD ARCHITECTURE LAW

Every canonical frontend must converge on an honest language-owned path:

  language lexer/parser
    -> located surface AST
    -> language-specific resolution/type checking
    -> PasCore | BasicCore | RelCore | ArrayCore
    -> shared typed Cardano semantic kernel
    -> shared CPS/backend
    -> UPLC + real artifacts + evaluation + measured costs

Share Cardano meanings, nominal ledger types, bounded residual builders, CPS,
UPLC, source-map machinery, and costing. Do not share away language identity,
and do not force the languages through a generic scalar policy AST. A canonical
flagship must not be selected or semantically decided by a pre-parser filename
shortcut, privileged line scanner, ignored source construct, or host oracle.
Compatibility aliases may remain only when characterized and routed into the
same checked language representation.

FOUR LANGUAGE IDENTITIES AND AUDIT QUESTIONS

PASCARD — pragmatic statically typed Wirth/Pascal contract language

- Canonical source should visibly use Wirth/Pascal structure: program/unit,
  declarations, begin/end, typed values, Pascal expressions and control flow,
  case/variant handling, functions, and bounded Pascal collections where the
  portfolio needs them.
- Cardano predicates, validator purposes, Data declarations, require/reject,
  accept, and bounded collections are intentional extensions.
- ISO completeness, pointers, I/O, objects, exceptions, unrestricted
  recursion, and a generic hyphenated policy-directive language are non-goals.
- Audit parser precedence and public routing, spans/errors, name resolution,
  nominal types and constructor resolution, definite assignment and branch
  merges, integer representation, formatter round trips, source maps,
  deterministic parallel compilation, and whether FC01/FC03/FC05 visibly use
  native Pascal rather than residual magic.
- Explicitly examine the still-open bounded-set/provenance policy, unavailable
  maps on some artifacts, fixed SignerCountAtLeast FC03, and integer-tag FC05
  ABI. Distinguish approval-gated product decisions from additive defects.

ADABASIC — case-insensitive structured BASIC contract language

- Canonical source should visibly use CONTRACT/PROGRAM, DIM, LET/CONST,
  IF/THEN/ELSE/END IF, SELECT CASE, FOR/NEXT or FOR EACH, FUNCTION,
  REM/apostrophe comments, REQUIRE, ACCEPT, and REJECT.
- Cardano nominal types and bounded execution are intentional. GOTO, implicit
  Variant semantics, floating point, runtime I/O, unbounded loops, and LINQ are
  non-goals.
- Audit case-insensitive identifiers and keywords, first-terminal and all-path
  terminal semantics, unreachable code, loop body preservation, located
  diagnostics, typed BasicCore, formatter identity, maps, public CLI routing,
  and whether FC01/FC03/FC05 traverse the normal BASIC checker.
- Explicitly distinguish the canonical compile-contract route from ordinary
  legacy compile/check/eval/cost. Default migration and legacy optional END IF
  behavior remain approval-gated unless the user approves a change.

CARDALOG — typed finite Datalog/Prolog with Mercury-style modes/determinism

- Canonical source should visibly use typed facts, predicate declarations,
  rules, goals, conjunction, finite joins, set/bag semantics, bounded
  aggregates, stratified ground negation where used, and proof/explanation
  evidence.
- Cut, dynamic databases, meta-call, cyclic terms, unbounded DFS, unsafe NAF,
  unrestricted recursion, and a general on-chain Prolog runtime are non-goals.
- Audit located Horn parsing, typed Checked/RelCore, mode and binding analysis,
  observed and declared determinism, finite bounds, source-order-independent
  planning, SCC/stratification, ground lower-stratum NAF, duplicate derivation
  policy, reference execution, proof provenance, real maps, and costs.
- Be precise: a positive stratum-0 flagship can honestly satisfy its own
  stratification requirement without pretending to exercise NAF. Distinguish
  generic planner capabilities and deferred generalization from the exact
  public FC01/FC03/FC05 finite specializations.

KARDA — restrained ASCII K/APL/q-inspired keyed-array data algebra

- Canonical source should visibly use immutable expression bindings, arrays,
  axes/shapes, projections, masks, membership, each/map, reduce, scan where
  justified, lookup/default/alignment, keyed tables, and validator equations.
- A full K/q clone, mandatory glyphs, deep tacit trains, unrestricted rank
  polymorphism, a general SQL engine, and unbounded on-chain allocation are
  non-goals.
- Audit whether the public parser has a coherent expression AST and typed Array
  IR, axis/shape/key evidence, explicit bounds and guards, live ScriptContext
  arrays rather than host-precomputed constants, fusion equivalence, duplicate
  key/malformed-cell policy, audit-normal plans, maps, serializer/CLI eval/cost,
  deterministic naming, and package hygiene.
- FC03 must visibly be membership/map/reduce; FC01/FC05 must visibly use output
  projection/filter/reduce or keyed operations. Generic SIGNER-COUNT or PAID-TO
  directives do not establish Karda identity.

ORCHESTRATION — FOUR LANE SUBAGENTS, LUNA WORKHORSE

- Maintain four named lane owners for the entire goal:
  - lane-pascard: /Users/angerman/Projects/zw3rk/cabol-pascard,
    branch family/pascard-dev, ACL src/pascard test/pascard examples/pascard
  - lane-adabasic: /Users/angerman/Projects/zw3rk/cabol-adabasic,
    branch family/adabasic-dev, ACL src/adabasic test/adabasic examples/adabasic
  - lane-cardalog: /Users/angerman/Projects/zw3rk/cabol-cardalog,
    branch family/cardalog-dev, ACL src/cardalog test/cardalog examples/cardalog
  - lane-karda: /Users/angerman/Projects/zw3rk/cabol-karda,
    branch family/karda-dev, ACL src/karda test/karda examples/karda
- Respect the active concurrency limit: rotate named owners if only three can
  be live beside the controller, but do not collapse languages or share an FE
  cwd. Inspect lag and dirty state before syncing any worktree. Never discard
  lane work.
- Controller owns src/kernel, src/backend, family harnesses, shared semantics,
  integration, merges, and status truth. Controller must not implement FE code
  in its cwd as a substitute for a stalled worker.
- Each lane subagent is a middle manager. It performs the current-code audit,
  proposes the detailed lane plan, writes a bounded work order, dispatches Luna
  in that lane worktree, waits, reviews every changed path and commit, runs
  independent tests, corrects or rejects the result, and reports evidence.
- Use gpt-5.6-luna as the implementation workhorse. Do not use GLM for these
  implementation slices. Do not confuse a collaboration-model override with
  the local Luna dispatcher.

Preferred bounded Luna dispatch:

  PATH="/etc/profiles/per-user/$USER/bin:$PATH" \
  KICKBACKS_TMUX=1 \
  timeout 1800 \
    /Users/angerman/.grok/skills/model-fleet/scripts/dispatch-copilot.sh \
      --model gpt-5.6-luna --mode impl --effort high \
      --cwd <isolated-language-worktree> --prompt-file <bounded-work-order>

Fallback only if the preferred dispatcher or its authentication fails:

  PATH="/etc/profiles/per-user/$USER/bin:$PATH" \
  KICKBACKS_TMUX=1 \
  timeout 1800 \
    /Users/angerman/.grok/skills/model-fleet/scripts/dispatch-codex.sh \
      --model gpt-5.6-luna --mode impl --effort high \
      --cwd <isolated-language-worktree> --prompt-file <bounded-work-order>

- Record dispatcher, model, mode, effort, start/end commit, exit code,
  response/meta/log paths, reviewed diff, accepted commits, tests, and residual
  dirty paths. Do not expose secrets.
- A Luna exit 0 or success message is not PASS. Only a lane manager's reviewed,
  tested commit may be integrated.
- Bound every run. Allow at most two Luna implementation attempts and at most
  3,600 seconds cumulative dispatcher wall time per work order. If Luna stalls,
  terminate it, preserve evidence, narrow the work order, retry once, then
  report a genuine blocker. Never turn retries into an unbounded job.
- Use TDD for every defect: failing negative and positive controls before or
  with the fix. Never rewrite tests to bless wrong behavior without approval.
- Make semantically focused, high-quality commits. No Co-authored-by,
  Generated-by, or other agent attribution trailers.

EXECUTION PHASES

Phase 0 — Stabilize and inventory

1. Verify current controller and all lane tips, status, lag, and existing
   commits. Preserve untracked artifacts.
2. Run make test-backend first, then current make test-pascard,
   make test-adabasic, make test-cardalog, make test-karda, and
   make test-family-portfolio as relevant. Use project timeout conventions.
3. Confirm whether the W11-B N-of-M/multipath work and W11-C cost envelopes are
   already landed. Commit only coherent existing tracked work after review;
   never recreate closed work from the old handoff.
4. Build a public-route matrix for FC01, FC03, and FC05 in all four languages.
   Record public versus direct/native artifacts and exact tests that prove each
   route. Existing green tests are evidence, not proof of language identity.

Phase 1 — Four evidence audits and detailed plans

1. Dispatch the four lane managers for read-only/current-code audits.
2. Each lane returns its eight-part plan required under PRIMARY OUTCOME,
   including exact source examples and the first bounded additive work order.
3. Controller cross-checks citations and synthesizes dependencies: substrate
   first, independent frontend slices in parallel, approval-gated work paused.
4. Keep the plan in the active goal/update-plan mechanism and existing status
   documents. Do not create extra markdown merely to narrate routine progress.

Phase 2 — Semantic-integrity slices

- Prioritize any confirmed ignored source, alternate compiler bypass, unsafe
  acceptance, terminal overwrite, rule-order-dependent meaning, host-decided
  live-context result, malformed-data acceptance, or non-deterministic artifact
  bug before adding syntax breadth.
- Each lane implements its smallest accepted additive slice through Luna, with
  red/green tests, manager review, lane suite, and focused commit.

Phase 3 — Native syntax and language-owned typed IR

- Advance recognizable Wirth/Pascal, structured BASIC, finite Horn/RelCore, and
  keyed-array expression syntax through their respective normal checked IRs.
- Preserve characterized legacy adapters. Do not switch defaults or remove
  syntax without approval.

Phase 4 — Native flagship depth

- Ensure FC01, FC03, and FC05 visibly express each language's identity and
  lower through the normal parser/checker/typed IR/shared backend path.
- Use shared fixture Data and require same-artifact positive and negative
  Eval_reference evidence. Host/reference models may check results but may not
  decide the emitted validator.

Phase 5 — Tooling, artifacts, costs, and assurance

- Finish real source-linked diagnostics/maps, formatter/explain/plan behavior,
  deterministic parallel compilation, serializer/CLI/cost paths appropriate
  to each language, bounded resource behavior, and measured cost envelopes.
- Run a fresh read-only Luna skeptic review per lane before claiming a gate.
- Update LANGUAGE-READINESS.md and FOUR-COMPLETE-STATUS.md only when executable
  evidence changes, clearly separating canonical, legacy, residual, and native
  paths.

VERIFICATION AND MERGE LAW

- After each accepted lane commit: git diff --check and make test-<lane>, plus
  focused positive/negative, parser/formatter, map, deterministic-parallel, and
  cost tests affected by the change.
- After each integration wave, run the smallest affected controller checks and
  then:

  make test-backend
  make test-pascard
  make test-adabasic
  make test-cardalog
  make test-karda
  make test-family-portfolio

- Also run documented family agreement, artifact, source-map, and cost targets
  that the changed path affects. Put long logs under the established
  implementer/SCRATCH convention. Bound heavyweight builds.
- Review worktree commits before integration. Do not merge an entire branch
  blindly, duplicate already integrated commits, or mix unrelated changes.
- Report exact commands and outcomes. If a gate is skipped, say why and name
  the smallest next useful check.

ANTI-THEATER COMPLETION GATES

The goal remains active until all are true or the user explicitly approves a
narrower boundary:

1. All four canonical flagships enter through their normal located parser and
   language-owned typed IR, without a pre-parser residual scanner deciding the
   route.
2. PasCard source is recognizably Wirth/Pascal and exercises real typed flow
   and bounded Pascal operations where claimed.
3. AdaBasic is case-insensitive structured BASIC with sound terminal/control
   flow and no discarded source bodies.
4. CardaLog uses typed facts/rules/goals with enforced modes, determinism,
   finite planning, and honest stratification; no general Prolog runtime is
   claimed.
5. Karda visibly uses typed axes/keys and array operations; backend-shaped
   SIGNER-COUNT/PAID-TO directives do not count as Karda identity.
6. Same-artifact positive and negative evaluation proves that emitted UPLC,
   not a host oracle, decides each flagship.
7. Bounds and cost behavior are explicit and measured where claimed.
8. Diagnostics and source maps identify real language constructs rather than
   synthetic whole-program locations.
9. Public versus native/direct artifacts and canonical versus legacy routes
   are explicitly distinguished in tests and status claims.
10. All relevant controller and lane suites are green, four lane-manager/Luna
    implementation records exist, and status documents match executable truth.

Start with Phase 0. Then establish the four named lane audits and produce the
detailed per-language plans before accepting implementation. Continue with the
smallest additive, non-breaking Luna work orders. Stop only at a genuine
approval boundary, an evidenced blocker after bounded retries, or completion
of every anti-theater gate.
