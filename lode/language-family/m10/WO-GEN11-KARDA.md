# WO GEN-11 Karda

ACL: `src/karda` `test/karda` `examples/karda`

## Do now

No Horn. Named helper DAG (GEN-5 `minted` then `ok: minted`) plus
sha256 either composes or stays honest KARD-E2216. Tautology stays
KARD-E2213.

1. Prefer a named DAG around sha256-only (GEN-6):

   ```
   locked: sha256' redeemer`message = "<64-hex>"
   ok: locked
   require["lock"] ok
   ```

   Eval: secret preimage accepts; other bytes reject. This is the
   helper analog, not a new primitive.

2. `sha256' + validity` may stay KARD-E2216 (not yet lowered). Pin
   that it fail-closes with a **shape** code, not an FC06 name, and
   publishes no artifact.

3. `x: 1; require x >= 1` stays KARD-E2213.

4. GEN-5 minted/ok still compiles. Mixed spending signer + mint still
   fail-closes.

Do not add general NAF. Do not delete named matchers.

## Tests

Dedicated stanza `test_gen11_bounded_horn`.

- − named DAG around sha256-only compiles **or** honest E2216 with no
  artifact (prefer compile).
- + GEN-5 minted/ok still compiles.
- − sha256+validity stays E2216 (or compiles if an enrolled residual
  exists — prefer fail-closed if not).
- − tautology E2213; extra unexplained binding in require fail-closes.

Focused dune tests + commit.
