# Class A identity report (wave2)

**Date:** 2026-08-05  
**Branch:** `family/m2-kernel`  
**Method:** `dune exec cabol -- compile FILE -o …` vs `CABOL_LEGACY_COMPILE=1` (wired in `src/cabol.ml`).  
**Sources:** orchestrator batch + GLM-5.2 C10 confirmation (byte `cmp`).

| file | backend_ok | legacy_ok | uplc_identical | notes |
|------|------------|-----------|----------------|-------|
| `test/contracts/always_accept.cabol` | OK | OK | **yes** | byte-identical |
| `test/contracts/arithmetic_check.cabol` | OK | OK | **yes** | ~4 KB both |
| `examples/nft-minting-example.cabol` | OK | OK | **yes** | ~45 KB both |
| `test/contracts/assert_test.cabol` | OK | OK | **yes** | ~2.4 KB both |
| `always_accept` + `--source-map` | OK | OK | **partial** | UPLC identical; map may differ only by volatile `"file"` path field |

## Conclusion

For this corpus, **backend and legacy emit identical UPLC** — Class A on UPLC holds. Source maps need path normalization before claiming Class A on maps (already noted in M0/M1 map policy).

## Not in corpus this run

Broader `examples/` and bank_* contracts — queue for wave3 if needed.
