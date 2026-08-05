# Class A identity report (wave2)

Backend (`compile_cardano_via_backend`, default) vs `CABOL_LEGACY_COMPILE=1`
(`compile_cardano_legacy`, the BE-007-ROLLBACK path at `src/cabol.ml:212-217`).
Generated 2026-08-05 against `family/m2-kernel` HEAD, `dune exec cabol -- compile`.

Each contract was compiled twice to a temp file and compared with `cmp`:

```bash
dune exec cabol -- compile FILE -o /tmp/x.uplc
CABOL_LEGACY_COMPILE=1 dune exec cabol -- compile FILE -o /tmp/x.leg.uplc
```

| file | backend_ok | legacy_ok | uplc_identical | notes |
|------|------------|-----------|----------------|-------|
| `test/contracts/always_accept.cabol` | OK | OK | yes | 39 B both; byte-identical |
| `test/contracts/arithmetic_check.cabol` | OK | OK | yes | 4060 B both; byte-identical |
| `examples/nft-minting-example.cabol` | OK | OK | yes | 45640 B both; byte-identical |
| `test/contracts/assert_test.cabol` | OK | OK | yes | 2420 B both; byte-identical |
| `test/contracts/always_accept.cabol` + `--source-map` | OK | OK | yes | UPLC identical. Source maps differ only by the volatile `"file"` output-path field (1 byte: `.be` vs `.leg`); with that field normalized, `sources`/`names`/`mappings` are identical |

## Conclusion

For this Class A corpus, the backend and legacy compile paths emit **identical UPLC**.
The two paths are behaviorally equivalent here; no divergence detected. The lone
delta is a cosmetic, self-referential path in the source-map JSON, not a UPLC
difference.
