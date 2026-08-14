Stopped at the first hard gate.

- Required focused test command: exit 1 after ~3.2s.
- Cause: clean base has no `dune-project`; Dune 3.18 rejects existing Menhir stanzas.
- Source implementation: untouched.
- Test file: Checkpoint A fixture/RED changes only, uncommitted.
- `git diff --check`: passed.
- No commit or push.
- Pre-existing process remains: PID 99541, `timeout 14400s nix develop -c make check`.
