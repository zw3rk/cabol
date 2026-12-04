# WO GEN-5 PasCard

ACL: `src/pascard` `test/pascard` `examples/pascard`

## Do now

1. Nested helpers. `function Inner` (SignedBy) + `function Outer` that
   `call Inner` + program body `call Outer` must compile. GEN-4
   `expand_calls` already walks a stack — **prove** two levels. Recursion
   still PASC-P5-E024.

2. Minting without FC04 names:

   ```
   program AnyMint;
   params Context
   purpose minting;
   begin
     require Context.Tx.MintsExactlyOne();
     accept
   end.
   ```

   Public `Pascard.compile_source` must produce a **Minting** residual.
   Do not require authority-spent, nft, or one-shot names.
   `admit_canonical_typed` currently refuses non-Spending (PASC-P5-E013);
   teaching/minting route must own this program instead.

3. Default spending program + `MintsExactlyOne` still fail-closes
   (GEN-1 unsupported arm / purpose mismatch). Not a vault residual.

4. GEN-4 single helper and GEN-3 N-arm still compile.

## Tests

- − Outer calls Inner SignedBy; eval keys.
- + purpose minting + MintsExactlyOne compiles; residual purpose is
  Minting (or eval minting fixture accepts a one-token mint).
- + GEN-4 single `call Check` still works (inline).
- − spending + MintsExactlyOne fail-closes; recursive call fail-closes.

Focused dune tests + commit.
