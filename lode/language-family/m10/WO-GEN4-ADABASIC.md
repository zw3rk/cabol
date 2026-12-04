# WO GEN-4 AdaBasic

ACL: `src/adabasic` `test/adabasic` `examples/adabasic`

## Do now

Parser and checker already have `FUNCTION` / `RETURN` / `Call`
(`syntax_function_parser.ml`, `basic_check.ml`). Recursion is already
refused. `basic_core_residual` does not lower `Core.Call`.

1. Public `compile_source` of:

   ```
   CONTRACT AnyFn
   TARGET Cardano.PlutusV3
   FUNCTION Signed(Who AS PaymentKeyHash) AS Boolean
     RETURN TRANSACTION_SIGNED_BY(Who)
   END FUNCTION
   VALIDATOR Main SPENDING
   CONST Ben AS PaymentKeyHash = "<56-hex>"
   REQUIRE Signed(Ben)
   ACCEPT
   END VALIDATOR
   END CONTRACT
   ```

   must inline the FUNCTION body (enrolled signer primitive). Eval:
   stated key accepts; other key rejects.

2. `compile-contract --validator NAME -o OUT.uplc` **without** factory
   flags (`--beneficiary-hex`, `--deadline`, …) must compile a source
   named validator that already states its policy (CONST signer).
   `product_validator_of_string` must not force Claim/Cancel/Authorize/
   Vesting factory flags when the source does not need them. `--validator`
   remains a source identifier (GEN-1).

3. Recursive FUNCTION still fail-closes. FUNCTION whose RETURN is not an
   enrolled primitive fail-closes (do not host-fold arithmetic).

4. GEN-3 IF and GEN-1 CONST signer without FUNCTION still compile.

## Tests

- − FUNCTION Signed + REQUIRE Signed(Ben) compiles; eval keys.
- + compile-contract `--validator Main` with only `-o` (no factory flags)
  on that CONST signer source emits UPLC (CLI env in dune stanza).
- + GEN-1 AnyName CONST signer without FUNCTION still compiles.
- − recursive FUNCTION / RETURN Item > 0 fail-closes.

Focused dune tests + commit.
