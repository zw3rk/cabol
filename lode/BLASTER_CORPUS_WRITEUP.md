# Blaster corpus writeup — fidelity, bugs, proofs, gaps

**Corpus:** 24 defect fixtures (10 CTF + 14 bank) from
[Invariant-0/cardano-ctf](https://github.com/Invariant-0/cardano-ctf).  
**Registry:** `lode/BLASTER_STATUS.json` — **productClosedCount = 15/24**
(machine-derived; `make test-blaster-status`), at clean proof revision
`a83ba3f52`: 9 direct proofs and 6 refinements, freshly rebuilt and resealed
with only `propext`, `Classical.choice` and `Quot.sound`. Nine rows remain
open; see `lode/BLASTER_NEXT.md` for domain, fuel and qualification limits.
**Upstream mapping:** `scripts/cardano_ctf_mappings.sh`.  
**Local audit:** `make audit-cardano-ctf` / `scripts/audit_cardano_ctf_corpus.sh`
(requires Invariant-0 marker + one `predicates-imply-accepts` theorem per file).  
**Evidence:** `test/blaster_evidence/<id>.json` records per-row evidence.
Current `proof-run-v3` receipts seal canonical pre-build and terminal-completion records
from the same bounded log. The seal covers the current source, all generated
artifacts and Lean inputs, root build/toolchain files, and every locked
dependency source tree after patching. Only the exact current-flake Nix proof
tools are eligible; arbitrary PATH tools and LAKE overrides are rejected. Nix
vendor path locks bind their final tree bytes to the generated manifest's pins
without introducing a second revision authority. Refreshing a legacy top-level
hash does not make old evidence current.
The active campaign pins a clean generator revision in `lode/blaster/ledger.json`.
Retain `test/blaster_evidence/campaign-v03/` locally, including the sealed
log and project for every attempt. Refinements also need a current
`universallift-rebuild-v2` receipt. Product v2 receipts cannot close a row.

**Original close date:** 2026-08-06. **Current revalidation:** 2026-12-18.

For each contract this document answers:

1. **Match to original** — Is the CABOL file a faithful transcription of the
   Aiken challenge (structure, attack, intended missing check)?  
   *Not* byte-identical source; “representative transcription.”
2. **Original bug** — What the upstream CTF intends as the vulnerability.
3. **CABOL exhibits the bug** — Whether THEOREM + PROCEDURE still encode that
   exploit story (and how tightly).
4. **What we proved** — The Blaster / Lean obligation that is `Valid`.
5. **What’s missing** — Residual weakening, multi-script story, free-leaf CEK,
   localization, etc.

---

## How to read “proved”

Every closed fixture has a CABOL theorem of the form:

```text
ASSUME VALID LEDGER CONTEXT.
IF <attack-shaped hypotheses>
THEN SCRIPT ACCEPTS.
```

Blaster generates and SMT-closes Lean:

```text
∀ ctx. hypotheses(ctx) → isSuccessful(applied_<contract>.prop ctx)
```

where `.prop` is CEK of the **compiled PROCEDURE residual** (`#prep_uplc`,
fuel 10000). Evidence: `test/blaster_evidence/<id>.json` with `result: Valid`.

**That is exploit reproduction under authored hyps — not automatic
localization of a missing source line, and not a proof that the residual is
byte-equivalent to the original Aiken validator.**

### Product paths

| Path | Fixtures | Extra requirements |
|------|----------|--------------------|
| **direct** | 17 (ctf-01..10; bank-00,02,03,06,11,12,13) | Valid + evidence |
| **refinement** | 7 residual (bank-01,04,05,07,08,09,10) | Valid + non-vacuous model + `universal_lift` (`bankNN_pinned_to_original` via pin-Success transport) + UL build receipt |

**JSON `productPath` field (renamed from `fidelity`, do not confuse with prose grades):**
In `lode/BLASTER_STATUS.json`, `productPath: "direct"` is the **direct product path**
(was `fidelity: "exact"`) and `productPath: "refinement"` is the **refinement /
universal_lift path** (was `fidelity: "lifted"`). It does **not** mean
byte-equivalent Aiken residual. The former overloaded `fidelity` field is **removed**
(2026-08-07 honesty pass); the quality states it carried (narrow/vacuous/gutted) now
surface only via `status`/`openReasons`. Three machine fields carry residual strength
and localization: `residualRejectCount` (REJECT keyword count; renamed from
`procedureRejectCount`, same value), `residualFidelity` (none/thin/moderate/strong
reject-count band — **not** the subjective grade below), and **`bugInResidual`**
(yes/partial/no — where the exploit is actually enforced, sourced from
`lode/BLASTER_HYP_RESIDUAL.md`; R4 hybrid banks 01/04/05/07/08 are permanently
`partial`). Prose **High / Medium / Low**
grades below remain the subjective residual-fidelity assessment.

### Matching methodology (all 24)

| Check | Status |
|-------|--------|
| Mapping table complete | Yes — 24 rows in `cardano_ctf_mappings.sh` |
| CABOL header cites `Invariant-0/cardano-ctf/…` | Yes (audit) |
| Exactly one defect-direction Blaster theorem | Yes (audit) |
| Upstream folder exists in local clone | Yes — `SCRATCH/cardano-ctf-upstream` (or `CARDANO_CTF_DIR`) |
| Byte-identical Aiken↔CABOL | **No** — intentional COBOL-style re-expression |
| Residual ≡ full production policy | **No** for many fixtures — residual is proof-oriented (sometimes hybrid) |

**Fidelity grades:**

- **High** — PROCEDURE residual re-encodes the main missing check / attack CEK.
- **Medium** — THEOREM encodes full attack; PROCEDURE is a thinner residual that still ACCEPTS under those hyps.
- **Low** — PROCEDURE largely structure-only or pure ACCEPT; attack lives almost only in hyps.

---

## Corpus index

| ID | Path | CABOL source | Upstream | Theorem | REJECT | Wall (s) |
|----|------|--------------|----------|---------|--------|----------|
| ctf-01-sell-nft | direct | `ctf_01_sell_nft_shared_payment_defect.cabol` | `01_sell_nft` | `ONE-PAYMENT-CAN-WITNESS-SALE` | 1 | 158 |
| ctf-02-vesting | direct | `ctf_02_vesting_defect.cabol` | `02_vesting` | `EARLY-WINDOW-CAN-UNLOCK` | 1 | 149 |
| ctf-03-multisig-treasury | direct | `ctf_03_multisig_treasury_forged_multisig_defect.cabol` | `03_multisig_treasury` | `FORGED-MULTISIG-INPUT-CAN-UNLOCK-TREASURY` | 5 | 240 |
| ctf-04-tipjar | direct | `ctf_04_tipjar_unbounded_message_defect.cabol` | `04_tipjar` | `UNBOUNDED-MESSAGE-CAN-CONTINUE-TIPJAR` | 2 | 220 |
| ctf-05-purchase-offer | direct | `ctf_05_purchase_offer_shared_sale_defect.cabol` | `05_purchase_offer` | `ONE-SALE-OUTPUT-CAN-WITNESS-OFFER` | 1 | 203 |
| ctf-06-tipjar-v2 | direct | `ctf_06_tipjar_v2_token_bloat_defect.cabol` | `06_tipjar_v2` | `TOKEN-BLOAT-CAN-CONTINUE-TIPJAR` | 4 | 204 |
| ctf-07-multisig-treasury-v2 | direct | `ctf_07_multisig_treasury_v2_token_escape_defect.cabol` | `07_multisig_treasury_v2` | `VALIDATION-TOKEN-CAN-ESCAPE-MULTISIG` | 5 | 3620 |
| ctf-08-lending | direct | `ctf_08_lending_missing_borrower_payment_defect.cabol` | `08_lending` | `NON-FIRST-LEND-INPUT-CAN-SKIP-BORROWER-PAYMENT` | 3 | 369 |
| ctf-09-multisig-treasury-v3 | direct | `ctf_09_multisig_treasury_v3_double_satisfaction_defect.cabol` | `09_multisig_treasury_v3` | `VALIDATION-TOKEN-MINT-CAN-BE-STOLEN` | 4 | 324 |
| ctf-10-king-of-cardano | direct | `ctf_10_king_of_cardano_extra_continuation_defect.cabol` | `10_king_of_cardano` | `OVERTHROW-CAN-CREATE-EXTRA-KING-CONTINUATION` | 3 | 297 |
| bank-00-core-invariant | direct | `bank_00_core_invariant_overdraw_defect.cabol` | `bank_00_core_invariant` | `SIGNED-OWNER-CAN-OVERDRAW-ACCOUNT` | 4 | 1782 |
| bank-01-deposit | refinement | `bank_01_deposit_owner_takeover_defect.cabol` | `bank_01_deposit_vulnerability` | `DEPOSIT-CAN-REASSIGN-ACCOUNT-OWNER` | 6 | 210 |
| bank-02-mutual-exclusion | direct | `bank_02_mutual_exclusion_increase_branch_defect.cabol` | `bank_02_mutual_exclusion` | `INCREASE-BRANCH-CAN-SPEND-WITHDRAWAL` | 3 | 615 |
| bank-03-increase-balance | direct | `bank_03_increase_balance_without_deposit_defect.cabol` | `bank_03_increase_balance` | `INCREASE-BRANCH-CAN-MINT-ACCOUNT-BALANCE` | 3 | 504 |
| bank-04-lifecycle | refinement | `bank_04_lifecycle_forged_account_defect.cabol` | `bank_04_lifecycle` | `FORGED-ACCOUNT-CAN-DRAIN-BANK` | 5 | 240 |
| bank-05-misconfiguration | refinement | `bank_05_misconfiguration_fake_config_defect.cabol` | `bank_05_misconfiguration` | `FAKE-CONFIG-CAN-DRAIN-BANK` | 5 | 120 |
| bank-06-free-mint | direct | `bank_06_free_mint_extra_account_token_defect.cabol` | `bank_06_free_mint` | `BANK-INPUT-CAN-MINT-EXTRA-ACCOUNT-TOKEN` | 2 | 156 |
| bank-07-no-mint-no-problem | refinement | `bank_07_no_mint_no_problem_token_escape_defect.cabol` | `bank_07_no_mint_no_problem` | `ACCOUNT-TOKEN-CAN-LEAVE-CONTINUING-ACCOUNT` | 6 | 200 |
| bank-08-self-collision | refinement | `bank_08_self_collision_token_escape_defect.cabol` | `bank_08_self_collision` | `SELF-COLLISION-CAN-ESCAPE-ACCOUNT-TOKEN` | 6 | 300 |
| bank-09-twin-bank | refinement | `bank_09_twin_bank_double_satisfaction_defect.cabol` | `bank_09_twin_bank` | `TWIN-BANK-CAN-DOUBLE-SATISFY-WITHDRAWAL` | 10 | 797 |
| bank-10-transfer | refinement | `bank_10_transfer_negative_second_output_defect.cabol` | `bank_10_transfer` | `TRANSFER-CAN-CREATE-NEGATIVE-SECOND-ACCOUNT` | 7 | 150 |
| bank-11-cheques | direct | `bank_11_cheques_unbound_key_defect.cabol` | `bank_11_cheques` | `ATTACKER-CHEQUE-KEY-CAN-SPEND-VICTIM-ACCOUNT` | 5 | 1538 |
| bank-12-free-pass | direct | `bank_12_free_pass_replay_defect.cabol` | `bank_12_free_pass` | `REPLAYED-CHEQUE-CAN-WITHDRAW-AGAIN` | 6 | 1179 |
| bank-13-almost-there | direct | `bank_13_almost_there_cheque_id_defect.cabol` | `bank_13_almost_there` | `AMOUNT-SIGNATURE-CAN-USE-DIFFERENT-CHEQUE-ID` | 8 | 2715 |

CABOL paths are under `test/contracts/`. Wall times from evidence `wallClockSeconds`.

---

# CTF levels (direct product path)

> **Historical scope (2026-11-29):** every `4. Proved … Valid` cell from
> ctf-01 through bank-13 records the *former* evidence runs
> (`test/blaster_evidence/<id>.json`, 2026-08-06/07 source hashes). Those historical runs
> are not current evidence. Authoritative product state is **15/24** in
> `lode/BLASTER_STATUS.json`. Nothing below is a current proof claim.

## ctf-01-sell-nft

**Sources:** `test/contracts/ctf_01_sell_nft_shared_payment_defect.cabol` ←
`01_sell_nft/validators/nft_sell.ak`  
**Theorem:** `ONE-PAYMENT-CAN-WITNESS-SALE` · **REJECT:** 1 · **Path:** direct · **Wall:** 158s

| # | Answer |
|---|--------|
| **1. Match** | **High.** Header and residual match “one seller payment witnesses a sale.” Representative transcription of the double-satisfaction sale pattern. |
| **2. Original bug** | Shared-payment / double satisfaction: two sale UTxOs with the same seller can both accept if **one** payment to the seller covers both validators independently. The validator never tags payment to *this* sale UTxO. |
| **3. CABOL exhibits bug** | **Yes.** If some output pays seller ≥ price, ACCEPT. Residual: count seller payments; REJECT only if &lt;1; else ACCEPT. Does not require per-sale unique payment. |
| **4. Proved** | Direct Valid: attack hyps ⇒ residual CEK Success. |
| **5. Missing** | End-to-end dual-sale transaction theorem; multi-script interaction proof; localization of missing “payment tagged to this UTxO” check. |

---

## ctf-02-vesting

**Sources:** `test/contracts/ctf_02_vesting_defect.cabol` ←
`02_vesting/validators/vesting.ak`  
**Theorem:** `EARLY-WINDOW-CAN-UNLOCK` · **REJECT:** 1 · **Path:** direct · **Wall:** 149s

| # | Answer |
|---|--------|
| **1. Match** | **High** for the time-window bug. Residual now has a real REJECT keyword (signatory count ≥1) in addition to `VALIDATE`. |
| **2. Original bug** | Vesting checks validity-range **end after lock**, not **start after lock** — early unlock with far-future `valid-to`. |
| **3. CABOL exhibits bug** | **Yes.** Theorem requires START **before** lock **and** END **after** lock ⇒ ACCEPT. Residual validates signature + END after lock and REJECTs zero-signatory transactions, but still does not require START after lock. |
| **4. Proved** | Direct Valid. |
| **5. Missing** | **REJECT ≥1** — the pure-ACCEPT CTF grandfather is lifted for this fixture (signatory-count structural REJECT). The early-window attack stays open: no START-after-lock residual REJECT (that would be the fix). |

**Why START-after-lock cannot deepen the residual (residual-deep lane, 2026-08-07).**
The named defect *is* the omission of the `validity_range.start > lock_until`
check. Adding a residual `IF SCR-RANGE-START >= LOCK-UNTIL-TIMESTAMP THEN
REJECT` would model the **fixed** upstream validator, not the defective one —
the residual would then REJECT exactly the `EARLY-WINDOW-CAN-UNLOCK` hyp set
(START **before** lock), so the theorem would **Falsify** instead of ACCEPT and
the product-close (attack admission) would break. The non-attack REJECT ceiling
for *this* defective policy is therefore the existing signatory-count gate; any
further REJECT on the validity range contradicts the fixture. This is an honest
logical ceiling, not a tooling gap. No residual source change was made; the
`make test-blaster-ctf-02-nix` proof was **not** re-run (no source delta to
re-prove — re-running baseline is thrash, per the lane hard rule).

---

## ctf-03-multisig-treasury

**Sources:** `test/contracts/ctf_03_multisig_treasury_forged_multisig_defect.cabol` ←
`03_multisig_treasury/validators/treasury.ak`  
**Theorem:** `FORGED-MULTISIG-INPUT-CAN-UNLOCK-TREASURY` · **REJECT:** 5 · **Path:** direct · **Wall:** 240s

| # | Answer |
|---|--------|
| **1. Match** | **High.** Trusts multisig datum “all signed.” |
| **2. Original bug** | Treasury trusts a multisig input’s datum claiming full owner signatures; companion multisig Use branch is weak (any listed signed user), so a forged/weak multisig spend unlocks treasury. |
| **3. CABOL exhibits bug** | **Yes.** Residual REJECTs structure/release/beneficiary/owners/pay (5) but still admits the forged-multisig unlock path under theorem hyps. |
| **4. Proved** | Direct Valid. |
| **5. Missing** | Full multi-validator composition (treasury + multisig) as one product theorem; original Aiken multi-script closed world. |

---

## ctf-04-tipjar

**Sources:** `test/contracts/ctf_04_tipjar_unbounded_message_defect.cabol` ←
`04_tipjar/validators/tipjar.ak`  
**Theorem:** `UNBOUNDED-MESSAGE-CAN-CONTINUE-TIPJAR` · **REJECT:** 2 · **Path:** direct · **Wall:** 220s

| # | Answer |
|---|--------|
| **1. Match** | **High.** Unbounded message / datum bloat on AddTip. |
| **2. Original bug** | AddTip preserves owner and tip floor but does not bound message/datum size → DoS / unusable jar for later honest tippers. |
| **3. CABOL exhibits bug** | **Yes.** Residual REJECTs only tipjar input count + tip too small (2) — no message-length bound. |
| **4. Proved** | Direct Valid. |
| **5. Missing** | Explicit “message length unbounded” residual dual; full off-chain contention narrative. |

---

## ctf-05-purchase-offer

**Sources:** `test/contracts/ctf_05_purchase_offer_shared_sale_defect.cabol` ←
`05_purchase_offer/validators/purchase_offer.ak`  
**Theorem:** `ONE-SALE-OUTPUT-CAN-WITNESS-OFFER` · **REJECT:** 1 · **Path:** direct · **Wall:** 203s

| # | Answer |
|---|--------|
| **1. Match** | **High.** Shared sale output for multiple offers. |
| **2. Original bug** | Purchase offer only checks some output delivers the NFT to seller; one sale can witness many offers. |
| **3. CABOL exhibits bug** | **Yes.** Residual REJECTs only “asset not sold” (1). |
| **4. Proved** | Direct Valid. |
| **5. Missing** | Multi-offer batch theorem; payment uniqueness. |

---

## ctf-06-tipjar-v2

**Sources:** `test/contracts/ctf_06_tipjar_v2_token_bloat_defect.cabol` ←
`06_tipjar_v2/validators/tipjar.ak`  
**Theorem:** `TOKEN-BLOAT-CAN-CONTINUE-TIPJAR` · **REJECT:** 4 · **Path:** direct · **Wall:** 204s

| # | Answer |
|---|--------|
| **1. Match** | **Medium–high.** Token bloat after v1 fixes; residual intentionally Isolation-style (tip+junk; message bounds left abstract via UPDATED-MESSAGES witness). |
| **2. Original bug** | After message bounds / non-negative token deltas, attacker can still **bloat junk native tokens** so the jar is unusable. |
| **3. CABOL exhibits bug** | **Yes, with residual engineering.** Residual REJECTs structure/tip/token decrease; hyps encode junk continue. |
| **4. Proved** | Direct Valid (evidence notes Isolation residual). |
| **5. Missing** | Full v2 message-bound residual in PROCEDURE; HAS-DATUM path deliberately omitted in product residual. |

---

## ctf-07-multisig-treasury-v2

**Sources:** `test/contracts/ctf_07_multisig_treasury_v2_token_escape_defect.cabol` ←
`07_multisig_treasury_v2/validators/multisig.ak`  
**Theorem:** `VALIDATION-TOKEN-CAN-ESCAPE-MULTISIG` · **REJECT:** 5 · **Path:** direct · **Wall:** 3620s

| # | Answer |
|---|--------|
| **1. Match** | **High.** Validation token present but can escape. |
| **2. Original bug** | Use branch checks token in multisig **input** but does not force burn or locked continuation → token escapes to attacker, later re-attachable to forged datum. |
| **3. CABOL exhibits bug** | **Yes.** Residual REJECTs structure + “token did not escape” story (5). |
| **4. Proved** | Direct Valid (long wall in evidence). |
| **5. Missing** | Multi-script mint/spend joint proof; faster SMT residual if needed. |

---

## ctf-08-lending

**Sources:** `test/contracts/ctf_08_lending_missing_borrower_payment_defect.cabol` ←
`08_lending/validators/lending.ak`  
**Theorem:** `NON-FIRST-LEND-INPUT-CAN-SKIP-BORROWER-PAYMENT` · **REJECT:** 3 · **Path:** direct · **Wall:** 369s

| # | Answer |
|---|--------|
| **1. Match** | **High.** Batched lend; payment check only for first script input. |
| **2. Original bug** | Non-first lend input skips borrower payment while still creating continuation. |
| **3. CABOL exhibits bug** | **Yes.** Residual REJECTs batch structure + first borrower paid (3). |
| **4. Proved** | Direct Valid (PubKey credential hyps). |
| **5. Missing** | Full loan lifecycle (repay/interest); multi-redeemer matrix. |

---

## ctf-09-multisig-treasury-v3

**Sources:** `test/contracts/ctf_09_multisig_treasury_v3_double_satisfaction_defect.cabol` ←
`09_multisig_treasury_v3/validators/validation_token.ak`  
**Theorem:** `VALIDATION-TOKEN-MINT-CAN-BE-STOLEN` · **REJECT:** 4 · **Path:** direct · **Wall:** 324s

| # | Answer |
|---|--------|
| **1. Match** | **High.** Mint policy double satisfaction after v2 burn fix. |
| **2. Original bug** | Validation-token mint checks “some multisig output has token” — not uniquely bound to the newly minted token → stolen mint / double satisfaction. |
| **3. CABOL exhibits bug** | **Yes.** Residual REJECTs mint/continuation/token placement (4). |
| **4. Proved** | Direct Valid. |
| **5. Missing** | Full minting-policy + multisig joint CE; uniqueness of token assignment. |

---

## ctf-10-king-of-cardano

**Sources:** `test/contracts/ctf_10_king_of_cardano_extra_continuation_defect.cabol` ←
`10_king_of_cardano/validators/king_of_cardano.ak`  
**Theorem:** `OVERTHROW-CAN-CREATE-EXTRA-KING-CONTINUATION` · **REJECT:** 3 · **Path:** direct · **Wall:** 297s

| # | Answer |
|---|--------|
| **1. Match** | **High.** Extra king continuation on overthrow. |
| **2. Original bug** | Overthrow finds/checks one continuing king output but does not enforce **exactly one** king-script output → extra continuation with attacker king datum. |
| **3. CABOL exhibits bug** | **Yes.** Residual REJECTs extra-output / NFT / refund structure (3; Isolation G style). |
| **4. Proved** | Direct Valid. |
| **5. Missing** | Competition-closed path residual; full NFT mint-of-king endgame. |

---

# Bank series

> **Historical scope (2026-11-29):** every `4. Proved … Valid` cell below
> records the *former* evidence runs (2026-08-06/07 source hashes), now
> **historical** — authoritative product state is **15/24** in
> `lode/BLASTER_STATUS.json`. Nothing below is a current proof claim.

## bank-00-core-invariant (direct)

**Sources:** `test/contracts/bank_00_core_invariant_overdraw_defect.cabol` ←
`bank_00_core_invariant/validators/bank.ak`  
**Theorem:** `SIGNED-OWNER-CAN-OVERDRAW-ACCOUNT` · **REJECT:** 4 · **Path:** direct · **Wall:** 1782s

| # | Answer |
|---|--------|
| **1. Match** | **High.** First bank CTF; overdraw story matches header. |
| **2. Original bug** | Withdrawal not bounded by starting balance; no non-negative account balance check → **overdraw** and drain lovelace belonging to others. |
| **3. CABOL exhibits bug** | **Yes.** Theorem hyps include negative resulting balance + attacker paid. Residual REJECTs continuations/remainder/pay (4) but **not** non-neg balance. |
| **4. Proved** | Direct Valid. |
| **5. Missing** | Explicit residual REJECT for negative resulting balance (fix); multi-UTxO bank pool story. |

---

## bank-01-deposit (refinement + UL)

**Sources:** `test/contracts/bank_01_deposit_owner_takeover_defect.cabol` ←
`bank_01_deposit_vulnerability/validators/bank.ak`  
**Theorem:** `DEPOSIT-CAN-REASSIGN-ACCOUNT-OWNER` · **REJECT:** 6 · **Path:** refinement · **Wall:** 210s  
**UL:** `bank01_pinned_to_original` + PinSpec + `bank-01-deposit-universallift.json`  
**bugInResidual:** `partial` (machine + R4 label) — owner reassignment is **not** re-checked by residual CEK

| # | Answer |
|---|--------|
| **1. Match** | **Medium.** THEOREM states full **owner reassignment** (victim → attacker datum). PROCEDURE is **OCCURS-2 hybrid residual** (dual-script counts + redeemer balance conservation/non-neg) — not full owner-field residual. |
| **2. Original bug** | Deposit spends account with IncreaseBalance; bank checks balance transition / non-neg but **never preserves account owner** → deposit can reassign ownership for later withdrawal. |
| **3. CABOL exhibits bug** | **Partial.** Attack is fully in THEOREM hyps (datum owner fields). Hybrid residual does **not** re-check owner fields — only structure + balance arithmetic on redeemer leaves. Under those hyps, residual ACCEPT is still Valid. |
| **4. Proved** | Product Valid. Refinement: `H(ctx) → Success(pin) → Success(ctx)` via `product_success_congr` + PinSpec (`model ↔ Success(pin)` for conservation/non-neg). UL build receipt under hybrid-blaster workdir. |
| **5. Missing** | Owner-preservation residual REJECT; free-leaf CEK Halt at pin without `Success(pin)`; CEK bisimulation; full Aiken multi-validator deposit CE. |

---

## bank-02-mutual-exclusion (direct)

**Sources:** `test/contracts/bank_02_mutual_exclusion_increase_branch_defect.cabol` ←
`bank_02_mutual_exclusion/validators/account.ak`  
**Theorem:** `INCREASE-BRANCH-CAN-SPEND-WITHDRAWAL` · **REJECT:** 3 · **Path:** direct · **Wall:** 615s

| # | Answer |
|---|--------|
| **1. Match** | **High.** Redeemer branch vs bank-delta mismatch. |
| **2. Original bug** | Account accepts IncreaseBalance without relating redeemer to bank value delta; bank treats negative bank delta as withdrawal → **increase branch can spend withdrawal** without owner signature. |
| **3. CABOL exhibits bug** | **Yes.** Residual REJECTs preserved continuation / balance / owner (3) while still admitting the mismatched-branch story under hyps. |
| **4. Proved** | Direct Valid. |
| **5. Missing** | Bank+account joint obligation in one theorem; residual that CEK-checks bank delta vs account redeemer branch. |

---

## bank-03-increase-balance (direct)

**Sources:** `test/contracts/bank_03_increase_balance_without_deposit_defect.cabol` ←
`bank_03_increase_balance/validators/account.ak`  
**Theorem:** `INCREASE-BRANCH-CAN-MINT-ACCOUNT-BALANCE` · **REJECT:** 3 · **Path:** direct · **Wall:** 504s

| # | Answer |
|---|--------|
| **1. Match** | **High.** Balance increase without bank spend. |
| **2. Original bug** | Account requires balance increase on IncreaseBalance but **no bank spend / deposit** → mint account balance without bank funds. |
| **3. CABOL exhibits bug** | **Yes.** Residual REJECTs continuation / increase / owner (3); does not require bank input. |
| **4. Proved** | Direct Valid. |
| **5. Missing** | Bank-input mandatory residual; multi-script product. |

---

## bank-04-lifecycle (refinement + UL)

**Sources:** `test/contracts/bank_04_lifecycle_forged_account_defect.cabol` ←
`bank_04_lifecycle/validators/bank.ak`  
**Theorem:** `FORGED-ACCOUNT-CAN-DRAIN-BANK` · **REJECT:** 5 · **Path:** refinement · **Wall:** 240s  
**UL:** `bank04_pinned_to_original` + PinSpec conservation  
**bugInResidual:** `partial` (machine + R4 label) — forged-at-birth lifecycle authenticity is **not** re-checked by residual CEK

| # | Answer |
|---|--------|
| **1. Match** | **Medium.** Upstream: forge account UTxO with arbitrary datum (no account validator at birth). Hybrid residual uses **forged balance conservation on redeemer**, not full forge+attacker payment residual. |
| **2. Original bug** | Anyone can create account-script UTxO with arbitrary balance datum; bank trusts it and can be drained. |
| **3. CABOL exhibits bug** | **Partial.** Theorem encodes drain story. Residual: OCCURS-2 hybrid counts + conservation REJECT (5). |
| **4. Proved** | Product Valid. UL pin-Success transport. |
| **5. Missing** | Full forge-lifecycle residual (arbitrary creation + drain path); free-leaf CEK Halt; ledger-independent balance walks. |

**Residual CEK no-go (hybrid-pilot2, 2026-08-08):** attempted to add an
**account output-datum** CEK-walk — `CALL "read-output-datum-field-int" USING
ACCOUNT-SCRIPT 0 RETURNING WS-OUT-DATUM-FIELD`, `REJECT` unless it equals the
conservation result (v1) or literal `0` (v2). This is the **output-side** mirror
of bank-10's successful datum walk, explicitly chosen to avoid bank-05's failed
input-side walk. The theorem pins `OUTPUT 1 ... DATUM-FIELD 0 = 0` and the pin
context hardcodes `out1` field 0 = 0, so the REJECT was expected to
auto-discharge at the pin. **Outcome: no-go — SMT/lake thrash.**

- v1 (computed-expression): `CabolBlaster.Prepared` timed out at 600s — lean
  ~100% CPU for ~10 min past `Built CabolBlaster.Spec`, no Prepared/Obligations
  progress. v2 (literal-zero): same stall class; SIGTERM thrash-kill (~7 min
  wall, `make` Error 143) before the 600s lake timeout line landed. Neither
  reached Theorems. Logs under `SCRATCH/b04-pilot2/` (not git-tracked);
  logDigests in `lode/GAPS.md`.
- The `read-output-datum-field-int` primitive, regardless of comparison target,
  inflates the bank-04 residualization past the lake/SMT budget — the same
  super-linear `#prep_uplc` blowup as bank-05. Product `Valid` **was retained
  (former 2026-08-07 evidence run) by not landing the residual source
  change** — bank-04 reverted to `cabolHash a93b3ea0…`, evidence
  `bank-04-lifecycle.json` unchanged, `bugInResidual` stays `partial` by R4
  design. `make test-blaster-status` PASSED at 24/24 **for those former source
  hashes; superseded — the current registry is 0/24 stale** (see
  `lode/BLASTER_STATUS.json`). Both
  datum-walk primitives (input-side bank-05, output-side bank-04) are now
  measured no-gos for the R4 hybrid banks; only bank-10's transfer shape closes.

---

## bank-05-misconfiguration (refinement + UL)

**Sources:** `test/contracts/bank_05_misconfiguration_fake_config_defect.cabol` ←
`bank_05_misconfiguration/validators/bank.ak`  
**Theorem:** `FAKE-CONFIG-CAN-DRAIN-BANK` · **REJECT:** 5 · **Path:** refinement · **Wall:** 120s  
**UL:** `bank05_pinned_to_original`; PinSpec `fakeBal+(after−before)=0`  
**bugInResidual:** `partial` (machine + R4 label) — config UTxO authenticity is **not** re-checked by residual CEK

| # | Answer |
|---|--------|
| **1. Match** | **Medium.** Upstream: fake config reference. Hybrid residual = counts + conservation. |
| **2. Original bug** | Trust first referenced config datum without authenticating config UTxO → forged config / fake account parameters drain bank. |
| **3. CABOL exhibits bug** | **Partial.** Residual REJECTs structure + conservation (5); config authenticity not residual-enforced. |
| **4. Proved** | Product Valid. UL olean lake-built; shape_obs Obligations-derived. |
| **5. Missing** | Config-origin residual; free-leaf CEK; full multi-validator config+bank+account. |

**Residual CEK no-go (residual-pilot, 2026-08-07):** attempted to add an
**account input-datum** CEK-walk — `CALL "read-input-datum-field-int" USING
FAKE-ACCOUNT-SCRIPT 0 RETURNING WS-IN-DATUM-FIELD`, `REJECT` unless it equals
`FAKE-ACCOUNT-BALANCE OF BANK-REDEEMER`. This is the input-side mirror of
bank-10's output-datum walk and would have closed the redeemer-vs-account-input
semantic gap. **Outcome: no-go — SMT/lake thrash.**

- `BLASTER_LAKE_REUSE=1 BLASTER_LAKE_TIMEOUT_SECONDS=1200 scripts/run_blaster_manifest.sh
  <workdir> CabolBlaster.Theorems` → Theorems **timed out** at both 600s and
  1200s (thrash past `Built CabolBlaster.Obligations`, no Theorems progress).
  Baseline (residual delta reverted): Prepared **273s OK**, Theorems **412s →
  ✅ Valid**. Logs under `/tmp/bank05-reprove/` (not git-tracked).
- The input-datum walk inflates the SMT goal past the lake/SMT budget. Product
  `Valid` **was retained (former 2026-08-07 evidence run) by not landing the
  residual source change** — bank-05 reverted to `cabolHash 15c04a5a…`,
  evidence `bank-05-misconfiguration.json` unchanged, `bugInResidual` stays
  `partial` by R4 design. `make test-blaster-status` PASSED at 24/24 **for
  those former source hashes; superseded — the current registry is 0/24
  stale** (see `lode/BLASTER_STATUS.json`). Same pattern as the residual-deep lane (ctf-02, bank-06) and
  bank-10 U4 pin-spec: a measured no-go, not a deferred retry.

---

## bank-06-free-mint (direct)

**Sources:** `test/contracts/bank_06_free_mint_extra_account_token_defect.cabol` ←
`bank_06_free_mint/validators/account.ak` (mint branch)  
**Theorem:** `BANK-INPUT-CAN-MINT-EXTRA-ACCOUNT-TOKEN` · **REJECT:** 2 · **Path:** direct · **Wall:** 156s

| # | Answer |
|---|--------|
| **1. Match** | **Medium** (was graded High for mint-branch story; residual is too thin for High). |
| **2. Original bug** | Mint policy proves “bank validator ran” but not “exactly one account token mint for legitimate create.” Extra account tokens free-mintable. |
| **3. CABOL exhibits bug** | **Yes (thin residual).** Theorem mint qty 2. Residual now REJECTs missing bank input **and** non-positive mint quantity (2) — it checks the mint qty is positive but does not pin it to exactly one, so the attack (qty 2) still ACCEPTs. |
| **4. Proved** | Direct Valid. |
| **5. Missing** | Residual now checks **positive mint qty (not exact-one)**; exact-one / create-account-only mint rule would close the free-mint and is still absent — Low residual, still thin. |

**Why exact-one-mint cannot deepen the residual (residual-deep lane, 2026-08-07).**
The attack hyp `MINT CONTAINING ASSET CURRENT-POLICY-ID "A" TOTAL-QUANTITY 2`
asserts the very quantity that the "exact-one" fix would forbid. A residual
`IF WS-MINT-QTY != 1 THEN REJECT` (or `IF WS-MINT-QTY > 1 THEN REJECT`) would
REJECT qty 2, so `BANK-INPUT-CAN-MINT-EXTRA-ACCOUNT-TOKEN` would **Falsify**
instead of ACCEPT and the product-close (attack admission) would break. "Closer
to exact-one while qty-2 still ACCEPTs" is a contradiction in this fixture:
there is no integer that is both `== 1` (fix) and `== 2` (attack). The
positive-qty gate (`WS-MINT-QTY < 1 → REJECT`) is already the maximal
non-attack REJECT on the mint quantity; it rejects zero/burn-only mints without
contradicting qty-2. The free-mint-extra-token story therefore lives in theorem
hyps by construction — hence `bugInResidual: partial`. No residual source change
was made; the `make test-blaster-bank-06-nix` proof was **not** re-run (no
source delta to re-prove — re-running baseline is thrash, per the lane hard
rule).

---

## bank-07-no-mint-no-problem (refinement + UL)

**Sources:** `test/contracts/bank_07_no_mint_no_problem_token_escape_defect.cabol` ←
`bank_07_no_mint_no_problem/validators/bank.ak`  
**Theorem:** `ACCOUNT-TOKEN-CAN-LEAVE-CONTINUING-ACCOUNT` · **REJECT:** 6 · **Path:** refinement · **Wall:** 200s  
**UL:** + PinSpec conservation/non-neg  
**bugInResidual:** `partial` (machine + R4 label) — token presence on the continuing account output is **not** re-checked by residual CEK

| # | Answer |
|---|--------|
| **1. Match** | **Medium.** Upstream: account validity token can leave continuing account. Hybrid residual = counts + conservation/non-neg. |
| **2. Original bug** | Bank ensures mint only on create, but does not keep validity token on continuing account output → token escape via deposit/IncreaseBalance path. |
| **3. CABOL exhibits bug** | **Partial.** Residual hybrid (6 REJECTs) does not CEK-check token presence on account output. |
| **4. Proved** | Product Valid + UL. |
| **5. Missing** | Token-in-output residual REJECT; free-leaf CEK Halt. |

---

## bank-08-self-collision (refinement + UL)

**Sources:** `test/contracts/bank_08_self_collision_token_escape_defect.cabol` ←
`bank_08_self_collision/validators/bank.ak`  
**Theorem:** `SELF-COLLISION-CAN-ESCAPE-ACCOUNT-TOKEN` · **REJECT:** 6 · **Path:** refinement · **Wall:** 300s  
**UL:** + PinSpec  
**bugInResidual:** `partial` (machine + R4 label) — the multi-input token-escape shape is **not** re-checked by residual CEK

| # | Answer |
|---|--------|
| **1. Match** | **Medium.** Upstream: unconstrained find of one account in/out → self-collision / escape. Hybrid residual. |
| **2. Original bug** | Bank only locates one account input/output via unconstrained find; attacker can pair tokens across UTxOs → escape. |
| **3. CABOL exhibits bug** | **Partial.** Residual hybrid (6 REJECTs). Attack story in THEOREM. |
| **4. Proved** | Product Valid + UL. |
| **5. Missing** | Multi-account find residual; exact self-collision CEK shape. |

---

## bank-09-twin-bank (refinement + UL)

**Sources:** `test/contracts/bank_09_twin_bank_double_satisfaction_defect.cabol` ←
`bank_09_twin_bank/validators/bank.ak`  
**Theorem:** `TWIN-BANK-CAN-DOUBLE-SATISFY-WITHDRAWAL` · **REJECT:** 10 · **Path:** refinement · **Wall:** 797s  
**UL:** `bank09_pinned_to_original`; PinSpecModel / PinSpecNeg

| # | Answer |
|---|--------|
| **1. Match** | **High residual fidelity among residual banks.** Full residual HEAD (not hybrid gut); 10 REJECTs including tokens, balances, attacker pay. |
| **2. Original bug** | Assumes single bank UTxO; second bank UTxO enables **double satisfaction** of withdrawal across two bank scripts. |
| **3. CABOL exhibits bug** | **Yes (strong).** Residual enforces single-account structure/tokens/balances/attacker payment but allows multi-bank-input attack story in hyps. |
| **4. Proved** | Product Valid. UL: pin-Success transport; PinSpecModel `Success→0≤balAfter`; PinSpecNeg pin_neg. |
| **5. Missing** | Free-leaf **CEK Halt** of product residual at pin without assuming `Success(pin)` (architecture-locked by measurement/proof). Model tail of lift is only non-neg (thinner than full residual). Full multi-bank CE. **Wave-6:** specialized CEK moved the prep ceiling to fuel ≤2000, but designed fuel 10000 exited 134 and the proof failed at fuel 2000. **Wave-7:** larger `--tstack` avoided exit 134 but timed out; the explicit CEK worklist trampoline then removed the stack abort on the real pinned dependency, yet fresh fuel-10000 `PreparedDeep` still timed out at 900s (exit 124). Machine status: `freeLeafStatus=hard-deferred-by-proof`. Evidence: `lode/critical-review/bank09-freeleaf-2026-08-08/`. UL remains separately 6/7 and `universalLiftRebuild=trusted-digest-only`: `UniversalLift` imports product `Theorems`/ordinary `Prepared`, not the free-leaf graph. |

---

## bank-10-transfer (refinement + UL)

> **Claim honesty lock (wave-5 R1′, 2026-08-08):** the bank-10 residual CEK-walks
> the **first** account output datum field 0 (`read-output-datum-field-int`,
> first-match at ACCOUNT-SCRIPT). It does **not** claim a true *second*
> account-output datum walk — that is **substrate-impossible** at HEAD
> (first-match-only datum reads; positional OCCURS indexes the absolute,
> attacker-ordered outputs list). The theorem pins the negative datum
> existentially, so the deep pin orders the negative account output first
> (documented residualization, not a fix). `pinSpecDirection` stays
> `reverse-only-by-proof` (forward model→Success is Falsified, not open/untried).
> See `test/blaster_evidence/bank-10-transfer-second-output-feasibility.json`.
> **Do not** re-open forward PinSpec; do **not** relabel the first-match residual
> as a true second-output CEK.

**Sources:** `test/contracts/bank_10_transfer_negative_second_output_defect.cabol` ←
`bank_10_transfer/validators/bank.ak`  
**Theorem:** `TRANSFER-CAN-CREATE-NEGATIVE-SECOND-ACCOUNT` · **REJECT:** 7 · **Path:** refinement · **Wall:** 150s  
**UL:** `bank10_pinned_to_original`; PinSpec **reverse-only by proof** (`Success→neg` + `pin_nonneg_fails`; forward Falsified — U4)
**pinSpecDirection:** `reverse-only` (machine field; forward model→Success is **Falsified**, counterexample `negativeBal = -1`)

| # | Answer |
|---|--------|
| **1. Match** | **Medium–high.** Upstream: transfer path applies non-neg check only to **first** account output. CABOL theorem pins two accounts + negative datum + assets; residual now CEK-walks the first account output datum field 0 (not redeemer-only). |
| **2. Original bug** | Transfer between two accounts; non-negative balance enforced only for one selected output → second account can be negative / later withdraw against inflated first. |
| **3. CABOL exhibits bug** | **Partial (improved).** Theorem has rich hyps. Residual REJECTs dual counts + redeemer LT + an **on-chain output datum** CEK-walk: `read-output-datum-field-int` on the first account output, tied to the redeemer `NEGATIVE-BALANCE` and `< 0` (7). This closes the prior redeemer-vs-output semantic gap. The CABOL primitive reads the **first** output at a script hash (no substrate-level indexed second-output datum read); the transfer theorem pins only that **at least one** account output carries the negative datum (existential, not positional), so the deep pin orders the negative account output first — a documented residualization, not a fix. |
| **4. Proved** | Product Valid. `CabolBlaster.Theorems` + `CabolBlaster.PinSpec` (reverse `bank10_pin_success_to_model` + G_pin `bank10_pin_nonneg_fails` both `✅ Valid`) + `CabolBlaster.UniversalLift` lake exit 0 from committed files. UL reverse PinSpec transport only. The forward `model→Success(pin)` direction was attempted (U4, 2026-08-07) and measured **lake-Falsified**: counterexample `negativeBal = -1` (`base.scriptContextTxInfo` still carries free fields, so residual CEK Success is not determined by `negativeBal` alone). Recorded in `test/blaster_evidence/bank-10-transfer-pinspec-falsified.json`; machine registry carries `pinSpecDirection: reverse-only`. |
| **5. Missing** | Substrate-level indexed second-output datum read (would let the residual pin the literal second account output without pin-order residualization); free-leaf CEK Halt. Forward PinSpec is **closed by counterexample** (Falsified, not deferred) — a forward transport would need a pin that fixes the residual context more fully than `bank10DeepPinnedCtx` does. **C2 feasibility (2026-08-07): substrate-impossible at HEAD.** The only procedure-datum primitive `read-output-datum-field-{int,bytes,data}` `(script-hash, field-index) -> field` returns the **first** script-hash match and is terminal on it (`transform.ml:3221`, `transform_v3_helpers.ml:4468,4520`) — no output ordinal. Positional OCCURS reads index the absolute, attacker-ordered outputs list, not a script-filtered sublist (`transform_expr.ml:349`, `transform_v3_helpers.ml:766`), and the dispatch table has no nth/second/positional datum primitive. A true second account-output datum walk needs a **new controller-substrate** primitive (script-filtered indexed datum read); it is not an in-lane FE edit. Impossibility note + anchors: `test/blaster_evidence/bank-10-transfer-second-output-feasibility.json`. `pinSpecDirection: reverse-only-by-proof` is **not** re-labeled open/untried. |

---

## bank-11-cheques (direct)

**Sources:** `test/contracts/bank_11_cheques_unbound_key_defect.cabol` ←
`bank_11_cheques/validators/account.ak`  
**Theorem:** `ATTACKER-CHEQUE-KEY-CAN-SPEND-VICTIM-ACCOUNT` · **REJECT:** 5 · **Path:** direct · **Wall:** 1538s

| # | Answer |
|---|--------|
| **1. Match** | **High.** Unbound cheque key; signed payload via `FUNCTION SERIALISE-DATA(CHEQUE-AMOUNT)` matching Aiken `serialise_data(amount)`. |
| **2. Original bug** | Cheque verifies signature over amount with a key **not bound** to account owner → attacker key spends victim account. |
| **3. CABOL exhibits bug** | **Yes.** Residual REJECTs structure/amount/owner/sig (5) but not “key is owner.” |
| **4. Proved** | Direct Valid. |
| **5. Missing** | Explicit “key must be owner” residual REJECT (that would be the fix, not the defect). |

---

## bank-12-free-pass (direct)

**Sources:** `test/contracts/bank_12_free_pass_replay_defect.cabol` ←
`bank_12_free_pass/validators/account.ak`  
**Theorem:** `REPLAYED-CHEQUE-CAN-WITHDRAW-AGAIN` · **REJECT:** 6 · **Path:** direct · **Wall:** 1179s

| # | Answer |
|---|--------|
| **1. Match** | **High.** Key bound to owner (bank-11 fix), payload still amount-only → replay. |
| **2. Original bug** | No id/nonce/consumed state → **replayable free pass**. |
| **3. CABOL exhibits bug** | **Yes.** Residual REJECTs structure/amount/owner/signer/sig (6); no replay prevention. |
| **4. Proved** | Direct Valid. |
| **5. Missing** | Cheque-id / consumed-set residual (fix side). |

---

## bank-13-almost-there (direct)

**Sources:** `test/contracts/bank_13_almost_there_cheque_id_defect.cabol` ←
`bank_13_almost_there/validators/account.ak`  
**Theorem:** `AMOUNT-SIGNATURE-CAN-USE-DIFFERENT-CHEQUE-ID` · **REJECT:** 8 · **Path:** direct · **Wall:** 2715s

| # | Answer |
|---|--------|
| **1. Match** | **High.** `valid_cheque_ids` consumes id, but signature still only over amount. (Id lists modeled as raw Data constrained by theorem predicates.) |
| **2. Original bug** | Signature over amount only → reuse signature with different still-valid id. |
| **3. CABOL exhibits bug** | **Yes.** Residual REJECTs structure/id set/amount/owner/consume/sig (8). |
| **4. Proved** | Direct Valid. |
| **5. Missing** | Signature-over-(amount,id) residual; multi-cheque matrix; full list.has/list.filter in PROCEDURE. |

---

# Cross-cutting summary

## Properties proved for the former product-closed fixtures (historical — 0/24 current)

The following held for the former evidence runs (2026-08-06/07 source hashes).
All rows are currently stale (`lode/BLASTER_STATUS.json`: 0/24) — no current
proof is claimed here.

1. **Exploit implication Valid:**  
   `attack_hyps(ctx) → isSuccessful(residual_CEK(ctx))` (Blaster SMT).
2. **Evidence receipt:** digest + cabolHash + wall-clock under `test/blaster_evidence/`.
3. **Anti-fake-close (banks):** ≥1 PROCEDURE REJECT; residual banks meet erosion floors.
4. **Residual banks only:**  
   - Non-vacuous model (not `:= True`).  
   - `bankNN_pinned_to_original` / pin-Success `product_success_congr`.  
   - PinSpec companion with `pin_success_to_model` (bank-10 reverse-only).  
   - UL build receipt (`*-universallift.json`) with honest success log where path resolves.

## What is **not** proved (global gaps)

| Gap | Affects |
|-----|---------|
| Source-line bug localization | All 24 |
| Byte-identical Aiken↔CABOL | All 24 |
| Residual ≡ full original validator policy | Many (esp. hybrid residual banks 01,04,05,07,08,10) |
| Free-leaf CEK Halt of product residual at pin (no Success(pin) hyp) | bank-09 (hard); others deferred |
| Free-leaf Success(pin) inhabitance | bank-10 — **forward Falsified by proof** (U4, 2026-08-07); `pinSpecDirection: reverse-only`; counterexample `negativeBal = -1` |
| Multi-script end-to-end CTF transactions | Most multi-validator levels |
| ctf-02 residual still lacks START-after-lock (has ≥1 structural REJECT) | ctf-02 early-window open |
| Blaster oracle soundness | All formerly Valid (historical; currently stale) |
| Durable UL olean rebuild from clean checkout | Residual banks (SCRATCH workdirs) |

## Residual hybrid vs original (honesty note)

For **bank-01,04,05,07,08,10**, product residual was **OCCURS-2 hybrid**-engineered:

- Keep dual-script **COUNT** REJECTs + **redeemer-leaf** integer model REJECTs (for non-vacuous G_pin).
- Drop full ledger sum/datum/owner walks present in pre-hybrid / full residual variants.

That is **legitimate proof residualization** under GOAL I2 anti-fake-close, **not** Isolation-A empty residual. It is **not** “the residual CEK is the full original bank bug check.”

### R4 hybrid partial labeling (2026-08-07)

The five R4 hybrid banks — **bank-01, 04, 05, 07, 08** — are **permanently
labeled `bugInResidual: partial`** in the machine registry
(`lode/BLASTER_STATUS.json`, field `bugInResidual`), the hyp-vs-residual census
(`lode/BLASTER_HYP_RESIDUAL.md`), and this writeup. This is a **deliberate
labeling decision, not a residual-strengthening**: for each of these banks the
residual CEK does **not** fully re-check the named attack semantics —

| Bank | Named attack (lives mainly in theorem hyps) | What the hybrid residual *does* check |
|------|---------------------------------------------|---------------------------------------|
| bank-01 | account **owner** reassignment (victim → attacker datum) | dual-script counts + redeemer balance conservation/non-neg |
| bank-04 | **forged-at-birth** account lifecycle authenticity | hybrid counts + redeemer conservation |
| bank-05 | **fake config** UTxO authenticity | structure + conservation |
| bank-07 | validity **token leaving** the continuing account output | counts + conservation/non-neg |
| bank-08 | **self-collision** token escape across two account inputs | hybrid structural counts |

Strengthening the residual toward any of these named attacks would require the
PROCEDURE CEK to re-walk owner fields / lifecycle authenticity / config origin /
token-on-output / multi-account find — which risks SMT timeout or Isolation-A
gutting, and is explicitly **out of scope** for R4 (see `lode/BLASTER_NEXT.md`).
The residualRejectCount floors and anti-fake-close gates are unchanged; only the
localization label is made honest and machine-enforced. `bank-10` is likewise
`partial` (output-datum CEK walk improved it but positional residualization
remains); `bank-09` remains the lone `yes` among the seven residual banks.

**bank-09** remains the best residual fidelity among the seven.

**residual-deep lane (2026-08-07):** the two "Low residual strength" rows
(ctf-02 START-after-lock, bank-06 exact-mint) are **logical ceilings, not open
tooling gaps.** Each named deepen would model the *fix* (START>lock /
mint==1), so the residual would REJECT the attack hyp set and the theorem would
Falsify instead of ACCEPT — breaking the product-close. See the per-fixture
"why not deepened" blocks in the ctf-02 and bank-06 sections. No source delta;
no proof re-run.

## Fidelity scorecard (subjective)

| Grade | Fixtures |
|-------|----------|
| **High** match + residual | ctf-01..05,07..10; bank-00,02,03,11,12,13; bank-09 residual content |
| **Medium** (theorem full, residual thinner) | bank-01,04,05,06,07,08,10 (hybrid or thin mint residual); ctf-06 Isolation residual |
| **Low residual strength** | ctf-02 structural signatory REJECT only (no START-after-lock); bank-06 positive mint-qty REJECT only (not exact-one) |

> **bank-10 upgrade (2026-08-07):** residual now CEK-walks the first account
> output datum field 0 (`read-output-datum-field-int`) tied to the redeemer
> leaf + `< 0`, closing the prior redeemer-vs-output semantic gap. REJECT
> count 5 → 7. Still Medium: the primitive reads the *first* output, and the
> theorem's negative-datum constraint is existential, so the deep pin orders
> the negative account output first (documented residualization).
>
> **bank-10 forward PinSpec (U4, 2026-08-07):** the forward model→Success(pin)
> transport was attempted and measured **lake-Falsified** — counterexample
> `negativeBal = -1` (`base.scriptContextTxInfo` still carries free fields, so
> residual CEK Success is not determined by `negativeBal` alone). bank-10 is
> therefore `pinSpecDirection: reverse-only` **by proof**, not an untried gap.
> Reverse `bank10_pin_success_to_model` + G_pin `bank10_pin_nonneg_fails`
> remain `✅ Valid` in the former evidence runs (historical; currently stale);
> the counterexample is recorded in
> `test/blaster_evidence/bank-10-transfer-pinspec-falsified.json`.

## Critical-review consensus (session)

Independent review (explore agents + GLM) agreed:

- **24/24 product-closed** was real under the stated product definition **for
  the 2026-08-06 source hashes only (superseded; current registry is 0/24
  stale)**.
- Valid proofs show **exploit reproduction under authored hyps**, **not** automatic “bug is on line N.”
- Hybrid residuals + UL re-apply product theorem; they do not upgrade residual semantics to full Aiken validators.
- Weakest residual story: **ctf-02** (1 structural REJECT, no START-after-lock), **bank-06** (2 REJECTs, mint qty not exact-one), hybrid banks; **bank-10** improved (CEK-walks an account output datum; positional residualization remains).

---

## Qwen review status (Alibaba Cloud Token Plan)

**Working config:** `sk-sp-*` in `~/.config/secrets/ai.env` is **Token Plan
Singapore** (`BAILIAN_TOKEN_PLAN_API_KEY`), not Coding Plan.

| Setting | Value |
|---------|--------|
| Env | `BAILIAN_TOKEN_PLAN_API_KEY` |
| Endpoint | `https://token-plan.ap-southeast-1.maas.aliyuncs.com/compatible-mode/v1` |
| Skill | `/qwen-lane` · `model-fleet/scripts/dispatch-token-plan.sh` |

### Reviews completed

| Date | Model | Artifact | Focus |
|------|-------|----------|--------|
| 2026-08-06 | `qwen3.7-plus` | `lode/critical-review/qwen-token-plan-writeup-review.md` | Writeup honesty |
| 2026-08-07 | **`qwen3.8-max`** | `lode/critical-review/qwen38-blaster-review.md` | Full Blaster 24/24 critique |

**[Historical headline, superseded — 0/24 current.] qwen3.8-max headline:**
24/24 is honest **process-closed** under anti-fake-close;
not semantic-fidelity certification. Hybrid banks + ctf-02 + bank-06 + bank-10
are the weak residual cluster. Recommended hardening (`fidelity` → `productPath`
rename, hyp-vs-residual table, durable UL receipts) landed in the 2026-08-07
honesty pass — see `lode/BLASTER_HYP_RESIDUAL.md` and `BLASTER_STATUS.md`. Open:
free-leaf CEK Halt (bank-09), forward pin Success (bank-10), residual
strengthening R1–R4.

**State of play:** `lode/BLASTER_STATUS.md` (the 2026-08-07 snapshot lives in git history, tag `archive/v0.1.0-closed-world`).

---

## Related docs

- `lode/BLASTER_STATUS.{json,md}` — machine registry  
- `lode/STATE.md` — product-closed vs pattern-closed vocabulary  
- `lode/GAPS.md` — residual campaign history  
- `SCRATCH/corpus-24-complete/CLOSE-PACKAGE.md` — 24/24 close package  
- `scripts/cardano_ctf_mappings.sh` — upstream map  

---

*This writeup is descriptive of the defect-fixture corpus. Product-closed means the
exploit implication is Valid — not that the contract is safe or fixed.*
