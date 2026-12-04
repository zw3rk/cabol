# WO GEN-6 PasCard

ACL: `src/pascard` `test/pascard` `examples/pascard`

## Do now

v2 teaching already maps `V2_redeemer_sha256` + `Bytes_lit` to
`Redeemer_sha256`. Datum-bound Sha256 still uses the family FC06 route.

1. Public `Pascard.compile_source` of:

   ```
   program AnyLock;
   params Context
   begin
     require Context.Redeemer.Sha256("<64-hex>");
     accept
   end.
   ```

   must compile (not PASC-P5-E019 HTLC, not a vault residual). Eval: matching
   preimage redeemer accepts; wrong bytes reject. Use a known digest
   (sha256 of a short teaching preimage).

2. Sha256 + SignedBy (const PKH) is in bounds (teaching compose).

3. Odd-length / non-hex digest still fail-closes (PASC-P5-E022).
   Two-arm HTLC with a declared record still compiles (GEN-2).

## Tests

- − literal Sha256-only compiles; eval preimage vs wrong bytes.
- + Sha256 + SignedBy still compiles.
- + GEN-2 four-field vault record two-arm still compiles (inline).
- − `Sha256("x")` fail-closes.

Focused dune tests + commit.
