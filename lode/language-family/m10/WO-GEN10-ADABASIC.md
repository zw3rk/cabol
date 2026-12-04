# WO GEN-10 AdaBasic

ACL: `src/adabasic` `test/adabasic` `examples/adabasic`

## Do now

Structural `VALIDATOR Main MINTING` + `TRANSACTION_MINTS_EXACTLY_ONE()`
compiles (GEN-5, `basic_core_residual.try_compile`). CONTEXT minting of
the same REQUIRE still falls through to **ABAS-E2402**.

Likely hole: `body_without_script_narrowing` only unwraps
`validator.context = Some` plus a **single** `With_as` body. A CONTEXT
declaration sitting in `validator.body` beside `WITH Ctx.SCRIPT AS
MINTING` returns `None` → `Not_applicable` → E2402 in
`adabasic_canonical_cli.ml`.

1. CONTEXT minting of enrolled mint/authority legs must compile:

   ```
   CONTRACT AnyMint
   TARGET Cardano.PlutusV3
   VALIDATOR Main MINTING
   CONTEXT Ctx AS SCRIPTCONTEXT
   WITH Ctx.SCRIPT AS MINTING
     REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()
     ACCEPT
   END WITH
   END VALIDATOR
   END CONTRACT
   ```

   Not ABAS-E2402. Not RecoveryVault. Eval: matching mint accepts;
   spending / empty mint reject. Optional: `TRANSACTION_AUTHORITY_SPENT`
   inside the same WITH (GEN-7 structural authority) if it is already
   enrolled for MINTING.

2. Empty CONTEXT minting ACCEPT (no mint REQUIRE) stays E2402
   (already `test_gen7_purposes`). Empty structural MINTING ACCEPT
   stays E2402.

3. CONTEXT hashlock + signer on SPENDING (enrolled primitives, no
   FC06 names):

   ```
   VALIDATOR Main SPENDING
   CONTEXT Ctx AS SCRIPTCONTEXT
   WITH Ctx.SCRIPT AS SPENDING
     CONST Ben AS PaymentKeyHash = "<56-hex>"
     REQUIRE TRANSACTION_SIGNED_BY(Ben)
     REQUIRE SHA2_256_EQ("secret", "<64-hex-digest>")
     ACCEPT
   END WITH
   ```

   If CONTEXT SHA2 currently needs binders, either accept literals here
   or bind them. Fail closed rather than emit an HTLC residual.

4. Fail closed if this slice cannot lower. Never emit a vault residual
   for a minting CONTEXT.

## Tests

Dedicated stanza `test_gen10_context_purpose`.

- − CONTEXT MINTING + TRANSACTION_MINTS_EXACTLY_ONE compiles; not
  E2402; eval mint vs spending.
- + GEN-5 structural mint-only still compiles.
- + CONTEXT hashlock + signer compiles **or** fail-closes with a shape
  code (not RecoveryVault / FC06). Prefer compile.
- − empty CONTEXT minting ACCEPT stays E2402.
- − SPENDING + MINTS_EXACTLY_ONE still fail-closes.

Focused dune tests + commit.
