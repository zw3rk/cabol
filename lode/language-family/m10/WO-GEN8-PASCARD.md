# WO GEN-8 PasCard

ACL: `src/pascard` `test/pascard` `examples/pascard`

## Do now

No `--flagship` on `pascard compile`. GEN-8 is CLI = library.

1. `pascard compile FILE -o OUT.uplc` of a GEN-6 Sha256-only source (or
   GEN-5 minting if GEN-6 is not in tree yet) emits UPLC matching
   `Pascard.compile_source`. Drive `pascard_main.exe` with dune setenv
   `PASCARD_GEN8_CLI`.
2. `Canonical_v2.flagship` / `Flagship_envelope` must not be the compile
   owner for that source.
3. GEN-7 purpose-accept still compiles via library if landed.

## Tests

- − CLI compile of sha256 (or minting) source with only `-o` emits UPLC;
  eval agrees with compile_source.
- + library compile_source of the same source still works.
- − malformed source CLI exit ≠ 0; no UPLC.

Focused dune tests + commit.
