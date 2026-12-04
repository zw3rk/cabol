> **Dispatch status:** Historical record only; not dispatchable. This dated
> prompt preserves its original lane wording and must not be run as setup.

Implement the four-language identity repair programme for PasCard, AdaBasic,
CardaLog, and Karda. Preserve the working Cardano residual/UPLC substrate, but
make each public source language genuinely resemble its intended language.
Use four dedicated lane subagents, one per isolated FE worktree, with Copilot
Luna as the implementation workhorse inside every lane. Continue autonomously
through the additive, non-breaking phases and verification gates. Do not mark
the goal complete merely because existing suites pass or backend residuals work.

REPOSITORY AND BASELINE

- Controller cwd: /Users/angerman/Projects/zw3rk/cabol
- Controller branch at review: audit/2026-06-17-findings
- Read first:
  - AGENTS.md / CLAUDE.md and all applicable repository instructions
  - lode/language-family/HANDOFF-CODEX-W11-B-C.md
  - lode/language-family/dossier/04-SHARED-COMPILER-ARCHITECTURE.md
  - lode/language-family/dossier/07-PASCARD-LANGUAGE-PLAN.md
  - lode/language-family/dossier/08-ADABASIC-LANGUAGE-PLAN.md
  - lode/language-family/dossier/09-CARDALOG-LANGUAGE-PLAN.md
  - lode/language-family/dossier/10-KARDA-LANGUAGE-PLAN.md
  - lode/language-family/LANGUAGE-READINESS.md
  - lode/language-family/FOUR-COMPLETE-STATUS.md
- Review baselines on 2026-08-08:
  - PasCard: make test-pascard, 285/285
  - AdaBasic: make test-adabasic, 200/200
  - CardaLog: make test-cardalog, 163/163; all 8 examples compile
  - Karda: make test-karda, 199/199
- Treat those counts as historical baselines, not hard-coded expected totals.
- Existing residual and backend evidence is valuable and must remain green.
- Current completion documents overstate source-language completeness. Correct
  their wording when executable evidence changes, distinguishing residual/product
  completion from language-identity completion.

HARD ARCHITECTURE LAW

Every canonical frontend must converge on one honest path:

  language lexer/parser
    -> located surface AST
    -> language-specific resolution/type checking
    -> PasCore | BasicCore | RelCore | ArrayCore
    -> shared typed Cardano semantic kernel
    -> shared CPS/backend
    -> UPLC/artifacts/costs

Share Cardano meanings, nominal ledger types, bounded residual builders, CPS,
UPLC, artifacts, and costing. Do not share away language identity. Do not force
all four languages through a generic scalar policy AST. Privileged line scanners
may survive temporarily only as explicitly tested legacy adapters that construct
the normal language AST; they must not remain alternate public compilers.

PROCESS AND SAFETY

- Controller owns substrate under src/kernel, src/backend, family harnesses,
  shared semantics, integration gates, merges, and status truth.
- FE implementation belongs only in the corresponding isolated worktree:
  - PasCard: /Users/angerman/Projects/zw3rk/cabol-pascard
  - AdaBasic: /Users/angerman/Projects/zw3rk/cabol-adabasic
  - CardaLog: /Users/angerman/Projects/zw3rk/cabol-cardalog
  - Karda: /Users/angerman/Projects/zw3rk/cabol-karda
- Create or retain four named lane subagents, one per language. Respect the
  active concurrency limit by rotating lanes if all four cannot run at once,
  but preserve four separate lane owners and never share an FE cwd.
- Each lane subagent is a middle manager: it reads the Copilot Luna skill,
  writes a bounded work order, dispatches Luna in the lane worktree, bounds the
  run, reviews Luna's diff and commits, runs the lane suite, and reports evidence.
- Use Luna as the implementation workhorse. Do not silently replace it with
  controller-written FE code. If Luna stalls, terminate it at a bounded time,
  preserve its evidence, tighten the work order, and retry or escalate.
- TDD for every defect: failing negative and positive tests before or with fix.
- Never change tests merely to bless broken behavior. Existing questionable
  tests require explicit user approval before semantic reversal.
- One semantically focused commit per accepted work order. No Co-authored-by or
  other agent-attribution trailers. Never push without explicit permission.
- Preserve unrelated working-tree changes and untracked artifacts.
- Any breaking default, syntax removal, language-version bump, or public package
  API break requires explicit user approval. Additive canonical syntax plus
  characterized legacy compatibility is authorized.
- Long builds must have project timeouts. Do not leave unbounded jobs running.

LANE P — PASCARD: WIRTH/PASCAL IDENTITY

Identity target: a pragmatic, statically typed Wirth/Pascal contract language.
Accept/reject, validator purposes, Data declarations, Cardano predicates, and
bounded collections are intentional extensions. ISO Pascal completeness,
pointers, I/O, objects, exceptions, unrestricted recursion, and a generic
hyphenated policy DSL are non-goals.

Known evidence and defects:

- The shared backend path, Constr lowering, residual signer/N-of-M/validity/
  paid-to builders, schemas, and negative corpus are substantive.
- Pascard.compile_source currently tries Residual_sc_surface before the normal
  parser. Residual scaffolding such as program/params/purpose/accept can be
  malformed or ignored while compilation still succeeds.
- Most examples use require-eq, require-lt, require-tx-*, if-ge, end-if, and
  similar line directives rather than Pascal syntax.
- Types are mostly unresolved string metadata; constructor lookup is global;
  Menhir and RD validation differ; integers use machine int.
- var declarations implicitly bind zero, assignment is lexical binding rather
  than correct Pascal flow semantics, and unreachable terminals are weak.
- Pretty prints the directive language and emits some non-reparsable forms.
- AST spans and source maps are synthetic or absent; parser globals undermine
  deterministic parallel compilation.

PasCard work-order sequence:

P1. Residual route integrity and normal AST entry
  - Add red tests for malformed/ignored program, params, purpose, accept, block
    comments, explicit purpose propagation, and unreachable terminal code.
  - Add ordinary AST nodes for signer, N-of-M, validity, and paid-to predicates.
  - Lower them through existing residual builders; do not clone backend logic.
  - Preserve old require-tx-* spellings as compatibility aliases constructing
    the same AST.
  - Remove the pre-parser public dispatch only after FC01/FC03 observational
    equivalence and all legacy characterization tests are green.

P2. Canonical Wirth scalar grammar and formatter
  - Canonical single-validator form: program Name; begin ... end.
  - Add Pascal operators, if/then/else, case/of, compound statements, calls,
    const, typed var, typed functions, and a Pascal-shaped require/reject form.
  - Make formatter parse-pretty-parse structurally idempotent.
  - Port FC01 vesting, FC03 N-of-M, FC05 vault, payload case, and one minting
    example to recognizable Pascal. Keep legacy fixtures clearly labelled.

P3. Resolver, typed PasCore, and flow semantics
  - Scoped local symbol tables; no mutable parser-global semantic state.
  - Reject duplicate and case-folded duplicate names and ambiguous constructors.
  - Resolve constructors from the scrutinee type.
  - Add primitive and nominal Cardano types, Z.t integers, typed functions,
    immutable parameters, real definite assignment, branch merges, case
    exhaustiveness, and unreachable-code diagnostics.
  - Stable PASC-E... codes and primary source spans.

P4. Contract boundary and Data types
  - Add the minimal unit/target/interface/implementation form additively.
  - Add typed Data records/variants, schema locks, field projection, validator
    purpose signatures, decode-once entry handling, and artifact metadata.
  - Wrong tag/arity/schema must reject observably.

P5. Bounded Pascal collections and audit closure
  - Add bounded set/list types and for-in-do without unrestricted while/recursion.
  - Connect parsed source to the existing fixed/recursive residual folds.
  - FC03 must visibly perform a bounded Pascal operation, not call a magic
    signer-count directive.
  - Add real source maps, formatter goldens, parser fuzzing, and parallel
    determinism tests. Propose RD/legacy retirement; do not execute removal
    without approval.

PasCard lane gate after every order: git diff --check; make test-pascard;
canonical + legacy example compile; host/reference versus Eval_reference
differential cases; exact changed paths and commit reported to controller.

LANE A — ADABASIC: STRUCTURED BASIC IDENTITY

Identity target: a case-insensitive, structured BASIC contract language in the
classic/QB/VB family, with Cardano nominal types and bounded execution. DIM,
LET/CONST, IF/END IF, SELECT CASE, FOR/NEXT, FUNCTION, REM/apostrophe comments,
REQUIRE, ACCEPT, and REJECT are intentional. GOTO, implicit Variant semantics,
floating point, runtime I/O, unbounded loops, and LINQ are non-goals.

Known semantic defects take priority over feature work:

- Later ACCEPT/REJECT statements can overwrite an earlier terminal.
- Some FOR and continuation paths implicitly accept without explicit ACCEPT.
- FOR EACH ... IN SC.OUTPUTS parses a body and discards it.
- Residual constructs bypass the normal parser/type checker.
- END IF is optional despite the language plan requiring it.
- Keywords and identifiers are not consistently case-insensitive.
- The large line scanner, weak types, machine integers, synthetic maps, and
  backend-shaped RESIDUAL/MAP_SUM vocabulary dilute BASIC identity.

AdaBasic work-order sequence:

A1. Semantic integrity
  - Red tests for terminal overwrite, statements after terminal, missing
    terminal on all paths, implicit FOR acceptance, and ignored output-loop body.
  - Preserve the first reachable terminal and diagnose unreachable statements.
  - Require explicit ACCEPT/REJECT on every completed validator path.
  - Reject unsupported loop bodies until real lowering exists.
  - Make END IF mandatory only after obtaining approval to change tests that
    intentionally encode optional END IF; meanwhile diagnose/deprecate clearly.

A2. Located, case-insensitive BASIC syntax
  - Split syntax AST/tokenizer/parser/formatter out of the monolithic surface.
  - Case-fold keywords and identifiers while preserving original spelling.
  - Add filename/line/column spans, underscore continuation, Z.t integers, and
    stable ABAS-E... diagnostics.
  - Formatter emits BASIC SELECT CASE, not COBOL EVALUATE.

A3. Contract envelope and typed BasicCore
  - Add canonical CONTRACT/TARGET/validator declarations and typed parameters
    additively; retain PROGRAM as documented single-validator sugar.
  - Add Integer, Boolean, Bytes, PosixTime, nominal hashes/credentials, typed
    Data records/enums, bounded collections, definite assignment, branch merges,
    and typed function returns.

A4. Normal typed residual path
  - Represent Cardano context operations as typed BASIC intrinsics in BasicCore.
  - Remove early residual scanner dispatch only after alias parity is green.
  - Implement body-aware bounded iteration over outputs; never silently ignore
    source bodies.
  - Port FC01, FC03, and FC05 through parse -> BasicCore -> lower.

A5. Tooling and depth
  - Add coded REQUIRE diagnostics, reference-vs-UPLC differential tests, real
    source maps, canonical formatter goldens, and checked explain output.
  - Add only language depth justified by the portfolio; LINQ stays deferred.

AdaBasic lane gate after every order: git diff --check; make test-adabasic;
positive/negative control-flow cases; canonical + legacy examples; differential
Eval_reference evidence; exact changed paths and commit reported.

LANE C — CARDALOG: TYPED FINITE RELATIONAL IDENTITY

Identity target: typed finite Datalog/Prolog syntax with Mercury-style modes and
determinism. Facts, rules, goals, conjunction, finite joins, set/bag semantics,
stratified ground negation, bounded aggregates, and proof/explanation trees are
first-class. Cut, dynamic databases, meta-call, cyclic terms, unbounded DFS,
unsafe NAF, unrestricted recursion, and a general on-chain Prolog runtime are
non-goals.

Known evidence and defects:

- RelCore, finite facts, host explanation, mode/determinism helpers, bounded
  residual folds, joins, aggregates, NAF stand-in, and Eval_reference tests are
  useful substrate.
- The public surface is mostly FACT/THRESHOLD/PREDICATE/COLUMN/FORBID plus a
  unary, single-body Horn subset.
- Non-threshold :- goal. forms parse but are ignored by compilation.
- Multiple rules/directives silently use last-wins behavior.
- Unsafe surface rules can derive an empty relation instead of diagnosing.
- check_mode accepts negated variables bound by any positive goal while the
  executor uses source order; behavior can disagree.
- NAF saturation is rule-order-dependent and is not a real stratum scheduler.
- Surface rules are labelled SemiDet while determinism enforcement is skipped.
- Portfolio tx_* facts often use an early Residual_sc_surface path rather than
  normal typed extensional relations.

CardaLog work-order sequence:

C1. Semantic integrity before richer syntax
  - Add red tests for ignored goals, duplicate/conflicting directives, multiple
    rule selection, unsafe rules, determinism violations, source-order-sensitive
    negation, and cycles through negation.
  - Reject unsupported goals loudly; reject conflicting last-wins constructs.
  - Unsafe rules must be diagnostics, never empty relations.
  - Run the determinism checker for every surface rule.
  - Make binding analysis and actual evaluation scheduling agree.

C2. Located Horn parser and typed declarations
  - Add a single located lexer/parser for typed terms, variables, facts,
    predicate declarations, rules, goals, conjunctions, comparisons, and ground
    not/1 or canonical negation syntax.
  - Add pred declarations with in/out modes and det/semidet/multi/nondet.
  - Preserve familiar Prolog punctuation and lower-snake-case names.
  - Keep uppercase directives only as explicit legacy translations.

C3. Typed RelCore and finite planner
  - Typed relation schemas, set/bag identity, stable transaction row identity.
  - Per-goal binding-state analysis, duplicate-derivation checks, join planning
    constrained by modes, explicit cardinality bounds, and source spans.
  - Build a predicate dependency graph and SCC/stratification pass. Reject cycles
    through negation. Execution order must not change declarative meaning.
  - Keep host evaluation as a reference interpreter, never a hidden on-chain
    decision oracle.

C4. Typed Cardano extensional relations and residual lowering
  - Expose signatory, input, reference_input, output, mint, validity, and
    purpose-specific ScriptContext relations through the normal AST/RelCore path.
  - First lower non-recursive positive rules and finite joins, then bounded
    count/sum/value_sum/all/any, then completed-lower-stratum ground negation.
  - Optional bounded closure comes only after cost evidence.
  - Proof terms/witnesses explain an executed plan but never bypass validation.

C5. Native portfolio and audit tooling
  - Port recovery vault, role authorization, FC03 N-of-M, and one transaction
    state relation using recognizable facts/rules/goals.
  - Add plan/explain goldens, real source maps, reference-vs-UPLC differentials,
    bounds, and measured costs. Do not claim a multi-stratum on-chain engine
    until it exists and is tested.

CardaLog lane gate after every order: git diff --check; make test-cardalog; all
examples compile; safety/mode/determinism/stratification negatives; reference
interpreter versus Eval_reference; exact changed paths and commit reported.

LANE K — KARDA: KEYED-ARRAY RELATIONAL DATA ALGEBRA IDENTITY

Identity target: a restrained, ASCII, K/APL/q-inspired keyed-array language in
which transactions are tables, Values are sparse keyed vectors, and validators
are equations. Arrays, axes, shapes, masks, map/each, reduce, scan, lookup,
alignment, keyed tables, and audit-normal expansion are first-class. A full K or
q clone, mandatory glyphs, deep tacit trains, unrestricted rank polymorphism, a
general SQL engine, and unbounded on-chain allocation are non-goals.

Known evidence and defects:

- Array_core contains genuine map/filter/reduce, stable grouping, sparse Value,
  options, residual fusion, scans, Constr rows, projections, recursive folds,
  measured pluc paths, and useful anti-theater tests.
- The public .karda surface is split between a TABLE/ROW/THRESHOLD language and
  a heuristic signer/validity/paid-to directive language.
- There is no coherent AST for bindings, each, reductions, scan, masks, tx table
  projections, lookup/default/alignment, or composed validator equations.
- The normal table compiler does not use ScriptContext; the vector route wraps
  generic residual predicates without representing arrays.
- Array_core is primarily an OCaml helper library, not a typed Array IR with
  axes, shapes, key evidence, bounds, plans, spans, and costs.
- Some APIs host-precompute grouping/join/projection before compiling constants.
- lookup is first-duplicate-wins; malformed cells may be dropped; SUM can select
  the last column implicitly; source maps are synthetic or absent.

Karda work-order sequence:

K1. Identity characterization and unified syntax wedge
  - Characterize every legacy directive and residual behavior first.
  - Add red parse/pretty tests for immutable name: expression bindings,
    tx.outputs/tx.signatories projections, membership, each/map, +/ &/ |/,
    scan, masks, where, lookup/default/align, and require["..."] expression.
  - Add one located lexer/parser/AST and eliminate heuristic routing for the new
    grammar. Do not start with joins.

K2. Typed axes, shapes, keys, and reference evaluator
  - Named axes: output, signer, asset, and declared row.
  - Scalar/array distinction, rank/shape, reduction-axis elimination, mask
    preservation, membership result shape, and explicit alignment.
  - Unique keyed construction or explicit group/combine; Option/default lookup.
  - Static/dynamic bound propagation and visible runtime guards.
  - A pure host reference evaluator for algebraic and differential tests.

K3. Typed Array IR lowering into existing residual kernels
  - Signer membership vector -> boolean-to-int each -> sum reduction for FC03.
  - Output address/value projection -> credential each -> address mask ->
    filter/value reduction for FC01/FC05.
  - Scalar validity constraints in the same plan.
  - No host precomputation of live ScriptContext collections.
  - Preserve existing cost envelopes and fused/unfused equivalence.

K4. Native portfolio
  - FC03 N-of-M using visible membership/map/reduce.
  - FC01/FC05 using visible tx output projection/filter/reduce.
  - Treasury payout using keyed rows, Value, group/lookup/covers.
  - One small scan example whose semantics justify scan.
  - Legacy directive examples remain explicitly labelled during migration.

K5. Audit-normal form, plans, maps, and hardening
  - Add karda audit-normalize FILE and karda plan FILE.
  - Show inferred axes/shapes, key/default policy, bounds/guards, pre/post-fusion
    operations, materializations, symbolic cost, and measured UPLC cost.
  - Produce real source-linked maps and deterministic golden output.
  - Replace silent malformed-cell drops and first-match duplicate lookup with
    located diagnostics or explicit policies.
  - Propose package API cleanup and legacy default switch; do not perform a
    breaking switch without approval.

Karda lane gate after every order: git diff --check; make test-karda; typed axis
and key negatives; reference/fused/unfused/UPLC differential cases; cost bounds;
exact changed paths and commit reported.

CROSS-LANGUAGE WAVES AND MERGE ORDER

Wave 0: audit and preservation
  - Inspect controller and all worktree heads, branches, dirty state, and lag.
  - Preserve or stabilize the W11-B/C work already described in the handoff.
  - Establish characterization tests for every legacy path before migration.
  - Record exact baseline commands/results. Do not manufacture fixed test counts.

Wave 1: four independent semantic-integrity slices
  - PasCard P1 residual bypass integrity.
  - AdaBasic A1 terminal/control-flow integrity.
  - CardaLog C1 rule/goal/mode/determinism integrity.
  - Karda K1 characterization plus the smallest unified syntax AST wedge.
  - Run lanes in parallel subject to available slots; review and merge only PASS.

Wave 2: canonical located syntax
  - PasCard Wirth grammar; AdaBasic case-insensitive parser; CardaLog Horn parser;
    Karda expression parser.
  - Additive syntax only. Preserve documented legacy adapters.

Wave 3: language-owned typed IR
  - PasCore, BasicCore, RelCore planner, and Array IR.
  - Controller supplies only genuinely shared Cardano/kernel gaps requested by
    lanes, with backend TDD and all affected lane regressions.

Wave 4: native flagship lowering
  - Every language implements FC01/FC03/FC05 in a form visibly native to that
    language and through its normal typed pipeline.
  - Use the same fixture vectors and require accept/reject observational parity.

Wave 5: portfolio, tooling, artifacts, and costs
  - Canonical examples, formatters/explain/plan, real source maps, schema locks,
    blueprint/manifests where applicable, and measured cost envelopes.
  - Update readiness/status truth and distinguish legacy/residual/native paths.

Wave 6: skeptic review and compatibility proposal
  - Fresh Luna read-only review per lane, plus controller cross-language review.
  - Run grammar identity checks, negative corpora, differential evaluation,
    deterministic parallel compilation, source-map checks, and costs.
  - Present explicit proposals for any legacy removal/default switch/API break.
    Pause for user approval before executing those breaking changes.

CONTROLLER VERIFICATION AFTER EVERY MERGE WAVE

Run the smallest affected checks first, then the full relevant matrix:

  make test-backend
  make test-pascard
  make test-adabasic
  make test-cardalog
  make test-karda
  make test-family-portfolio

Also run any available family agreement, artifact, source-map, and cost targets
documented by the repository. Store long verification logs under the established
implementer/SCRATCH convention. Use project timeout wrappers for heavy work.

ANTI-THEATER COMPLETION GATES

The goal is not complete until all of the following are true or explicitly
approved as narrowed by the user:

1. All four canonical flagships enter through the normal language parser and
   language-owned typed IR; no early residual scanner decides their route.
2. PasCard flagship source is recognizably Wirth/Pascal.
3. AdaBasic is case-insensitive structured BASIC with sound terminal/control
   flow and no discarded bodies.
4. CardaLog flagships use typed facts/rules/goals with enforced modes,
   determinism, finite planning, and honest stratification.
5. Karda flagships visibly use typed axes, projections, masks, map/reduce or
   keyed operations; generic SIGNER-COUNT/PAID-TO directives do not count.
6. Same-artifact positive and negative Eval_reference tests prove decisions are
   residual rather than host-decided.
7. Bounds and cost behavior are explicit; measured costs exist where claimed.
8. Source diagnostics and source maps identify real clauses, not synthetic
   whole-program locations.
9. Legacy syntax is characterized and honestly labelled. No breaking removal or
   default switch occurs without explicit approval.
10. All controller and four lane suites are green; status/readiness documents
    match executable reality; no unrelated changes are mixed into commits.

Start now with Wave 0, then dispatch the four Wave-1 lane subagents using Luna.
Maintain an evidence-backed plan and keep progressing until the completion gates
are satisfied or a genuine approval boundary/blocker requires user input.
