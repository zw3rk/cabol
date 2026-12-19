# CABOL agent instructions

Shared defaults: ~/.config/ai/AGENTS.md. AGENTS.md points to this file.
The user approved this Build/Harden policy on 2026-10-12.

## Execution policy

- Default to BUILD: get the requested behavior running through a real public
  route. Use the optional iterate-fast skill when useful.
- For BUILD, this policy replaces older controller/frontend prohibitions,
  mandatory GLM/ZCode offloads, provider ladders, per-artifact red approval,
  per-commit full suites, review clocks, and frozen workflow/receipt ceremonies.
  Goal files retain technical outcomes and explicit semantic requirements.
- The active author may edit any task-relevant frontend, substrate, tests, or
  examples authorized by the user. Give concurrent writers isolated task
  worktrees and clear ownership; never share one writable checkout.
- Delegate coherent batches and keep authors through fixes. Use the available
  session model unless the current task names a provider. Record actual reviewer
  identity; never silently substitute for an explicitly requested reviewer.
- Prove one authentic end-to-end contract through a shared seam before
  multiplying it across languages or corpus cells. Preserve language idioms and
  the user's selected syntax.
- Run focused checks for changed behavior. Use broad checks once on an integrated
  batch when warranted; reuse unchanged evidence. Report/comment-only fixes do
  not reopen executable qualification.
- Repair fixture metadata, mocks, selectors, build setup and cleanup directly
  when expected behavior is preserved. Never weaken semantic, rejection,
  timeout, or cleanup assertions to hide a defect.
- Put unrelated findings in the existing backlog. Do not invent a new census,
  ledger, approval packet, or workflow to finish a bounded feature.
- HARDEN starts on an explicit audit, release, proof-qualification, or readiness
  task. Freeze agreed behavior then, independently review consequential compiler,
  contract and security behavior, and run the full relevant integrated gates.
  **Living-tree hygiene**: Git history and release/archive tags
  (`archive/v0.1.0-closed-world`, `v0.1.0`, …) are the archive of record.
  Delete superseded `.goal`/`.plan` files, review dossiers, retired compiler
  routes, and historical battery logs from `HEAD` once their decisions are
  folded into code, tests, or `lode/ARCHITECTURE.md`.
- Ask before changing a user-selected public language contract unless the task
  authorizes that change. Private refactors need no separate approval. Do not
  push, publish, or deploy without authorization.

## Compiler and language invariants

- CABOL is Cardano Business Oriented Language: follow COBOL in spirit and compile
  to UPLC. The OCaml pipeline is source → parser/AST → CPS → compile_from_cps →
  UPLC with uplc.map. Preserve the single lowering path and backend diagnostics.
- Produce precise, actionable parser/compiler errors with source locations.
  Keep the source map consistent with generated UPLC.
- Expose applicable UPLC builtins through the language. Use established
  libraries for cryptography instead of inventing incompatible semantics.
- Preserve Plutus V3 SPENDING, MINTING, CERTIFYING, REWARDING, VOTING, and
  PROPOSING semantics, including purpose-specific ScriptInfo and rejection rules.
- Preserve shipped map lookup/iteration, Constr matching/Data destructuring,
  and signature/BLS builtin semantics when changing their paths.
- Check consequential behavior at value level through authentic production
  seams. Source-text matches, synthetic dictionaries, reconstructed outputs,
  stale artifacts, and setup failures do not establish runtime correctness.
- Keep accept/reject behavior distinct from corpus status. HOLD can mean an
  unchanged rejection; a recorded gap is not shipped capability. Prepared
  artifacts are not completed proofs.
- **Blaster defect-detection formulation (Safety-Invariant Falsification)**:
  When using Blaster to expose defects in smart contracts (such as the 24
  Invariant0 CTF/Bank benchmarks), formulate the theorem as the **intended
  security invariant** that *should* hold (`∀ ctx, Accepts(ctx) → Safe(ctx)`),
  NOT as a hand-encoded universal exploit proof (`∀ ctx, Attack(ctx) → Accepts(ctx)`).
  Blaster falsifies the safety invariant on a defective contract by synthesizing
  a concrete counterexample transaction `ctx*` (`Accepts(ctx*) ∧ ¬Safe(ctx*)`),
  which avoids fixed-fuel universal quantification blowups over unbounded
  `Value`/`Mint` maps, can be independently replayed on real `pluc` /
  `Eval_reference`, and flips cleanly from `Falsified` to `Valid` once the
  contract bug is fixed.
- Measure on-chain optimization in execution CPU/memory units with the relevant
  evaluator/cost model. Compiler/tool latency is a separate metric. Follow the
  shared measure-before-optimization policy and report comparable results.

## Language-family open-world & authentic-lineage invariants

- **User-approved seven-language charter (v0.8.0):** CABOL, PasCard,
  AdaBasic, CardaLog, Karda, uplC (`.upc`), and CardaQL (`.upql`).
  **Only CardaQL permits SQL syntax.** CardaQL is the statically bounded
  SQL-92 dialect targeting `CARDANO_UPLC_V3`; SQL remains forbidden in
  every other frontend. This supersedes the earlier five-language freeze.

- **Compositional compilers, NOT closed-world policy recognizers**: PasCard,
  AdaBasic, CardaLog, and Karda are general-purpose (statically bounded) smart
  contract compilers over the shared `cabol.kernel` + `compile_from_cps`
  (`Backend_input.No_fields`) substrate. Do NOT implement new contract support
  by pattern-matching fixed policy shapes or adding bespoke single-contract
  recognizers. User-defined Plutus Data schemas (arbitrary `Constr` tags/arities,
  nested records/variants, `Option`/`Maybe`, `List`, `Map`, and bare primitive
  datums/redeemers), local bindings, helper functions/rules, and compositional
  expressions must lower generally.
- **Open schemas and expressions; static termination bounds**: Lifting the
  closed-world recognizer ceiling means arbitrary user types and compositional
  control/data flow — NOT unbounded runtime divergence. Loops, folds, and
  relational strata must remain statically terminating (structural folds over
  ledger lists/maps, bounded `FOR` ranges, Tarjan-stratified Horn rules with no
  cycles through negation).
- **Strict historical lineage per frontend (SQL only in CardaQL)**:
  - **CardaQL (`.upql`) — SQL-92**: Read-only virtual ledger relations,
    `CREATE TYPE` / `CREATE VARIANT`, `CREATE VALIDATOR ... AS ASSERT`,
    non-recursive `WITH`, `SELECT`, bounded joins and structural aggregates.
    Nullable values require total predicates and explicit defaults.
  - **uplC (`.upc`) — ISO C99/C11**: C declarations and bounded on-chain
    control flow; no SQL or cross-paradigm syntax.
  - **CABOL (`.cabol`) — COBOL-85**: Divisions, `PIC`/`USAGE`, `REDEFINES`,
    `PERFORM`, `EVALUATE`.
  - **PasCard (`.pascard`) — Wirthian Pascal**: `program`/`unit`, `const`,
    `type` (records, enums, variant records), `var`, `function`/`procedure`,
    `:=`, `begin ... end`, `if ... then ... else`, `case ... of`, bounded
    `for ... in ... do`. Repeals `LD-P1` ("closed-world recognizer"). No C
    syntax or hyphenated directive DSLs.
  - **AdaBasic (`.abas`) — Structured BASIC (QuickBASIC / Classic VB)**:
    Case-insensitive `CONTRACT`/`FUNCTION`/`SUB`, `TYPE ... END TYPE`, `ENUM`,
    `CONST`, `DIM ... AS`, `LET`, `IF ... THEN ... ELSE ... END IF`,
    `SELECT CASE ... END SELECT`, `FOR ... NEXT`, `FOR EACH ... NEXT` with
    lowered loop bodies. Permanently ban VB.NET LINQ (`FROM ... WHERE ... SELECT`)
    and SQL clauses.
  - **CardaLog (`.clog`) — Prolog**: Authentic Edinburgh/ISO Prolog Horn clauses
    (`head(...) :- body.`), facts, user-defined functors/compound terms for
    datums and redeemers, unification (`=`), arithmetic (`is`, `>=`, `=<`,
    `=:=`, `=\=`), disjunction (`;`), and stratified `\+` with static
    mode/determinism checks. Preserve UTXO list multiplicity (index-tagged
    `tx_output/2` or bag semantics) so identical outputs are never silently
    deduplicated. No imperative blocks, no uppercase `FACT`/`THRESHOLD` DSL,
    and no unbounded runtime backtracking/cuts (`!`).
  - **Karda (`.karda`) — Pure APL/K (Arthur Whitney K3/K4, NEVER SQL or `q`)**:
    Terse vector/dictionary algebra over Struct-of-Arrays (SoA) ledger columns
    using K verbs (`+ - * % & | < > = ~ ! @ . ? # _ , ^ $`), adverbs
    (`/` over/fold, `\` scan, `'` each), and `{[x;y] ...}` lambdas.
    **Hard ban on SQL and `q`/kSQL English query words**: reject `SELECT`,
    `FROM`, `WHERE` (including infix `LIST where MASK` — use K monadic `&`
    indices `xs @ & mask` or mask multiplication `+/ xs * mask`), `BY`,
    `GROUP`, `ORDER`, `JOIN`, `TABLE`, `ROW`, and `SCHEMA`.

## Relevant context and commands

Read only what the active slice needs:

- USAGE.md and make help: invocations, flags, runtime paths, and targets.
- lode/STATE.md: living feature/status snapshot; verify affected rows against
  the tree. Dated snapshots and early implementation stages are historical.
- lode/GAPS.md, lode/ROADMAP.md, lode/DEBT.md: relevant open work and backlog.
- Latest applicable lode/SESSION-*.md: continuity for resumed work.
- lode/ARCHITECTURE.md and lode/SUBSTRATE_OVERVIEW.md: shared boundaries and
  substrate reuse; lode/language-family/: the active language contract.
- lode/BLASTER_STATUS.{json,md}, lode/BLASTER_NEXT.md, and
  lode/BLASTER_CORPUS_WRITEUP.md: proof/product claims and affected fixtures.
- Git history and archive tags are the record for superseded dossiers and
  retired routes; do not re-add verbatim review archives to the living tree.

Prefer nix develop -c make <target>. Use the relevant lane target for focused
checks. Full gates belong to an integrated assurance milestone, not every edit.
Keep USAGE and existing status/handoff current when behavior or commands change;
avoid duplicating per-commit history in status files.

## Bounded builds and resource use

- Serialize heavyweight builds/full campaign gates when the host is contended.
  Use explicit small Dune job limits, normally -j 1, and sequential OUnit runners.
  Independent edits and read-only work may continue in parallel.
- Preserve interrupted/contended timings as inconclusive. Rerun the smallest
  affected check when useful; never weaken assertions for scheduling.
- Always bound lake/Lean commands with existing wrappers:
  - BLASTER_LAKE_TIMEOUT_SECONDS=1200 scripts/run_blaster_manifest.sh <workdir>
  - scripts/run_lake_timeout.sh 900 -- lake build CabolBlaster.Theorems
  - scripts/run_lake_timeout.sh 600 -- lake env lean CabolBlaster/Foo.lean
- Keep live progress with tee or line-buffered logs. Reassess a job with no
  progress for about 10–15 minutes. Never signal unrelated user processes.

## Contract review comments

User comments from make review are task feedback. Read make review-comments or
lode/contract-review/comments.jsonl; USAGE.md describes the fields.

- Each CR-NNNN thread records the original commit/blob. If the file moved, read
  that version with scripts/contract_review/contract_review.py original CR-NNNN.
- Reply when acting on an authorized comment:
  python3 scripts/contract_review/contract_review.py reply CR-NNNN --by claude
  --body "<text>".
- Cite CR-NNNN in the addressing commit and close the thread:
  python3 scripts/contract_review/contract_review.py resolve CR-NNNN
  --note "<commit or decision>". Never delete a comment.
- For an orphaned quote, read the original and ask if its meaning stays unclear.
  Comments do not authorize unrelated changes to semantic requirements or
  protected evidence.

Use the configured user identity without agent attribution in commits, PRs, or
changelogs. Preserve existing work and review provenance.
