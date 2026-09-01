# WORK ORDER — PasCard / restore honest FC01 post-S1 ceilings

**Lane:** `pascard`
**Cwd:** `/Users/angerman/Projects/zw3rk/cabol-pascard-fc01-ceilings-r1`
**Branch:** `family/pascard-fc01-ceilings-r1`
**ACL (write only):** `src/pascard/flagship_envelope.ml`,
`test/pascard/test_flagship_envelope.ml`
**Test target:** `make test-pascard`
**Planning base:** `f1153f91`; re-pin to the reviewed combined lane tip

## Prerequisites

Start after `WO-OX-PASCARD-MENHIR-CONFLICT.md` and the accepted real-Value
walk. Rebuild the exact final FC01 artifact before changing an assertion. A
Menhir infrastructure failure is not feature TDD.

## Goal

Restore four `Within_ceiling` assertions for the exact post-S1 FC01 product
artifact. Apply the already reviewed measured-value-plus-10% policy. Do not
remove ledger-shape checks, set-semantics deduplication, or O3 to meet an old
cap.

## Frozen measurement and caps

| Form | Reviewed bytes | Cap |
|---|---:|---:|
| Pretty UPLC | 50,769 | 55,846 |
| Compact UPLC | 10,321 | 11,354 |
| Flat | 1,035 | 1,139 |
| Double CBOR | 1,041 | 1,146 |

The same artifact's accepting PluC cost is CPU `22,910,541` and memory
`73,564`; the measured PluC version is `0.2.0` and PLC target is `1.1.0`. Its
source map is exact `Source_map_unavailable` with the recorded reason; it is
not a zero-byte map. Flat means the raw successful `pluc flat encode` bytes,
not validated Flat.

## Acceptance

1. In a fresh external Dune build directory, correct the stale characterization
   to 50,769/10,321/1,035/1,041. First prove the old caps still report
   `Ceiling_exceeded`. Then require four `Within_ceiling` verdicts and preserve
   that second red before changing production caps.
2. Bind the measurement to exact `Flagship_envelope.fc01_source`; public
   `Smoke.compile_source` and direct `Smoke.compile_program` parity; identical
   `build_fingerprint` across public, direct, accept, and reject runs;
   `effective_optimization = O3`; exact residual mode/stamp; Spending purpose;
   and raw Flat/double-CBOR derived from the same UPLC text. Do not add a public
   report field for the test.
3. Reproduce all four current byte values exactly. If any value differs after
   the prerequisites, stop and report the source/artifact/tool diff; do not
   silently re-pin.
4. Set exactly 55,846/11,354/1,139/1,146 and require four
   `Within_ceiling` results.
   Also require the accepting PluC CPU/memory values and the typed
   map-unavailable reason.
5. Preserve opposite-verdict vectors, native/artifact parity, determinism, and
   all current correctness checks. Do not weaken a parser, schema, evaluator,
   or optimization test to recover size.
6. Record this honestly as an installed evidence-policy change:
   `Flagship_envelope.measure` and JSON move from `Ceiling_exceeded` to
   `Within_ceiling`. Do not change a public type, signature, or report shape.
   Commit when the bounded gates pass.

```sh
ceiling_build="$(mktemp -d "${TMPDIR:-/tmp}/cabol-pascard-ceiling.XXXXXX")"
timeout 600 nix develop -c env DUNE_BUILD_DIR="$ceiling_build" \
  dune build test/pascard/test_flagship_envelope.exe
timeout 600 nix develop -c env DUNE_BUILD_DIR="$ceiling_build" \
  dune exec test/pascard/test_flagship_envelope.exe -- -runner sequential \
  -only-test 'flagship-envelope:5:native artifact and sizes'
timeout 600 nix develop -c env DUNE_BUILD_DIR="$ceiling_build" \
  dune exec test/pascard/test_flagship_envelope.exe -- -runner sequential
timeout 1800 nix develop -c make test-pascard
timeout 1200 nix develop -c make examples-pascard
timeout 1200 nix develop -c make test-family-native-identity
timeout 1200 nix develop -c make test-family-portfolio
git diff --check
```

## Non-goals

- Compiler/backend changes outside the two-file ACL
- Cap increases beyond the frozen measured-plus-10% policy
- Removing correctness layers or disabling O3
- Claiming a source map exists
- Calling raw Flat validated Flat
- Public report type, field, or signature changes
- Other PasCard syntax/default/property/audit work
- Editing outside the ACL
- Co-authored-by or generated attribution trailers

## Handoff

Leave the initial red and final green commands, exact source/artifact/tool
identities, all four measurements and verdicts, PluC cost, map state, commit
hash, changed paths, and final `git status --short`.
