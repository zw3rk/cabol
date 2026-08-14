# Karda no-table clean-room R2 rejection

Date: 2026-08-14

## Decision and claim boundary

The user approved a breaking language boundary: Karda is the restrained
APL/K/q/kdb-inspired array language. Public Karda must reject `TABLE`, `ROW`,
`SCHEMA`, table-form `THRESHOLD` / `CONSTRAINT` / `ASSERT`, and
`SUM(column)`. A possible future CardaSQL is a wholly separate language and
was not implemented here.

This R2 lane did **not** land that change. The candidate is rejected and must
not be integrated or cited as accepted product behavior. Controller HEAD still
contains the deprecated table dialect.

## Lane provenance

- Controller branch: `audit/2026-06-17-findings`
- Lane base and tip: `4a7f064eb2b333357708be23d4cbdbbf27a689e8`
- Worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-no-sql-20260814-r2`
- Branch: `family/karda-no-sql-20260814-r2`
- Lane commits: none
- Push or deployment: none

The lane used one manager and actual GLM for frontend edits. The controller and
manager did not replace GLM as the frontend implementer.

## Bounded attempts

Both permitted GLM attempts ran under 1,800-second outer timeouts. Both ended
with `Error: Turn was cancelled` after leaving uncommitted edits.

| Attempt | Trace | Work order | Bytes | SHA-256 |
|---|---|---|---:|---|
| 1 | `3c317b03-0c66-40af-87bf-ac3ff8777fc1` | `.glm-wo/WO-KARDA-NO-SQL-PUBLIC-BOUNDARY-20260814.md` | 6,927 | `41159dee1b6be4bef1b751fa1162c78ce02ea32aacf12bc7189671d1ee8d632e` |
| 2 | `4de82113-e492-49d4-92a6-1a51f9b963f7` | `.glm-wo/WO-KARDA-NO-SQL-REPAIR1-20260814.md` | 4,286 | `3ee3de9a802ec3ae0b5ed80471e307d30a0bf183e5f42ddbcf065a8fe954b4e5` |

The raw dispatcher logs remain at:

- `/tmp/cabol-karda-no-sql-glm-sync1.tYJ7lk/karda-no-sql-r2-sync1.log`
  (75 bytes, SHA-256
  `8d26bb24fedbb44a6daba07ee670a53ddfafe23029540280c2cb0719b3e817cd`)
- `/tmp/cabol-karda-no-sql-glm-sync2.J27NhQ/karda-no-sql-r2-repair1.log`
  (75 bytes, SHA-256
  `e07d58a71db3c813648a794845dab75dd10cbab767c8fdb2a145c31920be5447`)

## What the rejected candidate demonstrated

Manager checks on the final worktree state found:

- `timeout 300 nix develop -c dune runtest test/karda --force` — exit 0
- `timeout 1200 nix develop -c make test-karda` — exit 0
- `timeout 600 nix develop -c make examples-karda` — exit 0
- `git diff HEAD --check` — exit 0
- staged external consumer of the narrowed `Surface` API — compiled
- staged consumers of `Cabol_karda.Table`, `Surface.parse`, and the table-only
  `Array_core` entry point — failed to compile as intended
- attribution and ACL scans — passed

The worktree has no accepted commit. Its tracked diff is 848 insertions and
3,991 deletions across 23 paths, plus six untracked product files. Preserve it
as forensic evidence only.

## Blocking defects

1. The scanner does not report exact half-open spans for `SUM(column)`: padded
   forms extend beyond the closing parenthesis and long column names truncate
   inside the form. The new tests encode the incorrect spans.
2. The required durable installed-boundary test
   `test/karda/test_installed_table_boundary.sh` is absent although candidate
   documentation says it exists.
3. `karda_main.ml` still contains stale table-row/fold prose.
4. Private `Table` documentation says the module is not installed. Dune stages
   `table.ml`, a public-directory `.cmx`, and a `.private` CMI. External access
   is blocked, but the wording is false.
5. Neither bounded GLM attempt produced a reviewed commit. The lane law permits
   no manual frontend commit and no third dispatch in this lane.

The central architecture was not falsified. A smaller fresh lane can implement
the public fail-closed seam, exact spans, durable installed-boundary test, and
truthful docs without importing this rejected diff as product code.
