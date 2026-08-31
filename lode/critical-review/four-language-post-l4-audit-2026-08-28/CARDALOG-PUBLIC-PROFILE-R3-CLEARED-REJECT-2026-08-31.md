# CardaLog public-profile R3 cleared review — REJECT — 2026-08-31

## Review identity

- Verdict: **REJECT**
- Review mode: cleared, independent, read-only, GPT-5.6-sol xhigh
- API lineage base: `cad86352cd8c9f539b420f7ecfdc8b05e4acda52`
- R3 start: `0444c15b88d05ffe9d44d78467852e00665dd2c3`
- Candidate head: `717d20232cb2a692a9d940904511c044064f19e6`
- Candidate tree: `30f47419a2a2c4ebf340d526a879e969f9fabe75`
- Worktree: clean

The review made no source, test, example, or build-system change.

## Finding

### HIGH — installed inferred interfaces exceed the approved API delta

The explicit `.mli` diff is correctly limited to
`Cardalog_tooling.compile_public_structured`, and the five rejected
`For_tooling` signatures are gone. The installed API test inventories only
explicit `.mli` files, however. It does not compare inferred interfaces.

The candidate changes public-library modules that do not have source `.mli`
files:

- `Family_ports` adds `try_compile_checked` and changes inferred signatures;
- `Surface` adds `compile_cardano_program_public`; and
- `Residual_sc_narrowing` changes its inferred interface.

These modules remain public in `src/cardalog/dune`, and their CMIs are
installed. The changes are visible through `Cabol_cardalog.Family_ports`,
`Cabol_cardalog.Surface`, and `Cabol_cardalog.Residual_sc_narrowing`. Thus the
installed API delta from `cad86352c` is wider than the single approved
`Cardalog_tooling.compile_public_structured` entry point.

Hide the new implementation entries behind explicit compatibility-preserving
interfaces or private modules. Retain a clean-archive comparison for every
installed module interface, including modules without source `.mli` files.

## Verified runtime behavior

- The prescribed focused gate passes 10/10.
- Atomic publication passes 15/15.
- All ten census routes compile silently and publish five coherent files.
- Direct and CLI diagnostics retain exact codes, phases, origins, and spans.
- Residual whitespace reports `CLOG-RESIDUAL-SC` at `4:1–4:1`.
- Source Map v3, emitted text, mappings, fingerprint, and blueprint agree.
- Alias coverage includes source/output, every output pair, normalized paths,
  inodes, symlinks, and future paths.
- Unwritable parents, validation failures, directory destinations, and forced
  rename failures 2–5 preserve the transaction and leave no residue.
- Filename, output-path, comment, predicate-name, and irrelevant-fact
  invariance pass; the source-operand mutation changes the artifact.
- `pluc` is bounded and contained.
- Legacy CLI and installed clients pass.

## Commit and gate evidence

- R3 RED `e5d3d8290` is tests-only and meaningful.
- GREEN `ff0cb6534` closes its runtime/API failures.
- Follow-up `717d20232` adds an API digest test, but misses inferred CMIs.
- `make test-cardalog`: 667 tests across 30 suites; pass.
- Five legacy examples: pass.
- Family portfolio: 27/27.
- Native identity: 4/4.
- Route census: 12/12.
- Aggregate public compile passes CardaLog and reaches the unchanged external
  Karda `--source` blocker.
- Clean archive: `@install`, 10/10, 15/15, API 2/2, full lane, and examples
  pass.
- ACL, `git diff --check`, trailer scan, and final status pass.

## Required R4 boundary

R4 must make the installed CMI surface exact, not only the explicit `.mli`
text. It must preserve every verified runtime property and return a clean
handoff for a different cleared reviewer.
