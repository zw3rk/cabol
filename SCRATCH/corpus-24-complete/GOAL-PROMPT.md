# /goal — CABOL Blaster corpus 24/24 exhaustive product-close

Paste everything below the line into `/goal` (or feed this file as the goal objective).

---

Drive the CABOL bank+CTF Blaster corpus from **17/24 product-closed to 24/24 product-closed** with **full exhaustive formal completion**. Work autonomously across sessions until done criteria pass or you hit a documented kill/escalation gate. Prefer less code; productize bank-agnostic infrastructure; never theatrical close.

## North star (done = all true)

1. `make blaster-status` / `python3 scripts/blaster_status.py --write` reports **`productClosedCount == 24`**.
2. `make test-blaster-status` **PASS** (anti-fake-close, vacuity, pure-ACCEPT, drift).
3. Every residual bank has:
   - real **`universal_lift` / `pinned_to_original`** (pin-using, constructive; passes theatrical detectors in `scripts/blaster_status.py`);
   - **fidelity** `exact|lifted`;
   - product path **`result == Valid`** with evidence under `test/blaster_evidence/<id>.json` (digest + required fields);
   - non-vacuous model; PROCEDURE residual still has **≥1 REJECT** (fixture floors in `FIXTURE_EROSION` / bank-09 min_reject 8 + required defect strings).
4. Directs (already 17) still green under product integrity:
   - `make test-blaster-product-integrity-structural`
   - `make test-blaster-axiom-allowlist`
   - optional resmoke: `make test-blaster-resmoke-baseline` when product landings change.
5. Docs honest: `lode/STATE.md`, `lode/GAPS.md` updated; **no 24/24 claim before registry says 24**.
6. Commits are high-quality, no `Co-authored-by` / robot trailers; **never push** without explicit user permission.

## Current ground truth (do not re-litigate)

Registry: `lode/BLASTER_STATUS.{json,md}` (machine-derived; never hand-edit).

| Set | IDs | Status |
|-----|-----|--------|
| **Product-closed (17)** | bank-00,02,03,06,11,12,13; **ctf-01..10** | direct Valid; keep green |
| **Residual open (7)** | **bank-01,04,05,07,08,09,10** | pattern-closed only; **no** product-close |

Authoritative reads first:
- `lode/STATE.md` (dual-path vocabulary)
- `lode/GAPS.md` (Mode B / P11f / free-leaf limits)
- `lode/BLASTER_PIN_AUDIT.md`
- `scripts/blaster_status.py` (productClosed derivation + theatrical detectors)
- bank-09 pin close (NOT product-close): `SCRATCH/bank09-o5-retry/workdir/bank-09-twin-bank.blaster/CabolBlaster/P11Close.lean` — pin residual Halt via `blasterProven`; free-leaf + universal lift still OPEN

## Non-negotiables (hard kill if violated)

- **Formal methods only.** Residual banks are prover fixtures.
- **No Isolation A gutting.** Do not empty or shrink `RESIDUAL_IDS`. Do not gut PROCEDURE to pure ACCEPT.
- **No theatrical lifts:** residual:=True, unused `_hPin`, model-identity re-exports, docstring-only “lifts”, decorative pin blaster — all forbidden (`blaster_status` self-tests).
- **No claim 24/24** until machine registry says so.
- **No free-leaf blaster** without measured residual cutpoint shrink (bank-09 O5 hang history).
- **No second `#prep_uplc` co-host thrash** without dual-review ACCEPT.
- Prefer **productized** CEK/lift lemmas in `scripts/cabol_cek_*.lean.fragment` + patchers over one-off SCRATCH proofs.
- Project rules: TDD where applicable; master branch convention for *new* repos only; existing branch OK; **never push** without permission.

## Product-close definition (residual row)

A residual fixture product-closes only when **all** hold (derived in `blaster_status.py`):

```
productPath ∈ {direct, refinement}
∧ fidelity ∈ {exact, lifted}
∧ result == Valid
∧ evidence receipt present
∧ universal_lift == true   # residual path required
∧ bank PROCEDURE not pure ACCEPT (≥1 REJECT; erosion floors)
∧ model non-vacuous
```

Isolation A Valid / deep-pin pattern TheoremsDeep alone = **measured progress**, not product-closed.

## Campaign architecture (execute in order; re-plan after each phase gate)

### Phase 0 — Inventory & freeze baseline (≤1 session)

- Explore (read-only subagent): residual openReasons, deep_pin trees `test/blaster_bank{01,04,05,07,08,09,10}_deep_pin/`, evidence gaps, existing Lift/PropSpec/Theorems patterns from product-closed banks.
- Snapshot: `make blaster-status`; record productClosedCount (expect 17).
- Write short campaign ledger: `SCRATCH/corpus-24-complete/LEDGER.md` — per residual bank: blocker class, last measured residual head, lift status, next experiment.
- **Do not** start free-leaf blaster on bank-09 in this phase.

### Phase 1 — Universal infrastructure first (bank-agnostic)

Goal: one lemma/lift family usable by all residual banks before per-bank thrash.

Workstreams (parallelize with subagents where independent):

| Stream | What | Owner style |
|--------|------|-------------|
| **I1 CEK peel family** | Productized runSteps / IfThenElse 8-step / ifbound deep / force crush / data-list eval (already partial) — close gaps that fire on ≥2 residual banks | implement + `lake build` in workdirs |
| **I2 Lift chain shape** | Real `hyps → model → pinned residual → original residual` with pin-using `pinned_to_original`; match status detector names | plan then implement |
| **I3 Generator / prep** | Only if dual-review says generator change is necessary for pin-essential residual (single-prep composition preferred over second prep) | escalate before large gen edits |
| **I4 Evidence + Make wire** | After Valid: receipts in `test/blaster_evidence/`, regenerate status, product integrity gates | last mile |

Kill for Phase 1: inventing bank-specific theater; whole-stack pin lemmas with zero reuse; nested `simp [step]` peel pollution.

### Phase 2 — Residual bank close order (adaptive)

Default order (re-order after measurements; escalate if order wrong):

1. **Easiest / highest leverage first** — banks whose residual already shrinks with productized CEK (probe each with short named residual head).
2. **bank-10** (Isolation A Valid history; non-vacuous model) if lift is the only gap.
3. **bank-01,04,05,07,08** — parallelize **independent** lift proofs once I2 shape exists.
4. **bank-09 last among hard** — free-leaf product residual Halt + pin-essential universal lift; pin closed residual (`P11Close`) is a **lemma asset**, not product-close.

Per bank loop (strict):

```
name residual head → cutpoint lemmas → free or closed leaf Halt as needed
→ constructive lift (pin used) → product Theorems Valid receipt
→ make test-blaster-bank-NN-nix (or focused product path)
→ make blaster-status (count +1)
→ commit
```

Anti-patterns per bank:
- Hand-driving ~9k CEK steps in one declaration (stack overflow).
- Free-leaf blaster @600–900s without cutpoint shrink.
- Importing LiftKernel free-leaf paths known to hang.

### Phase 3 — Exhaustive verification matrix

After each residual becomes Valid+lifted:

- Full residual set: focused nix gates for bank-01/04/05/07/08/09/10.
- Direct matrix sample or full: `make test-blaster-direct-matrix-nix` if cost-feasible; else resmoke baseline + per-changed directs.
- `make test-blaster-status` green with **24/24**.
- `make test-blaster-pin-fidelity` if pin shapes changed.
- Update `lode/STATE.md` / `lode/GAPS.md` honestly.

### Phase 4 — Dual-review consensus before “done”

When registry first hits 24, **do not declare victory** until dual escalate ACCEPT:

1. Write `SCRATCH/corpus-24-complete/CLOSE-PACKAGE.md`: table of 24 fixtures, evidence digests, lift theorem names, axiom/print-axioms notes, what was productized.
2. Escalate (both if possible):
   - Codex: `codex exec -m gpt-5.6-sol` with read-only sandbox, prompt = close package + anti-fake-close checklist → AGREE YES/NO.
   - Claude: `claude -p --model opus` (or best available Opus / opus-class; if `opus-5` / current Opus alias exists use it) with tools off or read-only → AGREE YES/NO.
3. Fold blocking residuals; re-run status; re-escalate until both AGREE YES **or** document unresolved NO with evidence (do not fake YES).

## Subagent policy (use aggressively)

| Subagent | When |
|----------|------|
| **explore** (read-only) | Inventory residual banks, find lift/Theorems patterns, name residual heads, grep productize markers |
| **plan** (read-only) | Phase re-plan after kill/escalation; multi-bank close order; generator vs CEK vs lift choice |
| **general-purpose** | Implement CEK lemmas, lift theorems, patchers, evidence wiring; worktree isolation for risky multi-file productize |
| **Parallel** | Independent residual banks after shared I2 shape freezes; never two writers on same SCRATCH workdir |

Always: clear success criteria, exact paths, kill conditions, and “report measurements not speculation” in subagent prompts.

## Escalation policy (mandatory when stuck)

Escalate **before** thrashing (same failure class ≥2 times, or wall >~20–30m with no residual shrink, or product-close strategy ambiguity).

### When → who

| Situation | Escalate to | Why |
|-----------|-------------|-----|
| CEK multi-step equation design / residual head match | **Codex `gpt-5.6-sol`** first | Strong on schematic CEK cutpoints (Mode B 8-step ACCEPT history) |
| Architecture: generator vs prep vs lift chain | **Opus** (`claude -p --model opus` or opus-class) then Codex joint | Plan-level blockers |
| Free-leaf Halt strategy after pin Valid | **Both** dual review | Bank-09 historically dual-reviewed |
| Suspected fake-close / fidelity | **Both** adversarial | Integrity |
| Local implement stuck on Lean elaborator | Explore/plan subagents first; escalate only with **measured** goal term + log excerpt | Avoid speculation |

### How to escalate (record everything under `SCRATCH/corpus-24-complete/escalate/<topic>/`)

Write a tight PROMPT.md (facts only: measured residual, lemmas, logs, kill history). Then:

```bash
# Codex — formal methods / CEK / product-close strategy (xhigh when available)
mkdir -p SCRATCH/corpus-24-complete/escalate/<topic>/codex
codex exec -m gpt-5.6-sol --sandbox read-only \
  "$(cat SCRATCH/corpus-24-complete/escalate/<topic>/PROMPT.md)" \
  | tee SCRATCH/corpus-24-complete/escalate/<topic>/codex/full.log

# Claude Opus — architecture / lift integrity (tools off for pure review)
mkdir -p SCRATCH/corpus-24-complete/escalate/<topic>/opus
claude -p --model opus --tools "" \
  "$(cat SCRATCH/corpus-24-complete/escalate/<topic>/PROMPT.md)" \
  | tee SCRATCH/corpus-24-complete/escalate/<topic>/opus/out.md
```

If `opus` alias is unavailable, use the strongest available Claude Opus-class model (`opus-4`, `opus-5`, or project default documented in CLI); record exact model in the log. Prefer dual review: fold Codex + Opus independently, then implement only **intersection ACCEPT**.

Escalation prompt must demand:
- Executive verdict ≤15 lines: ACCEPT / REVISE / REJECT
- Concrete next 1–3 experiments with kill gates
- Explicit anti-fake-close check
- No implementation unless asked

## Work hygiene

- Prefer Nix / `make` targets; workdirs under `SCRATCH/` for experiments; productize into `scripts/` + generators when green.
- Regular high-quality commits on the active branch; no force-push; no push without permission.
- Update `update_goal` progress after each bank close / phase gate / escalation.
- When blocked after 3+ genuine failed attempts on the same class: write handover in LEDGER + escalate; do not invent root causes.

## Kill / leave gates (honest stop is better than fake 24)

Leave residual pattern-closed and document if:
- Free-leaf product residual cannot Halt without new CEK substrate and dual review REJECTS the proposed substrate twice.
- Only path to Valid is Isolation A gutting or empty RESIDUAL_IDS.
- Pin is non-essential (residual Valid from hyps alone) and dual review says lift cannot be pin-essential without defect erosion.

Then: registry stays <24; GAPS/STATE updated; campaign status = **blocked with evidence**, not silent abandon.

## Progress reporting (every substantial turn)

1. productClosedCount N/24  
2. Banks closed this turn + evidence paths  
3. Residual still open + current blocker class  
4. Escalations fired / outcomes  
5. Next single experiment + kill gate  
6. Commands run + exact outcomes  

## First actions when this goal starts

1. Read `lode/BLASTER_STATUS.md`, `lode/STATE.md` head, `lode/GAPS.md` P11f + residual sections, `scripts/blaster_status.py` productClosed rules.
2. Spawn **explore** subagent: per residual bank (01/04/05/07/08/09/10) summarize deep_pin lift presence, openReasons, last evidence, known SCRATCH workdirs.
3. Spawn **plan** subagent: Phase 1/2 order with kill gates given explore report.
4. Implement Phase 1 highest-leverage item only after plan ACCEPT (or self-plan if explore is unambiguous).
5. Escalate early if plan cannot choose between free-leaf CEK vs lift-first for bank-09.

## Explicitly out of scope until 24/24 product-closed

- Claiming corpus complete from pin-only bank-09 `P11Close`
- Emptying RESIDUAL_IDS / Isolation A reclassification theater
- Pushing to remote
- New markdown sprawl outside `SCRATCH/corpus-24-complete/` + required lode STATE/GAPS updates
- Unrelated compiler features

---

**Success one-liner:** Machine registry 24/24 product-closed, anti-fake-close green, dual-review ACCEPT on close package — every bank and CTF blasterized and product-proven without theater.
