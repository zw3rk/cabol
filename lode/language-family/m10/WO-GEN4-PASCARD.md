# WO GEN-4 PasCard

ACL: `src/pascard` `test/pascard` `examples/pascard`

## Do now

Lexer already has `function` / `end-function` / `call` (`lexer.mll`).
v2 `surface_bridge` does not parse them.

1. Admit a non-recursive require-block helper, e.g.

   ```
   program Helper;
   params Context
   const Owner: PaymentKeyHash = "<56-hex>";
   function Check
   begin
     require Context.Tx.SignedBy(Owner);
     accept
   end-function
   begin
     call Check
   end.
   ```

   `call Check` inlines the function body on the public
   `Pascard.compile_source` path. Eval: stated key accepts; other key
   rejects.

2. A helper with two enrolled requires (signer + validity const) inlined
   the same way is in bounds.

3. Recursive `call Check` inside `function Check` fail-closes. Unknown
   `call Missing` fail-closes. Unsupported require inside the helper
   fail-closes (same as GEN-1/3 arm statements).

4. GEN-3 three-arm case and integer consts still compile. No
   `examples/family` edits.

## Tests

- − helper SignedBy inlined via `call`; eval accept/reject on keys.
- + helper with SignedBy + StartsAtOrAfter(integer const) inlined.
- + GEN-3 Go/Stop/Wait without functions still compiles (inline).
- − recursive call / unknown call fail-closes.

Focused dune tests + commit.
