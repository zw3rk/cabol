# /goal — Full Cardano Language Family Programme (M0→M6)

**Status:** Long-horizon **programme residual** (M0–M6 checklist).  
**For real language completion, prefer
[`GOAL-LANGUAGES-AMBITIOUS.md`](./GOAL-LANGUAGES-AMBITIOUS.md)** (stricter dossier MVP + SC fixtures).  
**Last updated:** 2026-08-06  
**Authority (single source):** `PROGRAMME-PLAN.md` v5.1 + dossier under
`lode/language-family/dossier/`.  
**Why this exists:** Prior `/goal` runs completed in hours because they
targeted **narrow prototype bars** (A1–A3, M3 host verticals). Those are
*phases*, not the programme. This goal is the **whole plan residual** —
still easier to over-claim FE “done” than the ambitious languages goal.

---

## 0. Do not finish early

| Anti-pattern (forbidden) | Correct behaviour |
|--------------------------|-------------------|
| Mark goal complete after FE package smokes green | Only complete when **§5 Definition of done** holds |
| Treat M3 host IR spikes as “languages shipped” | M3 verticals ≠ M4 depth ≠ M5 tooling ≠ M6 assurance |
| Skip BE-009-CONF / ADR-036 because “compile works” | **No M3 semantic exit** without BE-009-CONF (plan §M3) |
| Promote A/C/D to product without M4 portfolio gate | ADR-030 pre-written narrow options only |
| DIY FE code in controller | GLM on isolated worktrees; controller owns substrate |
| Close goal without portfolio gate writeups | M3 and M4 gates produce **scheduled ADR-030 decision docs** |

**Minimum calendar honesty:** this is multi-week / multi-session work.
If a session lands one phase, **update progress and continue** — do not
declare the programme done.

---

## 1. Honest inventory (2026-08-06) — start from residual, not zero

| Phase | Plan claim | In-repo reality (approx.) | Residual for *this* goal |
|-------|------------|---------------------------|---------------------------|
| **M0** | Tagged baseline, policies, inventory | **Closed** (`m0/M0-EXIT.md`, `family-baseline-0`); second-env partial; known test fails inventoried | Keep baseline discipline; no Midnight mix |
| **M1** | Full backend productize | **Mostly landed** on audit line: `compile_from_cps`, Cps_builder, Mock, diagnostics, BE-009 MV, Class A reports; BE-009-CONF **honest/partial** | Harden BE-009-CONF to empty divergence for C01–C06 classes; BE-010 continuous; BE-014/ADR-031 “stable” label only when plan says so; CABOL migration ADR-032 Class A depth |
| **M2a** | MVP kernel for C01 | **Mostly landed**: Types, Value, Spending, Interval, Bounds, Credential, Schema stub, Rejection subset | Fill KERN gaps for real C01; no FE-duplicated V3 indices |
| **M2b** | Full kernel + ADR-036 suite | **Partial / open** | Purpose views for C06+; schema lock identity (ADR-038); full rejection taxonomy; **KERN-010** executable ADR-036 suite |
| **M3** | FE verticals + portfolio gate | **Host verticals GLM-merged** (PasCard product slice; A/C/D prototypes). **Not** full M3 semantic exit | Surface depth, formatters, source maps, **observational agreement via BE-009**, M3 portfolio gate **decision document** |
| **M4** | Language semantic depth | **Open** | PasCard C01→C02→C03→C06 depth; CABOL family fixtures; A/C/D only if gate advances |
| **M5** | Tooling / packaging | **Open** (CLI stubs only) | Shared CLI protocol, LSP foundation, CIP-57/171, lockfiles, repro bundle |
| **M6** | Assurance preview | **Open** | Evidence packages, SBOM, independent review path, maintenance-cost assessment |

Spikes S4/S5 have **prototype** answers (RelCore/ArrayCore host); cost envelopes and full witness placement for *on-chain* remain open.

---

## 2. Workstreams (parallel ownership — do not collapse)

| ID | Owns | Implementer |
|----|------|-------------|
| W0 | Programme, merge-back, CI, gates | Controller (Grok) |
| W1 | Backend platform | Controller + GLM substrate worktrees if needed |
| W2 | Kernel / ABI | Controller + GLM kernel slices |
| W3 | Corpus / harness / ADR-036 | Controller + GLM harness |
| W4 | CABOL compat ADR-032 | Controller priority |
| W5 | **PasCard product** | GLM pane B / `cabol-pascard-<task>` |
| W6 | AdaBasic prototype | GLM pane A / `cabol-adabasic-<task>` |
| W7 | CardaLog prototype | GLM pane D / `cabol-cardalog-<task>` |
| W8 | Karda prototype | GLM pane C / `cabol-karda-<task>` |
| W9 | Tooling / LSP | Controller schedules after M4 progress |
| W10 | Assurance / cost era | Controller schedules for M5–M6 |

**Product claim through M4:** CABOL + PasCard only (PROGRAMME-PLAN).

---

## 3. Isolation (mandatory)

| Role | Branch | Worktree |
|------|--------|----------|
| Controller / integration | `audit/2026-06-17-findings` | `…/cabol` |
| A AdaBasic | `family/adabasic-<task>` | `…/cabol-adabasic-<task>` |
| B PasCard | `family/pascard-<task>` | `…/cabol-pascard-<task>` |
| C Karda | `family/karda-<task>` | `…/cabol-karda-<task>` |
| D CardaLog | `family/cardalog-<task>` | `…/cabol-cardalog-<task>` |
| Optional substrate | `family/m1-*` / `family/m2-*` | existing m1/m2 worktrees |

Setup: `m3/scripts/setup-fe-worktrees.sh`.  
Dispatch: headless zcode (`ELECTRON_RUN_AS_NODE` + `zcode.cjs`) with `--cwd` =
worktree; panes may tail logs. **Never four GLMs on one cwd.**

---

## 4. Phase completion bars (must all pass eventually)

### Phase A — Substrate hardening (M1 residual + M2b)

- [ ] BE-009-CONF artifact: empty known-divergence for semantic classes used by C01–C06 (or explicit blocked list + no FE “semantic exit” claims)
- [ ] BE-010 determinism harness green in CI path documented
- [ ] ADR-031 backend contract published; “stable” only per plan rules
- [ ] ADR-032 Class A: representative CABOL examples backend ≡ legacy UPLC (maps policy documented)
- [ ] M2b: remaining purpose views as needed; schema lock policy per ADR-038; KERN-009b taxonomy
- [ ] KERN-010 design note + suite skeleton for rejection categories (ADR-036)

### Phase B — True M3 semantic exit (not host-only)

For **PasCard** (product) and each participating prototype FE:

- [ ] Showcase contracts C01 (+ C06 for PasCard non-Spending) compile under `No_fields`
- [ ] **Accept/reject observational agreement** on generated ScriptContexts via **in-tree BE-009** (not “artifacts Some” alone)
- [ ] Source maps + artifact versions where required
- [ ] Malformed ≠ reject discipline for surface
- [ ] No FE codegen glue copy; no private Value/kernel forks
- [ ] **M3 portfolio gate writeup** (`lode/language-family/m3/PORTFOLIO-GATE.md`): ADR-030 decision for A/C/D (keep prototype / narrow / freeze)

### Phase C — M4 product depth

- [ ] PasCard: C01→C02→C03→C06 progression with tests; bounded collections; audit-normal where specified
- [ ] CABOL: family fixtures C01–C06 consume shared backend without breaking ADR-032
- [ ] A/C/D: only deepen per gate decision (FOR EACH / modes / axes etc.)
- [ ] **M4 portfolio gate writeup** (`lode/language-family/m4/PORTFOLIO-GATE.md`)

### Phase D — M5 tooling

- [ ] Per-language CLIs + shared diagnostic envelope
- [ ] Formatter(s) for product-track surface
- [ ] CIP-57 / CIP-171 emission paths as plan requires
- [ ] Corpus/equivalence command; lockfiles; repro notes

### Phase E — M6 assurance preview

- [ ] Per-language evidence package outline (dossier 10 items)
- [ ] Programme: ADR-032 delta, ADR-031 stability, SBOM/license, purpose matrix, ADR list
- [ ] Independent reviewers identified (booked if heading to release)
- [ ] Maintenance-cost assessment one-pager

### Programme DoD (PROGRAMME-PLAN §14, expanded)

- [ ] M0–M3 complete for PasCard product + backend service + BE-009 gate usable
- [ ] CABOL ADR-032 green on shared backend for claimed Class A set
- [ ] C01 accept/reject agreement across participating languages; category agreement where KERN-010 live
- [ ] Schema locks + deterministic artifacts
- [ ] Independent senior review package path defined
- [ ] M4 product depth for PasCard (+ CABOL fixtures)
- [ ] M5 tooling minimum for product-track release claim *or* explicit “uncosted / not deployment-ready” labeling everywhere required
- [ ] M6 assurance preview pack assembled

**Full five-language commercial support is still not required** — but **all
programme phases M0–M6 for the product track + honest prototype outcomes**
are.

---

## 5. Operating loop (every session)

1. **STATUS** — Update `lode/language-family/PROGRAMME-STATUS.md` (create if missing): phase, % residual, blockers.
2. **PICK** — Highest unfinished phase in order A→E; within phase, B (PasCard) > substrate > A/C/D.
3. **DISPATCH** — One bounded WORK ORDER to GLM worktree (or controller for kernel/backend).
4. **VERIFY** — Named make targets; for semantic claims, BE-009 eval path required.
5. **MERGE** — FE branches → integration after green; never cross-merge FEs.
6. **GATE** — When phase bar met, write gate doc; do **not** jump to goal-complete.
7. **CONTINUE** until §4 Programme DoD checklist is fully checked.

---

## 6. Goal prompt (paste into `/goal`)

Copy everything inside the fence:

```
GOAL: Execute the FULL Cardano Language Family Programme (PROGRAMME-PLAN.md
v5.1) from residual M1/M2 through M6 assurance preview — not a single FE
spike. Authority: lode/language-family/GOAL-PROGRAMME-FULL.md +
PROGRAMME-PLAN.md + dossier/.

═══════════════════════════════════════════════════════════════════════
ANTI-EARLY-EXIT (hard)
═══════════════════════════════════════════════════════════════════════

Do NOT call update_goal(completed:true) when only FE host verticals or
make test-frontends is green. Completion requires GOAL-PROGRAMME-FULL.md
§4 Programme DoD (Phases A–E). After each session: progress note +
continue. Premature completion is a process failure.

Short historical goals (GOAL-DRIVE-FOUR-FE, GOAL-FULL-M3-FE) are nested
phases only — already partly done; residual work continues under THIS goal.

═══════════════════════════════════════════════════════════════════════
ROLE SPLIT
═══════════════════════════════════════════════════════════════════════

GROK (controller, …/cabol on audit/2026-06-17-findings):
  - Plan, STATUS, gates, merges, substrate (src/kernel, src/backend),
    CABOL ADR-032, corpus harness ownership, docs, WORK ORDERs
  - NEVER implement FE packages (src/{pascard,adabasic,karda,cardalog})
  - NEVER “just finish PasCard in controller” — see Agents.md hard law
    and GOAL-LANGUAGES-AMBITIOUS §4 (2026-08-06 regression note)

GLM (worktrees via headless zcode --cwd / fe-worker-pane.sh zrun):
  - ALL FE implementation on exact `family/<lane>-<task>` worktrees
  - Optional kernel/backend slices only if controller assigns substrate WO

Isolation: one `cabol-<lane>-<task>` / `family/<lane>-<task>` pair per task.
Never four agents on one cwd. Use explicit `setup-fe-worktrees.sh` arguments.
Dispatch only through `fe-task-guard.sh` or a launcher that invokes it.

═══════════════════════════════════════════════════════════════════════
PHASE ORDER (do not skip gates)
═══════════════════════════════════════════════════════════════════════

Phase A — Substrate residual
  BE-009-CONF toward empty divergence for C01–C06 classes; BE-010;
  ADR-031/032 depth; M2b kernel (purposes, schema lock ADR-038, KERN-009b);
  KERN-010 design + suite skeleton for ADR-036 categories.

Phase B — True M3 semantic exit
  Observational accept/reject via BE-009 (not compile-only) for PasCard C01/C06
  and participating prototype showcases; formatters/maps as required;
  M3 PORTFOLIO-GATE.md (ADR-030 decisions for A/C/D).

Phase C — M4 product depth
  PasCard C01→C02→C03→C06; CABOL family fixtures; deepen A/C/D only per gate;
  M4 PORTFOLIO-GATE.md.

Phase D — M5 tooling
  CLIs, diagnostic envelope, CIP-57/171 paths, corpus/equivalence, lockfiles,
  uncosted labeling discipline.

Phase E — M6 assurance preview
  Evidence packages, SBOM/license, reviewer path, maintenance-cost note.

═══════════════════════════════════════════════════════════════════════
PRODUCT VS PROTOTYPE
═══════════════════════════════════════════════════════════════════════

Through M4: product = CABOL + PasCard only.
AdaBasic / Karda / CardaLog = prototypes until M4 portfolio gate advances them
(ADR-030 narrow options allowed: teaching dialect; planner+witness;
Karda-as-library).

═══════════════════════════════════════════════════════════════════════
VERIFY DISCIPLINE
═══════════════════════════════════════════════════════════════════════

- Unit/make test-<lang> for package work
- Class A / ADR-032 for CABOL migration claims
- BE-009 in-tree eval for any “semantic agreement” claim
- Product-track cost: evaluate_costs Ok under pinned era+cost-model hash, else
  manifest says uncosted / not deployment-ready
- No silent golden rewrites; no Co-authored-by; no push without user ask
- Commit often with semantic messages; update PROGRAMME-STATUS.md each phase

═══════════════════════════════════════════════════════════════════════
START NOW
═══════════════════════════════════════════════════════════════════════

1. Read PROGRAMME-PLAN.md + GOAL-PROGRAMME-FULL.md inventory §1.
2. Write/refresh lode/language-family/PROGRAMME-STATUS.md with residual matrix.
3. Enter Phase A (or first incomplete phase); dispatch first WORK ORDER.
4. Operate STATUS→DISPATCH→VERIFY→MERGE→GATE→CONTINUE until Programme DoD.
5. Only then update_goal(completed:true) with gate docs + evidence paths.
```

---

## 7. How to invoke

**Short form (preferred):**

```text
/goal Full language-family programme M0–M6 residual per lode/language-family/GOAL-PROGRAMME-FULL.md — no early exit
```

**Or** paste the full §6 fence into `/goal`.

Nested short goals remain useful as **work orders inside a phase**, never as
programme completion criteria.

---

## 8. Related

| Doc | Role |
|-----|------|
| `PROGRAMME-PLAN.md` | Spec law |
| `GOAL-PROGRAMME-FULL.md` | **This file** — long goal |
| `m3/GOAL-FULL-M3-FE.md` | Nested M3 FE vertical only |
| `m3/GOAL-DRIVE-FOUR-FE.md` | Nested early prototype spikes only |
| `m0/` `m1/` `m2/` | Phase artefacts |
| `dossier/` | Language plans 07–10, parallel impl 12 |

---

## 9. Suggested first residual campaign (after invoking this goal)

1. **BE-009-CONF** expand + document C01–C06 coverage honestly  
2. **KERN-010 / ADR-036** harness skeleton + one C01 cross-language vector  
3. **PasCard** surface/depth toward real C01 observational eval  
4. **M3 portfolio gate** writeup (even if decision = keep prototypes)  
5. Then M4 PasCard C02/C03 — not another A1–A3-style spike loop  
