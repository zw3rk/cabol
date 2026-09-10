# CardaLog examples

Typed Horn/Datalog fixtures for the **CardaLog** frontend
(`cabol.cardalog` / `src/cardalog/`).

## Product surface (2026-08-27 retirement)

No-flag `cardalog compile`, `check`, `format`, `plan`, `explain`, `eval`,
`cost`, and `map` all use the **native bounded-auth** typed route, falling
through to family ports / `Surface.compile`. `--flagship fc01|fc03|fc05`
remains an optional overlay on `compile` and is not a second lowerer.

Legacy line `.clog` (`FACT`, `THRESHOLD`, `:- residual_sc`, …) is archived
under `legacy/` and is not a public compile path.

## Examples

| File | Route | Notes |
|------|-------|-------|
| `bounded_auth.clog` | bounded-auth (default) | allow − deny authorization; eval with `--tx-signer alice` accepts |
| `shared_signer.clog` | bounded-auth (default) | cross-language “signed by ben” policy |

Model program: `test/cardalog/fixtures/lc2_bounded_auth.clog`.

## CLI

```bash
make cardalog

dune exec -- cardalog compile examples/cardalog/bounded_auth.clog -o /tmp/bounded.uplc
dune exec -- cardalog compile examples/cardalog/bounded_auth.clog --source-map -o /tmp/bounded.uplc
dune exec -- cardalog explain examples/cardalog/bounded_auth.clog
dune exec -- cardalog eval examples/cardalog/bounded_auth.clog --tx-signer alice
dune exec -- cardalog cost examples/cardalog/bounded_auth.clog --tx-signer alice
dune exec -- cardalog map examples/cardalog/bounded_auth.clog

dune exec -- cardalog compile examples/family/contracts/fc01/cardalog/fc01_live.clog --flagship fc01 -o /tmp/fc01.uplc
dune exec -- cardalog version
```

### Source maps

The default bounded-auth compile route writes Source Map v3 sidecars when
`--source-map` is requested. Map `sources` name the **actual input file path**
(the file you passed on the command line), not an internal template alias.

### Compile all examples

```bash
make examples-cardalog
```

Builds the CLI and compiles every `examples/cardalog/*.clog` (top level only;
`legacy/` is excluded).

## Tests

```bash
make test-cardalog
```

## Related docs

- `examples/cardalog/legacy/README.md` — retired line surface archive
- `lode/language-family/SURFACE-RETIREMENT-POLICY.md` — retirement policy
- `test/cardalog/AUDIT-PREVIEW.md` — open audit items
