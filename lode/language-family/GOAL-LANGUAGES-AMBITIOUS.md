# /goal — Ambitious four-language completion (dossier MVP + real semantics)

**Status:** **MVP complete (2026-08-06)** for §3 bars as `done`/`narrowed`
in [`LANGUAGE-READINESS.md`](./LANGUAGE-READINESS.md). Residual CEK/Constr
and bulk-UPLC work continues under explicit **NR-*** narrows — not silent
open WPs. Prefer this goal doc when the user wants real languages, not
residual checklists.  
**Last updated:** 2026-08-06  
**Calendar honesty:** multi-session drive; early “done” via smokes alone
remains a **process failure**.  
**Authority:** dossier `07`–`10` work packages + `PROGRAMME-PLAN.md` M3–M6
semantic bars + ADR-030/036/039.

---

## 0. What this goal is **not**

These are **already insufficient** and must **not** be used as completion:

| Prior “done” | Why it is not language completion |
|--------------|-----------------------------------|
| A1–A3 / C1–C3 / D1–D3 host spikes | Thin host IR only |
| M3 host verticals (`GOAL-FULL-M3-FE`) | Compile/smoke, not dossier surface |
| Programme residual A–E (`GOAL-PROGRAMME-FULL`) | Substrate + partial FE; SC-decode still blocked |
| `make test-frontends` green | Package existence ≠ language |

**Anti-early-exit (hard):**

1. Do **not** `update_goal(completed:true)` after smokes, portfolio gate docs alone, or Class A on stand-in CABOL files.
2. Every claimed language capability must have: **surface or domain IR as specified**, **tests calling shipped entry points**, **BE-009 observational eval on real paths** (not Unit-dummy-only for SC-dependent claims).
3. ScriptContext **Data decode** (or an equivalent pre-decoded host view API fed from real fixtures) is **in scope** for this goal for product-track claims.
4. A/C/D remain **prototypes** for *product marketing*, but for *this goal’s technical bar* they must still hit their dossier MVP packages (ABAS-0… / CLOG-0… / KARD-0…) — or the goal records an explicit **kill/narrow** decision with evidence, not silence.

---

## 1. Roles (unchanged product law)

| Language | Product law (ADR-030) | This goal’s technical bar |
|----------|----------------------|---------------------------|
| **PasCard** | Sole new **product** FE through M4 | Full dossier **PASC-0 … PASC-5** minimum; PASC-6 audit prep |
| **CABOL** | Compatibility product | Class A on family pin + **dedicated** C01–C06 family fixtures on shared backend |
| **AdaBasic** | Prototype until M4 gate | Dossier **ABAS-0 … ABAS-2** minimum (syntax+type+explain+vesting UPLC); ABAS-3+ if capacity |
| **CardaLog** | Prototype | Dossier **CLOG-0 … CLOG-2** minimum (finite RelCore + CPS MVP + one compiled vault/policy); CLOG-3+ preferred |
| **Karda** | Prototype; library fallback allowed | Dossier **KARD-0 … KARD-2** minimum (ArrayCore host + CPS MVP examples); if costs miss → **documented Karda-as-library** with PasCard embedding spike, still a deliberate outcome |

---

## 2. Shared substrate bars (must land; controller-owned)

These block “language done” claims that depend on chain context:

| ID | Requirement |
|----|-------------|
| **S-SC** | Kernel + backend path to decode or materialize **ScriptContext-shaped host views** for Spending (+ Minting for C06) from **fixture Data** (not only `Unit` dummy). FEs consume views; no TSelect in FE CPS. |
| **S-BE009** | BE-009 residual grows until all **claimed** FE showcases eval observationally; public suite progress documented; blocked classes listed. |
| **S-036** | At least C01 accept/reject agreement across **PasCard + CABOL** (+ any prototype that claims parity) on shared vectors; category agreement where KERN-010 rows live. |
| **S-032** | CABOL Class A on pin corpus + new family fixtures without silent golden rewrites. |
| **S-COST** | Product-track examples either pass pinned cost envelopes or are labeled `uncosted` / `not deployment-ready` in artifacts **and** docs. |

---

## 3. Per-language definition of done (technical)

### 3.1 PasCard — **product** (dossier PASC-0…PASC-5)

| WP | Done means |
|----|------------|
| **PASC-0** | Real grammar (Menhir or equivalent recursive descent with high-quality errors): units, types, spending validator, `require`, `case`/`if`; formatter or pretty-print; parse/error corpus ≥ 30 cases |
| **PASC-1** | Nominal Cardano types + records/variants/enums; schema declarations + fingerprint locks; host decoder/encoder reference for fixtures |
| **PASC-2** | Functions, locals, definite assignment, `if`/`case`, PasCore IR + host interpreter for scalar tests |
| **PASC-3** | Shared context decode path; CPS lower; **vesting C01** and **one-shot mint C06** compile **and** BE-009-eval against ScriptContext fixtures (accept + reject vectors) |
| **PASC-4** | Bounded list/set; bounded loops; threshold-treasury style example with cost note |
| **PASC-5** | All six purposes *stubs or real* as plan requires; source maps; blueprint/manifest path; CLI complete; LSP optional but diagnostics machine-readable |
| **PASC-6** | Negative/fuzz corpus; version freeze candidate doc (audit prep) |

**PasCard is not done** until PASC-0…PASC-3 are green with SC fixtures, and PASC-4…PASC-5 have concrete examples or explicit deferrals in a **language readiness report** (not silent).

### 3.2 AdaBasic — **prototype MVP** (ABAS-0…ABAS-2)

| WP | Done means |
|----|------------|
| **ABAS-0** | Full keyword surface grammar for contract/types/`DIM`/`REQUIRE`/`ACCEPT`/`REJECT`/IF/SELECT; parser errors with locations; formatter |
| **ABAS-1** | Nominal typing, no implicits, BasicCore, **explain** from IR (not string heuristics only) |
| **ABAS-2** | Vesting-style C01 teaching contract → UPLC + source map; BE-009 observational accept/reject on fixtures |
| **ABAS-3+** | Optional in this goal; if skipped, readiness report says so |

**External bar:** not “less precise PasCard” (dossier release criteria).

### 3.3 CardaLog — **prototype MVP** (CLOG-0…CLOG-2)

| WP | Done means |
|----|------------|
| **CLOG-0** | Typed facts, non-recursive rules, host interpreter, explanation tree |
| **CLOG-1** | Modes + det/semidet checker; duplicate-derivation diagnostics |
| **CLOG-2** | RelCore → CPS MVP; at least one recovery-vault / policy compiles to UPLC; witness recheck story; **no** unbounded Prolog in UPLC |
| **CLOG-3+** | Preferred (aggregates/negation); else readiness report |

### 3.4 Karda — **prototype MVP** (KARD-0…KARD-2) *or* library exit

| WP | Done means |
|----|------------|
| **KARD-0** | Scalar/vector/table types, axes/bounds, map/filter/reduce host + formatter |
| **KARD-1** | Shared Value + keyed lookup; mint/payout example |
| **KARD-2** | ArrayCore → CPS MVP; spending/minting examples compile; **cost measurement attempt**; if envelopes miss → **Karda-as-library** embedding in PasCard documented with working spike |
| **KARD-3+** | Preferred; else readiness report |

### 3.5 CABOL family

| Bar | Done means |
|-----|------------|
| **Family C01–C06** | Dedicated family fixtures (not only thematic stand-ins) under `test/family/` or `examples/family/` compiling on shared backend |
| **Class A** | UPLC identity backend≡legacy for that set |
| **Agreement** | C01 accept/reject vs PasCard reference model (ADR-036) |

---

## 4. Worktree + GLM discipline (hard — anti-regression)

| Role | Path | Implements |
|------|------|------------|
| Controller (Grok) | `…/cabol` | S-SC, S-BE009, S-036, S-032, merges, gates, readiness reports, WORK ORDERs |
| B PasCard | `…/cabol-pascard-<task>` `family/pascard-<task>` | PASC-* via GLM |
| A AdaBasic | `…/cabol-adabasic-<task>` `family/adabasic-<task>` | ABAS-* via GLM |
| C Karda | `…/cabol-karda-<task>` `family/karda-<task>` | KARD-* via GLM |
| D CardaLog | `…/cabol-cardalog-<task>` `family/cardalog-<task>` | CLOG-* via GLM |

### Always

1. FE code lands **only** in the matching worktree under the pane ACL.
2. Controller **writes WORK ORDERs** (acceptance tests + paths + non-goals)
   and **dispatches** through the exact-worktree guard in that cwd:
   ```bash
   skill_dir="$CABOL_CTRL_ROOT/.grok/skills/glm-lane"
   source "$skill_dir/scripts/glm-bounded-sync.sh"
   glm_bounded_start 1800 "$skill_dir/scripts/glm-dispatch.sh" \
     --lane pascard --task "$task" --cwd "$CABOL_PASCARD_ROOT" \
     --branch "$branch" --base "$base" --controller-root "$CABOL_CTRL_ROOT" \
     --wo path/to/WORK-ORDER.md --sync
   set +e
   glm_bounded_wait
   dispatch_ec=$?
   set -e
   test "$dispatch_ec" -eq 0
   ```
3. Controller **merges** after green `make test-<fe>` and updates
   `LANGUAGE-READINESS.md`.
4. Substrate gaps that block FE claims: controller implements first, then WO.

### Never

1. **Never** implement `src/pascard|adabasic|karda|cardalog` (or their
   tests/examples) in the controller tree as a shortcut.
2. **Never** four GLMs on one cwd. Setup: `m3/scripts/setup-fe-worktrees.sh`.
   Never use the retired shared `cabol-<lane>` / `family/<lane>-dev` lanes.
3. **Never** mark ambitious goal progress based only on controller DIY FE.

**Mirrored in project `Agents.md`** (“Language-family controller vs GLM”).
**2026-08-06:** session regressed by implementing PasCard surface in
controller; treat as process failure; resume via WORK ORDER + GLM only.

---

## 5. Living progress artifact (required)

Maintain **`lode/language-family/LANGUAGE-READINESS.md`** with a matrix:

```text
| WP / bar | Status | Evidence (commit, test name, log) | Blocker |
```

Update every session. Goal complete **only** when every row in §3 for PasCard PASC-0…3 and CABOL family C01 + every prototype MVP row is `done` or `narrowed` with ADR-030 writeup.

---

## 6. Goal prompt (paste into `/goal`)

```
GOAL: Ambitious four-language completion per
lode/language-family/GOAL-LANGUAGES-AMBITIOUS.md

Deliver REAL languages (dossier work packages), not residual checklists.

ANTI-EARLY-EXIT:
- Smokes, host IR spikes, M3 verticals, programme residual A–E, or
  make test-frontends alone NEVER complete this goal.
- Multi-month honesty; each session updates LANGUAGE-READINESS.md and continues.
- Product law: PasCard + CABOL product track; A/C/D prototype MVP or
  explicit kill/narrow with evidence.

MUST LAND:
1) Substrate S-SC: ScriptContext-shaped host views from fixture Data
   (Spending + Minting); FEs use No_fields / no TSelect.
2) S-BE009 / S-036: observational accept/reject on real fixture paths for
   every claimed showcase; C01 agreement PasCard↔CABOL.
3) PasCard PASC-0…PASC-3 mandatory (grammar, types/schemas, PasCore, C01+C06
   compiled+evaluated); PASC-4…PASC-5 with examples or written deferrals.
4) AdaBasic ABAS-0…ABAS-2 (surface+type+explain+vesting UPLC+eval).
5) CardaLog CLOG-0…CLOG-2 (finite RelCore+CPS MVP+one vault/policy).
6) Karda KARD-0…KARD-2 OR documented Karda-as-library spike with cost miss.
7) CABOL dedicated family C01–C06 fixtures + Class A on that set.
8) LANGUAGE-READINESS.md complete; readiness reports per FE; uncosted
   labeling where costs missing.

ORCHESTRATION:
- Grok controller: substrate, merges, gates, readiness docs only.
- GLM on isolated worktrees for all FE implementation.
- Never four agents on one cwd.

START:
1) Write/refresh LANGUAGE-READINESS.md from current tree (most WPs open).
2) Prioritize S-SC + PasCard PASC-0 grammar + CABOL family fixtures.
3) Dispatch GLM WORK ORDERs; verify with real tests + BE-009 eval.
4) Loop until §3 bars hold; only then completed=true.
```

---

## 7. Invoke

```text
/goal Ambitious four-language completion per lode/language-family/GOAL-LANGUAGES-AMBITIOUS.md — dossier MVP + SC fixtures + no early exit
```

Or paste the full §6 fence.

---

## 8. Relation to other goals

| Doc | Use |
|------|-----|
| **GOAL-LANGUAGES-AMBITIOUS.md** | **This** — dossier **MVP** |
| [`GOAL-FOUR-LANGUAGES-COMPLETE.md`](./GOAL-FOUR-LANGUAGES-COMPLETE.md) | **Full** PASC/ABAS/CLOG/KARD dossier completion (closes NR-*) |
| `GOAL-PROGRAMME-FULL.md` | Full M0–M6 programme residual (broader, easier to over-claim FE “done”) |
| `m3/GOAL-FULL-M3-FE.md` | Nested M3 vertical only |
| `m3/GOAL-DRIVE-FOUR-FE.md` | Nested early spikes only |

When the user wants **ambitious languages (MVP)**, use **this** file.  
When the user wants to **finish all four completely**, use
**GOAL-FOUR-LANGUAGES-COMPLETE.md**.
