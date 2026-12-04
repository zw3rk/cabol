# WO GEN-9 Karda

ACL: `src/karda` `test/karda` `examples/karda`

## Do now

GEN-8 made `--flagship compile` use `compile_auto`. GEN-9 is CLI
**speech** plus plan/eval honesty so a catalog is not advertised as the
compile owner.

1. **`karda_main.ml` usage**
   - `karda compile FILE [-o OUT.uplc]` stays first.
   - Drop or demote the second compile block that lists
     `--flagship fc05` with four factory PKHs as if they were the
     compile owner. `--flagship` may remain as `optional catalog overlay
     (not required for compile)`.
   - `karda plan FILE` and `karda audit-normalize FILE` must be valid
     **without** `--flagship`. With `--flagship` they are catalog checks
     (`plan --flagship fc01` means “diff against the FC01 example”), not
     “this is how you compile”.

2. **`plan` / `audit-normalize` without `--flagship`**
   - Prefer a general path in `karda_main.ml`: if argv has no
     `--flagship`, compile via `compile_auto` and print a short general
     plan (file + route=general + stamp or equivalent). Do **not**
     require factory flags.
   - Keep `Karda_tooling.parse_args` as the **catalog** parser: it may
     still require `--flagship` when that module is used. Do not invert
     `test_tooling_cli.ml` `missing required option --flagship` unless
     you also change that catalog parser. Product CLI `karda plan FILE`
     of a GEN-1 signer+paid source must exit 0 without `--flagship`.

3. **eval / cost honesty (`karda_cli_honesty.ml`)**
   - Today `classify_route` of an Fc05 (or Fc01) source without factory
     specialization returns `Unsupported "canonical FC05 eval/cost
     requires --flagship fc05 with the full specialization group"`.
   - GEN-9: a source that `karda compile FILE` accepts must eval/cost
     without `--flagship`. Teaching fixtures come from the source (use
     `Teaching_vector` when no specialization is supplied), not from
     factory flags. Keep `Teaching_fc05 spec` when a spec **is**
     supplied.

4. Named FC05/FC06 matchers stay as fallbacks. Tautology still
   KARD-E2213. Unknown `--flagship wat` still errors.

## Tests

Dedicated dune stanza `test_gen9_cli_honesty` with
`KARDA_GEN9_CLI=%{dep:../../src/karda/karda_main.exe}`.

- − `karda help` contains `compile FILE`; does not present
  `--flagship fc05` + four factory PKHs as the compile owner.
- − `karda plan FILE` of GEN-1 renamed signer+paid **without**
  `--flagship` exits 0 (not `missing required option --flagship`).
- − `karda eval FILE` of a source `compile FILE` accepts does **not**
  print `requires --flagship`. Prefer a GEN-1 signer+paid or vector
  source; if a vault-shaped source classifies as Fc05, eval still must
  not demand the flag.
- + `karda compile FILE -o` without `--flagship` still works (GEN-4/8).
- + `karda plan FILE --flagship fc01 …` catalog path still works if you
  keep it.
- − unknown `--flagship wat` still errors; tautology still E2213.

Do not weaken `test_tooling_cli.ml` catalog parser cases unless the
catalog parser itself changed.

Focused dune tests + commit.
