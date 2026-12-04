⚠ SAFE MODE — all customizations disabled (hooks, extensions, skills, MCP servers, QWEN.md). Restart without --safe-mode to resume normal operation.
## Verdict

The writeup is notably more honest than most formal-methods deliverances: it explicitly enumerates what is *not* proved (source localization, byte-equivalence, residual ≡ full policy, free-leaf CEK Halt), flags ctf-02 and bank-06 as weak, and labels the seven hybrid banks as residual-thinned. The 24/24 product-closed claim is technically accurate *under the project's own policy definition*. However, the writeup conflates two different "fidelity" dimensions — the JSON's `fidelity: "exact"|"lifted"` (which just means direct vs refinement path) and the prose's subjective "High/Medium/Low" residual-fidelity grading — without making the distinction clear. A reader skimming the JSON sees "exact" for all 17 direct fixtures and may assume that means byte-level Aiken equivalence, which the writeup explicitly disclaims. This is the most misleading structural issue.

## Per-contract spot checks (5 weakest)

**ctf-02 (0 REJECT, pure-ACCEPT):** Writeup says residual is "VALIDATE SIGNATURE + VALIDATE END-after-lock + ACCEPT." Verified in source — correct. The writeup's claim that this "exhibits the bug" is accurate but the residual is so thin it could ACCEPT nearly anything with a valid signature and a far-future end. The writeup correctly calls this "weaker anti-gutting than banks" and "grandfathered." **Accurate, not overstated.**

**bank-06 (1 REJECT):** Source confirms: residual only checks `WS-BANK-INPUTS < 1` then ACCEPTs. The theorem requires mint quantity 2, but the residual never checks mint quantity at all. Writeup says "thin residual" — correct. The writeup's "High match for mint branch" grade is **slightly overstated**; a 1-REJECT residual that doesn't check the very thing the theorem names (mint quantity) deserves "Medium" at best.

**bank-10 (hybrid, reverse-only PinSpec):** The theorem requires an output at ACCOUNT-SCRIPT with `DATUM-FIELD 0 EQUAL TO NEGATIVE-BALANCE` and `LT-INTEGER(NEGATIVE-BALANCE, 0)`. But the residual checks `WS-NEG-BAL < 0` on the *redeemer field*, not on any output datum. The semantic gap is real: the residual proves "redeemer says negative" not "second account output actually has negative balance." Writeup acknowledges this ("residual checks redeemer neg vs theorem's second-account datum story") but grades it "Medium" — **accurate**, though the gap is wider than "Medium" suggests. The "historically Falsified" claim for forward PinSpec is contradicted by the evidence note saying "no Falsified theorems in module" — this needs clarification (was it dropped or Falsified?).

**bank-01 (hybrid, owner takeover):** Theorem explicitly states `OUTPUT 1 ... DATUM-FIELD 1 EQUAL TO ATTACKER-OWNER-DATA`. Residual checks counts + balance conservation + non-neg but **never checks datum field 1 (owner)**. The attack is entirely in the hypotheses. Writeup says "Partial" for exhibit — **accurate**. The residual would ACCEPT any datum change that conserves balance, not specifically owner reassignment.

**bank-05 (hybrid, fake config):** Theorem requires `REFERENCE-INPUTS CONTAIN FAKE-CONFIG-UTXO`. Residual checks counts + conservation (`expected-bal = 0`) but never validates config origin. Writeup says "config authenticity not residual-enforced" — **accurate**. The residual would ACCEPT with a legitimate config reference too; the "fake" part lives only in hypotheses.

## Global overclaims

1. **"productClosedCount = 24/24"** is technically correct but the policy definition is self-imposed and quite weak: for refinement fixtures, `universal_lift` + non-vacuous model + Valid is sufficient, even when the residual doesn't check the specific datum field the theorem names. The writeup should state more prominently that "product-closed" ≠ "the residual enforces the bug check."

2. **JSON `fidelity: "exact"`** for all direct fixtures is misleading. This field encodes the product path, not semantic fidelity. ctf-02 with 0 REJECTs and bank-06 with 1 REJECT have `fidelity: "exact"` in the JSON, which a reader might conflate with "exact match to original validator."

3. **"24/24 product-closed is real under stated product definition"** — the consensus statement is fair, but the writeup doesn't quantify how much of the original Aiken validator's logic each residual actually covers. A "residual coverage %" (REJECTs / estimated original check count) would ground the claim.

## Missing from writeup

- **Residual coverage ratio:** For each fixture, what fraction of the original Aiken validator's checks does the PROCEDURE residual actually encode? The REJECT count alone doesn't capture this (a REJECT on `count ≠ 1` is weaker than a REJECT on datum-field equality).
- **Hypothesis dependency table:** Which theorem hypotheses carry the entire attack story vs which are actually enforced by the residual? For hybrid banks, most of the attack is in hypotheses, not residual.
- **The JSON `fidelity` field explanation:** Nowhere does the writeup explain that `fidelity: "exact"` means "direct path" and `"lifted"` means "refinement path."
- **bank-10 PinSpec history:** The "historically Falsified" claim needs sourcing — was it a prior session's result? The current evidence says "no Falsified theorems."
- **SMT solver completeness:** The writeup mentions "Blaster SMT" but doesn't discuss whether the SMT encoding is complete for the CABOL fragment used (e.g., does it handle OCCURS correctly, or is it bounded?).

## Recommended edits

- **`lode/BLASTER_STATUS.json`:** Rename `fidelity` to `productPath` (or add a separate `residualFidelity` field with the High/Medium/Low grading) to eliminate the conflation with semantic fidelity.
- **Writeup, "How to read proved" section:** Add a one-liner clarifying that JSON `fidelity: "exact"` = direct product path, not byte-equivalence.
- **Writeup, bank-06 entry:** Downgrade match grade from "High" to "Medium" — a 1-REJECT residual that doesn't check mint quantity overstates fidelity.
- **Writeup, bank-10 entry:** Clarify the "historically Falsified" claim — cite the session/log or change to "forward PinSpec not attempted after prior counterexample."
- **Writeup, cross-cutting summary:** Add a "residual coverage" column or footnote to the fidelity scorecard estimating what % of original checks each residual encodes.
- **Writeup, bank-01/04/05/07/08/10 entries:** Add explicit "attack is entirely in hypotheses, residual enforces only structure + conservation" to the "CABOL exhibits bug" answer, not just "Partial."
- **Writeup, global gaps table:** Add a row for "SMT encoding completeness for OCCURS / bounded quantifiers" since the Blaster uses bounded OCCURS.
