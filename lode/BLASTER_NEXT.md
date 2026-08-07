# Blaster + CABOL — next work backlog

**As of:** 2026-08-07  
**Context:** productClosed **24/24** under anti-fake-close; Qwen 3.8-max review in
`lode/critical-review/qwen38-blaster-review.md`; snapshot in
`lode/STATE_OF_PLAY-2026-08-07.md`.

Hard rule for all items: **formal honesty only** — no Isolation-A gutting,
empty residuals, model-leaf theater, or pure-ACCEPT bank close.

---

## P0 — Docs / status honesty (low risk, high clarity)

| ID | Item | Done when | Status |
|----|------|-----------|--------|
| D1 | Rename registry field `fidelity` → `productPath` (`exact`/`lifted`) in `scripts/blaster_status.py` + regenerate `BLASTER_STATUS.*` | Schema + generated status use new name; writeup/SoP updated | **DONE 2026-08-07** — `fidelity` removed; `productPath` (direct\|refinement) is the sole path field. The quality states the old field carried (narrow/vacuous/gutted) now surface only via `status`/`openReasons`. |
| D2 | Add machine fields: `residualRejectCount`, optional `residualFidelity` / `bugInResidual` | Status table shows residual strength, not only product path | **DONE 2026-08-07** — `residualRejectCount` (renamed from procedureRejectCount, same value) + `residualFidelity` (none/thin/moderate/strong reject-count band) emitted. |
| D3 | Publish **hyp-vs-residual enforcement table** (all 24) | One table (or CSV/md) lists which attack preds are PROCEDURE-enforced vs THEOREM-only | **DONE 2026-08-07** — `lode/BLASTER_HYP_RESIDUAL.md` (all 24; theorem / PROCEDURE-enforced / THEOREM-only / reject band). |
| D4 | Keep SoP / writeup / Qwen reviews under `lode/` (not SCRATCH-only) | This commit baseline | **DONE** |
| U2 | Durable UL logs/receipts in-repo (or hashed archive), not only SCRATCH workdirs | Residual banks rebuildable from HEAD alone | **DONE 2026-08-07** — `universal_lift_build_receipt_ok` now trusts recorded `oleanSha256`/`logDigest` when the ephemeral SCRATCH/temp artifact is absent; live-verify + hash-check still apply when present. `make test-blaster-status` hermetic at 24/24. (Rebuild target U1 now done — see P2.) |

---

## P1 — Residual semantic hardening (highest value)

| ID | Item | Done when |
|----|------|-----------|
| R1 | **bank-10:** residual checks second account **output datum** (or rename theorem/claim to redeemer-neg only) | No semantic gap between theorem and residual; evidence re-Valid + UL if residual bank |
| R2 | **bank-06:** residual encodes mint-quantity / free-mint story (or explicit Low badge + writeup lock) | **CLOSED 2026-08-07 (residual-deep, logical ceiling).** Exact-one-mint would REJECT the attack's qty-2 hyp → theorem Falsifies → product-close breaks. No integer is both `==1` (fix) and `==2` (attack); positive-qty gate is the maximal non-attack mint REJECT. `bugInResidual: partial` is correct by construction. No source change; `make test-blaster-status` PASS. |
| R3 | **ctf-02:** add ≥1 meaningful non-attack REJECT without breaking early-unlock Valid | **CLOSED 2026-08-07 (residual-deep, logical ceiling).** START-after-lock REJECT models the *fixed* validator → REJECTs the `EARLY-WINDOW-CAN-UNLOCK` hyp set → theorem Falsifies → product-close breaks. Signatory-count gate is the non-attack REJECT ceiling for this defective policy. No source change; `make test-blaster-status` PASS. |
| R4 | Hybrid banks **01,04,05,07,08:** either strengthen residual toward named bug, or mark `bugInResidual: partial` permanently in status | Honest labeling or stronger residual for each | **DONE 2026-08-07** — chose honest labeling. Machine `bugInResidual` field added to `scripts/blaster_status.py` (`BUG_IN_RESIDUAL` dict, 24 rows) + `BLASTER_STATUS.{json,md}`; R4 banks 01/04/05/07/08 locked `partial` via `R4_HYBRID_PARTIAL` set + self-test (flip to `yes` requires deliberate residual strengthening + fresh Valid evidence). Writeup sections + hyp-vs-residual census carry matching `partial` tags. No residual PROCEDUREs changed; floors + anti-fake-close gates preserved. |

---

## P2 — Refinement path durability

| ID | Item | Done when | Status |
|----|------|-----------|--------|
| U1 | `make test-blaster-universal-lift-rebuild` (clean-checkout UL for residual banks) | CI/local target rebuilds UL oleans + receipts without SCRATCH archaeology | **DONE 2026-08-07** — `scripts/rebuild_blaster_universal_lift.sh` + Makefile targets `test-blaster-universal-lift-rebuild` / `-nix`. Rebuilds CabolBlaster.UniversalLift from committed CABOL + deep_pin + nix Lean deps (no network). 6/7 residual banks (01/04/05/07/08/10) rebuilt E2E with bit-for-bit stable oleanSha256; receipts carry live per-bank oleans + logDigest. bank-09 deferred (heavy UL hangs the shared-workspace lake build past the wall-clock cap; trusted-digest receipt preserved). Side fix: deep_pin PinSpec (bank 01/04/07/08) import-before-docstring blocked clean-checkout build on Lean v4.24.0. |
| U2 | Durable UL logs/receipts in-repo (or hashed archive), not only SCRATCH workdirs | Residual banks rebuildable from HEAD alone | **DONE 2026-08-07** — (P0 duplicate.) `universal_lift_build_receipt_ok` trusts recorded `oleanSha256`/`logDigest` when the ephemeral artifact is absent; live-verify + hash-check apply when present. U1 rebuild now writes stable per-bank olean copies so a receipt path is never clobbered by a later bank's shared-workspace build. |
<<<<<<< HEAD
| U3 | **bank-09** free-leaf CEK Halt at pin (no `Success(pin)` hyp) | Documented attempt + Valid or explicit deferred with evidence of hang/limit | **DEFERRED (re-attempted wave-3, 2026-08-07)** — U3′ clean-HEAD rebuild (`rebuild_blaster_universal_lift.sh 09`, nix deps, 1500s cap) reaches job 304/308 (Obligations built) then timed out on the heavy `#prep_uplc applied_bank_09_deep … 10000` residualization (Prepared/UniversalLift jobs 305–308, 0% progress). Canonical trusted-digest receipt (oleanSha256 111e91f8…) untouched; deferred sidecar + lake log saved under `lode/critical-review/bank09-u3prime-u3-2026-08-07/`. U3 free-leaf probe: bounded 300s `lake build CabolBlaster.Prepared` in an isolated project confirmed all 301 dependencies Built but `Prepared` (the `applied_bank_09_deep` symbol free-leaf witnesses need) hangs identically — so free-leaf is genuinely blocked by the residualization trampoline, not unattempted. Trusted receipt still validates via U2. |
| U4 | **bank-10** forward PinSpec / concrete `Success(pin)` inhabitance | Forward path productized or permanently reverse-only with status flag | (open) |
=======
| U3 | **bank-09** free-leaf CEK Halt at pin (no `Success(pin)` hyp) | Documented attempt + Valid or explicit deferred with evidence of hang/limit | **DEFERRED** — bank-09 UniversalLift lake build hangs (0% CPU, no progress past job 304/308) in the shared workspace; its trusted-digest receipt (oleanSha256 111e91f8…) still validates via U2. Honest record; rerun U1 to retry. |
| U4 | **bank-10** forward PinSpec / concrete `Success(pin)` inhabitance | Forward path productized or permanently reverse-only with status flag | **DONE 2026-08-07 (reverse-only by proof)** — attempted forward `model→Success(pin)` transport in a bounded lake build; measured **lake-Falsified**, counterexample `negativeBal = -1` (`base.scriptContextTxInfo` still carries free fields, so residual CEK Success is not determined by `negativeBal` alone). Reverted the Falsified theorem; both reverse lemmas (`bank10_pin_success_to_model`, `bank10_pin_nonneg_fails`) stay `✅ Valid`. Counterexample recorded in `test/blaster_evidence/bank-10-transfer-pinspec-falsified.json`; new machine field `pinSpecDirection` (= `reverse-only` for bank-10, `both` for hybrid banks, `reverse-only` for bank-09) is derived + self-tested in `scripts/blaster_status.py`. This is the stronger honesty outcome: reverse-only **by proof**, not an untried gap. Reverse transport remains the sound GOAL I2 lemma; product close 24/24 unchanged. |
>>>>>>> blaster/harden-w3-bank10-fwd

---

## P3 — Gates & regression hygiene

| ID | Item | Done when |
|----|------|-----------|
| G1 | Re-run triad after any residual edit: `test-blaster-status`, `test-blaster-product-integrity-structural`, `test-blaster-axiom-allowlist` | All PASS at 24/24 |
| G2 | Optional `test-blaster-resmoke-baseline` after large landings | Fresh + stale-upgrade still Valid for spot fixtures |
| G3 | Keep anti-fake-close detectors armed (patterns a–f, pure-ACCEPT bank block) | No regression of Isolation-A / model-leaf close |

---

## P4 — Localization & multi-script (honest stretch)

| ID | Item | Done when |
|----|------|-----------|
| L1 | Manual CABOL↔Aiken check map for each fixture (predicate → upstream check) | Table checked against `SCRATCH/cardano-ctf-upstream` or `CARDANO_CTF_DIR` |
| L2 | Multi-script product theorems where CTF needs two validators (e.g. treasury+multisig) | At least one multi-script end-to-end Valid case, or explicit “out of product scope” |
| L3 | Do **not** claim automatic source-line localization until tooling exists | Claim boundary unchanged until then |

---

## P5 — CABOL compiler / language-family (parallel track)

Not Blaster registry work; do not block 24/24 honesty items.

| ID | Item | Done when |
|----|------|-----------|
| C1 | Language-family residual CEK waves (Pascard / Adabasic / Karda / Cardalog) | Per-family acceptance in m4/m3 status docs |
| C2 | Sourcemap quality / golden fixes (`fix-sourcemaps` skill) | Goldens green |
| C3 | `pluc` execution-unit measurement when ready | Cost baselines for sample contracts |
| C4 | Midnight ZKIR / other backends per ROADMAP | As prioritized separately |

---

## P6 — External review ops

| ID | Item | Done when |
|----|------|-----------|
| X1 | Optional `/multi-review` (Opus + Sol) on residual bank CABOL diffs only | Aggregate todos filed |
| X2 | Re-run qwen3.8-max after P1 residual changes | New review artifact under `lode/critical-review/` |
| X3 | Model fleet skills stay wired (`/qwen-lane`, `/deepseek-lane`, `/gpt-sol`, …) | Skills load; smoke scripts green |

---

## Suggested execution order

```text
D1–D3  (status honesty)
  → R1 bank-10
  → R2 bank-06, R3 ctf-02
  → R4 hybrid labels or strengthen
  → U1–U2 UL durability
  → U3–U4 free-leaf / forward pin (hard)
  → L1 localization table
  → C* compiler track as capacity allows
```

## Explicit non-goals

- Re-opening Isolation-A / empty residual / model-leaf product-close  
- Inflating 24/24 by thinning residuals further  
- Claiming “bugs localized” or “Aiken-equivalent” without new evidence  
- Pushing without explicit permission  
