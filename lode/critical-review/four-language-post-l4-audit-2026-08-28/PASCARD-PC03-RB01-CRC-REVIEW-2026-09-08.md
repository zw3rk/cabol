# GLM lane review dossier

- **cwd**: `/Users/angerman/Projects/zw3rk/cabol-pascard-pc03-rb01-crc-r1`
- **base**: `427b3de4a8db77446758b1b8653772cfc68aa7e6`
- **tip**: `d60b44451`
- **branch**: `family/pascard-pc03-rb01-crc-r1`
- **when**: 2026-09-07T22:42Z

## Commits
```
d60b44451 test(pascard): repin PC03 Pascard self CRC for RB-01 CMI rebuild
```

## Diffstat
```
 test/pascard/test_pc03_installed_api.ml | 9 +++++----
 1 file changed, 5 insertions(+), 4 deletions(-)
```

## Paths touched
```
test/pascard/test_pc03_installed_api.ml
```

## Working tree (src/test/examples)
```
```

## GLM log tail
```
Work order complete. Commit SHA: **`d60b44451cadc69980616b40ee423e32afa713bd`** on `family/pascard-pc03-rb01-crc-r1`, based exactly on `427b3de4a8db77446758b1b8653772cfc68aa7e6`.

**What changed** — only `test/pascard/test_pc03_installed_api.ml` (5 insertions, 4 deletions):
- `pascard_cmi_digest` repinned from `95c1d80b4041c905ab13b29a14de8008` to `b3c801c68f9a9409f13bbce1ac59d1c4`.
- Adjacent comment extended to state the Pascard self CRC also moves when an approved wrapped backend unit addition changes imported backend CRCs (Lower and Surface_bridge pin commentary preserved).
- The Lower and Surface_bridge digest pins, all source clients, negative probes, and assertions are untouched; no other path was edited.

**Verification outcomes:**
- `nix develop -c timeout 600 dune build @install` — exit 0 (menhir shift/reduce warnings are pre-existing).
- `dune exec test/pascard/test_pc03_installed_api.exe -- -runner sequential` — **Ran 3 tests, OK**, exit 0. The digest assertion passed, so the observed installed CRC equals the supplied exact value; the stop condition never triggered.
- `git diff --check 427b3de4a..HEAD` — clean, exit 0.
- Commit message `test(pascard): repin PC03 Pascard self CRC for RB-01 CMI rebuild` with no attribution trailer; not pushed.
```

## Verification (`nix develop -c timeout 1200 make test-pascard`)
```
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
.....
Ran: 5 tests in: 0.12 seconds.
OK
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
..............
Ran: 14 tests in: 1.73 seconds.
OK
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 5 substitutions
```
exit=0

## Middle-manager review

- [x] ACL: the exact base-to-tip diff changes only
  `test/pascard/test_pc03_installed_api.ml`.
- [x] Assertion strength: only the exact approved dependency CRC and its
  explanation changed. Lower and Surface_bridge pins, the installed source
  client, the negative exhaustive matcher, and all assertions are unchanged.
- [x] Commit: one atomic commit, no attribution trailer, no push.
- [x] Focused evidence: `dune build @install` passed; PC03 passed 3/3;
  `git diff --check` passed.
- [x] Full manager evidence: `nix develop -c timeout 1200 make test-pascard`
  passed with exit 0.
- [x] Worktree is clean at exact
  `d60b44451cadc69980616b40ee423e32afa713bd`.

## Dispatch boundary evidence

Two initial bounded starts failed immediately before dispatch metadata or a
GLM log existed. A real `/bin/ps` read observed the timeout process still in
the wrapper group and the skill rejected it with `pipeline_pgid equals wrapper
pgid`. No GLM child started or survived; these are launcher starts, not
implementation attempts.

The successful 300-second dispatch sourced the same unmodified on-disk
`glm-bounded-sync.sh`. A shell-local override added a 100 ms delay before each
real `ps -o pgid=` read to allow GNU timeout's asynchronous `setpgid` to
complete. It did not synthesize a PID/PGID or relax an assertion. The original
checks then required the timeout PID to be the process-group leader and its
group to differ from the wrapper before the same shell called
`glm_bounded_wait`. The dispatch completed normally with exit 0 and the group
was reaped.

## Verdict

**PASS.** Replay the single commit `d60b44451` after controller base
`427b3de4a`. No residual remains in this mechanical compatibility correction.
