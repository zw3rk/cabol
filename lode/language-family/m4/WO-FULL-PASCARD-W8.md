# WO PasCard W8 — combined SC residual + audit corpus growth

**Lane:** pascard · ACL: `src/pascard` `test/pascard` `examples/pascard` · `make test-pascard`

## Deliverable

### 1. Combined residual C01 axes (redeemer ∧ deadline)

`residual_c01_redeemer_and_deadline` / compile / eval:

- Same SC Data walk as W6+W7: require redeemer==0 **and** teaching `500 < deadline`.
- Tests via `evaluate_validator_with_data`:
  - accept fixture → unit
  - reject redeemer fixture → Failure
  - reject deadline fixture → Failure
- Same residual program for all three (anti-theater).

### 2. Audit corpus growth (PASC-6)

- Expand negative/fuzz or parse-error corpus if under dossier bar; ensure freeze doc in test/pascard or examples mentions residual SC field tests by name.
- Prefer adding OUnit cases that read freeze candidate path if file exists under ACL.

### 3. Honesty

Commit `pascard(W8): …`; no Co-authored-by; no goal-complete; no status `done` for full PASC-3.

## Verify

`make test-pascard`
