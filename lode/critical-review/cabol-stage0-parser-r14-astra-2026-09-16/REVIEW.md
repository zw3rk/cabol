# CABOL Stage 0 parser replay R14 — independent Astra review

Date: 2026-09-16. Verdict: **ACCEPT for the bounded parser-execution evidence**.
R14 closes R13-1: the checker requires the complete source-derived success
record, compares unchanged raw bytes, and rejects coherent unusable output
as setup failure, exit 2. Fresh parser output matches the frozen candidate.
No blocking defect was found in the requested boundary. One nonblocking
receipt count error is recorded below; its value is not accepted as accurate.

Reviewed package: `/tmp/cabol-parser-replay-r9-work`.
Pinned source commit: `e6827f7ef3aca40b685f08f7de10c36af280540e`.
Prior reviews: [R12](../cabol-stage0-parser-r12-astra-2026-09-16/REVIEW.md),
[R13](../cabol-stage0-parser-r13-astra-2026-09-16/REVIEW.md).
Input authority: [accepted R8 partial review](../cabol-stage0-semantic-r8-astra-2026-09-16/REVIEW.md).

| Frozen input | Verified SHA256 |
| --- | --- |
| `parser-replay.json` | `eadad8eeb857d52b669f9057657d01a1b08adfe1d67f0f47e6aceff733567f4e` |
| `MANIFEST-parser-replay-r14.json` | `18a40ebf2d198b2acc10562bef20623459ec5032a75787bc3ce83a2f63636831` |
| `VALIDATION-parser-replay-r14.json` | `f9e51b1bf56285402bc879a16a8350a8b85aca0a5b363df7ff00b735a837a46a` |

All 19 manifest entries match their lengths and digests. All six receipt
references match the candidate, manifest, build provenance and R8 inputs.
Source pins, executable and build-log hashes agree. All 21 supplied package
files retain their start hashes.

## Complete success record verified

`check_parser_replay.py:89` reads the physical source with strict UTF-8,
requires one `CONTRACT-ID`, rejects author/version metadata for this locked
fixture, and derives exactly:

```text
Successfully parsed: <physical path>\nContract: <CONTRACT-ID>\n
```

At line 132, exit 0 requires byte equality with that entire record and empty
raw stderr **before** candidate observation comparison. There is no prefix,
truncation, alternate newline, legacy-record or optional-metadata fallback.
The producer enforces the same complete record before writing its candidate.
The pinned `src/cabol.ml:17–25` prints the source path and parsed metadata
name; these eight R8 sources declare `CONTRACT-ID. NLT.` without author or
version fields. The check therefore matches the exact applicable CLI output.

An independent Dune shim delegates metadata and unaffected parser calls to
the real Nix tools. Faulted source-zero invocations emit chosen raw bytes,
exit 0 and empty stderr. Every fault has a complete unchanged positive in
the same fixture, with the same shim path, immediately before it. For every
UTF-8 payload, the fault is checked against both the unchanged candidate and
one recording the injected bytes coherently in both observations, their raw
SHA256 values and the summary. Sources, route, metadata and scope stay fixed.

| Independent success-output group | Paired cases | Outcome |
| --- | ---: | --- |
| Tool-error prefix/suffix, NUL suffix, missing final LF, empty contract at EOF or before LF, arbitrary output, trailing space, extra LF | 18 | All exit 2 |
| Wrong physical path, wrong contract, duplicate path/contract lines, duplicate record, header-only output, contract trailing space, extra author/version lines | 18 | All exit 2 |
| Full CRLF, full CR, mixed endings in either line, leading/embedded NUL, invalid UTF-8, Unicode line separators, BOM prefix | 17 | All exit 2 |

This is **53 true same-fixture pairs across 27 distinct raw payloads**.
The non-UTF-8 payload has no strict UTF-8 JSON representation and is tested
against the unchanged candidate; the other 26 each have both record modes.
Separate binary-mode shim invocations verify every payload's actual bytes,
exit 0, empty stderr and raw digest. Coherent records cannot convert invalid
process output into accepted parser evidence.

Additional direct public-parser checks use three independent filenames,
including `AssertionError SEMANTIC_MISMATCH.cabol` and
`malformed-nearby.cabol`, with source contract names `PROBE-7`, `ANOTHER_9`
and `THIRD`. Both producer and checker derive the corresponding output from
the physical source. The real parser output and two checker repeats match.
Missing/duplicate contract declarations, author/version metadata and invalid
source UTF-8 fail derivation as setup failures. Filename association remains
part of the locked R8 provenance, but neither CLI nor success recognition
dispatches the output by fixture name or a hardcoded `NLT` table.

## R13 foundations retained

Both producer and checker capture process streams with `text=False`, decode
strict UTF-8, and hash the original byte objects. No newline conversion or
replacement decoding occurs. The revised receipt correctly states the order:
capture, strict decoding, then digesting the unchanged raw bytes.

Both original malformed observations are exactly **491 bytes**, contain
16 LF bytes and no CR, and end with **two LF bytes**. The diagnostic binds
both copies of the physical path, line 25, column 24, error text, context,
carets, suggestions and separators. Independent live paired controls pass:

- Eight newline controls: full CRLF, full CR, header CRLF and mixed endings,
  each with unchanged and coherent candidate records; all exit 2.
- Thirteen byte-boundary controls: NUL, invalid UTF-8, trailing space, one
  missing final byte, an extra LF, both final LFs missing, and a visible
  suffix; all exit 2. All except invalid UTF-8 have both record modes.
- Twelve diagnostic-shape controls: joined error text, header-only EOF,
  duplicated header, tool-error suffix, arbitrary suffix and an extra line,
  each in both record modes; all exit 2.

The relocated diagnostic is longer because its physical path is longer.
These mutations derive from freshly generated final-source observations,
not owner-provided test receipts. Direct producer capture preserves injected
CRLF as 507 original-path bytes with raw SHA256
`1d893e57539afc383fea894b54c798d03cdc1ad86fef5886ccde9bf2d8fb61ad`.
Injected invalid UTF-8 is refused. Five additional paired producer-main
controls reject the four former R13 prefix exploits and malformed CRLF,
without writing an altered candidate.

Fifteen invalid timeout values return setup exit 2 **before any Dune or
OCaml invocation**, confirmed by both tool invocation logs: `0`, `-0.0`,
`-1`, `nan`, `NaN`, `inf`, `+inf`, `-inf`, `bad`, the empty string, `1e9999`,
`1e309`, `1e308`, `3600.0001`, and `1e-9999`. Valid `6e1`, `3.6e3`, `+60`
and space-padded `60` pass after their same-fixture positives.

Independent paired faults return setup exit 2 for exit-1 infrastructure
text containing `AssertionError SEMANTIC_MISMATCH`, exit 17, SIGTERM,
unrelated exit-0 text, a parser timeout and a contract name inconsistent
with the source. The timeout identifies repeat zero and its 0.2-second bound.
A complete source-bound syntax record against an expected-success record
returns semantic exit 3. The **real** malformed output separately passes
with expected exit 1 and raises `SemanticMismatch: unexpected parser exit 1`
with expected exit 0. Genuine syntax rejection remains semantic evidence.

Only the candidate's existing `...parser-replay.r13` data schema is accepted.
The R14 package strengthens validation without changing that frozen record
schema. R9 and R12 schema values return exit 3 before any tool invocation.
No alternate schema or output-format fallback was found.

## Schema pairs and receipt erratum

The unchanged shipped schema harness executes exactly `[positive, mutation]`
**362 times**. Every positive passes and every mutation raises
`SemanticMismatch`; setup failure is never counted as a semantic refusal.
An independent census also regenerates and passes 362 pairs using freshly
captured binary observations and actual versions: 245 type mutations,
90 missing/unknown-key mutations and 27 array-length mutations.

Its inventory is 370 nodes: 45 objects, 23 arrays, 238 strings, 46 integers,
ten Booleans and eight nulls. There are 86 normalized groups, including nine
array and 63 scalar groups. Repeated positions are mutated together. These
are direct schema checks with replay and metadata substituted in memory;
physical source, executable and R8 checks remain active. They are not 362
fresh process replays.

The unchanged shipped semantic split passes **26 positive/refusal pairs**.
The shipped setup split passes **37 pairs**: nine preserved setup controls,
15 malformed-diagnostic controls, six success-output controls and seven
invalid-timeout controls. All refusal codes match their required class.

**Nonblocking receipt erratum:**
`verification.red_controls.invalid_diagnostic_setup_controls` says **21**,
but there are **15** malformed-diagnostic controls. The separately listed
six success controls account for the difference. The receipt's total of
63 live controls is correct: `26 + 9 + 15 + 6 + 7 = 63`. Reading the 21 as
additional diagnostic controls would double-count the six success controls.
This review accepts the independently observed split above, not that field.
The frozen receipt was not edited. This arithmetic label does not weaken
byte acceptance or change any parser observation.

## Source, build and regeneration

All **4,896 tracked blobs and symlink targets** in the isolated source
snapshot match the pinned Git commit. No extra source files exist outside
`_build`. The executable digest matches candidate and retained provenance:

```text
7a7b8e65658f1bb047b91a8119ea963a110066201e0d65ce0a79bddf3064291f
```

Actual tools report Dune **3.18.2** and OCaml **5.3.0**. The retained build
used `timeout --kill-after=5s 300`, `DUNE_BUILD_WORKERS=1` and
`dune build -j 1 src/cabol.exe`; its recorded exit is 0. Its matching log
retains Menhir conflict warnings. This review did not rerun that build or
establish reproducible compilation. `src/dune` declares the public `cabol`
executable, whose parse route calls `Parse.parse_and_validate_file`.
Focused CLI/parser inspection found no replay shortcut or fixture table.

All eight physical positives equal their complete accepted R8 assemblies
and hashes; lengths are `[722,724,785,730,732,725,728,727]`. The malformed
source changes source zero's unique `ACCEPT.` to `ACCEPT BROKEN.`. Each was
independently executed twice with binary capture through:

```text
dune exec --no-build src/cabol.exe -- parse <source-file>
```

The cwd is `/tmp/cabol-parser-replay-r9-repo`. All 16 positive runs have
exit 0, empty stderr and the complete source-derived stdout. Both malformed
runs have exit 1, empty stdout and the exact diagnostic. **All 18 raw
observations and digests match the frozen candidate and repeat identically.**

The unmodified final R14 producer regenerated the review fixture. Its
candidate matches the frozen candidate after physical-path relocation and
recomputation of affected stream digests. All four producer/checker/test
scripts remain byte-identical to the frozen package. One review-only
comparison initially used the `/tmp` alias instead of its `/private/tmp`
physical path and failed; correcting that comparison established exact
agreement. No candidate or product assertion changed, and that failed
comparison contributes no passing test count.

## Commands, evidence and limits

Review-only drivers, immutable package copy, fresh fixture, raw streams,
payloads, coherent candidates, invocation logs, hashes and results remain at:

```text
/private/tmp/cabol-parser-r14-independent-review-20260916
```

All commands below exit 0. `python3` resolves to the Nix Python environment.
The sequential batch driver uses its exact `sys.executable`, shown here as
`PY` for readable commands:

```sh
PY=/nix/store/36mw05y4716wakn3j9zgbm7wp2bbdly2-python3-3.12.10-env/bin/python3.12
```

| Cwd | Exact command | Outcome |
| --- | --- | --- |
| Supplied package | `timeout --kill-after=5s 90 python3 -B check_parser_replay.py` | Full unchanged replay passes |
| Review directory | `timeout --kill-after=5s 60 python3 -B source-review.py` | 18 raw observations, 4,896 entries and frozen bindings verified |
| Review `fixture/` | `timeout --kill-after=5s 60 python3 -B parser_replay.py` | Final producer regenerates the candidate |
| Review directory | `timeout --kill-after=5s 90 python3 -B controls-review.py independent-schema` | 362 independently generated pairs pass |
| Review directory | `timeout --kill-after=5s 90 python3 -B controls-review.py shipped-schema` | 362 shipped pairs verified |
| Review directory | `timeout --kill-after=5s 180 python3 -B live-review.py success-boundaries` | 18 pairs, all faults exit 2 |
| Review directory | `timeout --kill-after=5s 180 python3 -B live-review.py success-structure` | 18 pairs, all faults exit 2 |
| Review directory | `timeout --kill-after=5s 180 "$PY" -B live-review.py success-encoding` | 17 pairs, all faults exit 2 |
| Review directory | `timeout --kill-after=5s 120 "$PY" -B live-review.py newlines` | Eight pairs, all faults exit 2 |
| Review directory | `timeout --kill-after=5s 180 "$PY" -B live-review.py tails` | 13 pairs, all faults exit 2 |
| Review directory | `timeout --kill-after=5s 180 "$PY" -B live-review.py diagnostics` | 12 pairs, all faults exit 2 |
| Review directory | `timeout --kill-after=5s 180 "$PY" -B live-review.py timeouts` | 15 invalid and four valid values classified correctly |
| Review directory | `timeout --kill-after=5s 150 "$PY" -B live-review.py classifications` | Nine paired controls pass |
| Review directory | `timeout --kill-after=5s 150 "$PY" -B controls-review.py semantic` | Unchanged shipped split: 26 pairs pass |
| Review directory | `timeout --kill-after=5s 240 "$PY" -B controls-review.py setup` | Unchanged shipped split: 37 pairs pass |
| Review directory | `timeout --kill-after=5s 60 "$PY" -B direct-review.py` | Genuine diagnostic, producer raw capture and all 27 injected raw success streams verified |
| Review directory | `timeout --kill-after=5s 60 "$PY" -B source-binding-review.py` | Three real source/name probes and five derivation refusals pass |
| Review directory | `timeout --kill-after=5s 120 python3 -B producer-main-review.py` | Five pairs; all faults refused without candidate rewrite |

The ten `$PY` commands ran sequentially under
`timeout --kill-after=5s 1200 python3 -B run-remaining.py`; each retained its
individual bound and log. Regeneration normalization and final immutability
assertions also exited 0; their result JSON is retained.

Runs were sequential. Independent live checker calls have 35-second bounds;
direct parser, metadata and Git calls have 15-second bounds. The shipped
harness retains its 60-second checker bounds. No heavyweight build,
monolithic suite, full lane gate, compiler-artifact producer, CEK evaluator
or runtime vector ran. No applicable Make target covers this external replay
package; its supplied checker and bounded split scripts were used.

The supplied package and pinned source files were not edited. The migration
ledger was already modified at review start; it was neither edited nor
staged. Its verified start/end SHA256 is:

```text
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

Only this report is included in the review commit. No push was performed.
This acceptance supports the named parser result/diagnostic fields and
`dep:cabol-parser-execution` for these eight R8 positives plus the nearby
malformed source. It does not claim coverage of the full CABOL grammar.
The frozen candidate and receipt remain `accepted: false`; controller-owned
integration is separate. Compiler artifacts, source maps,
`dep:cabol-uplc-route`, runtime evaluation, `dep:cabol-runtime-vectors`, shell
status and the remaining 518+ obligations stay open. This does not close
Stage 0, qualify PREP_CEK or lift Wave 6.
