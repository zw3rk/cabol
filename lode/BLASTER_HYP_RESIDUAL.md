# Blaster hyp-vs-residual enforcement census

**Lane:** ds-audit (DeepSeek flash drafts + middle-manager harmonization)  
**Branch:** `blaster/harden-ds-audit`  
**Corpus:** 24 defect fixtures (`test/contracts/*_defect.cabol`)  
**Companion:** `lode/BLASTER_CORPUS_WRITEUP.md`, `lode/BLASTER_STATUS.json`  
**Raw drafts:** `lode/critical-review/deepseek-hyp-residual-notes.md`  
**Date:** 2026-08-07

## How to read this table

Every closed fixture proves:

```text
∀ ctx. attack_hyps(ctx) → isSuccessful(compiled_PROCEDURE.prop ctx)
```

| Column | Meaning |
|--------|---------|
| **Theorem** | Defect-direction Blaster theorem name |
| **Residual REJECT** | Count of `REJECT` keywords in **PROCEDURE only** (`VALIDATE` does not count) |
| **Bug-in-residual** | Where the exploit is enforced / admitted by residual CEK |
| **Attack-carrying hyps** | Key theorem IF/AND conditions (not generic `VALID LEDGER CONTEXT`) |

### Bug-in-residual scale

| Value | Meaning |
|-------|---------|
| **yes** | PROCEDURE residual re-encodes the defective policy (or its omission) so CEK admits the attack path; attack is **not** only in hyps |
| **partial** | Hybrid / thin residual: structure or conservation REJECTs exist, but core attack semantics live mainly in theorem hyps |
| **no** | Residual is structure-only or pure ACCEPT; attack lives almost only in hyps |

**Honesty notes (do not regress):**

- **ctf-02:** residual `REJECT = 0` (VALIDATE-only) — weaker anti-gutting than banks; still **yes** because residual omits START-after-lock and admits early unlock under hyps.
- **bank-10:** **partial** — residual CEK-walks the **first account output** datum field 0 (`read-output-datum-field-int`, first-match at ACCOUNT-SCRIPT) tied to the redeemer `NEGATIVE-BALANCE` leaf + dual counts; the theorem pins the negative datum existentially so the deep pin orders the negative account output first. A **true second** account-output datum walk is **substrate-impossible** at HEAD (first-match-only datum reads; positional OCCURS indexes the absolute attacker-ordered outputs list). See `test/blaster_evidence/bank-10-transfer-second-output-feasibility.json`. Honesty lock (wave-5 R1′): the residual matches first-match / first-account-out CEK — it does **not** claim a true second-output CEK.
- **bank-01 / 04 / 05 / 07 / 08:** refinement hybrids → typically **partial**.
- **bank-06:** thin residual (1 REJECT); mint quantity mainly hyp-carried → **partial**.
- This table is **not** localization of a missing Aiken source line, and **not** residual ≡ full production policy.

**R4 machine lock (2026-08-07):** the `bugInResidual` column of this table is now
also a machine field in `lode/BLASTER_STATUS.json` (declared in
`scripts/blaster_status.py` `BUG_IN_RESIDUAL`). R4 hybrid banks 01/04/05/07/08
are locked `partial` there via the `R4_HYBRID_PARTIAL` set + `make
test-blaster-status` self-test, so the labeling is enforced on every regeneration
and cannot drift from this census.

---

## Master table (24/24)

| ID | Theorem | Residual REJECT | Bug-in-residual | Attack-carrying hyps (key) | Notes |
|----|---------|----------------:|-----------------|----------------------------|-------|
| ctf-01-sell-nft | `ONE-PAYMENT-CAN-WITNESS-SALE` | 1 | yes | seller outputs with lovelace ≥ price **COUNT 1** | Residual aggregate payment check; no per-sale unique payment |
| ctf-02-vesting | `EARLY-WINDOW-CAN-UNLOCK` | 1 | yes | START **before** lock **and** END **after** lock | VALIDATE-only residual + signatory-count structural REJECT; START check only in hyps (grandfathered thin residual) |
| ctf-03-multisig-treasury | `FORGED-MULTISIG-INPUT-CAN-UNLOCK-TREASURY` | 5 | yes | forged multisig input / owners / release / beneficiary path | Residual REJECTs structure+pay; admits forged-multisig unlock under hyps |
| ctf-04-tipjar | `UNBOUNDED-MESSAGE-CAN-CONTINUE-TIPJAR` | 2 | partial | updated messages / continue tipjar; no message-size bound | Residual: tipjar in-count + tip threshold only |
| ctf-05-purchase-offer | `ONE-SALE-OUTPUT-CAN-WITNESS-OFFER` | 1 | yes | sale asset to owner **TOTAL-QUANTITY 1** | Aggregate asset check; shared-sale double satisfaction |
| ctf-06-tipjar-v2 | `TOKEN-BLOAT-CAN-CONTINUE-TIPJAR` | 4 | partial | junk-policy asset qty in/out; continue with bloat | Residual structure/tip/token non-decrease; bloat shape partly hyp |
| ctf-07-multisig-treasury-v2 | `VALIDATION-TOKEN-CAN-ESCAPE-MULTISIG` | 5 | yes | multisig in with token; no multisig out; attacker holds token | Residual re-encodes token-escape REJECTs |
| ctf-08-lending | `NON-FIRST-LEND-INPUT-CAN-SKIP-BORROWER-PAYMENT` | 3 | yes | 2 lend in/out; first borrower paid; **skipped** borrower pay **COUNT 0** | Residual only requires first borrower paid |
| ctf-09-multisig-treasury-v3 | `VALIDATION-TOKEN-MINT-CAN-BE-STOLEN` | 4 | yes | mint 1 token; multisig keeps token; attacker also holds token | Residual mint/continuation/attacker token placement |
| ctf-10-king-of-cardano | `OVERTHROW-CAN-CREATE-EXTRA-KING-CONTINUATION` | 3 | yes | 2 king outputs with attacker datum; overthrow shape | Residual extra-output / NFT / refund structure |
| bank-00-core-invariant | `SIGNED-OWNER-CAN-OVERDRAW-ACCOUNT` | 4 | yes | signed owner; **negative** resulting balance field; attacker paid | Residual structure/remainder/pay; **no** non-neg balance REJECT |
| bank-01-deposit | `DEPOSIT-CAN-REASSIGN-ACCOUNT-OWNER` | 6 | partial | victim owner in → attacker owner out; balance transition EQ | Hybrid residual: counts + balance; owner fields hyp-only |
| bank-02-mutual-exclusion | `INCREASE-BRANCH-CAN-SPEND-WITHDRAWAL` | 3 | yes | redeemer tag=0 (increase); bank out; attacker paid ≥ withdrawn | Residual preserves account balance/owner only; no branch↔bank-delta |
| bank-03-increase-balance | `INCREASE-BRANCH-CAN-MINT-ACCOUNT-BALANCE` | 3 | yes | **0** bank in/out; zero-balance account → large balance out | Residual increases balance; does not require bank participation |
| bank-04-lifecycle | `FORGED-ACCOUNT-CAN-DRAIN-BANK` | 5 | partial | forged account balance datum; bank conservation EQ | Hybrid counts + conservation; lifecycle “forged at birth” hyp-pinned |
| bank-05-misconfiguration | `FAKE-CONFIG-CAN-DRAIN-BANK` | 5 | partial | fake config ref; forged balance; drain EQ | Hybrid structure + conservation; config authenticity hyp-only |
| bank-06-free-mint | `BANK-INPUT-CAN-MINT-EXTRA-ACCOUNT-TOKEN` | 2 | partial | mint account token qty **2**; config ref; bank input | Thin residual: ≥1 bank input + positive mint-qty gate; exact-one-mint is a logical ceiling (would REJECT the qty-2 attack) |
| bank-07-no-mint-no-problem | `ACCOUNT-TOKEN-CAN-LEAVE-CONTINUING-ACCOUNT` | 6 | partial | account token 1→0 on continue; attacker holds token ≥1 | Hybrid residual; token-on-account CEK not fully residual |
| bank-08-self-collision | `SELF-COLLISION-CAN-ESCAPE-ACCOUNT-TOKEN` | 6 | partial | 2 account inputs with token; attacker out with token | Hybrid residual; escape story mainly theorem-pinned |
| bank-09-twin-bank | `TWIN-BANK-CAN-DOUBLE-SATISFY-WITHDRAWAL` | 10 | yes | **2** bank inputs; 1 bank out; attacker paid; balances | Strong residual fidelity among banks; multi-bank-input attack admitted |
| bank-10-transfer | `TRANSFER-CAN-CREATE-NEGATIVE-SECOND-ACCOUNT` | 7 | partial | dual account in/out; **negative** second account / redeemer LT; first account-output datum field 0 = redeemer neg leaf | **First-match honesty lock:** residual CEK-walks the *first* account output datum (`read-output-datum-field-int`, first-match at ACCOUNT-SCRIPT); a *true second* output datum walk is substrate-impossible at HEAD (first-match-only; positional OCCURS = absolute attacker-ordered list). Deep pin orders the negative account output first (documented residualization). See feasibility JSON. |
| bank-11-cheques | `ATTACKER-CHEQUE-KEY-CAN-SPEND-VICTIM-ACCOUNT` | 5 | yes | signature with **unbound** cheque key; attacker paid; balance − amount | Residual verifies sig + structure; never binds key to owner |
| bank-12-free-pass | `REPLAYED-CHEQUE-CAN-WITHDRAW-AGAIN` | 6 | yes | valid owner-bound amount sig; **no** nonce / spend-once | Residual key-bind + amount; no replay uniqueness |
| bank-13-almost-there | `AMOUNT-SIGNATURE-CAN-USE-DIFFERENT-CHEQUE-ID` | 8 | partial | amount-only signature; redeemed id ≠ signed payload id | Residual id-set transitions strong; amount-only sig gap hyp-expressed |

**Counts:** residual REJECT total (sum of column) = **105** · bug-in-residual: **yes=14**, **partial=10**, **no=0**

---

## Path / product context

| Path | IDs | Typical residual character |
|------|-----|----------------------------|
| **direct** (17) | ctf-01..10; bank-00,02,03,06,11,12,13 | More often **yes** (defect CEK in residual) |
| **refinement + UL** (7) | bank-01,04,05,07,08,09,10 | Mostly **partial** hybrids; bank-09 is strong **yes** |

Evidence for all 24: `test/blaster_evidence/<id>.json` with `result: Valid` (see writeup).

---

## Per-fixture one-liners (attack story ↔ residual)

### CTF (direct)

1. **ctf-01** — Shared seller payment witnesses many sales ↔ residual counts any payment ≥ price.
2. **ctf-02** — Early unlock via far `valid-to` ↔ residual only END-after-lock + signature (no START).
3. **ctf-03** — Forged multisig input unlocks treasury ↔ residual admits path under structure REJECTs.
4. **ctf-04** — Unbounded message continue ↔ residual lacks message-size REJECT.
5. **ctf-05** — One sale NFT output witnesses many offers ↔ residual aggregate asset qty.
6. **ctf-06** — Junk token bloat continue ↔ residual non-decrease only; bloat shape partly hyp.
7. **ctf-07** — Validation token escapes to attacker ↔ residual encodes escape checks.
8. **ctf-08** — Non-first lend input skips borrower pay ↔ residual pays first borrower only.
9. **ctf-09** — Minted validation token stolen / double-sat ↔ residual mint+placement REJECTs.
10. **ctf-10** — Extra king continuation on overthrow ↔ residual multi-output structure admits it.

### Bank

11. **bank-00** — Signed overdraw / negative balance ↔ residual no non-neg balance REJECT.
12. **bank-01** — Deposit reassigns owner ↔ owner fields hyp-only; hybrid conservation residual.
13. **bank-02** — Increase branch spends withdrawal ↔ residual ignores bank-delta vs branch.
14. **bank-03** — Increase without bank mints balance ↔ residual no bank participation check.
15. **bank-04** — Forged account drains bank ↔ lifecycle authenticity hyp; residual conservation.
16. **bank-05** — Fake config drains bank ↔ config trust hyp; residual structure/conservation.
17. **bank-06** — Mint qty 2 with bank input ↔ residual only “has bank input”.
18. **bank-07** — Account token leaves continuing account ↔ token leave shape hyp/hybrid.
19. **bank-08** — Self-collision token escape ↔ multi-input escape hyp/hybrid.
20. **bank-09** — Twin bank double-satisfies withdrawal ↔ residual single-account tight; bank count weak.
21. **bank-10** — Negative second transfer account ↔ residual CEK-walks the **first** account-output datum field 0 (first-match at ACCOUNT-SCRIPT); true second-output walk substrate-impossible (documented residualization).
22. **bank-11** — Attacker cheque key spends victim ↔ residual unbound key verification.
23. **bank-12** — Replay amount-signature cheque ↔ residual no spend-once / nonce.
24. **bank-13** — Amount sig with different cheque id ↔ residual id accounting; sig covers amount only (hyp).

---

## Non-goals (explicit)

- Changing product residual PROCEDURES
- Claiming missing-line localization
- Claiming residual ≡ upstream Aiken validator

## Method

1. Middle-manager extracted header + THEOREM + PROCEDURE REJECT lines for all 24.
2. DeepSeek **flash** (`deepseek-chat` via `DEEPSEEK_API_KEY`) analyzed four batches of six fixtures.
3. Middle-manager harmonized IDs, REJECT counts (writeup-aligned), and honesty grades vs `BLASTER_CORPUS_WRITEUP.md`.
4. Raw batch answers archived under `lode/critical-review/deepseek-hyp-residual-notes.md`.
