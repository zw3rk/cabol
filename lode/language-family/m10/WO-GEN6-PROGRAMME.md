# GEN-6 — hashlock / sha256 without an FC06 catalog

**Law (same as GEN-1–GEN-5):** the four languages are general, scoped to
smart-contract work. They must not hardcode a specific contract.

GEN-5 admitted minting without FC04 names. GEN-6 admits the enrolled
**redeemer sha256 / hashlock** primitive without HTLC English names
(`seller`, `buyer`, `hashlock`, `fc06_*`).

## Slice 6

1. A spending program whose policy is “the redeemer preimage hashes to
   this digest” must compile from source structure:
   - PasCard `require Context.Redeemer.Sha256("<64-hex>"); accept`
   - AdaBasic `REQUIRE SHA2_256_EQ("<preimage>", "<64-hex-digest>")`
     (literals; no CONTEXT record required)
   - Karda `sha256' redeemer`message = "<64-hex>"`
   - CardaLog user fact/head names with the sha256 slot graph, not
     `buyer`/`hashlock`/`fc06_claim`
2. No FC06 two-arm HTLC catalog is required. Named FC06 matchers remain
   fallbacks.
3. Malformed digest (odd hex, wrong length) fail-closes. Spending+mint
   still fail-closes. Recursion still fail-closes.

Not this slice: remaining purposes, deleting `--flagship`.

## Lanes

| Lane | WO |
|------|----|
| PasCard | `WO-GEN6-PASCARD.md` |
| AdaBasic | `WO-GEN6-ADABASIC.md` |
| Karda | `WO-GEN6-KARDA.md` |
| CardaLog | `WO-GEN6-CARDALOG.md` |

No Co-authored-by. No push. ACL per lane. TDD −/+.

## Slice 6 landed (2026-09-10)

Integrated on `integration/four-language-completion-20260908`.

| Lane | What landed |
|------|-------------|
| PasCard | Literal `Redeemer.Sha256` already taught. Spending hashlock without HTLC. |
| AdaBasic | Structural `SHA2_256_EQ("secret", "<64-hex>")` enrolled residual. |
| Karda | Sha256-only (no signer) recognised. Nested `ok: digest`. |
| CardaLog | Generic `payee`/`lock`/`go` sha256+signer port. Named FC06 remains fallback. |

Focused suites: `test_gen6_hashlock` on all four lanes. CardaLog GEN-1 extra_hashlock now compiles as sha256+signer (product expansion).
