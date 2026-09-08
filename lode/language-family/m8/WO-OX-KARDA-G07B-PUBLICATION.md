# WORK ORDER — Karda G07B / coherent CLI publication

**Lane:** `karda`
**Cwd:** `/Users/angerman/Projects/zw3rk/cabol-karda-g07b-publication-r1`
**Branch:** `family/karda-g07b-publication-r1`
**Base:** accepted G07A tip, which includes the accepted
`WO-OX-KARDA-G07S-OS-SUBSTRATE` prerequisite
**Test target:** `make test-karda`

The implementation worker does not commit. The lane manager reviews, runs the
full lane gate, and commits accepted work.

## ACL

- `src/karda/karda_main.ml`
- `src/karda/karda_publication.ml` (new)
- `src/karda/karda_publication.mli` (new)
- `src/karda/dune`
- `test/karda/test_karda_publication.ml` (new)
- `test/karda/test_publication_api_boundary.sh` (new)
- `test/karda/dune`
- `test/karda/test_k1f_fc05_cli.ml`
- `test/karda/test_tooling_cli.ml` only if an existing helper is reused

The publication module and all fault hooks are private and non-installed.

## Goal and honest boundary

Replace direct/truncate and two-rename CLI output writes with one private,
overwrite-compatible publisher. It gives staged same-filesystem writes, a
bounded lock, under-lock old-byte snapshots, reported-failure rollback, and
coherence between two cooperating producers for the same canonical UPLC/map
pair.

This is not crash atomicity. An external reader can observe the interval
between UPLC and map renames, and a process crash can interrupt the operation.

## Required behavior

1. Accept one role-tagged UPLC file or one role-tagged UPLC/map pair.
   Canonicalize all paths. Reject same-path, symlink, hard-link,
   source/output, and UPLC/map aliases without changing any source or target.
   Before staging and again under the lock, require every existing destination
   to be a current-effective-uid regular file. Reject a wrong-owner destination
   unchanged.
2. Stage exact bytes in each destination directory and close every stage before
   locking. Preserve the UPLC terminal-newline rule and exact backend map bytes.
3. Acquire one bounded exclusive lock derived from the canonical, role-tagged
   output set. The exact persistent lock root is
   `<canonical-uplc-destination-directory>/.cabol-karda-publication-v1-<euid>`.
   Create/open it descriptor-relative without following a final symlink;
   require a directory owned by the current effective uid with mode `0700`.
   The key transcript is the literal
   `cabol.karda.publication-lock/v1\000`, followed by `frame("uplc")`,
   `frame(canonical-uplc-path)`, then, when present, `frame("map")` and
   `frame(canonical-map-path)`. Here `frame(x)` is the unsigned 64-bit
   big-endian byte length of the exact raw Unix path bytes of `x`, followed by
   those bytes. The lock name is the lowercase SHA-256 hex of that transcript
   plus `.lock`. Open it no-follow; require a current-effective-uid regular
   file with mode `0600` and link count one.
   Never unlink the advisory lock inode on unlock. Wait at most five seconds,
   measured with a monotonic clock; there is no environment override.
4. Use only the accepted controller `Cabol_backend.Publication_fs` descriptor-
   relative no-follow and monotonic operations. Under the lock, revalidate
   destinations and capture exact old
   presence/bytes under fixed caps. Rename staged UPLC, then staged map. Print
   success only after both role commits.
5. Before the first destination rename, reserve, write, close, and validate one
   recovery record per role in that destination directory. Its bounded name is
   `.<lock-key>-<uplc|map>-<present-uid-gid-0ooo|absent>-<000..127>.karda-recovery-v1`;
   try decimal suffixes `000` through `127` in order and use the first
   descriptor-relative no-follow `O_EXCL` creation. A present record contains
   the exact old bytes and records the exact numeric uid/gid and four-octal-
   digit old mode in its name; an absent record is empty. Every record is
   current-effective-uid, regular, mode `0600`, link count one, and content/
   length verified. Abort
   unchanged if all reservations fail or preparation fails. On a normal
   pre-commit failure, report failure only after restoring exact old presence,
   bytes, ownership, and modes. If restoration fails, return
   `rollback-incomplete`, print every retained recovery path, and keep the
   records until explicit operator cleanup; never claim preservation. The
   commit point is the last required
   destination rename. After it, remove the recovery records. A recovery-file,
   stage, or unlock cleanup problem must return success and print
   `karda compile: warning: publication committed; cleanup incomplete: ...`;
   it must not return a pre-commit failure or remove a committed destination.
   After successful pre-commit restoration, or an unchanged abort after
   recovery preparation, remove every stage and recovery record before the
   ordinary failure returns. If that cleanup fails, return a distinct
   controlled `cleanup-incomplete`, state that destination restoration
   succeeded, print every retained path, and keep those paths for explicit
   operator cleanup. Do not call that state `rollback-incomplete`.
6. Two cooperating producers for the same canonical UPLC/map pair use the same
   lock. Final UPLC/map equals one complete baseline generation; mixed
   generations are forbidden. This claim excludes a single-file producer
   racing a pair producer and distinct pairs with one overlapping path.
7. Catch write, close, stat, lock, rename, rollback, and cleanup exceptions.
   Public failure is controlled `karda compile: ...` plus exit 1, never an
   OCaml exception.
8. Route `-o` alone and `-o` plus `--map-output` through the publisher. Keep
   compile-to-stdout unchanged. Emit no new manifest, receipt, blueprint,
   Flat, digest, or default sidecar.
9. Preserve established successful destination modes. A single absent `-o`
   file is created as `0666 & umask`; overwriting a regular single output keeps
   its old mode, uid, and gid; prepare and verify the stage ownership before
   rename, and abort unchanged if it cannot be preserved. An absent or
   overwritten UPLC/map pair finishes with both files at mode `0600`, current
   effective uid, and the same group ownership that current same-directory
   temp-file creation assigns. Rollback restores each old uid, gid, and mode
   exactly.
10. Snapshot at most 16 MiB per old destination and 32 MiB combined. Reject an
    oversized old output before changing either destination.

## Deterministic tests and killed mutants

Use a private operation/hook value, never global mutable state. Cover stage
write/close failure, lock collision/bound, locked revalidation replacement,
both rename failures, failure between renames, old-present/absent restoration,
rollback failure/recovery material, cleanup, success-after-full-commit,
unwritable/special/symlink/hard-link targets, and two synchronized producers.
Include wrong-owner rejection before staging and after locked replacement; kill
a mutant that omits either owner check.
Pin exact lock root/key/name/modes, five-second bound, old-output caps,
post-commit cleanup warning, recovery paths/modes/retention, and the current
single/pair destination modes.
Cover successful-restoration and unchanged-abort recovery cleanup, plus the
distinct pre-commit `cleanup-incomplete` result and retained-path report.
The API-boundary script compiles a normal installed Karda client, then proves
that external bytecode and native clients cannot name `Karda_publication`,
construct the private operation value, or reach a fault hook. It also scans the
resolved installed Karda library tree for exposed publication source,
interface, public CMI, or test authority. Dune implementation symbols inside
the installed `karda` executable are not a public API failure.

Pause producer A after its UPLC rename, start B, and prove B cannot enter the
commit region until A releases the lock. Reverse completion too. The test must
fail when the lock is removed. Public CLI tests independently compile both
sources and compare final bytes with the two exact baselines.

## Compatibility pins

Preserve byte-for-byte:

- no-`-o` UPLC followed by the current stamp on stdout;
- with-`-o` stamp on stdout;
- backend map bytes and top-level `"file" = SOURCE ^ ".uplc"`;
- package `cabol.karda`, executable `karda`, language version `0.0.0`, current
  compiler labels, `Surface.compile_auto` default, and no-fixture eval/cost
  behavior and exits.

These are guards, not endorsements. The user-decision slice owns any change.

## Race model

The guarantee covers cooperating publishers for the same canonical output set
and sequential replacements detected at explicit validation points. It does
not claim safety against any noncooperating concurrent mutation of a
destination leaf, whether accidental or hostile. All protected parent and
entry operations use the accepted descriptor-relative no-follow controller
substrate. Do not replace them with path-based check-then-use operations.

## Bounded gates

```sh
timeout 1200 nix develop -c dune build \
  @install \
  src/karda/karda_main.exe \
  test/karda/test_karda_publication.exe \
  test/karda/test_k1f_fc05_cli.exe
! find -L _build/install/default/lib/cabol/karda -type f | \
  rg -i 'karda_publication|test_karda_publication'
timeout 1200 nix develop -c bash test/karda/test_publication_api_boundary.sh
timeout 1200 nix develop -c dune exec test/karda/test_karda_publication.exe
timeout 1200 nix develop -c dune exec test/karda/test_k1f_fc05_cli.exe
timeout 1200 nix develop -c make test-karda
timeout 1200 nix develop -c make examples-karda
git diff --check
```

Stop on mixed generations, a reported failure that changes old outputs, an
unbounded lock wait, installed API expansion, compatibility-byte drift, or ACL
drift.

## Non-goals

- Crash atomicity or invisible two-file commit
- Stamp stream/spelling, actual-`-o` map provenance, package/name/version,
  default-route, or no-fixture behavior changes
- New artifacts or public APIs
- Co-authored-by or generated attribution trailers
