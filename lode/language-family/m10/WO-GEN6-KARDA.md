# WO GEN-6 Karda

ACL: `src/karda` `test/karda` `examples/karda`

## Do now

`family_policy_impl.redeemer_equality` already matches
`sha256' redeemer.message = "<hex>"`. `compile_auto` already has a
redeemer/sha256 branch. **Prove** user binding names, no FC06 catalog.

```
digest: sha256' redeemer`message = "<64-hex>"
ok: digest
require["lock"] ok
```

1. Nested `ok: digest` and direct `require["lock"] sha256' redeemer`message = "<hex>"`
   both compile. Eval matching preimage vs wrong message.
2. No `fc06`, `htlc`, `hashlock`, `buyer` names required.
3. `sha256' + validity` still fail-closes if that mix is not lowered
   (existing KARD-E2216). Do not drop a leg.
4. GEN-5 mint-only still compiles. Tautology still KARD-E2213.

## Tests

- − nested sha256 helper compiles; eval preimage.
- + direct sha256 equality still compiles.
- + GEN-5 minted/ok still compiles.
- − malformed hex fail-closes; tautology still E2213.

Focused dune tests + commit.
