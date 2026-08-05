# Strategy review: residual banks product-close to 24/24 (anti-fake-close)

**Role:** Adversarial formal-methods consultant. **Do not implement.** Max ~100 lines.
**Domain:** CABOL → UPLC → Lean Blaster. Residual banks are prover fixtures.

## Non-negotiables
- Formal methods only; no Isolation A gutting; no empty RESIDUAL_IDS
- No theatrical lifts (residual:=True, unused _hPin, residual=model identity, pure-blaster decorative pin)
- productClosed is machine-derived: residual needs Valid + evidence + **real** universal_lift (pin used constructively) + fidelity lifted + non-vacuous + not pure ACCEPT
- Pin-only bank-09 Halt (P11Close / O4 blasterProven at closed leaves) is **not** product-close
- Registry baseline **17/24** (all CTFs + bank-00,02,03,06,11,12,13 product-closed)

## Measured ground truth (2026-08-05)

### Residual open (7)
| Bank | result | universal_lift | notes |
|------|--------|----------------|-------|
| 01,04,05,07,08,10 | not-run | false | deep_pin pattern-closed (prop_spec Iff + TheoremsDeep); **no** Lift.lean |
| 09 | timeout 3600s product Theorems | false | O4/P11Close pin residual Valid closed leaves; free-leaf product residual hang; Lift.lean removed (theatrical) |

### detect_universal_lift
Accepts only `test/blaster_bank{NN}_deep_pin/{Lift,Refinement,UniversalLift}.lean` with theorem name matching pinned_to_original|universal_lift|lift_pinned_residual, imports Obligations, pin binder used, not pure blaster-only body. Positive control: `exact lift_via_pin h hPin`.

### Isolation A control (historical)
Isolation A residual **Valid from hyps alone** ⇒ pin non-essential ⇒ pure-blaster decorative pin **rejected** (pattern d). Path A withdrew Isolation A as product-close path; full residuals restored (REJECT floors hold).

### bank-09 Mode B
CEK peels ~9487→~7885 then stack overflow single-decl; product residual noncomputable; pin blaster Valid; free-leaf OPEN.

### accept-product SCRATCH Valid
Historical pure-ACCEPT / gutted product Valid on some banks — **forbidden** for product-close (pure ACCEPT blocks banks).

## What we need from you

### Executive verdict (≤15 lines)
ACCEPT / REVISE / REJECT the campaign order: bank-agnostic CEK/lift infra → easiest residual Valid+lift → bank-09 free-leaf last. Top 3 corrections.

### 1. Can residual product-close without Isolation A?
Given full residual product Theorems timeout (bank-09 @3600s) and Isolation A pin-non-essential: what is the **only** honest product-close path for banks 01/04/05/07/08/10 that anti-fake-close will accept?

### 2. Real `pinned_to_original` schematic
Give a concrete theorem type + proof outline where `hPin` is essential (not decorative). Name the missing lemmas (congruence? prep correctness? observation morphism?). Kill if schematic requires second `#prep_uplc` co-host thrash without evidence.

### 3. bank-09 free-leaf
Given pin Valid + free-leaf hang + CEK stack overflow: next 1–2 experiments with kill gates. Prefer multi-decl CEK cutpoints vs arrangement/obs expansion vs generator change.

### 4. Go/no-go for 24/24 this campaign
If 24/24 is not near-term honest, say so and give max honest productClosedCount target with kill conditions. Do **not** recommend gutting.

Return: verdict + numbered answers + ordered experiment list with kill gates.
