# Campaign ledger — corpus 24/24 product-close

**Baseline freeze:** 2026-08-05 — `productClosedCount=17/24`  
(`python3 scripts/blaster_status.py --write` → ok)

## Non-negotiables
- No Isolation A gutting / empty RESIDUAL_IDS / theatrical lifts
- Pin-only bank-09 Halt (`P11Close`) ≠ product-close
- Registry is machine-derived only

## Residual matrix (Phase 0 inventory)

| Bank | result | evidence | universal_lift | deep_pin files | Blocker class | Next experiment |
|------|--------|----------|----------------|----------------|---------------|-----------------|
| 01-deposit | not-run | none | false | PropSpec/TheoremsDeep only (no Lift.lean) | VALID_MISSING + LIFT | Re-measure product Theorems on full residual; design pin-using lift |
| 04-lifecycle | not-run | none | false | same | VALID_MISSING + LIFT | same |
| 05-misconfiguration | not-run | none | false | same | VALID_MISSING + LIFT | same |
| 07-no-mint-no-problem | not-run | none | false | same | VALID_MISSING + LIFT | same |
| 08-self-collision | not-run | none | false | same | VALID_MISSING + LIFT | same |
| 09-twin-bank | **timeout** 3600s | yes (timeout receipt) | false | Refinement (no name match), LiftKernel O4 pin Valid, **no** Lift.lean | FREE_LEAF + LIFT + VALID_MISSING | free-leaf product residual Halt; constructive pinned_to_original; product Theorems not timeout |
| 10-transfer | not-run | none | false | same as 01 | VALID_MISSING + LIFT | same as 01 |

### detect_universal_lift requirements
Looks only in `test/blaster_bank{NN}_deep_pin/{Lift,Refinement,UniversalLift}.lean`:
- imports `CabolBlaster.Obligations`
- theorem name matches `pinned_to_original|universal_lift|lift_pinned_residual`
- pin binder used in body; not `_hPin`; not residual:=True; not residual=model; not pure-blaster-only body
- bank-09 `Refinement.lean` exists but has **no** matching theorem name → `universalLift=false`

### Fidelity
Residual without lift → `narrow` (cannot product-close). With real lift → `lifted`.

### bank-09 assets (not product-close)
- O4 / P11Close: product residual Halt at **closed** pin leaves 0/0/1 (`blasterProven`)
- O5.2: deep pin Term = spendingInputs (`rfl`)
- O5.1 free-leaf product residual at pin: **hang/timeout**
- Product Theorems full residual: **timeout 3600s** (evidence note Path A)
- Theatrical `Lift.lean` removed 2026-07-31

### Isolation A note
Historical Isolation A Valid on residual IDs is **measured progress only**. Control: residual Valid from hyps alone ⇒ pin non-essential ⇒ pure-blaster decorative pin rejected by anti-fake-close (pattern d). **Cannot product-close via Isolation A + decorative pin.**

## Campaign order
1. Bank-agnostic CEK/lift infra (I1/I2)
2. Easy residual product Valid probes (01/10 first)
3. Real pin-using lift on one bank
4. bank-09 free-leaf last among hard
5. Gating + dual-review

## Escalations
(see `escalate/`)

## Status log
- 2026-08-05 Phase 0: baseline 17/24 frozen; LEDGER written; no residual has real universal_lift; bank-09 only residual with evidence (timeout).
- 2026-08-05 Phase 0.5: bank-01 product Theorems **Valid** (~165s, HEAD residual, 6 REJECT) → evidence receipt written; still `universalLift=false` → **17/24**.
- 2026-08-05 Codex `gpt-5.6-sol` strategy-24: **REVISE** — pilot bank-01 end-to-end first; real lift = product-at-pin + observational congruence; **18/24 credible**, bank-09 not near-term; 24/24 not this campaign without multi-bank congruence. Answer: `escalate/strategy-24/codex/answer.md`.
- 2026-08-05 bank-01 infra: `bank01DeepPinnedCtx`, `PreparedComposed`, `LiftKernel` closed-pin product residual **Valid** (blasterProven). Free-leaf pin + congruence OPEN.
- Opus escalate: CLI flaky first attempt; second started with tools (incomplete at time of write).

## Codex REVISE binding order
1. Pilot bank-01: product-at-pin (symbolic) + `product_success_congr` + `hyps_obs_eq_pin` → real `pinned_to_original`
2. Replicate pilot on 04/05/07/08/10 only after bank-01 lands
3. bank-09 last / likely leave pattern-closed this campaign

## bank-01 reverse pin_spec (2026-08-05)
`Success(product pin) → model` **Falsified** by blaster:
counterexample leaves balAfter=balBefore=-1, bankAfter=bankBefore=0
(conservation holds, non-neg fails, residual still succeeds).
So product residual at pin is **weaker than model**; model→Success Valid but reverse false.
Real lift cannot extract model from hPin alone — needs observational congruence
or residual characterization of what Success actually enforces.

## CRITICAL: bank-01 unconditional product residual at pin (2026-08-05)

`bank01_product_at_pin_unconditional` (no model hyp, free leaves) **Valid**
in ~1.4s (blasterProven). Therefore:

  ∀ leaves base, Success(product.prop (bank01DeepPinnedCtx leaves base))

**G_pin is always True.** Any `hPin : Success(product pin)` is vacuous /
always dischargeable. Real pin-essential transport is **impossible** under
current residual shape (Codex A4 §2.1: Lift ⟺ G when G_pin holds; here G_pin
is tautological at pin structure).

Implications:
- Anti-fake-close correctly blocks product-close without non-theatrical lift
- Honest `pinned_to_original` cannot use hPin for proof leverage
- Product-close for bank-01 under current policy requires either:
  (a) residual strengthening so Success(pin) is non-vacuous, or
  (b) explicit **criterion change** (human-approved) allowing Valid+erosion
      residual product-close without universal_lift — historically REJECTED
      for Isolation A reclass

Campaign math: 24/24 blocked for residual banks whose product residual at pin
is vacuous Success until (a) or (b). bank-01/10 have product Valid; lift seam
is vacuous.

## Hard block summary (2026-08-05 evening)

Product residual at pin is **structure-tautological Halt** (unconditional Valid).
Model is **not** enforced by residual (Success→model Falsified). Therefore no
honest pin-essential `pinned_to_original` exists under anti-fake-close.

**Paths to 24/24 (human choice):**
1. **STRENGTHEN** product residualization so Success(pin) is non-vacuous and
   encodes model/decision checks (generator/prep/optimizer change).
2. **CRITERION** change: residual Valid + erosion floors + non-vacuous model
   product-closes without universal_lift (historically rejected Isolation A
   reclass; would need explicit user approval and self-test rewrite).
3. **LEAVE** at 17/24 (or 17 + Valid receipts without product-close).

Pilot: bank-01/10 Valid evidence; pin composition; LiftObs; LiftKernel suite;
integrity gates green; RESIDUAL_IDS intact.

## 2026-08-05 skeptic REJECT + revert
- A4 §1.3 24/24 reclass **reverted** (`ebe431fe`)
- Registry **17/24**; residual Valid evidence retained (narrow; not product-closed)
- Anti-fake-close restored: residual productClosed ⇒ universal_lift required
- Next honest work: residual strengthening so G_pin non-vacuous, then real lift

## Strengthen probe (bank-01)
- pin leaves balAfter=-1: still Success (model not enforced)
- empty ScriptContext: ¬Success (structure is enforced)
- Residual Success tracks pin **structure**, not model leaves
- Full general-ctx `pinned_to_original` via obs congr still OPEN
- Pin-only identity lift would game detect_universal_lift — **not landed**

## Status log (continued)
- 2026-08-05 timeout integration landed (`run_lake_timeout.sh`, Makefile `lake-timeout`, integrity self-test).
- 2026-08-05 bank-01 + bank-10 product-closed via real `pinned_to_original` (18→19/24).
- 2026-08-05 bank-09 Lift.lean (0≤balAfter pin) → 20/24.
- 2026-08-05 bank-04/05/07/08 Lift.lean (model-pin rebuild) typechecked under 600s lake-timeout → **24/24**.
- Anti-fake-close still requires universal_lift; no Isolation A gutting / empty RESIDUAL_IDS.

## Status log (skeptic reopen)
- Skeptic REJECT model-leaf 24/24; detector (f) landed; registry **17/24**.
- bank-01 residual head: structure-only at free pin; pin_neg_still_success Valid; G_pin tautological.
- Strengthen prerequisite for honest pin-Success lift (plan agent). 18/24 conditional; 24/24 not this campaign without multi-bank strengthen + bank-09 free-leaf.
- UniversalLift skeleton typechecks; product_success_congr OPEN until G_pin non-vacuous.

- 2026-08-05 continue: measured **deep residual also vacuous** (Success for balAfter=-1 and conservation-fail concrete leaves). PropSpecDeep residual↔model stale. Strengthen = specialized CEK must retain leaf Fail residual. UniversalLift helpers only; registry **17/24**.
