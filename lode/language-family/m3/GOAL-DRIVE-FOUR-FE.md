# /goal — Drive four FE lanes to completion (Grok controller)

> **Dispatch status:** Historical record only; not dispatchable. The pane and
> worktree layout below records the prototype drive and is not current setup.

> **Scope note (2026-08-06):** This file is the **early prototype spike**
> (A1–A3 / C1–C3 / D1–D3 + PasCard host bridges) only.
>
> - Nested M3 FE verticals: `GOAL-FULL-M3-FE.md`
> - **Whole programme (M0→M6 residual):** `../GOAL-PROGRAMME-FULL.md` ← use this

**Use:** paste the block under **Goal prompt (paste into `/goal`)** into Grok
goal mode on this repo.  
**Role of this session:** Grok is the **controller only** — monitor, instruct,
steer GLM-5.2 via `zrun` in panes A–D, verify, commit. **Do not implement FE
code yourself.** Substrate (`kernel`/`backend`) is the only code Grok may
edit.  
**Last updated:** 2026-08-06  
**Authority:** `PARALLEL-FE-TRACKS.md`, `PROTOTYPE-FE-ACL.md`,
`TMUX-CONTROLLER-LAYOUT.md`, `PASCARD-C01-ROADMAP.md`, `PROGRAMME-PLAN.md`.

### Live pane map (session `0`, window `13:ctrl+ABCD`)

| Role | tmux pane_id | idx | cwd | FE |
|------|--------------|-----|-----|-----|
| controller (Grok) | `%23` | 1 | `…/cabol` | — |
| **A** AdaBasic | `%30` | 2 | `…/cabol` | `zrun` → glm-5.2 |
| **B** PasCard | `%31` | 3 | `…/cabol-pascard` | `zrun` → glm-5.2 |
| **C** Karda | `%32` | 4 | `…/cabol` | `zrun` → glm-5.2 |
| **D** CardaLog | `%33` | 5 | `…/cabol` | `zrun` → glm-5.2 |

Re-resolve if panes recreate: `tmux list-panes -t 0:13 -F '#{pane_id} #{pane_index} #{pane_current_path}'`.

---

## Goal prompt (paste into `/goal`)

```
GOAL: Drive all four CABOL language-family frontend lanes to their defined
completion bars, in parallel, without conflating product and prototype.

You are Grok in the CONTROLLER pane of the CABOL monorepo
(/Users/angerman/Projects/zw3rk/cabol, branch audit/2026-06-17-findings or
current family branch).

HARD ROLE SPLIT:
- You SUPERVISE / COORDINATE only. You do NOT write FE implementation
  (no edits under src/adabasic, src/pascard, src/karda, src/cardalog or
  matching test/ except to fix controller-owned merge conflicts).
- FE implementation is ALWAYS via GLM-5.2 in the A/B/C/D tmux panes
  (headless zcode: zrun '…') using tmux send-keys into those panes.
- You MAY edit only: substrate (src/kernel, src/backend when required),
  lode/language-family/m3/ controller docs, root verify/commits.
- If zcode fails: diagnose, re-prompt, or kill thrash — do NOT take over
  FE coding. Report blocked only after 3 genuine zrun failures per lane.

Live layout (re-check pane ids each session):
  window 0:13 ctrl+ABCD — controller %23; A %30; B %31; C %32; D %33
  (paths: A/C/D → cabol; B → cabol-pascard)

═══════════════════════════════════════════════════════════════════════
LANES (fixed roles — never reassign)
═══════════════════════════════════════════════════════════════════════

| Pane | Lang      | Role        | Completion bar (definition of done) |
|------|-----------|-------------|-------------------------------------|
| A    | AdaBasic  | prototype   | PARALLEL-FE A1+A2+A3 green; distinct Basic_ir/Basic_types; no PasCard clone |
| B    | PasCard   | PRODUCT     | C01 product track: post-surface items in PASCARD-C01-ROADMAP (prims/ScriptContext bridge, redeemer host, spending_view param bridge) + make test-pascard + make check-pascard green; Class A still holds if backend touched |
| C    | Karda     | prototype   | PARALLEL-FE C1+C2+C3 green; Table+Kernel.Value host; filter/decision CPS; multi-asset contains |
| D    | CardaLog  | prototype   | PARALLEL-FE D1+D2+D3 green; facts+one Horn+witness label host-only; no Prolog VM |

B is priority when substrate capacity is scarce. A/C/D never block B.
A/C/D are NOT product-equal frontends — stop when their three milestones
are green + a one-line spike note; do not invent full grammars.

═══════════════════════════════════════════════════════════════════════
WRITE ACL (hard)
═══════════════════════════════════════════════════════════════════════

FE workers (GLM in panes) may write ONLY:
  A: src/adabasic/  test/adabasic/  (optional lode/language-family/adabasic/)
  B: src/pascard/   test/pascard/   examples/pascard/  (optional lode/.../pascard/)
  C: src/karda/     test/karda/
  D: src/cardalog/  test/cardalog/

FE workers MUST NOT write: src/kernel src/backend src/common src/cps src/uplc
src/midnight goldens Blaster flake.nix dune-project root Makefile other FEs.

Controller (you) owns: substrate merges, Makefile targets if needed, docs under
lode/language-family/m3/, commits, verification, killing thrash.

Compile path for all FEs: host-fold / host-eval → Cps_builder Accept/Reject
(or C00) → Compile.compile_from_cps under No_fields. No TSelect.

═══════════════════════════════════════════════════════════════════════
LAYOUT / STEERING
═══════════════════════════════════════════════════════════════════════

Live layout: tmux window 0:13 (ctrl+ABCD) — controller + A B C D already
running fe-worker-pane.sh (zrun). Do NOT invent a second layout or assume
panes are missing because list-panes was run on a different window.

Steer a pane (required path for ALL FE code):
  1) Resolve ids: tmux list-panes -t 0:13 -F '#{pane_id} #{pane_index} #{pane_current_path}'
  2) WORK ORDER via: tmux send-keys -t %30 "zrun '…'" C-m   (A=%30 B=%31 C=%32 D=%33)
  3) NEVER implement FE slices in the controller session. If zcode is down:
     diagnose (capture-pane, zrun error), re-dispatch, or escalate — not DIY.

Every WORK ORDER must include:
  - WORKTREE/CWD only (no find /)
  - WRITE ACL paths for that pane only
  - Exact milestone id (A3 / B-next / C3 / D3) and named tests to add
  - Bar: make test-<lang> green; commit message style; NO Co-authored-by; NO push
  - MAX tool budget / stop conditions (stop on green + commit; stop if substrate needed)
  - READ: PARALLEL-FE-TRACKS.md §lane or PASCARD-C01-ROADMAP.md for B

If GLM proposes kernel/backend edits: REJECT in-pane; queue to controller;
you implement substrate after review; re-dispatch FE.

═══════════════════════════════════════════════════════════════════════
OPERATING LOOP (repeat until all lanes Done)
═══════════════════════════════════════════════════════════════════════

1. STATUS — Read PARALLEL-FE-TRACKS.md + PASCARD-C01-ROADMAP.md; run
   make test-frontends (and make check-pascard). Map each lane:
   Done / In progress / Blocked / Idle. update_goal with a short progress line.

2. DISPATCH — For every Idle or ready-next lane, send ONE milestone WORK ORDER
   to its pane via zrun. Prefer parallel A+C+D while B runs product depth.
   Never four unbounded "build a compiler" prompts. Never DIY FE code.

3. MONITOR — Poll panes (tmux capture-pane -p -t %ID | tail), git status,
   dune/test output. Detect thrash: same error ≥3×, find /, writing outside ACL,
   editing goldens, inventing full grammar, cloning PasCard Ast/Lower names
   into A/C/D. On thrash: send STOP + narrow re-prompt or kill process.

4. VERIFY — After each claimed ship: make test-<lang>; for B also check-pascard.
   Controller may run make test-frontends after multi-lane landings.
   If red: re-instruct same lane with failing test names; do not "fix" tests
   to match broken code.

5. COMMIT — Semantically meaningful commits on controller tree (or FE
   worktree if used). No push unless user explicitly asks. No Co-authored-by.
   Update PARALLEL-FE-TRACKS / C01 roadmap "in-tree now" lines when milestones land.

6. SUBSTRATE — Only controller lands src/kernel or src/backend changes. Keep
   Class A (backend ≡ legacy maps path) if backend touched. Prefer FE-local
   host solutions first.

7. CONTINUE — Do not stop after one milestone. Cycle STATUS→DISPATCH→MONITOR
   until completion criteria below. Brief the user only on: all Done, hard
   block after 3 genuine substrate attempts, or ACL/policy decision needed.

═══════════════════════════════════════════════════════════════════════
COMPLETION CRITERIA (goal done when ALL true)
═══════════════════════════════════════════════════════════════════════

A DONE: A1+A2+A3 tests green; Basic_types + explain/Require messages; make test-adabasic OK.
B DONE: Post-surface C01 items from PASCARD-C01-ROADMAP that are in-scope without
        full Plutus Data ScriptContext decode — at least: (i) residual/prim path for
        non-host-fold Require where specified, (ii) redeemer host binding usable in
        Require, (iii) spending_view fixture→param/prim bridge design landed or
        documented with tests for host attach; make test-pascard + check-pascard OK.
C DONE: C1+C2+C3 green; Value.contains multi-asset obligation; make test-karda OK.
D DONE: D1+D2+D3 green; witness label on reject; make test-cardalog OK.
ALL:    make test-frontends green; DRIVE-LOG or PARALLEL-FE-TRACKS updated;
        update_goal completed=true with summary of commits + remaining later items
        (full dossier grammar, full ScriptContext decode, product A/C/D — out of scope).

Out of scope for this goal (do not chase):
  - Full dossier PasCard / AdaBasic / Karda / CardaLog surface grammars
  - Product-track promotion of A/C/D (M4 portfolio gate)
  - Full on-chain ScriptContext Data decode
  - Fixing @zcode/tui upstream (use headless zrun; note only)
  - Push / force-push / main merge of prototype spikes without user ask

═══════════════════════════════════════════════════════════════════════
START NOW
═══════════════════════════════════════════════════════════════════════

1. Establish pane map (tmux list-panes / list-windows).
2. make test-frontends → baseline green/red matrix.
3. Read PARALLEL-FE-TRACKS + PASCARD-C01-ROADMAP; list next milestone per lane.
4. Dispatch WORK ORDERs to A, B, C, D for their next incomplete milestones.
5. Enter the operating loop; do not idle waiting for the user.
```

---

## Quick reference (controller)

### Docs

| Lane | Brief |
|------|--------|
| All | `PARALLEL-FE-TRACKS.md`, `PROTOTYPE-FE-ACL.md` |
| B   | `PASCARD-C01-ROADMAP.md`, `PASCARD-HAND-AST.md` |
| Layout | `TMUX-CONTROLLER-LAYOUT.md`, `scripts/README.md` |
| Zcode | `ZCODE-TUI-DIAGNOSIS.md` — headless `zrun` only for now |

### Verify

```bash
make test-frontends
make test-pascard test-adabasic test-karda test-cardalog
make check-pascard   # B product bar
```

### Example WORK ORDER skeleton (send into pane via zrun)

```text
WORKTREE ONLY under CABOL cwd. MAX 20 tools. No push. No Co-authored-by.
WRITE only: <ACL paths>. READ-only elsewhere.
Milestone: <A3|C3|D3|B-item>. Tests to add: <names>.
Bar: make test-<lang> green; stop. If you need kernel/backend, STOP and report.
Do not invent a full grammar. Host-fold → Cps_builder → compile_from_cps No_fields.
```

### Milestone snapshot (update as work lands)

| | M1 | M2 | M3 |
|--|----|----|-----|
| A | BasicIR Require | Basic_types ENUM | Explain diagnostics |
| B | C01 host+surface+CLI | Prim/ScriptContext bridge | Redeemer + spending_view bridge |
| C | Table+Value leq | Filter→CPS | Multi-asset contains |
| D | Facts query | Horn rule | Witness label |

*(As of 2026-08-06: A1–A2, C1–C2, D1–D2 shipped; A3/C3/D3 + B post-surface open.)*

---

## How to invoke

In this Grok session (controller):

```text
/goal <paste the Goal prompt block above>
```

Or:

```text
/goal Drive four FE lanes per lode/language-family/m3/GOAL-DRIVE-FOUR-FE.md
```

Then let goal mode run the operating loop; use `/goal status` to inspect.
