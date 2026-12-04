# WO GEN-9 PasCard

ACL: `src/pascard` `test/pascard` `examples/pascard`

## Do now

PasCard has no `--flagship` compile flag. GEN-9 is **characterization**:
prove the CLI speech matches GEN-8.

1. `pascard help` / `pascard --help` / `pascard -h` usage contains
   `compile FILE` (already `pascard compile FILE.pascard`).
2. Usage must **not** mention `--flagship`.
3. `pascard compile FILE -o OUT` of a GEN-6 Sha256-only source still
   emits UPLC (GEN-8). Do not add a catalog.

No compiler change unless usage currently lies (it should not).

## Tests

Dedicated dune stanza `test_gen9_cli_honesty` with
`PASCARD_GEN9_CLI=%{dep:../../src/pascard/pascard_main.exe}`
(do not add this to the giant `(tests names)` stanza; it needs setenv).

- − `pascard help` (and `--help`) exit 0; stderr/stdout contains
  `compile FILE`; does not contain `--flagship`.
- + GEN-8 CLI compile of sha256-only source still emits UPLC.
- − `pascard compile` of garbage source exit ≠ 0; no UPLC.

Focused dune tests + commit.
