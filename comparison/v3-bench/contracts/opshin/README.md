# OpShin (Python → UPLC)

OpShin 0.28.0 (`pip install opshin`) compiling the four `vectors.py`
workloads from idiomatic Python validators (`validator(context)` over
`opshin.prelude`'s Plutus V3 API). The venv is project-local and gitignored:

```sh
python3.13 -m venv .venv
.venv/bin/pip install opshin==0.28.0
./build.sh   # -> out/<workload>.uplc + .compile_seconds (3 runs)
```

`build.sh` invokes `opshin -fallow-isinstance-anything -fremove-trace -O2 compile`
(traces removed to match the other trace-free bench builds).
`run_bench.py` reads `out/*.uplc` like the other prebuilt languages.
