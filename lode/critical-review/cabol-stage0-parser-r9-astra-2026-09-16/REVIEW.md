# CABOL Stage 0 parser replay R9 — independent Astra review

Date: 2026-09-16. Verdict: **REJECT**. The real public parser replay works
for the submitted sources, but the checker accepts false process summaries
and diagnostic associations. It also counts tool/setup failures as semantic
refusals. These are evidence-validation defects; this review found no
parser regression in the bounded source sample.

Reviewed package: `/tmp/cabol-parser-replay-r9-work`.
Pinned source commit: `e6827f7ef3aca40b685f08f7de10c36af280540e`.
Input authority: [accepted R8 partial-tranche review](../cabol-stage0-semantic-r8-astra-2026-09-16/REVIEW.md).

| Input | Verified SHA256 |
| --- | --- |
| `parser-replay.json` | `3897db6addb8300c2899b9c353c5eedf8567187da2745c47b69c98684a8c852a` |
| `MANIFEST-parser-replay-r9.json` | `61d651d076644144c8db105c51755c58821f6f5036e2cdc1e6f4d833b39b9f0c` |
| `VALIDATION-parser-replay-r9.json` | `8cfd397e1027f677456c79868a62071df86678d4ae77bbdd09f9252cbedb14b7` |

All 18 manifest entries have their stated hashes and lengths. The three
copied R8 inputs match the accepted R8 hashes. All 20 files in the supplied
package remain byte-identical at review end. Mutation tests and
regeneration ran in separate review fixtures with unchanged copies of the
supplied builder, checker and sensitivity harness.

## Blocking findings

### R9-1 — Replay summaries are not bound to observed process results

`check_parser_replay.py:83–89` compares the supplied observation array with
fresh observations, then separately checks the positive summary's
`exit == 0` and empty `stderr`. It never establishes that those summary
fields describe the observations. The malformed branch at lines 103–111
has the same gap and also leaves its `stdout` unchecked. Its summary exit
need only be nonzero; its diagnostic column need only be positive; its
diagnostic path is unchecked.

Each following mutation had an unchanged, complete positive immediately
before it in the same fixture. Every mutation below returned **exit 0**
with the checker's normal PASS message while the real parser continued to
produce the original observations:

| Changed field | False supplied value |
| --- | --- |
| `malformed_negative.parser.exit` | `17`, while both observations contain `1` |
| `malformed_negative.parser.stderr` | `other-file.cabol:9:2: Syntax error: invented\n` |
| `malformed_negative.parser.stdout` | `invented standard output\n`, while both observations are empty |
| `malformed_negative.parser.diagnostic_location.column` | `99`, while the real diagnostic says `24` |
| `malformed_negative.parser.diagnostic_location.path` | The valid `instance-00.cabol` path |

A further controlled fault proves the outcome gap affects positive
acceptance as well. A review-only `dune` shim prints
`injected Dune setup failure` to stderr and exits 17 on every invocation.
The mutated candidate records those actual failed observations, including
their correct stream hashes. Its positive summaries retain exit 0 and
empty stderr; their stdout fields are changed to the actual empty stdout.
The malformed summary retains its original exit 1 and syntax diagnostic.
**The unchanged checker returns exit 0 and claims all nine sources were
replayed successfully**, although none of the 18 attempts invoked CABOL.
The shim is an explicit review fault injection, not part of the candidate
or a claim about the real Nix Dune executable.

The `deterministic_repeat` checks also require only the literal `true`;
the checker never compares observation zero with observation one. The real
submitted observations do repeat deterministically, as independently
verified below. This missing comparison is a code finding; a separate
alternating-output mutation was not run.

**Required repair:** derive or completely validate each summary against
the independently observed result. Require both observations to agree,
check actual positive exit 0/empty diagnostics and malformed exit 1, and
derive the diagnostic path, line and column from the actual malformed
stderr. Bind its exact path and the expected line 25, column 24. Add paired
tests for the false summaries and coherent failed-observation case above.

### R9-2 — Setup failures can satisfy the semantic-negative predicate

At `test_parser_replay.py:33–37`, any nonzero checker exit whose stderr
contains `AssertionError` counts as a semantic refusal. Checker exceptions
are uncaught at `check_parser_replay.py:130–131`, so semantic mismatches,
missing files and malformed JSON all exit 1. Two paired fault probes show
the marker rule is unsound:

1. With an unchanged candidate, the Dune shim above causes an observation
   comparison to raise `AssertionError` at checker line 85. The shipped
   `check(False)` accepts this tool setup failure as semantic evidence.
2. In a complete fixture named `AssertionError-path-fixture`, the shipped
   `check(True)` first passes. Removing `sources/instance-00.cabol` then
   produces `FileNotFoundError`, with no actual assertion exception. The
   traceback contains the fixture path. The shipped `check(False)` again
   returns successfully because that path contains `AssertionError`.

For comparison, a missing source and malformed JSON in a fixture without
the marker both return exit 1 without the assertion marker. The fault is
the classification rule, not a claim that every setup failure passes it.

**Required repair:** give semantic refusals and setup/tool failures stable,
distinct statuses, following the R8 distinction. Classify abnormal tool
execution before comparing semantic observations. Make the negative
predicate require the semantic status, not a substring anywhere in stderr.
Retain same-fixture positives for missing-file, misleading-path, malformed
JSON and tool-failure controls. No setup failure may contribute to the
semantic-refusal count.

### R9-3 — Toolchain metadata and several schema fields escape validation

The checker verifies the toolchain commit, snapshot path, executable path
and current executable digest at lines 58–62. It does not check either
version field or the exact toolchain key set. Supplying
`dune_version: "0.0-invented"` and
`ocamlc_version: "0.0-invented"` together passes after a valid positive.
Adding an invented toolchain field also passes. These fields purport to
identify the replay environment and must not accept invented values.

The malformed parser object lacks the exact key-set check used for valid
instances. Adding an unknown field there passes. A further paired grouped
probe replaces index 0 with `false`, length 722 with `722.0`, the positive
summary exit 0 with `false`, the malformed summary exit 1 with `true`, and
the location integers with `25.0`/`24.0`. The unchanged checker accepts all
these aliases together. This extends the evidence schema without the
exact-type protection added in R8.

**Required repair:** validate all declared toolchain metadata against the
actual pinned replay environment and provenance. Apply exact record keys
and exact integer/Boolean types consistently to this new schema. Add
paired metadata, unknown-field and numeric-alias tests. This review did not
perform a full recursive mutation census of the R9 schema.

## What the independent replay confirms

The isolated directory `/tmp/cabol-parser-replay-r9-repo` is an archive
snapshot, not a Git worktree. Independent Git-blob hashing confirms all
**4,896 tracked blobs and symlink targets** match the pinned commit. There
are no extra source files outside `_build`. The executable digest matches
the candidate and provenance:
`7a7b8e65658f1bb047b91a8119ea963a110066201e0d65ce0a79bddf3064291f`.
Actual Nix tool versions are Dune 3.18.2 and OCaml 5.3.0.

Inspection of the build tree finds 559 byte-identical source copies. The
one differing overlapping file is `src/parser/parser.conflicts`, produced
by the Menhir `--explain` rule. An initial overbroad copy-equality check
stopped at that file; the retained inventory records the difference
explicitly. This is separate from the clean source archive comparison.
The retained build command is bounded by
`timeout --kill-after=5s 300`, uses `DUNE_BUILD_WORKERS=1` and
`dune build -j 1 src/cabol.exe`, and reports exit 0. Its authenticated log
contains the stated Menhir conflict warnings. This review inspected that
receipt and existing build; it did not repeat the build or independently
prove binary reproducibility.

`src/dune` declares the normal executable `(name cabol)` with
`(public_name cabol)`. `src/cli_args.ml:324` maps `parse` to the `Parse`
command, and `src/cabol.ml:769` dispatches it to `parse_command`.
At lines 17–28 that command calls `Parse.parse_and_validate_file`, prints
the parsed contract metadata and exits 0 on success, or prints the parser
error and exits 1. The parser reads the supplied file, preprocesses it,
runs the lexer/Menhir parser, expands types and validates the program.
This is the ordinary public parser route. It does not execute the compile
or runtime commands. Route inspection and focused searches found no
exact-source hash table, fixture-name shortcut or expected-outcome table
on this path.

An independent source probe compares each physical source with the full
accepted R8 `result` bytes and digest, then invokes exactly:

```text
dune exec --no-build src/cabol.exe -- parse <source-file>
```

The working directory is the pinned archive snapshot. All eight sources
have their stated lengths `[722,724,785,730,732,725,728,727]` and exact R8
hashes. Each runs twice with exit 0, empty stderr, and the correct
`Successfully parsed: <source-file>` / `Contract: NLT` output. All 16 full
process observations, including stream digests, match the candidate.

The nearby malformed source is exactly source zero with its unique
`ACCEPT.` changed to `ACCEPT BROKEN.`. Both runs return exit 1 and empty
stdout. The full stderr matches the candidate, including the correct
physical source path, line 25, column 24, syntax message and source context.
The current CLI repeats its location/context in that diagnostic; the
candidate preserves those actual bytes.

Four further source-sensitive controls run twice each:

| Source change | Observed result |
| --- | --- |
| Change `MOVE -3` to `MOVE -431` | Exit 0, empty diagnostics |
| Change both contract names from `NLT` to `REVIEWR9` | Exit 0; output names `REVIEWR9` |
| Add a leading newline to the malformed source | Exit 1; location moves to line 26, column 24 |
| Repair `ACCEPT BROKEN.` back to `ACCEPT.` | Exit 0, empty diagnostics |

These probes establish that the actual route responds to supplied source
bytes. They do not establish complete parser coverage. Separate fixture
regeneration reproduces the candidate exactly after normalizing relocated
paths and the corresponding output hashes.

## Controls, commands and limits

The original immutable checker passes. The exact shipped sensitivity
harness also passes in a separate regenerated fixture: source substitution,
fabricated observation, wrong global route and direct-library route all
refuse there. The passing harness does not cover the blockers above.

The focused driver runs **24 same-fixture positives**. Its 20 ordinary
candidate mutations produce nine unexpected passes and 11 expected
refusals. Separate faults cover missing source, malformed JSON and Dune
exit 17; the coherent failed-observation mutation produces the tenth
unexpected pass. Additional shipped-predicate probes demonstrate the
misleading-path and Dune-setup misclassifications described in R9-2.
Expected refusals include false positive summaries, first/second/raw
malformed observations, global and per-instance routes, direct-library
bypass, swapped assembly association, wrong malformed line and false
closure of the artifact dependency. Observed setup failures are reported
separately, not counted as semantic-negative evidence by this review.

Raw evidence is retained at:

```text
/private/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-parser-r9-independent-review-ptf7divs
```

It includes unchanged copied tools, regenerated fixtures, every mutated
candidate, paired stdout/stderr, the injected Dune script, exact command
records, pinned snapshot inventory, toolchain/build-copy inventory, full
independent source observations and immutable start/end hashes. Candidate
mutations intentionally leave the immutable original manifest untouched;
package authentication was checked separately.

Commands and outcomes:

- In the original package,
  `timeout --kill-after=5s 90 python3 -B check_parser_replay.py`: exit 0.
- In the separate fixture,
  `timeout --kill-after=5s 90 python3 -B parser_replay.py`: exit 0;
  path-normalized output is identical.
- In that fixture,
  `timeout --kill-after=5s 90 python3 -B test_parser_replay.py`: exit 0;
  the four supplied controls pass.
- Review `focused-probes.py` ran under
  `timeout --kill-after=5s 180 python3 -B` with its absolute evidence path:
  exit 0; this means the probe driver completed, including the unexpected
  checker acceptances above. Each checker call has an outer 45-second
  bound.
- Review `source-probes.py` ran under
  `timeout --kill-after=5s 60 python3 -B` with its absolute evidence path:
  exit 0; all 26 independent parser observations meet their expectations.
  Each direct parser call has a 15-second bound.
- The shipped-predicate fault probes use
  `timeout --kill-after=5s 60 python3 -B -c` to call
  `test_parser_replay.check(True)` or `check(False)` in the second fixture.
  Positives pass; both setup faults are incorrectly accepted by
  `check(False)`. Exact arguments and outputs are in
  `setup-predicate-results.json`.

No compiler artifact route, CEK evaluator, runtime vector, full lane gate
or heavyweight build ran during this review. The retained build command
was not rerun because this task requested focused replay and review of the
existing pinned build. The smallest next useful check is a new immutable
candidate replay with paired regressions for R9-1 through R9-3.

The candidate honestly retains `accepted: false` and keeps
`dep:cabol-uplc-route` and `dep:cabol-runtime-vectors` open. That boundary
is correct. Until the verifier defects are repaired, this package must
not authorize the proposed parser dependency closure. The independently
confirmed raw parser observations may be retained as partial evidence.
Compiler artifacts, source maps, runtime outcomes, shell propagation,
global census/route obligations and Stage 0 completion remain open. This
review does not qualify PREP_CEK or lift Wave 6.

The migration ledger was already modified at review start. It was neither
edited nor staged; its start/end SHA256 is
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Only this report is included in the review commit. No push was performed.
