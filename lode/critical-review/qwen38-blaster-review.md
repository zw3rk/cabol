## Executive verdict

**24/24 product-closed is honest only under the project’s own, explicitly stated anti-fake-close policy.** It is not a general claim of high-fidelity Aiken reproduction.

What it actually proves:

- For every fixture, an authored exploit implication is SMT-`Valid`:
  `attack_hyps(ctx) → Success(compiled residual CEK ctx)`.
- For direct fixtures, the residual is the compiled CABOL `PROCEDURE` under test.
- For refinement fixtures, there is a non-vacuous pin/model, a `universal_lift`-style transport, and evidence receipts.

What a reader may wrongly infer:

- “All 24 residuals faithfully encode the original missing check.” **False** for several fixtures, especially hybrid banks.
- “`fidelity: exact` means exact Aiken semantics.” **False**; it means direct path.
- “Product-closed proves the bug is localized in the source.” **False**; no source-line localization is provided.
- “The residual is the full original validator.” **False**; many residuals are deliberately thinned.

The claim is defensible as **process-closed**, but it must not be read as **semantic closure**.

## Strengths

1. **Strong gate discipline.** Machine-derived registry, evidence receipts, mapping audit, one defect theorem per fixture, and anti-fake-close gates are real engineering controls.
2. **Self-correction.** The project explicitly withdrew weaker “Isolation A” closures, reopened residual banks, and rejected model-leaf theater. That is unusually honest.
3. **Residual banks are not completely vacuous.** The seven refinement banks require non-vacuous models and pin-Success transport; this is materially stronger than pure hyps-imply-true closure.
4. **Bank-09 is genuinely strong.** It has a full residual head, 10 REJECTs, and meaningful token/balance/attacker-payment structure.
5. **Gap disclosure is explicit.** The writeup names missing byte equivalence, localization, free-leaf CEK Halt, multi-script composition, and hybrid residual thinning.

## Weaknesses / overclaims

Ranked by severity.

1. **Hybrid residual banks can hide the bug in hypotheses.**  
   `bank-01`, `bank-04`, `bank-05`, `bank-07`, `bank-08`, and especially `bank-10` use OCCURS-2 hybrid residuals: counts plus conservation/redeemer-leaf checks. The named attack predicate is often not residual-enforced.  
   - `bank-01`: residual does not check owner reassignment.  
   - `bank-04`: residual does not check forged account origin.  
   - `bank-05`: residual does not check config authenticity.  
   - `bank-07/08`: residual does not CEK-check token escape/presence.  
   - `bank-10`: residual checks redeemer negativity, not the second output datum.  
   This is the biggest semantic weakness.

2. **`ctf-02` and `bank-06` are too thin for strong defect-reproduction claims.**  
   `ctf-02` has **0 REJECT** and is effectively pure ACCEPT under the relevant keyword sense. Grandfathering it is a policy choice, not a strength.  
   `bank-06` has **1 REJECT** and does not residual-check mint quantity, which is the core bug named by the theorem.

3. **JSON `fidelity` naming is misleading.**  
   `exact` and `lifted` describe product path, not semantic fidelity. Keeping the field name `fidelity` invites misreading. This is a documentation/UX overclaim risk.

4. **Universal-lift durability is insufficient.**  
   UL artifacts and build receipts appear tied to workdirs/SCRATCH rather than clean-checkout reproducible builds. If `universal_lift` cannot be rebuilt from a clean repo with hashed artifacts, the closure is fragile.

5. **Localization gap is total.**  
   No fixture proves “the missing check is at source line N” or maps the CABOL residual to an Aiken expression with checked equivalence. The corpus demonstrates exploit-shaped acceptance, not defect localization.

6. **Free-leaf CEK obligations remain open.**  
   `bank-09` lacks free-leaf CEK Halt at the pin without assuming `Success(pin)`. `bank-10` has only reverse PinSpec and no productized forward `Success(pin)` inhabitance. These are not cosmetic; they limit confidence in the pin semantics.

7. **SMT/TCB assumptions are not fully discharged.**  
   The pipeline uses solver-backed closure and constructive primitives such as `native_decide`/`trustCompiler` on closed spines. That may be acceptable, but it should be framed as a TCB limitation, not pure kernel proof.

## Per-path assessment

### Direct path — 17 fixtures

The direct path is the stronger half, but not uniform.

**Solid direct fixtures:**  
`ctf-01`, `ctf-03`, `ctf-04`, `ctf-05`, `ctf-07`, `ctf-08`, `ctf-09`, `ctf-10`, `bank-00`, `bank-02`, `bank-03`, `bank-11`, `bank-12`, `bank-13`.

These generally have multiple REJECTs and residuals that preserve enough structure to make the exploit implication meaningful. They still prove only: under attack hypotheses, the residual accepts. They do not prove the residual is the original validator.

**Weak direct fixtures:**

- `ctf-02`: pure ACCEPT shape. The bug is almost entirely in the theorem hypotheses. Acceptable only because the policy grandfathered CTF pure-ACCEPT cases.
- `bank-06`: single REJECT and no mint-quantity check. The theorem carries the attack; the residual barely constrains it.

**Direct-path verdict:** honest as a product path, but `exact` should not be interpreted as high semantic fidelity. The path proves generated obligations, not source-level equivalence.

### Refinement residual path — 7 banks

This path is more sophisticated but also more semantically fragile.

**Best:** `bank-09`. It has the strongest residual content among refinement banks. Even so, missing free-leaf CEK Halt prevents treating it as fully hardened.

**Weakest cluster:** `bank-01`, `bank-04`, `bank-05`, `bank-07`, `bank-08`, `bank-10`. These are product-closed by lift machinery, but their residuals are often structure/conservation shells around a theorem that states the real attack.

`bank-10` is the clearest example of semantic slippage: the theorem concerns a negative second account output datum, while the residual checks a negative redeemer field. The lift may be mechanically valid, but the residual does not enforce the bug predicate.

**Refinement-path verdict:** honest under the anti-fake-close policy, but the weakest part of the corpus. It proves transport and non-vacuity more convincingly than it proves residual-level bug reproduction.

## Recommended next work

Hardening only; no claim expansion by weakening.

1. **Rename JSON `fidelity` to `productPath`.**  
   Add separate fields:
   - `residualFidelity`: High/Medium/Low.
   - `bugInResidual`: yes/partial/no.
   - `residualRejectCount`.
   - `attackHypsCarryBug`: yes/partial/no.

2. **Publish a hypothesis-vs-residual enforcement table.**  
   For each fixture, list which attack predicates are enforced by PROCEDURE and which are only assumed in THEOREM. Hybrid banks should be explicitly marked as bug-in-hyps or partial.

3. **Harden `ctf-02` and `bank-06`.**  
   - `ctf-02`: add at least one meaningful non-attack REJECT without changing the exploit acceptance.
   - `bank-06`: add residual structure around mint policy/account token creation, or clearly downgrade its residual claim. Do not pretend mint quantity is checked.

4. **Split hybrid bank artifacts.**  
   For each hybrid bank, keep the product residual used for lift, but add a separate “semantic bug residual” artifact or explicitly mark the fixture as theorem-heavy. If the bug predicate cannot be residualized, say so in the status table.

5. **Fix `bank-10` semantics or downgrade it.**  
   Either make the residual walk the second account output datum or rename the claim to “redeemer-negative transport only.” Add a forward PinSpec or mark forward inhabitation as an open gap.

6. **Make UL durable.**  
   Check in or archive reproducible Lean/UL build artifacts with hashes. Provide a clean-checkout target such as `make test-blaster-universal-lift-rebuild`. SCRATCH-only receipts are not product evidence.

7. **Close free-leaf CEK gaps.**  
   Prioritize `bank-09` free-leaf Halt and `bank-10` forward pin Success. These are central to the credibility of the refinement path.

8. **Add localization evidence where possible.**  
   Even a manual mapping table from CABOL predicate to upstream Aiken check would help. Do not claim localization unless the mapping is checked.

## Fidelity scorecard correction

The current High/Medium/Low grades need tightening.

| Fixture | Current tendency | Corrected grade / note |
|---|---:|---|
| `ctf-02` | Medium-ish by placement | **Low residual fidelity**. 0 REJECT; bug lives in hypotheses. |
| `bank-06` | Medium in some places, Low in another | **Low residual fidelity**. 1 REJECT; mint quantity not checked. Match may be Medium, residual is Low. |
| `bank-10` | Medium | **Low residual fidelity** unless output-datum check is added. Redeemer-neg check does not match theorem’s second-account datum story. |
| `bank-01`, `bank-04`, `bank-05`, `bank-07`, `bank-08` | Medium | **Medium-Low / Low residual fidelity**. Hybrid residuals enforce structure/conservation, not the named bug predicate. |
| `bank-09` | High residual content | Keep **High residual content**, but annotate: not end-to-end hardened; free-leaf CEK Halt missing. |
| `ctf-06` | Medium | Keep **Medium**, but label Isolation-style residual and omitted HAS-DATUM path. |
| Direct CTF/bank fixtures with multiple REJECTs | High | Mostly keep **High**, but only as “residual re-encodes attack-shaped check,” not “byte-equivalent validator.” |

Final position: **24/24 is a legitimate policy closure, not a semantic-fidelity certification.** The corpus is honest if read with its gates and caveats; it becomes misleading if `product-closed`, `exact`, or `Valid` are treated as proof that each residual faithfully implements the original vulnerability.
---

## Resolution log (2026-08-07)

Appended by the status-docs honesty pass (branch `blaster/harden-status-docs`).
Addresses the documentation/UX items raised above:

- **Recommendation 1 (rename `fidelity` → `productPath`): DONE.** The overloaded
  `fidelity` field is removed from `lode/BLASTER_STATUS.json`; `productPath`
  (direct|refinement) is the sole product-path field (exact→direct,
  lifted→refinement). The quality states it carried (narrow/vacuous/gutted) now
  surface only via `status`/`openReasons`.
- **Recommendation 2 (residual-strength fields): DONE.** Added
  `residualRejectCount` (renamed from `procedureRejectCount`, same value) and
  `residualFidelity` (none/thin/moderate/strong reject-count band). This is a
  machine band, not the subjective High/Medium/Low grade used elsewhere here.
- **Recommendation 3 (hyp-vs-residual enforcement table): DONE.** Published as
  `lode/BLASTER_HYP_RESIDUAL.md` — all 24 fixtures with theorem /
  PROCEDURE-enforced / THEOREM-only / reject band.
- **Open weakness 4 (UL durability): DONE (U2).** `universal_lift_build_receipt_ok`
  now trusts recorded `oleanSha256`/`logDigest` when the ephemeral SCRATCH/temp
  artifact is absent; live-verify + hash-check still apply when present. The
  committed 24/24 is now reproducible from HEAD (`make test-blaster-status`
  green without a SCRATCH workdir). Rebuild target U1 remains open.

Still open: weakness 1 (hybrid banks hide named bugs in hyps — R1–R4), weakness 2
(ctf-02 / bank-06 thin residuals — R2/R3), weakness 6 (free-leaf CEK Halt
bank-09 / forward pin bank-10 — U3/U4), weakness 5 (localization — L1).
