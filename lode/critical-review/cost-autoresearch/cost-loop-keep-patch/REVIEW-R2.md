verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)
round: 2 (narrow)
author: controller (claude-opus-5-5)
scope: git diff fd68a3985 e0ec5ad9a -- scripts/cost/loop.py scripts/test/cost/test_loop.py USAGE.md
context: git diff 6a81f331c e0ec5ad9a -- the same three files

Findings

1. **P1 — Restore can delete or overwrite files outside `--into`.**
   `scripts/cost/loop.py:1163-1165` joins a lexically valid deletion to
   `root`, then follows intermediate symbolic links in `is_file()` and
   `unlink()`. A manifest deletion `escape/victim`, with an untracked
   `escape` directory symlink in the destination, deleted the external
   victim. Both the helper and an actual `loop.py restore` subprocess
   reproduced this; the CLI returned **0**. Its clean-baseline check at
   `scripts/cost/loop.py:3094` deliberately ignores untracked entries.
   Absolute and `..` deletion strings were skipped, but that does not
   contain traversal through a parent link.

   Independently, extraction at `scripts/cost/loop.py:1159` overwrites
   existing regular files in place. With a destination tracked file
   hardlinked to an external file holding the baseline bytes, Git status
   was clean and restore returned **0**, changing the external file to
   the worker's bytes. The data filter checks paths, not inode aliases.
   An ordinary baseline symlink `alias -> tracked.txt` replaced by a
   worker regular file also restores incorrectly: extraction follows the
   internal link, corrupts `tracked.txt`, and leaves `alias` a symlink.
   Evidence: `results.json` keys `deletion_escape_helper`,
   `deletion_escape_cli`, `hardlink_escape`, `symlink_to_file`.

2. **P1 — An output ancestor symlink still redirects saving into the slot.**
   `scripts/cost/loop.py:1103-1104` uses a pathname to create/open `work`.
   `O_NOFOLLOW` protects its final component and the subsequent `patches`
   open, but not ancestors of `work`. A real `run_one` probe used
   `<root>/output/work`. After setup, the worker renamed `output` and
   replaced it with a link to `slot/src`. Saving then created
   `slot/src/work/patches/ancestor.<id>.tar` and recorded a successful
   archive. That new file was absent from the row's already-recorded
   diff. The known refusal remained, but the save operation changed the
   slot. The immediate `<work>/patches` symlink from round 1 is fixed;
   the output trust boundary is not fully fixed.
   Evidence: `ancestor-run-one.json`; also `results.json:output_ancestor`.

3. **P2 — The data filter changes modes and rejects saved symlinks.**
   `scripts/cost/loop.py:1126-1132` saves permission bits and arbitrary
   symlink text, but `scripts/cost/loop.py:1159` cannot faithfully restore
   them with the unmodified `data` filter. Real round trips changed
   **0444, 0664 and 0666 to 0644**. A saved link to `/dev/zero` raised
   `AbsoluteLinkError`; a saved relative link `../outside` raised
   `LinkOutsideDestinationError`. Dangling external links have the same
   incompatibility. Saving those link strings is safe and succeeds;
   restoring the link itself need not read or write its target. These
   are regressions from the demonstrated round-1 symlink behavior and
   contradict the tree/mode/link contract and `USAGE.md:818`.
   Evidence: `results.json:modes`, `external_links`;
   `extra-results.json:relative_external_link`.

4. **P2 — File/directory replacements are not restorable.**
   `scripts/cost/loop.py:1011-1012` and `:1021-1022` mark the relevant
   ordinary type changes as skipped, while `:1159-1165` extracts before
   processing deletions and never removes conflicting directories.
   Replacing a baseline file `node` with `node/new` produced a successful
   archive but restore raised `NotADirectoryError`. Replacing baseline
   `node/old` with a regular file `node` raised `IsADirectoryError`.
   Both probes used the real `diff_paths` list and a fresh checkout at
   the baseline. These are normal worker tree changes, not special-file
   or nested-checkout cases.
   Evidence: `results.json:file_to_dir`, `dir_to_file`.

5. **P2 — In-place changes during reading silently produce mixed content.**
   `scripts/cost/loop.py:1026-1030` checks inode identity before reading;
   `:1033-1041` never checks the file version again. In a controlled
   read-seam probe, a real **2 MiB** file initially contained only `A`.
   After its first 1 MiB read, the same inode was rewritten entirely to
   `B`. Saving succeeded with 1 MiB of `A` followed by 1 MiB of `B`,
   matching neither the initial nor final file, and with no skipped-path
   or error record. A pre-open inode replacement is correctly skipped,
   and growth is correctly capped; neither covers this in-place change.
   Evidence: `results.json:changing`; contrast `growing` and
   `extra-results.json:swapped_inode`.

6. **P2 — The archive phase does not enforce the deadline within a path
   or during output.** `scripts/cost/loop.py:1085-1089` checks only before
   each path. The read loop at `:1033-1041` and the output operations at
   `:1103-1132` receive/check no deadline. With one real four-byte file,
   a **0.1 s** remaining deadline and a controlled **0.3 s** first-read
   delay, saving continued through its EOF read and tar creation and
   returned success **0.221 s after the deadline**. A slow final path
   has no later path check. This is distinct from the now-fixed loss of
   archive error/diff/refusal fields when the caller emits a budget row.
   Evidence: `results.json:read_deadline`.

Exact change list required for acceptance

1. Contain every restore deletion and write beneath the opened
   destination. Do not traverse destination parent symlinks or truncate
   existing destination symlink/hardlink targets. Replace regular-file
   directory entries safely, so restoring a worker file cannot mutate
   another path's inode. Cover the helper and the public CLI.
2. Anchor archive output to a trusted directory established before the
   worker can redirect its ancestry. Reject redirected output without
   creating directories/files in the slot. Retain the working final
   directory/file symlink protections.
3. Restore saved symlink text, including absolute and escaping/dangling
   targets, as link entries without following them during any other
   operation. Preserve the saved regular-file permission bits. Retain
   traversal/device rejection; simply removing the extraction filter
   does not satisfy containment.
4. Encode and restore ordinary file/directory replacements, removing
   conflicts in a safe order. Restore both demonstrated transition
   directions to the worker's complete leaf tree instead of skipping
   them or failing extraction.
5. Detect files modified during capture and record a skipped path or an
   archive error instead of reporting mixed bytes as a saved file.
   Preserve the aggregate content cap and pre-read size rejection.
6. Carry/check the remaining deadline through content reads and tar
   output. Stop archive work and record its timeout when exhausted;
   preserve the current known refusal and budget-row state. Align the
   helper/usage claims with the resulting bounded behavior.
7. Add focused regressions for findings 1-6 and an integrated `run_one`
   deadline/error-row regression. The latter must fail when caller state
   forwarding is removed; the current direct `exhausted_row` test does
   not. Include full content/type/mode/link/deletion comparisons. Do not
   change the loop's decisions or fix the unrelated timing backlog as
   part of these requirements.

What was checked

- Initial HEAD was `70d8aad2231e523a914bd53ee0c173b7f86cf971`, with a clean
  checkout. Its implementation is `e0ec5ad9a`; the intervening commit
  adds only the round-1 dossier. Reviewed exactly the requested fix diff
  and net context diff, plus their existing callers/deadline helpers.
  Python **3.12.10**; Git **2.49.0**.
- Round-1 findings were rechecked against the new API:

  | Round-1 finding | Round-2 result |
  | --- | --- |
  | 1: clean filter/fsmonitor execution | Resolved for saving. Real repository and linked-worktree configurations installed clean/smudge, fsmonitor, diff and textconv marker commands; saving executed none and preserved tree/index bytes. The helper runs no Git. Existing diff discovery is unchanged and was kept outside this save-only probe. |
  | 2: unbounded capture/cap | Resolved for content. At the production 20 MiB limit, oversized tracked-only and untracked files each failed with **zero content bytes read**, no archive. Aggregate two-file capture failed before reading the over-budget second file. A growing file stopped at **20,971,521 bytes**, the limit plus one sentinel byte, with no archive. |
  | 3: config-dependent patch applicability | Resolved as a Git-format issue. Under repository and linked-worktree `diff.noprefix`, color, filter and textconv settings, the plain archive restored equal bytes/types/modes, including CRLF, without executing marker commands. Restore's independent defects are findings 1, 3 and 4 above. |
  | 4: output symlink | Immediate `patches` symlink and a planted final output-file symlink are refused without touching the slot, including the real `run_one` case. Ancestor redirection remains: finding 2. |
  | 5: OSError disposition | Resolved for the tested failure. A real non-directory `patches` entry yields one discard row with the known refusal and `worker_archive.error=NotADirectoryError`, without raising or changing to `error`. A `LoopError` control also preserves disposition. |
  | 6: deadline row loses state | Resolved for the reported fields. Actual monotonic expiry at the save boundary retained the archive timeout, diff and refused paths, known refusal reason, and exactly one terminal row. Intra-file/output deadline handling remains finding 6; the integrated regression is missing. |

- A mixed real repository covered worker commits, staged/unstaged edits
  and additions, binary edits/new files, changed/new internal symlinks,
  deletion, executable mode, ignored content, spaces, newline, tab,
  leading dash, Unicode, a 220-character filename, and two 150-character
  path components. Restored leaf snapshots matched exactly, including
  permission bits and link text, excluding the intentionally ignored
  object. Saving preserved the original leaf snapshot and index bytes.
  The first mixed probe attempted a non-UTF-8 filename, which this host
  rejected with `OSError(92)` during fixture creation. The valid-name
  rerun passed; no invalid-byte filename coverage is claimed.
- Source containment probes skipped absolute paths, `..`, empty/dot
  components, parent symlinks and a real FIFO. Links to a **1 GiB sparse
  external file**, `/dev/zero`, and a missing target saved just their
  text in a **10,240-byte tar**, without changing the slot. Replacing a
  parent directory with an outside symlink after its fd was opened
  still read the pinned inside file. Replacing the leaf inode before
  open was marked skipped. A device-entry branch was tested using the
  real `/dev/null` stat at the stat seam, with reads forbidden; no real
  device was created inside the slot and that limitation is explicit.
- Malicious tar traversal and device entries were rejected by the data
  filter with the external marker unchanged. An absolute tar name was
  normalized inside the destination and did not change its external
  target. Those passing checks do not protect the separate deletion and
  pre-existing-hardlink paths in finding 1.
- The net code diff preserves the existing repository/refusal checks
  before the save call, adds no post-worker environment loading, and
  retains the decision branches and slot operations. The intentional
  budget-row additions preserve known diff/refusal/archive information.
  Apart from those fields, the archive, and the new restore command,
  there is no deliberate decision/refusal-order change. The reproduced
  output write and archive deadline overrun are the unintended slot/time
  effects described above. Integration probes use real repositories and
  Git, with the existing fake build/measure/guard harness; they establish
  harness behavior, not compiler/evaluator correctness.
- Ran exactly the requested suite (with output also captured by `tee`):

  ```text
  PYTHONDONTWRITEBYTECODE=1 python3 -B -m unittest discover -s scripts/test/cost -p test_loop.py
  Ran 166 tests in 257.144s
  OK
  ```

- Neither controller-reported timing failure reproduced in that run.
  Also ran:

  ```text
  PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=scripts/test/cost python3 -B -m unittest test_loop.BudgetDeadlineTest
  Ran 11 tests in 14.279s
  OK
  ```

  Both named tests are unchanged by the reviewed diff. The setup-gap
  test runs before the archive call, so archive behavior cannot explain
  that failure. The Git-budget test requires an entire attempt to keep
  within three wall-clock seconds; any added work, including saving,
  consumes some of that allowance. The reported loaded-host failures
  alone do not establish a semantic regression here. No artificial host
  load was imposed, and the controller's 714-second conditions were not
  reproduced. The independently demonstrated archive deadline defect
  above is separate from those timing-sensitive assertions.
- In-memory mutations ran all **12 WorkerArchiveTest tests** each:
  removing the save call caused **4 errors** from missing archives/error
  fields; omitting regular-file payloads caused **3 assertion failures**;
  removing the pre-read size check caused **1 assertion failure** in the
  no-read regression. Removing `state` forwarding from production calls
  to `exhausted_row` still passed **12/12**. These mutations edited no
  source file. The evidence supports discrimination for several shipped
  checks and identifies the remaining budget-state test gap.
- All persistent probes, scratch repositories, archives and logs are in:

  ```text
  /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cost-loop-patch-r2-probes/
  ```

  Commands used `PYTHONDONTWRITEBYTECODE=1 python3 -B` with
  `r2_probes.py`, `extra_probes.py`, `ancestor_run_one.py`, and
  `mutation_probes.py` (arguments `remove-save-call`, `omit-file-content`,
  `remove-size-precheck`, `lose-budget-state`). Evidence is in
  `results.json`, `extra-results.json`, `ancestor-run-one.json`,
  `suite.log`, `budget-class.log` and the named mutation JSON/log pairs.
  The controlled race/I/O-delay and device-stat probes are explicitly
  seam injections; the filesystem objects and production helpers remain
  real. No natural occurrence of those races is claimed.
- No dune, lake or compiler build was run. No implementation, test or
  usage file was modified; no commit was made. Only this dossier and the
  permitted round-2 probe directory were changed.
