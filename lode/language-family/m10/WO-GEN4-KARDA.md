# WO GEN-4 Karda

ACL: `src/karda` `test/karda` `examples/karda`

Karda has no function syntax. GEN-4 is **public `karda compile FILE`**
as the product owner.

## Do now

1. `karda compile FILE` (no `--flagship`, no `--beneficiary` /
   `--custodian` / `--minimum` / `--deadline`) must compile a GEN-1/GEN-3
   signer+paid source via `Surface.compile_auto`. Tests may drive
   `karda_main.exe` (dune `setenv` like AdaBasic GEN-1).

2. `--flagship fc05` must **not** be required for that compile. If
   `--flagship fc05` remains in the CLI, it must not demand the four
   factory PKH/int flags when the source already states the policy
   (literals or `datum.<field>`). Optional overlay: compile via
   `compile_auto`. Contradictory CLI flags vs source still fail-closed.

3. `x: 1; require x >= 1` still KARD-E2213. Unknown `--flagship` value
   still errors.

4. GEN-2 owner/unlock datum fields still compile without `--flagship`.

## Tests

- − CLI `karda compile` of renamed signer+paid (GEN-1 graph) with only
  `-o` emits UPLC; eval accepts/rejects as GEN-1.
- + same source via `compile_auto` still works.
- + `--flagship fc05` without factory flags on a datum-bound
  owner/unlock (or beneficiary/deadline) source either compiles via
  compile_auto or is a located “optional overlay” error that does **not**
  say factory flags are required for public compile. Prefer compile.
- − tautology `x: 1; require x>=1` still fail-closes.

Focused dune tests + commit.
