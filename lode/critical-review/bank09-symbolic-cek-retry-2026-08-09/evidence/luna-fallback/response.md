PARTIAL/FAIL — implementation qualified, but commit was blocked by sandbox permissions.

Added:

- [run_descendant_rss_timeout.py](/Users/angerman/Projects/zw3rk/cabol-w10r-resource-wrapper/scripts/run_descendant_rss_timeout.py)
- [test_run_descendant_rss_timeout.sh](/Users/angerman/Projects/zw3rk/cabol-w10r-resource-wrapper/scripts/test_run_descendant_rss_timeout.sh)
- [fixture_descendant_tree.py](/Users/angerman/Projects/zw3rk/cabol-w10r-resource-wrapper/scripts/fixture_descendant_tree.py)

Verification passed:

- Red phase: absent/rejected wrapper failed.
- Syntax checks passed.
- Full outer-bounded test passed in 9.811s.
- Escaped PGID and injected-failure cases repeated twice.
- Timeout: exit 124; escaped PIDs 1117/1126; zero survivors.
- Injected failure: exit 126; escaped PIDs 1740/1751; zero survivors.
- RSS, command failure, malformed executable, ledger failure, schema, identity-reuse, and PGID checks passed.
- Diff, attribution, prohibited-command, and allowed-path scans passed.

Commit could not be created because Git attempted to write:

`/Users/angerman/Projects/zw3rk/cabol/.git/worktrees/cabol-w10r-resource-wrapper/index.lock`

That path is read-only in this environment. No files were staged or committed.
