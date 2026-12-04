# WO GEN-8 Karda

ACL: `src/karda` `test/karda` `examples/karda`

## Do now

`--flagship fc05` without factory flags already uses `compile_auto`.
GEN-8: **with** all four factory flags, do not let `Fc05_live`
specialization steal a source that `compile_auto` can compile (GEN-1
renamed signer+paid, GEN-5 mint, GEN-6 sha256). Prefer: `--flagship`
always dispatches `compile_auto`; factory flags are ignored unless they
contradict source (then fail-closed).

1. CLI `karda compile FILE --flagship fc05 -o OUT` **without** factory
   flags still compiles GEN-1 signer+paid (GEN-4).
2. CLI `karda compile FILE --flagship fc05 --beneficiary … --custodian … --minimum … --deadline … -o OUT` of a GEN-1 signer+paid source that
   does **not** use those PKHs must still compile via compile_auto (or
   fail-closed as contradiction — **prefer compile_auto**, source owns
   policy). Do not emit a vault residual for a signer-only source.
3. Unknown `--flagship wat` still errors. Tautology still E2213.

## Tests

- − `--flagship fc05` + four factory flags on renamed signer+paid
  compiles as signer+paid (eval), not a vault.
- + `--flagship fc05` with no factory flags still compile_auto.
- + CLI compile FILE -o without --flagship still works (GEN-4).
- − unknown flagship errors; tautology E2213.

Focused dune tests + commit.
