VERDICT: **FAIL / DEFERRED**

Base and tip remain identical:

- Base/tip: `ec69dc4b12c4da4b2279d768524f404c568cc2fa`
- Branch: `family/pascard-s02-baselines-20260813`
- Product commits: none
- Changed tracked paths: none

GLM execution:

1. Initial dispatch  
   - Dispatcher exit: `0`
   - Wait exit: `0`
   - Log: [/tmp/.../pascard-s02-baselines.log](/tmp/glm-lane-501/pascard-s02-baselines-20260813-20260813-215319/pascard-s02-baselines.log) — 0 bytes
   - Metadata: [/tmp/...meta.env](/tmp/glm-lane-501/pascard-s02-baselines-20260813-20260813-215319/pascard-s02-baselines.meta.env)
   - No exit field, no commit, no tip movement.

2. Narrow retry  
   - Ran synchronously with `timeout 1800`.
   - Log remained empty.
   - No ZCode child or commit appeared.
   - Wrapper was stopped after approximately three minutes.
   - Log/meta: [/tmp/...retry/](/tmp/glm-lane-501/pascard-s02-baselines-20260813-retry-20260813-215423/)
   - Exit: not recorded because the hung wrapper was stopped.

Review prep exited `0`; embedded `make test-pascard` exited `2`. [Review dossier](</Users/angerman/Projects/zw3rk/cabol-pascard-s02-baselines-20260813/.luna-wo/review-prep-20260813T/pascard-s02-baselines-review.md>)

Measurements from three clean serial runs:

- FC03: pretty `51149`, compact `34613`, map `19243`, raw Flat `636`, double-CBOR `642`.
- FC05: fingerprint `684e6ad27d32cb264bc930c8106b19fe`, `Residual`, sizes `59992/38262/22932`, raw Flat `833`, SHA `affd6e7116da1aa7a68736c87de47ce01ecfcd9c844b0546c7be6bb61ff07b0c`.
- FC05 Claim: `20574809/82445`.
- FC05 Cancel: `13424066/53194`.
- PluC: `0.2.0`.
- Validated Flat unavailable, exactly:
  `pluc flat validation failed (exit 1): Parse error: Extra data after program`
- Claim/Cancel accept and reject outcomes were stable.

Cap math:

- FC03 raw: old margin `620−561=59`; new minimum `636+59=695`.
- FC03 double-CBOR: old margin `625−567=58`; new minimum `642+58=700`.
- Approved strict common cap: `<700`.
- FC05 Claim CPU: old margin `683006`; new minimum `21257815`; approved cap `<21_300_000`.
- FC05 Claim memory: old margin `1682`; new minimum `84127`; approved cap `<85_000`.

Source-map evidence:

- 450 named segments.
- 139 unique names.
- 91 public `a4g_…`.
- 6 raw-private: `a4g0,a4g2,a4g4,a4g6,a4g7,a4g8`.
- 16 gate-private: `a0–a9,a17–a22`.
- 26 reviewed other names.
- Four retired ScriptContext-shape mappings absent.
- All 11 semantic sites/spans present.
- Required mutation controls were not added because GLM produced no implementation.

Independent gates:

| Command | Exit |
|---|---:|
| `timeout 1200 nix develop -c make test-pascard` | 2 |
| `timeout 1200 nix develop -c make examples-pascard` | 0 |
| `timeout 1200 nix develop -c make test-family-portfolio` | 0 |
| `timeout 1200 nix develop -c make test-family-native-identity` | 0 |
| `git diff --check ec69dc4b1..HEAD` | 0 |

First test blocker: unchanged FC05 still expects the old fingerprint and fails at `test_recovery_vault_v2.ml:301`. The unchanged FC03 envelope is also stale.

Residual dirt is limited to preserved manager evidence:

```text
?? .glm-wo/
?? .luna-wo/
```

No source, compiler, evaluator, backend, example, Makefile, or tracked test changes exist. No push was performed. No P0/P1, parity, public-cell, validated-Flat, deployment, or family-completion claim is made.
