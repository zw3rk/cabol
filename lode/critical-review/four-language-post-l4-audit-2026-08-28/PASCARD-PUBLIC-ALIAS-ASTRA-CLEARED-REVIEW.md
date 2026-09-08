# PasCard public output alias preflight — cleared correctness review

Date: 2026-09-08 KST

## Verdict and exact boundary

**REQUEST CHANGES** for the exact immutable range
`c7a82976c4abe9868d1ce640c06634b4fc141e26..309efe92484ecb15dec85329bba17d321af5e6f6`.

There is one blocking ordinary file-publication defect: on the tested
case-insensitive filesystem, two absent output names that differ only in case
bypass the preflight. The copied candidate CLI reports success and publishes
both roles to one file. The exact committed identity helpers independently
return `alias=false` for that pair. A malformed-source version demonstrates
the same defect's diagnostic-precedence consequence. These are two
manifestations of one defect, not two separate findings.

The requested 15-pair × four-kind matrix, symlink cleanup repair, and controlled
ELOOP/ENOTDIR repair are otherwise supported by source inspection and the
preserved test evidence. The reported 81/81 GREEN result is real evidence for
that suite, but its cases do not cover absent case-equivalent output names.

This is a bounded compiler CLI correctness review. It is not a whole-tree or
security review, a permission to push, an artifact qualification, or a change
to the programme's other gates.

## Review inputs and isolation

I read the root `CLAUDE.md`, including the current Astra-only override; root
`AGENTS.md`; the applicable approval packet; the previous
`PASCARD-PUBLIC-ALIAS-R1-PARTIAL-REVIEW-2026-09-08.md`; the actual preserved
production patch; and `/private/tmp/WO-PASCARD-PUBLIC-PROFILE-ALIAS-R1-2026-09-08.md`.
No `CONTEXT.md` exists at the root, `src`, `src/pascard`, `test`, or
`test/pascard` paths, and none is tracked in the candidate tree.

Source and test review used `git show`/`git diff` at the exact commits. I did not
change or build in the active writer worktree. The review checkout is a
separate detached worktree:

```text
/private/tmp/cabol-pascard-alias-astra-cleared-20260908
HEAD 309efe92484ecb15dec85329bba17d321af5e6f6
tree fc991b3bda48136db59565681c6e2e67b8ceb16d
```

No frontend source or test was changed by this review; no commit was made.
Reviewer scripts, copied executable, probe files, and this report are under
`/private/tmp/cabol-completion-20260908/`. Final `git status --short` in the
review worktree was empty. No provider dispatch was made by this reviewer.

The range contains only:

```text
b003d57cf0c115ece3cd3e25eb6a36280fbf6b43  RED alias matrix
2f8092dc56122fd03410c8a260bec41a6232f760  cleanup and resolution tests
309efe92484ecb15dec85329bba17d321af5e6f6  production preflight

src/pascard/pascard_main.ml                +93/-1
test/pascard/dune                         +16
test/pascard/test_public_profile_alias.ml  +411
```

## Blocking finding

### P2 — Absent case-equivalent output leaves are treated as distinct

Location: `src/pascard/pascard_main.ml:282–298`, particularly line 285's
unmodified basename and the string comparison followed by absent-inode
fallback at lines 297–298.

When the leaf does not exist, `publication_identity` resolves its parent and
appends the basename exactly as supplied. For `fresh.uplc` and `FRESH.UPLC`,
the resulting strings differ. Both `stat` calls return absence, so
`same_file_identity` returns false. On this filesystem, creating either name
also creates the file reached through the other name. Thus the preflight
accepts two roles for the same publication destination.

The independent exact-source helper probe returned:

```text
Both names absent: alias=false
Create fresh.uplc: FRESH.UPLC now exists
Both names have equal st_dev and st_ino: true
```

The copied installed CLI reproduction used the normal FC00 source and:

```text
--out <case>/fresh.uplc
--map <case>/FRESH.UPLC
```

The other three output paths were distinct. Result: **exit 0**, empty stdout,
empty stderr. There were only four physical output files. The pretty output
and map were the same file (`os.path.samefile` returned true); map publication
had replaced the pretty output. Source bytes remained unchanged. The initial
directory contained only the source, so this was an absent-output case, not
an existing hard-link case.

With the same paths and malformed source, the CLI instead printed the parser
diagnostic `PASC-P5-E010`. It did not give the required early alias refusal.

Paired controls narrow the finding:

- Existing `fresh.uplc`/`FRESH.UPLC` is correctly refused and preserved, because
  the inode comparison can detect it.
- Distinct absent outputs and distinct existing outputs both succeed.
- An absent leaf reached through a symlink parent is correctly refused when
  both roles name that leaf.
- A case variant of an existing parent directory was correctly refused in
  the tested CLI. My earlier possible parent-spelling concern did not
  reproduce and is not a finding.

Required repair: recognize absent destination leaves according to the actual
filesystem's name-equivalence rules, before compilation and publication. Add
the failing absent-name case and malformed-source precedence case, plus the
existing-name and distinct-name controls. Preserve success for distinct
names on case-sensitive filesystems; unconditional lowercasing would create
new false alias refusals. Retain the current 81 assertions and all sentinel
and residue checks. Re-review the concrete repair before integration.

## Existing matrix and assertion review

The committed `all_label_pairs` generates exactly these 15 unordered pairs.
Each is instantiated once for exact spelling, dot-segment alias, symlink,
and hard link: 60 negative cases total.

| Earlier role | Later role | Exact | Dot | Symlink | Hard link |
|---|---|---|---|---|---|
| source | --out | Yes | Yes | Yes | Yes |
| source | --compact-out | Yes | Yes | Yes | Yes |
| source | --map | Yes | Yes | Yes | Yes |
| source | --fingerprint | Yes | Yes | Yes | Yes |
| source | --blueprint | Yes | Yes | Yes | Yes |
| --out | --compact-out | Yes | Yes | Yes | Yes |
| --out | --map | Yes | Yes | Yes | Yes |
| --out | --fingerprint | Yes | Yes | Yes | Yes |
| --out | --blueprint | Yes | Yes | Yes | Yes |
| --compact-out | --map | Yes | Yes | Yes | Yes |
| --compact-out | --fingerprint | Yes | Yes | Yes | Yes |
| --compact-out | --blueprint | Yes | Yes | Yes | Yes |
| --map | --fingerprint | Yes | Yes | Yes | Yes |
| --map | --blueprint | Yes | Yes | Yes | Yes |
| --fingerprint | --blueprint | Yes | Yes | Yes | Yes |

“Yes” means present in the reviewed committed suite and included in the
preserved 81/81 GREEN run. It does not claim an independent clean-build rerun
of all 60 cases by this reviewer.

Every case asserts exit 2, empty stdout, the exact ordered role labels and
stable refusal text, original source bytes, all applicable sentinel bytes,
and an exact directory-entry set excluding publication residue. Symlink
cases also assert the link kind and unchanged link target. Hard-link cases
assert equal device/inode identity and bytes. Output/output dot cases use a
future absent leaf and assert it remains absent. The skipped sentinel entry
for a replaced symlink/hard-link fixture is covered by the explicit link
assertions and the earlier role's byte-preservation assertion.

The three additional cases are distinct normal outputs, malformed source
with an exact source/output alias, and distinct outputs through a symlink
parent. The final 18 cases cover all six roles under a leaf symlink loop,
parent symlink loop, and non-directory parent. Total: **60 + 3 + 18 = 81**.

The source checks precede `with_silenced_stderr` and `Pascard.compile_file`.
They perform no output staging. Both `realpath` and `stat` distinguish
`ENOENT` from other Unix errors; non-absence errors are returned as controlled
plain CLI diagnostics. The 18 resolution cases use malformed source and
assert exact ELOOP/ENOTDIR diagnostics, exit 2, empty stdout, obstacle
preservation, and unchanged source/output sentinels. The old uncaught
exception is specifically excluded by those exact stderr assertions.

Absent output parents are allowed through identity preflight when resolution
returns ENOENT. In the copied-binary controls, valid source then reaches a
controlled publication error with no residue, while malformed source retains
its structured source diagnostic. A missing source with distinct outputs
retains its existing `PC-PARSE` diagnostic; a missing source that aliases an
output is refused before reading. These behaviors agree with the reviewed
source flow and do not introduce a separate finding.

The present suite does not establish arbitrary filesystem error coverage,
cross-platform filename equivalence, or exact generated-artifact identity
between base and head. The unchanged downstream compilation/publication code
supports the latter for accepted distinct paths, but this review did not
perform a base-versus-head artifact-byte comparison.

## Preserved partial and cleanup repair

The actual file
`/private/tmp/pascard-astra-20260908/preserved-alias-production.patch` was read,
not accepted solely from its previous report. Its SHA-256 is
`cf10728574bc2ee816723cce1a80cb26684c9e18de52a7b5226765008c11e768`, matching the
previously rejected production patch.

The old patch allowed non-ENOENT errors from its first `Unix.realpath` to
escape, and caught all parent realpath errors as lexical fallback. The new
`realpath_for_identity` result wrapper and both `publication_identity`
branches repair those two paths. Its result is propagated through
`paths_alias` into the controlled CLI exit.

The old RED tests in `3fe3642ce61e8c8716cd9f012560c05f0292765b` and the replay at
`b003d57cf0c115ece3cd3e25eb6a36280fbf6b43` are byte-identical in both changed test
paths. The next commit changes only `remove_path` within existing test code,
then adds cases. It replaces target-following `Sys.file_exists`/
`Sys.is_directory` with `Unix.lstat`: actual directories are removed with
`rmdir`, all other entries are unlinked, and ENOENT alone is ignored. Thus a
symlink whose target was removed first is still unlinked. It does not skip
or weaken any original assertion or broadly swallow cleanup failures.

The preserved resolution RED log reports 63 passes and 18 assertion failures
with no cleanup errors. Those failures show the original uncaught ELOOP and
ENOTDIR messages. This is direct evidence that the preserved partial was
exercised and repaired, rather than silently accepted as GREEN.

## Commands, results, and proof limits

All reviewer build/probe commands used already available Nix-store tools.
No environment provisioning or flake change was made.

The independent detached checkout was created with:

```sh
git worktree add --detach /private/tmp/cabol-pascard-alias-astra-cleared-20260908 309efe92484ecb15dec85329bba17d321af5e6f6
```

It exited 0. In that checkout:

```sh
set -o pipefail
timeout 600 dune build -j 2 @install test/pascard/test_public_profile_alias.exe 2>&1 | tee /private/tmp/cabol-completion-20260908/pascard-alias-cleared-install.log
```

**Tool-reported exit: 130.** This is not reported as timeout 124, and no cause
is inferred. The log contains the existing unused-token and parser-conflict
warnings. It does not prove a successful exact-head installed build. No broad
build was retried, and no independently built 81-case run is claimed.

I copied the active writer's already-installed binary, read-only, to
`/private/tmp/cabol-completion-20260908/pascard-alias-cleared-copied-candidate`.
Copy bytes equalled the source binary bytes. SHA-256:
`ccc4b9ed8731a410165e912c2c096d70158588a6e5c6a1344a77d0711c541652`.
The writer's built `pascard_main.ml` SHA-256 matched the candidate source.
These are useful provenance checks, but neither a matching built source nor
worktree HEAD proves that an existing executable was built wholly from that
exact tree. **The CLI reproductions below use a copied existing binary, not
the failed detached build.**

The bounded copied-binary probes ran with:

```sh
set -o pipefail
PASCARD_REVIEW_BINARY=/private/tmp/cabol-completion-20260908/pascard-alias-cleared-copied-candidate PASCARD_REVIEW_RESULTS=/private/tmp/cabol-completion-20260908/pascard-alias-cleared-copied-probes timeout 240 python3 /private/tmp/cabol-completion-20260908/pascard-alias-cleared-probes.py 2>&1 | tee /private/tmp/cabol-completion-20260908/pascard-alias-cleared-copied-probes.log
```

Command exit 0 means the probe collector completed; it does not mean all
assertions passed. The raw first run reports **9/12**. One of those three
failed assertions was my probe's incorrect expectation that every source
error code contains `PASC-`. Missing-source diagnostics use `PC-PARSE`, as
shown in unchanged `product_compile.ml` and `parse_diag.ml`. The reviewer-only
assertion was corrected to check the existing diagnostic schema, and that
specific command was rerun: exit 2, empty stdout, structured `PC-PARSE`, and
the corrected check passed. The initial log/results are preserved unchanged;
the correction is recorded separately. The other two failures are the single
case-equivalent absent-output defect and its malformed-source manifestation.

For independent binding to the exact source, I extracted the byte-for-byte
helper block from `git show 309efe924:src/pascard/pascard_main.ml`, from
`let stat_for_identity path =` through `paths_alias`, and appended only a
wrapper that prints the returned result. Compilation:

```sh
timeout 30 ocamlc unix.cma /private/tmp/cabol-completion-20260908/pascard-alias-cleared-identity-probe.ml -o /private/tmp/cabol-completion-20260908/pascard-alias-cleared-identity-probe
```

Exit 0, with a reviewer filename warning and OCaml's automatic Unix include
deprecation alert. The helper executable exited 0 and printed `alias=false`
for the two absent case-equivalent leaves. A subsequent ordinary filesystem
control created the first name and verified that the second name had the
same bytes and device/inode. This exact-source check independently establishes
the comparison error; the copied CLI demonstrates its downstream effect.

Final `git diff --check c7a82976c4abe9868d1ce640c06634b4fc141e26..309efe92484ecb15dec85329bba17d321af5e6f6`
exited 0. The review checkout remained clean.

## Writer test evidence verified directly

The following complete logs were read and hashed under
`/private/tmp/pascard-astra-20260908/`:

| Log | Observed result | SHA-256 |
|---|---|---|
| alias-original-red.log | 62 tried, 61 failures, 0 errors | `92d097c8daad373885b2634f62f46e6cfd3b8494f14ea63951e163245d0629ad` |
| alias-resolution-red.log | 81 tried, 18 failures, 0 errors | `37b15d2fda85a367d598b72af62408902dd17046dde756671924397032e62848` |
| alias-green.log | 81 tests, OK | `5f7236c04d1a0120c18136d60fcd9d95c3a72c25a1b60aa5f361d71fcd227f4e` |
| alias-full-pascard.log | 30 Ran/OK groups, 802 cases total | `99659fbba6500bde61919662eaed6b2f0b7e68f56b2db169b82599bdd195c4da` |
| alias-examples-pascard.log | ends OK | `439fbeea7cf94936371eda8d1988d1f2a7ee49a513bc84d52d39027d00550576` |

The standalone logs do not record their shell exit status or independently
bind their executables to exact HEAD. Empty install logs alone do not prove a
successful install. Full lane/examples results are therefore reported as
observed writer log evidence, not independently rerun or fully attested
exact-candidate gates. The focused Dune stanza itself does bind its test action
to `%{bin:pascard}` through `PASCARD_INSTALLED_CLI`; source inspection confirms
the test invokes that supplied path.

## API, diagnostics, and approval boundary

No installed OCaml interface, CMI pin, library module list, CLI flag parser,
source-diagnostic JSON schema, generated fixture, map, fingerprint, blueprint,
or atomic rollback implementation changes in this range. The new helpers are
inside the CLI executable module, not the installed PasCard library. The
preflight's plain stderr and exit 2 are exactly the behavior scoped by the
ordinary alias work order; the controlled realpath errors complete the prior
partial-review repair.

No new public API approval dependency is identified for this range. Repairing
the missed absent-name alias is within the same ordinary alias-preflight
behavioral objective. Any proposed change to public APIs, successful distinct
path behavior, protected assertions, or artifact formats would need its own
concrete review under the existing packet boundary. This review grants none
of those changes.

## Retained evidence

All paths below are relative to `/private/tmp/cabol-completion-20260908/`:

- `pascard-alias-cleared-review-source-evidence.json`: exact tree/blob/source
  hashes and old-test identity check.
- `pascard-alias-cleared-install.log`: detached attempt, SHA-256
  `49a34b06242803cbb46f50680883d31ea17e7c47a2891d07230471e6b1d0804d`.
- `pascard-alias-cleared-copied-binary.json`: copied-binary provenance.
- `pascard-alias-cleared-copied-probes.log`: original 9/12 log, SHA-256
  `9006579bf4f899e04325fbc4e34f8020a78dfb0c7d0506a057fc77276f0b4d80`.
- `pascard-alias-cleared-copied-probes/results.json`: all commands, exits,
  stderr, before/after file hashes, and same-file checks; SHA-256
  `3ac04eeb3b22672f2dc014436c1dd8d5b4dbac586582a059d38c4494391f6536`.
- `pascard-alias-cleared-source-error-corrected.json`: transparent reviewer
  expectation correction and separate passing rerun.
- `pascard-alias-cleared-identity-probe.ml`: exact helper extraction plus
  wrapper; SHA-256
  `f5d47e8de92e599e59881028bf1534544ea5ed2a11822838b1ebde56d0f8cc61`.
- `pascard-alias-cleared-helper-evidence.json`: exact helper command/result
  and independent filesystem-equivalence control.

The final verdict remains **REQUEST CHANGES for the exact reviewed range**.
