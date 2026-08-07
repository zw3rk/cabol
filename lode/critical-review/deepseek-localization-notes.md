# DeepSeek localization drafts (L1)

**Model:** deepseek-chat (flash) via `dispatch-deepseek.sh` + `DEEPSEEK_API_KEY`
**Date:** 2026-08-07
**Base tip:** `eb0325b2`
**Upstream:** `SCRATCH/cardano-ctf-upstream` @ `43de1e4`
**Prompts:** `.glm-wo/l1-batches/batch{1..4}-prompt.md`
**Raw outs:** `.glm-wo/l1-out/batch{1..4}-out.md`

MM assembled final table in `lode/BLASTER_LOCALIZATION.md` after reviewing
these drafts against CABOL headers and `BLASTER_CORPUS_WRITEUP.md`.
Residual yes/partial for hybrid banks and ctf-03 were aligned with corpus
authority (not always identical to draft labels).

---

## Batch 1 — CTF 01–06

### ctf-01-sell-nft
- **upstream:** `01_sell_nft/validators/nft_sell.ak`
- **bug:** The validator only checks that some output pays the seller at least the datum price, allowing a single seller payment output to satisfy multiple sale validators in the same transaction.
- **missing_check:** No check that each sale UTxO has a unique/separate seller payment output (e.g., counting outputs, requiring one-to-one correspondence between sales and payments).
- **theorem:** `ONE-PAYMENT-CAN-WITNESS-SALE`
- **residual:** yes — Procedure residual re-encodes the identical missing check as an attack scenario with two sale UTxOs sharing one payment output.
- **confidence:** high
- **aiken_anchor:** Lines 15-32 (the `list.find` for seller output; no uniqueness constraint)
- **companions:** none

### ctf-02-vesting
- **upstream:** `02_vesting/validators/vesting.ak`
- **bug:** The validator checks only validity range END (upper bound) against lock time, not START (lower bound), allowing immediate unlock with far-future validity range.
- **missing_check:** Missing `lower_bound` check; only `Finite(current_time)` for upper bound is tested against `lock_until`.
- **theorem:** `EARLY-WINDOW-CAN-UNLOCK`
- **residual:** yes — Procedure reconstructs attack using validity range with early START and late END.
- **confidence:** high
- **aiken_anchor:** Lines 40-45 (`time_elapsed` function; only checks `range.upper_bound.bound_type`)
- **companions:** none

### ctf-03-multisig-treasury
- **upstream:** `03_multisig_treasury/validators/treasury.ak`
- **bug:** Treasury trusts multisig input's datum claiming all owners signed, but companion multisig validator only requires any listed user to sign, enabling forged multisig spends.
- **missing_check:** Treasury does not independently verify owner signatures or validate multisig's signature requirements; it trusts multisig datum unconditionally.
- **theorem:** `FORGED-MULTISIG-INPUT-CAN-UNLOCK-TREASURY`
- **residual:** partial — Procedure attack relies on companion multisig validator's weak check; residual captures attack but theorem hypotheses carry the cross-validator trust assumption.
- **confidence:** high
- **aiken_anchor:** Lines 51-54 (`contains_all_required_signatures` trusts `multisig_datum.signed_users`)
- **companions:** `validators/multisig.ak` (companion validator with weak Use branch)

### ctf-04-tipjar
- **upstream:** `04_tipjar/validators/tipjar.ak`
- **bug:** AddTip path lacks bound on new message length or resulting datum size, allowing uncontrolled datum bloat.
- **missing_check:** No check on size/length of added `messages[0]` or total datum serialized size.
- **theorem:** `UNBOUNDED-MESSAGE-CAN-CONTINUE-TIPJAR`
- **residual:** yes — Procedure residual directly re-encodes the missing size-bound check as an attack.
- **confidence:** high
- **aiken_anchor:** Lines 64-81 (`datum_is_correct`; pushes new message with no length check)
- **companions:** none

### ctf-05-purchase-offer
- **upstream:** `05_purchase_offer/validators/purchase_offer.ak`
- **bug:** Validator only checks existence of matching output to seller; multiple offers can share one sale output.
- **missing_check:** No uniqueness/counting constraint on NFT outputs to seller (single_script_input checks only script inputs, not output counts).
- **theorem:** `ONE-SALE-OUTPUT-CAN-WITNESS-OFFER`
- **residual:** yes — Procedure directly re-encodes shared-sale-output attack.
- **confidence:** high
- **aiken_anchor:** Lines 42-48 (`asset_really_sold` uses `list.find` for any matching output; no count check)
- **companions:** none

### ctf-06-tipjar-v2
- **upstream:** `06_tipjar_v2/validators/tipjar.ak`
- **bug:** Validator accepts arbitrary extra native tokens in the output (allows value bloat) while only requiring non-negative deltas, enabling impractical UTxO growth.
- **missing_check:** No bound on total number of distinct assets or total serialized value/token count in the output.
- **theorem:** `TOKEN-BLOAT-CAN-CONTINUE-TIPJAR`
- **residual:** partial — Message bound is abstracted as UPDATED-MESSAGES witness in theorem; residual re-encodes token-bloat attack but message-size obligation is hybrid.
- **confidence:** medium
- **aiken_anchor:** Lines 50-58 (non-negative delta check allows unlimited asset additions)
- **companions:** none

| id | upstream_folder | validator_path | intended_bug | missing_check | cabol_theorem | residual | residual_note | confidence | aiken_anchor |
|----|----------------|----------------|--------------|---------------|---------------|----------|---------------|------------|--------------|
| ctf-01-sell-nft | 01_sell_nft | validators/nft_sell.ak | Single seller payment output satisfies multiple sale validators | No uniqueness/count check on seller payment outputs | ONE-PAYMENT-CAN-WITNESS-SALE | yes | Procedure residual re-encodes identical shared-payment attack | high | lines 15-32 |
| ctf-02-vesting | 02_vesting | validators/vesting.ak | Immediate unlock via early validity range START | Missing lower-bound check on validity range | EARLY-WINDOW-CAN-UNLOCK | yes | Full reconstruction of timing attack in procedure | high | lines 40-45 |
| ctf-03-multisig-treasury | 03_multisig_treasury | validators/treasury.ak | Treasury trusts forged multisig datum signatures | No independent verification of owner signatures | FORGED-MULTISIG-INPUT-CAN-UNLOCK-TREASURY | partial | Cross-validator trust in theorem hyps; attack in procedure | high | lines 51-54 |
| ctf-04-tipjar | 04_tipjar | validators/tipjar.ak | Unbounded message/datum size bloat | No length/size bound on new messages | UNBOUNDED-MESSAGE-CAN-CONTINUE-TIPJAR | yes | Direct re-encoding of missing size-check attack | high | lines 64-81 |
| ctf-05-purchase-offer | 05_purchase_offer | validators/purchase_offer.ak | Multiple offers share one NFT sale output | No uniqueness/count check on NFT seller outputs | ONE-SALE-OUTPUT-CAN-WITNESS-OFFER | yes | Direct re-encoding of shared-output attack | high | lines 42-48 |
| ctf-06-tipjar-v2 | 06_tipjar_v2 | validators/tipjar.ak | Arbitrary native token bloat in output | No bound on total distinct assets/value size | TOKEN-BLOAT-CAN-CONTINUE-TIPJAR | partial | Token-bloat in procedure; message bound hybrid via theorem | medium | lines 50-58 |
---

## Batch 2 — CTF 07–10 + bank 00–01

### ctf-07-multisig-treasury-v2
- **upstream:** `07_multisig_treasury_v2/validators/multisig.ak`
- **bug:** The Use branch validates the multisig spending but fails to ensure the validation token is burned or locked in a validated continuation, allowing it to escape to an attacker address.
- **missing_check:** No check that the validation token is burned (token quantity in outputs == 0) or that the token remains locked in a multisig output with validated continuation.
- **theorem:** `VALIDATION-TOKEN-CAN-ESCAPE-MULTISIG`
- **residual:** partial — The procedure residual re-encodes the token-preservation hole but the attack requires token-escape reasoning across the token's entire lifecycle.
- **confidence:** high
- **aiken_anchor:** Lines 49-76, Use branch — specifically missing token burn/continuation check after line 76 (`and {` block ends with signer validation only).
- **companions:** None (single validator)

### ctf-08-lending
- **upstream:** `08_lending/validators/lending.ak`
- **bug:** The Lend branch's borrower payment check is only enforced for the first script input, allowing second+ lending inputs to skip borrower payment.
- **missing_check:** No check that borrower payment (`paid_to_address`) is enforced for all lending inputs, not just the first one.
- **theorem:** `NON-FIRST-LEND-INPUT-CAN-SKIP-BORROWER-PAYMENT`
- **residual:** partial — The residual captures the missing payment check but the attack requires batching logic analysis across multiple script inputs.
- **confidence:** high
- **aiken_anchor:** Lines 94-103, Lend branch — `expect lend_script_inputs_count == script_inputs_count` and subsequent `correct_lend_datum`/`correct_lend_datum_scripts` only check first input's payment.
- **companions:** None (single validator)

### ctf-09-multisig-treasury-v3
- **upstream:** `09_multisig_treasury_v3/validators/validation_token.ak`
- **bug:** The validation token minting policy double-satisfies: when minting a token, it checks that some script output has a token (which could be a pre-existing one), enabling stolen minted tokens.
- **missing_check:** No check that the token being counted in the script output is actually the minted token (no equality between minted token and output token).
- **theorem:** `VALIDATION-TOKEN-MINT-CAN-BE-STOLEN`
- **residual:** yes — The residual directly re-encodes the double-satisfaction hole in the minting policy.
- **confidence:** high
- **aiken_anchor:** Lines 22-36, amount == 1 branch — specifically line 36 `value.quantity_of(token_output.value, policy_id, asset_name) == 1` lacks minted-vs-existing token linkage.
- **companions:** `multisig.ak` (companion validator for multisig logic)

### ctf-10-king-of-cardano
- **upstream:** `10_king_of_cardano/validators/king_of_cardano.ak`
- **bug:** OverthrowKing branch finds only one continuing king output but doesn't enforce exactly one such output, allowing creation of extra king UTxOs with attacker-controlled datums.
- **missing_check:** No check that the number of script outputs equals 1 (only input-side count is checked at line 30).
- **theorem:** `OVERTHROW-CAN-CREATE-EXTRA-KING-CONTINUATION`
- **residual:** partial — The residual captures the extra-continuation hole but relies on off-chain selection of the extra output for full exploit.
- **confidence:** high
- **aiken_anchor:** Lines 41-45, OverthrowKing branch — `list.find(...)` finds only first script output; no count check on outputs.
- **companions:** None (single validator)

### bank-00-core-invariant
- **upstream:** `bank_00_core_invariant/validators/bank.ak`
- **bug:** Withdrawal validation doesn't bound withdrawal by starting balance, allowing negative account balances and draining other accounts' funds.
- **missing_check:** No check that `account_output_datum.balance >= 0` or that withdrawal is bounded by input balance.
- **theorem:** `SIGNED-OWNER-CAN-OVERDRAW-ACCOUNT`
- **residual:** partial — The residual re-encodes the balance-update check but misses the non-negativity bound that would prevent overdraw.
- **confidence:** high
- **aiken_anchor:** Line 57 — `account_output_datum.balance == account_input_datum.balance + fund_difference` lacks `>= 0` constraint.
- **companions:** `account.ak` (companion validator for account logic)

### bank-01-deposit
- **upstream:** `bank_01_deposit_vulnerability/validators/bank.ak`
- **bug:** Deposit branch doesn't verify that the account datum owner is preserved, allowing attacker to replace victim's account owner.
- **missing_check:** No check that `account_output_datum.owner == account_input_datum.owner` or similar owner-preservation invariant.
- **theorem:** `DEPOSIT-CAN-REASSIGN-ACCOUNT-OWNER`
- **residual:** partial — The residual re-encodes balance checks but the owner-reassignment is found through account validator's `IncreaseBalance` acceptance.
- **confidence:** medium (refined from bank-00, attack requires hybrid reasoning about deposit flow)
- **aiken_anchor:** Lines 56-60 — the `and {` block checks balance update and non-negativity but omits owner equality check.
- **companions:** `account.ak` (companion validator for account logic)

---

| id | upstream_folder | validator_path | intended_bug | missing_check | cabol_theorem | residual | residual_note | confidence | aiken_anchor |
|---|---|---|---|---|---|---|---|---|---|
| ctf-07-multisig-treasury-v2 | 07_multisig_treasury_v2 | validators/multisig.ak | Validation token can escape to attacker address | No burn or re-lock requirement for validation token | VALIDATION-TOKEN-CAN-ESCAPE-MULTISIG | partial | Token-escape reasoning requires lifecycle analysis beyond procedure residual | high | Lines 49-76, Use branch |
| ctf-08-lending | 08_lending | validators/lending.ak | Second+ lending inputs can skip borrower payment | Borrower payment enforced only for first script input | NON-FIRST-LEND-INPUT-CAN-SKIP-BORROWER-PAYMENT | partial | Missing-check is batched input logic not fully captured in procedure | high | Lines 94-103, Lend branch |
| ctf-09-multisig-treasury-v3 | 09_multisig_treasury_v3 | validators/validation_token.ak | Minted validation token can be stolen | No check that script output token is the newly minted one | VALIDATION-TOKEN-MINT-CAN-BE-STOLEN | yes | Directly re-encodes double-satisfaction hole in procedure | high | Lines 22-36, mint branch |
| ctf-10-king-of-cardano | 10_king_of_cardano | validators/king_of_cardano.ak | Extra king continuation UTxO possible | No exact count check on continuing script outputs | OVERTHROW-CAN-CREATE-EXTRA-KING-CONTINUATION | partial | Requires off-chain selection of extra output for full exploit | high | Lines 41-45, OverthrowKing branch |
| bank-00-core-invariant | bank_00_core_invariant | validators/bank.ak | Account can be overdrawn | No non-negative balance check on account output | SIGNED-OWNER-CAN-OVERDRAW-ACCOUNT | partial | Procedure checks balance update but not non-negativity bound | high | Line 57, bank balance check |
| bank-01-deposit | bank_01_deposit_vulnerability | validators/bank.ak | Account owner can be replaced during deposit | No owner-preservation check in bank deposit logic | DEPOSIT-CAN-REASSIGN-ACCOUNT-OWNER | partial | Owner-handling lives in companion account validator; hybrid reasoning needed | medium | Lines 56-60, deposit checks |
---

## Batch 3 — bank 02–07

### bank-02-mutual-exclusion
- **upstream:** `bank_02_mutual_exclusion/validators/account.ak`
- **bug:** The account script allows an IncreaseBalance redeemer without owner signature, enabling withdrawal through the bank while bypassing authentication.
- **missing_check:** The IncreaseBalance branch lacks verification that the owner signature is present when the operation effectively decreases the account balance (or the branch should require owner authorization for any balance change).
- **theorem:** `INCREASE-BRANCH-CAN-SPEND-WITHDRAWAL`
- **residual:** yes — the procedure residual re-encodes the missing check hole directly as a verification condition about the balance transition.
- **confidence:** high
- **aiken_anchor:** Line 35 (`IncreaseBalance -> True`) — unconditional acceptance without owner check
- **companions:** none

### bank-03-increase-balance
- **upstream:** `bank_03_increase_balance/validators/account.ak`
- **bug:** While IncreaseBalance now requires balance increase, the account script doesn't verify that a bank UTxO was spent or that a deposit was made, allowing artificial balance inflation.
- **missing_check:** No requirement that an IncreaseBalance operation be backed by a corresponding bank deposit (missing bank input validation and/or deposit amount check).
- **theorem:** `INCREASE-BRANCH-CAN-MINT-ACCOUNT-BALANCE`
- **residual:** yes — the residual directly encodes the missing deposit-verification condition as a procedure obligation.
- **confidence:** high
- **aiken_anchor:** Lines 34-36 — IncreaseBalance branch only checks balance delta, no external operation backing
- **companions:** none

### bank-04-lifecycle
- **upstream:** `bank_04_lifecycle/validators/bank.ak`
- **bug:** Account creation is unrestricted — anyone can create an account-script UTxO with arbitrary datum balance because no validator runs at UTxO creation.
- **missing_check:** The bank validator doesn't verify that the account input's datum and token were established in a valid creation transaction (no lifecycle validation on account birth).
- **theorem:** `FORGED-ACCOUNT-CAN-DRAIN-BANK`
- **residual:** partial — the procedure residual may include the forged-account precondition, but the core hole is in the dataset lifecycle boundary that's assumed as an external precondition in the procedure.
- **confidence:** medium
- **aiken_anchor:** Lines 33-42 — finds any account input without validating its provenance
- **companions:** validators/account.ak (implicitly trusted)

### bank-05-misconfiguration
- **upstream:** `bank_05_misconfiguration/validators/bank.ak`
- **bug:** The bank trusts the first referenced config datum without provenance verification, enabling attacker-controlled config to point at fake account scripts/tokens.
- **missing_check:** No validation that the config reference input came from the legitimate config validator/UTxO (no config address or ref-token check).
- **theorem:** `FAKE-CONFIG-CAN-DRAIN-BANK`
- **residual:** partial — the residual may include the fake-config precondition, but the validation gap is at the config-source level which could be assumed as a hybrid condition.
- **confidence:** medium
- **aiken_anchor:** Lines 22-23 — takes config from `list.head(reference_inputs)` without source validation
- **companions:** validators/account.ak, validators/config.ak

### bank-06-free-mint
- **upstream:** `bank_06_free_mint/validators/account.ak`
- **bug:** The account-token minting policy only checks for a bank input presence, allowing minting of extra tokens during legitimate setup transactions.
- **missing_check:** The mint branch doesn't restrict minted token quantity to exactly 1 per account output or ensure each minted token corresponds to one validated account output.
- **theorem:** `BANK-INPUT-CAN-MINT-EXTRA-ACCOUNT-TOKEN`
- **residual:** yes — the procedure residual directly encodes the missing mint-quantity/exactly-one constraint as a verification condition.
- **confidence:** high
- **aiken_anchor:** Lines 17-24 — mint branch only checks for any bank input, no quantity control
- **companions:** validators/bank.ak

### bank-07-no-mint-no-problem
- **upstream:** `bank_07_no_mint_no_problem/validators/bank.ak`
- **bug:** While new mints are restricted to creation, existing account tokens can be moved away from continuing account UTxOs, breaking token-continuity guarantees.
- **missing_check:** No requirement that the account validity token remains in the continuing account output (token conservation across spends is unenforced).
- **theorem:** `ACCOUNT-TOKEN-CAN-LEAVE-CONTINUING-ACCOUNT`
- **residual:** partial — the token-conservation condition is in the theorem hyps but may not be fully encoded as a procedure obligation.
- **confidence:** medium
- **aiken_anchor:** Lines 65-78 — checks input has token but never validates token remains in output
- **companions:** validators/account.ak, validators/config.ak

### Summary table

| id | upstream_folder | validator_path | intended_bug | missing_check | cabol_theorem | residual | residual_note | confidence | aiken_anchor |
|---|---|---|---|---|---|---|---|---|---|
| bank-02 | bank_02_mutual_exclusion | validators/account.ak | IncreaseBalance without owner sig enables unauthorized withdrawal | Owner signature required for balance decrease via any branch | INCREASE-BRANCH-CAN-SPEND-WITHDRAWAL | yes | Direct re-encoding of unchecked branch condition | high | line 35 |
| bank-03 | bank_03_increase_balance | validators/account.ak | Artificial balance inflation without bank deposit | IncreaseBalance must be backed by bank UTxO spend | INCREASE-BRANCH-CAN-MINT-ACCOUNT-BALANCE | yes | Missing deposit-verification encoded as procedure obligation | high | lines 34-36 |
| bank-04 | bank_04_lifecycle | validators/bank.ak | Forged account creation with arbitrary balance | Account input provenance must trace to valid creation | FORGED-ACCOUNT-CAN-DRAIN-BANK | partial | Lifecycle boundary assumed external, not fully in procedure | medium | lines 33-42 |
| bank-05 | bank_05_misconfiguration | validators/bank.ak | Fake config redirects bank to attacker scripts | Config source authentication (ref-token/address check) | FAKE-CONFIG-CAN-DRAIN-BANK | partial | Config provenance in theorem hyps, partial procedure encoding | medium | lines 22-23 |
| bank-06 | bank_06_free_mint | validators/account.ak | Extra account tokens minted during setup | Exactly-one token per account output check | BANK-INPUT-CAN-MINT-EXTRA-ACCOUNT-TOKEN | yes | Mint-quantity constraint directly in residual | high | lines 17-24 |
| bank-07 | bank_07_no_mint_no_problem | validators/bank.ak | Account token escapes from continuing UTxO | Token conservation across account spends | ACCOUNT-TOKEN-CAN-LEAVE-CONTINUING-ACCOUNT | partial | Token-continuity condition in hyps, not enforced by procedure | medium | lines 65-78 |
---

## Batch 4 — bank 08–13

# L1 Localization Batch 4 Analysis

### bank-08-self-collision
- **upstream:** `bank_08_self_collision/validators/bank.ak`
- **bug:** The bank validator only locates one account input/output pair using unconstrained `list.find` calls, allowing an attacker to satisfy the account checks with their own account while moving another account's token to attacker-controlled output.
- **missing_check:** No conservation constraint ensuring all account tokens under the account script are properly accounted for in the transaction - the validator doesn't require that the unique account input/output pair found is the only account script UTxO being spent/created.
- **theorem:** `SELF-COLLISION-CAN-ESCAPE-ACCOUNT-TOKEN`
- **residual:** partial — The procedure validates the bank's value conservation and account balance update, but the account token conservation/global counting lives mainly in theorem hypotheses.
- **confidence:** high
- **aiken_anchor:** Lines 33-51: the unconstrained `list.find` pattern for account input/output without enforcing uniqueness.
- **companions:** None (single script)

### bank-09-twin-bank
- **upstream:** `bank_09_twin_bank/validators/bank.ak`
- **bug:** The validator assumes only one bank UTxO exists but does not enforce this; an attacker can create a second bank UTxO with the same script, and both can be spent in one transaction, each validating against the same single bank continuation.
- **missing_check:** No check that exactly one bank script input is being spent in the transaction - the validator doesn't count or limit bank inputs to a single UTxO.
- **theorem:** `TWIN-BANK-CAN-DOUBLE-SATISFY-WITHDRAWAL`
- **residual:** yes — The residual procedure re-encodes the bank input counting and single-continuation relationship faithfully (the `find_script_outputs` pattern).
- **confidence:** high
- **aiken_anchor:** Lines 25-28: only `expect Some(own_input)` without asserting it's the sole bank input; line 28: `expect [bank_output]` constrains outputs but not inputs.
- **companions:** None (single script)

### bank-10-transfer
- **upstream:** `bank_10_transfer/validators/bank.ak`
- **bug:** In the transfer branch with two account inputs, only the first account output (bound as `account_output`) gets the non-negative balance check; a second account output can carry a negative balance while passing the aggregate transfer equations.
- **missing_check:** The non-negativity check `account_output_datum.balance >= 0` is only applied to the first discovered account output, not to any second output in `more_account_outputs` during the transfer branch.
- **theorem:** `TRANSFER-CAN-CREATE-NEGATIVE-SECOND-ACCOUNT`
- **residual:** partial — The procedure correctly models the two-account transfer logic and the balance equation, but the attack path relies on the defective second-output handling that's only partially captured in the residual.
- **confidence:** high
- **aiken_anchor:** Line 50: `expect [account_output, ..more_account_outputs]` destructures the first output but never applies the balance >=0 check to `more_account_outputs` (see line 160 only for `account_output`).
- **companions:** None (single script)

### bank-11-cheques
- **upstream:** `bank_11_cheques/validators/account.ak`
- **bug:** The cheque spending branch verifies that *some* key signed the amount but does not bind the key to the account datum owner, allowing an attacker to spend a victim's account with their own signature.
- **missing_check:** Missing check that `builtin.blake2b_224(key) == account_input_datum.owner` in the `DecreaseBalanceByCheque` branch.
- **theorem:** `ATTACKER-CHEQUE-KEY-CAN-SPEND-VICTIM-ACCOUNT`
- **residual:** yes — The residual procedure directly models the key ownership check and its absence; the serialized amount computation is faithfully reproduced via `FUNCTION SERIALISE-DATA(CHEQUE-AMOUNT)`.
- **confidence:** high
- **aiken_anchor:** Lines 76-84: `DecreaseBalanceByCheque` branch missing the key-to-owner binding check (compare with bank-12 line 86).
- **companions:** The `mint` branch (lines 13-27) verifies bank presence; the bank validator is a companion script.

### bank-12-free-pass
- **upstream:** `bank_12_free_pass/validators/account.ak`
- **bug:** The cheque spending is fully replayable: the same amount/key/signature tuple can be accepted again whenever the account has sufficient balance, since there's no cheque ID, nonce, or consumed-cheque tracking.
- **missing_check:** No replay protection: no requirement that a cheque ID be provided, no nonce/expiry check, and no tracking of already-consumed cheques in the datum.
- **theorem:** `REPLAYED-CHEQUE-CAN-WITHDRAW-AGAIN`
- **residual:** yes — The residual procedure models the cheque validation as stateless between transactions; the replay vulnerability is directly encoded in the procedure's lack of state tracking, not just in theorem hypotheses.
- **confidence:** high
- **aiken_anchor:** Lines 76-87: `DecreaseBalanceByCheque` branch accepts any signature matching the owner's key without binding to a unique cheque instance.
- **companions:** The `mint` branch; bank validator is a companion script.

### bank-13-almost-there
- **upstream:** `bank_13_almost_there/validators/account.ak`
- **bug:** The signature authenticates only the amount (via `serialise_data(amount)`), not the cheque ID; a signature made for one valid cheque ID can be replayed with a different still-valid cheque ID using the same amount/key/signature tuple.
- **missing_check:** The signature verification does not include the `cheque_id` in the signed payload — it should authenticate `(cheque_id, amount)` to bind the signature to the specific cheque being spent.
- **theorem:** `AMOUNT-SIGNATURE-CAN-USE-DIFFERENT-CHEQUE-ID`
- **residual:** partial — The procedure models signature over amount only (via `FUNCTION SERIALISE-DATA(CHEQUE-AMOUNT)`), but the valid_cheque_ids list manipulation is handled as raw Data in theorem hypotheses rather than full list logic in the procedure.
- **confidence:** high
- **aiken_anchor:** Lines 92-95: `verify_ed25519_signature(key, serialise_data(amount), signature)` — only amount is signed, not the cheque_id from line 81.
- **companions:** The `MakeChequesUsable` branch modifies the valid list; bank validator is a companion script.

## Summary Table

| id | upstream_folder | validator_path | intended_bug | missing_check | cabol_theorem | residual | residual_note | confidence | aiken_anchor |
|---|---|---|---|---|---|---|---|---|---|
| bank-08-self-collision | bank_08_self_collision | validators/bank.ak | Self-collision lets attacker's account pair satisfy checks while escaping other account tokens | No conservation/enumeration of all account tokens under the script | SELF-COLLISION-CAN-ESCAPE-ACCOUNT-TOKEN | partial | Account token conservation in theorem hyps; procedure models bank value flow | high | Lines 33-51 (unconstrained `list.find`) |
| bank-09-twin-bank | bank_09_twin_bank | validators/bank.ak | Twin bank UTxOs double-satisfy withdrawal logic | No check enforcing exactly one bank input | TWIN-BANK-CAN-DOUBLE-SATISFY-WITHDRAWAL | yes | Residual re-encodes single-bank-input requirement and its absence | high | Lines 25-28 (`expect Some(own_input)` only) |
| bank-10-transfer | bank_10_transfer | validators/bank.ak | Second account output can carry negative balance | Non-negativity check not applied to all account outputs | TRANSFER-CAN-CREATE-NEGATIVE-SECOND-ACCOUNT | partial | Transfer equation in procedure; second-output hole partially in hyps | high | Line 50 (`..more_account_outputs` unconstrained) |
| bank-11-cheques | bank_11_cheques | validators/account.ak | Attacker key can spend victim account via cheque | No binding of signing key to account owner | ATTACKER-CHEQUE-KEY-CAN-SPEND-VICTIM-ACCOUNT | yes | Residual directly models key-owner binding gap | high | Lines 76-84 (`DecreaseBalanceByCheque` missing owner check) |
| bank-12-free-pass | bank_12_free_pass | validators/account.ak | Replayed cheque can withdraw again | No replay protection (no ID/nonce/consumed state) | REPLAYED-CHEQUE-CAN-WITHDRAW-AGAIN | yes | Stateless cheque validation in procedure encodes replay hole | high | Lines 76-87 (no cheque uniqueness check) |
| bank-13-almost-there | bank_13_almost_there | validators/account.ak | Same signature usable with different cheque ID | Signature doesn't bind to cheque ID | AMOUNT-SIGNATURE-CAN-USE-DIFFERENT-CHEQUE-ID | partial | Signature over amount only in procedure; cheque list logic partly in hyps | high | Lines 92-95 (only `serialise_data(amount)` signed) |