FAIL

Blockers:

- [Checker line 775](/Users/angerman/Projects/zw3rk/cabol-sample-parity-matrix-20260811/scripts/test/family/check_language_sample_parity.py:775) restricts `test_only_command.argv` only when `argv[0] == "make"`. Non-`make` commands have no rejection path. An in-memory mutation to `["arbitrary-command", "--fabricate-evidence"]` passed validation. This leaves the prohibited arbitrary-command/compile-only/test-only evidence loophole open.
- [Vector validation line 311](/Users/angerman/Projects/zw3rk/cabol-sample-parity-matrix-20260811/scripts/test/family/check_language_sample_parity.py:311) checks path and digest uniqueness only within one sample. It never requires each canonical vector to use the same path and SHA-256 across all four languages. Divergent language-specific vectors could pass.
- The all-green self-test changes only `state` ([line 1503](/Users/angerman/Projects/zw3rk/cabol-sample-parity-matrix-20260811/scripts/test/family/check_language_sample_parity.py:1503)) and leaves all RED gaps. The renderer therefore emits `Gap codes:` under a GREEN heading, while the assertion only rejects the empty text `Gap codes: .` ([line 1510](/Users/angerman/Projects/zw3rk/cabol-sample-parity-matrix-20260811/scripts/test/family/check_language_sample_parity.py:1510)).

Verified evidence:

- Exact six-path ACL; ignored entries are only `_build/` and `dune-project`. No pycache, trailers, or whitespace errors remain.
- Base equals `HEAD` and passes the ancestor check.
- Inventory is truthfully RED: 16 `test-only`, zero `example`, and zero located diagnostic claims.
- Independent census is exactly `47/22/17/19 = 105`; supplemental sources and omissions use equality checks.
- Generated Markdown is byte-identical. Duplicate JSON keys fail with exit 2. Python AST and shell syntax checks pass.
- Runner repairs for one build, exact `--no-build` routes, bounded private capture, TERM→KILL cleanup, exact streams/artifacts, before/after byte checks, and twice-run determinism are present.
- No build, generation, or live public CLI probe was run during this review.
