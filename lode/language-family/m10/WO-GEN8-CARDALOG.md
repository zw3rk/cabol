# WO GEN-8 CardaLog

ACL: `src/cardalog` `test/cardalog` `examples/cardalog`

## Do now

`cmd_compile_flagship` calls `compile_flagship`, which accepts **only**
the retained canonical source (`canonical-source mismatch`).

1. `cardalog compile FILE --flagship fc01 -o OUT` of a GEN-1 `payee`/`ok`
   signer source must succeed via the **general** path (Surface /
   `compile_bounded_auth_structured` fallthrough). Stop using exact
   canonical bytes as the compile owner.
2. `--flagship` may remain in argv. If you keep a catalog check, it must
   be non-fatal or not run for lowering. Parse/IO errors still fail-close.
3. `cardalog compile FILE -o` without `--flagship` still works (GEN-4).
4. GEN-5 mint-only / GEN-6 hashlock still compile via library.

## Tests

- − CLI `--flagship fc01` on payee/ok signer source emits UPLC; eval keys.
  Must **not** print `canonical-source mismatch`.
- + CLI compile FILE -o without --flagship of the same source.
- + library Surface.compile of the same source.
- − CLI compile of garbage source exit ≠ 0.

Focused dune tests + commit.
