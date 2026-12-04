WORKTREE ONLY: /Users/angerman/Projects/zw3rk/cabol-m2
NEVER: find /, leave worktree
MAX TOOLS: 15 then STOP
No push. No Co-authored-by.

TASK: Class A identity report — for each of these contracts, compile twice (normal and CABOL_LEGACY_COMPILE=1) and compare UPLC text:

1. test/contracts/always_accept.cabol
2. test/contracts/arithmetic_check.cabol
3. examples/nft-minting-example.cabol
4. test/contracts/assert_test.cabol
5. test/contracts/always_accept.cabol with --source-map if supported (optional row)

Commands use: dune exec cabol -- compile FILE -o /tmp/...
Write results table to: lode/language-family/m2/glm-wave2/CLASS-A-REPORT.md
Columns: file, backend_ok, legacy_ok, uplc_identical, notes
Commit the report. Stop.
