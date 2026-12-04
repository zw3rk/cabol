# WO GEN-5 AdaBasic

ACL: `src/adabasic` `test/adabasic` `examples/adabasic`

## Do now

1. Nested FUNCTION. `FUNCTION G(Who AS PaymentKeyHash) AS Boolean` RETURNS
   `TRANSACTION_SIGNED_BY(Who)`; `FUNCTION F(Who AS PaymentKeyHash) AS Boolean`
   RETURNS `G(Who)`; `REQUIRE F(Ben)` must compile. GEN-4 `inline_expr`
   already recurses — **prove** two levels. Recursion still fail-closes.

2. Minting without FC04 / CONTEXT catalog:

   ```
   CONTRACT AnyMint
   TARGET Cardano.PlutusV3
   VALIDATOR Main MINTING
   REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()
   ACCEPT
   END VALIDATOR
   END CONTRACT
   ```

   Today CONTEXT minting falls through to ABAS-E2402. Structural
   `basic_core_residual.try_compile` must **Compiled** this mint-only
   program so it never hits E2402. No `TRANSACTION_AUTHORITY_SPENT`, no
   validator name OneShot/Nft. Purpose is Minting.

3. `VALIDATOR Main SPENDING` + `TRANSACTION_MINTS_EXACTLY_ONE` fail-closes
   (`requirement_allowed` already wants Minting).

4. GEN-4 single FUNCTION and GEN-3 IF still compile.

## Tests

- − F returns G(Who); REQUIRE F(Ben); eval keys.
- + mint-only MINTING validator compiles; not E2402; not RecoveryVault.
- + GEN-4 Signed(Ben) without nesting still compiles.
- − SPENDING + MINTS_EXACTLY_ONE fail-closes; recursive FUNCTION fail-closes.

Focused dune tests + commit.
