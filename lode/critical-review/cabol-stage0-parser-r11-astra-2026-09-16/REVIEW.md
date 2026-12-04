# CABOL Stage 0 parser replay R11 — independent Astra review

Date: 2026-09-16. Verdict: **REJECT**. R11 repairs the two concrete R10
classification cases, and the submitted parser observations are correct.
The new diagnostic recognizer still accepts invalid output by prefix. A
coherent candidate can therefore pass the checker without a valid malformed
source diagnostic. An infinite timeout also escapes the documented exit
classes. Neither finding is a regression in the CABOL parser itself.

Reviewed package: `/tmp/cabol-parser-replay-r9-work`.
Pinned source commit: `e6827f7ef3aca40b685f08f7de10c36af280540e`.
Prior rejection: [R10 review](../cabol-stage0-parser-r10-astra-2026-09-16/REVIEW.md).
Input authority: [accepted R8 partial review](../cabol-stage0-semantic-r8-astra-2026-09-16/REVIEW.md).

| Input | Verified SHA256 |
| --- | --- |
| `parser-replay.json` | `8fa741219ab34c29c3cada81e0b7ee7e11fbfc8b32b4957c32de9bee084640d5` |
| `MANIFEST-parser-replay-r11.json` | `6a309065a10c628709af6135ea1a4eafe7ac51014761d03036f0a05eca6d8c7f` |
| `VALIDATION-parser-replay-r11.json` | `406e574eefc77a176f2213f59ad8ba3f2df03059e0e47ce5b641f8919bde5271` |

All 19 manifest entries match their stated byte lengths and digests. The
receipt's candidate, manifest, build-provenance and three R8 input links
match their files. Source pins, scope fields and the `26 + 9 + 286 = 321`
control total agree. All 21 supplied package files remain unchanged.

## Blocking finding R11-1 — Invalid diagnostic prefixes can pass the checker

`check_parser_replay.py:100–104` admits any exit-1 stderr starting with:

```text
<source>:25:24: <source>:25:24: Syntax error
```

There is no required newline or diagnostic body. `diagnostic` at lines
136–140 uses the same prefix and returns the claimed location. The pinned
producer, `src/parser/syntax_helper.ml:154` onward, writes a newline after
`Syntax error`, followed by source context, a caret and error details. The
strings below are not its complete syntax diagnostics.

Independent probes use a Dune shim that delegates `--version` to the real
Nix Dune executable. A first set injects these strings at parser execution
against the unchanged candidate. Every case first passes an unchanged
same-fixture positive:

| Injected exit-1 stderr after the exact source/location prefix | Checker result |
| --- | --- |
| `Syntax errorBOGUS INFRA FAILURE\n` | **Exit 3**, semantic mismatch |
| `Syntax error` with immediate EOF | **Exit 3**, semantic mismatch |
| `Syntax error\nError: Program absent.exe not found!\n` | **Exit 3**, semantic mismatch |

These unusable tool outputs should be setup failures, exit 2. They still
qualify as false semantic negatives under the harness's exit-3 predicate.
Wrong paths, wrong coordinates, a single rather than doubled location,
embedded prefixes and ordinary misleading markers correctly return exit 2.
The defect is specifically the accepted prefix's unconstrained remainder.

A second independent shim delegates metadata and **every positive source**
to real Dune. Only the malformed-source invocation emits one of the three
invalid strings and exits 1. For each case, the candidate's malformed
summary and both observations are updated coherently, including stderr
hashes. Both observations are identical; the existing exact source-bound
location remains `25:24`. The source bytes, routes, toolchain, R8 provenance,
positive observations and scope remain unchanged.

**All three coherent candidates return exit 0 and the full checker PASS
message.** Each has its own unchanged positive before the fault. Separate
raw invocations confirm exit 1, empty stdout and the exact injected stderr.
No CABOL parser runs for the malformed source in those faulted attempts.
This establishes a checker acceptance gap in addition to the false-red
classification gap. It does not establish an attack on SHA256 or on the
immutable manifest: mutation fixtures intentionally retain the original
manifest, and package authentication was checked separately.

The control with a complete, source-bound CABOL diagnostic at the wrong
expected outcome correctly remains a semantic mismatch. The repair must
preserve that distinction. Validate the complete supported diagnostic
structure against the source before admitting an observation; a prefix
alone is insufficient. Require exit 2 for these invalid outputs both with
an unchanged candidate and with coherently matching records. Add paired
controls for truncated output, text joined to `Syntax error`, and a valid
header followed by an unrelated tool-error body. Keep a genuine diagnostic
control so classification cannot become blanket exit-1 rejection.

## Finding R11-2 — Infinite timeout escapes as exit 1

After a normal same-fixture positive, this command returns **exit 1** with
an uncaught Python traceback:

```text
CABOL_REPLAY_PROCESS_TIMEOUT=inf timeout --kill-after=5s 90 python3 -B check_parser_replay.py
```

`env_timeout`, lines 72–80, accepts positive infinity. Metadata queries cap
it at ten seconds, but `run` passes infinity to `subprocess.run`. Python's
selector then raises `OverflowError: cannot convert float infinity to
integer`. Neither `run` nor `main` catches that exception. This is invalid
setup, not a semantic result, and must return the specified exit 2.

The paired values `bad`, `0`, `-1` and `nan` return exit 2; `nan` currently
reaches Python before failing. Require a finite positive timeout and add
paired non-finite-value controls. This review does not claim that the
infinite-value probe hung; it failed promptly with the wrong exit class.

## Confirmed R10 repairs and remaining classification evidence

`verify` calls `preflight_schema` before executable metadata queries or
parser execution. The preflight covers all object fields and nested value
types, including the malformed parser record. Live CLI probes replace
`malformed_negative.parser` with null or a list, or remove `command`, `cwd`
or `observations`. All five return semantic exit 3. A metadata shim would
write a marker if invoked; no marker is written in any case. Thus these
schema errors are found before any tool is called.

The unchanged candidate now returns setup exit 2 for the real Dune
missing-target error. A metadata-delegating shim reaches the parser-command
path and gets the same classification. Independently constructed coherent
exit-1 and exit-17 failed candidates also return exit 2, with actual empty
stdout, correct stderr digests and null locations. Further paired probes
confirm setup exit 2 for missing Dune, a missing executable in a delegating
shim, parser-process timeout, SIGTERM, unexpected exit 17, malformed
exit-0 output and misleading `AssertionError SEMANTIC_MISMATCH` text.
The shipped checks also cover a missing source, malformed JSON and a
missing source under an `AssertionError` directory.

A shim that delegates real parsing and changes stdout only on the second
observation is rejected with exit 3. Its candidate records both actual
observations and truthfully sets `deterministic_repeat: false`; the checker
reports `fresh parser observations are not deterministic`. Thus the fresh
repeat check is effective, not just a check of the literal Boolean.

## Schema and sensitivity coverage

The exact shipped semantic split passes its **26** paired controls. The
setup split passes its **nine** controls when run separately. The shipped
schema script completes **286** mutations, all classified as semantic
mismatches. Its direct schema checks replace replay and metadata in memory
with candidate-recorded values; they are not 286 fresh process replays and
do not perform a positive before each mutation.

Independent inventory confirms **370 nodes**: 45 objects, 23 arrays,
238 strings, 46 integers, ten Booleans and eight nulls. Normalizing repeated
array positions gives **86 groups**. This review adds **362 paired direct
checks**, with a positive before every mutation:

| Independent split | Paired mutations | Result |
| --- | ---: | --- |
| Wrong types, including object/array types and numeric/Boolean aliases | 245 | All exit 3 |
| Every declared field removed and an unknown field added for each normalized object group | 90 | All exit 3 |
| Empty, shortened and lengthened arrays for each normalized array group | 27 | All exit 3 |

These checks call the unchanged checker. Replay is replaced in memory by
this review's independently captured real observations, and metadata by
the independently verified actual versions. Physical source, executable
and R8 input checks remain active. All repeated positions in each group
are mutated together. No tested schema mutation passes or becomes setup
failure. Separate live CLI cases exercise actual process classification.

Static inspection confirms exact fields and semantic associations across
the root, R8 references, toolchain, route, instance and malformed records,
parser records, observations, location, resolved/open dependencies and
scope. The checker binds source IDs, order, paths, bytes, hashes and lengths;
observation contents and digests; summaries; exact command words; and both
actual tool versions. Existing positive/result and scope constraints remain
intact, subject to R11-1's incomplete diagnostic recognition.

## Independent source, toolchain and parser evidence

All **4,896 tracked blobs and symlink targets** in the isolated archive
match the pinned Git commit; no extra source files exist outside `_build`.
The executable digest matches the candidate and retained build provenance:
`7a7b8e65658f1bb047b91a8119ea963a110066201e0d65ce0a79bddf3064291f`.
The actual Nix tools report Dune **3.18.2** and OCaml **5.3.0**.

The retained build log and provenance hashes agree. The recorded build used
`timeout --kill-after=5s 300`, `DUNE_BUILD_WORKERS=1` and
`dune build -j 1 src/cabol.exe`, exited 0 and retained Menhir warnings.
This review did not rerun a build or prove reproducible compilation.

The public executable is declared as `cabol` in `src/dune`.
`src/cabol.ml:17` implements `parse_command` through
`Parse.parse_and_validate_file`; the `Parse` dispatch is at line 769.
Focused route inspection and searches find no fixture-name shortcut or
exact-source result table. The route performs file parsing/validation;
this review did not invoke compiler or runtime routes.

All eight physical positives equal their complete accepted R8 result bytes
and hashes. Their lengths are `[722,724,785,730,732,725,728,727]`. Each is run
twice, independently of the candidate checker, with:

```text
dune exec --no-build src/cabol.exe -- parse <source-file>
```

The cwd is `/tmp/cabol-parser-replay-r9-repo`. All 16 observations have exit
0, empty stderr and exactly the source-bound success line plus
`Contract: NLT`. The malformed source is exactly source zero with its
unique `ACCEPT.` replaced by `ACCEPT BROKEN.`. Both observations have exit
1, empty stdout and the complete recorded diagnostic at the exact physical
source path, line 25, column 24. **All 18 full observations, including
stream hashes, match the immutable candidate and repeat identically.**

## Commands, retained evidence and limits

Raw evidence, immutable inputs and review-only drivers are retained at:

```text
/private/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-parser-r11-independent-review-cs8fvizx
```

Key files are `focused-results.json` (31 paired live cases),
`coherent-prefix-results.json` (three additional paired live cases and raw
fault outputs), the three coherent candidate files and both shim scripts,
`schema-independent-results.json`, `independent-observations.json`,
`snapshot-inventory.json`, `split-outcomes.json`, `immutable-package/`, and
start/end hashes. The original candidate tools are preserved unchanged.
Review fixtures relocate source paths and recalculate affected stream
hashes; the supplied package and source snapshot were never edited.

Commands and outcomes:

- Supplied package: `timeout --kill-after=5s 90 python3 -B check_parser_replay.py`
  — exit 0.
- Separate fixture: `R10_GROUP=semantic timeout --kill-after=5s 90 python3 -B test_parser_replay.py`
  — exit 0, 26 semantic controls.
- Same fixture, separate run: `R10_GROUP=setup timeout --kill-after=5s 90 python3 -B test_parser_replay.py`
  — exit 0, nine setup controls.
- Same fixture: `timeout --kill-after=5s 90 python3 -B schema_mutations_r11.py`
  — exit 0, 286 semantic mutations.
- Review directory: `timeout --kill-after=5s 90 python3 -B focused-probes.py`
  — driver exit 0; it records the three false semantic classifications and
  infinite-timeout exit-1 defect rather than hiding them.
- Review directory: `timeout --kill-after=5s 90 python3 -B coherent-prefix-probes.py`
  — driver exit 0; all three faulted checker runs incorrectly return 0.
- Review directory: `timeout --kill-after=5s 90 python3 -B schema-review.py`
  — exit 0, all 362 paired schema mutations return 3.

Live checker calls have 30-second subprocess bounds. Direct parser and
Git inventory calls have 15-second bounds. The timeout probe uses a
0.2-second parser bound. No monolithic suite, full lane gate, heavyweight
build, compiler-artifact producer, CEK evaluator or runtime vector ran.

Three review-only attempts are excluded from evidence counts: an initial
fixture relocation doubled `/private`; an initial overlapping setup run
returned setup exit 2 during its unchanged positive, with underlying tool
stderr hidden by the checker; and an initial schema-driver constructor
converted a string to float. The review fixture/driver errors were corrected.
The complete semantic, separate setup and independent schema checks then
passed. No product checker, package input or test assertion was changed.
The cause of the initial setup-positive failure was not established and is
not asserted as a product defect.

The smallest next useful check is an immutable revision that rejects the
three invalid diagnostic forms even with coherent records, validates finite
timeouts, and reruns the same paired split controls.

The submitted parser observations remain useful partial evidence. The
checker acceptance gap prevents this package from authorizing closure of
`dep:cabol-parser-execution`. `accepted: false` remains appropriate.
Compiler artifacts, source maps, `dep:cabol-uplc-route`, runtime evaluation,
`dep:cabol-runtime-vectors`, shell status and the remaining 518+ obligations
remain open. This review does not close Stage 0, qualify PREP_CEK or lift
Wave 6.

The migration ledger was already modified at review start. It was neither
edited nor staged. Its start/end SHA256 is
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Only this report belongs in the review commit. No push was performed.
