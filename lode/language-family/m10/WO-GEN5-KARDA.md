# WO GEN-5 Karda

ACL: `src/karda` `test/karda` `examples/karda`

## Do now

1. Nested named helpers around minting (or signer). Example:

   ```
   minted: (+/ tx`mint`quantity) = 1
   ok: minted
   require["mint"] ok
   ```

   `compile_auto` must lower the enrolled mint-exactly-one residual
   (family_policy already has `mints_one`). Binding names stay free.
   No `fc04`, `oneshot`, `nft` names.

2. Direct `require["mint"] (+/ tx`mint`quantity) = 1` still compiles.

3. A **spending** signer program that also states the mint equality
   fail-closes rather than dropping the mint leg. Purpose mismatch.

4. `x: 1; require x >= 1` still KARD-E2213. GEN-4 CLI compile FILE still
   works (library tests here; no need to re-drive the CLI unless cheap).

## Tests

- − `minted` then `ok: minted` compiles; minting residual (purpose
  Minting / eval one-token mint accepts; zero mint rejects if a fixture
  exists).
- + direct mint equality without the extra `ok` binding still compiles.
- + GEN-1 renamed signer-only still compiles (spending).
- − signer + mint in one spending require fail-closes, or is purpose-gated
  as minting-only (must not ignore mint). Prefer fail-closed on mixed
  spending+mint unless the source states minting purpose.

Focused dune tests + commit.
