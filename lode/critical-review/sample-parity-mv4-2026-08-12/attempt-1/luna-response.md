Implemented M‑V4 within the ACL.

Changed:

- [checker]( /Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py)
- [schema manifest]( /Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/test/family/language_sample_parity.json)
- [generated report]( /Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/lode/language-family/SAMPLE-CONTRACT-PARITY.md)

Results:

- Schema v3 accepted; schema v2 explicitly rejected.
- Synthetic live fixture: 16/16 GREEN.
- Current repository: 0 example, 16 test-only, 0 absent; completeness RED.
- Audit: exit 0.
- Generated report: exit 0.
- Portfolio: exit 0, 13 tests.
- Native identity: exit 0, 4 tests.
- Direct completeness: exit 1, exactly 16 RED cells.
- Make completeness wrapper: exit 2.
- Self-test: exit 0, including live receipt, binding, fatal-exit, cap, timeout, and cleanup mutations.
- `py_compile`, `bash -n`, duplicate-key parse, and `git diff --check`: all passed.
- No symlinks, bytecode, attribution trailers, or untracked files remain.

No commit or push was made. Fresh independent review remains outstanding.
