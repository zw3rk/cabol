# CABOL Stage 0 parser replay R12 — independent Astra review

Date: 2026-09-16. Verdict: **REJECT**. R12 repairs the R11 diagnostic-prefix
and infinite-timeout defects. The submitted parser observations match fresh
raw process output. However, the checker still normalizes newlines before
checking or hashing streams. Three malformed-diagnostic byte mutations pass
against the unchanged candidate. This blocks acceptance of the claimed
exact-byte parser evidence. It is a replay-checker defect, not a demonstrated
CABOL parser regression.

Reviewed package: `/tmp/cabol-parser-replay-r9-work`.
Pinned source commit: `e6827f7ef3aca40b685f08f7de10c36af280540e`.
Prior rejection: [R11 review](../cabol-stage0-parser-r11-astra-2026-09-16/REVIEW.md).
Input authority: [accepted R8 partial review](../cabol-stage0-semantic-r8-astra-2026-09-16/REVIEW.md).

| Input | Verified SHA256 |
| --- | --- |
| `parser-replay.json` | `a178eee7a98084f92c192ffca8f0d7d56312d46593f76a471e64c0e59a269013` |
| `MANIFEST-parser-replay-r12.json` | `e4df9b003ef65f4a3c1c3d26ab3ff02ceca75d4c15b9ac5bb0e4f67ece2071a6` |
| `VALIDATION-parser-replay-r12.json` | `9f0492f2accbf234c0626d881018aa4f20893c37da800bd566bbb3be0a1b7750` |

All 19 manifest entries match their byte lengths and hashes. The receipt's
six candidate, manifest, build-provenance and R8 input references match their
files. Source pins, executable digest, retained build log and scope fields
agree. The build provenance remains the retained R9 build; it was not rerun.

## Blocking finding R12-1 — Newline normalization defeats exact stream evidence

`check_parser_replay.py:103` calls `subprocess.run(..., text=True)`.
Python converts CRLF and CR line endings to LF while decoding stdout and
stderr. The exact diagnostic comparison at lines 118–119 and the hashes at
lines 122–123 therefore operate on normalized text, not the emitted bytes.
The producer has the same issue at `parser_replay.py:30–39`.

An independent Dune shim delegates version queries and every positive source
to the actual Nix Dune executable. Only the malformed-source invocation
emits the selected diagnostic bytes, with exit 1 and empty stdout. Each case
first passes the unchanged candidate with ordinary parser execution in the
same fixture. The shim does not run CABOL for the faulted malformed source.

| Change to otherwise exact malformed stderr | Unchanged candidate | Candidate recording actual changed bytes |
| --- | --- | --- |
| Replace every LF with CRLF | **Exit 0, PASS** | **Exit 3**, semantic mismatch |
| Replace every LF with CR | **Exit 0, PASS** | **Exit 3**, semantic mismatch |
| Replace only the header's first LF with CRLF | **Exit 0, PASS** | **Exit 3**, semantic mismatch |

The second candidate in each row changes both malformed observations and
their hashes, plus the summary, coherently. Both observations remain equal;
source bytes, paths, location, metadata, route and scope are unchanged.
The exact error is `supplied observations differ from fresh observations`.
Thus the checker accepts records that do not describe the raw process
streams and rejects records that do describe them. Under the promised exact
diagnostic grammar, these altered outputs should be setup failures, exit 2.

Separate binary-mode raw invocations confirm each emitted payload, exit 1,
empty stdout and the SHA256 below. Paths are longer in the review fixture,
so its canonical LF diagnostic is 629 bytes; the supplied package's original
diagnostic is 491 bytes.

| Fixture payload | Bytes | Raw stderr SHA256 |
| --- | ---: | --- |
| Canonical LF | 629 | `8ea66a113c3bd12bf519dda03be9415f79cdb49f91aba8d79b6429383823c81e` |
| Full CRLF | 645 | `2ea0037d58d93c9da05967cfdc381e7e781cc26c9618f08a22dc9b12e1744573` |
| Full CR | 629 | `4f0b33f66ebf70e7ec576c67bb1e09872b25b393620c169bb626cdd4c66e5034` |
| Header CRLF only | 630 | `850caea9f8c97150f9ce382e13b23a6ce21dcedf2ca25ce9cfcbf1764b0d6cc5` |

This does not attack SHA256 or the immutable manifest. The flaw precedes
hashing: distinct byte streams become the same string. Package authentication
was checked separately from deliberate mutation fixtures.

Capture stdout and stderr as bytes in both producer and checker. Compare the
complete diagnostic bytes and hash the raw bytes. If JSON stores decoded
text, decode explicitly without newline conversion and classify unusable
encodings as setup failures. Add paired CRLF, CR and mixed-line-ending
controls, with unchanged and coherently changed candidate records. Preserve
the actual parser's current diagnostic bytes.

## Confirmed diagnostic repair and receipt correction

R12's complete comparison binds the physical source path twice, line 25,
column 24, `Syntax error`, both source-context copies, carets, error details,
suggestions and all literal LF separators. Eleven independent paired cases
all return exit 2 with both an unchanged candidate and a candidate recording
the injected output coherently:

- Text joined to `Syntax error`, header-only EOF, a doubled header, an
  arbitrary suffix, a tool-error body, a tool-error suffix and an extra line.
- Wrong source path, wrong column, wrong source context and wrong caret.

Boundary controls correctly reject a missing final newline, exactly one
final LF, three final LFs, NUL suffix, Unicode suffix, a Unicode line
separator, trailing header space and a final space. Replacing only the first
LF with CR also rejects: because the following LF remains, the resulting
CRLF collapses a two-newline separator to one. The three distinct accepted
newline mutations above remain the exception.

The receipt's `parser_replay.malformed_diagnostic.one_final_newline: true`
is incorrect. Both raw original observations end with **two LF bytes**:

```text
     |                        ^\n\n
```

The pinned `src/parser/error_report.ml` appends `^\n` and then prints the
formatted string through `prerr_endline`. The checker also explicitly expects
`^\n\n`. Correct the receipt to describe this existing output; do not change
the parser or discard one newline to satisfy the receipt.

## Timeout and failure-classification checks

`env_timeout` now requires a finite value in `(0, 3600]`. Fifteen independent
paired CLI probes return setup exit 2 **before any subprocess invocation**:
`0`, `-0.0`, `-1`, `nan`, `NaN`, `inf`, `+inf`, `-inf`, `bad`, the empty
string, `1e9999`, `1e309`, `1e308`, `3600.0001` and `1e-9999`. The final
value underflows to zero and is rejected. Both Dune and OCaml metadata shims
record every invocation; all fifteen invalid runs leave no invocation
record. Valid `6e1`, `3.6e3`, `+60` and space-padded `60` each pass the full
checker after an ordinary same-fixture positive. The former infinity
traceback is repaired.

Separate paired probes return setup exit 2 for exit-1 infrastructure text
containing `AssertionError SEMANTIC_MISMATCH`, exit 17, SIGTERM, malformed
exit-0 output and a parser-process timeout. The timeout result specifically
identifies parser repeat zero and its 0.2-second bound. A complete diagnostic
injected against an expected-success record returns semantic exit 3. An
additional direct check uses the **real malformed parser output**: it passes
with expected exit 1, then raises `SemanticMismatch: unexpected parser exit 1`
with expected exit 0. Genuine syntax diagnostics remain semantic evidence.

A metadata-delegating shim that changes only the second positive observation
to `Contract: ALT` is rejected with exit 3. Its candidate records both actual
observations and sets `deterministic_repeat: false`; the failure is
`fresh parser observations are not deterministic`. Null/array malformed
parser records and missing `command`, `cwd` or `observations` each return
semantic exit 3 before any metadata or parser process starts.

## Schema and sensitivity coverage

The shipped semantic split passes **26 paired controls**. The separate setup
split passes **22 paired controls**: nine preserved setup cases, six new
invalid-diagnostic cases and seven new invalid-timeout cases. Every setup
fault returns 2; none is counted as a semantic refusal. The receipt's live
control arithmetic is correct: `26 + 9 + 6 + 7 = 48`.

The unchanged shipped schema script runs **362** mutations, all semantic
mismatches. Its docstring still says 286. It uses candidate-recorded replay
and version data and does **not** run an unchanged positive before each
mutation. Therefore the receipt's unqualified
`same_fixture_positive_before_fault: true` needs a scope clarification if it
is intended to cover the direct schema census as well as live controls.

A separate independent audit uses freshly captured raw observations and
actual tool versions. It runs an unchanged positive before every mutation:

| Independent direct-schema split | Paired mutations | Result |
| --- | ---: | --- |
| Wrong types, including object/array types and numeric/Boolean aliases | 245 | All exit 3 |
| Every declared field removed and an unknown field added for each normalized object group | 90 | All exit 3 |
| Empty, shortened and lengthened arrays for each normalized array group | 27 | All exit 3 |

The inventory has **370 nodes**: 45 objects, 23 arrays, 238 strings,
46 integers, ten Booleans and eight nulls. It has **86 normalized groups**,
including nine array and 63 scalar groups. All repeated positions in each
group are mutated together. Direct schema checks replace replay and metadata
in memory; physical source, executable and R8 input checks remain active.
These are 362 paired schema checks, not 362 fresh process replays.

Static review confirms exact keys and types throughout the root, R8 input
references, toolchain, route, instances, malformed source, parser records,
observations, diagnostic location, resolved/open dependencies and scope.
Source identities, order, full bytes, hashes and lengths remain constrained.
Command words, working directory, summaries and stream digests remain bound,
subject to the stream normalization defect above.

## Independent source, toolchain and parser evidence

All **4,896 tracked blobs and symlink targets** in the isolated snapshot
match the pinned Git commit. There are no additional source files outside
`_build`. The executable matches both candidate and retained build provenance:
`7a7b8e65658f1bb047b91a8119ea963a110066201e0d65ce0a79bddf3064291f`.
Actual tools report Dune **3.18.2** and OCaml **5.3.0**.

The retained build used `timeout --kill-after=5s 300`,
`DUNE_BUILD_WORKERS=1` and `dune build -j 1 src/cabol.exe`, exited 0 and
retained Menhir warnings. Its log and provenance agree. This review did not
rerun the build or establish reproducible compilation.

The public executable is declared as `cabol` in `src/dune`.
`src/cabol.ml:17` implements parsing through
`Parse.parse_and_validate_file`; the `Parse` CLI branch selects it.
Focused source inspection finds no fixture-name shortcut or result table.
Compiler and runtime routes were not invoked.

Each of the eight physical positive sources equals its complete accepted R8
assembly and hash. Their lengths are `[722,724,785,730,732,725,728,727]`.
Each was independently run twice, capturing binary streams, with:

```text
dune exec --no-build src/cabol.exe -- parse <source-file>
```

The cwd is `/tmp/cabol-parser-replay-r9-repo`. All 16 positive observations
have exit 0, empty stderr and exactly the source-bound success line plus
`Contract: NLT`. The malformed source is source zero with its unique
`ACCEPT.` changed to `ACCEPT BROKEN.`. Both observations have exit 1, empty
stdout and the complete 491-byte original diagnostic at the actual source
path, line 25, column 24. **All 18 complete raw observations and stream
hashes match the candidate and repeat identically.**

## Commands, evidence and limits

Raw evidence, immutable inputs, fixtures and review-only drivers are retained
at:

```text
/private/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-parser-r12-independent-review-jnhjyv3a
```

Files include `live-boundaries-results.json`, all injected `.stderr` files,
`live-diagnostics-results.json`, `independent-observations.json`, the 36 raw
stream files, `snapshot-inventory.json`, `schema-independent-results.json`,
both `shipped-*-results.json` files, `immutable-package/`, and package hashes.
Review fixtures relocate paths and update affected stream hashes. The
supplied package and source snapshot are unchanged.

Commands and outcomes:

- Supplied package: `timeout --kill-after=5s 90 python3 -B check_parser_replay.py`
  — exit 0.
- Review directory: `timeout --kill-after=5s 60 python3 -B source-review.py`
  — exit 0; 18 raw observations and 4,896 source entries verified.
- Review directory: `timeout --kill-after=5s 120 python3 -B split-review.py semantic`
  — exit 0; invokes the unchanged shipped semantic split, 26 positives and
  26 semantic refusals.
- Review directory, separate run:
  `timeout --kill-after=5s 120 python3 -B split-review.py setup`
  — exit 0; invokes the unchanged shipped setup split, 22 positives and
  22 setup failures.
- Fixture: `timeout --kill-after=5s 90 python3 -B schema_mutations_r12.py`
  — exit 0; shipped census reports 362 semantic mutations.
- Review directory: `timeout --kill-after=5s 90 python3 -B schema-review.py`
  — exit 0; 362 independent paired mutations all return 3.
- Review directory, four separate calls:
  `timeout --kill-after=5s 120 python3 -B live-review.py boundaries`,
  `timeout --kill-after=5s 120 python3 -B live-review.py diagnostics`,
  `timeout --kill-after=5s 120 python3 -B live-review.py timeouts`, and
  `timeout --kill-after=5s 120 python3 -B live-review.py classifications`
  — all driver exits 0; 12 boundary, 11 diagnostic, 19 timeout and 12
  classification cases. Boundary results explicitly record the three
  incorrect passes and three incorrect semantic classifications.
- Review directory: a `timeout --kill-after=5s 30 python3 -B` direct-check
  heredoc — exit 0; the genuine malformed diagnostic passes its expected
  exit and rejects an incorrect expectation. Result retained in
  `genuine-diagnostic-results.json`.

Independent live checker calls have 35-second bounds. Direct parser,
metadata and Git inventory calls have 15-second bounds. No heavyweight
build, monolithic suite, full lane gate, compiler-artifact producer, CEK
evaluator or runtime vector ran.

Two review-only attempts are excluded from the cited counts. The first
fixture relocation used an unresolved `/tmp` alias, doubled `/private` in
paths and failed its unchanged positive; it was corrected before the splits.
An initial independent schema run overlapped the start of a live fixture
run. The schema audit was rerun sequentially after that live run completed;
the cited 362 paired checks are from this clean rerun. No checker, package
input or product test assertion was changed.

All **21 supplied package files** have unchanged start/end hashes. The
migration ledger was already modified when review began. It was not edited
or staged. Its start/end SHA256 is
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Only this report belongs in the review commit. No push was performed.

The smallest next useful check is an immutable revision that captures and
hashes raw streams, rejects the three newline variants even with coherent
records, corrects the receipt's newline/pairing claims, and reruns the same
bounded split controls.

The submitted parser observations remain useful partial evidence. The byte
acceptance gap prevents this package from authorizing closure of
`dep:cabol-parser-execution`. `accepted: false` remains appropriate.
Compiler artifacts, source maps, `dep:cabol-uplc-route`, runtime evaluation,
`dep:cabol-runtime-vectors`, shell status and the remaining 518+ obligations
remain open. This review does not close Stage 0, qualify PREP_CEK or lift
Wave 6.
