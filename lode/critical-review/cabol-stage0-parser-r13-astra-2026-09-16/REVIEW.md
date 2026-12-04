# CABOL Stage 0 parser replay R13 — independent Astra review

Date: 2026-09-16. Verdict: **REJECT**. R13 repairs the R12 newline
normalization defect and the unpaired schema controls. Fresh raw parser
observations match the frozen candidate. A separate acceptance gap remains:
the checker recognizes successful output by a prefix, so coherently recorded
truncated output, NUL bytes and appended tool-error text pass the complete
checker. These unusable streams should be setup failures, exit 2. This is a
replay-checker defect, not a demonstrated CABOL parser regression.

Reviewed package: `/tmp/cabol-parser-replay-r9-work`.
Pinned source commit: `e6827f7ef3aca40b685f08f7de10c36af280540e`.
Prior rejection: [R12 review](../cabol-stage0-parser-r12-astra-2026-09-16/REVIEW.md).
Input authority: [accepted R8 partial review](../cabol-stage0-semantic-r8-astra-2026-09-16/REVIEW.md).

| Frozen input | Verified SHA256 |
| --- | --- |
| `parser-replay.json` | `eadad8eeb857d52b669f9057657d01a1b08adfe1d67f0f47e6aceff733567f4e` |
| `MANIFEST-parser-replay-r13.json` | `a0c858abaae5fc04b000aab26af9a82a0f24f7f2651ab95ce55c3c6249bce654` |
| `VALIDATION-parser-replay-r13.json` | `10434ee0dd6504917845d1e41cce424066a3db2a259d88f3c4ce48c96c1e71de` |

All 19 manifest entries match their byte lengths and hashes. All six receipt
references to the candidate, manifest, build provenance and R8 inputs match.
Source pins and scope agree. The retained build log and executable digest
match the provenance. All 21 supplied package files retain their start hashes.

## Blocking finding R13-1 — Successful-output prefix accepts unusable streams

`check_parser_replay.py:120–122` requires only:

```python
success_prefix = f"Successfully parsed: {source_path}\nContract: "
if result.returncode == 0 and (not stdout.startswith(success_prefix) or stderr != ""):
    raise SetupFailure("exit-0 parser output is not a CABOL success record")
```

The subsequent semantic checks compare candidate observations with the fresh
observations, enforce repeat equality and require nonempty positive stdout.
They never validate the rest of the successful record. A matching prefix
therefore admits arbitrary or missing bytes after `Contract: `.

The pinned `src/cabol.ml:17–25` prints a complete source line, a complete
contract-name line, then optional author/version lines. The reviewed eight
sources declare `CONTRACT-ID. NLT.` and have no author/version metadata.
Their actual positive stdout has precisely the two expected complete lines.

An independent Dune shim delegates metadata queries and every other source
to the real Nix tools. For `instance-00.cabol` only, it emits the chosen raw
stdout, exit 0 and empty stderr, without running CABOL for that faulted
invocation. Each fault first passes a complete unchanged positive in the
same fixture and with the same shim path. The four results are:

| Change to the positive stdout | Unchanged candidate | Candidate recording the changed bytes coherently | Required classification |
| --- | --- | --- | --- |
| Append `Error: Program absent.exe not found!` and LF | Exit 3 | **Exit 0, PASS** | Setup, exit 2 |
| Append one NUL byte | Exit 3 | **Exit 0, PASS** | Setup, exit 2 |
| Remove the final LF | Exit 3 | **Exit 0, PASS** | Setup, exit 2 |
| Truncate immediately after `Contract: ` | Exit 3 | **Exit 0, PASS** | Setup, exit 2 |

For the coherent cases, only source zero's two `stdout` observations, their
SHA256 values and the summary stdout change. Both observations remain equal.
Source bytes, source hashes, route, location fields, metadata, dependency
claims and scope remain unchanged. All four coherent cases reach the full
checker's PASS message. The unchanged cases stop at `supplied observations
differ from fresh observations`, incorrectly counting unusable output as a
semantic mismatch.

Separate binary-mode shim invocations verify the actual injected streams:

| Payload | Bytes | Raw stdout SHA256 |
| --- | ---: | --- |
| Tool-error suffix | 164 | `ac181e17572bd2bd181985a8402d4528876c4cb2f80b82caa12dc88026c85a5a` |
| NUL suffix | 128 | `fa3a7eeb7468da289281d91dd3a0cd5ea6948dac907e7ce22899d7f4d10fc8f5` |
| Missing final LF | 126 | `390261ee29e1f757bba7dee5343168778c656d3da93db41ae6f9ecc4a530be53` |
| Empty contract at EOF | 123 | `5cc82a4ebf13967cd7932c36f7b3f0d188bdc5985ca70b0786586deb20d050e2` |

The ordinary positive stdout is 127 bytes in the relocated review fixture.
All four injected runs have exit 0 and empty stderr. Their raw payloads,
coherent candidate files and complete checker results are retained.

This does not defeat SHA256 or the immutable manifest. Package authentication
was checked separately; deliberate mutation fixtures test the checker’s
promised semantic/setup distinction, just as the malformed-diagnostic
controls do. Honest raw capture does not make an unusable process record
valid parser evidence.

Validate the complete success-record grammar before comparing observations.
Keep legitimate changed parser values distinguishable as semantic evidence;
reject truncated records, NULs, arbitrary suffixes and infrastructure text as
setup failures. Add a paired positive and both unchanged/coherent candidate
fault cases for every row above. Do not introduce compatibility or fallback
acceptance for old or incomplete output.

## R12 repairs verified

Both `parser_replay.py:30–44` and `check_parser_replay.py:103–128` now capture
stdout/stderr as raw bytes with `text=False`, decode explicitly with strict
UTF-8, and hash the original byte objects. No universal-newline conversion,
replacement decoding or text re-encoding precedes the raw stream digest.

The receipt says the streams are “hashed before strict UTF-8 decode”. The
actual order is capture, strict decode, then hash the unchanged raw bytes.
That chronological wording should be corrected in the next receipt. It does
not create the R12 normalization defect or change the correct raw digests.

Fresh original-package malformed observations are exactly **491 bytes**,
with 16 LF bytes in total and **exactly two terminal LF bytes**. There is no
CR byte. Both observations match the candidate, including stream hashes,
source path, line 25 and column 24. The receipt now describes the two terminal
LF bytes correctly.

The complete diagnostic comparison binds both occurrences of the physical
source path, the error text, source context, carets, suggestions and every
separator. Independent live controls return setup exit 2:

- Full CRLF, full CR, header-only CRLF and mixed LF/CRLF: eight paired runs,
  covering both unchanged and coherently changed candidate records.
- NUL suffix, non-UTF-8 suffix, trailing space, missing final byte, extra LF,
  removal of both terminal LFs and an extra visible byte: 13 paired runs.
  Non-UTF-8 is tested with the unchanged candidate because it has no strict
  UTF-8 JSON representation; all other variants test both record modes.
- Joined error text, header-only EOF, doubled header, tool-error suffix,
  arbitrary suffix and an extra line: 12 paired runs, both record modes.

The relocated fixture's canonical diagnostic is 541 bytes because its path
is longer. These controls derive from that fixture's fresh parser output,
not a copied owner diagnostic. The original 491-byte output was checked
separately at its original physical path.

A separate call to the unchanged final producer verifies its repaired raw
capture directly: injected full CRLF is preserved as 507 bytes, with SHA256
`1d893e57539afc383fea894b54c798d03cdc1ad86fef5886ccde9bf2d8fb61ad`.
Both recorded observations retain those bytes and that digest. Injected
non-UTF-8 is refused with `parser emitted non-UTF-8 output`.

## Schema, timeout and classification evidence

The unchanged shipped semantic split passes **26 positive/refusal pairs**.
The unchanged shipped setup split passes **31 positive/failure pairs**:
nine preserved setup controls, 15 diagnostic controls and seven invalid
timeout controls. Every refusal has the required exact code; setup failures
are not counted as semantic refusals. The receipt's total of **57 live
controls** is correct.

Instrumenting the unchanged shipped schema harness records exactly
`[positive, mutation]` repeated **362 times**. All positives pass and all
mutations raise `SemanticMismatch`. The R12 pairing and stale-count issues
are repaired.

An additional independent census is regenerated from the final fixture and
fresh binary-mode observations, with actual tool versions. It also has an
unchanged positive immediately before every mutation:

| Independent direct-schema group | Pairs | Result |
| --- | ---: | --- |
| Wrong types, including object/array types and Boolean/numeric aliases | 245 | All exit 3 |
| Every declared key removed, and an unknown key added, by normalized object group | 90 | All exit 3 |
| Empty, shortened and lengthened arrays by normalized array group | 27 | All exit 3 |

The inventory has 370 nodes: 45 objects, 23 arrays, 238 strings, 46 integers,
ten Booleans and eight nulls. There are 86 normalized groups, including nine
array groups and 63 scalar groups. Repeated positions are mutated together.
These direct schema checks substitute freshly captured observations and
versions in memory; physical source, executable and R8 checks remain active.
They are 362 paired schema checks, not 362 fresh process replays.

Fifteen additional timeout probes return setup exit 2 before **any Dune or
OCaml invocation**, as verified by invocation logs: `0`, `-0.0`, `-1`, `nan`,
`NaN`, `inf`, `+inf`, `-inf`, `bad`, the empty string, `1e9999`, `1e309`,
`1e308`, `3600.0001` and `1e-9999`. Valid `6e1`, `3.6e3`, `+60` and
space-padded `60` pass after their same-fixture controls.

Independent paired faults return setup exit 2 for exit-1 infrastructure
text containing both `AssertionError` and `SEMANTIC_MISMATCH`, exit 17,
SIGTERM, unrelated exit-0 text and a parser timeout. The timeout diagnostic
identifies parser repeat zero and its 0.2-second bound. The prefix-bearing
success faults in R13-1 remain the exception.

A complete source-bound syntax diagnostic against an expected-success
record returns semantic exit 3. A valid success record with a changed
contract name against the unchanged candidate also returns 3. Separately,
the **real malformed parser output** passes `fresh_parser` with expected
exit 1, then raises `SemanticMismatch: unexpected parser exit 1` when the
same complete record is checked with expected exit 0.

Candidate schemas R9 and R12 are rejected with exit 3 before invoking any
tool. The checker requires the R13 schema; no legacy-schema fallback was
observed.

## Source, build and regeneration evidence

All **4,896 tracked blobs and symlink targets** in the isolated source
snapshot match the pinned Git commit. There are no extra source files outside
`_build`. The executable matches both the candidate and retained provenance:

```text
7a7b8e65658f1bb047b91a8119ea963a110066201e0d65ce0a79bddf3064291f
```

Actual tools report Dune **3.18.2** and OCaml **5.3.0**. The retained build
used `timeout --kill-after=5s 300`, `DUNE_BUILD_WORKERS=1` and
`dune build -j 1 src/cabol.exe`. Its recorded exit is 0; Menhir conflict
warnings remain in its matching log. This review did not rerun the build or
establish reproducible compilation.

The public executable is declared as `cabol` in `src/dune`. The CLI parse
branch calls `Parse.parse_and_validate_file`. Focused source inspection
finds no replay-fixture shortcut or result table.

Every positive physical source equals its complete accepted R8 assembly and
hash. Their lengths are `[722,724,785,730,732,725,728,727]`. The malformed
source changes source zero's unique `ACCEPT.` to `ACCEPT BROKEN.`. Each
source was independently executed twice with binary stream capture through:

```text
dune exec --no-build src/cabol.exe -- parse <source-file>
```

The cwd is `/tmp/cabol-parser-replay-r9-repo`. All 16 positive runs have exit
0, empty stderr and the exact source-bound success output with `Contract:
NLT`. Both malformed runs have exit 1, empty stdout and the complete
491-byte diagnostic. **All 18 raw observations and hashes match the frozen
candidate and repeat identically.**

The review fixture was regenerated by running the unmodified final R13
`parser_replay.py` in a separate copy. Its four producer/checker/test scripts
remain byte-identical to the frozen package. Its regenerated candidate
matches the original after path relocation and recomputation of affected
stream hashes. Independent binary-mode replay then verifies its observations
again before the independent schema census uses them. No owner mutation
receipt substitutes for these fresh controls.

## Commands, evidence and limits

Review-only drivers, immutable inputs, fresh fixtures, raw streams, injected
payloads, coherent fault candidates, invocation logs, package hashes and
results are retained at:

```text
/private/tmp/cabol-parser-r13-independent-review-20260916
```

All commands below completed with driver exit 0. The success-boundary driver
records the four incorrect accepts explicitly; its exit 0 is not an
acceptance verdict.

| Working directory | Exact command | Outcome |
| --- | --- | --- |
| Supplied package | `timeout --kill-after=5s 90 python3 -B check_parser_replay.py` | Full unchanged replay passes |
| Review directory | `timeout --kill-after=5s 60 python3 -B source-review.py` | 18 raw observations, 4,896 snapshot entries and package bindings verified |
| Review `fixture/` | `timeout --kill-after=5s 60 python3 -B parser_replay.py` | Controls regenerated from final producer |
| Review directory | `timeout --kill-after=5s 90 python3 -B controls-review.py independent-schema` | 362 independent pairs, all refusals exit 3 |
| Review directory | `timeout --kill-after=5s 90 python3 -B controls-review.py shipped-schema` | 362 shipped pairs verified |
| Review directory | `timeout --kill-after=5s 120 python3 -B live-review.py success-boundaries` | Eight pairs; four exit 3 and four incorrect exit 0 |
| Review directory | `timeout --kill-after=5s 120 python3 -B live-review.py newlines` | Eight pairs, all exit 2 |
| Review directory | `timeout --kill-after=5s 120 python3 -B live-review.py tails` | 13 pairs, all exit 2 |
| Review directory | `timeout --kill-after=5s 120 python3 -B live-review.py diagnostics` | 12 pairs, all exit 2 |
| Review directory | `timeout --kill-after=5s 120 python3 -B live-review.py timeouts` | 15 invalid and four valid values classified correctly |
| Review directory | `timeout --kill-after=5s 120 python3 -B live-review.py classifications` | Nine paired classification/schema controls pass |
| Review directory | `timeout --kill-after=5s 120 python3 -B controls-review.py semantic` | Unchanged shipped split: 26 pairs pass |
| Review directory | `timeout --kill-after=5s 180 python3 -B controls-review.py setup` | Unchanged shipped split: 31 pairs pass |
| Review directory | `timeout --kill-after=5s 60 python3 -B direct-review.py` | Genuine diagnostic, producer raw capture and four injected raw success streams verified |

These runs were sequential. Independent live checker calls have 35-second
bounds; direct parser, tool and Git calls have 15-second bounds. The shipped
harness retains its own 60-second checker bounds. No heavyweight build,
monolithic suite, full lane gate, compiler-artifact producer, CEK evaluator
or runtime vector ran. No applicable Make target covers this external replay
package; its supplied checker and split scripts were used.

The supplied package and source snapshot were not edited. The migration
ledger was already modified when the review began; it was neither edited
nor staged. Its start/end SHA256 is:

```text
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

Only this report is included in the review commit. No push was performed.
The smallest next useful check is a frozen revision with complete success
record validation and the paired R13-1 controls, retaining the verified raw
byte, diagnostic, timeout and schema behavior.

The observed parser results remain useful partial evidence. R13-1 blocks
this package from authorizing closure of `dep:cabol-parser-execution`.
`accepted: false` remains appropriate. Compiler artifacts, source maps,
`dep:cabol-uplc-route`, runtime evaluation, `dep:cabol-runtime-vectors`, shell
status and the remaining 518+ obligations stay open. This review does not
close Stage 0, qualify PREP_CEK or lift Wave 6.
