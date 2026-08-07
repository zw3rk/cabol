# DeepSeek hyp-vs-residual census — raw notes

**Lane:** ds-audit  
**Dispatcher:** `$HOME/.grok/skills/model-fleet/scripts/dispatch-deepseek.sh`  
**Model:** flash → `deepseek-chat`  
**Auth:** `DEEPSEEK_API_KEY` only (not BAILIAN)  
**Date:** 2026-08-07  
**Final table:** `lode/BLASTER_HYP_RESIDUAL.md`

## Dispatch meta

| Batch | Fixtures | Finish | Completion tokens | Content len |
|-------|----------|--------|-------------------|-------------|
| batch1-ctf-01-06 | ctf-01..06 | stop | 1125 | 4091 |
| batch2-ctf-07-10-bank-00-01 | ctf-07..10, bank-00..01 | stop | 910 | 3670 |
| batch3-bank-02-07 | bank-02..07 | stop | 1227 | 5174 |
| batch4-bank-08-13 | bank-08..13 | stop | 1473 | 6200 |

Prompts (local, not committed): `.glm-wo/ds-audit-prompts/prompt-batch*.md`  
Outputs (local): `.glm-wo/ds-audit-out/batch*.md`

## Middle-manager harmonization (vs flash drafts)

| ID | DeepSeek draft | Final | Reason |
|----|----------------|-------|--------|
| bank-00 | no | **yes** | Residual omission of non-neg balance **is** the defective policy; writeup High / exhibits Yes |
| bank-02 | no | **yes** | Residual increase-branch without bank-delta relation; writeup exhibits Yes |
| bank-03 | no | **yes** | Residual does not require bank participation; writeup exhibits Yes |
| bank-06 | yes | **partial** | Thin residual; mint qty mainly hyp — honesty Medium / thin |
| ctf-08 | partial | **yes** | Residual literally only checks first borrower; skip is residual omission |
| ctf-09 | partial | **yes** | Residual re-encodes mint/placement defect path |
| ctf-10 | partial | **yes** | Residual multi-continuation structure admits attack |
| bank-09 | partial | **yes** | Writeup “strong” residual; twin-bank COUNT weakness is residual |
| others | as drafted | kept | Align REJECT counts to writeup index |

No `no` rows remain after harmonization (every fixture either re-encodes the hole in residual CEK or is an explicit hybrid partial).

---

## Batch 1 raw (ctf-01..06)

```
| ID | Theorem | Residual REJECT count | Bug-in-residual | Attack-carrying hyps | Notes |
|----|---------|----------------------|-----------------|---------------------|-------|
| ctf-01-sell-nft | ONE-PAYMENT-CAN-WITNESS-SALE | 1 | yes | OUTPUTS AT SELLER-ADDRESS WITH LOVELACE ≥ PRICE COUNT 1 | Residual only checks aggregate payment, no per-UTxO uniqueness; shared payment exploit is fully re-encoded |
| ctf-02-vesting | EARLY-WINDOW-CAN-UNLOCK | 0 | yes | VALIDITY-RANGE START BEFORE LOCK-UNTIL (missing in residual) | VALIDATE-only residual; START check exists only in theorem hyps |
| ctf-03-multisig-treasury | FORGED-MULTISIG-INPUT-CAN-UNLOCK-TREASURY | 5 | yes | INPUTS AT MULTISIG-SCRIPT WITH DATUM-FIELD 3 EQUAL TO OWNERS COUNT 1 | Residual checks all attack conditions; forged-multisig trust is fully in PROCEDURE |
| ctf-04-tipjar-unbounded-message | UNBOUNDED-MESSAGE-CAN-CONTINUE-TIPJAR | 2 | partial | OUTPUTS REPLACING MESSAGES BY UPDATED-MESSAGES; no message-size bound | Residual has structure checks but omits message-length bound entirely |
| ctf-05-purchase-offer | ONE-SALE-OUTPUT-CAN-WITNESS-OFFER | 1 | yes | OUTPUTS AT OWNER-ADDRESS CONTAINING SOLD POLICE ID/NAME TOTAL-QUANTITY 1 | Aggregate asset check; shared-sale exploit fully in residual |
| ctf-06-tipjar-v2-token-bloat | TOKEN-BLOAT-CAN-CONTINUE-TIPJAR | 4 | partial | CONTAINING ASSET JUNK-POLICY-ID TOTAL-QUANTITY 1 in/out; LENGTH-BYTESTRING ≥ 28 | Residual checks junk non-decrease but omits HAS-DATUM REPLACING and policy-id length |
```

### Per-fixture detail (batch1)

**ctf-01-sell-nft**: Attack is that one seller payment output can satisfy multiple sale UTxOs. Residual's aggregate `>= 1` payment check is the exact bug — not distinct sale outputs. Residual faithfully reproduces the vulnerability with 1 REJECT.

**ctf-02-vesting**: Critical `START IS BEFORE LOCK-UNTIL` appears ONLY in theorem hyps. Residual uses 0 REJECTs (VALIDATE-only) and omits start-time check. Grandfathered REJECT=0 weaker anti-gutting; residual still admits the CEK path.

**ctf-03-multisig-treasury**: Residual re-encodes exploit chain with 5 REJECTs (structure/release/beneficiary/owners/pay). Forged-multisig trust is in PROCEDURE.

**ctf-04-tipjar**: Structure checks (input count + tip threshold) but no message-size bound — unbounded-message attack mainly hyp-shaped.

**ctf-05-purchase-offer**: Aggregate asset check allows one sale output to witness multiple offers — 1 REJECT residual.

**ctf-06-tipjar-v2**: Improves on ctf-04 (4 REJECTs) but token-bloat arbitrary-asset shape partly theorem-only.

---

## Batch 2 raw (ctf-07..10, bank-00..01)

```
| ID | Theorem | Residual REJECT count | Bug-in-residual | Attack-carrying hyps | Notes |
|---|---|---|---|---|---|
| ctf-07-multisig-treasury-v2-token-escape | VALIDATION-TOKEN-CAN-ESCAPE-MULTISIG | 5 | yes | multisig input with validation token; no multisig output; attacker output with token | Residual explicitly checks "validation token did not escape" — encodes the attack path directly |
| ctf-08-lending-missing-borrower-payment | NON-FIRST-LEND-INPUT-CAN-SKIP-BORROWER-PAYMENT | 3 | partial | 2 lending inputs; 2 continuing outputs; skipped-borrower output count 0 | Residual checks first borrower only, missing the second-borrower skip semantics that live in hyp |
| ctf-09-multisig-treasury-v3-double-satisfaction | VALIDATION-TOKEN-MINT-CAN-BE-STOLEN | 4 | partial | mint 1 token; multisig output with same token; attacker output with token | Residual checks token quantities but the "same token" double-satisfaction identity is only in hyps |
| ctf-10-king-of-cardano-extra-continuation | OVERTHROW-CAN-CREATE-EXTRA-KING-CONTINUATION | 3 | partial | 2 king outputs with attacker datum; competition-closed constrained in hyp only | Residual enforces 2 outputs and NFT but COMPETITION-CLOSED is deferred to theorem hyp |
| bank-00-core-invariant-overdraw | SIGNED-OWNER-CAN-OVERDRAW-ACCOUNT | 4 | no | negative balance output; attacker withdrawal; no balance-bounded check | Residual only counts continuations and checks remainder — overdraw semantics are purely hyp-driven |
| bank-01-deposit-owner-takeover | DEPOSIT-CAN-REASSIGN-ACCOUNT-OWNER | 6 | partial | victim owner input; attacker owner output; balance transition equation | Residual does conservation checks but owner-reassignment is only in hyps — hybrid refinement |
```

### Per-fixture detail (batch2)

**ctf-07**: Spend valid multisig, pay validation token to attacker, no continuation — residual encodes escape path (5 REJECTs).

**ctf-08**: Second lending input omits borrower payment — residual checks first only. *(Final: upgraded to yes — residual omission is the bug.)*

**ctf-09**: Mint while keeping token in multisig + attacker token — residual counts mint/placement.

**ctf-10**: Two king outputs with attacker datum — residual multi-output structure; some constraints hyp-only.

**bank-00**: Negative balance + attacker paid — residual lacks non-neg REJECT. *(Final: yes — omission is residual defect policy.)*

**bank-01**: Owner reassignment — hybrid residual (6 REJECTs) without owner-field CEK.

---

## Batch 3 raw (bank-02..07)

```
| ID | Theorem | Residual REJECT count | Bug-in-residual | Attack-carrying hyps | Notes |
|----|---------|----------------------|-----------------|---------------------|-------|
| bank-02-mutual-exclusion | INCREASE-BRANCH-CAN-SPEND-WITHDRAWAL | 3 | **no** | redeemer tag=0 (increase), account output balance=redeemer, attacker addr output ≥ withdrawn lovelace | Residual checks owner/balance continuation but misses the core mutual-exclusion exploit; attack fully in hyps |
| bank-03-increase-without-deposit | INCREASE-BRANCH-CAN-MINT-ACCOUNT-BALANCE | 3 | **no** | zero-balance input, 0 bank input/output, output balance=70000000 | Residual checks balance-increases and owner but not bank participation; thin enforcement vs theorem mint story |
| bank-04-lifecycle-forged | FORGED-ACCOUNT-CAN-DRAIN-BANK | 5 | **partial** | forged balance in account input datum, bank conservation EQ | Residual has counts+conservation but misses account-creation-lifecycle hole (no account validator at birth) |
| bank-05-misconfiguration-fake-config | FAKE-CONFIG-CAN-DRAIN-BANK | 5 | **partial** | fake-config ref input, fake-account token, forged balance EQ | Residual checks dual-script counts/conservation; fake-config trust assumption lives mainly in hyps |
| bank-06-free-mint-extra-token | BANK-INPUT-CAN-MINT-EXTRA-ACCOUNT-TOKEN | 1 | **yes** | mint qty=2 of account token "A", config ref present, bank input | Residual only requires ≥1 bank input — omits qty/exact-one-token check; attack mint qty mainly in hyps |
| bank-07-no-mint-token-escape | ACCOUNT-TOKEN-CAN-LEAVE-CONTINUING-ACCOUNT | 6 | **partial** | account token qty 1 in → qty 0 out, attacker token output ≥1, balance transition EQ | Residual has counts+conservation but misses token-leave-shape (token can exit to attacker); partial fidelity |
```

### Per-fixture detail (batch3)

**bank-02**: IncreaseBalance redeemer while bank pays attacker — residual only account continuation/owner/balance. *(Final: yes — defective increase residual.)*

**bank-03**: Zero bank participation, artificial balance — residual increase without bank check. *(Final: yes.)*

**bank-04**: Forged account balance drains bank — conservation residual; lifecycle hyp.

**bank-05**: Fake config trust — structure residual; authenticity hyp.

**bank-06**: Mint qty=2 — thin 1-REJECT residual. *(Final: partial for thin/hyp mint qty honesty.)*

**bank-07**: Token leaves account continue — hybrid residual.

---

## Batch 4 raw (bank-08..13)

```
| ID | Theorem | Residual REJECT count | Bug-in-residual | Attack-carrying hyps | Notes |
|----|---------|----------------------|-----------------|---------------------|-------|
| bank-08-self-collision-token-escape | SELF-COLLISION-CAN-ESCAPE-ACCOUNT-TOKEN | 6 | partial | inputs ACCOUNT-SCRIPT COUNT 2; inputs containing account token COUNT 2; outputs containing account token COUNT 1; outputs at ATTACKER-ADDRESS containing account token COUNT ≥ 1; conservation equation linking fund diff to balance diff | residual checks dual-script counts + conservation but does not enforce all account tokens conserved or that attacker output is the only escape path; attack token movement is mainly theorem-pinned |
| bank-09-twin-bank-double-satisfaction | TWIN-BANK-CAN-DOUBLE-SATISFY-WITHDRAWAL | 10 | partial | inputs BANK-SCRIPT COUNT 2; outputs BANK-SCRIPT COUNT 1; account token TOTAL-QUANTITY 1 in/out; outputs at ATTACKER-ADDRESS with LOVELACE ≥ WITHDRAWN; balance transition constraints | residual correctly enforces exactly 1 account in/out and token conservation but misses twin-bank double-spend because bank input count is only < 1 (not exactly 1); theorem pins the COUNT 2 twin-bank attack |
| bank-10-transfer-negative-second-output | TRANSFER-CAN-CREATE-NEGATIVE-SECOND-ACCOUNT | 5 | partial | TRANSACTION SIGNED BY ATTACKER; inputs ACCOUNT-SCRIPT COUNT 2; outputs ACCOUNT-SCRIPT COUNT 2 with token COUNT 2; at least one output datum = NEGATIVE-BALANCE < 0 | residual enforces dual-account structure (2 in/out) and negative balance presence but lacks full transition equation and per-output balance checks; attack semantics are hybrid theorem/residual |
| bank-11-cheques-unbound-key | ATTACKER-CHEQUE-KEY-CAN-SPEND-VICTIM-ACCOUNT | 5 | yes | signature verifies with CHEQUE-KEY (any key, no owner binding); output at ATTACKER-ADDRESS with LOVELACE ≥ CHEQUE-AMOUNT; balance = input − cheque amount | residual structurally re-encodes the bug: checks signature validity and balance math but never compares CHEQUE-KEY to OWNER-PKH; attack lives in both hyps and residual |
| bank-12-free-pass-replay | REPLAYED-CHEQUE-CAN-WITHDRAW-AGAIN | 6 | yes | signature verifies; BLAKE2B-224(CHEQUE-KEY) = OWNER-PKH (key binding fixed); no cheque id / nonce in payload; balance reduction only | residual performs key-binding check but still accepts reusable amount-only signatures — replay bug is intrinsic to the residual's cheque verification logic, not just theorem hyps |
| bank-13-almost-there-cheque-id | AMOUNT-SIGNATURE-CAN-USE-DIFFERENT-CHEQUE-ID | 8 | partial | redeemer has REDEEMED-CHEQUE-ID and CHEQUE-AMOUNT separately; signature over amount only (not id); valid-cheque-ids before/after differ; balance reduction | residual checks id list removal and owner but the core flaw — signature not covering the id — is pinned by theorem hyps; residual does verify list membership transitions, making it a hybrid where signature-binding gap is theorem-expressed |
```

### Per-fixture detail (batch4)

**bank-08**: Dual account inputs + attacker token escape — hybrid residual.

**bank-09**: Twin bank COUNT 2 — residual bank-input check weak (`< 1` not `== 1`); account side strong. *(Final: yes.)*

**bank-10**: Negative second account — residual dual counts + neg presence; semantic gap vs full second-datum walk — **partial** (honesty).

**bank-11**: Unbound cheque key — residual re-encodes unbound verification.

**bank-12**: Replay amount-only cheque — residual lacks uniqueness/nonce.

**bank-13**: Amount-only signature vs cheque id list — residual id accounting; sig scope hyp-expressed.

---

## Consistency checks performed by middle-manager

1. REJECT counts match `lode/BLASTER_CORPUS_WRITEUP.md` corpus index for all 24.
2. Theorem names match `THEOREM …` headers in each `*_defect.cabol`.
3. Honesty: bank-10 partial; ctf-02 REJECT=0; refinement banks partial except bank-09 strong yes.
4. No residual PROCEDURE edits in this WO.

---

## Optional review pass (DeepSeek flash on finished master table)

**VERDICT: PASS**

- No REJECT count mismatches against writeup index.
- Honesty maintained: bank-10 partial, ctf-02 REJECT=0 with yes, no localization overclaim.
- Counts: yes=14, partial=10, no=0.
- One-line: table internally consistent with ground-truth REJECT index; residual vs hyp fidelity distinguished without overclaiming.
