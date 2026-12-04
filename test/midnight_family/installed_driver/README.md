# installed_driver: read-only installed-family probe controls

`scripts/test/midnight_family_installed.py` probes the five native CLIs
(`cabol`, `adabasic`, `pascard`, `karda`, `cardalog`) from an install prefix
with a read-only identity probe plus `check <Boolean fixture> --json`.
The identity probe is `<cli> version` for the four family CLIs and CABOL's
actual public `cabol --help` (CABOL has no `version`/`--version` route;
the help probe is recorded honestly as help, never as a version).
`test_installed_driver.py` holds small mock subprocess controls that call the
real driver entry points (`parse_args`/`main`/`run`) against disposable mock
executables. Mock reports never qualify an installed gate.

## Layout contract

- `--install-root` is a package out directory holding
  `bin/{cabol,adabasic,pascard,karda,cardalog}`.
- `--runtime-root` is the runtime package out directory holding
  `share/cabol/midnight/` (`node`, `runner.mjs`) and
  `bin/cabol-midnight-runtime`.
- Boolean fixtures under `test/midnight_product/boolean/` and
  `test/midnight_family/fixtures/` are the only valid installed-identity
  slice in this lane.
- `--map-cases` is future-compatible input for general qualification by Root:
  without the exact opt-in flag `CABOL_MIDNIGHT_MAP_READS=1` it is refused
  before any map work; with the flag it is recorded as
  deferred-pending-root-qualification and never executed here.

## Run

From the workspace root with a clean environment:

```bash
env -i PATH="$PATH" python3 -m unittest discover \
  -s test/midnight_family/installed_driver -p 'test_*.py'
```

No Dune, Nix build, proof server, network, or private material is involved.
The driver passes a PATH-only environment to children; the platform may add
its own locale/launcher entries (observed: `LC_CTYPE`, `PYTHONNOUSERSITE`).
Mocks assert PATH is present and no inherited secret/config key reaches the
child (no `CABOL_*`, `*SECRET*`, `*TOKEN*`, `*PASSWORD*`, `AWS_*`).
Each row records `probeKind` (`help` for CABOL, `version` otherwise)
with `helpReturncode`/`helpLine` or `versionReturncode`/`versionLine`
(first line only, truncated; never a synthesized version).
Row statuses: `pass`, `missing-cli`, `fixture-missing`, `version-failed`,
`version-timeout`, `help-failed`, `help-timeout`, `check-nonzero`,
`check-timeout`, `unparseable-check`,
`unexpected-check`. `sourceChecked` passes only when the check payload holds
JSON `true` (truthy strings/numbers are `unexpected-check`); nonzero check
output that is a list, scalar, or non-object error still records
`check-nonzero` without crashing. Row `invocations` and
`limits.invocations` count actual subprocess runs (version failure means one
run, missing CLI means zero). Each `run()` child lives in its own session:
timeout uses a bounded SIGTERM grace then SIGKILL of survivors, an early
leader exit still reaps TERM-ignoring grandchildren, and outer interruption
re-raises only after the owned group is terminated. Because default OS
SIGTERM delivery bypasses `BaseException` handling, `run()` additionally
installs a bounded SIGTERM handler for the call duration (preserved/restored
in `finally`). The handler never acquires the non-reentrant register lock:
it records `_SIGTERM_PENDING` and applies killpg/poll TERM-grace/KILL to
the lock-free `_ACTIVE_PGID` snapshot only (never `Popen.wait`). Ownership
is published to `_ACTIVE_PGID` before the locked bookkeeping set, pending
is checked immediately after spawn/registration so a SIGTERM inside `Popen`
or while the register lock is held cannot orphan the new child, and the
outer `finally` reaps, unregisters, restores the prior disposition, then
lets the process die by signal. No signal mask is installed, so children
inherit default TERM/INT handling. Boundary controls cover the ordinary
active child, the `Popen`-to-register spawn window (self-SIGTERM inside a
patched `Popen`), and SIGTERM while the register lock is held (must return,
not deadlock). CABOL help-route controls cover the actual `--help`
invocation/kind accounting, help-nonzero single-run accounting, and
help-timeout group cleanup. Report format version is
4 (CABOL `probeKind` help + `helpReturncode`/`helpLine`; v3 added per-row
`invocations`, strict `sourceChecked`, actual-run counts).
