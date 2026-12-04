**REJECT — this correction checkpoint only.**

Reviewed `96c11b0b611bf5362470b62d1be21908febd5e1c..3c4e87c86ee2d6349f5aae59d73ba050c3446f6e` and the resulting tree. The diff stays within the two-file ACL; only the schema file changed.

**Medium: adjacent malformed authority values still raise `TypeError`.**

| Malformed value | Affected paths | Location |
|---|---|---|
| Referenced evidence `kind = []` or `{}` under a closed analysis/provenance dependency | Loader, `validate_document`, `--stage0-audit`, `--audit` | [line 561](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:561) |
| Runtime source argument `resolution.source_ref = []` or `{}` | Loader returns errors; all three validation paths raise | [line 866](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:866) |
| Occurrence `stages = null`, `true`, `false`, or integer | Loader and all three validation paths | [line 514](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:514) |

All four corresponding valid enrollments pass every path. The adjacent matrix recorded **38 exceptions in 112 probes**. [Results and tracebacks](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-3c-independent-aqqvwh3q/adjacent-guard-public-results.json)

The original seven field families are corrected: **172 public probes**, covering all six requested malformed shapes and a valid control, produced **zero exceptions or mismatches**. [Seven-family results](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-3c-independent-aqqvwh3q/seven-public-results.json)

These probes use coherent temporary enrollments and recomputed hashes, with only the catalog hash constant patched in memory. They do not demonstrate replacement of the production trust root. Every tested ledger remained byte-identical during validation.

No permanent regression tests were added in this correction. Retain paired public-path controls for the seven corrected families and these adjacent failures.

Verification completed:

- `PYTHONDONTWRITEBYTECODE=1 timeout 180 make test-locked-surface-reconciliation-schema` — **exit 0; 48 legacy + 70 schema tests**, schema suite 32.183 seconds.
- Identity sweep **888** — zero exceptions.
- Runtime **372**, classification closure **16**, authority identifiers **60**, evidence **41** — zero mismatches or exceptions.
- Nested candidate **480** — zero exceptions.
- Outer-envelope, observed-dependency, and prior public probes — zero exceptions; expected results held.
- Alias and mixed-cycle regressions remain sensitive. Both narrow comparison mutants make their intended tests fail; the real implementations pass.

Reproducible commands, bounds, exits, scripts, and results are retained in [the evidence directory](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-3c-independent-aqqvwh3q), including [preserved commands](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-3c-independent-aqqvwh3q/preserved-commands.json) and [current commands](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-3c-independent-aqqvwh3q/current-commands.json). All collectors exited 0; captured exceptions remain failures.

Both `git diff --check` commands passed. `git status --short --untracked-files=all` is empty. HEAD remains the exact reviewed candidate. No checkout files or commits changed.

**Campaign build/test lease released.** Constructor/direct-proof, pinned-source semantics, migration-conflict, permanent full92, and final acceptance remain deferred. Required runtime identities were preserved. No merge or overall schema acceptance is authorized.
