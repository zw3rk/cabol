# Canonical V3 final R1 cleared review — APPROVE

**Date:** 2026-09-01  
**Reviewer:** fresh GPT-5.6-sol xhigh review context  
**Verdict:** **APPROVE**  
**Findings:** none at Critical, High, Medium, or Low severity

The review was read-only. The reviewer did not implement the candidate.

## Reviewed identity

- Base: `9f80cd539e9bdd20c7f4e26b8d23d1e16bc61490`
- Head: `6ca7d9a3979525d6dbcdfcca99c9beef2d1a52d5`
- Tree: `1835ae0f718808b54d4cf927c402fe49cbd9c88c`
- Branch: `controller/canonical-v3-corpus`
- Merge-base: the specified base
- Status: clean
- `git diff --check`: pass
- Attribution trailers: none in the fourteen candidate commits
- ACL: eight controller-owned corpus, coverage, checker, and test files; no
  frontend implementation or public API files changed

The reviewer stated that exact head
`6ca7d9a3979525d6dbcdfcca99c9beef2d1a52d5` is safe to integrate.

## Canonical V3 result

- All active FC00–FC07 bases use the canonical V3 encoding.
- Spending `ScriptInfo` is `Constr 1 [TxOutRef; Maybe Datum]`.
- `OutputDatum`, absent `Maybe` values, lower `True`, upper `False`, and
  treasury `Maybe` fields use the canonical tags.
- FC05 and FC06 action encodings remain correct and byte-stable.
- The datum selector is `(2,1,2,0)`; the retired selector is rejected.
- Legacy resolved-`TxOut`, output-datum-wrapper, inverted-closure, and
  bare-treasury mutants fail.
- The corpus remains exactly 77 semantic plus 54 ABI cases, with no
  expected/observed outcome mismatch.

## Independently reproduced protected roots

| Fact | Old | New |
|---|---|---|
| Semantic root | `d3ce34bb124582561326bba675252371fcd47013b151c4d53a465b69fa8db93f` | `1afb71b30db7b7d7ec21019e5341c2d9abd1289b07f8cb6db91982a7aba94db6` |
| Bases root | `e92438a1983f5bbe7cdbcd682b35aed518c041d1553180a6324964190e21cfaa` | `97e303b9f6268cfc696f47f324b2b8e27397c09d3fed13a47a114d844a163a7f` |
| Schema root | `b82833f34554cfe54c14e752b496b96871575739da7ae7def47c6b9ca57c3f8a` | `368a9e3acef28f87d93d8fd4a5a7cce1b915beae8fb2a4678e26915423524a1b` |
| Vector root | `02ed0a979e2e3f68afbfc455533424f7926a7edfddcaaf6506080e92b4e60a67` | `115ff37353c52bddf55463494984485036ca2a9b59c19f0226b04c58f10faae2` |
| ABI root | `5557cdb658e78c3b3838a879933fe47be772336576165ef531d6192ca57f2f43` | `5544cee3704a2cd7b9be625cd0ee0d882073eac40f594e612a4db46e4c9fcd2e` |

Stable roots also matched:

- Policy table: `8286adaaeef7c481c60bd8066c62b0eb9b2fbb7c3dbba7e2e638e0fcefb6babb`
- Semantic ID list: `6cf9bededeb2042c2580a94b472f515bbf902a0f9fc306bcc6b320e499317e7f`
- ABI ID list: `51568d207d34021478092508b61e81bfc48367a694c2125734d9a9af71b767ab`

All 131 approval-packet rows matched independently measured old/new hashes
and change labels: 81 changed and 50 unchanged. This is 47 changed and 30
unchanged semantic cases, plus 34 changed and 20 unchanged ABI cases.

## Generated evidence and gates

- The emitter produced all 53 source cells twice, byte-identically; both
  results matched checked-in `cell_evidence.json`.
- Coverage reports 53 located routes.
- Audit inventory: 153 sources, 15 Aiken references, 40 implementations, 32
  cells, 77 semantic cases, and 54 ABI cases.
- Completeness returned the required exit 1 with
  `EXPECTED-INCOMPLETE: L0=40,L1=0,L2=0,L3=0,L4=0`.
- Coverage self-test: pass.
- Python coverage unit suite: 44/44.
- Frozen data: 3/3.
- Ledger V3: 9/9.
- Kernel: 71/71.
- Portfolio: 27/27.
- Native identity: 4/4.
- L4 route runner: 12/12.
- All four installed public compile profiles: pass.
- Generated-file check and audit: pass.
- Emitter idempotence: pass.

## Clean archive and TDD

A `git archive HEAD` export with no `.git` directory passed the audit before
and after building, `dune build @install`, and all four installed compile
profiles. Audit stderr was empty. A mocked Git failure in a real checkout
propagated instead of using the no-Git fallback, and build artifacts stayed
outside the fallback inventory.

Meaningful boundaries were retained:

- Canonical RED `997de31ef`; GREEN `b66b6ca42`.
- No-Git archive RED `f2b927911`; GREEN `fd785b5b2`.
- Quiet archive follow-up `6ca7d9a39`.

No remaining integration blocker was found.
