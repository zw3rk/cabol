# PasCard public five-output alias preflight R1 — bounded GLM review

Date: 2026-09-08 KST

## Verdict

**FAIL / incomplete GLM partial. Do not replay or merge any range.**

The committed RED matrix is useful and independently reproduces the bug. The
uncommitted production candidate makes the alias assertions pass, but its
focused test executable still exits 1 because six symlink cases fail during
test cleanup. It also does not turn every filesystem resolution error into a
controlled CLI error. There is no GREEN commit, the worktree is deliberately
dirty with the exact GLM-produced candidate, and the authorized one-run limit
has been reached.

## Inputs and isolation

- Source report:
  `lode/critical-review/four-language-post-l4-audit-2026-08-28/INTEGRATION-CLEARED-REVIEW-PARTIAL-ALIAS-2026-09-08.md`
- Preserved reproduction:
  `/private/tmp/cabol-completion-20260908/integration-cleared-alias-probes/results.json`
- Work order:
  `/private/tmp/WO-PASCARD-PUBLIC-PROFILE-ALIAS-R1-2026-09-08.md`
- Work-order SHA-256:
  `d4fa5c6a4e2fe8c05ca7fba97e8b034fe8ebb847157d0460b441b718baca4128`
- Isolated worktree:
  `/Users/angerman/Projects/zw3rk/cabol-pascard-public-alias-r1`
- Branch: `family/pascard-public-alias-r1`
- Exact source base:
  `3df505f05e73e1947c3edc990a201f41c7381ebe`
- Reference implementation inspected read-only:
  `src/karda/karda_main.ml` (`stat_for_identity`,
  `same_file_identity`, `publication_identity`, `paths_alias`, and
  `reject_public_profile_aliases`).

No controller file, bounds work, B05 work, protected fixture, golden, map,
coverage file, CLI schema, or public OCaml interface was changed.

## GLM dispatch and reaping

One real bounded GLM dispatch ran in the isolated worktree with a 600-second
wall timeout. Start and wait occurred in the same shell. A delayed real
`/bin/ps` read confirmed:

- timeout PID/PGID: `44553/44553`
- shell child: PID `44557`, PGID `44553`
- ZCode child: PID `44574`, PGID `44553`
- node child: PID `45725`, PGID `44553`
- wrapper PGID: `44537` (different from the bounded child group)

The dispatch start exited 0. The bounded dispatch exited 124. Its 75-byte log
contains:

```text
Error: Turn was cancelled. (traceId: 17f4c69b-ddaf-42b0-a5b1-9dfb5dc155b8)
```

Log:
`/private/tmp/glm-pascard-public-alias-r1-20260908/pascard-public-alias-r1.log`

Log SHA-256:
`c7a02bf87a91cb7b9b59f54ddb402150499a2b03a2386b1555f590af4d3c8a98`

Final real `ps` checks found none of PIDs 44553, 44557, 44574, or 45725.
The bounded process tree is fully reaped. No second run was attempted.

## Preserved state

GLM committed the RED tests:

- commit: `3fe3642ce61e8c8716cd9f012560c05f0292765b`
- tree: `8e646addc5cdb44ede37a0a950f365e42c655703`
- parent: `3df505f05e73e1947c3edc990a201f41c7381ebe`
- subject: `test(pascard): RED public profile alias preflight matrix`
- committed paths:
  - `test/pascard/dune` (+16)
  - `test/pascard/test_public_profile_alias.ml` (+319)

The committed test matrix has 62 installed-CLI cases: all 15 unordered role
pairs across exact, dot-segment, symlink, and hard-link aliases (60 cases),
one malformed-source precedence case, and one distinct-path positive.

GLM left one uncommitted production candidate:

- `src/pascard/pascard_main.ml` (+77/-1)
- candidate source SHA-256:
  `37c3cdad105abb030e17bb4e34f490077f9fba0764872da7d7e5ba936cdaa6b2`

The committed test source SHA-256 is
`df87ad73b12fea96f60f4ada8827699109c6e846b6b92df5f1de7a8be6789c09`;
the committed Dune file SHA-256 is
`6e03bb92e304135e7f95f9b7370409ad36d2162ea4750dda21f3b0b330a44dfb`.
Current exact status is:

```text
 M src/pascard/pascard_main.ml
```

The manager made no FE edits and did not commit this candidate.

Preserved patches:

- Full base-to-working-tree partial:
  `/private/tmp/glm-pascard-public-alias-r1-20260908/pascard-public-alias-r1-partial.patch`
  SHA-256
  `4cecbd4e8b2c271d95f55e640e5980474dd64af11b5ae1c6e0e8f918999c03fe`
- Uncommitted production candidate only:
  `/private/tmp/glm-pascard-public-alias-r1-20260908/pascard-public-alias-r1-uncommitted-green-candidate.patch`
  SHA-256
  `cf10728574bc2ee816723cce1a80cb26684c9e18de52a7b5226765008c11e768`

`git diff --check` is clean for the uncommitted candidate.

## Test evidence

Independent RED verification used a detached worktree at the exact RED commit
and the installed binary produced there:

```sh
nix develop -c timeout 600 dune build @install
nix develop -c env \
  PASCARD_INSTALLED_CLI="$PWD/_build/install/default/bin/pascard" \
  timeout 600 dune exec ./test/pascard/test_public_profile_alias.exe -- \
  -runner sequential
```

Result: build exit 0; focused exit 1; **62 tried, 61 failures, 1 pass,
0 errors, 0 skips, 0 timeouts**. The sole pass is the distinct-path positive.
The failures prove the base lacks the required early, stable alias refusal;
some routes publish and mutate files, while some exact duplicate destination
routes fail later with a different publication error.

RED log:
`/private/tmp/glm-pascard-public-alias-r1-20260908/focused-red.log`

RED log SHA-256:
`e0b556810b360cbb7a9f1a30d3cd68b70bd1a95c7f9baad21998e64631d8833d`

Against the dirty production candidate:

```sh
nix develop -c timeout 600 dune build @install
nix develop -c env \
  PASCARD_INSTALLED_CLI="$PWD/_build/install/default/bin/pascard" \
  timeout 600 dune exec ./test/pascard/test_public_profile_alias.exe -- \
  -runner sequential
```

Result: build exit 0; focused exit 1; **62 tried, 56 passes, 0 assertion
failures, 6 errors, 0 skips, 0 timeouts**. The six errors are cases 4, 44,
48, 52, 56, and 60. All are symlink cases that reach cleanup after their
alias assertions pass.

Candidate log:
`/private/tmp/glm-pascard-public-alias-r1-20260908/focused-green-candidate.log`

Candidate log SHA-256:
`ffc1836ab0eb42157b914b0c5494c77d2c14ec347f37901743013425c3cd9b51`

Installed build log SHA-256:
`fe830ffd0db53c2635d9c273186d13f970769995bd7fdbbe1d53c265ecc55926`

Mandatory `glm-review-prep.sh` was run and exited 1 because the focused test
is not green. Review-prep record:
`/private/tmp/glm-pascard-public-alias-r1-20260908/glm-review-prep.md`
(SHA-256
`507bb8fe90616dbca7a018fceae62cfb7f3ac19b33af1a4e4d18fcd0f6d0bdc0`).

No full `make test-pascard` or `make examples-pascard` run was justified after
the focused failure and the explicit instruction to stop after the single
timed-out GLM run.

## Blocking review findings

1. The new test cleanup is incorrect for symlinks. It removes directory
   entries through `Sys.file_exists`; after a symlink target is removed first,
   the now-broken symlink reports false and remains in the directory. The
   final `Unix.rmdir` then raises `Unix.ENOTEMPTY`. Cleanup must inspect entries
   with `Unix.lstat` or remove non-directories without following the target.
   This repair belongs to GLM because it is in `test/pascard/**`.

2. `publication_identity` only handles `ENOENT` from the first
   `Unix.realpath`. Other errors on an existing path can escape before
   `same_file_identity` returns its controlled `stat(...)` error. In the
   absent-path branch, all parent `Unix.realpath` errors are silently replaced
   by a lexical fallback. The next repair must turn non-`ENOENT` filesystem
   resolution failures into exit 2 with a controlled CLI diagnostic.

## Exact continuation contract

There is no merge range. Preserve `3fe3642ce` as RED evidence and preserve the
dirty candidate only as a review artifact. A newly authorized, evidence-based
GLM repair should start from this exact worktree state, fix only the two
findings above, commit GREEN separately, then run the focused installed matrix,
`make test-pascard`, and `make examples-pascard` with the work-order timeouts.
It must keep the public CLI schema and installed OCaml API unchanged.
