# GLM lane review dossier

- **cwd**: `/Users/angerman/Projects/zw3rk/cabol-pascard-route-consolidation-r1`
- **base**: `f5a74b7dffa3389f8a56fcdda24368824fc6290d`
- **tip**: `acf40a994`
- **branch**: `family/pascard-route-consolidation-r1`
- **when**: 2026-09-07T22:17Z

## Commits
```
acf40a994 fix(pascard): GREEN parse route seam via private Product_compile
bb6043d6c test(pascard): RED parse route ownership via public CLI
```

## Diffstat
```
 src/pascard/dune                           |   5 +
 src/pascard/pascard_main.ml                |  39 ++++-
 src/pascard/product_compile.ml             | 100 ++++++++----
 test/pascard/dune                          |  20 +++
 test/pascard/test_parse_route_ownership.ml | 241 +++++++++++++++++++++++++++++
 5 files changed, 374 insertions(+), 31 deletions(-)
```

## Paths touched
```
src/pascard/dune
src/pascard/pascard_main.ml
src/pascard/product_compile.ml
test/pascard/dune
test/pascard/test_parse_route_ownership.ml
```

## Working tree (src/test/examples)
```
```

## GLM log tail
```
Repair complete and committed GREEN. Handoff report:

**GREEN SHA:** `acf40a994726bd60610725ed51a2dd2e09ffa99e` (on `family/pascard-route-consolidation-r1`, base `bb6043d6c`, one commit, no trailer, **not pushed**)

**Focused result:** `test_parse_route_ownership` passes **6/6** (was RED with exactly the 3 expected failures at base; confirmed before implementing). Run with `PASCARD_PUBLIC_CLI=_build/default/src/pascard/pascard_main.exe` plus the stanza's `PASCARD_FC07_PORT` / `PASCARD_CANONICAL_EXAMPLE`, as the dune stanza injects.

**Changed paths (3 files, +113/−31):**
- `src/pascard/product_compile.ml` — added `select_current_route` (nongoal preflight + token-fold owner) as the one route rule; `compile_source_v2` and `check_source` now route through it (the redundant second token-fold in `menhir_check_source` is gone); added **private** `parse_source` / `parsed_current` — syntax-only, selected owner's diagnostic is final, no fallback. Design carried over from the dangling GREEN `f2ecc3eb8`, minus the public export.
- `src/pascard/pascard_main.ml` — `cmd_parse` now uses `Cabol_pascard.Product_compile.parse_source` and prints script-record parses as flattened host statement kinds. Types are the `Cabol_pascard.Ast`/`Pascore` **units**, not the `Pascard.Ast` facade (those are deliberately non-equal, guarded by the retired type-equality probe).
- `src/pascard/dune` — executable stanza gains `(flags (:standard -I src/pascard/.cabol_pascard.objs/byte))` (relative, as specified), so only the shipped CLI resolves the private CMI.

**`pascard.mli` unchanged:** confirmed — zero-line diff across the entire `f5a74b7df..HEAD` range. No new public facade value/type/module and no new compilation unit.

**Checks (all ran, all green):** focused test 6/6; `dune build @install` exit 0; `make examples-pascard` exit 0; full `make test-pascard` (includes frozen vectors FC00–FC07, PC03 installed API, route-consolidation, legacy probes) exit 0; `git diff --check f5a74b7df..HEAD` clean. No remaining checks for manager review. RED tests were not modified.
```

## Verification (`nix develop -c timeout 1200 make test-pascard`)
```
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
..............
Ran: 14 tests in: 1.67 seconds.
OK
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 5 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
........
Ran: 8 tests in: 0.95 seconds.
OK
..
Ran: 2 tests in: 0.11 seconds.
OK
.........
Ran: 9 tests in: 2.03 seconds.
OK
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
CPS optimizations: 1 substitutions
.
Ran: 1 tests in: 0.11 seconds.
OK
......
Ran: 6 tests in: 6.58 seconds.
OK
...
Ran: 3 tests in: 2.12 seconds.
OK
```
exit=0

## Middle-manager checklist
- [x] ACL respected: only `src/pascard` and `test/pascard` changed.
- [x] Tests drive the shipped `pascard parse` executable and installed facade.
- [x] RED and GREEN are separate commits with clear messages and no attribution trailer.
- [x] The repair meets the work order without changing `pascard.mli` or adding a unit.
- [x] Retired routes remain unreachable and are not claimed as product routes.

## Independent manager evidence

- The RED commit `bb6043d6c5a861b6db13a7d4f742914e0218e959` ran six cases and failed exactly the three repaired contracts: accepted FC07 source, owned malformed-FC07 diagnostic, and syntax-only admission of a type-invalid FC07 source. The canonical positive, canonical negative, and `check_source` census controls passed.
- The GREEN commit is exact `acf40a994726bd60610725ed51a2dd2e09ffa99e`. The worktree is clean. `git diff --check f5a74b7df..acf40a994` passes.
- Direct focused command: `PASCARD_PUBLIC_CLI=_build/default/src/pascard/pascard_main.exe nix develop -c timeout 600 dune exec test/pascard/test_parse_route_ownership.exe -- -runner sequential` — PASS 6/6.
- Existing focused route command: `PASCARD_PUBLIC_CLI=_build/default/src/pascard/pascard_main.exe nix develop -c timeout 600 dune exec test/pascard/test_ox_e01_e03_e09_route_consolidation.exe -- -runner sequential` — PASS 21/21.
- `nix develop -c timeout 1200 make test-pascard` — PASS, including 407/407 main cases and every focused stanza.
- `nix develop -c timeout 600 dune build @install` — PASS.
- `nix develop -c timeout 600 make examples-pascard` — PASS, seven examples.
- `src/pascard/pascard.mli` has a zero-line diff from `f5a74b7df` through the GREEN. No public facade value, type, constructor, module, or unit was added.
- Installed inventory remains exactly 21 public CMIs and 11 private CMIs. `Product_compile` remains in `.private`; there is no installed public or private CMI for `Parse`, `Smoke`, `Parse_rd*`, `Residual_sc_surface`, or `Vesting_portfolio`.
- A standard installed-source consumer of `Cabol_pascard.Product_compile.parse_source` fails as required because `Cabol_pascard__Product_compile` is not resolvable. The executable-only relative object include does not make the implementation callable to ordinary installed clients.
- The implementation selects the route once in private `Product_compile.select_current_route`. `compile_source_v2`, `check_source`, and private `parse_source` share it. Selected diagnostics are final. The FC07 syntax-only test proves `parse` does not hide typing/checking. No retired fallback was restored.

## Dispatch evidence

The first bounded run timed out at its original 1,800-second wall with exit 124 and a zero-byte GLM log. It left only the clean RED. Its rejected public-API draft survives as `/private/tmp/PASCARD-PARSE-DANGLING-GREEN-f2ecc3eb8.patch` (SHA-256 `d743afa4b423d732ea99c90cc93d9f8dc86bf47412838bdcd3679ad6675ba688`) and was not retained in the branch.

The directed repair used a 900-second wall and completed normally with exit 0. Its GLM log is 2,082 bytes and its wrapper log is 161 bytes. No process remains.

## Merge contract

The combined reviewed FE range is:

`ce064c609ffcab72eb949fe325699fc7a475dede..acf40a994726bd60610725ed51a2dd2e09ffa99e`

It is the 11 route-consolidation commits through `f5a74b7df`, followed by RED `bb6043d6c` and GREEN `acf40a994`. Apply the 13 commits in order; do not merge the divergent branch wholesale.

Approved PC03 is a prerequisite when applying only this range: `4aaedf84d..48405d3eb`, namely `b6257a00f`, `25f796622`, `ba39e9794`, `a5faef59e`, and `48405d3eb`. The branch carries patch-equivalent PC03 commits before `ce064c609`; apply one form only. The controller's already-reviewed source/coverage prerequisites must also precede the range. The controller grammar census must invoke the shipped CLI for both current syntax families through an explicit Dune binary dependency; a Canonical-v2-only migration is incomplete.

## Verdict

**PASS** for the complete PasCard FE range `ce064c609..acf40a994`.

The Sep-2 R2 retired-CMI and whitespace blockers are closed. The fresh public parse/check/compile ownership blocker is closed by the two repair commits. Controller grammar-census migration and integrated replay tests remain controller-owned composition work, not FE blockers in this reviewed range. No push occurred.
