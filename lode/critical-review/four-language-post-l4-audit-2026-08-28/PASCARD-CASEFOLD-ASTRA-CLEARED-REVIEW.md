**PasCard fresh-output filesystem alias repair — independent cleared re-review**

Date: 2026-09-08 KST. **Verdict: REQUEST CHANGES.**

This verdict covers only the alias code in `src/pascard/pascard_main.ml` and
`test/pascard/test_public_profile_alias.ml` at immutable candidate
`d0e6a04ebb3d9956e18c0bcf1bd3606e31891bab`, compared with
`309efe92484ecb15dec85329bba17d321af5e6f6`. The exact repair commits are
`417478e31f458df3b22f383ac2cd991fe5b67512`,
`83d46f8368975a35dee570e55eb9bfabd65f3294`,
`dfa68da1a26f2ba705bd69192a99c90a9d2bd85e`, and
`d0e6a04ebb3d9956e18c0bcf1bd3606e31891bab`.

The prior absent case-equivalent name defect is repaired in the inspected
comparison logic and supported by the preserved filesystem tests. One new
P2 defect blocks approval: a restrictive process umask can make the private
probe directory unusable, after which cleanup raises an uncaught exception
and leaves that directory behind. This directly affects the requested probe
permission, controlled-error, and cleanup guarantees. It is not a security
finding or a request to expand the work order.

The scheduling commit `f71c80a48`, other UP/RB changes in the candidate tree,
later changes in the active writer worktree, RB01 approval, full composition,
and artifact qualification are outside this verdict. The candidate is not
treated as an approved whole tree. No integration or push was performed.

**Blocking finding: P2 — probe cleanup escapes the controlled error path.**

Locations below refer to the immutable candidate. At
`src/pascard/pascard_main.ml:306`, `Filename.temp_dir` requests mode `0700`.
The local OCaml 5.3 implementation calls `Sys.mkdir name perms` directly;
the process umask can therefore remove owner permissions. With umask `0100`,
the new directory has mode `0600`. With umask `0300`, it has mode `0400`.
Both masks remove directory search permission. The existing destination
parent in the reproduction remains mode `0700`, readable and writable.

Opening the probe leaf at line 316 fails with `EACCES`. The finalizer at
lines 311–314 then tries to unlink the same leaf. That unlink also gets
`EACCES`, despite the leaf never having been created. Only `ENOENT` is
ignored. The exception prevents the subsequent `rmdir` from running.
`Fun.protect` wraps finalizer exceptions in `Fun.Finally_raised`; the handlers
at lines 320–322 catch only raw `Sys_error` and `Unix.Unix_error`.

As a result, the helper does not return `Error` to the role-aware preflight
diagnostic at lines 355–360. Source inspection confirms no intervening
catch: the public CLI calls `cmd_compile_public_profile` directly, and its
top level is `exit (main ())`. The helper's observed process exit is still
2 because that is OCaml's uncaught-exception exit. **Exit 2 alone does not
establish a controlled CLI refusal.**

I reproduced this using the exact candidate helper block, extracted from
`let stat_for_identity path =` through `paths_alias`, with only a wrapper
that prints `alias=<bool>` or prints a returned error and exits 2. No
production code was edited. The eight independent executions gave:

| Child umask | Absent leaf pair | Observed result | Probe residue before reviewer cleanup |
|---|---|---|---|
| `0022` | `fresh.uplc` / `FRESH.UPLC` | `alias=true`, exit 0 | None |
| `0022` | `one` / `two` | `alias=false`, exit 0 | None |
| `0077` | `fresh.uplc` / `FRESH.UPLC` | `alias=true`, exit 0 | None |
| `0077` | `one` / `two` | `alias=false`, exit 0 | None |
| `0100` | `fresh.uplc` / `FRESH.UPLC` | Uncaught `Fun.Finally_raised`, exit 2 | One directory, mode `0600` |
| `0100` | `one` / `two` | Uncaught `Fun.Finally_raised`, exit 2 | One directory, mode `0600` |
| `0300` | `fresh.uplc` / `FRESH.UPLC` | Uncaught `Fun.Finally_raised`, exit 2 | One directory, mode `0400` |
| `0300` | `one` / `two` | Uncaught `Fun.Finally_raised`, exit 2 | One directory, mode `0400` |

For example, one actual stderr was:

```text
Fatal error: exception Fun.Finally_raised: Unix.Unix_error(Unix.EACCES, "unlink", "/private/tmp/cabol-completion-20260908/pascard-casefold-review-udefrf7j/pascard-alias-8db576/fresh.uplc")
```

These executions used the host filesystem, normal absent leaf names, and no
concurrent mutation. They changed the child umask through Python's
`subprocess.run(..., umask=mask)`, not the reviewer's or writer's process
settings. Every source sentinel remained unchanged; neither destination
was created. The reviewer recorded the leaked directory and its mode, then
restored owner access and removed only the reviewer's own scratch files.
All eight scratch roots were removed successfully.

The two new read-only-parent cases do not cover this failure. Their absent
case fails while creating the private directory, before the finalizer is
installed. It validates that earlier error path, not a failure after the
private directory exists.

Required repair: make the private probe usable under the inherited umask,
keep it private, and ensure cleanup failures cannot bypass the controlled
error result or skip a possible directory cleanup. Catching
`Fun.Finally_raised` alone would leave the demonstrated residue defect.
Add paired installed-CLI cases using an already-created writable parent:
the restrictive-umask failure and ordinary-mask control, absent equivalent
and distinct names, and valid/malformed source precedence as applicable.
Assert the intended diagnostic, unchanged sentinels, no publication before
compile failure, and no probe residue. Keep the existing 107 cases and their
assertions. Re-review the concrete repair before integration.

**What the candidate does establish.**

`paths_alias` retains exact spelling and resolved identity checks. Existing
paths continue to use device/inode equality; this preserves symlink and
hard-link handling without introducing a directory-write requirement for
existing distinct names. A present/absent pair returns distinct. Only two
absent names reach the new filesystem probe.

The new helper compares resolved parent paths first. An absent parent
returns false without pretending to identify its future filesystem. For a
shared existing parent, it reserves an exclusive random child directory
there and uses the supplied leaf spellings inside it. The probe leaf uses
`O_CREAT | O_EXCL | O_WRONLY`, mode `0600`; its descriptor is closed before
lookup. Normal completion unlinks the probe leaf and removes the directory.
The code contains no blanket lowercasing or hand-written Unicode rules.
The comparison is performed by actual filesystem lookup and inode identity.

The preserved helper source contains the byte-for-byte candidate helper
block. Its 12 log records cover six controls on each of the supplied host
APFS and case-sensitive HFS+ filesystems: ASCII case, Unicode case,
composed/decomposed Unicode, genuinely distinct leaves, absent parent, and
read-only existing/absent paths. The results distinguish case sensitivity
from normalization: the HFS+ records report ASCII and accented case
variants as distinct, but composed/decomposed variants as equivalent.
The ordinary equivalence/distinct probes report empty residue lists.
This is meaningful evidence against an unconditional lowercase repair.

The public preflight remains before `with_silenced_stderr` and
`Pascard.compile_file` at lines 392–404. Returned alias or resolution errors
therefore precede parsing and publication. After a successful preflight,
source errors still return the existing machine diagnostic before artifact
publication. None of that downstream compilation or publication code is
changed by the scoped delta. The new failure described above also occurs
before compilation, but escapes the intended diagnostic path.

**Test preservation and coverage.**

I mechanically removed only the new definitions and suite entries and
restored the original temporary-root allocation line. The resulting test
file is byte-identical to `old309`. The existing assertions, including
sentinels, symlink targets, hard-link inode checks, wrong-error precedence,
and exact residue checks, are preserved. `PASCARD_ALIAS_TEST_TMPDIR` is a
test-only fixture-root selector; it is not a new public CLI flag.

The counts are OUnit test cases, each containing multiple assertions:

| Group | Cases |
|---|---:|
| Existing 15 role pairs × exact/dot/symlink/hard-link | 60 |
| Existing positive and malformed-source controls | 3 |
| Existing six roles × leaf loop/parent loop/non-directory | 18 |
| New ten output pairs × valid/malformed ASCII variants | 20 |
| New Unicode case and normalization × valid/malformed | 4 |
| New read-only parent, absent/existing | 2 |
| Total | **107** |

The new filename tests independently create one supplied name and check
the other on the fixture filesystem before removing that fixture probe.
They then invoke the installed CLI with both destinations absent. On an
equivalent-name filesystem, both valid and malformed sources require the
exact alias refusal. On a distinguishing filesystem, valid source must
succeed with separate inodes and empty stderr, while malformed source must
produce the source diagnostic. Refusal and malformed paths assert source
and all original sentinels unchanged, both fresh outputs absent, and the
exact original directory entry set. The case-sensitive success branch
checks separate output inodes; it is not an artifact-byte comparison or an
explicit final directory-set assertion.

The installed-binary dependency and alias test action in `test/pascard/dune`
are byte-identical to the old stanza, including sequential OUnit execution.
Other test stanzas added to that file are excluded from this verdict.

**Runtime evidence and its limits.**

I read and hashed all preserved `alias-*.log` files directly. The principal
results are:

| Preserved log | Observed content |
|---|---|
| `alias-casefold-red.log` | 101 tried, 20 failures, 0 errors; all 20 new ASCII valid/malformed cases fail |
| `alias-casefold-green.log` | 107 tests, 22.79 seconds, `OK` |
| `alias-casefold-sensitive-green.log` | 107 tests, 31.04 seconds, `OK` |
| `alias-helper-filesystems.log` | 12 filesystem-control records as described above |
| `alias-case-sensitive-create-hfs.log` / `alias-case-sensitive-attach.log` | Image creation and HFS attachment recorded |
| `alias-case-sensitive-detach.log` | `"disk10" ejected.` |

The original image-creation attempt reports `Invalid argument`; the later
HFS image creation succeeded. The first green-build log contains parser
warnings and an interruption prompt. The retry and install logs are empty.
Those files are preserved as they are; an empty log is not independently
verified build success. The sparse image remains present. I did not mount
it, detach anything, or operate on unrelated processes.

The user supplies that both CLI runs used a 180-second timeout and exited
0. The standalone logs themselves record OUnit results, not the complete
command, shell status, executable hash, or full-tree build provenance. I
therefore report the timeout/exits as supplied evidence and the `107/107`
results as directly observed log content. The RED log covers the first 20
new cases; it does not prove a RED run of all 26 additions.

No candidate CLI executable was copied or rerun in this re-review. The
writer is now doing RB01 in the same worktree, and I did not treat its
current build products as exact-candidate evidence. The independent runtime
finding is bound to an exact-source helper extraction, not a clean build
or a fresh installed-CLI reproduction. Its propagation through the CLI is
established by source inspection. No full lane or composition gate was
run, and their pending state is not the reason for REQUEST CHANGES.

The bounded independent compilation command was:

```sh
timeout 30 ocamlc -I +unix unix.cma /private/tmp/cabol-completion-20260908/pascard_casefold_exact_probe.ml -o /private/tmp/cabol-completion-20260908/pascard_casefold_exact_probe
```

Result: exit 0, empty stdout and stderr. Each helper invocation was bounded
by `subprocess.run(..., timeout=10, umask=mask)`; all completed without
timeout. The collector exited 0 because it recorded results and cleaned its
scratch, not because all candidate behaviors passed.

The scoped command
`git diff --check 309efe924 d0e6a04eb -- src/pascard/pascard_main.ml test/pascard/test_public_profile_alias.ml`
exited 0. Review source reads used immutable `git show`/`git diff` objects.
The root retained its original four untracked build directories; no
repository source, test, worktree, index, or branch was modified.

**Retained evidence and approval boundary.**

All reviewer files below are in `/private/tmp/cabol-completion-20260908/`:

- `pascard-casefold-cleared-evidence.json`: exact revisions, blob IDs,
  source/test SHA-256 values, old-test preservation check, unchanged alias
  Dune stanza check, repair commit file inventory, and all writer log hashes.
- `pascard_casefold_exact_probe.ml`: exact helper extraction plus wrapper.
- `pascard-casefold-exact-probe-build.json`: compile argv, exit, output, and
  source hashes.
- `pascard-casefold-exact-probe-results.json`: eight complete argv/umask
  records, exits, stdout/stderr, directory modes, sentinel preservation,
  absent destinations, cleanup completion, and executable SHA-256.
- `pascard-casefold-cleared-source-review.md`: separate cleared-context
  source/test assessment by a reviewer explicitly dispatched as
  `gpt-6-astra`, reasoning `xhigh`, with no inherited conversation.

The candidate main source SHA-256 is
`5437a104daa526966e0a9515ea6e6e9890cdcc5d1ba74344008d3758308e799c`.
The candidate alias test SHA-256 is
`49137937efc3329a200844013c8a736d868ad38a8e38291ff23bfb8930aa26f2`.
The extracted helper block SHA-256 is
`a849ed1c271160d83880c09b1db657b3cd88db0a9715491c83a002f146b94810`.

Applicable root instructions and the prior review/approval boundaries were
read. No applicable `CONTEXT.md` was found at the repository root, `src`,
`src/pascard`, `test`, or `test/pascard`; none is tracked in the candidate.
All new review dispatch was Astra xhigh. No GLM, ZCode, zrun, or Sol job ran.
No public API, CLI flag, source grammar, metadata schema, generated artifact,
protected test expectation, or qualification change is approved here.
The remaining work is the ordinary private-probe permission/cleanup repair
and its paired tests, followed by independent re-review.
