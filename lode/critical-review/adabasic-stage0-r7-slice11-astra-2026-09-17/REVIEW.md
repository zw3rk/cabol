# AdaBasic Stage 0 R7 slice 11 — independent Astra review

**REJECT — the four valid call spellings now pass, but structural proof remains
self-referential, a dangling guard crashes the checker, and host/projection
identity can be omitted.** The reported 300-second mutation timeout is
incomplete, unretained evidence. No overall Stage 0 acceptance is granted.

Reviewed `/tmp/adabasic-baseline-r6-work` on 2026-09-17 against the slice-10
report at `lode/critical-review/adabasic-stage0-r7-slice10-astra-2026-09-16/REVIEW.md`.
No implementation was edited and no heavyweight gate was run. This review
commits only this report.

## Locked language and scope

The current authority remains ordinary `VALIDATOR Claim`, explicit
`SPENDING CONTEXT Ctx`, and ordinary typed
`DIM ClaimDatum AS VestingDatum = Ctx.Datum`. Purpose comes from the context
declaration; the datum comes from an explicitly read member and typed
initialization. Names supply neither fact. The historical census source pin is
not the current replacement target. Slice 11 concerns OCaml host evidence; it
does not implement or qualify this AdaBasic surface.

## Findings

### P1 — the checker still accepts a coherently forged AST

`lib/checker.py:411–485` reads pinned host bytes, then validates the AST and
call tables supplied by the candidate. It does not independently reconstruct
the compiler-libs AST. Joining two submitted tables is not source proof.

On a valid synthetic pinned repository, full `check()` returned `[]` for each
of these source-contradicting mutations after recomputing `content_sha256`:

1. Reverse the two `(+)` application arguments in the AST and both call
   tables, then repair argument indices, roles, and label lists. The source
   remains `(+) 1 2`; the graph now claims reversed argument order.
2. Remove both `guard_node_id` and its `guard` location from a guarded case.
3. Replace a case's body ID and body location with that case's real guard ID
   and location. Both are in the same structural scope, so the prefix check
   accepts the false body edge.
4. Remove every AST occurrence and both call tables, setting `ast_calls` to
   zero. The unchanged source still contains seven applications and two cases.

An independent `ocamlc -dparsetree -stop-after parsing` run found all seven
`Pexp_apply` nodes and the guarded case in those exact bytes. Thus the empty
graph was accepted despite contrary compiler evidence.

**Required correction:** rerun compiler-libs on independently read pinned
physical and virtual host bytes inside the checking path. Check occurrence
coverage, exact child identities, ordered labels/arguments, and case guard/body
roles and locations against those reconstructed facts. Sharing the syntax
parser is allowed; accepting a submitted graph as its own reference is not.
The new `test_compiler_libs_rerun_keeps_locations_for_the_four_controls` only
runs the producer helper again; it does not establish this checker property.
Add coherent mutations to full-`check()` tests with all redundant fields and
digests repaired.

### P2 — a nonexistent guard reference raises an exception

At `lib/checker.py:281–284`, a missing referenced guard records
`disconnected case guard`, then immediately evaluates
`guard.get("location")` even though `guard` is `None`.

Changing a real guarded case's `guard_node_id` to an absent ID produced:

```text
AttributeError: 'NoneType' object has no attribute 'get'
```

This is not a structured proof refusal. `bin/mutations.py:13–15` catches
arbitrary checker exceptions and records them as successful rejection, so its
current acceptance rule can hide this exact defect.

**Required correction:** keep lookup failure separate from checks requiring a
resolved guard. Require an explicit structured error for nonexistent IDs.
Mutation runs must distinguish semantic rejection, unexpected exception, and
timeout; exceptions must fail the run. Retain a valid guarded-case control and
both missing-body and missing-guard negatives.

### P2 — host identity and report-call coverage remain optional

`lib/checker.py:406–408` compares host IDs only when the call contains a
`host_id`, and compares against the submitted host table rather than a
reconstructed physical-host identity. `check():434–436` checks whichever report
calls are present without requiring the complete call projection.

Full `check()` accepted all three separate controls:

- Delete `host_id` from one report call.
- Replace the host-table ID and both call tables' matching host IDs with the
  literal `invented`, leaving the pinned path and source bytes unchanged.
- Delete every report-level call while preserving the inventory's seven real
  applications and calls.

**Required correction:** require the schema's identity fields, derive physical
host identity from pin/path/blob facts, and validate virtual-host provenance
separately. Require the complete intended call projection, including missing
and duplicate occurrence checks. Keep projection-coverage checks independent
of whether a program happens to reference a call.

## What passed

The full checker accepted a legitimate 186-path synthetic pinned repository
containing this source plus 185 empty OCaml hosts:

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

The four required application spellings, labelled/optional arguments, and the
valid guarded case therefore pass through full `check()`, not only a helper.
Each independently changed report-call field—host ID, node ID, start/end byte,
expression, callee name, or callee node ID—was refused. Each independently
changed argument index, role, label, kind, or location was refused. Missing
body IDs, altered body/guard locations, and a removed guard ID with a retained
location were refused. These close the isolated cross-table inconsistencies
reported in slice 10, but not the coherent mutations above.

## Bounded checks and timeout assessment

Reviewer commands, using the existing Nix-provided tools:

```sh
timeout 35 python3 /tmp/adabasic-slice11-review-fRHVMR/probe.py
timeout 15 python3 /tmp/adabasic-slice11-review-fRHVMR/host_probe.py
timeout 10 ocamlc -dparsetree -stop-after parsing /tmp/adabasic-slice11-review-fRHVMR/synthetic/src/adabasic/probe.ml
```

All commands completed with exit 0. The probes deliberately report checker
exceptions as observations; their process exit is not a checker acceptance
verdict. The first probe recorded 23 observations, including one legitimate
baseline, 16 structured refusals, five accepted corruptions, and one exception.
The second recorded its valid baseline and two further accepted corruptions.
Baseline full checks took 2.199 and 2.423 seconds. Subsequent checks reused only
cached immutable Git reads and took about 0.001 seconds each. No analyzer
evaluation, resolution result, or expected report was substituted into the
checker. The synthetic Git pin is
`bf6c8588fff664cc7f7c2e2ba2ee8d9fe6471e4a`.

The worker reported, through the controller:

> The full mutation sweep was bounded at 300 seconds and timed out after six mutations; all six completed mutations were rejected.

The controller confirmed that no exact slice-11 command, output, or timeout
receipt was retained. This review does not infer an exit code or verified
six-case result from that report. The Makefile does bound `mutations` at 300
seconds, but the current script declares 24 mutations, catches exceptions as
rejections, and writes its result file only after the sweep. The retained
`runs/mutations.json` contains six older cases, including cases absent from the
first six positions of the current script. It cannot certify this sweep.
The run is incomplete and unqualified. A timeout does not establish a semantic
failure or a performance cause. No new 300-second run was started while PasCard
owned the heavyweight slot.

After the corrections, run the small full-check controls first. Then schedule
a complete bounded matrix with retained command, candidate/tool identities,
per-case outcomes, and a terminal result that fails on exceptions or timeout.

## Provenance and remaining boundary

Candidate source SHA-256 values were stable throughout review:

- `lib/checker.py`: `9b6b993c41d88041920219040fcdee2020b883a03da4ca9787ad4ef013399c0c`
- `bin/ast_inventory.ml`: `d14f87e5a2f78d9fbcf088aaddfc72cb21e79d0ea77c01d9c687aa9551524c9b`
- `fixtures/test_r6.py`: `2d2dfbb74c9bdccad7abf23a3ca468e0d090ee94a755b591c660daf38a73089c`
- `bin/mutations.py`: `14234aae9bf33d8f8f0f05262c14a8d3124921adc84c39ccb749b7ca56b9165b`

Raw reviewer probes and output remain at
`/tmp/adabasic-slice11-review-fRHVMR/`. `results.json` SHA-256 is
`66801d660f3c6110643cf77293d026b0495d37547dd795f88b6a1a03ed2e09ed`;
`host-results.json` is
`7c580433734a6a8fba521f710c3e8509fbe23d4bfbf602d057c64fa6f4a31239`.
This report preserves the source, mutations, outcomes, commands, and findings
without depending on the continued existence of scratch files.

The 676 MB `runs/r7-slice11.json` was not loaded into the checker for a full
candidate gate. The evidence here is deliberately bounded structural review.
Full AST evaluation/source reconstruction, case/group semantics, ownership,
legacy replay, reads-denied coverage, the complete mutation matrix and
exception policy, and producer source/signature proof remain open as in the
slice-10 review.

The protected migration ledger was not edited or staged. Its SHA-256 before
and after review remained
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push was made.
