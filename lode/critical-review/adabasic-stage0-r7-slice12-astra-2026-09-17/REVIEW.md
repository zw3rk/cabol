# AdaBasic Stage 0 R7 slice 12 — independent Astra review

**REJECT — physical compiler-libs reconstruction now works, but deleting the
inventory row table bypasses it, call IDs can be reassigned, and candidate
errors contaminate subsequent checks. The 12-case retained matrix does not
establish 12 independently observed rejections.** No overall Stage 0 acceptance
is granted.

Reviewed `/tmp/adabasic-baseline-r6-work` on 2026-09-17 against the exact slice-11
rejection at `lode/critical-review/adabasic-stage0-r7-slice11-astra-2026-09-17/REVIEW.md`
and the slice-10 report. Controller HEAD at review start was
`9c803844c3c91f638fcb280d14f95337dafc56ed` on
`integration/four-language-completion-20260908`. No implementation or candidate
was edited. Only this report is committed. No broad mutation sweep or full
candidate gate was run.

## Authority and scope

The current Phase 8 authority at
`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html:331–365`
requires ordinary `VALIDATOR Claim`, explicit `SPENDING CONTEXT Ctx`, and
ordinary typed `DIM ClaimDatum AS VestingDatum = Ctx.Datum`. Purpose comes from
the context declaration. Datum presence and decoding come from the explicit
member read and typed initialization. Neither names nor statement text supply
hidden semantics. The old census source pin is not the replacement target.
This slice concerns OCaml host evidence and does not qualify the locked surface.

## P1 — omitting inventory AST rows bypasses fresh-source coverage

`lib/checker.py:262–292` obtains fresh compiler-libs facts, but at lines 268–270
skips any physical path absent from the submitted `inventory.rows`. Expected
call IDs are accumulated only after that skip. The coverage checks at
`:520–543` cover top-level rows and `inventory.hosts`, not `inventory.rows`.

With all top-level source hashes, blob IDs, physical hosts, and projections
retained, full `check()` accepted both independently rehashed mutations:

1. Remove the single nonempty AST row, remove its calls from both tables, and
   set `inventory.counts.ast_calls` to zero.
2. Set `inventory.rows = []`, empty both call tables, and set the count to zero.

Both checks returned `[]`, despite independently rerunning compiler-libs on all
186 pinned physical hosts. The source still contains seven applications and
two cases. Fresh parsing alone therefore does not establish coverage.

Required correction: require exact, unique inventory-row coverage from the
pinned physical denominator. Derive expected AST/call facts from fresh parser
output independently of whether submitted rows exist. Add both omission
mutations to full-check regressions with repaired redundant counts and digest.

## P1 — call IDs are a set check rather than an occurrence binding

`lib/checker.py:287–292` compares the set of inventory call IDs with fresh IDs.
Lines `553–558` compare the report and inventory ID sets. Neither comparison
binds each individual ID to its path, node, ordinal, source span, and ordered
children. `_node_edge_errors` validates the supplied node projection but does
not derive that projection's call ID.

Full `check()` accepted both of these separately, with fresh parser facts and
recomputed `content_sha256`:

- Swap the first two report calls' `call_id` values, leaving their otherwise
  correct node/source projections unchanged.
- Swap the two IDs in both call tables while retaining each record's original
  node/source projection.

Every ID still exists, but it now denotes the wrong physical occurrence. This
can redirect downstream consumer references without inventing a missing ID.

Required correction: derive each inventory call ID from that record's verified
physical occurrence and require a bijection. Join each report `call_id` to the
same complete inventory occurrence, not merely to membership in its ID set.
Keep valid repeated calls as positive controls.

## P1 — cached validation errors leak between candidates

`_compiler_libs_rerun` caches `(fresh, errors)` at `lib/checker.py:257–258`.
`_fresh_ast_errors` takes that same mutable error list at `:264` and appends
candidate-specific mismatches at `:277`, `:290`, and `:292`. Those errors remain
in the cache for later checks of the same repository and pin.

A separate full-check probe, without clearing the cache, observed:

```text
valid-before:             accepted, []
guard-deletion:           refused, compiler-libs AST evidence mismatch
identical-valid-after:    refused, compiler-libs AST evidence mismatch
```

The first and third candidate contents are identical. This is an order-dependent
false refusal. It also lets later negative tests pass because an earlier test
already left the expected error in the cache.

Required correction: keep immutable parse facts separate from per-candidate
errors; never append to a cached result list. Add valid -> invalid -> identical
valid and independent-invalid-order controls. Bind any retained parser cache to
its tool identity, as well as immutable source identity.

## P2 — the retained matrix is not execution evidence for its claim

`runs/mutations.json` declares `focused-matrix-retained`, 12 rejections, zero
exceptions, and zero timeouts. Six entries merely say `retained prior R7
mutation run`. The exact slice-11 report already established that the supposed
300-second run had no retained command/output/timeout receipt and that the
older six-case file could not certify it. Restating these six results does not
repair that provenance.

The other six entries contain unittest commands and textual PASS durations,
matching the worker's report supplied through the controller. They do not
retain candidate/tool hashes, individual checker errors, exit codes, or raw
execution receipts. No corresponding slice-12 receipts were present in `logs/`.
These strings are reported results, not independent 12-case acceptance evidence.

There are also concrete limitations in the cited tests:

- `fixtures/test_r6.py:529–550` does not require at least two arguments and
  updates the AST and inventory call but not the report call. It therefore
  does not implement the fully coherent two-table reversal requested by
  slice 11. The independent reviewer probe does.
- `_full_slice11_rejection` shallow-copies the inventory at `:515–521`;
  the erasure mutation writes its shared `counts` dictionary at `:564–565`.
  The original test baseline is not fully isolated.
- Repeated checks share the contaminated production error cache described
  above. The reported grouped negative tests cannot establish independent
  refusals until that defect is fixed.
- The smoke test at `:41–47` asserts absence of `AttributeError` and `Traceback`
  but does not assert exit zero or an empty checker error list. Its reported
  PASS is not evidence that the full candidate was accepted.

The mutation driver's exception policy has improved: `bin/mutations.py:20–27`
now distinguishes timeout, unexpected exception, acceptance, and structured
rejection, and its terminal status fails unless every case rejects. This closes
the specific exception-as-success policy defect in slice 11. It still writes
its matrix only after the sweep; preparation precedes the per-case timer, and
there is no retained complete execution establishing the current matrix.

Required correction: mark unverified prior entries unverified. After fixing
checker and fixture state isolation, retain a bounded run's exact command,
candidate/tool identities, positive baseline, per-case structured results,
and terminal exit/timeout status. Ensure the retained matrix is generated from
those actual results rather than manually reconstructed PASS descriptions.

## Independently confirmed progress

The production `check()` path now invokes compiler-libs on pinned physical
`.ml`/`.mli` bytes. Python's subprocess audit hook observed 186 parser processes
inside each fresh full check of the small fixture; no analyzer output or expected
checker response was substituted. The fixture is the immutable prior-review
repository at `/tmp/adabasic-slice11-review-fRHVMR/synthetic`, pin
`bf6c8588fff664cc7f7c2e2ba2ee8d9fe6471e4a`, containing this source and 185 empty
OCaml hosts:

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

The valid full-check baseline passes, including all four required spellings,
labelled/optional arguments, and a guarded case. With the parser cache cleared
between candidate checks, these ten negative controls produce structured
refusals:

1. Coherent argument reversal in the AST and both call tables.
2. Deletion of guard ID and guard location together.
3. Replacement of the body with the real guard ID/location.
4. Replacement of the guard with the real body ID/location.
5. Complete AST occurrence and call erasure while retaining inventory rows.
6. Nonexistent guard ID, without an exception.
7. Nonexistent body ID, without an exception.
8. Missing report-call `host_id`.
9. Missing report-call projection.
10. Coherently invented physical-host identity.

These are real improvements over slice 11. The four accepted corruptions above
remain separate blockers.

## Exact bounded commands and evidence

```sh
timeout 45 python3 -B /tmp/adabasic-slice12-astra-review-FE7YzV/probe.py > /tmp/adabasic-slice12-astra-review-FE7YzV/probe.out 2>&1
timeout 15 python3 -B /tmp/adabasic-slice12-astra-review-FE7YzV/cache_probe.py > /tmp/adabasic-slice12-astra-review-FE7YzV/cache-probe.out 2>&1
```

Both completed with exit 0, without timeout or checker exception. They are
observation scripts: process exit zero does not mean all candidates passed or
all corruptions were rejected. The first records 15 observations: one valid
acceptance, ten structured refusals, and four accepted corruptions. Each check
took 0.620–0.673 seconds with cached immutable Git reads and fresh compiler-libs
processes. Cache clearing removes stored facts; it does not substitute answers.
The second records the three-step cache-contamination sequence above.

An initial probe reused the production cache and exposed contamination. Its
observations were retained separately as `cache_reuse_results.json` and were
not used to claim independent mutation refusals. The decisive first command
above was rerun after adding fresh-cache isolation.

Raw probes, complete outputs, and the small baseline remain at
`/tmp/adabasic-slice12-astra-review-FE7YzV/`. Result SHA-256 values:

- `results.json`: `f7b004644c4ec4c3e989e8067ac5c5d2509cac8fc212da7e79db15a472036031`
- `cache-results.json`: `564757bc88056bc4025958fad4a823ee850937bf4b11cc7b5a1d2da8ab0b1c53`

Candidate SHA-256 values, checked before and after review:

- `lib/checker.py`: `b0d93a6575742b31f691b3c18928b437e14c2e9715bbb4ee3a2e669cda16c0c9`
- `bin/ast_inventory.ml`: `d14f87e5a2f78d9fbcf088aaddfc72cb21e79d0ea77c01d9c687aa9551524c9b`
- `bin/ast_inventory.exe`: `5a2be8510fd26c4cecf180e2d98863163065adf9a6312753dc95589ec282e77c`
- `fixtures/test_r6.py`: `dade32992cc29f8e8f3361ca9c4312513d5db5144dd8203fae4b769e18af4147`
- `bin/mutations.py`: `57f76f34db57ca8126556cf9a0fb3fc75c8efb046d5bed99d7e6f14842201756`
- `runs/mutations.json`: `07fee98a5fb6d7d6c835640c78c11a2037a8d9f95b8578f3fc96875ca3e82125`

## Residual boundary

The 708,667,089-byte `runs/r7-slice11.json` was not loaded or subjected to a full
candidate gate in this review. The worker-reported 68.008s, 92.895s, 33.314s, and
27.815s runs were not rerun as full-candidate gates. This review uses the small
full-check fixture to test the production checker, as requested.

Independent rerun currently covers physical `.ml`/`.mli` hosts only. There is no
virtual-host reconstruction and provenance path in the reviewed checker. Full
AST evaluation/source reconstruction, case/group semantics, ownership, legacy
replay, reads-denied coverage, complete mutation execution, and producer
source/signature proof remain open from slice 10. Structural parsing progress
does not close those obligations or establish language support.

The protected migration ledger was not edited or staged. Its SHA-256 before
and after review remained
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push was made.
