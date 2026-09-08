# /goal — Tier-1 + Tier-2 residual backlog to full completion

**Status:** **OPEN — product-hard residual drive**  
**Last updated:** 2026-08-07  
**Calendar honesty:** multi-session / multi-week. One-day finish = process failure.  
**Baseline:** residual-bar §3 close from
[`GOAL-FOUR-LANGUAGES-COMPLETE.md`](./GOAL-FOUR-LANGUAGES-COMPLETE.md) +
living [`FOUR-COMPLETE-STATUS.md`](./FOUR-COMPLETE-STATUS.md) (W6–W16).  
**This goal does not re-litigate residual-bar WPs.** It drives the **next bar**:
Tier 1 (parity / SC / tooling) and Tier 2 (real bulk recursion / multi-column).

**Living status for this goal:** create/maintain
[`TIER12-RESIDUAL-STATUS.md`](./TIER12-RESIDUAL-STATUS.md) (all backlog IDs
`open` | `partial` | `done` | `blocked` with evidence).

**Related (not sufficient alone):**

| Doc | Relation |
|-----|----------|
| [`GOAL-FOUR-LANGUAGES-COMPLETE.md`](./GOAL-FOUR-LANGUAGES-COMPLETE.md) | Residual-bar §3 — **baseline**, not this DoD |
| [`FOUR-COMPLETE-STATUS.md`](./FOUR-COMPLETE-STATUS.md) | Snapshot of residual-bar close |
| [`LANGUAGE-READINESS.md`](./LANGUAGE-READINESS.md) | MVP + full-goal NR history |

---

## 0. What “Tier 1+2 full completion” means

### 0.1 Tier 1 — parity / honesty product (must all be `done`)

| ID | Work | Owner lane / role | Done means |
|----|------|-------------------|------------|
| **X1** | Product **CABOL** C01 residual SC Data CEK (not host-IF only) | **Controller** substrate + family tests | Shared fixture Data → CABOL path observational accept/reject via `Eval_reference` / `evaluate_validator_with_data` with field-dependent outcomes; update `c01-agreement` summary |
| **X2** | Shared **SC list / multi-asset Value** materialization usable from residual | **Controller** `src/kernel` (+ backend CEK as needed) | Documented field paths; tests round-trip fixtures; FEs can project ≥1 list (outputs or inputs) + lovelace without teaching fee-hack alone |
| **A1** | AdaBasic **real Tx.Outputs FOR EACH** residual (decode SC Data) | **adabasic** (+ X2 unlock) | Surface/IR FOR EACH over outputs derived from SC Data blob; accept/reject via `evaluate_validator_with_data`; no host-only `DIM outs AS TX_OUTPUTS = [1,5]` as sole path |
| **L2** | CardaLog **SC / Tx-shaped residual relations** | **cardalog** (+ X2 unlock) | Residual policy uses SC-derived Data (or shared blob fixtures) under BE-009 accept/reject; not host-bool-only |
| **K3** | Karda **surface language** (minimal DSL + pretty) | **karda** | Parse/pretty + round-trip for table/query surface; residual compile from surface entry points |
| **K4** | Karda **product CLI** (compile/eval/cost/version) | **karda** | Public binary like peers; tests invoke CLI (dune deps so **no Skip**); ACL `src/karda` + `test/karda` |
| **A5** | AdaBasic **blueprint / CIP-57-shaped artifact** path | **adabasic** | Compile emits blueprint JSON (pluc hex when available, honest stub flag); CLI or API tested |
| **L5** | CardaLog **pluc cost suite** | **cardalog** | `pluc --costs-stdout` path for residual compile; cpu/mem > 0 when pluc on PATH; tests skip only if pluc absent |

### 0.2 Tier 2 — “real bulk” (must all be `done` or user-escalated in writing)

| ID | Work | Owner | Done means |
|----|------|-------|------------|
| **X6** | Policy + implementation for **recursive / bounded-recursive list walk** (not only N≤8 unroll) | **Controller** backend/CPS (+ FE consumers) | Documented bound (e.g. protocol max or static bound check); residual or CEK path with recursive walker **or** `chooseList` style; tests accept/reject; size growth characterized |
| **P1** | PasCard **list fold** using X6 (or honest escalate if X6 blocked) | **pascard** | Residual/list-walk not limited to fixed host N only when X6 lands; observational tests |
| **K1** | Karda **recursive table kernels** (map/filter/group/join over rows) using X6 | **karda** | Residual or CEK bulk over table-shaped Data beyond unrolled N≤8; pluc cost measurement |
| **K2** | Karda **multi-column row** residual schema | **karda** | Rows as Constr with ≥2 fields (e.g. key bytes + lovelace); residual project + fold; accept/reject |

**Escalation (Tier 2 only):** if recursive CEK/codegen is honestly impossible after a measured campaign, stop and escalate to user with evidence log — **do not** silently re-narrow to N≤8 forever while claiming Tier 2 done.

### 0.3 Explicitly out of this goal (Tier 3 — do not block)

- External third-party audit signatures  
- Full commercial BASIC / ISO Pascal / full Datalog product marketing  
- LSP for all four  
- Clean git push / public release train  
- Era-pinned deployment cost envelopes beyond pluc teaching measure (unless free with X6)

### Anti-early-exit (hard)

1. Do **not** `update_goal(completed:true)` while any Tier-1 ID is `open`/`partial`.  
2. Do **not** complete Tier 2 while any of X6/P1/K1/K2 is open unless user wrote escalate acceptance.  
3. Do **not** claim “real Tx.Outputs” while host literal lists remain the only path.  
4. Do **not** controller-DIY `src/{pascard,adabasic,karda,cardalog}` — FE only via worktrees + middle-managers.  
5. Multi-session: update `TIER12-RESIDUAL-STATUS.md` every wave.

### No test theater

Tests must call **shipped** parse/compile/eval/CLI entry points. No hardcoded agreement; no empty `source_map` length-only theater; no Skip of CLI binaries when dune can depend on them.

---

## 1. Orchestration (mandatory)

```
Coordinator (Grok, …/cabol)
    │  Phase S substrate first when FE blocked (X1, X2, X6)
    │  spawn 4 middle-managers concurrently
    ▼
┌───────────────┬───────────────┬───────────────┬───────────────┐
│ lane-pascard  │ lane-adabasic │ lane-karda    │ lane-cardalog │
│ middle-mgr    │ middle-mgr    │ middle-mgr    │ middle-mgr    │
└───────┬───────┴───────┬───────┴───────┬───────┴───────┬───────┘
        │ glm-lane      │               │               │
        ▼               ▼               ▼               ▼
     GLM 5.2         GLM 5.2         GLM 5.2         GLM 5.2
     (zcode yolo)    (zcode yolo)    (zcode yolo)    (zcode yolo)
     cabol-pascard-  cabol-adabasic- cabol-karda-    cabol-cardalog-
     <task>           <task>          <task>          <task>
```

### Skill

**Load:** `<controller-root>/.grok/skills/glm-lane/SKILL.md`. The controller
repository copy is authoritative; do not fall back to `~/.grok`.

### GLM implementer (glm-5.2)

Headless ZCode implements under ACL only through the guarded, bounded
dispatcher. Define the exact task identity first, then use:

```bash
source "$skill_dir/scripts/glm-bounded-sync.sh"
glm_bounded_start 1800 "$skill_dir/scripts/glm-dispatch.sh" \
  --cwd "$worktree" --lane "$lane" --task "$task" --branch "$branch" \
  --base "$base" --controller-root "$controller_root" \
  --wo "$controller_root/lode/language-family/m4/WO-T12-<LANE>-<TASK>.md" \
  --logdir "$logdir" --sync
glm_bounded_wait
```

**Prefer model / agent profile that targets GLM 5.2** when the harness exposes it
(e.g. zcode model flag / `GLM_MODEL` / project dispatch scripts). If the local
zcode default is not 5.2, set the env the project already uses for headless GLM
and record the model id in each lane review dossier. **Do not** silently swap
to a different implementer without noting it in `TIER12-RESIDUAL-STATUS.md`.

| Role | Tooling |
|------|---------|
| Coordinator | `spawn_subagent` ×4, `cwd` = worktree; substrate; merges; status |
| Middle-manager | bounded `glm-dispatch.sh --sync` → PG reap → `glm-review-prep.sh` + `make test-<lane>` |
| GLM 5.2 | Heavy edit/test/commit **only** under ACL |

### Hard process law

| Always | Never |
|--------|--------|
| One MM + one GLM per worktree | Four GLMs on one cwd |
| Short WOs + `--wo` attach | Mega-prompts → 524 timeouts |
| MM reviews diff + tests | Rubber-stamp empty tip |
| FE writes only under ACL | Controller DIY FE packages |
| No `Co-authored-by` trailers | Lane marks goal complete |
| Merge after PASS + green tests | Silent golden rewrites |
| Dispatch WO from logdir copy if needed | Same-path `cp` fails under `set -e` |

### Worktrees

| Lane | Path | Branch | ACL (write) | Test |
|------|------|--------|-------------|------|
| PasCard | `…/cabol-pascard-<task>` | `family/pascard-<task>` | `src/pascard` `test/pascard` `examples/pascard` | `make test-pascard` |
| AdaBasic | `…/cabol-adabasic-<task>` | `family/adabasic-<task>` | `src/adabasic` `test/adabasic` | `make test-adabasic` |
| Karda | `…/cabol-karda-<task>` | `family/karda-<task>` | `src/karda` `test/karda` | `make test-karda` |
| CardaLog | `…/cabol-cardalog-<task>` | `family/cardalog-<task>` | `src/cardalog` `test/cardalog` | `make test-cardalog` |

Setup: `m3/scripts/setup-fe-worktrees.sh` with an exact lane, task, path,
branch, and base SHA. Each task gets a new worktree; never sync a later task
into an earlier task's cwd.

---

## 2. Phase plan (binding order)

### Phase S — Substrate (controller-owned; blocks FE “real SC / real bulk” claims)

| ID | Requirement | Unlocks |
|----|-------------|---------|
| **S-T1-SC** | Shared SC list + Value materialization (X2); richer than fee-as-lovelace alone | A1, L2, deeper P* SC |
| **S-T1-CABOL** | CABOL family C01 residual SC Data path (X1) | Cross-language agreement bar |
| **S-T2-REC** | Recursive/bounded-recursive list walker policy + CEK/codegen (X6) | P1, K1 |

Do **not** start FE WOs that claim A1/L2/P1/K1 done until the matching S-* lands
or the WO is explicitly “host-fixture only” (must not claim full Tier ID).

### Phase L — Concurrent FE packages (four middle-managers)

Every wave: spawn **all four** MMs when their queues are non-empty.

| Wave focus (example) | PasCard | AdaBasic | Karda | CardaLog |
|----------------------|---------|----------|-------|----------|
| **T1-A** (after S-T1-SC) | Richer SC residual axes | **A1** Tx.Outputs residual | Surface sketch **K3** | **L2** SC residual relations |
| **T1-B** | Blueprint polish if needed | **A5** blueprint | **K4** CLI | **L5** pluc costs |
| **T2** (after S-T2-REC) | **P1** recursive fold | Optional adopt X6 for FOR | **K1**+**K2** table kernels | Optional residual fold adopt X6 |

Coordinator writes WOs under the controller-owned
`m4/WO-T12-<LANE>-*.md` path. Never copy a WO into an FE worktree.

### Phase V — Verification (before completed=true)

See §5.

---

## 3. Per-language queues (definition of done by ID)

### 3.1 PasCard — Tier 1 assist + Tier 2 **P1**

| ID | Done |
|----|------|
| Assist X2/X6 | Consume shared SC lists / recursive walker once substrate lands |
| **P1** | Residual list fold using X6 (or escalate with evidence) |
| Parity | Keep C01/C06 residual SC green; do not regress pluc art |

### 3.2 AdaBasic — Tier 1 **A1, A5** (+ optional A3 polish)

| ID | Done |
|----|------|
| **A1** | FOR EACH / residual walk over outputs from SC Data fixtures |
| **A5** | Blueprint JSON path + test (pluc when available) |
| Optional | Stronger MAP / source_map locs (not required for goal complete if A1+A5 done) |

### 3.3 CardaLog — Tier 1 **L2, L5**

| ID | Done |
|----|------|
| **L2** | Residual policy on SC/Tx-shaped Data fixtures under BE-009 |
| **L5** | pluc cost helpers + tests for residual compile |
| Optional | Deeper multi-stratum engine = **Tier 3 / out of scope** unless user amends |

### 3.4 Karda — Tier 1 **K3, K4** + Tier 2 **K1, K2**

| ID | Done |
|----|------|
| **K3** | Minimal surface language + pretty/round-trip |
| **K4** | CLI binary + non-skip tests (dune deps) |
| **K1** | Recursive/bounded-recursive table bulk after X6 |
| **K2** | Multi-column Constr row residual + fold |

### 3.5 Cross-language parity bar (controller + lanes)

| Bar | Done means |
|-----|------------|
| SC residual depth | All four can observationally use SC Data for ≥1 list-like axis (PasCard already; others catch up) |
| Tooling | All four have CLI **or** Karda gains CLI (K4); pluc costs on residual paths for ≥3/4 languages |
| Bulk | PasCard P1 + Karda K1/K2 share X6 substrate; no language left on host-fold-only for claimed bulk |

---

## 4. Living status artifact

**Create:** [`TIER12-RESIDUAL-STATUS.md`](./TIER12-RESIDUAL-STATUS.md)

```text
| ID | Tier | Lane | Status | Evidence (commit, test, log) | Blocker |
```

Legend: `open` | `partial` | `done` | `blocked`  
Update every session. Goal complete only when every Tier-1 ID is `done` and
every Tier-2 ID is `done` or user-escalated in that file.

---

## 5. Verification plan (must re-run before completed=true)

1. **Substrate:** evidence for S-T1-SC, S-T1-CABOL, S-T2-REC (or escalate notes); capture `tier12-phase-s.log`.  
2. **Per FE:** `make test-pascard|adabasic|cardalog|karda` green; capture `tier12-full-<fe>.log`.  
3. **Named ID demos:** for each Tier-1/2 ID, one OUnit or script name that proves accept+reject on shipped APIs.  
4. **Parity matrix:** fill coverage table in status (SC residual / CLI / pluc / bulk) — no language blank where peers are filled.  
5. **Orchestration proof:** four MM runs + GLM logs under goal scratch `glm-lane-*`; FE commits from worktrees.  
6. **Anti-theater audit:** sample tests; fusion/maps have real locs if claimed; CLI tests not Skip when binary exists.  
7. **Status:** every Tier-1/2 row `done` or escalated; copy `TIER12-RESIDUAL-STATUS.md` to scratch.

---

## 6. Goal prompt (paste into `/goal`)

```
GOAL: Tier-1 + Tier-2 residual backlog to full completion per
lode/language-family/GOAL-TIER12-RESIDUAL-COMPLETE.md

Close ALL Tier-1 IDs (X1,X2,A1,L2,K3,K4,A5,L5) and ALL Tier-2 IDs
(X6,P1,K1,K2) — or user-escalate Tier-2 with written evidence only.

Baseline residual-bar §3 close is NOT this DoD. Raise bar to:
  Tier1: real SC list/Value decode; CABOL residual SC C01; AdaBasic real
         Tx.Outputs residual; CardaLog SC residual + pluc costs; Karda
         surface language + CLI; AdaBasic blueprint.
  Tier2: recursive/bounded-recursive list walk substrate; PasCard fold;
         Karda recursive table kernels + multi-column rows.

ANTI-EARLY-EXIT:
- No completed=true while any Tier-1 ID open/partial.
- No completed=true while Tier-2 open unless user escalate recorded.
- No host-literal-only “Tx.Outputs” claims; no controller DIY FE packages.
- Multi-session; maintain TIER12-RESIDUAL-STATUS.md every wave.

ORCHESTRATION (mandatory):
- Coordinator: Phase S substrate (X1/X2/X6); merges; gates; status.
  NEVER implement src/{pascard,adabasic,karda,cardalog} in controller cwd.
- Spawn ONE middle-manager subagent per lane concurrently
  (cwd = cabol-{pascard,adabasic,karda,cardalog}).
- Each middle-manager MUST load skill glm-lane
  (`<controller-root>/.grok/skills/glm-lane/SKILL.md`, the authority):
  short WORK ORDERs → glm-dispatch → glm-wait → glm-review-prep +
  make test-<lane> → PASS/FAIL. Max 2 repair WOs per slice.
- GLM implementer: headless zcode yolo under ACL; target **GLM 5.2**
  (set model/env per local zcode; record model id in each review dossier).

PHASE ORDER:
  S substrate (SC list/Value, CABOL residual C01, recursive walker)
  L concurrent FE queues (four MMs)
  V verification §5

START:
1) Create TIER12-RESIDUAL-STATUS.md from backlog IDs (all open/partial honest).
2) Land Phase S blockers or honesty-block FE claims until ready.
3) Spawn four middle-managers with first WO batch each; loop harvest/merge.
4) Continue until Tier-1+2 done (or Tier-2 escalated); only then completed=true.
```

### Middle-manager spawn prompt (template)

```
Load and obey skill: <controller-root>/.grok/skills/glm-lane/SKILL.md

You are MIDDLE-MANAGER for lane <NAME>, not the implementer.
cwd is the isolated worktree. ACL: <paths>. Test: make test-<name>.

Goal authority: lode/language-family/GOAL-TIER12-RESIDUAL-COMPLETE.md
Status: lode/language-family/TIER12-RESIDUAL-STATUS.md (do not mark goal complete).
Implementer: GLM 5.2 via glm-lane dispatch (record model in review).

WORK QUEUE (short WOs; one slice at a time):
1) <path or inline WO for backlog ID …>
…

For each WO: glm-dispatch → glm-wait → glm-review-prep + make test →
repair WO at most twice if FAIL.

Return:
  VERDICT: PASS|FAIL
  LANE: …
  TIP: <sha>
  TESTS: <one line>
  COMMITS: …
  IDS_ADVANCED: <e.g. A1, A5>
  RESIDUALS: …
  REVIEW: <dossier path>
  GLM_MODEL: <id used>
```

---

## 7. Invoke

```text
/goal Tier-1+2 residual full completion per
lode/language-family/GOAL-TIER12-RESIDUAL-COMPLETE.md — four concurrent
middle-managers each driving GLM 5.2 via glm-lane; product-hard SC/bulk/tooling
parity; no residual-bar theater as end state
```

Or paste the §6 fence.

---

## 8. Operating loop (every session)

1. **STATUS** — Update `TIER12-RESIDUAL-STATUS.md`.  
2. **SUBSTRATE** — If FE blocked on X1/X2/X6, controller first.  
3. **SPAWN** — Four MMs (or fewer only if a lane queue empty).  
4. **HARVEST** — Merge PASS tips only after review.  
5. **VERIFY** — Named make targets + observational demos per ID.  
6. **CONTINUE** until Tier-1+2 clear; only then `update_goal(completed:true)`.

---

## 9. First-wave WO sketch (coordinator fills files)

| Lane | First WO theme |
|------|----------------|
| Controller | S-T1-SC (X2) shared outputs/inputs list + Value fields on fixtures |
| Controller | S-T1-CABOL (X1) residual SC C01 family path |
| pascard | Consume X2: residual project outputs list; keep C01/C06 green |
| adabasic | A1 surface residual FOR EACH over SC outputs (after X2) |
| cardalog | L2 residual SC facts; L5 pluc cost helpers |
| karda | K3 surface DSL slice; K4 CLI scaffold |

Tier-2 WOs only after S-T2-REC or explicit host-bound residual non-claim.

---

## 10. Relation to prior goal

| Prior | This goal |
|-------|-----------|
| Residual-bar §3 dossier WPs closed (W6–W16) | **Raises** bar to Tier 1+2 product-hard residuals |
| N≤8 unroll + teaching SC fee=lovelace | **In scope to surpass** (X2, X6, A1, K1, K2) |
| Host-literal Tx.Outputs stand-in | **Not** Tier-1 done for A1 |

When the user asks to **finish Tier 1 and Tier 2 residual backlog completely**,
use **this** file.
