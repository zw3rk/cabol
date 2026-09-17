# AdaBasic Stage 0 R7 slice 13 — independent Astra review

**REJECT — slice 13 fixes the four demonstrated slice-12 escapes and cache
contamination, and its retained focused matrix is now supported by matching
execution evidence. Exact unique inventory-row coverage remains incomplete:
a duplicate row can carry source-contradicting AST evidence and still pass.**
No overall Stage 0 acceptance is granted.

Reviewed `/tmp/adabasic-baseline-r6-work` on 2026-09-17 against
`lode/critical-review/adabasic-stage0-r7-slice12-astra-2026-09-17/REVIEW.md`, the
slice-11 and slice-10 reports, and `/tmp/adabasic-slice13-handoff.json`.
Controller HEAD at review start was `e4018f30cd32a623f032c0b7ef872de7620b8d7a`
on `integration/four-language-completion-20260908`. No implementation or
candidate was edited. This commit contains only this report.

## Remaining blocker: duplicate inventory rows bypass source proof

At `lib/checker.py:273–275`, `_fresh_ast_errors` converts submitted
`inventory.rows` to a dictionary keyed by path before checking its length and
keys. Duplicate rows disappear during that conversion. Only the last AST for
a path is compared with fresh compiler-libs output at `:283–285`.
`_node_edge_errors` also replaces its per-path node tables at `:344–348`.
Neither operation enforces uniqueness of the submitted row sequence.

Two independent full-`check()` probes returned `[]` after recomputing
`content_sha256`, with all pinned top-level rows, physical hosts, real calls,
and projections intact:

1. Append a copy of an existing empty OCaml inventory row. The 186-path
   physical denominator now has 187 submitted inventory rows; it is accepted.
2. Prepend a second `src/adabasic/probe.ml` row, retaining the real row later
   in the sequence. Replace the added row's AST occurrences with a fabricated
   `constant@0:1` node, structural path `["invented"]`, and integer value
   `999`. Its location covers the actual first source byte `l` of `let`.
   The correct later row shadows this source-contradicting AST during the
   fresh comparison. The added node has no applications, so the existing
   application counts remain consistent. This candidate is also accepted.

Each probe independently launched compiler-libs for all 186 physical hosts.
This is not a stale-cache result or missing-parser execution. It is a failure
to validate every submitted inventory occurrence. Slice 12 explicitly required
exact, unique inventory-row coverage; that requirement is not yet met.

Required correction: reject duplicate inventory paths before building any
per-path dictionary, and check both the raw row count and exact pinned path
set. Compare every accepted row's AST with its independently reconstructed
host facts. Add the duplicate-empty-row and shadowed-fabricated-AST negatives,
with a unique-row positive control. Keep redundant counts and digests repaired
so rejection proves uniqueness rather than an incidental stale field.

## Verified slice-12 corrections

The independent fixture uses the existing immutable synthetic repository at
`/tmp/adabasic-slice11-review-fRHVMR/synthetic`, pin
`bf6c8588fff664cc7f7c2e2ba2ee8d9fe6471e4a`: 185 empty OCaml hosts and this source:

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

The valid full-check baseline passes, including `(+) 1 2`, `(f) 1`, `f(1)`,
`String.length("a")`, labelled/optional arguments, and the guarded case.
All 14 previous negative controls now produce structured refusals:

- Coherent argument reversal in the AST and both call tables.
- Guard ID/location deletion, body replaced by the real guard, and guard
  replaced by the real body.
- Complete AST/call erasure while retaining inventory rows.
- Nonexistent guard and body IDs, without exceptions.
- Missing report host ID, missing report call projection, and coherently
  invented physical-host identity.
- Nonempty inventory-row/call deletion and whole inventory-row-table/call
  deletion.
- Report-only call-ID permutation and coherent dual-table call-ID permutation.

The new occurrence binding at `lib/checker.py:286–318` derives each inventory
call ID from fresh physical AST facts and checks its path/node/span/callee.
The report join at `:585–599` compares the call identified by `call_id` across
host, node, callee, source, expression, location, and ordered argument fields.
The former ID-set-only permutations therefore no longer pass.

The parser cache at `:224–232` includes executable identity and returns copies.
Candidate diagnostics are local at `:271–272`. A separate sequence inside the
reviewer probe, without cache clearing between its three checks, produced:

```text
valid-before:             accepted, []
guard-deletion:           refused, compiler-libs AST evidence mismatch
identical-valid-after:    accepted, []
```

This independently confirms that slice-12 diagnostic contamination is fixed.
The new copy-on-read unit test also exercises mutation of returned ASTs and
error lists; its implementation was inspected. The worker's two reported
2-test runs were not rerun because their shared setup loads large full reports.

## Retained matrix: accepted as evidence for its stated focused scope

`runs/mutations.json` now records the current synthetic candidate rather than
claiming a full-corpus mutation run. It contains exactly one accepted positive
and 14 rejected negatives. The six unsupported old receipts are gone.

The reviewer independently checked that:

- All 15 case records, excluding their added evidence links, exactly equal the
  retained result JSON and the 15 JSON observations in the raw log.
- All nine file byte counts and SHA-256 values in the matrix match the files.
- Every result matches its stated positive/negative expectation.
- The 2,790 in-case parser processes equal 15 times 186. The raw log's terminal
  total of 2,976 includes the additional 186 parser invocations used to build
  the baseline. It does not mean there were 2,976 hosts.
- The separate cache-sequence log matches the handoff's hash and observations.

The matrix retains the exact bounded command, source pin, probe and tool
identities, raw log/result identities, per-case errors, timings, and process
counts. It is materially stronger than the prior self-asserted matrix. The
raw probe log ends with its completion summary; it does not itself record the
shell exit code. These scripts emit observations, so their process exit zero
alone is not a semantic acceptance rule. The reviewer compared every expected
outcome and independently reproduced the 15 observations.

This evidence qualifies exactly those current focused cases. It does not
certify the broad `bin/mutations.py` sweep, the old full report, or the two new
duplicate-row cases discovered here.

## Reviewer command and outcomes

```sh
timeout --kill-after=5s 45 python3 -B /tmp/adabasic-slice13-astra-review-QNwI35/probe.py > /tmp/adabasic-slice13-astra-review-QNwI35/probe.out 2>&1
```

The command completed with exit 0, without timeout or checker exception. The
reviewer copied the earlier independent probe into a new review directory,
added the two duplicate-row cases and the cache sequence, and left the worker's
retained evidence untouched. Full `check()` received freshly rehashed candidate
documents. Only immutable Git reads were cached; parser or checker answers were
not substituted. A subprocess audit hook observed 186 fresh compiler-libs
processes inside each of the 17 independently checked candidates.

The result file contains 17 observations: one valid acceptance, 14 expected
refusals, and two accepted corruptions. The following cache sequence is retained
in the raw output. The original 15-case subset independently reproduces the
worker's current matrix. No broad sweep, heavyweight build, or full-candidate
gate was run.

Reviewer artifacts at `/tmp/adabasic-slice13-astra-review-QNwI35/`:

- `probe.py`: `b65f6c8a3864f20e5ac489edf084dac6b2f90683494d6ed061464cfc711d92a9`
- `results.json`: `0bf5e29381bcc207cef8b5102a6e66f734d6b4775cf3e8e0156cc34b96e7d18e`
- `probe.out`: `ee6c0b90532da3e3f50bd0a4fdf39c906bf42746e15232b4e4904b2cbb130ca0`

Reviewed candidate/evidence identities, stable throughout review:

- `lib/checker.py`: `a7f8e176404db9a47a00e0c088c44528ccc7a23f5e10a31049bf21b511e82de9`
- `fixtures/test_r6.py`: `6fdb2599e29634637fe404ea1e320729366f43e608c2631313f9089d660d0baf`
- `bin/ast_inventory.ml`: `d14f87e5a2f78d9fbcf088aaddfc72cb21e79d0ea77c01d9c687aa9551524c9b`
- `bin/ast_inventory.exe`: `5a2be8510fd26c4cecf180e2d98863163065adf9a6312753dc95589ec282e77c`
- `bin/mutations.py`: `57f76f34db57ca8126556cf9a0fb3fc75c8efb046d5bed99d7e6f14842201756`
- `runs/mutations.json`: `a2cc569d5b2b6c9d55b8f8d4e6ab1b5d5f08a3c9a853b2ed8edc75c3f0f04a2a`
- `/tmp/adabasic-slice13-handoff.json`: `4fae402f6a2c4a14b1bbf0c4002f2012a3b23c826b7dad99d3de711bf77bb27b`

## Unchanged authority and residual scope

The authoritative AdaBasic lock remains ordinary `VALIDATOR Claim`, explicit
`SPENDING CONTEXT Ctx`, and ordinary typed
`DIM ClaimDatum AS VestingDatum = Ctx.Datum`. Purpose, member access, datum
presence, and typed initialization must follow explicit syntax and resolved
types. Names and statement text are not hidden dispatch rules.

The handoff explicitly leaves virtual-host reconstruction and other prior
Stage-0 obligations open. Physical structural improvements do not establish
full AST evaluation/source reconstruction, case/group semantics, ownership,
legacy replay, reads-denied coverage, producer source/signature proof, the
complete mutation sweep, or full-candidate acceptance. Those residual limits
are preserved from slices 10–12; this review does not expand the implementation
scope or treat the historical pin as the replacement target.

The protected migration ledger was not edited or staged. Its SHA-256 before
and after review remained
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push was made.
