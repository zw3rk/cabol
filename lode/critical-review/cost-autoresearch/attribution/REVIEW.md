verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Round 1, 2026-10-17. Implementer: muse. Reviewed HEAD `9b24deb0d` on
`family/cost-attribution`, limited to commits `2f406fe6c`, `60146c82c`,
`faad6147c`, `989f9ffb0`, `0a70228ab`, and `9b24deb0d` after base
`606793239`. The integration changes brought by the merge of `e16c7d903`
are excluded.

The sampled execution budgets are exact, and the requested tests pass.
The attribution report and experiment orders are not ready to guide the
first cost experiments. The required changes below concern this lane's
instrument, derived evidence, report, and hypothesis orders; they do not
require changing compiler semantics or the locked fixtures.

## Findings and exact required changes

### R1 — P1: source-map decoding and cost weighting corrupt the span evidence

`scripts/cost/regions.py:261` assigns `name_index = fields[4]`. The fifth
field is a **delta**, including across generated lines. The writer already
maintains `prev_name_idx` in `src/uplc/source_map_v3_writer.ml`, and the
existing decoder accumulates `state.name_index` in
`src/backend/source_map_v3_reader.ml:286`. Negative deltas are currently
discarded as invalid absolute indices; positive deltas select unrelated
names. The stem fallback then joins against those incorrect associations.

The independent `delta-names.map` probe maps `a`, `b`, `c`, then `b`, using
positive and negative name deltas across two generated lines. The lane
decoder loses `c`. On the actual locked maps, corrected delta decoding
changes the spans of 111 CABOL, 100 PasCard, 95 AdaBasic, 100 Karda, and
110 CardaLog names.

A second error is in the evidence generator:
`cost-attribution-o3/analyze_o3.py:48` assigns builtin CPU to `stack[-1]`.
The trace explicitly stores the innermost scope **first**; the production
region aggregator correctly uses `stack[0]`. The reported cost-weighted
coverage and hot lines therefore combine incorrect names with incorrect
scope weights.

For the existing O3 artifacts, using accumulated name deltas, the existing
stem fallback, and innermost-scope builtin weights gives:

| language | resolved scopes | CPU under scopes with a span |
|---|---:|---:|
| CABOL | 112/113 | 99.8052% |
| PasCard | 98/99 | 99.7922% |
| AdaBasic | 100/101 | 99.7852% |
| Karda | 96/97 | 99.7887% |
| CardaLog | 111/112 | 99.7947% |

These are binding-to-span coverage figures, not proof of fine semantic
region attribution. In particular, AdaBasic's `ctx_0` does have a mapped
span (`family_vesting_claim.abas:5:2`); its directly charged CPU is 627,012,
not the reported 21.0M. The report's 55% span-less/47% anonymous-root
explanation is an analysis defect, not an established compiler limitation.
Karda still has library-like line numbers labeled with the fixture path;
that provenance ambiguity must remain explicit after recomputation.

Required: accumulate the name-index delta; add a regression covering
nonzero, repeated, negative, and cross-line name deltas; fix the analysis
scope index; regenerate O1/O3 span joins, coverage, hot-site tables, and
all dependent claims in `ATTRIBUTION.md` and the evidence. Withdraw the
incorrect AdaBasic gap explanation. Do not fix the unrelated compiler
map producer as a prerequisite to this lane's measurement correction.

Evidence: `map-probe.json`, `map-*-canonical.json`, `bounds-arithmetic.json`,
and `review_probes.py` in the probe directory identified below.

### R2 — P1: the reported top builtin costs omit most executed calls

`regions.attribute_trace` sorts **individual calls** and returns only ten
under `top_builtins_cpu`/`top_builtins_mem` (`regions.py:355–390`). The
campaign retains six of those calls per program; `analyze_o3.py` sums that
truncated list and calls it the family-wide builtin total. This suppresses
frequent cheaper operations, the very cost centres this lane must measure.

Recomputing all builtin calls in the same 61 saved campaign traces gives:

| builtin | full CPU total |
|---|---:|
| tailList | 223,756,620 |
| ifThenElse | 137,572,641 |
| sndPair | 111,179,736 |
| headList | 81,320,700 |
| fstPair | 68,677,180 |
| nullList | 67,212,999 |
| equalsData | 21,456,731 |

The report instead lists `sndPair` 44.2M, `equalsData` 18.1M, `fstPair`
4.7M, and `sha2_256` 1.9M as the top centres. Those are partial sums of
selected calls. They are not measured totals by builtin, and their ranking
is wrong.

Required: aggregate every executed call by builtin name for CPU, memory,
and count before ranking or truncating. Expose the full aggregates through
the attribution output, preserve any individual-call ranking under a clear
separate label if useful, regenerate the family totals and ranking, and
revisit the hypothesis ranking. Add a discriminating aggregation test in
which many cheaper calls outrank a few expensive calls.

Evidence: `evidence-probe.json` and `evidence_probes.py`.

### R3 — P1: root-level accounting is presented as measured decode cost

`ATTRIBUTION.md:49–90` reports 100% attribution and context shares of
98.9% PasCard, 98.7% Karda, and 98.9% CardaLog without identifying them as
the attribution granularity floor acknowledged in the earlier report.
The current raw traces resolve 45,712,686, 44,903,936, and 46,277,850 CPU,
respectively, through the bare `ctx_0` decider. Descendant contract work
also runs under that root. A program-header span does not make all of
that work context decoding. Zero budget residual establishes complete
cost accounting, not correct separation of decode, signature, validity,
and program logic.

AdaBasic has a related attribution limitation even after R1 fixes its
false span-less claim: `ep_pure_sig_done_*` is a continuation for work
after the shape walk (`src/adabasic/basic_ctx_decode.ml:358–405`), not an
exclusive signatory-walk phase. The largest such decider receives
12,758,812 CPU. Naming the continuation does not measure removable fixed
walk overhead.

Required: label the opaque context-root buckets as coarse attribution
floors/unresolved sub-root cost, state their measured CPU/memory shares,
and distinguish accounting completeness, span coverage, and semantic
region coverage. Keep Karda's mixed coordinates and other unresolved
ownership explicit. Revise the report and hypotheses so they do not turn
root/header/continuation ownership into a decode or walk cost finding.
The corrected AdaBasic span coverage from R1 must replace the false
span-less-root explanation.

Evidence: `evidence-probe.json` (`locked.*.top_decider_costs`) and the raw
traces. The earlier O1 implementer report already states that the opaque
root bucket is an attribution floor, not a context-cost finding.

### R4 — P1: six hypothesis bounds are unsupported as saving ceilings

All seven JSONL records name a cost centre and a proposed numerical bound,
but naming a region or subtracting budgets does not establish the stated
redundant work. The records require these individual corrections:

| hypothesis | result and required correction |
|---|---|
| `cabol-fc03-datum-list` | The datum bucket is 69,498,626 CPU (81.0108%). The subtraction 85,789,327 − 20,990,031 = **64,799,296** is reproducible, but not a saving bound: CABOL reads five datum-provided keys and a datum threshold; the Karda comparator uses three fixed authorized keys and threshold 2. Withdraw the claim that these are the same workload and the resulting 64.8M ceiling. Measure the repeated work on the CABOL path, or retain only a clearly labeled broad cost-centre ceiling. |
| `cardalog-dispatch-decode-once` | 54,063,123 − 25,895,661 = **28,167,462** is reproducible. However, the dispatch uses `vault_family_claim` with a four-field datum and Constr redeemer; `claim.clog` uses `vault_literal_claim`, a literal beneficiary/minimum/deadline, and different data. This difference is not isolated dispatch/redecode overhead. The four span sites are also affected by R1. Use a controlled equivalent path/input or withdraw the 28.2M saving ceiling and repeated-decode finding. |
| `karda-validator-decode-once` | Three source line sites do not establish three equal decode passes. The order mixes 37.1M/81.6% with the unequal 30.1M + 5.7M + 5.6M figures (41.4M), then takes two thirds. The 27.6M ceiling relies on an unmeasured equal-pass/redundancy assumption and incorrect map evidence. Withdraw it until the same repeated operation and its exclusive cost are measured. |
| `adabasic-signatory-fixed` | The 12.3M number is a fitted intercept, not measured removable fixed walk work. With the beneficiary last, the signer-region CPU is 15,245,637 / 18,166,521 / 21,087,405, giving slope 2,920,884 and intercept **12,324,753**. With the beneficiary first, the slope is 1,792,343. The classification includes the post-walk continuation (R3), and the `ep_pure_*` shape walk is emitted by `basic_ctx_decode.ml`, not the order's asserted `transform_validate.ml` path. Record the probe inputs/position, identify the active lowering, and isolate the targeted work before calling the intercept a saving ceiling. |
| `validity-fence-share` | CABOL's measured validity bucket is 15,069,823 CPU; half is **7,534,911.5**. No trace evidence establishes two equal redundant range decodes. One source `VALIDATE` plus a large region share does not establish repeated decoding. Drop the half-share ceiling or measure the repeated operation; do not apply the CABOL-derived number to CardaLog without a corresponding measurement. |
| `kind-test-unwrap-pairs` | Supported as a measured **builtin CPU component**: 17 `chooseData` plus 10 `unConstrData` cost **1,850,255** CPU per non-CABOL locked fixture; CABOL has 11 unwraps and costs **1,874,843**. A 1.9M rounded ceiling covers this component. Call it the combined builtin spend, not 17 proven one-to-one removable pairs or a demonstrated saving. Keep explicit kind checks before unsafe unwraps. Any bound on additional CEK savings needs those affected steps included. |
| `hoist-forced-builtin` | The claimed six identical `sndPair` calls in one locked PasCard scope are absent. The largest `(sndPair, innermost scope)` group has **one** call. The artifact has ten projections on ten distinct `cp_*` arguments, each once, and already binds the forced `sndPair` builtin in its prologue. Six calls selected for display are not six identical arguments. Drop or remeasure/retarget this hypothesis; 6 × 141,992 = 851,952 is not measured redundant work. Argument sizes alone cannot establish argument identity. |

Required: correct or remove the unsupported saving bounds and factual
premises in both `hypotheses.jsonl` and `ATTRIBUTION.md`; rank only after
the corrected measurements. It is acceptable to mark a candidate
unmeasurable or speculative pending finer instrumentation. Do not present
an assumption as a measured ceiling.

Evidence: `bounds-arithmetic.json`, `evidence-probe.json`,
`mixed-signer-probe.json`, saved traces, and the referenced contract sources.
This recomputes more than the requested two bounds and distinguishes
correct arithmetic from unsupported interpretation.

### R5 — P2: worker orders omit required restrictions; plan row 5 is missing

`ATTRIBUTION.md:155–157` states the four common restrictions, but each
worker receives the JSONL record's `order` text. None of the seven orders
contains all four restrictions. Only the first explicitly says the five
fixture matrices stay one; the sixth explicitly bans builtin fault
substitution. Statements such as “same guard matrices” and “no check
touched” do not carry the complete required order text, particularly the
ban on dropping checks of unread data.

Required: include in **every** order: “Do not remove a check, replace an
explicit test with a builtin fault, or drop a check of data the program
does not read; the five fixture matrices must stay one.” Retain the
no-limit/no-early-exit constraints where signatory walks are targeted.
The proposed operations do not otherwise explicitly demand a ruled-out
semantic change, but their missing constraints must be repaired before
dispatch. In particular, kind-test fusion cannot bypass a Data-kind guard
and rely on `unConstrData` faulting.

Also account for PLAN candidate **row 5**, “Emit no projection that nothing
reads, where the check stays.” The report maps rows 2, 3, 4, 6, 7, 8, and 9
but omits row 5. Give it a measured disposition (kept, dropped, or
unmeasurable), without dropping validation of unread data.

## What I checked

- Read both work orders, the relevant PLAN candidates/out-of-bounds and
  rulings, the six lane commits, the observer and trace driver, cost model,
  region/span logic, attribution command/tests, `ATTRIBUTION.md`, both
  implementer reports, and the specified JSON/JSONL evidence. Inspected
  the active contract/lowering code where a hypothesis needed it.
- Default-off review: existing `run`/`run_applied` pass `None`; lazy
  `ifThenElse` handling and the larger evaluation budget are confined to
  observed entry points. The lane adds no compiler-output transformation.
  Executed the existing `backend:22:eval: C00 reject applied → Failure`
  and `backend:25:eval: saturated ifThenElse` tests from
  `_build/default/test/backend/test_backend.exe`, with the sequential
  runner, `-only-test`, and OUnit output/cache files disabled. Both pass
  (one selected test per invocation, 70 skipped). No default-off semantic
  regression was found in the examined paths; this is not an exhaustive
  equivalence proof.
- Re-ran the built cost-trace executable and costed its fresh output in
  Python. All 11 validation rows and two additional programs return unit
  and match fixed pluc exactly:

| program | context | CPU | memory | residual CPU/memory |
|---|---|---:|---:|---|
| locked-fc01-cabol | vesting_claim | 49,323,223 | 173,002 | 0 / 0 |
| locked-fc01-pascard | vesting_claim | 46,240,786 | 161,841 | 0 / 0 |
| locked-fc01-adabasic | vesting_claim | 44,746,157 | 156,688 | 0 / 0 |
| locked-fc01-karda | vesting_claim | 45,480,036 | 159,040 | 0 / 0 |
| locked-fc01-cardalog | vesting_claim | 46,805,950 | 166,519 | 0 / 0 |
| fc00-cardalog-port | spending_empty | 7,745,846 | 22,985 | 0 / 0 |
| fc01-adabasic-claim | vesting_claim | 33,668,581 | 97,146 | 0 / 0 |
| fc02-cabol-ref | hello_constr | 23,614,207 | 76,260 | 0 / 0 |
| fc04-karda-port | mint_one | 12,253,198 | 40,004 | 0 / 0 |
| fc06-pascard-port | htlc_family_claim | 25,366,668 | 69,705 | 0 / 0 |
| fc06-pascard-port | htlc_family_refund | 35,624,168 | 100,423 | 0 / 0 |
| fc03-cabol-ref (additional) | cabol_multisig | 85,789,327 | 281,863 | 0 / 0 |
| fc05-cardalog-dispatch (additional) | vault_family_cancel | 21,493,536 | 61,303 | 0 / 0 |

- Also rechecked the dispatch claim (54,063,123 CPU / 158,838 memory,
  exact) and the documented signer-scale probes, including signer-position
  controls. Every evaluated probe uses the fixed evaluator by full path:
  `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.
- Ran the Python-only equivalent of `make test-cost-unit`:
  `python3 -m unittest discover -s scripts/test/cost`, with the fixed
  evaluator directory first on `PATH`, bytecode writing disabled, and
  `TMPDIR` inside the probe directory. **296 tests pass**, exit 0,
  94.778 seconds. The log's intentional negative-test diagnostics are not
  suite failures. No Dune, Lake, Lean, builds, full suite, commits, or
  pushes were run.
- Reused the implementer's already compiled UPLC artifacts, preserving
  artifact paths and SHA-256 digests in `exactness.json`. I did not rebuild
  them or requalify integration/compiler changes excluded from this review.
  Exactness here establishes the tested artifacts/accepting paths, not
  every builtin, every input, or unreported rejected-run budgets.

Probe directory:
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/attribution-probes/`.

Reproduction (from the worktree, with bytecode writing disabled): run
`python3 <probe-directory>/review_probes.py`, then
`python3 <probe-directory>/evidence_probes.py`. These scripts use bounded
subprocesses and the fixed evaluator above. Supporting files include
`exactness.json`, `reference-tests.json`, `reference-test-*.log`,
`unittest.log`, `map-probe.json`, `evidence-probe.json`,
`mixed-signer-probe.json`, `bounds-arithmetic.json`, and fresh trace JSONs.
The implementer evidence was read only. This dossier and probe files are
the only review changes.
