# Codex handoff — Blaster harden (waves 1–6 closed; next open)

**Date:** 2026-08-08  
**From:** Grok 4.5 (wave-4…6 coordinator; token budget exhausted)  
**To:** Codex (Sol/Luna as appropriate) — take over Blaster product honesty track  
**Repo:** `/Users/angerman/Projects/zw3rk/cabol`  
**Branch (controller):** `audit/2026-06-17-findings`  
**Handoff tip (approx):** `97314290` / later commits may exist — **re-read `git log` / `git status` first**

---

## 0. Read this first (do not skip)

1. **Product claim boundary:** registry **`productClosed 24/24`** means process-closed exploit reproduction under anti-fake-close — **not** free-leaf Halt, not Aiken localization, not full residual CEK of every named bug.
2. **Hard honesty rule:** no Isolation-A gutting, empty residual, model-leaf theater, pure-ACCEPT bank close, free-leaf product claim without Valid.
3. **Authoritative live state (in order):**
   - `lode/BLASTER_STATUS.{json,md}` — machine registry  
   - `lode/BLASTER_NEXT.md` — backlog + wave-6 close stamps  
   - `lode/GAPS.md` — open/closed notes by date  
   - Wave dossiers under `lode/critical-review/` (listed below)  
   - `lode/STATE_OF_PLAY-2026-08-07.md` (snapshot; may lag wave-5/6)
4. **This monorepo is multi-track.** Concurrent language-family waves (wave 8–11 FE residual SC, vault, etc.) land on the **same** branch. Do not treat every dirty `src/*/residual_sc_*` file as Blaster work. At handoff there were **uncommitted residual_sc surface edits** — inspect before discarding.
5. **Never push** without explicit user permission. **No Co-authored-by / Generated-by trailers.**
6. Prefer **`make test-blaster-status`** after status/residual/script edits (expect **24/24**).

---

## 1. What “done” means for waves 1–6

| Wave | Theme | Outcome |
|------|--------|---------|
| **1** | Status honesty | `productPath`, residualReject, residualFidelity, bugInResidual, anti-fake-close |
| **2** | R4 / UL / L1 | Hybrid `bugInResidual: partial` locked; UL rebuild **6/7**; `BLASTER_LOCALIZATION.md` |
| **3** | U3 bank-09 defer + U4 pin | Free-leaf hang evidence; bank-10 forward PinSpec **Falsified** → `pinSpecDirection: reverse-only-by-proof` |
| **4** | Prep science + pilots | bank-09 fuel cliff 600→800; promote A1; bank-05 residual no-go; bank-10 second-output **substrate-impossible** |
| **5** | A1 product + honesty | A1 productized; CEK prep &lt;1s; bank-04 residual no-go; bank-10 first-match claim lock |
| **6** | CEK substrate + free-leaf + UL | **S1 fixed**; free-leaf **measured no-go** (exit 134); UL still **6/7** (Theorems hang) |

**Controller verification last known good:** `make test-blaster-status` → **productClosedCount=24/24**, anti-fake-close green.

---

## 2. Technical state of play (Blaster)

### 2.1 Product registry

- **24/24 product-closed** under anti-fake-close.
- Residual banks: **01, 04, 05, 07, 08, 09, 10** (refinement path + universal lift).
- Hybrid **01/04/05/07/08:** `bugInResidual: partial` (R4 machine lock). Flip to `yes` only with residual strengthen + fresh Valid.
- **bank-09:** only residual with `bugInResidual: yes`; product path is **A1 composition** (not free-leaf).
- **bank-10:** first-account-out / first-match CEK honesty; `pinSpecDirection: reverse-only-by-proof`. True second-output residual **substrate-impossible** without new primitive.

### 2.2 bank-09 prep / CEK / free-leaf / UL

| Layer | Status | Evidence |
|-------|--------|----------|
| Product `#prep_uplc` fuel 10000 **without** CEK path | Super-linear blowup; cliff fuel **600→800** | `lode/critical-review/bank09-prep-diagnostics-2026-08-07/` |
| **A1** `PreparedComposed` (no second prep) | **Product-side deep-pin path** | `test/blaster_bank09_deep_pin/`; wave-5 dossier `bank09-a1-productize-2026-08-08/` |
| `BLASTER_LAKE_PREP_CEK=1` | Makes product prep job 302 **&lt;1s** | A1 + S1 smokes |
| **S1** CEK + default product bridges | **DONE** — double-docstring fragment in step-lemmas injector (not “both patches edit CekMachine”) | `lode/critical-review/cek-substrate-2026-08-08/`; scripts: `patch_blaster_cek_step_lemmas.py`, `cabol_cek_step_lemmas.lean.fragment` |
| Free-leaf / `PreparedDeep` fuel 10000 + CEK | **Measured no-go:** Lean **exit 134**, deep recursion in specialized `preprocessImp` | `lode/critical-review/bank09-freeleaf-2026-08-08/` |
| Free-leaf fuel cliff (CEK on) | ≤2000 builds; 2500–3000 timeout; ≥4000 crash; proof fails at fuel 2000 | same dossier |
| Residual UL rebuild | **6/7** live; bank-09 trusted digests only | U1 script + `bank09-ul-2026-08-08/` |
| UL with CEK | Prep green + PinSpecModel Valid; hang on **`Theorems` free-leaf elab ~job 307/308** under 1200/1500/2400s | same; flag **`UL_REBUILD_PREP_CEK=1`** in `scripts/rebuild_blaster_universal_lift.sh` (`ea7073fa`) |

**Do not claim:** free-leaf product Halt, residual UL 7/7, or “CEK fixed free-leaf.”

### 2.3 Hybrid residual CEK pilots (measured no-gos)

| Bank | Attempt | Outcome |
|------|---------|---------|
| **05** | `read-input-datum-field-int` | Theorems thrash 600s/1200s; residual **not landed** |
| **04** | `read-output-datum-field-int` | Prepared thrash/timeout; residual **not landed** |
| **01 / 07 / 08** | not re-attempted after 04/05 no-gos | still `partial` |

Logical ceilings (do not re-open as residual product fixes):

- **ctf-02** START residual would fix defect → Falsify theorem  
- **bank-06** exact-mint qty residual same class  

### 2.4 bank-10

- Output-datum CEK-walk: **first** account output only.  
- True second output: **substrate-impossible** (`read-output-datum-field-*` first-match-only).  
  Evidence: `test/blaster_evidence/bank-10-transfer-second-output-feasibility.json`  
- Forward PinSpec: **Falsified**; reverse-only-by-proof. Do not re-open as untried.

---

## 3. Key file map

### Goals / prompts
| File | Role |
|------|------|
| `lode/GOAL-BLASTER-HARDEN-WAVE6-2026-08-08.md` | Wave-6 goal (closed in practice) |
| `lode/GOAL-PROMPT-WAVE6.md` | Paste-ready `/goal` (historical) |
| `lode/GOAL-BLASTER-HARDEN-WAVE{2..5}-*.md` | Prior goals |
| *(no wave-7 goal yet)* | **Codex should draft wave-7 if continuing** |

### Dossiers (critical-review)
| Path | Content |
|------|---------|
| `bank09-prep-diagnostics-2026-08-07/` | I1–I5 hang science |
| `bank09-a1-productize-2026-08-08/` | A1 product + CEK rebuild |
| `cek-substrate-2026-08-08/` | S1 PREP_CEK + bridges |
| `bank09-freeleaf-2026-08-08/` | U3″ free-leaf no-go + fuel ladder |
| `bank09-ul-2026-08-08/` | U1′ UL still 6/7 + digests |
| `bank09-u3prime-u3-2026-08-07/` | Earlier free-leaf hang (pre-CEK) |
| `qwen38-bank09-residualization-hang.md` | Qwen hang analysis |
| `wave6-assist-2026-08-08/` | Assist PATH/auth notes |

### Scripts / flags
| Item | Notes |
|------|--------|
| `BLASTER_LAKE_PREP_CEK=1` | Specialized CEK prep path |
| `BLASTER_LAKE_PRODUCT_BRIDGES=0` | Old workaround; **S1 makes default bridges OK** with CEK |
| `UL_REBUILD_PREP_CEK=1` | Rebuild script CEK mode for bank-09 prep |
| `scripts/rebuild_blaster_universal_lift.sh` | UL rebuild; bank-09 still deferred live |
| `scripts/run_blaster_manifest.sh` | Lake manifest runner |
| `scripts/patch_blaster_cek_step_lemmas.py` | S1-fixed injector |
| `scripts/blaster_prep_cek.patch` | Prep-CEK patch (PreProcess, not the double-doc conflict) |
| `make test-blaster-status` | Registry gates 24/24 |
| `make test-blaster-universal-lift-rebuild` | 6/7 E2E; bank-09 deferred |

### Worktrees (still present; archaeology)
```
cabol-blaster-w4-{b09diag,hybrid,b10}
cabol-blaster-w5-{a1,hybrid,b10}
cabol-blaster-w6-{cek,freeleaf,ul}   # tips on blaster/harden-w6-*
```
Controller merges already landed; worktrees are optional archaeology, not required for next work.

---

## 4. Hard process rules (project)

From `Agents.md` / personal AGENTS + this campaign:

- **Formal honesty only** — measured hang/Falsified/no-go beats wall-clock theater.  
- Every lake/lean under **hard `timeout`** / `BLASTER_LAKE_TIMEOUT_SECONDS`.  
- **One GLM cwd per lane** if using glm-lane again.  
- Middle-managers: VERDICT/TIP/TESTS/COMMITS/RESIDUALS/REVIEW only; **never** mark multi-session goal complete from a lane.  
- **No push** without user OK; **no Co-authored-by**.  
- TDD / do not change tests to match wrong behavior without user approval.  
- Prefer **Nix** (`nix develop -c make …`).  

### Agent PATH (critical — bit us mid wave-6)

Home Manager puts tools here:

```text
/etc/profiles/per-user/angerman/bin/{gh,copilot,codex}
```

Bare `env -i` **must** include that path + `$HOME/.nix-profile/bin`.  
Always `KICKBACKS_TMUX=1` when invoking codex (zsh wrapper otherwise opens tmux TUI).

**Auth (verified post wave-6):**
- `gh auth status` → angerman  
- Copilot Luna smoke: `COPILOT_LUNA_OK`  
- Codex Luna smoke: `CODEX_LUNA_OK`  
- Fixed: `~/.grok/skills/model-fleet/scripts/dispatch-codex.sh` (usage corruption + empty array under `set -u`)

**Qwen Token Plan:** flaky under load (empty responses / timeouts). Prefer short briefs via `bl`; else DeepSeek pro / Grok.

### Skills of interest
| Skill | Path |
|-------|------|
| glm-lane | `~/.grok/skills/glm-lane/` |
| model-fleet | `~/.grok/skills/model-fleet/` |
| copilot-luna / gpt-luna | Luna assists |
| qwen-lane / deepseek-lane | Token Plan |
| gpt-sol | Senior Codex if needed |

---

## 5. Recommended next work (wave-7 candidates)

Order by leverage; pick **one coherent wave**, not all:

### P0 — Substrate (unblocks free-leaf / Theorems)

**S2 — specialized CEK `preprocessImp` stack / recursion**

- Symptom: free-leaf fuel ≥4000 → **exit 134** deep recursion at interpreter in `preprocessImp`.  
- Goal: make designed fuel 10000 elaborable **or** document hard ceiling with stack/instrumentation evidence.  
- ACL-ish: Lean CEK / prep-CEK patch / nix Lean flags — **not** Isolation-A residual gut.  
- Success: free-leaf elaborates under hard wall-clock **or** honest still-impossible with root-cause proof (not “try longer”).

### P1 — UL 7/7 without free-leaf theater

**U1″ — bank-09 UniversalLift without full Theorems free-leaf hang**

- Today UL imports Theorems → job ~307/308 hang (same free-leaf cost surface).  
- Options (design carefully):
  1. Fix free-leaf elab (S2) then rebuild UL.  
  2. Split UL package so product pin-Success lift does not require free-leaf Theorems elab.  
  3. Keep 6/7 + trusted digests; document permanent product architecture (A1 only).  
- Do **not** claim 7/7 without live olean + receipt.

### P2 — Product architecture lock (docs + registry)

- Machine-mark bank-09 free-leaf as **hard-deferred-by-proof** (similar spirit to bank-10 reverse-only-by-proof).  
- Ensure SoP / writeup / NEXT consistent: product path = A1 + pin Success transport; free-leaf open only if S2 lands Valid.

### P3 — Optional residual / substrate (lower priority)

| Item | Note |
|------|------|
| bank-10 nth/script-filtered output-datum primitive | Design + CABOL API; residual product-close not free |
| Hybrid 01/07/08 residual | Only **non-datum-walk** cheap REJECTs; 04/05 walks already no-go |
| L2 multi-script theorems | Stretch |
| Residualizer checkpoint / PREP_CEK product default | Engineering |

### Explicit non-goals (still)

- Isolation-A / empty residual / model-leaf close  
- ctf-02 START residual, bank-06 exact-mint residual (logical ceilings)  
- Re-opening bank-10 forward PinSpec as open  
- bank-04/05 residual re-attempt without new substrate lever  
- Claiming free-leaf or UL 7/7 without Valid/live rebuild  

---

## 6. Suggested wave-7 shape (if Codex continues Blaster)

Three-lane pattern that worked (GLM via MM + coordinator merge):

| Lane | Focus |
|------|--------|
| **A — cek-stack / preprocessImp** | S2 stack/recursion fix or measured ceiling |
| **B — ul-split or ul-retry** | 7/7 only if green; else architecture doc |
| **C — registry honesty** | free-leaf hard-defer-by-proof field / SoP alignment |

Or solo Codex Sol session without GLM if preferred — still isolate heavy lake builds and hard-timeout everything.

**Merge order:** substrate first → UL → docs/status.

**Done when:** measured free-leaf progress **or** permanent honest architecture lock; UL 7/7 **or** permanent 6/7 with receipt story; `make test-blaster-status` 24/24.

---

## 7. Smoke checklist for cold start

```bash
export PATH="/etc/profiles/per-user/$USER/bin:$HOME/.nix-profile/bin:/usr/bin:/bin:$PATH"
export KICKBACKS_TMUX=1
cd /Users/angerman/Projects/zw3rk/cabol
git status -sb
git log --oneline -15
nix develop -c make test-blaster-status   # expect 24/24
# optional:
# UL_REBUILD_PREP_CEK=1 … rebuild bank-09 only under hard timeout — expect Theorems hang class
```

Inspect dirty tree: residual_sc FE files may be **wave11 language-family**, not Blaster.

---

## 8. Recent Blaster-relevant commits (approximate)

```
97314290 docs(blaster): wave-6 assist PATH/auth note after gh login + codex fix
619e21fc docs(blaster): wave-6 assist attempt notes
07448e01 docs(blaster): wave-6 status regen after merge (24/24)
7d577b14 merge(blaster): wave-6 Lane C bank-09 UL still-deferred 6/7 + CEK rebuild path
da2ba5eb merge(blaster): wave-6 Lane B bank-09 free-leaf measured no-go (U3)
998ca001 merge(blaster): wave-6 Lane A cek-substrate S1 PREP_CEK+bridges coexist
ea7073fa feat(ul-rebuild): CEK fast-path mode for bank-09 fuel-10000 prep
e9eaa64e docs(blaster): wave-6 U3″ bank-09 free-leaf measured no-go
6d28e8c7 docs(cek-substrate): wave-6 S1 dossier
cc9dfe80 fix(blaster): CEK step-lemmas double-docstring syntax error
```

(Interleaved wave10/11/family commits exist on the same branch — filter by path.)

---

## 9. One-paragraph brief for Codex system prompt

> CABOL Blaster campaign on branch `audit/2026-06-17-findings`: productClosed **24/24** under anti-fake-close. Waves 1–6 closed honesty/A1/CEK/S1. **bank-09 free-leaf is measured no-go** (CEK exit 134 / fuel cliff); residual UL **6/7** (Theorems hang). Product path for bank-09 is **A1 PreparedComposed**, not free-leaf. Next: either fix specialized CEK preprocessImp stack (S2) and re-try free-leaf/UL, or permanently architecture-lock free-leaf deferred + 6/7 UL. Keep formal honesty; hard timeouts; no Isolation-A; no push without permission. Read `lode/HANDOFF-BLASTER-CODEX-2026-08-08.md`, `lode/BLASTER_NEXT.md`, and freeleaf/ul/cek-substrate dossiers before coding. Include `/etc/profiles/per-user/$USER/bin` on PATH; `KICKBACKS_TMUX=1` for codex.

---

## 10. Contacts / identity

- Git author: Moritz Angermann (configured identity).  
- Copyright default zw3rk for this tree unless IOHK path rules apply (this is zw3rk/cabol).  

---

*End of handoff. Prefer measuring before claiming.*
