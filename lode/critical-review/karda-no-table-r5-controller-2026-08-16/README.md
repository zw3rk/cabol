# Karda R5 — tabular dialect retired, implemented in-controller

Date: 2026-08-16

Controller branch: `audit/2026-06-17-findings`

Base before this round: `0661e19a`

Authority: `lode/language-family/m6/WO-KARDA-NO-TABLE-R5.md` (frozen spec), and
the user-approved breaking decision in
`GOAL-FOUR-LANGUAGE-COMPLETE-CONTRACT-COVERAGE-BEFORE-OPTIMIZATION-2026-08-14.goal`.

## Why the controller implemented this

The R5 work order requires a GLM frontend worker in an isolated Karda worktree
and says the controller must not edit Karda frontend paths. Both offload routes
were dead:

- ZCode/GLM returned **HTTP 401 invalid x-api-key**
  (see [`karda-no-table-r5-2026-08-14`](../karda-no-table-r5-2026-08-14/README.md));
- the codex account was **rate-limited until 2026-08-20**.

The user then instructed, verbatim: *"Don't use zcode. Just do everything
yourself with opus!"* That is an explicit, recorded authorization to override
the worker law for this task. It is an exception, **not** a repeat of the
2026-08-06 in-controller regression and not a precedent; `CLAUDE.md` records
the same thing at the point of the law.

Consequently the R5 acceptance clauses that depend on the offload process are
**not satisfied and are not claimed**: no dispatcher evidence, no
requested-vs-served model identity, no independent Luna manager reproduction,
and no fresh Sol xhigh reviewer. Everything below is single-agent work verified
by executed gates.

## What shipped

| Commit | Change |
|--------|--------|
| `4c8fd3c5` | `Migration` — the single owner of `KARD-E1008` |
| `82486dda` | boundary wired into `compile_auto` + CLI; examples and tests converted |
| `d184243a` | table parser, compiler, and `Table` API removed from the package |
| `258cde64` | C32 census reconciled with the retired dialect |
| `de76976e`, follow-up | sample parity evidence repointed |

### The boundary

`src/karda/migration.ml` is the sole owner of `KARD-E1008`, so the library and
the CLI cannot drift on the code or the message body. Detection is token- and
statement-aware, never a substring scan:

- `#`, `%`, `//` comments and string literal contents may mention retired words;
- an identifier that merely contains one (`table_total`, `TABLETOP`) is a name;
- retired forms are statement-leading `TABLE`, `ROW`, `SCHEMA`, `THRESHOLD`,
  `CONSTRAINT`, any non-vector `ASSERT`, and `SUM ( col )` anywhere.

`ASSERT <value> IN SIGNERS` stays valid for **any** credential. Canonical Karda
sums with `+/`, so `SUM(col)` is unambiguous.

`Surface.compile_auto` decides this first and fails closed. There is no
fallback into the table parser, so a malformed array program keeps its own
located array diagnostic — `array_showcase_malformed.karda` reports
`karda vector VALID-LOWER: need int`, never `KARD-E1008`. `compile`, `eval`,
and `cost` share that one boundary; the legacy table eval summary is gone.

### Unreachable, not merely refused

The table AST, parser, resolver, pretty printer, eval summary, and compiler
were deleted from `Surface` (586 lines), and the host `Table` IR left the build
and the facade. `table.ml` remains on disk as dormant, unbuilt migration
material; nothing but the facade ever referenced it. A **clean rebuild from an
empty `_build`** produces and installs no `Table` artifact. Two permanent
regressions now guard this instead of a one-off check.

`Array_core` and `Array_ir` are untouched, including internal data-model names
containing `table` or `row`.

## Gates executed

| Gate | Exit |
|------|------|
| `make test-karda` | 0 |
| `make examples-karda` | 0 |
| `make test-family-native-identity` | 0 |
| `make test-family-contract-coverage-audit` / `-self-test` / `check-...-generated` | 0 |
| `make test-family-contract-coverage` | 2 — honest RED, `EXPECTED-INCOMPLETE L0=32` |
| `make test-language-sample-parity-audit` / `-self-test` / `check-...-generated` | 0 |
| `make test-language-sample-parity` | 2 — intentionally RED, `non_example_cells=16`, unchanged |
| clean `dune build @install` from empty `_build` | 0 |
| `git diff --check` | clean |

The R5 suite (`test/karda/test_karda_migration.ml`, 19 tests) covers all seven
retired forms across `compile`, `eval`, and `cost` with non-zero exit, pure
stdout, no artifact written, and a diagnostic carrying the real path, line, and
column; the malformed-mate control; the installed-artifact and facade checks;
and directory scans proving no shipped example or family Karda source uses a
retired token.

Former positives were converted, not deleted, with inputs preserved: the
`compile_auto` TABLE equivalence, the empty-source legacy diagnostic, vector
whole-source strictness, the W5-009 CLI eval summary, K4 CLI compile, and the
tooling-cli legacy compile/eval/cost parity pair. 41 legacy-table test
functions and 8 `Table` host-IR functions were removed with the surface they
tested.

## Census reconciliation, and a correction it forced

Inventory is derived from tracked sources, so it moved: 115 sources to 109,
Karda 19 to 13, frontend 107 to 101. `karda_boundary` flipped from
`public_parser_accepts_table_syntax: true` ("observed blocker; parser
retirement not proven") to `false`.

The census classifier had frozen the signer exemption to the literal `"ben"`
fixture. That disagreed with the shipped language, which accepts
`ASSERT <value> IN SIGNERS` for any credential. The census now matches, which
reclassified four sources from `deprecated` to `frontend` — FC01 refund, FC02
`port_signer_only`, FC05 cancel, and `examples/karda/vault_s3_cancel` — none of
which was ever tabular. Two self-test assertions encoding the old exemption
were corrected rather than deleted; the discriminating negatives (trailing
token, table-form `ASSERT`, `ASSERT x IN TABLE`) all remain.

The C32 **semantic lock is untouched**: `EXPECTED_SEMANTIC_ROOT` still matches
and all 76 semantic and 54 ABI rows still observe their expected outcomes.
Inventory is not part of that root.

## FC00 × Karda is now empty, deliberately

FC00's Karda source was written in the tabular dialect. The work order forbids a
placeholder or a renamed rejected file, so it was **removed and not replaced**.
FC00 × Karda has no source until a real array-language FC00 exists. This is
recorded in `examples/karda/README.md` and reflected in the census counts.
There is no array-language "always accept" leg today, so writing one is real
language work, not a file move.

## Pre-existing failure found, not caused here

`make test` fails in `test_c01_agreement`, in two distinct ways:

1. Under `dune test` the CABOL fixtures are not found. The stanza declares no
   `deps`, so dune never copies `test/family/cabol/*.cabol`, and the test's
   root resolution falls back to `"."` while the cwd is inside `_build`. It
   only ever passed on a dirty build tree; a clean rebuild exposes it.
2. Run from the repository root, where the fixtures do resolve, two genuine
   semantic failures remain:
   `CABOL C01 accept -> unit; got Failure("unConstrData: expected Constr Data")`.

**Not attributable to this round.** `git diff --name-only 0661e19a..HEAD` over
that test's complete dependency set — `src/parser`, `src/cps`, `src/backend`,
`src/kernel`, `src/pascard`, `src/adabasic`, the test itself, and its fixtures
— is empty. The inputs are unchanged, so the outcome was the same before.

A partial fix (declaring the fixture tree as a dep) was written and then
reverted: it makes the fixtures available but does not repair the root
resolution or the missing `examples/` reads, and it would not change any
outcome. Left for a focused round.

## Still open

- R5's process clauses: independent manager reproduction and a fresh Sol xhigh
  reviewer of the complete diff.
- A real array-language FC00, to refill FC00 × Karda.
- `test_c01_agreement`, above.
- Spending S-02 closure and the separate Minting boundary; FC00–FC07 L1–L3
  across four languages; L4 publication and visual QA; the final 32-cell audit.

Nothing was pushed or deployed.
