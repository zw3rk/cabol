# CABOL parser replay R15 — independent receipt review

Date: 2026-09-16. Verdict: **ACCEPT for the minimal evidence correction**.
R15 closes the nonblocking count erratum in the scoped
[R14 ACCEPT](../cabol-stage0-parser-r14-astra-2026-09-16/REVIEW.md).
No parser, checker, test, candidate or scope change was found.

Reviewed package: `/tmp/cabol-parser-replay-r9-work`.
Pinned source: `e6827f7ef3aca40b685f08f7de10c36af280540e`.

| Frozen file | Verified SHA256 |
| --- | --- |
| `MANIFEST-parser-replay-r15.json` | `1ee5da7ae9589c9f13ac1f7f9a259f463859b5f3887e045e6e300b673c73a8ea` |
| `VALIDATION-parser-replay-r15.json` | `ec192a18e1a80e022c0b29352aa0678fdcdb2f310af0522c21d02122e88c4fa9` |
| `parser-replay.json` | `eadad8eeb857d52b669f9057657d01a1b08adfe1d67f0f47e6aceff733567f4e` |

The comparison used the retained R14 `immutable-package`, after verifying
its manifest and receipt against the hashes in the R14 report. Exactly 19
common files are byte-identical. The only removed filenames are the R14
manifest and receipt; their R15 replacements are the only added files.
The complete JSON difference is:

- Manifest and receipt schema revision identifiers change from R14 to R15.
- The receipt references the R15 manifest path and its verified hash.
- `invalid_diagnostic_setup_controls` changes from 21 to 15.
- The receipt adds the explicit arithmetic below.

```text
26 semantic + 9 prior setup + 15 malformed diagnostic + 7 timeout + 6 success-output = 63
```

The five numeric fields and `total_live_controls` agree exactly. The setup
subtotal remains 37. This matches R14's independently observed harness
split; the six success-output controls are counted once. The unchanged
harness also contains 15 malformed payloads, seven invalid timeout values
and six success-output payloads. No prior test result was relabeled.

All 19 manifest entries match their byte lengths and SHA256 values. All six
receipt file references resolve and match. Foundation-input hashes, source
pins and build-log hash agree. The producer, checker, sensitivity harness,
schema harness, nine physical sources, R8 inputs and candidate are unchanged.
All 4,896 source entries match the retained R14 snapshot inventory. The
executable still has SHA256:

```text
7a7b8e65658f1bb047b91a8119ea963a110066201e0d65ce0a79bddf3064291f
```

One fresh `instance-00.cabol` run exits 0 with the exact 102-byte success
record and empty stderr. One fresh `malformed-nearby.cabol` run exits 1
with empty stdout and the exact 491-byte diagnostic, including both physical
path references, line 25, column 24 and two final LF bytes. Both observations
and their raw-stream hashes equal both frozen repeats. The unchanged full
checker separately passes all eight positives and the malformed source,
each replayed twice through the pinned public parser.

The clean-break rule is preserved: the unchanged checker accepts only the
frozen `parser-replay.r13` candidate schema and exact source-bound output
bytes. R15 versions the evidence envelopes; it does not introduce a new
candidate schema or a legacy/alternate-output fallback. R14's independent
schema-refusal and malformed-output controls remain applicable because the
implementation and tests are byte-identical.

## Verification and limits

Commands run sequentially:

| Cwd | Exact command | Outcome |
| --- | --- | --- |
| Controller | `timeout --kill-after=5s 90 python3 -B /private/tmp/cabol-parser-r15-receipt-review-20260916/review.py` | Exit 0; hashes, exact delta, arithmetic, source inventory and two fresh raw observations pass |
| Supplied package | `timeout --kill-after=5s 90 python3 -B check_parser_replay.py` | Exit 0; full unchanged replay passes |

The review driver bounds each direct parser call to 15 seconds. Its first
attempt failed because the reviewer mistyped the R14 receipt hash literal;
correcting that literal from the R14 report produced the passing result.
No candidate assertion or supplied file changed. Review-only driver,
results, start hashes and raw streams are retained at
`/private/tmp/cabol-parser-r15-receipt-review-20260916`.

No Make target covers this external package. No build or full sensitivity
suite was rerun: R15 changes evidence only, and R14 already independently
validated the byte-identical implementation and paired controls. This review
does not establish reproducible compilation or wider grammar coverage.

The package remains unchanged from review start. The controller migration
ledger was already modified; it was neither edited nor staged. Its verified
start/end SHA256 is:

```text
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

Only this report is included in the review commit. No push was performed.
Acceptance retains R14's bounded support for `parser_result`,
`parser_diagnostic` and `dep:cabol-parser-execution` for the eight R8 positives
and nearby malformed source. Candidate and receipt remain `accepted: false`;
controller integration is separate. Compiler artifacts, source maps,
`dep:cabol-uplc-route`, runtime evaluation, `dep:cabol-runtime-vectors`, shell
status and the remaining 518+ obligations stay open. This does not close
Stage 0, qualify PREP_CEK or lift Wave 6.
