# GEN-5 — nested helper DAG and minting without an FC04 catalog

**Law (same as GEN-1–GEN-4):** the four languages are general, scoped to
smart-contract work. They must not hardcode a specific contract.

GEN-4 inlined **one** non-recursive helper and made `compile FILE` the
product owner. GEN-5 admits a **finite DAG of helpers** and the enrolled
**minting** primitive without FC04 English names.

## Slice 5

1. Nested non-recursive helpers compile by unfolding a finite DAG:
   - PasCard `function Outer` may `call Inner`
   - AdaBasic `FUNCTION F` may `RETURN G(…)`
   - CardaLog two (or more) extra Horn rules, acyclic, unfold until one
     query remains
   - Karda: a named mint/signer binding used by another named `ok`
     binding (resolve already follows names — **prove** it)
2. Recursion still fail-closes.
3. Minting enrolled primitive on **Minting** purpose, without FC04
   catalog names (`one-shot`, `nft`, `hashlock`, `fc04_*`):
   - PasCard `purpose minting` + `MintsExactlyOne`
   - AdaBasic `VALIDATOR … MINTING` + `TRANSACTION_MINTS_EXACTLY_ONE()`
     (no CONTEXT required if CONTEXT minting is still E2402)
   - Karda `(+/ tx.mint.quantity) = 1`
   - CardaLog `mints_exactly_one` with a **user** head name
4. Spending purpose + mint primitive still fail-closes (purpose
   mismatch). Do not emit a spending residual that ignores mint.

Not this slice: full Horn SLD, deleting `--flagship` from the binaries.

## Lanes

| Lane | WO |
|------|----|
| PasCard | `WO-GEN5-PASCARD.md` |
| AdaBasic | `WO-GEN5-ADABASIC.md` |
| Karda | `WO-GEN5-KARDA.md` |
| CardaLog | `WO-GEN5-CARDALOG.md` |

No Co-authored-by. No push. ACL per lane. TDD −/+.

## Slice 5 landed (2026-09-10)

Integrated on `integration/four-language-completion-20260908`.

| Lane | What landed |
|------|-------------|
| PasCard | Nested `call Inner` from Outer already unfolded. Minting `MintsExactlyOne` is teaching-owned. Spending+mint fail-closes PASC-P5-E022. |
| AdaBasic | Nested FUNCTION F/G. Structural mint-only MINTING compiles (not E2402). SPENDING+mint fail-closes. |
| Karda | Named `minted`/`ok` DAG already lowered. Mixed spending+mint fail-closes. |
| CardaLog | Finite helper DAG unfold. User-head `go :- mints_exactly_one` is Minting. |

Focused suites: `test_gen5_nested_mint` on all four lanes. GEN-4 still green.

Not done: full Horn SLD; deleting `--flagship` / compile-contract from the binaries.
