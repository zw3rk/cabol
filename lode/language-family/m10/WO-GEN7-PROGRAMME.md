# GEN-7 — remaining script purposes without a catalog

**Law (same as GEN-1–GEN-6):** the four languages are general, scoped to
smart-contract work. They must not hardcode a specific contract.

GEN-5 covered Minting. Spending is the default. GEN-7 admits the other
Plutus V3 purposes as **purpose-gated always-accept** (empty enrolled
conjunction) without FC00/FC* English names. Karda has no purpose
keyword: it admits **authority-spent** as the remaining minting
primitive without an FC04 catalog.

## Slice 7

1. Purpose-gated ACCEPT (no extra business legs) compiles for
   Certifying, Rewarding, Voting, Proposing:
   - PasCard `purpose certifying;` (and the other three) + `accept`
   - AdaBasic `VALIDATOR Main CERTIFYING` + `ACCEPT` (not E2402)
   - CardaLog user-head always-accept with an explicit purpose if the
     surface has one; otherwise a nullary `go.` / `always_accept` that
     is purpose-gated Spending remains GEN-era FC00 — prefer a typed
     purpose fact if one exists, else prove Spending always-accept with
     a **user** head (not `fc00_*`)
2. Karda: `|/` authority input spent without `fc04`/`oneshot` names:

   ```
   spent: |/ (tx`inputs`txid = "<64-hex>" & tx`inputs`index = 0)
   require["auth"] spent
   ```

   Minting residual. GEN-5 mint-exactly-one still compiles. Mixed
   spending signer + authority fail-closes (do not drop a leg).
3. Wrong-purpose eval rejects. Recursion still fail-closes.

Not this slice: deleting `--flagship`.

## Lanes

| Lane | WO |
|------|----|
| PasCard | `WO-GEN7-PASCARD.md` |
| AdaBasic | `WO-GEN7-ADABASIC.md` |
| Karda | `WO-GEN7-KARDA.md` |
| CardaLog | `WO-GEN7-CARDALOG.md` |

No Co-authored-by. No push. ACL per lane. TDD −/+.

## Slice 7 landed (2026-09-10)

Integrated on `integration/four-language-completion-20260908`.

| Lane | What landed |
|------|-------------|
| PasCard | All six purposes parse. Empty accept on certifying/rewarding/voting/proposing is purpose-gated. |
| AdaBasic | CERTIFYING/REWARDING/VOTING/PROPOSING + ACCEPT is Compiled (not E2402). Empty MINTING ACCEPT stays E2402. |
| Karda | Named `|/` authority-spent DAG is Minting. Mixed signer+authority fail-closes. |
| CardaLog | Nullary user-head `go.` is Spending always-accept. No typed non-Spending purpose fact. |

Focused suites: `test_gen7_purposes` on all four lanes.
