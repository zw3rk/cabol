# WO GEN-6 AdaBasic

ACL: `src/adabasic` `test/adabasic` `examples/adabasic`

## Do now

CONTEXT already lowers `SHA2_256_EQ` with live binders.
`basic_core_residual.requirement` does **not** include `Sha2_256_equals`,
so a structural (no CONTEXT) hashlock REQUIRE is Not_applicable.

1. Public `compile_source` of:

   ```
   CONTRACT AnyLock
   TARGET Cardano.PlutusV3
   VALIDATOR Main SPENDING
   REQUIRE SHA2_256_EQ("<preimage>", "<64-hex-digest>")
   ACCEPT
   END VALIDATOR
   END CONTRACT
   ```

   must be `Compiled` (enrolled sha256 residual). Eval matching preimage
   vs wrong redeemer. Check the exact SHA2_256_EQ operand syntax in
   `basic_check_intrinsic.ml` and match it.

2. No `hashlock` / `htlc` / `buyer` names. CONTEXT SHA2 with datum
   binders still compiles.

3. Malformed digest fail-closes. SPENDING + MINTS still fail-closes.

## Tests

- − structural SHA2_256_EQ compiles; eval preimage.
- + GEN-5 mint-only MINTING still compiles.
- + GEN-1 CONST signer still compiles.
- − odd hex digest fail-closes.

Focused dune tests + commit.
