# WO GEN-8 AdaBasic

ACL: `src/adabasic` `test/adabasic` `examples/adabasic`

## Do now

1. CLI `adabasic compile FILE -o OUT.uplc` of a GEN-1 CONST signer
   CONTRACT emits UPLC. Dune setenv `ADABASIC_GEN8_CLI`. This is the
   product path; compile-contract is not required.
2. `compile-contract --validator Main -o` without factory flags still
   works (GEN-4). `--validator Claim` on a Main source is missing
   validator (GEN-1), not a factory enum lecture.
3. GEN-7 CERTIFYING ACCEPT still compiles via library if landed.

## Tests

- − CLI `compile FILE -o` CONST signer; eval keys.
- + compile-contract `--validator Main -o` no factory flags.
- + library compile_source still works.
- − CLI compile of garbage source exit ≠ 0.

Focused dune tests + commit.
