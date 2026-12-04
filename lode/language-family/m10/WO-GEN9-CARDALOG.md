# WO GEN-9 CardaLog

ACL: `src/cardalog` `test/cardalog` `examples/cardalog`

## Do now

GEN-8 already compiles `--flagship` via the general path. Usage still
advertises the catalog as the compile story:

```
cardalog compile FILE [--flagship fc01|fc03|fc05] [-o OUT.uplc]
cardalog plan FILE [--flagship fc01|fc03|fc05]
```

1. Product line is `cardalog compile FILE [-o OUT.uplc] [--source-map]`.
   `[--flagship fc01|fc03|fc05]` is omitted from that line, **or**
   marked `ignored for lowering` / `optional catalog overlay (not
   required)`.
2. `cardalog plan FILE` is the product plan line. `--flagship` on plan
   may remain as a catalog overlay (already: no `--flagship` →
   `cmd_bounded_auth "plan"`). Usage must not imply `--flagship` is
   required to plan a GEN-1 `payee`/`ok` signer source.
3. Do not delete the `--flagship` token from argv parsing. GEN-8
   compile-with-flagship still works. This slice is CLI **speech** plus
   a plan-without-flagship characterization.

## Tests

Dedicated dune stanza `test_gen9_cli_honesty` with
`CARDALOG_GEN9_CLI=%{dep:../../src/cardalog/cardalog_main.exe}`.

- − `cardalog help` / `--help` contains `compile FILE`; the product
  compile line does not present `--flagship fc01|fc03|fc05` as required.
  If the token remains, the same help text must say it is optional /
  ignored for lowering / catalog overlay.
- − `cardalog plan FILE` of a GEN-1 `payee`/`ok` signer source without
  `--flagship` exits 0 (or a documented bounded-auth plan), not a
  missing-flagship error.
- + `cardalog compile FILE -o` without `--flagship` still emits UPLC
  (GEN-4/8).
- + `cardalog compile FILE --flagship fc01 -o` of the same source still
  works (GEN-8).
- − garbage source compile exit ≠ 0.

Focused dune tests + commit.
