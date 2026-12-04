**ACCEPT — no new BLOCKING findings.** Reviewed `6754d4c56..ef9dda2b3`.

The refusal at [optimize.ml:5556](/Users/angerman/Projects/zw3rk/cabol-fieldwalk/src/uplc/optimize.ml:5556) protects both grouping modes before helper or parameter binders are inserted. Its traversal covers every term constructor. Peeled prelude definitions are closed; `Constr` occurs only within constant data.

Using `H(z)=(z+1)*(z-2)+(z+3)*(z-4)`:

| Input after `p=headList; x=10; y=20` | Raw | Head default | Head factorfree |
|---|---:|---:|---:|
| `H(x)+H(y)+DB(2)([7])` | 919 | 919 | 919 |
| `H(x)+H(x)+DB(2)([7])` | 339 | 339 | 339 |

Reference evaluation and fixed pluc agree at value level. Additional probes cover no prelude, multiple prelude binders, closed-candidate dummy parameters, `Case` scrutinees/branches, `Delay`/`Force`, indexed binders, locations, constructed Data, and failure preservation. No unsafe factoring path remained. Both new R9 regressions pass in default and factorfree modes.

**The pre-existing claim is accurate.** Linking the base-groupable probe against the actual base libraries gives raw `Success(339)` → optimized `Failure("addInteger: non-integer args")`; pluc gives integer `339` → exit **6**. The previous optimizer under factorfree reproduces this. Current factorfree correctly differs from base on this mixed-term witness.

**NONBLOCKING — existing beta defect, correctly documented.** Both requested DEBT spot-checks agree with their rows:

- [DEBT.md:2428](/Users/angerman/Projects/zw3rk/cabol-fieldwalk/lode/DEBT.md:2428): `(\p q r. (\x. add(x,DB(2))) 7) 100 200 300` changes **207 → 107** under `beta_reduce`, in both evaluators.
- [DEBT.md:2439](/Users/angerman/Projects/zw3rk/cabol-fieldwalk/lode/DEBT.md:2439): `(\p. DB(0)+Σ₆(headList [7])) 100` actually triggers forced-builtin sharing and preserves **142** in both evaluators.

The zero corpus-impact claim is supported. Fresh default compilations match saved round-3 SHA-256 hashes:

| Language | Sample | Bytes |
|---|---|---:|
| CABOL | locked FC01 `family_vesting_claim.cabol` | 53,306 |
| AdaBasic | FC05 `adabasic/port.abas` | 43,768 |
| Cardalog | FC05 `cardalog/dispatch.clog` | 46,569 |
| Karda | FC05 `karda/port.karda` | 39,048 |
| PasCard | FC05 `pascard/vault.pascard` | 38,676 |

Thus those samples have unchanged serialized size and on-chain cost; compiler latency was not measured.

Reproduction, with `R` the worktree and `P` the specified r3 probe directory:

```sh
TMPDIR="$P" direnv exec "$R" "$P/review_probe.exe"
TMPDIR="$P" direnv exec "$R" "$P/base_probe.exe"
TMPDIR="$P" direnv exec "$R" python3 "$P/verify.py"
TMPDIR="$P" direnv exec "$R" python3 "$P/focused_tests.py"
```

Repository unchanged. Only scratch probes were compiled; no repository rebuild, broad suite, or Lean run.