# WO-B-ID — generator-identity keep/diff/baseline-reconstruction tooling

Incorporates `WORK-ORDER-COMMON.md` (all ten terms).

- **Task ID:** B-ID. **Objective:** upgrade
  `scripts/test_blaster_generator_identity.py` so Wave E can reconstruct,
  retain, and diff generated-project trees: a keep/retain mode, a
  baseline-reconstruction mode over an isolated checkout, and a file-level
  diff report — with unit tests that need no `cabol` binary and no Lake.
- **Base commit:** the campaign dispatch base recorded in `ledger.json`
  (code-identical to the plan-verified `bbb008a4a`).
- **Worktree:** `~/Projects/zw3rk/cabol-blaster-bid-20260930`
- **Branch:** `blaster/bid-20260930`
- **Allowed writes:** `scripts/test_blaster_generator_identity.py`, new
  `scripts/test_blaster_generator_identity_unit.py`
- **Forbidden:** everything else (notably `Makefile`, `src/`, the 24 expected
  hashes in `test/blaster_generator_identity.sha256`, all evidence files).
- **Prerequisites / dependents:** after the first four Wave-B lanes integrate /
  Wave E baseline reconstruction + B4 repin; B-FAST may aggregate your unit
  tests.
- **Known defect:** the script generates each project inside a
  `tempfile.TemporaryDirectory` (~line 93) destroyed immediately after the
  digest is computed (~line 117); on mismatch the report (~169–177) prints
  hashes with no tree to diff; there is no keep/baseline/diff mode.
- **Required behavior (frozen interface additions):**
  1. `--keep DIR` (or `--retain`): retain every generated tree under DIR as
     `<label>/` instead of deleting it; identity check semantics unchanged
     when not requested.
  2. `--baseline-reconstruct REV --baseline-out DIR`: given a source
     revision, orchestrate reconstruction ONLY through printed instructions
     plus digest verification of user/controller-provided trees — the script
     itself must NOT run `git worktree`/`git checkout` (controller does that);
     it verifies each provided tree against the committed expected hashes and
     reports per-label match/mismatch (exit non-zero on any mismatch).
  3. `--diff TREE_A TREE_B --out REPORT`: file-level unified diff of two
     generated project trees (path-sorted, headers with the two tree roots),
     plus a summary section listing added/removed/changed files; deterministic
     output. (Implementation may shell out to `diff -ruN` if available, else
     pure-python difflib — hermetic either way.)
  4. Existing behavior (default run, `--emit`, `--jobs`) unchanged.
- **Failing tests (new `scripts/test_blaster_generator_identity_unit.py`,
  no cabol binary, no Lake, no nix):** keep-mode retains a synthetic tree and
  skips deletion; baseline-verify flags a tampered synthetic tree (negative)
  and passes an intact one (positive); diff-mode output is deterministic and
  names added/removed/changed files on synthetic trees; tree-digest helper
  behavior on synthetic trees (label stability, path sorting).
- **Bounded verification commands (exact):**
  - `python3 scripts/test_blaster_generator_identity_unit.py` (red→green)
  - `python3 -m py_compile scripts/test_blaster_generator_identity.py`
  - `bash -n` n/a (python only); `timeout 300 python3
    scripts/test_blaster_generator_identity_unit.py` determinism re-run.
  - Do NOT run the real 24-project generation (needs the cabol build;
    controller schedules it in Wave E).
- **Non-goals:** no repinning of `test/blaster_generator_identity.sha256`, no
  changes to the generator itself, no Makefile/CI edits, no Lake.
