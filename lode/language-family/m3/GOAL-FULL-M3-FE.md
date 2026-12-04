# /goal — Full M3 four-FE vertical completion (not the short spike)

> **Dispatch status:** Historical record only; not dispatchable. The shared
> lane setup below is retained as history, not as an operational instruction.

> **Superseded as programme bar:** for the **entire** language-family plan
> (M0→M6 residual), use **`../GOAL-PROGRAMME-FULL.md`**. This file is a
> **nested phase** only (M3 FE verticals). Completing it is not programme done.

**Status:** Nested M3 FE phase (partially landed 2026-08-06 via GLM worktrees).  
**Last updated:** 2026-08-06  
**Authority:** `PROGRAMME-PLAN.md` §M3–M4, ADR-030; `PROTOTYPE-FE-ACL.md`;
`dossier/07`–`10` language plans; `PARALLEL-FE-TRACKS.md` (early spikes only).

---

## Why the previous goal was “complete” but languages are not

| Layer | What “done” meant | Full language? |
|-------|-------------------|----------------|
| **Spike goal** (`GOAL-DRIVE-FOUR-FE.md`) | A1–A3, C1–C3, D1–D3 host spikes + PasCard C01 *host bridges* | **No** |
| **This goal** | Programme **M3 FE vertical slices** (PasCard product min features; A/C/D prototype verticals with domain IR + e2e showcase) | **Vertical slice only** — still not M4 depth / M5 tooling / M6 assurance |
| **True full product** | M4+ PasCard depth; A/C/D only if M4 portfolio gate promotes them | Later; ADR-030 forbids product-track A/C/D before M4 exit |

So: **we have not implemented four languages fully.** We finished a *prototype
milestone ladder* and PasCard host-IR depth. This document’s `/goal` is the
next bar: **M3 vertical completion for all four FEs**, with GLM in isolated
worktrees.

Programme honesty (PROGRAMME-PLAN):

- Through M4, **product claim = CABOL + PasCard only**.
- AdaBasic / Karda / CardaLog = **prototypes** until M4 portfolio gate.
- “Full five-language supported release is **not** M3 done.”

---

## Worktree isolation (mandatory — stop stepping on each other)

Today A/C/D often share `…/cabol` while only B uses `…/cabol-pascard`.
**Parallel GLM on one tree races on `dune`, git, and each other’s packages.**

### Required layout

| Pane | Branch | Worktree path | Env |
|------|--------|---------------|-----|
| controller | `audit/2026-06-17-findings` (or integration line) | `…/cabol` | `CABOL_CTRL_ROOT` |
| A AdaBasic | `family/adabasic-dev` | `…/cabol-adabasic` | `CABOL_ADABASIC_ROOT` |
| B PasCard | `family/pascard-dev` | `…/cabol-pascard` | `CABOL_PASCARD_ROOT` |
| C Karda | `family/karda-dev` | `…/cabol-karda` | `CABOL_KARDA_ROOT` |
| D CardaLog | `family/cardalog-dev` | `…/cabol-cardalog` | `CABOL_CARDALOG_ROOT` |

### One-time setup (controller runs)

```bash
# From main cabol (clean tree preferred)
BASE=/Users/angerman/Projects/zw3rk
CTRL="$BASE/cabol"
cd "$CTRL"

# Branches from current tip (adjust if already exist)
git branch family/adabasic-dev 2>/dev/null || true
git branch family/karda-dev 2>/dev/null || true
git branch family/cardalog-dev 2>/dev/null || true
# pascard already: family/pascard-dev → cabol-pascard

git worktree add "$BASE/cabol-adabasic"  family/adabasic-dev
git worktree add "$BASE/cabol-karda"     family/karda-dev
git worktree add "$BASE/cabol-cardalog"  family/cardalog-dev
# if pascard missing:
# git worktree add "$BASE/cabol-pascard" family/pascard-dev

export CABOL_CTRL_ROOT="$CTRL"
export CABOL_ADABASIC_ROOT="$BASE/cabol-adabasic"
export CABOL_PASCARD_ROOT="$BASE/cabol-pascard"
export CABOL_KARDA_ROOT="$BASE/cabol-karda"
export CABOL_CARDALOG_ROOT="$BASE/cabol-cardalog"
```

Re-point live panes (window `0:13` or four-fe script) so each FE shell `cd`s
to its worktree and restarts `fe-worker-pane.sh`:

```bash
# Example: restart FE workers in existing ctrl+ABCD window
tmux send-keys -t %30 C-c
tmux send-keys -t %30 "export CABOL_ADABASIC_ROOT=$BASE/cabol-adabasic; cd \$CABOL_ADABASIC_ROOT && bash $CTRL/lode/language-family/m3/scripts/fe-worker-pane.sh adabasic" C-m
tmux send-keys -t %31 C-c
tmux send-keys -t %31 "export CABOL_PASCARD_ROOT=$BASE/cabol-pascard; cd \$CABOL_PASCARD_ROOT && bash $CTRL/lode/language-family/m3/scripts/fe-worker-pane.sh pascard" C-m
tmux send-keys -t %32 C-c
tmux send-keys -t %32 "export CABOL_KARDA_ROOT=$BASE/cabol-karda; cd \$CABOL_KARDA_ROOT && bash $CTRL/lode/language-family/m3/scripts/fe-worker-pane.sh karda" C-m
tmux send-keys -t %33 C-c
tmux send-keys -t %33 "export CABOL_CARDALOG_ROOT=$BASE/cabol-cardalog; cd \$CABOL_CARDALOG_ROOT && bash $CTRL/lode/language-family/m3/scripts/fe-worker-pane.sh cardalog" C-m
```

### Merge / sync rules (controller)

1. FE workers **commit only on their branch** in their worktree. No push
   unless user asks.
2. Controller **merges FE branches → integration line** after
   `make test-<lang>` green in that worktree; then rebases/merges substrate
   *into* FE worktrees so they pick up kernel/backend.
3. FE must **never** merge each other. No cross-FE package deps.
4. Substrate edits: only controller on integration branch; FE proposes via
   note / failed build report.

`fe-worker-pane.sh` must resolve CWD from `CABOL_<LANG>_ROOT` (not always
main repo). See script update in same commit as this doc.

---

## Goal prompt (paste into `/goal`)

Copy everything inside the fence:

```
GOAL: Complete programme M3 frontend vertical slices for all four sibling
languages (PasCard product track; AdaBasic/Karda/CardaLog prototype
verticals), orchestrated by Grok controller with ALL implementation done
by GLM-5.2 via headless zcode (zrun) in isolated worktree panes.

This is NOT the short A1–A3/C1–C3/D1–D3 spike (already landed). This is
PROGRAMME-PLAN §M3 vertical completion. Full M4/M5/M6 product release of
all four languages is OUT OF SCOPE for this goal (A/C/D cannot be product
before M4 portfolio gate — ADR-030).

═══════════════════════════════════════════════════════════════════════
ROLE SPLIT (hard)
═══════════════════════════════════════════════════════════════════════

GROK (controller pane only):
  - Plan slices, write WORK ORDERs, tmux send-keys to A–D, monitor panes
  - Run make test-frontends / test-<lang> / check-pascard AFTER merges
  - Merge FE branches into integration; land substrate (kernel/backend)
  - Update lode/language-family/m3 docs; commits on controller tree
  - Kill thrash; never write FE code under src/{adabasic,pascard,karda,cardalog}

GLM (panes A–D only, via zrun):
  - ALL FE implementation, tests, package-local notes
  - One milestone WORK ORDER at a time; stop on green + commit on OWN branch

If zcode fails: re-dispatch / diagnose — do NOT implement FE in controller.

═══════════════════════════════════════════════════════════════════════
ISOLATION (hard)
═══════════════════════════════════════════════════════════════════════

| Pane | Lang     | Role      | Worktree              | Branch                | Write ACL                          |
|------|----------|-----------|------------------------|-----------------------|------------------------------------|
| A    | AdaBasic | prototype | …/cabol-adabasic       | family/adabasic-dev   | src/adabasic test/adabasic         |
| B    | PasCard  | PRODUCT   | …/cabol-pascard        | family/pascard-dev    | src/pascard test/pascard examples/pascard |
| C    | Karda    | prototype | …/cabol-karda          | family/karda-dev      | src/karda test/karda               |
| D    | CardaLog | prototype | …/cabol-cardalog       | family/cardalog-dev   | src/cardalog test/cardalog         |

Controller: …/cabol on audit/2026-06-17-findings (or current integration).

Live tmux (re-resolve each session): window 0:13 ctrl+ABCD —
  controller %23; A %30; B %31; C %32; D %33
Dispatch: tmux send-keys -t %3N "zrun 'WORK ORDER…'" C-m

Before any FE work: ensure worktrees exist and each pane cwd is its
worktree (see GOAL-FULL-M3-FE.md setup). NEVER run four GLMs on one cwd.

═══════════════════════════════════════════════════════════════════════
COMPLETION BARS (M3 vertical — all must hold)
═══════════════════════════════════════════════════════════════════════

Shared for every advancing FE:
  - Own package → Cps_builder → compile_from_cps under No_fields (no TSelect)
  - make test-<lang> green; source maps / artifacts when emit requested
  - No codegen glue copy; no kernel/backend edits from FE
  - Malformed ≠ reject discipline where surface exists
  - Documented showcase contract path (C01 or named reduced fixture)

B — PasCard PRODUCT (PROGRAMME-PLAN M3 row):
  Min features: module/validator shape, records (host or surface),
  redeemer variant usable in Require, require chain, spending purpose +
  spending_view host bridge (already started), ≥1 non-Spending purpose
  fixture (e.g. minting C06-shaped).
  Showcase: C01-shaped vesting/refund path compilable from surface or
  host IR; make test-pascard + make check-pascard green.
  Later residual (still this goal if time): deeper residual prims under
  No_fields; more dossier surface — but NOT full Plutus Data ScriptContext
  decode (kernel later).

A — AdaBasic PROTOTYPE vertical (not product):
  Beyond A1–A3: teaching surface slice with TYPE/ENUM/DIM, REQUIRE,
  SELECT CASE or IF, explain diagnostics; compile C01-shaped or teaching
  fixture end-to-end through substrate; tests for no implicit coercion.
  Domain IR name: BasicCore spike (hand IR OK; full dossier grammar optional).
  Bar: make test-adabasic green + spike note in lode/language-family/adabasic/
  or m3 drive log. Stop at prototype quality — no product claim.

C — Karda PROTOTYPE vertical:
  Beyond C1–C3: ArrayCore interpreter spike (map/filter/group/reduce over
  keyed rows + Kernel.Value); reduced C05 or C02 conservation-shaped host
  proof → accept/reject CPS; cost note if envelopes miss (Karda-as-library
  outcome allowed).
  Bar: make test-karda green + short S5 feasibility note.

D — CardaLog PROTOTYPE vertical:
  Beyond D1–D3: RelCore — typed facts, nonrecursive Horn, one mode,
  det/set semantics; join plan host-side; C01/C02 relational accept policy
  compiles; witness label/recheck host invariant.
  Bar: make test-cardalog green + S4 witness-placement note.
  Forbidden: unbounded Prolog / recursive stratified engine in UPLC.

INTEGRATION (controller):
  - make test-frontends green on integration branch after merging all four
  - PARALLEL-FE-TRACKS / PROGRAMME progress notes updated
  - Worktrees rebased onto integration after each substrate land
  - No ACL violations; no cross-FE library deps

OUT OF SCOPE (do not chase in this goal):
  - M4 full semantic depth for all languages
  - M5 tooling/LSP packaging completeness
  - M6 assurance packages / independent review
  - Promoting A/C/D to product track
  - Full dossier surface grammars for every construct
  - Full on-chain ScriptContext Data decode / TSelect
  - Fixing @zcode/tui (use zrun)
  - git push without explicit user permission

═══════════════════════════════════════════════════════════════════════
OPERATING LOOP
═══════════════════════════════════════════════════════════════════════

0. SETUP — Create/sync four worktrees; point panes at them; confirm
   zrun works once per pane with a trivial prompt.
1. STATUS — Per lane: missing M3 features vs already-shipped spikes.
2. DISPATCH — One bounded WORK ORDER per pane via zrun (parallel A+C+D;
   B always priority under contention). WORK ORDER must name worktree,
   branch, ACL, milestone, tests, stop conditions.
3. MONITOR — capture-pane; detect ACL breach, shared-cwd races, substrate
   edits, thrash → STOP + re-prompt.
4. VERIFY — make test-<lang> in that worktree; controller merges when green.
5. COMMIT — FE commits on FE branch; controller integration merge commits.
6. CONTINUE until all M3 bars above hold; then update_goal completed.

START NOW:
  1) Ensure worktrees + pane cwds
  2) Baseline make test-frontends on controller
  3) STATUS matrix A/B/C/D vs M3 rows
  4) Dispatch first M3 WORK ORDERs to GLM (not controller DIY)
```

---

## How to invoke

```text
/goal Complete M3 four-FE verticals per lode/language-family/m3/GOAL-FULL-M3-FE.md — GLM only in worktree panes
```

Or paste the full **Goal prompt** fence above into `/goal`.

---

## Relation to short spike goal

| Doc | Scope |
|-----|--------|
| `GOAL-DRIVE-FOUR-FE.md` | Early prototype milestones A1–A3 / C1–C3 / D1–D3 + PasCard host bridges |
| **`GOAL-FULL-M3-FE.md`** | Programme M3 vertical slices + isolation + GLM-only |

Mark spike goal complete ≠ languages complete. Use this file for the real M3 bar.
