# WO GEN-11 AdaBasic

ACL: `src/adabasic` `test/adabasic` `examples/adabasic`

## Do now

No Horn. FUNCTION (GEN-4/5) + SHA2 or mint in one CONTRACT either
composes enrolled legs or fail-closes without a vault/HTLC name.

1. Prefer compile:

   ```
   FUNCTION Lock(Pre AS ByteString, Dig AS ByteString) AS Boolean
     RETURN SHA2_256_EQ(Pre, Dig)
   END FUNCTION
   VALIDATOR Main SPENDING
   REQUIRE Lock("secret", "<64-hex-digest>")
   ACCEPT
   ```

   or FUNCTION Signed + REQUIRE SHA2_256_EQ in the same validator.
   Eval: matching preimage (+ signer if present) accepts; wrong bytes
   reject.

2. Extra unexplained REQUIRE still fail-closes. Recursive FUNCTION
   still fail-closes (GEN-4). Tautology-like `REQUIRE 1 >= 1` must not
   become always-accept if it is not already enrolled.

3. GEN-5 nested FUNCTION still compiles. GEN-10 CONTEXT minting still
   compiles if landed.

## Tests

Dedicated stanza `test_gen11_bounded_horn`.

- − FUNCTION + SHA2 compiles; eval preimage vs wrong bytes.
- + GEN-4 Signed FUNCTION still compiles.
- − recursive FUNCTION fail-closes; extra ghost fail-closes.

Focused dune tests + commit.
