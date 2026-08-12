Implemented additive schema-v3 parity validation from exact base `5bf7e950`.

Changed only:

- [check_language_sample_parity.py](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a3-20260812/scripts/test/family/check_language_sample_parity.py)
- [language_sample_parity.json](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a3-20260812/test/family/language_sample_parity.json)

The shell wrapper and generated report remain unchanged.

Verification:

- Self-test: PASS — 104 negative, 4 positive, 37 process controls.
- Synthetic live path: 16 cells, 16 samples, 16 groups, 56 vectors, 224 opposite trials, 528 processes.
- Audit, generated report, portfolio, and native identity: exit 0.
- Direct completeness: exit 1, exactly 16 RED cells.
- Make completeness: exit 2, exactly 16 RED cells.
- Strict JSON, Python, Bash, and diff checks: PASS.

No commit or push was performed.
