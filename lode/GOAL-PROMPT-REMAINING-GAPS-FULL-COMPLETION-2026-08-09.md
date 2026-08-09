Drive CABOL, its four-language family, the shared Cardano compiler substrate,
and Blaster from the current bounded milestones to an evidence-backed full
completion of every active, known product residual. Use four logical language
lane subagents with gpt-5.6-luna as their implementation workhorse, rotating
them through the available concurrency slots. Continue autonomously through
audit, TDD, implementation, independent review, integration, reproducibility,
and documentation. Never push or deploy.

Do not interpret “full completion” as ISO Pascal, a complete BASIC dialect, a
general Prolog/Datalog engine, a full K/q/SQL clone, an LSP for every language,
or proof of all imaginable Cardano programs. It means that every live gap in
the declared CABOL/language-family/Blaster product scope has one of these
evidence-backed terminal states:

1. implemented, independently reviewed, integrated, and verified;
2. superseded by a stronger implemented result;
3. demonstrated to be outside the declared product scope and recorded as an
   explicit non-goal; or
4. accepted by the user as a specific architectural exclusion or permanent
   limitation after concrete evidence and a written recommendation.

“Deferred”, “follow-on”, “approval-gated”, “hard”, “tests already pass”, and
“24/24” are not completion states by themselves. Never erase or relabel an
open item merely to make the ledger green. If an approval-gated decision is the
last blocker, present one consolidated decision packet and wait for the user.


REPOSITORY, BRANCH, AND HISTORICAL STARTING POINT

- Controller repository: /Users/angerman/Projects/zw3rk/cabol
- Expected controller branch: audit/2026-06-17-findings
- At goal start, record `BASE=$(git rev-parse HEAD)` and verify the actual
  branch, status, worktrees, ancestry, remotes, and applicable instructions.
- Never assume the hashes or counts in this prompt are still current.
- Historical checkpoint on 2026-08-09:
  - bounded four-language identity close: `06930f24`
  - backend: 102 tests (46 legacy + 36 source-map decoder + 20 residual-SC)
  - PasCard: 430; AdaBasic: 408; CardaLog: 439; Karda: 403
  - family portfolio: 13; native identity: 4; all language examples green
  - branch had no configured Git remote and was far ahead of local `master`
  - controller tracked tree was clean, but roughly 232 untracked entries and
    47 registered worktrees existed. These are user/project evidence, not
    disposable clutter.
- Re-audit all of that. Preserve every unrelated tracked or untracked file.
  Never use destructive clean/reset/checkout, broad deletion, or worktree
  pruning. Never add a remote, push, force-push, merge to the repository's
  default branch, tag a release, or delete/archive worktrees without explicit
  user authorization.


READ FIRST AND ESTABLISH THE LIVE TRUTH

Read completely before dispatching or editing:

- AGENTS.md, CLAUDE.md, and every applicable nested project instruction
- lode/STATE_OF_PLAY-2026-08-07.md
- lode/STATE.md
- lode/GAPS.md
- lode/ROADMAP.md
- lode/BLASTER_NEXT.md
- lode/BLASTER_STATUS.json and lode/BLASTER_STATUS.md
- lode/BLASTER_CORPUS_WRITEUP.md
- lode/HANDOFF-BLASTER-CODEX-2026-08-08.md
- lode/GOAL-PROMPT-WAVE11C-CEK-TRACE.md
- lode/language-family/HANDOFF-CODEX-W11-B-C.md
- lode/language-family/GOAL-LANGUAGES-AMBITIOUS.md
- lode/language-family/GOAL-PROGRAMME-FULL.md
- lode/language-family/GOAL-FOUR-LANGUAGES-COMPLETE.md
- lode/language-family/GOAL-PROMPT-FOUR-LANGUAGE-IDENTITY-2026-08-08.md
- lode/language-family/LANGUAGE-READINESS.md
- lode/language-family/FOUR-COMPLETE-STATUS.md
- the four language dossier plans under lode/language-family/dossier/
- the current Makefile help and relevant test/build scripts
- relevant recent history and all evidence dossiers named by the live status
  documents

Do not reread historical prose as current fact. Cross-check it against HEAD,
the machine registries, tests, current artifacts, and source. Keep frozen
historical evidence frozen; append current truth rather than rewriting old
counts or claims.


PHASE 0 — CONSOLIDATION, CENSUS, AND FINITE SCOPE FREEZE

Before feature work or heavyweight Lean/Lake work:

1. Audit the controller and every relevant language/formal worktree:
   path, branch, HEAD, base, ahead/behind relationship, dirty paths, untracked
   paths, active processes, and ownership. Prove there are no overlapping
   implementation worktrees before creating new ones.
2. Run lightweight source/history inspection and the smallest safe baseline
   tests. Do not start with a full heavyweight matrix.
3. Build one deduplicated active residual ledger. Prefer extending an existing
   authoritative status file; create at most one unified
   `lode/FULL-COMPLETION-STATUS.md` only if no existing file can honestly serve
   as the cross-programme ledger. Avoid documentation proliferation.
4. For every item found in GAPS, ROADMAP, BLASTER_NEXT, the four-language
   readiness/status files, TODO/FIXME markers, failing/skipped tests, and
   current implementation audits, record:
   - stable ID and owner;
   - exact current evidence;
   - classification: active product gap, superseded, explicit non-goal,
     approval-gated, architecture-locked, or future category;
   - dependencies and smallest red/green acceptance seam;
   - verification command and completion evidence;
   - whether a user decision is required.
5. Deduplicate stale historical entries. Never classify an item as superseded
   or non-goal without source/test evidence and a reviewer agreeing with the
   classification.
6. Freeze an ordered execution plan with at most one controller substrate lane
   and the four logical FE lanes. Respect the actual concurrency limit; rotate
   work rather than sharing a cwd.
7. Make a small, semantically meaningful consolidation commit only if tracked
   status truth needed correction. Do not commit unrelated untracked evidence.

The residual ledger is the controlling completion checklist. Any newly found
in-scope defect is added to it, not ignored because it was absent from this
prompt.


IMPLEMENTATION AND REVIEW LAW

- The controller owns only shared substrate (`src/kernel`, `src/backend`),
  family harnesses, formal/Blaster orchestration, integration gates, and status
  truth.
- Frontend implementation belongs only in the corresponding isolated worktree:
  - PasCard: /Users/angerman/Projects/zw3rk/cabol-pascard
  - AdaBasic: /Users/angerman/Projects/zw3rk/cabol-adabasic
  - CardaLog: /Users/angerman/Projects/zw3rk/cabol-cardalog
  - Karda: /Users/angerman/Projects/zw3rk/cabol-karda
- Maintain four named FE middle-manager subagents, one per language. A manager
  writes a bounded WORK ORDER, dispatches gpt-5.6-luna in that lane's isolated
  worktree, waits under a wall-clock bound, inspects the complete diff/commit
  and dispatcher evidence, runs the lane gate itself, obtains a fresh skeptical
  review, and reports only independently accepted commits.
- Luna is the implementation workhorse for FE work. If the usual GLM/zcode
  route fails or is unavailable, use the repository's Copilot/model-fleet Luna
  dispatcher rather than moving FE implementation into the controller. Bound
  retries and record the failure. Never put two implementers in one cwd.
- Use Luna similarly for substantial substrate/formal implementation through a
  separate isolated worktree and manager. Use fresh read-only Sol high/xhigh or
  another independent reviewer for architecture and acceptance; reviewers do
  not implement the code they approve.
- The repository's checked-in lane scripts and applicable skills are
  authoritative for exact dispatch mechanics. Revalidate tool/model names and
  authentication instead of assuming them.
- TDD is mandatory for defects: add a failing negative and a positive control
  before or with the fix. Do not weaken, delete, or rewrite tests to bless wrong
  behavior without explicit user approval.
- Prefer small work orders and semantically focused commits. No
  `Co-authored-by`, `Generated-by`, `Assisted-by`, or similar agent trailers.
- Run `git diff --check`, inspect the entire diff, verify the allowed-path ACL,
  and check commit ancestry before every integration. Merge/cherry-pick only
  reviewed commits; preserve unrelated state.
- Never claim success from a dispatcher exit code or self-report.
- Every heavyweight Lean/Lake/SMT/build command has a hard wall-clock timeout
  through project wrappers. Record command, elapsed time, result, and log. Do
  not hide progress behind `tail`; do not rerun unchanged hangs; kill only
  processes proven to belong to the exact failed invocation.
- Every roughly 50 accepted commits, and at final closure, perform an in-depth
  cleared-context review of the integrated tree.


WORKSTREAM L — FOUR-LANGUAGE PRODUCT COMPLETION

The bounded identity milestone is already closed. Preserve it. The next work is
product coherence and removal of the explicitly recorded follow-ons, without
turning any frontend into a generic policy DSL.

L-P — PasCard

Current known boundary to revalidate:

- v2 is opt-in through `--language-version 2` and Spending-only.
- v2 owns canonical FC01/FC03 through the located Pascal-shaped parser and
  typed PasCore.
- FC05 remains on the default-v1 located Menhir -> typed PasCore ->
  RecoveryVault/shared-backend route, with integer Claim/Cancel teaching ABI.
- Default-v2 migration is approval-gated; ISO/general-purpose Pascal is a
  non-goal.

Required completion slice:

1. Port canonical FC05 to the v2 normal located parser and typed PasCore using a
   Pascal-native typed action/redeemer representation and honest Claim/Cancel
   dispatch. Do not host-select the branch or clone backend semantics.
2. Put FC01, FC03, and FC05 on one coherent v2 public artifact/eval/cost/map
   contract while retaining characterized v1 compatibility.
3. Add same-retained-artifact positive/negative branch tests, schema/tag/arity
   negatives, source-map assertions, parallel determinism, and exact size/cost
   envelopes. Rejecting PluC paths remain explicitly `Uncosted` when the tool
   cannot honestly meter failures.
4. Add at least one non-flagship native Pascal contract and parser/property
   tests that defeat exact-template recognition.
5. Prepare a measured default-v2 migration proposal. Do not switch the default
   or remove v1 without explicit user approval.

L-A — AdaBasic

Current known boundary to revalidate:

- canonical FC01/FC03/FC05 use `compile-contract` through located,
  case-insensitive BASIC -> Basic_check -> typed BasicCore.
- ordinary `compile/check/eval/cost` still name the characterized legacy
  PROGRAM route.
- canonical-default migration and mandatory `END IF` are approval-gated.

Required completion slice:

1. Define and implement one coherent public command/artifact contract for
   canonical compile, check, format, explain, eval, cost, and source maps.
   Legacy PROGRAM behavior must remain explicitly selectable and tested during
   migration; command names must not silently select a different compiler.
2. Ensure all three flagships and at least one non-flagship structured BASIC
   contract traverse the same located/type-checked path, with real maps,
   same-artifact +/- evaluation, deterministic parallel compilation, and
   measured envelopes.
3. Add grammar/property/fuzz tests for case folding, block structure, terminal
   flow, nested IF/SELECT/FOR, continuation, comments, and diagnostics.
4. Prepare one compatibility packet for canonical-default selection and
   mandatory `END IF`, including exact affected tests/examples and a staged
   migration recommendation. Do not make either breaking change without user
   approval.

L-C — CardaLog

Current known boundary to revalidate:

- bounded finite specialization is canonical only through explicit
  `compile --flagship fc01|fc03|fc05`.
- no-flag migration is approval-gated.
- map-filename policy does not yet consistently carry the actual input name.
- a general on-chain stratified Datalog/Prolog runtime is a non-goal.

Required completion slice:

1. Make compile/check/format/plan/explain/eval/cost/map operations share one
   typed finite relational pipeline and artifact contract. Fix source-map
   filename/provenance to use the actual input and test CLI/direct equivalence.
2. Ensure the three flagships and at least one non-flagship native relation
   programme exercise real facts/rules/goals, finite planning, mode,
   determinism, stratification, and bounded aggregation rather than template
   recognition or a host oracle.
3. Add property/fuzz and metamorphic tests for variable renaming, fact/rule
   ordering where declaratively valid, unsafe negation, duplicate policies,
   bounds, plan determinism, and reference-vs-UPLC behavior.
4. Prepare the no-flag canonical migration proposal with compatibility impact.
   Do not switch defaults without explicit user approval.

L-K — Karda

Current known boundary to revalidate:

- FC01/FC03/FC05 use exact typed-array specializations; FC05 is the largest
  family artifact (historically 116,903 pretty / 75,383 compact / 38,334 map).
- exact source maps require opt-in `--map-output`.
- serializer and truthful live-context CLI eval/cost are missing.
- compilation-local package naming/global-state cleanup and package API cleanup
  remain open; legacy-default migration is approval-gated.
- generic K/q/SQL is a non-goal.

Required completion slice:

1. Add a deterministic public serializer and a coherent compile/check/
   normalize/plan/eval/cost/map interface. CLI eval/cost must consume explicit
   live ScriptContext/redeemer fixtures or retained artifacts, never a host
   precomputed decision.
2. Remove compilation-global package/name state from the canonical path and
   prove reentrancy plus parallel determinism.
3. Clean the public package API additively, with explicit typed axes/shapes,
   bounds, key/default policies, and stable diagnostics.
4. Reduce FC05 artifact and execution cost without weakening semantics or the
   source-map gate. Measure before/after and retain a regression ceiling. If a
   reduction is not possible, document the measured lower-bound causes rather
   than inventing a win.
5. Add at least one non-flagship native array programme plus property/
   differential tests for projection, mask, membership, map/reduce, lookup,
   duplicate/default policies, fusion equivalence, bounds, and malformed data.
6. Prepare a legacy-default migration proposal. Do not switch it without user
   approval.

L-X — Cross-language public contract

1. Define a small uniform capability matrix for compile, check, format or
   normalize, explain or plan, eval, cost, source maps, artifact manifests,
   diagnostics, and language-version/default selection. Uniform does not mean
   identical syntax or erasing language-specific concepts.
2. All four canonical flagships must enter the normal located parser and
   language-owned typed IR, then the shared typed Cardano kernel/backend.
3. Add cross-language semantic fixture agreement only where meanings genuinely
   coincide. Require same-artifact accept/reject, real maps, schema locks,
   deterministic output, declared bounds, and measured costs.
4. Add non-flagship native portfolio coverage and fuzz/property/metamorphic
   tests sufficient to rule out exact-example/template special casing.
5. Keep LSPs and general-purpose language completeness explicitly outside this
   completion goal unless the user expands scope.


WORKSTREAM S — SHARED CARDANO SUBSTRATE AND ARTIFACT HONESTY

Re-audit and close these known residuals through controller-owned TDD:

1. Exact inner validity-range arity. The straightforward historical guard was
   reverted because it grew compact A4g-S1 from 49,860 to 51,111 beyond the
   fixed 50,000 ceiling. Implement an exact fail-closed arity check while
   preserving that ceiling through sharing, decode-once structure, or a
   smaller encoding. Add malformed short/long plus valid controls and all six
   legacy byte-stability checks. Do not weaken the ceiling without explicit
   user approval.
2. Complete the bounded V3 ScriptContext/TxInfo decode required by the declared
   canonical portfolio across all supported script purposes and multi-input/
   richer-field cases. Keep typed field decoding branch-local where that is the
   honest architecture, but make tag/arity/schema failures observable and
   source-located. Do not claim arbitrary future ledger-schema completeness.
3. Make artifact bundles coherent and deterministic: UPLC, compact/flat/CBOR
   forms where supported, manifest/schema, source map, language/version, input
   provenance, and measured cost evidence must refer to the same retained
   artifact.
4. Improve rejecting-path cost reporting only if PluC or another accepted
   evaluator supplies honest failing-path measurements. Otherwise standardize
   an explicit `Uncosted` result and test that no success-path estimate is
   relabelled as reject cost.
5. Add differential, malformed-Data, bound, source-map decode, and concurrency
   tests for every shared change. Re-run all affected language suites after
   each substrate merge.


WORKSTREAM B — BLASTER FORMAL AND OPERATIONAL COMPLETION

Preserve the current claim boundary while advancing it:

- `productClosed` is historically 24/24 under anti-fake-close. This is process
  and exploit closure, not semantic-fidelity certification.
- Wave-11A typed Option checker and Wave-11B committed-root extractor are
  PASS-scoped utilities only.
- UniversalLift is 6/7; bank-09 is trusted-digest-only.
- bank-09 free leaf is hard-deferred-by-proof.
- H1/symbolic CEK is deferred, not falsified.
- There is no Lane C, complete semantic certificate, or `.prop`/`.exec` bridge.

Do not reopen measured no-go residual-strengthening experiments for bank-04,
bank-05, ctf-02, bank-06, or other architecture-locked cases merely by raising
timeouts. A retry requires a materially different cutpoint/algorithm and a
reviewed hypothesis.

B0. Resource wrapper R0

- Red/green the fatal pre-first-observation cleanup failure from Wave-10R.
- Remove the empty identity wildcard, rediscover descendants throughout every
  TERM/KILL/verification phase, handle escaped process groups and exceptions,
  and treat unverifiable liveness as failure.
- Prove cleanup using exact launched identities without killing unrelated
  Lean/Lake processes. Do not run H1 until this wrapper passes independent
  review and its bounded negative matrix.

B1. Wave-9 frontier 3 — genuine structured CEK trace

- Execute `lode/GOAL-PROMPT-WAVE11C-CEK-TRACE.md` as the authoritative bounded
  subgoal, updated only for live HEAD/path facts.
- Instrument the actual pinned specialized CEK/preparation path; emit a
  complete-within-declared-scope, invocation-local, normalized structured raw
  trace and deterministic artifact from the exact generated bank-09 product.
- No handwritten bank answers, post-hoc pretty-print parsing, expected-root
  oracle, omitted error/fallback branches, global mixed trace state, or
  attacker-controlled commitment.
- Reproduce canonical bytes from a second clean generation and preserve exact
  source/dependency/product provenance.
- Frontier-3 PASS alone does not claim Lane C, CEK soundness, H1, free-leaf
  Halt, `.prop = .exec`, or UniversalLift 7/7.

B2. Semantic connection and Lane C

- Only after independently accepted frontiers 1–3, define and review the exact
  mapping from genuine CEK trace semantics to the accepted typed decision-DAG
  vocabulary. Reject opaque or dropped operations.
- Construct Lane C as a real semantic/congruence certificate for the exact
  bank-09 3-input/2-output boundary and actual product artifact.
- Add mutation, provenance, root-dependency, axiom-accounting, determinism,
  option-value, and `.prop`/`.exec` bridge negatives. No pure ACCEPT, empty
  residual, trusted expected root in untrusted input, model-leaf theater, or
  Isolation-A gutting.
- Keep operational trace evidence, normalization, checker acceptance, and
  formal semantic theorem claims separately named and machine recorded.

B3. H1, UniversalLift 7/7, and free-leaf boundary

- Attempt proof-carrying symbolic CEK/H1 only after B0 and B1/B2 prerequisites
  pass, under a fresh architecture work order, fixed command/time budget, and
  the project timeout wrappers.
- Profile and split the bank-09 final UniversalLift closure instead of rerunning
  the unchanged 307/308 hang. A 7/7 claim requires a fresh reproducible olean,
  receipt, provenance, and clean bounded rebuild.
- Reopen free-leaf only with a materially different residualization cutpoint or
  algorithm reviewed in advance. Never equate the product-side composed bridge
  with free-leaf Halt.
- If the reviewed architecture shows UL 7/7 or free-leaf proof is not a
  reasonable product requirement, prepare a precise permanent-exclusion packet
  for user approval. Until approved, keep the ledger open and the 6/7/trusted-
  digest/hard-deferred labels unchanged.

B4. Formal status truth

- Keep machine registries, receipts, dossiers, corpus write-up, STATE, GAPS,
  ROADMAP, and BLASTER_NEXT synchronized with executable facts.
- `make test-blaster-status` must remain green throughout, but 24/24 alone never
  closes semantic hardening.
- Preserve anti-fake-close, vacuity, drift, provenance, reproducibility, and
  axiom allowlist gates. A timeout or extractor rejection is not automatically
  a mathematical falsification.


ORDERED EXECUTION WAVES

Wave 0 — live audit and consolidation
  - Complete Phase 0, freeze the ledger and dependency graph, run small
    baselines, and establish recoverable commits.

Wave 1 — safest non-breaking product gaps
  - Four FE managers audit and take the smallest red/green slice for PasCard
    v2 FC05, AdaBasic command coherence, CardaLog map provenance, and Karda
    serializer/reentrancy.
  - In a rotated slot, a substrate/formal manager red/greens Blaster wrapper R0.
  - Review and integrate one slice at a time; do not batch unrelated lanes.

Wave 2 — coherent language public routes
  - Finish each language's canonical artifact/eval/cost/map route, native
    non-flagship example, and deterministic/property gates.
  - Integrate controller substrate requests only when shared semantics are
    genuinely required by more than one language.

Wave 3 — shared decode, validity arity, and artifact contract
  - Close the exact arity/size conflict and declared V3 decode coverage.
  - Run the full language-family matrix after each substrate merge.

Wave 4 — Blaster frontier 3
  - Execute the bounded Wave-11C prompt through Luna implementation managers
    and fresh independent reviewers. Keep its strict budgets and claim limits.

Wave 5 — Blaster semantic certificate and remaining formal boundary
  - If prerequisites pass, implement Lane C, then the reviewed H1/UL path.
  - Do not spend heavy-build budget on unchanged architecture-locked hangs.

Wave 6 — consolidated compatibility decisions
  - Present one evidence packet for PasCard default v2, AdaBasic canonical
    default and mandatory END IF, CardaLog no-flag canonical route, Karda
    legacy-default migration, and any public API removal/change.
  - Include old/new commands, compatibility window, affected files/tests,
    migration tooling, measured risks, and recommendation.
  - Pause before executing any breaking choice. After approval, implement via
    TDD and rerun every affected gate.

Wave 7 — clean-checkout qualification and fresh skepticism
  - Create a non-destructive local clean checkout/worktree at the integrated
    commit. Use Nix and Makefile entry points; do not rely on controller-only
    untracked files, caches, sibling worktrees, or undeclared environment.
  - Run the complete bounded verification matrix and reproduce key artifacts,
    maps, costs, machine registries, and formal receipts.
  - Use fresh cleared-context reviewers: one per language, one shared-substrate
    review, one Blaster claim-boundary review, and one integration/release
    review. Rotate within available slots.
  - Repair every accepted finding or record an explicit user-approved terminal
    classification in the ledger.


VERIFICATION DISCIPLINE

Discover and prefer current Makefile targets. At minimum, as applicable:

  make test-backend
  make test-pascard
  make test-adabasic
  make test-cardalog
  make test-karda
  make test-family-portfolio
  make test-blaster-status

Also run all current native-identity, examples, artifact, source-map, CLI,
formatter/normalizer, property/fuzz, agreement, cost, and formal-evidence gates
found during Phase 0. Use `nix develop -c make <target>` where the shell is not
already activated. Use `scripts/run_lake_timeout.sh` and
`BLASTER_LAKE_TIMEOUT_SECONDS` for every Lean/Lake path. Record exact commands,
exit statuses, durations for heavyweight runs, and log/receipt paths.

Run the smallest affected test first, then its lane suite, then cross-language
or formal status, and only then the complete matrix. Never manufacture fixed
test totals; report discovered totals. Any skipped/flaky/unavailable gate stays
visible with the smallest next action.


APPROVAL STOPS

Explicit user approval is required before:

- changing a default language version or canonical command route;
- removing legacy syntax, an adapter, or a public package API;
- making mandatory syntax that breaks accepted inputs, including AdaBasic
  `END IF`;
- weakening/changing hard cost or size ceilings;
- changing tests to endorse a semantic reversal;
- accepting an architecture-locked formal gap as a permanent product
  exclusion;
- adding a Git remote, pushing, force-pushing, merging into the default branch,
  tagging/releasing, publishing artifacts, deleting/pruning worktrees, or
  removing untracked evidence.

Continue all independent non-breaking work while preparing an approval packet.
Do not mark the goal complete while an unasked approval decision remains.


ANTI-THEATER FULL-COMPLETION GATES

The goal is complete only when all of these are true:

1. The active residual ledger has no unexplained active, deferred,
   approval-gated, or architecture-locked item. Every non-implemented terminal
   item has explicit user acceptance.
2. The controller tracked tree is clean at the final commit. Every remaining
   untracked path and registered worktree is inventoried and preserved; nothing
   depends on accidental controller dirt.
3. All four canonical language routes use their intended located syntax and
   language-owned typed IR, then the shared kernel/backend. No privileged
   scanner, template match, host precompute, or host decision oracle decides a
   claimed canonical contract.
4. PasCard v2 coherently owns FC01/FC03/FC05; AdaBasic has one honest public
   command/artifact contract; CardaLog has actual-input source-map provenance;
   Karda has serializer, live-fixture eval/cost, reentrant compilation, and an
   honest package API.
5. Each language has non-flagship native programmes plus negative,
   property/fuzz/metamorphic, parallel determinism, and reference-vs-UPLC
   evidence sufficient to reject exact-fixture special casing.
6. Same retained artifacts drive positive and negative evaluation, source maps,
   schemas/manifests, sizes, and costs. Reject costs are measured or explicitly
   Uncosted, never fabricated.
7. Exact validity-range inner arity fails closed without weakening the approved
   size ceiling, and declared V3 ScriptContext coverage has malformed/bounded/
   multi-input tests.
8. Blaster keeps 24/24 anti-fake-close and additionally has an accepted genuine
   structured CEK trace, semantic connection/Lane C for the claimed boundary,
   and an honest terminal decision for H1, UL 7/7, and free-leaf. PASS-scoped
   utilities are never inflated into semantic certification.
9. All affected and full verification matrices pass from a clean local checkout
   using declared Nix/Make entry points and bounded formal runners.
10. Fresh skeptical reviews pass; frozen history remains frozen; current status
    documents and machine registries exactly match executable evidence.
11. Progress is captured in small, high-quality commits with no attribution
    trailers, no unrelated changes, and no upstream push.


FINAL DELIVERABLE

When all gates are satisfied, provide a concise final report containing:

- final commit and clean-checkout identity;
- residual ledger totals by terminal classification and links to the ledger;
- per-language canonical route, native portfolio, exact test totals, artifact
  sizes, execution costs, and compatibility outcome;
- shared substrate coverage and exact size/arity evidence;
- Blaster product, trace, semantic certificate, UniversalLift, free-leaf, H1,
  and axiom/provenance claim boundaries;
- exact verification commands and outcomes;
- independent reviewer verdicts;
- preserved untracked/worktree inventory;
- anything explicitly approved as a permanent non-goal or limitation; and
- confirmation that nothing was pushed, published, deleted, or destructively
  cleaned.

Start with Phase 0 now. Do not declare completion merely because the historical
four-language matrix is green, Blaster says 24/24, a Luna dispatcher reports
success, or a difficult item is relabelled deferred. Keep going until the live
ledger and every anti-theater gate are genuinely closed or a required user
approval is the sole remaining boundary.
