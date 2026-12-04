# CABOL Stage 0 parser replay R10 — independent Astra review

Date: 2026-09-16. Verdict: **REJECT**. The supplied public parser replay is
correct, and R10 repairs the R9 summary, determinism and schema acceptance
gaps. A remaining classification defect still lets ordinary Dune setup
failures count as semantic refusals. This review found no parser regression
in the submitted source sample and no false checker acceptance in its R10
mutation probes.

Reviewed package: `/tmp/cabol-parser-replay-r9-work`.
Pinned source commit: `e6827f7ef3aca40b685f08f7de10c36af280540e`.
Prior rejection: [R9 review](../cabol-stage0-parser-r9-astra-2026-09-16/REVIEW.md).
Input authority: [accepted R8 partial-tranche review](../cabol-stage0-semantic-r8-astra-2026-09-16/REVIEW.md).

| Input | Verified SHA256 |
| --- | --- |
| `parser-replay.json` | `07a0f2055bc9bdf7c3fe03c3ff16ea29a7e18314919787373bddd0ae93179a4a` |
| `MANIFEST-parser-replay-r10.json` | `0fcb7d6bbe555320cbb9213a3231b48bfde82cd2eb12e093d49c7a53643cc54a` |
| `VALIDATION-parser-replay-r10.json` | `9c503c1009da2f326f636624bd246e38ee3d822002ee404ea27d20c1fabc4915` |

All 18 manifest entries have their stated hashes and lengths. The three R8
inputs match the accepted R8 candidate, manifest and receipt hashes. All
20 supplied package files remain unchanged. Regeneration in a separate
fixture reproduces the candidate exactly after normalizing relocated paths
and their stream hashes. Neither the supplied package nor its pinned
source snapshot was edited.

## Blocking finding

### R10-1 — Exit-1 tool failures still qualify as semantic refusals

At `check_parser_replay.py:83–102`, `run` treats every subprocess exit 0 or
1 as a usable parser observation. At lines 171–178, an actual Dune failure
with exit 1 consequently reaches observation comparison or the expected
parser-outcome check and becomes `SEMANTIC_MISMATCH`, exit 3. The shipped
negative predicate at `test_parser_replay.py:29–40` accepts that status.

Each following probe first passes the complete unchanged candidate in the
same fixture. Its review-only Dune shim delegates `--version` to the real
Nix Dune executable. Thus metadata succeeds and the fault reaches the
parser-command path:

| Fault | Actual tool result | Checker result |
| --- | --- | --- |
| Shim prints `AssertionError SEMANTIC_MISMATCH injected setup failure` | Exit 1, empty stdout | **Exit 3**, `supplied observations differ from fresh observations` |
| Same shim; candidate summaries and both observations coherently record exit 1, empty stdout and the actual stderr with correct hashes | Exit 1, empty stdout | **Exit 3**, `unexpected parser exit 1` |
| Shim delegates to real Dune with `src/cabol.exe` replaced by the deliberately absent target `src/review_missing_r10_target.exe` | Exit 1, empty stdout; `Error: Program 'src/review_missing_r10_target.exe' not found!` | **Exit 3**, `supplied observations differ from fresh observations` |

The last case is the real Dune executable producing a real setup failure;
the shim only injects the missing-target fault. No CABOL parser runs in
these failing attempts. The candidate's declared command remains the
correct public parser command. These failures are not evidence that a
candidate mutation was semantically refused. They are not checker exit-0
acceptance bypasses, and the coherent failed candidate does not qualify
as a successful replay. They do, however, defeat the required distinction
between semantic-negative evidence and setup failure.

For comparison, a metadata-delegating shim with the same stderr and exit
17 returns the correct **exit 2**, both for the unchanged candidate and
for a coherent all-failed candidate with empty stdout, correct stderr and
stream hashes, and null diagnostic locations. A separate
shim passes metadata, then exceeds the internal one-second parser-process
timeout; that also returns **exit 2**. The misleading text does not drive
the classification. The unvalidated interpretation of exit 1 does.

The supplied six setup controls pass, but the shipped Dune shims fail on
`--version`, before `run` executes. They therefore do not test this boundary.
The control called `coherent_all_fail_dune_shim` additionally leaves the
positive parser stdout and its hashes unchanged, although its shim emits
empty stdout. The independent coherent probes above correct both aspects
in separate review fixtures; the candidate tools were not changed.

**Required repair:** distinguish failed Dune execution and unusable tool
output from actual parser results before semantic comparison, including
the conventional exit-1 case. Preserve genuine parser-result mismatches
as exit 3. Add same-fixture positive controls for a metadata-successful
exit-1 tool failure and the actual missing-target Dune error, requiring
exit 2. Correct the coherent-failure control to describe every actual
stream and reach the replay path. No setup failure may contribute to the
semantic-refusal count.

## Additional classification finding

### R10-2 — Malformed parser-object schema failures are classified as setup failures

Unlike the valid-instance branch, the malformed branch calls
`fresh_parser` before `parser_shape`. At `fresh_parser` lines 168–170,
the checker dereferences `command`, `cwd` and `observations` before
validating the object shape. JSON `null` or a list in
`malformed_negative.parser` therefore produces `TypeError`, while removal
of one of those three keys produces `KeyError`. `main` converts each into
**exit 2**, even though the file is valid JSON and the supplied evidence
violates the schema.

The recursive direct audit finds all five cases. Fresh CLI probes confirm
the null case and all three missing-key cases after separate same-fixture
positives. As a control, `instances[0].parser = null` correctly returns
**exit 3**, `exact key set mismatch`.

All five malformed cases are rejected; this is a classification
inconsistency, not a false acceptance. Validate the malformed parser object
before dereferencing or replaying it. Add paired checks that require exit
3 for these schema faults, while malformed JSON and unavailable files
continue to return exit 2.

## Confirmed R9 repairs and recursive schema coverage

`parser_shape` now requires exactly two observations, checks their stream
digests, requires exact integer and Boolean types, and binds the summary's
exit, stdout and stderr to observation zero. The deterministic flag must
describe the observation equality. `fresh_parser` independently checks
both fresh observations against the candidate and each other, then checks
the actual outcome. Positives require exit 0, nonempty stdout, empty stderr,
null diagnostic location and stage `parse`. The malformed source requires
exit 1, empty stdout, nonempty stderr and the exact source-bound
`25:24` syntax-diagnostic prefix. Its diagnostic location is reconstructed
from that checked prefix and compared with the supplied record.

A review shim delegates all parser work to real Dune and alters stdout
only on the second invocation of source zero. The candidate contains those
two actual observations and the truthful `deterministic_repeat: false`.
After a normal same-fixture positive, the checker returns exit 3 with
`fresh parser observations are not deterministic`. This tests actual
alternation, in addition to the shipped fabricated-observation control.

The complete recursive inventory contains **370 nodes**: 45 objects,
23 arrays, 238 strings, 46 integers, ten Booleans and eight nulls. Repeated
array positions normalize to **86 groups**: 14 object groups, nine array
groups, 50 string groups, nine integer groups, three Boolean groups and
one null group. Static inspection and direct probes cover the whole
candidate record:

| Probe split | Paired positives | Mutations | Results |
| --- | ---: | ---: | --- |
| Wrong types; integer-to-float and integer-to-Boolean aliases; Boolean-to-integer aliases | 169 | 169 | 167 exit 3; two malformed-object cases exit 2 |
| Unknown field for every object group; remove every declared field of every object group | 90 | 90 | 87 exit 3; three malformed-object missing keys exit 2 |
| Empty, shortened and lengthened arrays for all nine array groups | 27 | 27 | All exit 3 |

These are **286 paired direct schema checks**, not 286 fresh process
replays. They run the unchanged checker validation with `run` replaced in
memory by this review's independently captured two observations per source,
and metadata queries replaced by the independently verified actual versions.
Physical source, executable and R8 input reads remain active. Each
normalized group mutates all its repeated occurrences together. These
limits are explicit; the CLI samples separately exercise live replay and
classification. An initial review-driver constructor error occurred before
any schema test; it was corrected and is not counted as evidence.

No tested wrong schema passes. Exact fields and semantic associations are
checked across the root, R8 references, toolchain, route, instance and
malformed records, parser records, observations, diagnostic location,
resolved dependency, both open dependencies and scope. Command words,
instance count/order, source IDs/paths/bytes/hashes/lengths, stream contents,
and closure claims remain constrained. Both version fields are queried
from the actual tools. Separate CLI positives followed by false Dune and
OCaml versions, unknown root and malformed-parser fields, wrong per-record
route, wrong assembly ID and false artifact closure all return exit 3.

The exact shipped sensitivity harness passes in two bounded invocations.
Its constructors contain **21 semantic controls**: source substitution,
fabricated observation, two routes, five forged malformed summaries,
one repeat mutation and 11 schema/metadata mutations. Every one has an
unchanged positive before it. The setup split contains **six controls**:
Dune exit 17, its claimed coherent variant, missing source, malformed JSON,
timeout and a missing source under an `AssertionError` path. Each has a
same-fixture positive. All six return the expected exit 2, subject to the
coverage limits in R10-1. Their passing totals do not cover exit-1 faults.

## Independent source, toolchain and public-route evidence

All **4,896 tracked blobs and symlink targets** in the isolated archive
match the pinned Git commit. No extra source files exist outside `_build`.
The executable digest matches the candidate and retained build provenance:
`7a7b8e65658f1bb047b91a8119ea963a110066201e0d65ce0a79bddf3064291f`.
The actual Nix tools report Dune **3.18.2** and OCaml **5.3.0**.

`BUILD-PROVENANCE-r10.json` retains the R9 build-provenance schema and the
same existing build evidence. Its authenticated log hash and executable
hash agree with the R9 review. The retained build used
`timeout --kill-after=5s 300`, `DUNE_BUILD_WORKERS=1` and
`dune build -j 1 src/cabol.exe`, exited 0, and recorded Menhir conflicts.
This review checked that provenance and existing executable; it did not
repeat the build or independently prove reproducible compilation.

The ordinary executable is declared with `public_name cabol` in `src/dune`.
`src/cli_args.ml:324` maps `parse` to `Parse`; `src/cabol.ml:769` dispatches
to `parse_command`, which calls `Parse.parse_and_validate_file` at line 18.
That route reads, preprocesses, parses and validates the supplied file. It
prints metadata and exits 0 on success, or prints a parser error and exits
1. Focused searches and route inspection find no fixture-name shortcut or
exact-source outcome table on this path.

Independent direct execution, separate from the candidate checker,
verifies all eight physical source files against their full accepted R8
result bytes and digests. Their lengths are
`[722,724,785,730,732,725,728,727]`. Each is invoked twice with exactly:

```text
dune exec --no-build src/cabol.exe -- parse <source-file>
```

The cwd is `/tmp/cabol-parser-replay-r9-repo`. All 16 positive observations
have exit 0, empty stderr and exactly the source-bound success line plus
`Contract: NLT`. The malformed source is exactly source zero with its
unique `ACCEPT.` changed to `ACCEPT BROKEN.`. Both runs have exit 1, empty
stdout, and the full recorded stderr with the exact source path, line 25,
column 24 and source context. All **18 complete observations**, including
stream hashes, match the immutable candidate and repeat identically.

## Commands, retained evidence and limits

Raw evidence is retained at:

```text
/private/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-parser-r10-independent-review-68b0ayi_
```

It includes unchanged copied candidate tools, the regenerated fixture,
all focused mutated candidates and results, tool shims and raw tool
failures, recursive inventory and split schema results, pinned snapshot
inventory, independent full observations, and immutable start/end hashes.
Mutation fixtures intentionally retain the original manifest; package
authentication is checked separately.

Commands and outcomes:

- Original package: `timeout --kill-after=5s 90 python3 -B check_parser_replay.py`:
  exit 0.
- Separate fixture: `timeout --kill-after=5s 90 python3 -B parser_replay.py`,
  then the same bounded checker command: both exit 0; normalized
  regeneration is identical.
- Separate fixture: `R10_GROUP=semantic timeout --kill-after=5s 90 python3 -B test_parser_replay.py`
  and `R10_GROUP=setup timeout --kill-after=5s 90 python3 -B test_parser_replay.py`:
  both exit 0 with their expected split PASS messages.
- Review directory: `timeout --kill-after=5s 90 python3 -B focused-probes.py`:
  exit 0. The driver completes 19 paired live CLI cases, including the
  unexpected classifications above. Each checker call has a 45-second
  outer bound.
- Review directory: `timeout --kill-after=5s 90 python3 -B schema-probes.py types`,
  then `keys`, then `arrays`: all exit 0; the three split results are
  counted above. The driver exit means its audit completed, not that all
  checker classifications were correct.
- Independent direct parser calls use 15-second subprocess bounds;
  all 18 observations match. Git inventory reads use a 15-second command
  bound. Additional raw tool calls use 15-second bounds. The final paired
  parser-timeout probe uses a 45-second checker bound and an internal
  one-second timeout; positive exit 0, fault exit 2 from parser execution.
  Two further paired coherent-failure probes explicitly clear diagnostic
  locations to null: tool exit 17 maps to checker exit 2, while tool exit
  1 still maps to checker exit 3.

No monolithic suite, compiler-artifact route, CEK evaluator, runtime vector,
full lane gate or heavyweight build ran. No existing product test was
changed. The smallest next useful check is an immutable revision with
paired exit-1 Dune fault controls and consistent malformed-object schema
classification, followed by the same bounded replay.

The candidate correctly retains `accepted: false`, closes only the
proposed parser-result/diagnostic fields, and keeps `dep:cabol-uplc-route`
and `dep:cabol-runtime-vectors` open. Preserve the verified raw parser
observations as partial evidence. The remaining checker classification
defect prevents this package from authorizing the proposed parser dependency
closure. Compiler artifacts, source maps, runtime outcomes, shell status,
global census/route obligations and Stage 0 completion remain open. This
review does not qualify PREP_CEK or lift Wave 6.

The migration ledger was already modified at review start. It was not
edited or staged. Its start/end SHA256 is
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Only this report is included in the review commit. No push was performed.
