# WO GEN-11 PasCard

ACL: `src/pascard` `test/pascard` `examples/pascard`

## Do now

No Horn. Same honesty as CardaLog's bounded extra conjunct: helper +
hashlock (or mint) in one program either composes enrolled legs or
fail-closes without a vault factory name.

1. Non-recursive `function` (GEN-4) plus Sha256 (GEN-6) in one program
   on `Pascard.compile_source`. Prefer:

   ```
   function Check
   begin
     require Context.Redeemer.Sha256("<digest>");
     accept
   end-function
   begin
     call Check
   end.
   ```

   or helper SignedBy + main-body Sha256. Eval: secret preimage
   accepts; other bytes reject.

2. Extra unexplained require still fail-closes (GEN-1 extra-ghost).
   Recursion still fail-closes (GEN-4).

3. GEN-10 minting+hashlock in one program still compiles if landed.

No FC06/HTLC catalog names.

## Tests

`test_gen11_bounded_horn` (dedicated stanza or grouped names).

- − helper + Sha256 compiles; eval preimage vs wrong bytes.
- + GEN-4 SignedBy helper still compiles.
- − extra ghost fail-closes; recursive helper fail-closes.

Focused dune tests + commit.
