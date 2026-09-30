# Defect-remediation r1 revise round — focused confirmation of three corrected sites

**VERDICT: ACCEPT**

- **Scope:** exactly the three corrections the revise round was dispatched for,
  verified on the CURRENT bytes against the pinned review-dossier prescriptions:
  1. WO-G finding 1 (commit `c95fb502a8`) — `scripts/rebuild_blaster_universal_lift.sh:305`.
  2. WO-A finding 1 (commit `949170c257`) — inner comment above the
     `share_forced_builtins` profitability test, `src/uplc/optimize.ml`.
  3. WO-F findings 1–2 (commit `4e4088781f`) — DEF-F-05 regression tests in
     `test/test_batch_cli.ml` + DEF-F-07 recorded justification.
- **Reviewer identity:** model **GLM-5.3**
  (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  max — review provider per the user's 2026-09-28 direction (fourth
  substitution, CLAUDE.md); date 2026-09-29. Reviewer is not the author of
  any of the three correction commits (workers: GLM-5.3-Flash lanes per the
  dispatch record).
- **Method:** read-only git. `git show <sha>` for each correction commit;
  current-bytes checks via `git show HEAD:<path>` plus working-tree↔HEAD
  identity via `git diff --name-only HEAD -- <files>`; ancestry via
  `git merge-base --is-ancestor`. No dune build/make/test executed (prohibited
  by the ask); commit-message gate claims are worker claims, not re-run here.

## Site 1 — WO-G, DEF-G-11 sub-item (`rebuild_blaster_universal_lift.sh`)

- **Dossier prescription** (`wo-g-scripts-blaster/REVIEW.md`, finding 1):
  "apply the prescribed `mapfile -d '' -t arr < <(runner_env)` +
  `env "${arr[@]}"` form" replacing `env $(runner_env | xargs -0)`.
- **Commit check:** `git show c95fb502a8 --stat` → 1 file,
  `scripts/rebuild_blaster_universal_lift.sh`, 2 insertions(+), 1 deletion(-).
  The full diff is exactly:
  ```
  -  env $(runner_env | xargs -0) \
  +  mapfile -d '' -t arr < <(runner_env)
  +  env "${arr[@]}" \
  ```
  at the `set +e` block above the `CabolBlaster.UniversalLift` run. Nothing
  unrelated in the commit (no other files, no other hunks).
- **Current bytes:** `git show HEAD:scripts/rebuild_blaster_universal_lift.sh`
  (sed 295–315) shows `mapfile -d '' -t arr < <(runner_env)` /
  `env "${arr[@]}" \` at the site; `git diff --name-only HEAD -- <file>` →
  empty (working tree identical to HEAD). **PASS.**

## Site 2 — WO-A, DEF-A-10 residual comment (`src/uplc/optimize.ml`)

- **Dossier prescription** (`wo-a-uplc-glm-5.3-2026-09-28/REVIEW.md`,
  finding 1): "change the inline threshold restatement at :743 to
  `> 2 + w` (or delete the inline restatement …). Comment-only."
- **Commit check:** `git show 949170c257 --stat` → 1 file,
  `src/uplc/optimize.ml`, 1 insertion(+), 1 deletion(-). The single hunk:
  ```
  -    (* (count-1)*(w-1) > 3 — the Apply+Lambda+defn overhead is 2+w nodes,
  +    (* (count-1)*(w-1) > 2 + w — the Apply+Lambda+defn overhead is 2+w nodes,
  ```
  directly above the unchanged code line `(count - 1) * (w - 1) > 2 + w`.
  Comment-only on exactly that site; nothing else touched. **PASS.**
- **Current bytes:** `git show HEAD:src/uplc/optimize.ml` (sed 725–750) — the
  inner comment now reads `(count-1)*(w-1) > 2 + w`, matching the code line
  beneath it; the outer doc comment (corrected by the original DEF-A-10 fix)
  agrees. No `> 3` restatement remains at the site. Working tree identical
  to HEAD for the file. **PASS.**

## Site 3 — WO-F, findings 1–2 (DEF-F-05 tests; DEF-F-07 justification)

- **Dossier prescriptions** (`wo-f-cli-batch-lsp/REVIEW.md`, findings 1–2):
  a CLI case with `Unix.symlink "." cycle` inside the fixture then
  `batch . --output-dir out` must terminate and not duplicate outputs; a
  `chmod 000` unreadable subdir asserting `[BATCH-DIR-UNREADABLE]` with the
  platform/root skip pattern; and for DEF-F-07 "a unit-level test that drives
  blueprint_command's (or an extracted helper's) validation on a hand-built
  structurally-invalid UPLC program, or an honestly recorded justification."
- **Commit check:** `git show 4e4088781f --stat` → 4 files:
  `test/test_batch_cli.ml` (+95/−2), `test/test_negative.ml` (+41),
  `src/cabol.ml` (+11/−1), `USAGE.md` (+2/−2).
  - `test_batch_cli.ml`: adds `test_batch_symlink_cycle_terminates`
    (`Unix.symlink "." cycle` with EOPNOTSUPP/ENOSYS platform skip;
    `run_cli ~cwd:root ["batch"; "."; "--output-dir"; "out"]`; asserts exit 0,
    "Found 1 files to compile", `out/good.uplc` present, and
    `out_files out = ["good.uplc"]` — no duplicates) and
    `test_batch_unreadable_dir_warns` (root skip via `Unix.getuid () = 0`;
    `Unix.chmod locked 0o000` with `Fun.protect` restore; asserts exit 0,
    `BATCH-DIR-UNREADABLE` in output, readable `good.uplc` still compiled).
    Both registered in the suite. Also fixes the harness's `remove_tree` to
    unlink symlinks instead of descending (required so the cycle fixture
    cleans up without poisoning dune's workspace scan) — inside the test
    file, disclosed in the commit message.
  - `test/test_negative.ml`:
    `test_blueprint_validation_path_rejects_invalid_uplc` drives
    `Cabol_uplc.Structural_validator.validate_program_structure` on a
    hand-built `Λk. ghost_42` program (FreeVariable → SevError) and a
    warning-only `Λk. Error` control — the dossier's unit-level option.
  - `src/cabol.ml`: the DEF-F-07 recorded justification (why no CLI-level
    fail-before test exists: no legal source reaches the gate without a live
    codegen/optimizer bug; `blueprint_command` is not linkable from test
    stanzas), placed at the DEF-F-07 gate comment in `blueprint_command`.
  - `USAGE.md`: implements the same dossier's finding 3 (the packet Fix's
    leftover "--parallel" mention): option-list line deleted; the "enables
    concurrent compilation" claim replaced by the ROADMAP D-4 deferral
    pointer.
- **Footprint adjudication (recorded for the controller):** the confirmation
  ask's letter said the commit "must touch only the test file (plus any
  recorded-justification site the dossier named)". The footprint is that set
  plus `test/test_negative.ml` (the dossier finding-2 unit-test option) and
  `USAGE.md` (the dossier finding-3 correction). Every hunk in the commit
  maps one-to-one onto a finding in the WO-F REVIEW.md's own "Findings
  (exact corrections for the correction lane)" section — there is nothing
  unrelated to that dossier in the commit, and each addition implements its
  prescription exactly. Adjudicated: not a deviation from the dossier (the
  authoritative prescription per the ask); reported here in full so the
  footprint expansion vs the ask's phrasing is visible.
- **Current bytes:** `git show HEAD:test/test_batch_cli.ml` greps:
  `test_batch_symlink_cycle_terminates` (:365, registered :617–618),
  `test_batch_unreadable_dir_warns` (:400, registered :619–620),
  `Unix.symlink "." cycle` (:369), `BATCH-DIR-UNREADABLE` (:423, :425),
  "Found 1 files to compile" (:385). `git show HEAD:src/cabol.ml` (sed
  585–605) shows the recorded justification verbatim. Working tree identical
  to HEAD for all four files. **PASS.**

## Branch and isolation checks

- **Ancestry** (run against final HEAD after concurrent merges landed,
  see below): `git merge-base --is-ancestor <sha> HEAD` → rc=0 for
  `c95fb502a8`, `949170c257`, `4e4088781f` — all three sit on the current
  branch (`integration/corpus-idiomatic-translation-2026-09-17`).
- **Corpus/migration isolation:** the three revise-round commits touch only
  the files listed above (`git show --name-only --format=` per commit);
  grepping the union for `corpus-idiomatic|migration-ledger` → no matches.
  As extra diligence the four concurrent defect-r1 merge commits that landed
  during this review (`28538d13d` WO-H, `ec1ebac78` WO-I, `090d1dedd` WO-J,
  `c61890699` WO-K) were checked the same way → also clean. Those merges are
  outside this confirmation's three-lane scope and were not otherwise
  reviewed.
- **HEAD movement during review (recorded for honesty):** at review start
  HEAD was `4e4088781f`; concurrent controller merges of the four frontend
  WO lanes advanced HEAD to `c61890699` mid-review. All current-bytes,
  ancestry and hash checks above were taken at the final HEAD `c61890699`.

## Not run (and why)

- No `dune build` / `dune runtest` / test execution — prohibited by this
  ask's read-only law. The WO-F commit-message gate claims (`dune build -j 1`
  clean; `test_batch_cli.exe` 17/17, was 15/15 + 2 new; `test_negative.exe`
  68/68) and the WO-A claim (`dune build -j 1` → exit 0) are worker claims;
  the suite registration count I read (17 test entries + 1 suite header =
  18 `>::` occurrences in `test/test_batch_cli.ml` at HEAD) is consistent
  with the claimed 17/17.
- The WO-F commit-message fail-before narrative ("Found 32 files" ELOOP bound
  with the pin's `find_files` swapped in) was not re-executed; the fail-before
  mechanism is confirmed by reading the pin defect (no visited tracking, per
  the WO-F r1 dossier's DEF-F-05 citation, which this reviewer re-verified at
  the pin in that review round's record).

## Verdict rationale

All three corrected sites are exactly as their review dossiers prescribed,
verified both in the correction commits' diffs (each scoped, each unrelated to
anything outside its dossier) and in the current bytes at HEAD; all three
commits are ancestors of the current branch HEAD; no revise-round commit (nor,
incidentally, the concurrent merges) touches corpus-idiomatic or
migration-ledger paths. The only divergence from the confirmation ask's letter
is the WO-F commit's footprint containing two additional files, both of which
are named correction sites in the same WO-F dossier (finding 2's unit-test
option; finding 3's USAGE.md fix) and both implemented exactly as prescribed —
documented above rather than silently passed. **ACCEPT.**
