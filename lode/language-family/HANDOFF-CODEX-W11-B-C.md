# Handoff for Codex — Wave 11-B + W11-C (continue from Grok session)

> **Dispatch status:** Historical record only; not dispatchable. Any shared
> lane identity below records this dated handoff and is not current setup.

**Date:** 2026-08-08  
**Branch:** `audit/2026-06-17-findings`  
**Last green integrity commit:** `387c6082` — `fix(wave11): residual SC path integrity — multi-signer And, REJECT/unknown errors`  
**External review context:** `critical-review/EXTERNAL-REVIEW-SYNTHESIS-2026-08-08.md`  
**Living status:** `WAVE11-STATUS.md` (A done; B/C were open — WIP below)  
**User intent:** Finish **W11-B both** (N-of-M **and** multipath vesting claim/refund), then **W11-C** cost envelopes. Prefer **glm-lane MMs + copilot-luna / deepseek** offload; controller substrate OK.

---

## 0. What you are continuing

| Slice | Goal | Status when Grok stopped |
|-------|------|---------------------------|
| **W11-A** residual path integrity D009–D012 | Silent-miscompile fix | **Done** at `387c6082` |
| **W11-B** flagships: **N-of-M** + **vesting claim/refund** | Product residual + FE ports + portfolio | **In progress — uncommitted WIP** |
| **W11-C** cost envelopes | Size/CPU/mem gates + docs | **Not started** |

**Do not** implement LINQ or CardaSQL.  
**Do not** push without permission. **No Co-authored-by** trailers.

---

## 1. Uncommitted working tree (must handle first)

`git status` shows **modified** (not committed):

| Path | Intent |
|------|--------|
| `src/backend/residual_sc_pred.ml` | **N-of-M** `residual_signer_count_ge` / `compile_signer_count_ge` / `eval_signer_count_ge`; **vesting multipath** `compile_vesting_claim` / `compile_vesting_refund` + eval |
| `src/backend/residual_sc_pred.mli` | Public API for above |
| `src/pascard/residual_sc_surface.ml` | `require-tx-signer-count N pkh…` leg + compile to count_ge |
| `src/adabasic/residual_sc_surface.ml` | `REQUIRE SIGNER_COUNT N OF pkh…` |
| `src/cardalog/residual_sc_surface.ml` | `tx_signer_count(N, pkh, …).` + `:- residual_sc.` |
| `test/backend/test_backend.ml` | `test_w11_signer_count_ge`, `test_w11_vesting_multipath` (+ suite registration) |
| `lode/critical-review/wave6-assist-…` | Unrelated blaster noise — **do not mix** into W11 commits |

**Verify before anything else:**

```bash
cd /Users/angerman/Projects/zw3rk/cabol
make test-backend          # last known: 44 tests OK including W11-B substrate
make test-pascard
make test-adabasic
make test-karda
make test-cardalog
make test-family-portfolio
```

If green: commit substrate+surfaces+tests as a **WIP or feat(wave11-b)** commit.  
If red: fix compile/order issues (tests must be **before** `let suite =` in `test_backend.ml` — that was already fixed once).

**Karda surface** for N-of-M was **not** finished (no `SIGNER-COUNT` vector directive yet). Add if missing.

---

## 2. Already shipped (do not re-litigate)

### W11-A integrity (`387c6082`)

- Multi-signer **And** via `compile_residual_sc_legs ~signers` (not `find_map` collapse) — **D011**
- Residual route: unknown/malformed lines → hard error — **D009**
- `REJECT` after residual requires → hard error; host-fold `IF/ELSE REJECT` still falls through — **D010**
- CardaLog residual SC route requires `:- residual_sc.` — **D012**
- Suites at A close: backend 42, pascard 274, adabasic 194, karda 193, cardalog 152, portfolio 8

### Wave 10 portfolio

- `examples/family/` FC00–FC07, EXPOSE, DEFECTS, expose zip  
- Residual SC portfolio ports for vesting (single claim path), gift, vault  
- FC03 multisig was **N/A + D002** — W11-B should **unlock** with N-of-M residual  

### Architecture law (from ChatGPT review — still binding)

```text
Ideal product residual path:
  source → full FE parse → check → language IR → typed Cardano predicate IR → UPLC
```

W11-A fixed **silent** residual scanners. Residual SC surfaces remain a **privileged line route** (honesty). W11-B may still use residual_sc_surface for N-of-M/vesting **if** integrity rules hold + BE-009 −/+; full Menhir multipath for all FEs is ideal but not required for every language if one flagship uses normal pipeline (PasCard when-claim is already multipath residual elsewhere).

---

## 3. W11-B definition of done (both flagships)

### B1 — N-of-M residual (unlock FC03)

**Substrate (mostly written, uncommitted):**

- `Residual_sc_pred.compile_signer_count_ge ~authorized ~threshold`
- Walk TxInfo.signatories; for each head, unrolled equality vs authorized list; count ≥ threshold
- Tests: 2-of-3 accept when 2 auth present; reject when only 1

**Still need:**

1. Confirm backend tests green; commit substrate.  
2. FE surface forms (partially written):

| FE | Surface sketch |
|----|----------------|
| PasCard | `require-tx-signer-count 2 a1 a2 a3` + `accept` |
| AdaBasic | `REQUIRE SIGNER_COUNT 2 OF a1 a2 a3` + `ACCEPT` |
| CardaLog | `tx_signer_count(2, a1, a2, a3).` + `:- residual_sc.` |
| Karda | e.g. `SIGNER-COUNT 2 OF a1 a2 a3` or `COUNT 2 IN SIGNERS a1 a2 a3` — **implement** |

3. Portfolio:

```text
examples/family/contracts/FC03-multisig-threshold/
  remove or keep NOT-APPLICABLE.md → replace with real ports
  pascard/port.pascard
  adabasic/port.abas
  cardalog/port.clog
  karda/port.karda
  STATUS.md residual_mode Residual
```

4. Harness: extend `test/family/test_portfolio.ml` with FC03 −/+ (2-of-3 accept / 1-of-3 reject).  
5. DEFECTS: mark **W10-D002** done or partial when ports green.  
6. Update `PORTFOLIO.md` FC03 row.

### B2 — Multipath vesting claim / refund

**Substrate (mostly written, uncommitted):**

- `compile_vesting_claim ~beneficiary ~deadline` = signer ∧ validity  
- `compile_vesting_refund ~custodian` = signer only  
- Backend tests for claim +/− and refund +  

**Still need:**

1. Portfolio under `FC01-vesting` (or sibling `FC01b`):

```text
pascard/claim.pascard   # require-tx-signed-by ben + require-tx-lower-bound 1000
pascard/refund.pascard  # require-tx-signed-by cust
(+ same for adabasic / cardalog / karda)
```

2. Optional honesty: PasCard **normal pipeline** multipath via existing `when Claim` / `when Refund` residual (already in suite W14/PASC-1) — document as “full pipeline multipath” evidence for PasCard; other FEs may use residual SC dual files with STATUS honesty.  
3. Portfolio harness tests for claim accept/reject-early + refund accept.  
4. SPEC.md update for multipath (Claim vs Refund).  
5. Do **not** claim single UPLC with redeemer-tag dispatch for all FEs unless you implement it — dual residual programs with honesty label is OK for W11-B if documented.

### B3 — FE process / offload

Worktrees lag controller (often at old family/*-dev tips):

| Lane | Typical path | Note |
|------|--------------|------|
| pascard | `…/cabol-pascard` | May be behind `387c6082` + WIP |
| adabasic | `…/cabol-adabasic` | same |
| karda | `…/cabol-karda` | same |
| cardalog | `…/cabol-cardalog` | same |

**Recommended:**

1. Controller: finish substrate + residual_sc_surface + karda + backend tests; **commit**.  
2. Merge/rebase worktrees onto controller tip **or** implement FE suite-only WOs on controller (W8 recovery pattern — note process deviation).  
3. Spawn **4 glm-lane middle-managers** (one per FE) with WO:

```text
ACL: examples/family/contracts/FC01-vesting, FC03-…, test/<fe>/, src/<fe>/residual_sc_surface.ml (if needed)
Goal: add residual ports + OUnit −/+ for N-of-M and vesting claim/refund
Test: make test-<fe>
No Co-authored-by; no goal complete from MM
```

4. **Copilot Luna** ask: review cost envelope draft + portfolio honesty.  
5. **DeepSeek flash**: optional second opinion on N-of-M CPS walk.

Skills: `~/.grok/skills/glm-lane/SKILL.md`, `copilot-luna`, `deepseek-lane`.

---

## 4. W11-C definition of done (cost envelopes)

After B green:

1. **`examples/family/COST.md`** (or `lode/language-family/residual/W11-COST-ENVELOPES.md`):

| Artifact class | Max UPLC bytes (suggest) | Notes |
|----------------|--------------------------|--------|
| Single residual signer | e.g. soft cap | measure HEAD |
| Vesting claim (2-leg) | soft cap | |
| N-of-M (3 auth) | soft cap | nest depth warnings OK if documented |
| Vault composite (3-leg) | ~25KB known large | honesty not fail CI unless hard gate chosen |

2. **Automated check** (minimal product-hard):

- OUnit or `make` target that compiles N-of-M + vesting claim + vault S3 and asserts `String.length uplc_text` ≤ documented caps **or** records measurements into SCRATCH without failing if “soft”.  
- Prefer **hard fail only after measuring real sizes** once on green tree.

3. Optional pluc ExUnits if available — not required if pluc flaky; document skip.

4. Update EXPOSE + WAVE11-STATUS; refresh expose zip if time.

---

## 5. Verification matrix (Codex must leave green)

```bash
make test-backend
make test-pascard
make test-adabasic
make test-karda
make test-cardalog
make test-family-portfolio
# optional
dune exec test/family/test_c01_agreement.exe
```

Log under `lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave11-suite-*.log`.

---

## 6. Key file map

| Area | Paths |
|------|--------|
| Residual SC substrate | `src/backend/residual_sc_pred.{ml,mli}` |
| FE residual surfaces | `src/{pascard,adabasic,cardalog}/residual_sc_surface.ml` |
| Karda vector | `src/karda/surface.ml` (`parse_vector_sc_legs`, `compile_vector_sc_legs`) |
| Portfolio | `examples/family/` |
| Family harness | `test/family/test_portfolio.ml` |
| Defects / expose | `examples/family/DEFECTS.md`, `EXPOSE.md` |
| Review synthesis | `lode/language-family/critical-review/EXTERNAL-REVIEW-SYNTHESIS-2026-08-08.md` |
| Status | `lode/language-family/WAVE11-STATUS.md` |
| Expose zip | `lode/language-family/packages/family-expose-2026-08-08.zip` |

---

## 7. Suggested Codex execution order

1. **Stabilize WIP:** `make test-backend` (fix if red) → commit `feat(wave11-b): N-of-M residual count + vesting multipath substrate`.  
2. Finish **Karda** N-of-M surface + any FE surface polish.  
3. **Portfolio ports** FC03 + FC01 claim/refund ×4.  
4. **Harness** tests in `test_portfolio.ml`.  
5. Dispatch **glm-lane MMs** for FE suite tests if worktrees synced; else controller.  
6. **W11-C** measure sizes → COST.md + soft/hard gates.  
7. Update WAVE11-STATUS (B+C done), DEFECTS D002, PORTFOLIO, optional rezip expose.  
8. Final full suite SCRATCH; stop. Do **not** claim “five product languages.”

---

## 8. Pitfalls already hit (avoid re-thrash)

1. **AdaBasic residual route** must not treat every `REQUIRE` as residual — only HAS_SIGNER / TX_LOWER / VALUE_PAID / SIGNER_COUNT; else MAP_SUM / host-fold examples break.  
2. **`REJECT` only errors when residual requires already started** — bare IF/ELSE REJECT must fall through.  
3. **PasCard** ordinary `require …` must not enter residual_sc_surface (only `require-tx-*`).  
4. **test_backend.ml** suite: new tests **above** `let suite =`; never after `run_test_tt_main`.  
5. Residual SC multi-leg product UPLC is large (nest warnings); honesty not theater.  
6. Worktrees often **behind** controller — merge before GLM or work on controller with process note.

---

## 9. Success claim language (for status)

When B+C complete:

> Wave 11-B: residual N-of-M + multipath vesting claim/refund substrate; FE residual surfaces + portfolio ports; observational −/+.  
> Wave 11-C: documented cost envelopes with measured UPLC sizes.  
> Residual SC line surfaces still dual-parse (not full shared typed predicate IR for all constructs).

---

## 10. Open optional later (not W11-B/C)

- Full shared typed Cardano predicate IR (ChatGPT P0 architecture)  
- Redeemer message residual (D001), hash (D004), mint (D003)  
- LINQ / CardaSQL  
- Single UPLC redeemer-tag dispatch vesting for all FEs  

---

*Handoff authored for Codex continuity after Grok token budget; uncommitted W11-B substrate must be verified and committed first.*
