# /goal — Full completion of PasCard, AdaBasic, CardaLog, and Karda

**Status:** **OPEN — full completion drive** (supersedes MVP “done/narrowed”
as the *completion* bar for these four FEs)  
**Last updated:** 2026-08-10<br>
**Calendar honesty:** multi-session / multi-week. Finishing in one day is a
**process failure**.  
**Authority:** dossier `07`–`10` **full** work packages + release criteria;
[`PROGRAMME-PLAN.md`](./PROGRAMME-PLAN.md); substrate ADRs; live
[`FULL-COMPLETION-STATUS.md`](../FULL-COMPLETION-STATUS.md). The older
[`FOUR-COMPLETE-STATUS.md`](./FOUR-COMPLETE-STATUS.md) is a frozen milestone
snapshot and remains historical evidence.

**Related (not sufficient):**

| Doc | Why it is not this goal |
|-----|-------------------------|
| [`GOAL-LANGUAGES-AMBITIOUS.md`](./GOAL-LANGUAGES-AMBITIOUS.md) | Dossier **MVP** only; left NR-* residuals open |
| [`GOAL-PROGRAMME-FULL.md`](./GOAL-PROGRAMME-FULL.md) | M0–M6 programme residual; easier to over-claim FE “full” |
| M3/M4 portfolio gates | Allowed A/C/D as **prototypes** — this goal **finishes** their dossier WPs |

---

## 0. What “full completion” means

For **each** of PasCard, AdaBasic, CardaLog, and Karda:

1. **Every dossier work package** listed in §3 is closed in
   `FULL-COMPLETION-STATUS.md` with evidence (commit, test name, log) — **not**
   silent `narrowed` unless the user later rewrites this goal. The frozen
   `FOUR-COMPLETE-STATUS.md` remains the earlier package-level snapshot.
2. Claims that depend on chain context use **real ScriptContext Data paths**
   (decode into CEK **or** a substrate API that is observationally equivalent
   on shared fixture **Data blobs**), not Unit-dummy-only forever.
3. **BE-009 / `Eval_reference`** (or successor) observational accept **and**
   reject on every showcase listed in §3 for that language.
4. **Tooling + audit preview** packages for that language are landed (CLI,
   diagnostics, maps/blueprint as dossier requires, negative/fuzz corpus or
   explicit external-review pack).
5. **No test theater:** tests call shipped parse/compile/eval entry points.

**Product marketing** may still prefer PasCard + CABOL (ADR-030). This goal
is **technical full completion** of all four FE dossiers regardless.

### Explicitly closed residuals (must not remain open)

These MVP **NR-*** items from `LANGUAGE-READINESS.md` are **in scope to finish**:

| ID | Must become |
|----|-------------|
| **NR-SC-DATA-CEK** | Landed SC Data → host view / CEK path; C01/C06 (+ C02 where claimed) on shared Data fixtures |
| **NR-CONSTR-CEK** | Constr payload field projection available without FE TSelect glue |
| **NR-BULK-UPLC** | On-chain list fold (PasCard PASC-4) **and** ArrayCore bulk UPLC **or** Karda KARD-2+ with measured costs (library exit **revoked** as full-complete outcome) |
| **NR-PASC-ART** | PASC-5 maps/blueprint/CLI/cost report; PASC-6 audit preview |

**Anti-early-exit (hard):**

1. Do **not** `update_goal(completed:true)` on smokes, host IR, MVP readiness,
   Class A stand-ins, or portfolio gates that leave NR-* open.
2. Do **not** complete while any §3 WP is `open` / `partial` / `narrowed`.
3. Do **not** re-narrow Karda to library-only for this goal’s DoD.
4. Multi-session: each session updates `FULL-COMPLETION-STATUS.md` and continues.

---

## 1. Orchestration (mandatory) — coordinator → middle-manager → GLM

```
Coordinator (Grok main, …/cabol)
    │  substrate WOs first when blocked
    │  spawn 4 middle-managers concurrently
    ▼
┌───────────────┬───────────────┬───────────────┬───────────────┐
│ lane-pascard  │ lane-adabasic │ lane-karda    │ lane-cardalog │
│ middle-mgr    │ middle-mgr    │ middle-mgr    │ middle-mgr    │
│ (subagent)    │ (subagent)    │ (subagent)    │ (subagent)    │
└───────┬───────┴───────┬───────┴───────┬───────┴───────┬───────┘
        │ glm-lane skill│               │               │
        ▼               ▼               ▼               ▼
     GLM (zcode)     GLM (zcode)     GLM (zcode)     GLM (zcode)
     cabol-pascard-  cabol-adabasic- cabol-karda-    cabol-cardalog-
       <task>          <task>          <task>          <task>
     family/<lane>-<task> (one exact branch and worktree for each current task)
```

### Skill (do not reinvent)

**Load and follow:** [`glm-lane`](../../../.grok/skills/glm-lane/SKILL.md)
from the controller repository. This reviewed repository copy is authoritative.

| Role | Tooling |
|------|---------|
| Coordinator | `spawn_subagent` ×4 with `cwd` = worktree; merges; substrate |
| Middle-manager | bounded `glm-dispatch.sh --sync` → PG reap → `glm-review-prep.sh` + `make test-<lane>` |
| GLM | Guarded, bounded `glm-dispatch.sh --sync` with exact task identity |

### Hard process law

| Always | Never |
|--------|--------|
| One middle-manager + one GLM **per** worktree | Four GLMs on one cwd |
| Short WORK ORDERs + attach (avoid 524 timeouts) | Unbounded mega-prompts |
| Middle-manager **reviews** before PASS | Rubber-stamp empty logs |
| FE code only under ACL in worktree | Controller DIY `src/{pascard,adabasic,karda,cardalog}` |
| No `Co-authored-by` trailers | Mark goal complete from a lane |
| Merge only after middle-manager **PASS** + green tests | Silent golden rewrites |

### Worktrees

| Lane | Path | Branch | ACL (write) | Test |
|------|------|--------|-------------|------|
| PasCard | `…/cabol-pascard-<task>` | `family/pascard-<task>` | `src/pascard` `test/pascard` `examples/pascard` | `make test-pascard` |
| AdaBasic | `…/cabol-adabasic-<task>` | `family/adabasic-<task>` | `src/adabasic` `test/adabasic` | `make test-adabasic` |
| Karda | `…/cabol-karda-<task>` | `family/karda-<task>` | `src/karda` `test/karda` | `make test-karda` |
| CardaLog | `…/cabol-cardalog-<task>` | `family/cardalog-<task>` | `src/cardalog` `test/cardalog` | `make test-cardalog` |

Setup: `m3/scripts/setup-fe-worktrees.sh`.  
Middle-manager spawn template: §6 and `glm-lane` Mode A.

---

## 2. Phase plan (order is binding)

### Phase S — Substrate unlock (controller-owned; blocks FE “full SC” claims)

| ID | Requirement | Evidence |
|----|-------------|----------|
| **S1** | ScriptContext **Data** materialization / CEK-usable path for Spending + Minting fixtures (shared blobs) | Kernel/backend tests + fixture vectors |
| **S2** | Safe Constr **field** projection path usable from residual builder **without** FE TSelect | Kernel/backend + PasCard payload when-bind eval |
| **S3** | BE-009 growth for list/map builtins needed by C02-sc / C04 fold / C05 as claimed | `m1/BE-009-CONF.md` rows flip to exercised |
| **S4** | KERN-010 executable category agreement skeleton → live table for C01–C03 | `make test-kernel` + cross-FE pair |
| **S5** | Class A remains green on dedicated family set while bodies deepen | `make test-class-a-family` |

Do **not** start Phase L “full SC” WOs until S1–S2 land or FE WO is explicitly host-only residual (must not claim full).

### Phase L — Concurrent full language packages (four middle-managers)

Spawn **all four** middle-managers **in the same session wave** whenever
possible. Each manager runs a **queue of short WOs** covering §3 for its
language until every WP is `done`.

Coordinator:

1. Writes WO files under the controller-owned `m4/WO-FULL-<LANE>-*.md`
   path. Never copies a WO into an FE worktree.
2. Spawns four subagents with `glm-lane` loaded (prompt in §6).
3. Harvests PASS tips; merges; updates `FULL-COMPLETION-STATUS.md`.
4. Re-queues FAIL / residual WOs until §3 clear.

### Phase T — Tooling per language (M5-depth for each FE)

| Language | Minimum tooling bar |
|----------|---------------------|
| PasCard | CLI complete; source maps; blueprint/manifest path; cost report **or** only if era pinned |
| AdaBasic | CLI or documented invoke path; formatter; machine diagnostics |
| CardaLog | Planner/tooling surface (CLOG-6); diagnostics |
| Karda | Axis/key diagnostics; plan viewer or equivalent (KARD-6) |

### Phase A — Audit / assurance preview (dossier audit packages)

| Language | Audit bar |
|----------|-----------|
| PasCard | PASC-6: negative/fuzz corpus + version freeze candidate |
| AdaBasic | ABAS-5: audit preview pack |
| CardaLog | CLOG-7: audit preview |
| Karda | KARD-6: external review path items |

### Phase V — Full verification (before completed=true)

Run §5 verification plan end-to-end; every §3 WP `done`; no open NR-*.

---

## 3. Per-language definition of full done

Living matrix: **`../FULL-COMPLETION-STATUS.md`**.<br>
Dossier source of truth for package intent: `dossier/07`–`10`.

### 3.1 PasCard — **PASC-0 … PASC-6** (all)

| WP | Full done means |
|----|-----------------|
| **PASC-0** | Production Menhir (+ quality errors); pretty; large corpus; no “ISO Pascal” requirement but grammar covers dossier surface |
| **PASC-1** | Full nominal types/schemas; Host_codec; **Constr field binds** observational on residual path |
| **PASC-2** | Functions, DA, Host_eval; multi-path soundness for dossier examples |
| **PASC-3** | C01 **and** C06 compile+BE-009 accept/reject on **shared SC Data** (post-S1), not flat-only forever |
| **PASC-4** | Bounded list/set; **on-chain** bounded loops/folds; threshold treasury with **cost formula or pinned uncosted only if era missing** |
| **PASC-5** | Six purposes real enough for examples; **source maps, blueprint/manifest, CLI, cost report path** |
| **PASC-6** | Negative/fuzz corpus; freeze candidate doc |

**Release extras (dossier §23):** vesting, treasury, minting, escrow, state-continuation corpus; O0–O3 differential where harness exists; no CABOL AST dependency; shared backend only.

### 3.2 AdaBasic — **ABAS-0 … ABAS-5** (all)

| WP | Full done means |
|----|-----------------|
| **ABAS-0** | Full keyword surface + formatter + located errors |
| **ABAS-1** | Nominal typing, no implicits, BasicCore, **explain** from IR |
| **ABAS-2** | Vesting C01 UPLC + maps; BE-009 accept/reject on fixtures |
| **ABAS-3** | Choices, functions, **bounded loops** (FOR EACH with bound) |
| **ABAS-4** | Purposes + tooling (CLI/diagnostics) |
| **ABAS-5** | Audit preview pack |

### 3.3 CardaLog — **CLOG-0 … CLOG-7** (all)

| WP | Full done means |
|----|-----------------|
| **CLOG-0** | Typed facts, non-recursive rules, host interpreter, explain tree |
| **CLOG-1** | Modes + det/semidet; out-modes as dossier requires |
| **CLOG-2** | RelCore → CPS; vault/policy UPLC; no unbounded Prolog |
| **CLOG-3** | Aggregates and bags |
| **CLOG-4** | Stratified negation and witnesses |
| **CLOG-5** | Bounded recursion / closure |
| **CLOG-6** | Planner and tooling |
| **CLOG-7** | Audit preview |

### 3.4 Karda — **KARD-0 … KARD-6** (all) — **library exit revoked**

| WP | Full done means |
|----|-----------------|
| **KARD-0** | Array/table host + **surface/formatter** |
| **KARD-1** | Value + keyed lookup; mint/payout example |
| **KARD-2** | ArrayCore → **CPS bulk or measured residual emission** with **cost measurement** (not library-only) |
| **KARD-3** | Group / keyed tables; treasury payout; cost report |
| **KARD-4** | Bounded joins + fusion; audit-normal; source maps for fusion |
| **KARD-5** | Scans / higher-rank only with cost evidence |
| **KARD-6** | Tooling + audit preview |

If bulk UPLC remains impossible after honest cost campaign, stop and escalate to
user — **do not** silently re-narrow this goal to library exit.

### 3.5 Cross-language (controller + lanes)

| Bar | Full done means |
|-----|-----------------|
| CABOL family | Dedicated C01–C06 bodies deepened where needed; Class A green |
| Agreement | C01 accept/reject on **shared Data** (+ category agreement when KERN-010 live) |
| Readiness | `FULL-COMPLETION-STATUS.md` closes every WP; `LANGUAGE-READINESS.md` aligned |

---

## 4. Living status artifact

**Create/maintain:** [`FULL-COMPLETION-STATUS.md`](../FULL-COMPLETION-STATUS.md)

```text
| ID | Owner | State | Current evidence and dependency | Completion seam |
```

Use explicit evidence-backed states. **No `narrowed`** for §3 WPs under this
goal unless the user amends this file.

Update every session. Goal complete **only** when every §3 WP is `done` and
Phase V verification logs exist under the goal scratch dir.

---

## 5. Verification plan (must re-run before completed=true)

1. **Substrate:** S1–S5 evidence; BE-009-CONF no longer lists C02-msig-sc /
   SC-decode as blocked *if* those claims are made; capture `phase-s-*.log`.
2. **Per FE:** `make test-pascard|adabasic|cardalog|karda` green; showcase
   accept+reject observational; capture `full-<fe>.log`.
3. **Class A + agreement:** family harness + C01 agreement on shared Data;
   capture `class-a.log`, `c01-agreement.log`.
4. **Status matrix:** every §3 row `done` with evidence pointers;
   copy `FULL-COMPLETION-STATUS.md` to scratch.
5. **Orchestration proof:** four middle-manager runs + GLM dispatch logs
   (`glm-lane` logdirs); no FE-only commits authored solely in controller cwd.
6. **Anti-theater audit:** sample tests call shipped modules; no hardcoded
   fake agreement.

---

## 6. Goal prompt (paste into `/goal`)

```
GOAL: Full completion of PasCard, AdaBasic, CardaLog, and Karda per
lode/language-family/GOAL-FOUR-LANGUAGES-COMPLETE.md

Close ALL dossier WPs (PASC-0…6, ABAS-0…5, CLOG-0…7, KARD-0…6).
Revoke MVP narrows (NR-SC-DATA-CEK, NR-CONSTR-CEK, NR-BULK-UPLC, NR-PASC-ART)
as acceptable end states. Karda library exit is NOT full completion.

ANTI-EARLY-EXIT:
- Smokes, MVP readiness, programme residual, host IR, Class A stand-ins alone
  NEVER complete this goal.
- Multi-session honesty; update FULL-COMPLETION-STATUS.md every session.
- No update_goal(completed) while any §3 WP is open/partial/narrowed/blocked.

ORCHESTRATION (mandatory):
- Coordinator (Grok): substrate Phase S; merges; gates; status docs.
  NEVER implement src/{pascard,adabasic,karda,cardalog} in controller cwd.
- Spawn ONE middle-manager subagent per lane concurrently
  (cwd = cabol-{pascard,adabasic,karda,cardalog}).
- Each middle-manager MUST load skill glm-lane
  (`<controller-root>/.grok/skills/glm-lane/SKILL.md`, the authority):
  write short WORK ORDERs → glm-dispatch → glm-wait → glm-review-prep +
  make test-<lane> → PASS/FAIL report. Max 2 repair WOs per slice.
- GLM does implementation under ACL only. Middle-manager reviews (no rubber-stamp).

PHASE ORDER:
  S substrate unlock (SC Data, Constr fields, BE-009 growth, KERN-010 live)
  L concurrent full WP queues on four lanes
  T tooling per language
  A audit previews
  V full verification §5

START:
1) Create/refresh FULL-COMPLETION-STATUS.md from tree (mark honest open residual).
2) Land Phase S blockers or honesty-block FE SC claims until S1–S2 ready.
3) Spawn four middle-managers with first WO batch each; loop harvest/merge.
4) Continue until §3 all done + §5 green; only then completed=true.
```

### Middle-manager spawn prompt (template)

```
Load and obey skill: <controller-root>/.grok/skills/glm-lane/SKILL.md.
The controller repository copy is authoritative; do not fall back to `~/.grok`.

You are MIDDLE-MANAGER for lane <NAME>, not the implementer.
cwd is the isolated worktree. ACL: <paths>. Test: make test-<name>.

Goal authority: lode/language-family/GOAL-FOUR-LANGUAGES-COMPLETE.md §3.<N>
Status file: lode/FULL-COMPLETION-STATUS.md (read; do not mark goal complete).

WORK QUEUE (short WOs; one slice at a time):
1) <path or inline WO>
…

For each WO: glm-dispatch → glm-wait → glm-review-prep + make test →
repair WO at most twice if FAIL.

Return:
  VERDICT: PASS|FAIL
  LANE: …
  TIP: <sha>
  TESTS: <one line>
  COMMITS: …
  WPS_ADVANCED: <list>
  RESIDUALS: …
  REVIEW: <dossier path>
```

---

## 7. Invoke

```text
/goal Full completion of PasCard AdaBasic CardaLog Karda per
lode/language-family/GOAL-FOUR-LANGUAGES-COMPLETE.md — four concurrent
middle-managers each driving GLM via glm-lane; no MVP narrows as end state
```

Or paste the §6 fence.

---

## 8. Operating loop (every session)

1. **STATUS** — Update `FULL-COMPLETION-STATUS.md`.
2. **SUBSTRATE** — If FE blocked on S1–S3, controller lands substrate first.
3. **SPAWN** — Four middle-managers (or fewer only if a lane is fully `done`).
4. **HARVEST** — Merge PASS tips; never cross-merge FE packages carelessly.
5. **VERIFY** — Named make targets + observational eval for claimed showcases.
6. **CONTINUE** until §3 + §5; only then `update_goal(completed:true)`.

---

## 9. Relation to other goals

| Doc | Use |
|------|-----|
| **GOAL-FOUR-LANGUAGES-COMPLETE.md** | **This** — full dossier completion, all four FEs |
| `GOAL-LANGUAGES-AMBITIOUS.md` | Nested MVP (already landed; residuals reopen here) |
| `GOAL-PROGRAMME-FULL.md` | Broader M0–M6 programme residual |
| `glm-lane` skill | Middle-manager dispatch/review protocol |

When the user asks to **finish all four languages completely**, always use
**this** file.
