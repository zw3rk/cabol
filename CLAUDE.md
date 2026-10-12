# CLAUDE.md - CABOL Implementation Project

## Current completion-campaign provider override — 2026-09-08

The user directly instructed, verbatim: **"Do not run anything through GLM.
Run everything through gpt-6-astra at varying intelligence levels, as
appropriate for the subagents!"** This supersedes the GLM-only law below and
the earlier delegated Sol provider approval for this completion campaign.
Use `gpt-6-astra` for all new or restarted implementation and review agents:
medium for bounded mechanical changes, high for implementation, and xhigh
for architecture/correctness review as appropriate. Do not dispatch real
GLM, ZCode, zrun or Sol jobs. Local harness tests may use their mock workers;
they are not model-provider dispatches.

Keep one isolated task worktree per frontend writer, its ACL, paired tests,
independent review and controller-owned integration. Controller frontend
implementation remains prohibited. Preserve previous partials before reuse.
The four supervisor decisions in `APPROVAL-PACKET.md` remain approved; the
provider exception is now Astra-only. This does not expand API/test/artifact
approval scope, authorize a push, lift Wave 6, or qualify PREP_CEK.

## Review-provider substitution while Astra is unavailable — 2026-09-22

Astra access is unavailable (user-reported 2026-09-22). The user directed
qwen-3.8-max (Alibaba Cloud) as the review provider in Astra's place. This
covers the queued corpus-campaign reviews (T-11 Stage 0 exit, per-artifact
senior reviews) and, by the same direction, the queued migration reviews
(R8 execution-order review, R8 measured results, Stage 1 exit compose review)
that were Astra-gated. Review laws are unchanged: fresh context per review,
reviewer never the author, verdicts ACCEPT | REVISE | REJECT with evidence,
reviews recorded in the campaign ledgers/dossiers. Implementation and
authoring law is unchanged (Luna under the five-language migration goal;
session-model lanes for campaign authoring work). Dispatch reviews through
the session's dynamic-workflow `subagent_model`
(`qwen-alibaba-model-studio-intl/qwen3.8-max`, default reasoning xhigh) or an
equivalent pinned-model path; do not silently fall back to the session model
for a review that names its reviewer model.

## Second review-provider substitution — 2026-09-23 (GLM interim)

The qwen3.8-max monthly quota was exhausted 2026-09-23 (resets 2026-10-04
16:00 UTC), stopping the W1 round-2 re-review run mid-flight. The user
directed GLM-5.3 (the session model) as the interim review provider until
the Qwen quota resets. Same terms as the Qwen substitution: fresh context
per review, reviewer never the author, verdicts ACCEPT | REVISE | REJECT
with evidence, reviewer identity recorded per dossier (dossiers from this
window name GLM-5.3-Flash, not Qwen — never misstate reviewer provenance).
Note: the corpus plan's own §7 originally specified exactly this pairing
(glm-5.3-flash workers, GLM-5.3 senior reviewers), so same-family review
here is the plan's original design, not a relaxation. Dispatch through the
dynamic-workflow `subagent_model`
(`account:zai-individual-coding-plan/GLM-5.3-Flash`); after the reset,
reviews return to Qwen unless the user directs otherwise.

## Third review-provider substitution — 2026-09-24 (Kimi K3)

The user directed Kimi K3 (moonshot-kimi/k3, now configured on this host,
levels low/high/max) as the review provider in place of Qwen's return.
Same terms as the prior substitutions: fresh context per review, reviewer
never the author, verdicts ACCEPT | REVISE | REJECT with evidence, reviewer
identity recorded per dossier as the actual provider (Kimi dossiers say
moonshot-kimi/k3 — never misstate provenance). Dispatch through the
dynamic-workflow `subagent_model` (`moonshot-kimi/k3`); GLM-5.3 remains the
fallback if Kimi is unavailable; do not silently fall back to the session
model for a review that names its reviewer model.

## Fourth review-provider substitution — 2026-09-28 (GLM-5.3 for the W3-r1 remainder)

The Kimi allowance was exhausted mid–W3-round-1 (two `auth_failed` stops on
2026-09-28; a minimal probe confirmed host-wide rejection). The user directed:
**"Let's try to dispatch them via GLM-5.3 (not flash)!"** — i.e.
`account:zai-individual-coding-plan/GLM-5.3` (max) for the remaining 91 W3 r1
cells. The 29 cells already reviewed by Kimi (CU-013/014/016/020/035 ×5 and
CU-048 ×4) keep their Kimi dossiers; provenance stays mixed and is recorded
honestly per dossier (Kimi dossiers say moonshot-kimi/k3, GLM dossiers say
GLM-5.3 — never misstate). Review laws unchanged: fresh context per review,
reviewer never the author, verdicts ACCEPT | REVISE | REJECT with evidence.
This also covers the queued defect-remediation per-WO reviews, whose packet
§2 already names GLM-5.3 as the fallback when Kimi is unavailable. If Kimi's
allowance resets and the user directs a return, record it here first.

## Completion-campaign test scheduling — 2026-09-08

The supervisor directed resource control after measured host load reached
309.69 with 14.3 GiB of swap in use. Serialize heavyweight campaign builds
and full lane gates under controller scheduling. Use explicit small Dune
job limits (normally `-j 1`) and sequential OUnit runners. Implementation
and read-only review may continue in parallel. Preserve interrupted or
contended timing runs as inconclusive and rerun the smallest affected gate
after contention drops. Never weaken semantic, timeout or cleanup assertions
for scheduling. Never signal unrelated user processes. This does not change
the Astra-only provider rule or the intentional concurrency inside tests.

## Language-family controller vs GLM (hard law — do not regress)

**Authority:** `lode/language-family/GOAL-LANGUAGES-AMBITIOUS.md` §4,
`GOAL-PROGRAMME-FULL.md` ROLE SPLIT, `m3/scripts/fe-worker-pane.sh`.

**Middle-manager skill:** the reviewed repository copy at
`.grok/skills/glm-lane/SKILL.md` is authoritative. The installed
`~/.grok/skills/glm-lane` tree is only a synchronized client mirror.
Coordinator spawns one subagent per lane; that subagent **dispatches GLM** via
`glm-dispatch.sh`, **waits**,
**reviews** (`glm-review-prep.sh` + `make test-<lane>`), then reports.
Do not skip review. Slash: `/glm-lane`.

**Full four-language completion goal:**
`lode/language-family/GOAL-FOUR-LANGUAGES-COMPLETE.md` + living
`FOUR-COMPLETE-STATUS.md` (closes MVP NR-*; all dossier WPs done).

| Role | Cwd | Owns |
|------|-----|------|
| **Controller** (this agent in `…/cabol`) | main repo | Substrate (`src/kernel`, `src/backend`, harness), gates (Class A, S-036, BE-009 evidence), merges, `LANGUAGE-READINESS.md`, WORK ORDERs |
| **Lane middle-manager** (subagent) | worktree | WO → GLM offload → review → report (skill `glm-lane`) |
| **GLM FE** | **isolated worktrees only** | Implementation under ACL (heavy lifting) |

| Pane | Worktree | Branch | ACL (write only) |
|------|----------|--------|------------------|
| B PasCard | `…/cabol-pascard-<task>` | `family/pascard-<task>` | `src/pascard` `test/pascard` `examples/pascard` |
| A AdaBasic | `…/cabol-adabasic-<task>` | `family/adabasic-<task>` | `src/adabasic` `test/adabasic` |
| C Karda | `…/cabol-karda-<task>` | `family/karda-<task>` | `src/karda` `test/karda` |
| D CardaLog | `…/cabol-cardalog-<task>` | `family/cardalog-<task>` | `src/cardalog` `test/cardalog` |

### Always

- **Dispatch** FE work as a bounded WORK ORDER to an exact task worktree via
  the guarded `glm-lane` launcher:
  ```bash
  skill_dir="$CABOL_CTRL_ROOT/.grok/skills/glm-lane"
  source "$skill_dir/scripts/glm-bounded-sync.sh"
  glm_bounded_start 1800 "$skill_dir/scripts/glm-dispatch.sh" \
    --lane pascard --task "$task" --cwd "$CABOL_PASCARD_ROOT" \
    --branch "$CABOL_PASCARD_BRANCH" --base "$CABOL_PASCARD_BASE" \
    --controller-root "$CABOL_CTRL_ROOT" --wo path/to/WORK-ORDER.md --sync
  set +e
  glm_bounded_wait
  dispatch_ec=$?
  set -e
  test "$dispatch_ec" -eq 0
  ```
  Create it with the explicit arguments in `m3/scripts/README.md`.
- **Concurrent four-lane FE:** 
  `bash lode/language-family/m4/scripts/dispatch-four-glm.sh [logdir]`
  with WOs `m4/WO-{PASCARD,ADABASIC,KARDA,CARDALOG}-*.md` (one GLM per cwd).
- **Supervise:** review GLM commits/tests/logs; merge into controller branch;
  update `lode/language-family/LANGUAGE-READINESS.md`.
- **Controller may implement substrate only** (kernel/backend/family harness
  scripts that are not FE packages).

### Never

- **Never implement** `src/{pascard,adabasic,karda,cardalog}/`,
  `test/{pascard,adabasic,karda,cardalog}/`, or `examples/{pascard,…}/`
  **in the controller cwd** “because GLM is slow / zcode is hard.”
- **Never** run four FE agents on one shared cwd.
- **Never** dispatch to `cabol-<lane>` or `family/<lane>-dev`. Those shared
  lanes are retired. Use one task-qualified path and branch per current task.
- **Never** treat controller DIY FE as goal progress that replaces GLM
  worktrees (document as process failure if it happens; fix by
  re-routing remaining FE to worktrees).

**2026-08-06 regression:** ambitious-goal session implemented large PasCard
surface slices in-controller. That violated this law. Do not repeat.
Encode WORK ORDERs and offload; controller coordinates.

**2026-08-16 authorized exception (Karda R5, user-directed):** the user
explicitly instructed "Don't use zcode. Just do everything yourself with
opus!" after both offload routes were dead — ZCode/GLM returned HTTP 401
invalid x-api-key and the codex account hit its usage limit. Under that
instruction the controller implemented `src/karda/`, `test/karda/`, and
`examples/karda/` directly to land the frozen tabular-dialect removal
(`lode/language-family/m6/WO-KARDA-NO-TABLE-R5.md`). This is a **recorded,
user-authorized exception, not a repeat of the 2026-08-06 regression** and
not a precedent: the default remains offload-to-worktree. Evidence:
`lode/critical-review/karda-no-table-r5-controller-2026-08-16/`.

## Read first — current state of play

The implementation has moved significantly past the "early stages"
described later in this file. Before treating the staged sections
below as the current shape of the project, read the live snapshots:

- `lode/STATE_OF_PLAY-2026-08-07.md` — **historical CABOL + Blaster
  snapshot** (its 24/24 product-closed claim is superseded — STATE.md
  records 0/24 as of 2026-09; kept for provenance of the Qwen 3.8-max
  review). Do NOT treat it as the current state — `lode/STATE.md` is
  authoritative.
- `lode/BLASTER_NEXT.md` — prioritized backlog after 24/24 (honesty + hardening).
- `lode/BLASTER_CORPUS_WRITEUP.md` — per-fixture match / bug / prove / missing.
- `lode/BLASTER_STATUS.{json,md}` — machine-derived productClosed registry.
- `lode/critical-review/` — archived external reviews (Qwen, …).
- Preserve every external/Fable architecture review verbatim under `lode/`
  (or the applicable `lode/critical-review/` dossier) before acting on it, so
  later goals can cite the original advice rather than only a chat summary.
- `lode/STATE.md` — feature status matrix and current corpus snapshot
  (suite count, contract count, recently-shipped commits). **Always
  authoritative over this document for long-form history.**
- `lode/ROADMAP.md` — deferred items, "recently shipped (was
  deferred)", and the future-contract-categories backlog.
- `lode/GAPS.md` — active open items by severity (CRITICAL / HIGH /
  MEDIUM / LOW). Most CRITICAL and HIGH items are already resolved
  at HEAD; check before acting on assumptions about missing features.
- `lode/SESSION-2026-06-04.md` (and any later `lode/SESSION-*.md`) —
  end-of-session handoff documents listing what shipped, what's open,
  and recommended next steps. The most recent session document is the
  best place to land cold.
- `lode/CONTRACT_RESEARCH.md` and `lode/CONTRACTS.md` — historical
  contract picking documents; both are now annotated with shipped
  status.
- `lode/ARCHITECTURE.md` and `lode/DEBT.md` — architecture overview
  and known design debt.
- `lode/SUBSTRATE_OVERVIEW.md` — end-to-end compiler infrastructure
  handoff (pipeline, tooling, worktrees/branches, and how to reuse
  the CPS/UPLC substrate for a **second language frontend**).
- `lode/language-family/` — Cardano language-family dossier + multi-model
  consensus programme plan (PasCard/AdaBasic/CardaLog/Karda on CABOL substrate).

The language surface is also substantially richer than the original
implementation stages suggest. All six Plutus V3 script purposes are
wired (SPENDING, MINTING, CERTIFYING, REWARDING, VOTING, PROPOSING).
The compiler has shipped Map support (`MAP-OF` declarations,
`MAP-NAME(KEY)` lookup, `PERFORM VARYING K, V IN MAP` and
equivalent `FOR EACH K, V IN MAP` iteration), Constr pattern matching
(`EVALUATE MATCHING WHEN CONSTR N (binds) ... WHEN OTHER ...`), a
generic Data destructuring CALL family (`data-constr-tag`,
`data-constr-field-{int,bytes,data}`), and BLS12-381 + ed25519 +
secp256k1 signature primitives via FUNCTION syntax.

## Lake / Lean wall-clock timeouts (hard rule)

Bare `lake build` / `lake env lean` on Blaster workdirs can thrash
Lean/SMT for hours with **no log progress** (2026-08-05 bank-04:
`lake build CabolBlaster.Theorems` ~2h @100% CPU, stuck after Prepared).

**Always** bound ad-hoc lake/lean with a wall-clock limit:

```bash
# Prefer product runner (default 1200s per lake command):
BLASTER_LAKE_TIMEOUT_SECONDS=1200 scripts/run_blaster_manifest.sh <workdir>

# Ad-hoc SCRATCH workdir builds (default 900s):
scripts/run_lake_timeout.sh 900 -- lake build CabolBlaster.Theorems
scripts/run_lake_timeout.sh 600 -- lake env lean CabolBlaster/Foo.lean
```

- **Never** launch unbounded `lake build CabolBlaster.Theorems` in the
  background without `timeout` / `run_lake_timeout.sh` /
  `BLASTER_LAKE_TIMEOUT_SECONDS`.
- **Never** hide live progress with `| tail` as the sole sink while
  waiting (buffers until exit). Log with `tee` only, or `stdbuf -oL`.
- If no progress for ~10–15 minutes past the last lake job line, **kill**
  and reassess (do not leave multi-hour thrash running).
- Investigation-only unbounded runs require explicit
  `BLASTER_ALLOW_UNBOUNDED_LAKE=1` (product runner) and user awareness.

## Git conventions

**Do NOT add `Co-authored-by:` trailers** (or any analogous
attribution line — "Generated-by:", "Assisted-by:", emoji
robot footers, etc.) to git commit messages. This applies to
every agent: Claude, Codex, Cursor, or anything else.

Commits authored on behalf of the user are attributed only to
the configured git identity. Agent involvement is implicit and
does not need a trailer. This is a hard rule — if a default
commit-template or harness setting would inject such a trailer,
override it.

The same applies to PR descriptions and changelog entries.

## Contract review comments

The user reviews contract sources with `make review` and leaves comments on
character ranges. Treat them as review feedback from the user.

- Read: `make review-comments` (open comments with their current positions),
  or `lode/contract-review/comments.jsonl` directly. Field reference:
  USAGE.md, "Contract review".
- Act under the normal laws. A comment does not waive a lane ACL, a frozen
  fixture, or a protection law; frontend and corpus changes still go through
  their lanes.
- Each comment is a thread. To ask a question or report progress, reply with
  `python3 scripts/contract_review/contract_review.py reply CR-NNNN --by claude
  --body "<text>"`; the user sees it under "Agent replied".
- Each comment records the commit and blob it was made on. When the file has
  moved on, read the commented version with `… contract_review.py original
  CR-NNNN` before acting.
- Close the loop: cite the `CR-NNNN` id in the commit that addresses it, then
  run `python3 scripts/contract_review/contract_review.py resolve CR-NNNN
  --note "<commit or decision>"`. Never delete a comment.
- A comment reported as `orphaned` lost its quoted text. Read its original
  version, and ask before guessing what it referred to.

## Project Overview

This document provides comprehensive instructions for implementing CABOL (Cardano Business Oriented Language), a domain-specific language designed for the Cardano blockchain ecosystem. The implementation will compile CABOL source code into UPLC (Untyped Plutus Core) using OCaml.

## Project Goals

1. **Implement a complete CABOL-to-UPLC compiler** with cleanly separated compilation stages
2. **Create a robust parser** for the CABOL language
3. **Develop sample contracts** for testing and validation
4. **Apply CPS transformation** to the CABOL AST
5. **Build a compiler** from CPS-transformed CABOL to UPLC
6. **Maintain extensibility** for future optimization passes

## Technical Architecture

### Compilation Pipeline

The CABOL compiler will follow this staged architecture:

```
CABOL Source → Parser → AST → CPS Transformation → CPS AST → UPLC Compiler → UPLC
```

Each stage is designed to be modular and independently testable, facilitating future optimizations and enhancements.

### Key Components

1. **Parser Module**: Transforms CABOL source code into an Abstract Syntax Tree (AST)
2. **CPS Transformer**: Converts the AST into Continuation-Passing Style form
3. **UPLC Compiler**: Generates UPLC code from the CPS-transformed AST
4. **Test Suite**: Sample CABOL contracts for validation

## Environment Setup

### Prerequisites

- Nix package manager with flakes enabled
- direnv for automatic environment loading

### Initial Setup

1. Create a `.envrc` file with the following content:
   ```bash
   use flake
   ```

2. Set up the `flake.nix` using flake-parts for modular configuration

### Environment Management Protocol

**IMPORTANT**: When modifications are made to `flake.nix` that require environment reloading:

1. I will provide a comprehensive summary of:
   - Current implementation state
   - Changes made to the environment
   - Next steps in the development process

2. You will need to:
   - Run `direnv reload` or `direnv allow`
   - Restart the session with the provided summary to continue

This ensures environment consistency and prevents development disruptions.

## Implementation Stages

### Stage 1: Environment Setup
- Configure `flake.nix` with OCaml development dependencies
- Establish project structure

### Stage 2: Parser Development
- Design CABOL grammar specification
- Implement lexer using OCaml's lexing tools
- Build recursive descent parser or use parser generator
- Create AST data structures

### Stage 3: Sample Contracts
- Write simple CABOL contracts for testing
- Cover basic language features
- Create more complex examples progressively

### Stage 4: CPS Transformation
- Implement AST traversal mechanisms
- Apply CPS transformation rules
- Maintain semantic equivalence
- Generate CPS-form AST

### Stage 5: UPLC Compilation
- Map CPS constructs to UPLC primitives
- Implement code generation logic
- Ensure correct UPLC output format
- Validate generated code

### Stage 6: Testing & Validation
- Unit tests for each component
- Integration tests for full pipeline
- Validate sample contracts compile correctly
- Performance benchmarking (see Performance Measurement section)

## Development Guidelines

### Code Organization

```
cabol/
├── flake.nix
├── .envrc
├── src/
│   ├── parser/
│   ├── cps/
│   ├── uplc/
│   └── common/
├── test/
│   ├── contracts/
│   └── unit/
└── docs/
```

### Coding Standards

- Use OCaml best practices and idioms
- Maintain clear separation between compilation stages
- Document all public interfaces
- Write tests alongside implementation

### Future Considerations

While optimization passes are not the initial focus, the architecture should support:
- Dead code elimination
- Constant folding
- Inlining optimizations
- Size reduction techniques

## Performance Measurement

**IMPORTANT**: Performance optimization for CABOL is measured differently than typical compilers:

1. **Metrics**: Performance is measured in Cardano execution units (CPU and memory consumption) as reported by `pluc`, not wall-clock compilation time.

2. **Tool**: We use `pluc` (Plutus Core interpreter) to execute the generated UPLC and measure resource consumption.
   - Note: `pluc` is not fully ready yet, so performance optimization tasks are deferred.

3. **Goal**: The optimization target is to generate UPLC code that consumes fewer on-chain resources when executed, not to make the compiler itself faster.

4. **Benchmarking**: When `pluc` becomes available:
   - Execute compiled contracts with `pluc`
   - Measure CPU steps and memory units consumed
   - Compare different optimization strategies based on these metrics
   - Profile hot spots in the generated UPLC code

This approach ensures our optimizations directly benefit the on-chain execution costs for smart contract users.

## Detailed Documentation (lode/)

The `lode/` directory contains living documentation maintained alongside the code:

- **`lode/ARCHITECTURE.md`** — Full compilation pipeline, module inventory, data flow
- **`lode/SUBSTRATE_OVERVIEW.md`** — Engineer handoff: substrate reuse, tooling, workstreams
- **`lode/language-family/`** — Language-family dossier + `PROGRAMME-PLAN.md`
- **`lode/STATE.md`** — Feature status matrix: what works, what's partial, what's stubbed
- **`lode/GAPS.md`** — Missing features and correctness issues, ordered by severity
- **`lode/DEBT.md`** — Dead code, mutable state audit, design issues
- **`lode/ROADMAP.md`** — Prioritized continuation plan

Consult these before starting work on any feature or fix. Update them when the state changes.

## Additional Resources

- **CABOL Documentation**: Available in the `docs/` directory
- **UPLC Specification**: Plutus Core documentation
- **OCaml Resources**: Relevant compiler construction materials

## Getting Started

1. Clone the repository
2. Ensure Nix flakes and direnv are installed
3. Run `direnv allow` in the project directory
4. Follow the implementation stages sequentially

---

*This document serves as the primary guide for Claude AI assistance in implementing the CABOL compiler. It should be updated as the project evolves and new requirements emerge.*

## Memories
1. Regularly create high quality commits to track our progress.
2. Do not create unnecesssary markdown files.
4. This is a Cardano Blockchain Language. We want to follow COBOL in spirit, but we MUST compile down to UPLC. Always keep this in mind. If there are UPLC builtins, we must expose them somehow in CABOL.
5. Our parser should always produce high quality error messages that are easy to understand, and point to the exact location of the issue.
6. Our compiler must always produce good code (uplc), and the sourcemap (uplc.map) alongside. Compilation errors must be easy to understand, and act upon.
7. This project is not public yet, we can make breaking changes, if necessary. For breaking changes ask the user for review and confirmation. Then note them down.

## Language-family multi-agent layout (goal)

Target: tmux with Grok controller + four zcode/glm-5.2 FE panes (AdaBasic, PasCard product, Karda, CardaLog).  
Durable gates/progression: `lode/language-family/m3/TMUX-CONTROLLER-LAYOUT.md`.  
Until wire-kernel + PasCard smoke: do not run four equal implementers.
