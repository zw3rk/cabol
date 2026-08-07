# Blaster localization map (L1) — CABOL ↔ Aiken

**Lane:** localize (wave-2 L1)  
**Date:** 2026-08-07  
**Base tip (at analysis):** `eb0325b2`  
**Upstream clone:** `SCRATCH/cardano-ctf-upstream` @ `43de1e4`
([Invariant-0/cardano-ctf](https://github.com/Invariant-0/cardano-ctf))  
**Mapping source:** `scripts/cardano_ctf_mappings.sh`  
**Corpus authority:** `lode/BLASTER_CORPUS_WRITEUP.md`, `lode/BLASTER_STATUS.{md,json}`  
**DeepSeek drafts:** `lode/critical-review/deepseek-localization-notes.md`

## Claim boundary (hard)

| Claim | Status |
|-------|--------|
| Manual fixture → upstream folder / validator / intended bug / theorem | **This document** |
| Predicate-level missing check (what is absent or too weak) | **This document** |
| Approximate Aiken branch / line *anchor* for human navigation | **Anchors only** — judgment from reading source + headers |
| **Automatic source-line localization** via Blaster/SMT/CEK | **NOT claimed** — tooling does not exist (L3) |
| Residual ≡ full production Aiken policy | **NOT claimed** |
| Multi-script end-to-end product theorems | **Out of L1** (see L2) |

Blaster product-closed means: under authored attack hypotheses, residual CEK
`ACCEPT`s (`attack_hyps → Success`). That is **exploit reproduction**, not
pinpointing a missing source line.

## How to read residual

| residual | Meaning |
|----------|---------|
| **yes** | PROCEDURE residual still leaves the intended hole open (missing check not residual-closed); theorem attack is realized at residual CEK. |
| **partial** | Attack story fully in THEOREM hyps; residual is hybrid / thinner (counts + redeemer leaves) or multi-script trust is external. |
| **no** | Residual would reject the attack path (should not appear for defect fixtures). |

`residual_fidelity` is the machine band from status (`thin` / `moderate` /
`strong` by REJECT count) — **not** the residual yes/partial column.

## Master table (24/24)

| id | upstream_folder | validator_path | intended_bug | missing_check (predicate) | cabol_theorem | residual | residual_note | residual_fidelity | confidence | aiken_anchor (manual) |
|----|-----------------|----------------|--------------|---------------------------|---------------|----------|---------------|-------------------|------------|------------------------|
| ctf-01-sell-nft | `01_sell_nft` | `validators/nft_sell.ak` | One seller payment can double-satisfy two sale UTxOs | No per-sale unique payment / payment tagged to *this* UTxO | `ONE-PAYMENT-CAN-WITNESS-SALE` | yes | Residual: seller paid ≥1 only | thin | high | `list.find` seller output ≈ L15–32 |
| ctf-02-vesting | `02_vesting` | `validators/vesting.ak` | Early unlock via far-future `valid-to` | No START-after-lock; only END after lock | `EARLY-WINDOW-CAN-UNLOCK` | yes | Residual has structural signatory REJECT; still no lower bound | thin | high | `time_elapsed` / upper bound ≈ L40–45 |
| ctf-03-multisig-treasury | `03_multisig_treasury` | `validators/treasury.ak` | Forged/weak multisig input unlocks treasury | Treasury trusts multisig datum “all signed”; multisig Use weak | `FORGED-MULTISIG-INPUT-CAN-UNLOCK-TREASURY` | partial | Multi-script; residual structure/release checks | moderate | high | `contains_all_required_signatures` ≈ L51–54; companion `multisig.ak` Use |
| ctf-04-tipjar | `04_tipjar` | `validators/tipjar.ak` | Unbounded message / datum bloat DoS | No message length / datum size bound on AddTip | `UNBOUNDED-MESSAGE-CAN-CONTINUE-TIPJAR` | yes | Residual: tipjar counts + min tip only | thin | high | AddTip message push ≈ L64–81 |
| ctf-05-purchase-offer | `05_purchase_offer` | `validators/purchase_offer.ak` | One sale output witnesses many offers | No uniqueness of sold NFT output per offer | `ONE-SALE-OUTPUT-CAN-WITNESS-OFFER` | yes | Residual: “asset sold” only | thin | high | `asset_really_sold` `list.find` ≈ L42–48 |
| ctf-06-tipjar-v2 | `06_tipjar_v2` | `validators/tipjar.ak` | Junk native-token bloat after v1 fixes | No bound on extra asset kinds / value pollution | `TOKEN-BLOAT-CAN-CONTINUE-TIPJAR` | yes | Isolation residual; message bounds abstracted | moderate | medium | non-neg delta allows asset add ≈ L50–58 |
| ctf-07-multisig-treasury-v2 | `07_multisig_treasury_v2` | `validators/multisig.ak` | Validation token can escape Use path | No burn / locked continuation for validation token | `VALIDATION-TOKEN-CAN-ESCAPE-MULTISIG` | yes | Residual encodes escape-shaped REJECTs | moderate | high | Use branch post-token check ≈ L49–76; companions treasury + validation_token |
| ctf-08-lending | `08_lending` | `validators/lending.ak` | Non-first lend input skips borrower payment | Borrower payment only for first script input | `NON-FIRST-LEND-INPUT-CAN-SKIP-BORROWER-PAYMENT` | yes | Residual: batch structure + first paid | thin | high | Lend / first-input guard ≈ L94–103 |
| ctf-09-multisig-treasury-v3 | `09_multisig_treasury_v3` | `validators/validation_token.ak` | Mint double-satisfaction / stolen mint | “Some multisig out has token” ≠ newly minted token | `VALIDATION-TOKEN-MINT-CAN-BE-STOLEN` | yes | Mint residual REJECTs | moderate | high | mint `amount==1` placement ≈ L22–36 |
| ctf-10-king-of-cardano | `10_king_of_cardano` | `validators/king_of_cardano.ak` | Extra king continuation on overthrow | No exactly-one king-script output | `OVERTHROW-CAN-CREATE-EXTRA-KING-CONTINUATION` | yes | Residual: extra-output / NFT / refund structure | thin | high | Overthrow `list.find` output ≈ L41–45 |
| bank-00-core-invariant | `bank_00_core_invariant` | `validators/bank.ak` | Signed owner can overdraw account | No non-neg resulting balance / withdrawal bound | `SIGNED-OWNER-CAN-OVERDRAW-ACCOUNT` | yes | Residual: structure/pay; not non-neg | moderate | high | balance update eq ≈ L57 (no `>= 0`) |
| bank-01-deposit | `bank_01_deposit_vulnerability` | `validators/bank.ak` | Deposit reassigns account owner | No owner preservation on account continuation | `DEPOSIT-CAN-REASSIGN-ACCOUNT-OWNER` | partial | Hybrid OCCURS-2 residual; owner in hyps | moderate | medium | bank deposit `and` block ≈ L56–60; companion account IncreaseBalance |
| bank-02-mutual-exclusion | `bank_02_mutual_exclusion` | `validators/account.ak` | Increase branch spends withdrawal | IncreaseBalance unconditional vs bank negative delta | `INCREASE-BRANCH-CAN-SPEND-WITHDRAWAL` | yes | Residual preserves continuation/owner; admits mismatch | thin | high | `IncreaseBalance -> True` ≈ L35 |
| bank-03-increase-balance | `bank_03_increase_balance` | `validators/account.ak` | Mint balance without bank deposit | No bank input / deposit backing for IncreaseBalance | `INCREASE-BRANCH-CAN-MINT-ACCOUNT-BALANCE` | yes | Residual: increase/owner only | thin | high | IncreaseBalance delta only ≈ L34–36 |
| bank-04-lifecycle | `bank_04_lifecycle` | `validators/bank.ak` | Forged account UTxO drains bank | No authenticated account birth / mint lifecycle | `FORGED-ACCOUNT-CAN-DRAIN-BANK` | partial | Hybrid residual + conservation | moderate | medium | any account input find ≈ L33–42; companions account/config |
| bank-05-misconfiguration | `bank_05_misconfiguration` | `validators/bank.ak` | Fake config drains bank | Config ref not authenticated (first ref-input trust) | `FAKE-CONFIG-CAN-DRAIN-BANK` | partial | Hybrid residual + conservation | moderate | medium | `list.head(reference_inputs)` ≈ L22–23 |
| bank-06-free-mint | `bank_06_free_mint` | `validators/account.ak` | Extra account token free-mint | Mint policy: bank present, not exact-one token/create | `BANK-INPUT-CAN-MINT-EXTRA-ACCOUNT-TOKEN` | yes | Thin residual: bank input + positive mint qty | thin | high | mint branch bank-only ≈ L17–24 |
| bank-07-no-mint-no-problem | `bank_07_no_mint_no_problem` | `validators/bank.ak` | Validity token leaves continuing account | No token-in-account-output conservation on update | `ACCOUNT-TOKEN-CAN-LEAVE-CONTINUING-ACCOUNT` | partial | Hybrid residual; token not CEK-checked | moderate | medium | input token checked, output not ≈ L65–78 |
| bank-08-self-collision | `bank_08_self_collision` | `validators/bank.ak` | Self-collision escapes account token | Unconstrained single find of account in/out | `SELF-COLLISION-CAN-ESCAPE-ACCOUNT-TOKEN` | partial | Hybrid residual | moderate | high | unconstrained `list.find` pair ≈ L33–51 |
| bank-09-twin-bank | `bank_09_twin_bank` | `validators/bank.ak` | Twin bank double-satisfies withdrawal | No at-most-one bank input | `TWIN-BANK-CAN-DOUBLE-SATISFY-WITHDRAWAL` | yes | Strong residual (10 REJECT); multi-bank in hyps | strong | high | own bank input only ≈ L25–28 |
| bank-10-transfer | `bank_10_transfer` | `validators/bank.ak` | Negative second account on transfer | Non-neg only on first selected account output | `TRANSFER-CAN-CREATE-NEGATIVE-SECOND-ACCOUNT` | partial | Output-datum CEK on first account out; pin-order residualization | moderate | high | `..more_account_outputs` + first-only ≥0 ≈ L50, L160 |
| bank-11-cheques | `bank_11_cheques` | `validators/account.ak` | Attacker key redeems against victim | Cheque key not bound to account owner | `ATTACKER-CHEQUE-KEY-CAN-SPEND-VICTIM-ACCOUNT` | yes | Residual verifies sig/amount, not key=owner | moderate | high | `DecreaseBalanceByCheque` ≈ L76–84 |
| bank-12-free-pass | `bank_12_free_pass` | `validators/account.ak` | Replay same amount-signature cheque | No nonce/id/consumed state (payload=amount only) | `REPLAYED-CHEQUE-CAN-WITHDRAW-AGAIN` | yes | Key bound; still replayable | moderate | high | cheque branch after owner fix ≈ L76–87 |
| bank-13-almost-there | `bank_13_almost_there` | `validators/account.ak` | Same amount sig + different cheque id | Signature does not bind cheque_id | `AMOUNT-SIGNATURE-CAN-USE-DIFFERENT-CHEQUE-ID` | yes | Strong residual; id lists as Data constrained by hyps | strong | high | `serialise_data(amount)` only ≈ L92–95 |

**Count:** 24 rows. **residual yes:** 17 · **partial:** 7
(ctf-03; bank-01,04,05,07,08,10) — aligns with hybrid residual banks
plus multi-script treasury trust for ctf-03.

## Companion / multi-script notes

| id | Primary | Companions (not productized jointly) |
|----|---------|--------------------------------------|
| ctf-03 | treasury | multisig Use |
| ctf-07 | multisig | treasury, validation_token |
| ctf-09 | validation_token | multisig Sign |
| bank-00..13 | bank or account (per row) | other of bank/account; config from bank-04+; mint branches where noted |

## Residual hybrid banks (product honesty)

For **bank-01, 04, 05, 07, 08, 10** the product residual is often an
**OCCURS-2 hybrid** (dual-script counts + redeemer-leaf integer model) plus
refinement / `universal_lift`. THEOREM carries the full attack story;
localization of the *missing Aiken check* is still valid at the document
level even when residual CEK does not re-walk owner/token/config fields.

## Method

1. Map all 24 via `scripts/cardano_ctf_mappings.sh`.
2. Read CABOL defect headers + `BLASTER_CORPUS_WRITEUP` + status registry.
3. Clone/read upstream Aiken under `SCRATCH/cardano-ctf-upstream`.
4. DeepSeek flash batches of 6 (`.glm-wo/l1-batches/batch{1..4}-prompt.md`).
5. MM assembled this table; anchors are **manual navigation aids**, not
   automatic localization.

## Related

- `lode/BLASTER_NEXT.md` — L1 done-when; L2 multi-script; L3 no auto-localize claim
- `lode/BLASTER_CORPUS_WRITEUP.md` — per-fixture match / proved / missing
- `lode/critical-review/deepseek-localization-notes.md` — raw batch drafts
