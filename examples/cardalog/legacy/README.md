# Legacy line `.clog` archive (non-build)

These files use the **retired** line-oriented CardaLog surface (`FACT`, `THRESHOLD`,
`:- residual_sc`, bare Horn sugar, `MODE HOST-FOLD`, etc.). They are kept for
historical audit only.

They are **not** compiled by `make examples-cardalog` and are **not** reachable
from the public `cardalog` CLI after surface retirement (2026-08-27). Use typed
Horn/Datalog in the parent directory, or `--flagship fc01|fc03|fc05` for family
canonical plans.

See `lode/language-family/SURFACE-RETIREMENT-POLICY.md`.
