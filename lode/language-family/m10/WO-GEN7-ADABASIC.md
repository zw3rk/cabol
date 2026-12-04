# WO GEN-7 AdaBasic

ACL: `src/adabasic` `test/adabasic` `examples/adabasic`

## Do now

Non-Spending with no enrolled REQUIRE currently falls through to
**ABAS-E2402**. GEN-5 mint-only REQUIRE is Compiled. GEN-7: empty
`ACCEPT` on CERTIFYING / REWARDING / VOTING / PROPOSING is a
purpose-gated always-accept.

```
CONTRACT AnyCert
TARGET Cardano.PlutusV3
VALIDATOR Main CERTIFYING
ACCEPT
END VALIDATOR
END CONTRACT
```

Must be Compiled, not E2402, not RecoveryVault. Eval matching purpose
accepts; Spending context rejects.

1. Do the same for at least one of REWARDING / VOTING / PROPOSING.
2. CONTEXT-only minting ACCEPT with no mint REQUIRE stays E2402 (GEN-5).
3. GEN-5 mint-only MINTING + TRANSACTION_MINTS_EXACTLY_ONE still compiles.
4. SPENDING + ACCEPT (no REQUIRE) may keep existing structural accept
   (FC00 spending) — do not break it.

## Tests

- − CERTIFYING ACCEPT compiles; not E2402; eval purpose gate.
- + one more non-spending purpose ACCEPT.
- + GEN-5 mint-only still compiles.
- − CONTEXT minting ACCEPT with no mint REQUIRE still E2402.

Focused dune tests + commit.
