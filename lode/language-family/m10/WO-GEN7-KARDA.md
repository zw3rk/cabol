# WO GEN-7 Karda

ACL: `src/karda` `test/karda` `examples/karda`

Karda has no purpose keyword. GEN-7 is **authority-spent** as the
remaining minting primitive without an FC04 catalog.

## Do now

`family_policy_impl.authority_spent` already matches
`|/ (tx.inputs.txid = t & tx.inputs.index = i)`. Prove user names:

```
spent: |/ (tx`inputs`txid = "<64-hex>" & tx`inputs`index = 0)
ok: spent
require["auth"] ok
```

64-hex TxId of 32 bytes (e.g. 64 `1`s as in AdaBasic family FC04).
Minting residual. Eval: matching authority input accepts; missing input
rejects if a fixture exists.

1. Direct require of the `|/` expression still compiles.
2. No `fc04` / `oneshot` / `nft` names.
3. Signer + authority in one spending require fail-closes (do not drop
   authority). GEN-5 mint-exactly-one still compiles.
4. Tautology still KARD-E2213.

## Tests

- − nested `spent`/`ok` authority compiles; minting residual.
- + direct `|/` require still compiles.
- + GEN-5 minted/ok still compiles.
- − mixed spending signer + authority fail-closes; tautology E2213.

Focused dune tests + commit.
