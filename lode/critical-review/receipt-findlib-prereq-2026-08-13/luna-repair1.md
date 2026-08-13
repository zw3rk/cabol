Implemented and committed the focused repair.

- Base: `ef925b7c`
- Candidate: `e131904b`
- Tip: `f4ea50f1` — `Harden installed findlib link regression`
- No push performed.

Changes are limited to the allowed paths. The repair script now uses a private source copy, validates the 590-byte fixture, isolates consumer lookup paths, rejects non-prefix resolution, tests fake ambient META, and verifies the controlled broken-META link failure.

Verification:

- `timeout 1200 nix develop -c make test-common-findlib-link` — exit 0
- `timeout 1200 nix develop -c make test-backend` in clean worktree — exit 2 because `dune-project` is absent
- Same backend command in private fixture-backed checkout — exit 0
- `timeout 120 bash -n ...` — exit 0
- `git diff --check ef925b7c..HEAD` — exit 0
- ACL and attribution scans — exit 0

Complete repair diff: [test_common_findlib_link.sh](/Users/angerman/Projects/zw3rk/cabol-receipt-findlib-prereq-20260813/scripts/test/family/test_common_findlib_link.sh)

Residual dirt is unchanged coordinator material:

- `.luna-wo/REPAIR-1.md`
- `.luna-wo/WORK-ORDER.md`
