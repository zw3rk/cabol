# WORK ORDER — Controller G07S / shared contained-process and secure-file substrate

**Owner:** controller only
**Cwd:** `/Users/angerman/Projects/zw3rk/cabol`
**Planning base:** the commit containing this work order; record the exact hash
before implementation
**Frontend dependency:** G07A and G07B must not start before this slice passes
an independent cleared-context review

## Goal

Extract the already reviewed production OS primitives from the family driver
into one additive shared controller module. Use them to add one contained argv
runner to `Cabol_backend.Pluc_process` and one descriptor-relative publication
primitive set. Do not copy a second spawn, process-group, clock, or `openat`
implementation into Karda.

This is controller substrate. It does not change a frontend route, command,
artifact, receipt, registry, or default.

## ACL

- `src/common/secure_os.ml` (new)
- `src/common/secure_os.mli` (new)
- `src/common/secure_os_core.ml` (new, preprocessed implementation core)
- `src/common/secure_os_stubs.c` (new)
- `src/common/dune`
- `src/backend/pluc_process.ml`
- `src/backend/pluc_process.mli`
- `src/backend/pluc_process_contained_core.ml` (new, preprocessed functional
  core)
- `src/backend/publication_fs.ml` (new)
- `src/backend/publication_fs.mli` (new)
- `src/backend/publication_fs_core.ml` (new, preprocessed functional core)
- `src/backend/dune`
- `src/family_driver/driver_clock_stubs.c`
- `src/family_driver/driver_d2_core.ml`
- `src/family_driver/driver_d3_core.ml`
- `src/family_driver/dune`
- `test/test_secure_os.ml` (new)
- `test/dune`
- `test/backend/dune`
- `test/backend/test_pluc_contained.ml` (new)
- `test/backend/test_publication_fs.ml` (new)
- `test/family_driver/test_driver_d2.ml`
- `test/family_driver/test_driver_d3.ml`
- `test/family_driver/d2_helper.ml`
- `test/family_driver/dune`
- `scripts/test/family/test_common_findlib_link.sh`
- `scripts/test/family/test_driver_d2_api_boundary.sh`
- `scripts/test/family/test_driver_d3_api_boundary.sh`
- `Makefile` only to expose a documented focused controller target

Stop for a new review before any other path changes.

The controller authorized the four test-boundary paths above after the first
implementation proved that a complete move deletes the obsolete installed
family-driver C source. The helper must call the shared `Secure_os` API, and
the two installed-boundary gates must pin the freshly measured resolved file
set. This is not authority to weaken their full symlink-following scans or
negative clients.

## Frozen process contract

1. Move, do not duplicate, the reviewed C11 production operations for
   `posix_spawn` session birth, monotonic time, non-reaping `waitid`, process-
   group membership, and the descriptor-relative file operations used by D2
   and D3. Keep test fault selection outside the installed common API.
2. `Pluc_process.run_contained` accepts a separate nonempty `program`, exact
   nonempty argv including caller-selected `argv[0]`, exact environment, cwd,
   an explicit `Inherit_stdin | Dev_null_stdin` policy, bounded wall seconds,
   TERM grace, KILL/settle grace, and one combined stdout/stderr byte cap. It
   never invokes a shell. Reject NUL, nonpositive or nonfinite limits, and
   arithmetic overflow before spawn. Karda selects inherited stdin, its exact
   current environment, current cwd, and its existing command spelling to
   preserve successful behavior.
3. Resolve `program` in the parent from the supplied environment and cwd. An
   absolute path is used directly. A path containing `/` is resolved relative
   to the supplied cwd. A bare name searches the supplied `PATH` in order;
   relative and empty PATH components are relative to that cwd. Preserve
   `argv[0]`. Continue past a missing candidate, remember permission failures,
   and return exact typed missing-versus-non-executable failure. Reject an empty
   program, empty/missing PATH with no candidate, directory, non-regular,
   non-executable, and `ENOEXEC` input. Never use `posix_spawnp`, `execvp`, or
   an `ENOEXEC` shell fallback. A spawn-time missing/permission/format failure
   remains typed. This trusted-tool seam does not claim atomic executable-file
   identity against a concurrent same-uid path replacement.
4. Birth uses `POSIX_SPAWN_SETSID` with default HUP/INT/TERM dispositions and
   an unblocked child mask. It confirms the child session and process-group
   identity before reporting launch success. There is no OCaml `fork` child.
5. Drain stdout and stderr separately and concurrently through nonblocking
   descriptors. Fail before a read would make their combined length exceed the
   cap. Return defensive byte copies.
6. Observe root exit without reaping it. Hold that identity until the normal
   group has no other member. On timeout, output limit, signal, setup/read/wait
   failure, or a surviving normal-group member, send TERM to the verified group
   for the configured grace, then KILL for the configured settle bound. Reap
   the root exactly once and never signal or probe the group after reap.
7. Return a typed completed exit/signal result or a typed spawn, timeout,
   output-limit, supervision, or cleanup failure. A failure can retain bounded
   captured stdout/stderr, but it cannot be classified as success by a caller.
   A payload that creates a new session remains an explicit documented limit.
8. Implement the common, process, and publication logic as operation-
   parameterized functional cores included into sealed facades by the same
   preprocess pattern used by D1-D3. Production APIs instantiate only real
   `Secure_os` operations. Tests instantiate uninstalled immutable operation
   records for deterministic spawn/read/wait/close/group and filesystem fault
   points. No global fault selector or public core module is permitted.
9. Preserve D1-D3 behavior byte-for-byte while they migrate to the extracted
   primitives. The current D2 Domain, signal-mask, PGID-reuse, escaped-session,
   binary-I/O, output-cap, descriptor-cleanup, and fault cases remain green.

## Frozen secure-file contract

1. `Cabol_common.Secure_os` owns monotonic time and no-follow directory/
   regular-file open, exclusive create, `fstat` identity/type/uid/mode/nlink,
   descriptor-relative list, rename/replace, no-replace rename, unlink, mkdir,
   chmod, fsync, and entry-versus-descriptor comparison. Paths are raw OCaml/
   Unix bytes; reject embedded NUL only.
2. `Cabol_backend.Publication_fs` is a small documented facade over those
   primitives. It keeps parent descriptors pinned across validation, staging,
   snapshot, rename, rollback, and cleanup. It supplies a monotonic bounded
   advisory-lock wait on a persistent no-follow regular lock inode.
3. Operations return typed errors and close every descriptor on all exception
   paths. They never silently follow a final symlink. Descriptor-relative
   rename/unlink cannot act through a substituted parent path.
4. Support Darwin and Linux. Guard nonportable constants and syscalls. Follow
   Curated C11: `-std=c11 -Werror=vla -pedantic -Wall -Wextra`, no VLA, no
   Annex K, no `_Generic`, no post-fork OCaml, and no unsafe string function.
5. The new interfaces are additive and explicit. External bytecode and native
   consumers must compile and run. No internal fault hook, constructor bypass,
   or mutable test authority is installed.

## TDD and killed controls

Start with focused reds that the current substrate cannot satisfy. Include:

- launch after `Domain.spawn`; exact program/argv[0]/environment/cwd; NUL and
  empty program/argv; absolute, relative, bare-name, relative/empty PATH
  component, missing, non-executable, directory, and `ENOEXEC` resolution;
- private session/group distinct from parent; preblocked TERM normalization;
- separate binary stdout/stderr, exact combined cap, simultaneous floods;
- timeout with TERM-ignoring root and pipe-holding descendant;
- root exit before descendant; non-reaping observation; PID/PGID reuse guard;
- parent and unrelated sibling survival; final group absence and exact reap;
- spawn/read/wait/close/group-enumeration faults and descriptor-count parity;
- no-follow symlink/FIFO/special-file opens; parent and leaf replacement;
- exclusive create collisions, link/mode/owner/type checks, rename-at replace
  and no-replace behavior, monotonic lock bound, fsync/close faults;
- D2/D3 mutants that restore a copied local C primitive or path-based cleanup;
- installed common/backend positive consumers and negative fault-hook/bypass
  clients.

Do not count an exception, test hook that fails before the target operation, or
an unrelated D2/D3 error as a killed OS-boundary mutant.

## Bounded verification

```sh
timeout 1200 nix develop -c dune exec test/backend/test_pluc_contained.exe -- -runner sequential
timeout 1200 nix develop -c dune exec test/backend/test_publication_fs.exe -- -runner sequential
timeout 1200 nix develop -c dune exec test/test_secure_os.exe -- -runner sequential
timeout 1200 nix develop -c make test-driver-d2
timeout 1200 nix develop -c make test-driver-d3
timeout 1200 nix develop -c make test-backend
timeout 1200 nix develop -c dune build @install
timeout 1200 nix develop -c make test-common-findlib-link
timeout 1200 nix develop -c make test
git diff --check
```

Compile each C translation unit separately on the current host with strict C11
syntax/warnings and run the Clang static analyzer. The full `make test` may be
reported separately if an inherited unrelated red exists, but the focused
substrate, D2, D3, install, and external-client gates must all be green.

Obtain a fresh cleared-context architecture/security review before accepting
the controller commit. G07A and G07B re-pin only to that accepted tip.

## Non-goals

- Karda or any other frontend edit
- New public commands, route enrollment, receipts, publication bundles, or L4
- Containment of a payload that deliberately creates a new session
- Hostile-kernel claims or continuously hostile same-uid filesystem safety
- Co-authored-by or generated attribution trailers
