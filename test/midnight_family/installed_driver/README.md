# installed_driver: read-only installed-family probe controls

`scripts/test/midnight_family_installed.py` probes the five native CLIs
(`cabol`, `adabasic`, `pascard`, `karda`, `cardalog`) from an install prefix
with read-only `version` and `check <Boolean fixture> --json` invocations.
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
Row statuses: `pass`, `missing-cli`, `fixture-missing`, `version-failed`,
`version-timeout`, `check-nonzero`, `check-timeout`, `unparseable-check`,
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
in `finally`) that cleans the actually ACTIVE owned group with killpg/poll
discipline, then restores the default disposition and lets the process die
by signal. Report format version is
3 (added per-row `invocations`, strict `sourceChecked`, actual-run counts).
