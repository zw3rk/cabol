# Karda public-profile R3 cleared review — REJECT — 2026-09-01

## Review identity

- Verdict: **REJECT**
- Review mode: cleared, independent, read-only, GPT-5.6-sol xhigh
- Candidate base: `8268df20fba5019b4320a767c29a20b5b010bea3`
- Prior rejected head: `cdb3f86decfac4e645e3220a69983b022e946730`
- R3 head: `24171b97c22cebeb4696a32b696e39d0c6585f3e`
- R3 tree: `21d78f248edf449d1e44f15b10015c33c07d99ab`
- Worktree: clean

The review made no source, test, example, or build-system change. ACL,
attribution-trailer, and `git diff --check` checks pass.

## Findings

### HIGH — published blueprint `compiledCode` is not decodable

The publisher accepts nonempty output from
`pluc --echo --output-format flat` and double-CBOR wraps it without validating
that the bytes are one Flat UPLC program.

For the installed FC00 route, double-CBOR unwrapping yields 162 bytes. They
exactly equal the direct `pluc` output, but this command rejects them:

```text
pluc --input-format flat --parse-only blueprint.flat
Parse error: Extra data after program
```

The retained test repeats the same encoding and compares the two invalid byte
strings. It does not decode or validate `compiledCode`.

Production must publish one valid Flat program or refuse before publication.
The retained test must unwrap and parse the code through the contained `pluc`
boundary, prove correspondence with the same published UPLC, and reject
malformed or extra data.

### MEDIUM — owned-lowering diagnostic has `Typing` origin

The direct output-aware route reports:

```text
syntax   KARD-E2001 Parser   2:1-2:1
typing   KARD-E2304 Typing   1:5-1:23
lowering KARD-E2216 Typing   1:1-1:25
```

The owned-lowering refusal must use `Lowering` origin. An unqualified
`refuse error` reaches the default Typing conversion. The R3 comparison pins
codes and spans, but never asserts the direct origins.

## Verified R3 improvements

- Output-aware FC00 records exactly one `Canonical_parse`, one `Check`, and
  one `Lower_family` through real instrumentation.
- The canonical AST is prepared once and passed with `~program`.
- Pretty, compact, map, and fingerprint exactly equal backend fields and do
  not gain a trailing LF.
- All ten production-census routes publish silently.
- Source Map v3 ownership and requested source/output identity pass.
- Alias, inode, destination, unwritable-parent, rollback, sentinel, and
  residue checks pass.
- Contained `pluc`, mutation, and all invariance checks pass.
- The publisher is private and absent from the installed package.
- Only `Surface.compile_located_for_output` is additive in the public API.
- The compact no-Git API manifest passes in a clean archive.

## TDD and gate evidence

- RED `70a3bfa7e25da58370c0dbe939a7fc5529ffd7c8` meaningfully fails the exact
  byte checks and the duplicate-stage handshake.
- GREEN `24171b97c` closes those failures, but its blueprint and origin tests
  are incomplete as described above.
- Named and profile suites: 23/23.
- Publication: 2/2.
- Named gate: 1/1.
- Installed API/client: 7/7.
- `@install`, full Karda, and five examples: pass.
- Family portfolio: 27/27.
- Native identity: 4/4 with zero skips.
- L4 route runner: 12/12.
- Clean archive: `@install`, 23/23, 2/2, 1/1, and 7/7 pass.
- Aggregate public compile reaches the unchanged external CardaLog
  `--source` blocker.

## Required R4 boundary

R4 must publish and retain proof of decodable blueprint code, preserve
`Lowering` origin for the owned refusal, and explicitly assert all three direct
diagnostic origins. It must keep every independently verified R3 improvement.
