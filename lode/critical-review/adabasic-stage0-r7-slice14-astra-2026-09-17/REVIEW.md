# AdaBasic Stage 0 R7 slice 14 — independent Astra review

**ACCEPT slice 14's focused duplicate-inventory-row correction.** The two
slice-13 escapes now produce structured refusals, and the previous physical
AST, occurrence-binding, call-projection, and cache controls remain valid.
The retained matrix matches current execution evidence. **Stage 0 remains open;
this is not acceptance of the full AdaBasic census or full candidate.**

Reviewed `/tmp/adabasic-baseline-r6-work` on 2026-09-17 against the exact
slice-13 rejection at
`lode/critical-review/adabasic-stage0-r7-slice13-astra-2026-09-17/REVIEW.md`
and `/tmp/adabasic-slice14-handoff.json`. Controller HEAD at review start was
`f40896758e63bc4db7e4a5d554f50ba758319cdf` on
`integration/four-language-completion-20260908`. No implementation or candidate
was edited. Only this report is committed.

## Accepted correction

`lib/checker.py:216–232` now checks the raw inventory-row sequence for string
paths, duplicate paths, exact raw count, and the exact pinned path set.
Production `check()` invokes this guard at `:596–599` before AST/node joins.
`_fresh_ast_errors` repeats the guard at `:292–293` before constructing its
path-keyed dictionary. Duplicate rows therefore cannot disappear silently
when a dictionary is built. The independent fresh AST comparison still binds
the accepted unique rows to pinned physical source bytes.

Independent full-`check()` probes refused both exact slice-13 mutations after
repairing `content_sha256`:

- Appending a duplicate empty OCaml inventory row.
- Prepending a duplicate `src/adabasic/probe.ml` row with a fabricated
  `constant@0:1`, integer value `999`, and structural path `["invented"]`,
  while keeping the correct source-derived row later in the table.

Both return `duplicate inventory row` and
`complete compiler-libs inventory row coverage`. The real source begins with
`let`; its first byte is not the fabricated integer constant.

An additional control replaces one empty host's row with another existing
row, retaining the correct raw count of 186. It also refuses with both errors.
Thus exact path coverage is checked in addition to length. Reversing the valid
row sequence, with a recomputed document digest, still passes. Unique row order
is not mistaken for source identity.

No remaining blocker was found in this bounded correction.

## Previous controls remain valid

The reviewer used the same immutable synthetic Git repository,
`/tmp/adabasic-slice11-review-fRHVMR/synthetic`, pin
`bf6c8588fff664cc7f7c2e2ba2ee8d9fe6471e4a`. It contains 185 empty OCaml hosts and
one source host with seven applications, two cases, labelled/optional arguments,
and the four required spellings:

```ocaml
let f x = x
let a = (+) 1 2
let b = (f) 1
let c = f(1)
let d = String.length("a")
let h ?(opt=0) ~label x = x
let e = h ~label:1 ?opt:None 2
let g = function n when n > 0 -> (n + 1) | n -> n
```

This valid candidate passes full `check()`. The 14 earlier negative controls
remain structured refusals: coherent AST/two-table argument reversal; guard
ID/location deletion; body/guard substitution in both directions; AST/call
erasure; nonexistent guard and body IDs; missing report host ID; missing report
projection; invented physical-host identity; nonempty-row/call deletion;
whole inventory-row-table/call deletion; report call-ID permutation; and
coherent dual-table call-ID permutation. No checker exception occurred.

The source-derived inventory occurrence binding and report-to-inventory joins
remain present. The cache still includes executable identity and returns copies,
with per-candidate error lists. A separate sequence without clearing the cache
between its checks produced:

```text
valid-before:             accepted, []
guard-deletion:           refused, compiler-libs AST evidence mismatch
identical-valid-after:    accepted, []
```

The new duplicate-row unit test and the reported four-test selection were
inspected. The large shared unittest setup was not rerun; the independent
small full-check probes above provide the review's execution evidence.

## Retained matrix and identities

The reviewer independently compared `runs/mutations.json` with the referenced
result JSON and raw log. All 17 observations match exactly after removing the
matrix's evidence-link fields: one accepted positive and 16 rejected negatives.
Every observation matches its stated expectation. All nine matrix file
byte-count/hash records, all eight handoff file records, and the separate cache
sequence evidence match the referenced files. No unsupported old receipt is
included.

The matrix retains the bounded command, exit code, synthetic pin, probe/tool
hashes, raw log/result hashes, per-case errors and timings, and final process
count. Its 3,162 parser invocations inside cases equal 17 times 186. The observed
3,534 total also includes 186 invocations to construct the baseline and 186 for
the first check in the separate cache sequence inside that probe. The two later
cache-sequence checks reuse those facts. The total is a process count, not a
host count.

These records establish the current focused matrix. They do not claim a broad
`bin/mutations.py` sweep or acceptance of the older full report. The handoff's
four focused tests are reported as passing in 5.765 seconds; this review does
not present that worker-reported duration as an independently timed result.

Reviewed identities, verified stable before and after review:

- `lib/checker.py`: `5f4b7495f387d35e3bb7806e037a12250a912bfc57e72573aacbb4b679f5d54b`
- `fixtures/test_r6.py`: `6156bd79ed43e8f041197f81cc2d2f905c48a770bd19884e0b65106ad9a4ca76`
- `bin/ast_inventory.ml`: `d14f87e5a2f78d9fbcf088aaddfc72cb21e79d0ea77c01d9c687aa9551524c9b`
- `bin/ast_inventory.exe`: `5a2be8510fd26c4cecf180e2d98863163065adf9a6312753dc95589ec282e77c`
- `bin/mutations.py`: `57f76f34db57ca8126556cf9a0fb3fc75c8efb046d5bed99d7e6f14842201756`
- `runs/mutations.json`: `73d0b8edf5c1f382b016736e72f7d2f2b705d018df1f4b98f38517c923da24a4`
- `/tmp/adabasic-slice14-handoff.json`: `98eba72b49a42802c9f2573d6cbfc6f684cb87dfac83e41de100d85f8f20e29e`

## Independent bounded verification

```sh
timeout --kill-after=5s 60 python3 -B /tmp/adabasic-slice14-astra-review-VOgVDJ/probe.py > /tmp/adabasic-slice14-astra-review-VOgVDJ/probe.out 2>&1
```

The command completed with exit 0, without timeout or checker exception. Its
19 candidate observations contain two accepted positives and 17 expected
refusals, with no unexpected outcome. They comprise the retained 17-case matrix
plus the same-count duplicate negative and row-order positive. The cache
sequence follows in the raw output and also has the expected results.

The reviewer copied the earlier reviewer-authored probe into a new directory,
added those two controls, and left retained worker evidence untouched. Every
candidate's digest was repaired. Only immutable Git reads were cached; no
parser, analyzer, or checker answers were substituted. Subprocess audit events
recorded 186 fresh compiler-libs processes for each of the 19 candidates. The
3,906 total includes baseline construction and the fresh cache-sequence check.
These scripts report observations; the review checked each expected outcome
rather than treating their process exit alone as acceptance.

Reviewer evidence at `/tmp/adabasic-slice14-astra-review-VOgVDJ/`:

- `probe.py`: `89b6af1114ae91436e7b6b929b2d621731c8d33ed38dcda3ba7640d25efb289d`
- `results.json`: `75f67afb65625db8c011f93341320c02fcbdc4d79826ca9df23892d6deea7962`
- `probe.out`: `9b1e151f8149be70b7578e2f278a50532bdfd7c25a4d2ba2d70d6bb058c7b2a4`

## Exact remaining Stage 0 boundary

The accepted scope is the duplicate-row correction and preservation of the
reviewed physical structural controls. The following prior obligations remain
open and are not implied by this acceptance:

1. Virtual-host source reconstruction, provenance, and independent parser rerun.
2. Full AST evaluation and exact source reconstruction for builders, assemblies,
   generated inputs, and transformed inputs.
3. Semantic case/group and binding resolution, beyond the physical structural
   edges exercised here.
4. Complete source/consumer ownership and behavior classification.
5. Replacement of limited legacy replay assumptions with source-derived proof.
6. Reads-denied/no-oracle coverage across the production generation/check path.
7. Producer source/signature proof and the complete typed dependency graph.
8. A complete bounded mutation sweep and full-candidate acceptance/integration
   gate with retained evidence.

No broad gate, heavyweight build, or full `runs/r7-slice11.json` validation was
run. The synthetic corpus proves these checker properties; it does not establish
complete AdaBasic corpus support or Stage 0 closure.

The locked AdaBasic replacement remains ordinary `VALIDATOR Claim`, explicit
`SPENDING CONTEXT Ctx`, and ordinary typed
`DIM ClaimDatum AS VestingDatum = Ctx.Datum`. Purpose and datum behavior come
from explicit declarations, member access, and resolved types. Names and
statement text must not supply hidden semantics. The historical census pin
does not replace that current authority.

The protected migration ledger was not edited or staged. Its SHA-256 before
and after review remained
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push was made.
