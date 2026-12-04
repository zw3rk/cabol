verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)

Round 1. Author: muse, worker of scripts/cost/loop.py run 2.
Reviewed exactly `git diff a50423328 738f0b7d1` in
`src/backend/residual_sc_fragment.ml`, its `.mli`, and
`src/pascard/family_fc_residual.ml`. HEAD:
`738f0b7d1c0a9c4daad9715c22b2d1e032696dc2`; branch
`family/cost-exp/pascard-family-context-once`. The checkout began clean.
No blocking finding remains. This accepts this experiment under ruling 28,
not the compiler as a whole.

Evidence directory `P`:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-pascard-probes
```

**F1 — Every removed FC05 check has an equal earlier evaluation.**

Locations: `src/pascard/family_fc_residual.ml:99`, `:110`, `:131`, `:152`,
`:160`, `:171`, `:176`; helpers at
`src/backend/residual_sc_fragment.ml:2509`, `:2826`, `:2943`, `:3156`,
`:1342`, `:704`, `:577`, `:674`.

FC05 now composes its existing purpose gate and checked datum envelope with
one decoded context. Fields remain in their selected arms. The old
per-field walks tested **Maybe tag == Nothing**, not datum tag/arity anew.
The new envelope explicitly retains that Nothing predicate next to Just.
It runs on the same tag obtained from ScriptInfo field 1. Just/arity and
datum tag/arity checks still run, including for fields the selected arm
never reads. No explicit test is replaced by an unwrap fault.

Complete accounting for the requested **9 equalsInteger, 15 ifThenElse,
6 nullList** reduction on `vault_family_claim` follows. Indices are
zero-based positions in `trace.vault_family_claim.SIDE.json`'s `builtins`
array. Every predicate in this table is immediately followed by its
associated `ifThenElse` at index + 1 on both sides.

| Predicate and value | Baseline predicate indices | Equal earlier candidate predicate | Net predicate / branch calls removed |
|---|---|---|---:|
| Maybe tag == 1; tag is 0. Claim signer, deadline, paid beneficiary, minimum reads | 99, 118, 139, 158 | 27, fc05.datum.constr / datum_scope_maybe_tag, before all four reads | 3 / 3 |
| ScriptContext tag == 0; original context, repeated by signer, validity, paid legs | 45 shared, 171, 213, 294 | 47, fc05.redeemer.projection / context_pair | 3 / 3 |
| TxInfo tag == 0; context field 0, repeated by those three legs | 57 shared, 182, 224, 305 | 59, fc05.redeemer.projection / txinfo_pair | 3 / 3 |
| nullList after exactly 3 ScriptContext fields, repeated by those three legs | 53 shared, 177, 219, 300 | 55, shared context suffix 3 | 3 / 3 |
| nullList after exactly 16 TxInfo fields, repeated by those three legs | 79 shared, 202, 243, 324 | 81, shared TxInfo suffix 16 | 3 / 3 |

Equality falls 24 -> 15, emptiness 22 -> 16, branches 54 -> 39.
This uses the identical predicate on an identical/equal value, not a
different predicate that already decides the answer. The other envelope
predicates remain: Just 25 -> 25, Just arity 29 -> 31, datum tag 34 -> 36,
datum arity 41 -> 43. Spending purpose tag/arity remain 7/12; Claim
dispatch tag/arity 84/86 -> 86/88.

The equality proof is structural: UPLC Data is immutable; every removed
context decode consumes the same context variable and every TxInfo decode
its field 0. Every datum walk follows context field 2, ScriptInfo field 1,
Just field 0, exactly as the dominating envelope. Arity predicates consume
the suffix after exactly 3 or 16 tails of those same field lists.
Terminal-empty spine identity alone would not establish this. The source
relationship between the records does. Short lists still fault in the
earlier prefix; long lists still reach its explicit null test.

Cancel's one Nothing predicate remains (101 -> 27). Its repeated context
and TxInfo tags 112/123 map to 47/59; arity tests 118/143 to 55/81.
Net removals: two equalities, two nulls, four branches. It adds no validity
or output-payload decode. Unread Claim fields 0/2/3 still accept wrong kinds
on Cancel; exact arity still covers all four fields.

Claim scalar/core operations are unchanged: unBData 6, unIData 4,
unListData 2, unMapData 2, equalsByteString 4, chooseData 1,
lessThanInteger 1, lessThanEqualsInteger 3. The interval outer exact arity,
lower-bound and Finite tags, closure kind/empty fields/tag range/equality,
effective endpoint, minimum nonnegativity, output/address/credential
checks and value/threshold walk remain on equal values. No unread
datum-field kind test was added. See the predicate files and source cores
`src/backend/residual_sc_fragment.ml:5701` and `:6715`.

**F2 — FC06 retains every check; both programs retain rejection/decode order.**

Locations: `src/pascard/family_fc_residual.ml:241`, `:294`, `:305`, `:312`;
`src/backend/residual_sc_fragment.ml:3156`, `:5701`, `:6180`, `:6186`.

FC06's envelope, Claim fields/preimage/hash/signature and dispatch are
unchanged. Its accepting Claim trace is identical in builtin names,
argument sizes and structural argument hashes, with equal CEK counts and
costs. Its smaller script comes from the other arm.

Refund removes two repeated wrappers. Baseline context tag tests 101/143
map to retained 47; TxInfo tags 112/154 to 59; context arity 107/149 to 55;
TxInfo arity 132/173 to 81. Each associated branch stays with that earlier
predicate. Net: four equalities, four null tests, eight branches. Maybe
Just/Nothing, datum tag/arity, Refund dispatch tag/arity, seller/deadline
unwraps, membership and every interval/closure test remain. The final
comparison is still `deadline < effective_lower`: closed equality rejects;
open equality accepts through the existing +1 endpoint conversion.

Both programs preserve purpose gate -> datum envelope -> context/TxInfo
shape decode -> redeemer dispatch -> selected datum unwraps -> signer ->
validity -> payout, where applicable. The new FC05 Nothing predicate moves
into an already-decoded Maybe envelope. After Just==0 it is a total,
false integer comparison; it cannot add rejection or preempt a fault.
On a later envelope failure it adds that comparison/branch, not a
context/TxInfo decode or walk.

The baseline shared decoder already captured raw outputs, validity and
signatories before dispatch. Reusing those values does not eagerly unwrap
or traverse their payloads. Failed membership still prevents interval
decode; Cancel still never decodes interval/output payloads. Datum failures
still precede TxInfo failures, with the same check-versus-fault outcome.
All 16 datum/TxInfo dual-invalid combinations were run on all four seeds.

**Unchecked reachability:** both supplied public compilers refuse both
programs with `--unchecked=ledger-context`: exit 1, `PASC-CHECK-ROUTE:
route canonical refuses unchecked check classes: ledger-context
(command line)`, no UPLC. Policy is enforced at
`src/pascard/product_compile.ml:793` and `:809` before canonical lowering.
These are compile refusals, not runtime rejection observations.
The changed code is unreachable in that configuration. Exact argv/logs
are retained in `P/compile.json` and `P/compile/`.

**F3 — The backend extension preserves existing semantics, names and ownership.**

Locations: `src/backend/residual_sc_fragment.ml:6115`, `:6158`, `:6166`,
`:6172`, `:6180`; `src/backend/residual_sc_fragment.mli:817`;
`src/pascard/family_fc_residual.ml:305`.

The generalized generator passes its new strict Boolean to the existing
`validity_starts_core`. Both old in-context APIs explicitly pass false,
their former constant. Allocations, source sites, rejection branches,
raw validity input and finish ownership are otherwise unchanged. The new
API validates its bound variable and passes true with that live operand.
This is the strict core already used by the standalone helper
(`src/backend/residual_sc_fragment.ml:5799`, `:6233`).
No new decoder or lowering path is introduced.

It retains `in_context_builder` (`:1145`), fresh/fresh_private allocation
and the owned finish. In the concrete caller, the deadline field binding
dominates its use. Datum adoption remains private and unchanged; FC05
constructs envelope/context together rather than adopting a captured
foreign envelope.

`P/backend.ml` was interpreted against the existing installed .cma
libraries. Strict-only and nested inclusive/strict programs were generated
for context variables ctx, a4g0, a4g1, then compiled via
Compile.compile_from_cps with source maps. All six compile and deterministic
CPS checks pass. **72 fixed-pluc evaluations** pass for two live deadlines,
closed/open bounds and lower values D-1/D/D+1, exercising private-name
avoidance and nested allocation. A foreign-context success returns
A4G-E-OWNERSHIP; a whitespace-containing deadline name returns
A4G-E-CONTEXT; finalizing a captured owned fragment raises
A4G-E-UNWRAPPED-CONTEXT. `P/backend.log` retains nonfatal unused-binding
and nesting warnings; `P/backend-eval.json` retains the executions.

Fresh public compilation of **all 66 non-gap cost-manifest programs with
both compiler directories** changes only the two expected PasCard UPLC
files. This includes every cost-corpus program using the changed helper
generator and programs from all four other languages:

| Language | Fresh program pairs | UPLC changed |
|---|---:|---:|
| adabasic | 12 | 0 |
| cabol | 10 | 0 |
| cardalog | 15 | 0 |
| karda | 15 | 0 |
| pascard | 14 | 2 |

Every fresh artifact equals the supplied saved artifact on its side.
A separate inventory of all 66 supplied UPLC files finds those same two
changes and no missing candidate files. `P/compile.json` records 136 CLI
attempts: 132 successful emits and four intended unchecked refusals.
`P/inventory.json` retains saved-artifact hashes.

Additional successful public compiles of PasCard canonical_claim_v2,
canonical_recovery_vault and AdaBasic FC05 claim are byte-identical.
Two additional old AdaBasic identity examples fail equally with ABAS-E2401
on both public CLIs; they establish unchanged refusal only, not output
compatibility. `P/extra-compile.json` retains those attempts. The unchanged
strict:false construction establishes compatibility of other old generator
callers; this is not a claim to have compiled all possible source programs.

**F4 — The saving is fully explained by equal-value decodes/walks and CEK work.**

Locations: `src/pascard/family_fc_residual.ml:110`, `:131`, `:152`, `:160`,
`:176`, `:305`, `:312`; `src/backend/residual_sc_fragment.ml:704`,
`:1342`, `:2826`. Fresh `P/trace.*.json`, `P/attr.*.json`,
`P/reuse.*.json` and `P/traces.json` use the supplied baseline tracer
and pinned cost model. All eight accepting trace totals match full-path
fixed pluc with zero CPU/memory residual.

| Context | CPU baseline -> changed | Memory baseline -> changed | CEK steps baseline -> changed |
|---|---:|---:|---:|
| vault_family_claim | 56,429,451 -> 33,212,997 | 164,584 -> 108,268 | 1,546 -> 1,033 |
| vault_family_cancel | 21,493,536 -> 15,058,307 | 61,303 -> 45,889 | 573 -> 433 |
| htlc_family_claim | 16,321,010 -> 16,321,010 | 48,381 -> 48,381 | 455 -> 455 |
| htlc_family_refund | 31,738,478 -> 21,589,687 | 92,261 -> 66,469 | 867 -> 630 |

Vault Claim's exact **23,216,454 CPU** reduction is:

| Removed work | Calls removed | CPU removed |
|---|---:|---:|
| unConstrData / sndPair / fstPair | 22 / 22 / 10 | 5,083,710 |
| tailList / headList | 78 / 18 | 7,866,414 |
| equalsInteger / nullList / ifThenElse | 9 / 6 / 15 | 2,058,330 |
| CEK steps | 513 | 8,208,000 |
| Total | | 23,216,454 |

Thus builtin CPU is 31,693,351 -> 16,684,897; CEK/startup CPU is
24,736,100 -> 16,528,100. Other builtin counts/costs do not change.
The complete walk accounting is:

| Repeated baseline walk | Tails removed | Heads removed |
|---|---:|---:|
| Four datum reads: context -> ScriptInfo (2 tails), ScriptInfo -> Maybe (1); re-read ScriptInfo, Maybe, datum | 4 x 3 = 12 | 4 x 3 = 12 |
| Signer: context arity 3 + TxInfo arity 16; re-read TxInfo/signatories | 19 | 2 |
| Validity: same 19 + validity projection at field 7 | 26 | 2 |
| Payout: same 19 + outputs projection at field 2 | 21 | 2 |
| Total | 78 | 18 |

The selected datum-field projections remain, including the second
beneficiary read for payout. The removed intermediate reads carried no
field-kind predicates. F1 accounts for each wrapper's explicit tag/arity
tests. Each removed operation reads an equal record/list from the shared
immutable context.

Fresh unConstrData spines explain why reuse.py counts many walks as first
visits: that identity-based count does not bound equal-value elimination.
The order's 5,190,042 CPU decode-repeat bound on Vault Claim omits most
walk/CEK work. Across the four affected accepting rows, CPU falls by
39,800,474 versus the order's 9,910,662 decode-side bound. These are
execution units, not compiler latency. The loop's recorded 13.30% PasCard
fee drop also includes script-size reductions; FC06 Claim can have equal
CPU and a lower fee. That percentage is the judge result, not a fresh
whole-corpus fee measurement by this review.

Probe table:

A = ACCEPT; C = REJECT/check (explicit error); E = REJECT/evaluator
(builtin fault). Entries show baseline / changed. Unchanged acceptance of
an unread malformed payload is distinguished from rejection.

**759 paired inputs; 1,518 fresh fixed-pluc evaluations; zero verdict or
rejection-kind differences; zero setup/tool errors.**

| Accepting seed | Pairs | Baseline A / C / E | Changed A / C / E | Differences / errors |
|---|---:|---:|---:|---:|
| vault_family_claim | 215 | 74 / 55 / 86 | 74 / 55 / 86 | 0 / 0 |
| vault_family_cancel | 181 | 80 / 38 / 63 | 80 / 38 / 63 | 0 / 0 |
| htlc_family_claim | 183 | 78 / 39 / 66 | 78 / 39 / 66 | 0 / 0 |
| htlc_family_refund | 180 | 61 / 48 / 71 | 61 / 48 / 71 | 0 / 0 |

| Probe family (all four seeds where applicable) | Pairs | Baseline A / C / E | Changed A / C / E |
|---|---:|---:|---:|
| Original accepting contexts | 4 | 4 / 0 / 0 | 4 / 0 / 0 |
| Manifest declared rejecting contexts | 10 | 0 / 10 / 0 | 0 / 10 / 0 |
| All five non-Spending purposes | 20 | 0 / 20 / 0 | 0 / 20 / 0 |
| ScriptContext outer record | 16 | 0 / 8 / 8 | 0 / 8 / 8 |
| TxInfo outer record | 16 | 0 / 8 / 8 | 0 / 8 / 8 |
| Other unread TxInfo payloads | 112 | 112 / 0 / 0 | 112 / 0 / 0 |
| Outputs, address, credential, value | 42 | 21 / 7 / 14 | 21 / 7 / 14 |
| Validity range, bound, finite endpoint, closure, unread upper bound | 108 | 80 / 14 / 14 | 80 / 14 / 14 |
| Signatories | 20 | 4 / 8 / 8 | 4 / 8 / 8 |
| Redeemer | 15 | 0 / 9 / 6 | 0 / 9 / 6 |
| ScriptInfo | 16 | 0 / 8 / 8 | 0 / 8 / 8 |
| Unread spending output reference | 32 | 32 / 0 / 0 | 32 / 0 / 0 |
| Maybe datum | 16 | 0 / 8 / 8 | 0 / 8 / 8 |
| Datum and every datum field | 48 | 16 / 16 / 16 | 16 / 16 / 16 |
| Dual-invalid datum / TxInfo cross product | 64 | 0 / 32 / 32 | 0 / 32 / 32 |
| Wrong purpose plus malformed TxInfo | 4 | 0 / 4 / 0 | 0 / 4 / 0 |
| Every short record length (context, TxInfo, ScriptInfo, datum) | 100 | 0 / 0 / 100 | 0 / 0 / 100 |
| All four non-constructor kinds for datum, redeemer and Maybe | 48 | 0 / 0 / 48 | 0 / 0 / 48 |
| Nothing [], Maybe tag 2 and tag 99 | 12 | 0 / 12 / 0 | 0 / 12 / 0 |
| Unknown redeemer constructor | 4 | 0 / 4 / 0 | 0 / 4 / 0 |
| Extra signatory kind, trailing element and long-list controls | 28 | 4 / 8 / 16 | 4 / 8 / 16 |
| Closed/open lower bound around live deadline | 24 | 20 / 4 / 0 | 20 / 4 / 0 |

Wrong-kind datum fields demonstrate selected-arm noninterference. Vault
fields 0..3 are beneficiary/custodian/deadline/minimum; HTLC fields are
seller/buyer/hashlock/deadline. Exact envelope arity still covers all four.

| Wrong-kind datum field | Vault Claim | Vault Cancel | HTLC Claim | HTLC Refund |
|---|---|---|---|---|
| 0 | E / E | A / A | A / A | E / E |
| 1 | A / A | E / E | E / E | A / A |
| 2 | E / E | A / A | E / E | A / A |
| 3 | E / E | A / A | A / A | E / E |

Complete dual-invalid table: integer value, constructor tag 99, missing
last field, or extra integer field, applied independently to datum/TxInfo.

| Datum / TxInfo invalid form | Vault Claim | Vault Cancel | HTLC Claim | HTLC Refund |
|---|---|---|---|---|
| integer / integer | E / E | E / E | E / E | E / E |
| integer / wrong_tag | E / E | E / E | E / E | E / E |
| integer / short | E / E | E / E | E / E | E / E |
| integer / long | E / E | E / E | E / E | E / E |
| wrong_tag / integer | C / C | C / C | C / C | C / C |
| wrong_tag / wrong_tag | C / C | C / C | C / C | C / C |
| wrong_tag / short | C / C | C / C | C / C | C / C |
| wrong_tag / long | C / C | C / C | C / C | C / C |
| short / integer | E / E | E / E | E / E | E / E |
| short / wrong_tag | E / E | E / E | E / E | E / E |
| short / short | E / E | E / E | E / E | E / E |
| short / long | E / E | E / E | E / E | E / E |
| long / integer | C / C | C / C | C / C | C / C |
| long / wrong_tag | C / C | C / C | C / C | C / C |
| long / short | C / C | C / C | C / C | C / C |
| long / long | C / C | C / C | C / C | C / C |

Coverage also includes Maybe Nothing [], Nothing with the original field,
tags 2/99, empty/long Just, every short outer-record length, all four
non-constructor kinds for datum/Maybe/redeemer, redeemer tags/arity,
all five other purposes, malformed signatories and interval/closure
kind/tag/arity, unread output reference/TxInfo/upper-interval payloads,
and signatory trailing/long-list controls.

[Complete 759-row table](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-pascard-probes/probe_table.md) and
[results with costs and input hashes](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-pascard-probes/probes.json) accompany this
summary. `P/raw/` retains each argument and both stdout/stderr files.
The 72 backend boundary evaluations are separate from the 759 pairs.

What I checked:

- Read the exact diff, used backend cores, ownership/naming code, purpose
  gate, PasCard policy gate, actual sources, contexts, experiment order and
  judge row. Run-1 decode-reuse and vesting-redescent dossiers informed
  method only.
- Regenerated the whole supplied non-gap cost corpus using both prebuilt
  compiler directories. Only FC05 vault and FC06 port change.
  Baseline UPLC hashes respectively:
  `e6ca8e1d29fed18741352ce934d75d5640099024297d6f7ebffc22671016a131`,
  `78d3f80b48e80e8bc6c0ea676c51edec1ae4f9c0bfbb580d72aa5ea9186dbab4`.
  Changed:
  `44b83e8c97db1cde1c1c092d1ac71fa54971c2a0ccdaf96418f9be68f07f4570`,
  `88149536076b780e098d2e87234cb9d197c578477c131ccde4074718947ddc57`.
- Applied depth-8 mutations to every accepting context plus explicit
  controls above; used evaluate.py's classifier to compare verdict and
  kind. Setup/parse/timeout errors cannot qualify as rejection.
- Replayed **all 759 pairs** through the supplied tracer. After separately
  accounting for FC05's moved Nothing predicate and its branch, candidate
  calls form an ordered subsequence of baseline calls matched by name,
  argument sizes and structural hashes. Removed calls belong only to the
  expected eight structural builtins: unConstrData, fstPair, sndPair,
  tailList, headList, equalsInteger, nullList, ifThenElse. No scalar unwrap,
  Data-kind choice, byte equality, hash, value operation or final
  comparison disappears. `P/trace-audit.json` and compressed raw traces
  in `P/trace-cache/` retain the evidence. Hash alignment corroborates
  the source proof; it alone does not prove dominance or distinguish
  unrelated equal empty lists.
- guard.py compare exits 0 on the supplied matrices, with empty differences
  in `P/guard-compare.json`. guard.py equal exits 0 on each supplied matrix
  for all five locked FC01 cases: zero differing rows. These recheck saved
  matrices, not a fresh execution of unchanged locked fixtures. Fresh
  identical UPLC and the 759 changed-program pairs add independent evidence.
- Checked strict/inclusive boundaries, live deadlines, nested names,
  foreign ownership, invalid deadline-name rejection and owned finalization
  through the prebuilt backend API.

Principal commands (Python/OCaml run under
`direnv exec /Users/angerman/Projects/zw3rk/cabol`; P is defined above;
T is its ../../.. takeover directory):

```sh
git diff a50423328 738f0b7d1 -- src/backend/residual_sc_fragment.ml src/backend/residual_sc_fragment.mli src/pascard/family_fc_residual.ml
python3 -B "$P/review.py" compile_all
python3 -B "$P/review.py" probes
python3 -B "$P/review.py" traces
python3 -B "$P/trace_audit.py"
CAML_LD_LIBRARY_PATH="$PWD/_build/install/default/lib/stublibs:$CAML_LD_LIBRARY_PATH" ocaml -noinit "$P/backend.ml" "$P"
python3 -B "$P/extra_checks.py"
python3 -B scripts/cost/guard.py compare "$T/cost-run/baseline-r2/matrix.json" "$T/run2/work/pascard-family-context-once.363fb25a82c5.matrix.json" --out "$P/guard-compare.json"
```

Final commands return 0. guard-equal.json preserves exact equal argv/output;
compile.json preserves compiler argv/results. Harness iterations corrected
expected unchecked-refusal handling, an attribution tuple/list assertion,
and alignment of the moved Nothing test **and its branch**. No product
artifact or semantic expectation was changed to make a probe pass.
The two ABAS-E2401 refusals stay outside successful compile counts.

Only evaluator:
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`,
by full path. Tracer:
`$T/cost-run/baseline-r2-wt/_build/default/src/tools/cost_trace/cost_trace_main.exe`.
`P/provenance.json` records compiler/evaluator/tracer and matrix hashes.
Every subprocess has an explicit timeout. Direnv cache-maintenance writes
in the main checkout were sandbox-denied; the cached development shell
successfully ran the commands.

No dune, lake, compiler/toolchain build, product/source/test edit, commit,
push or publication was performed. Writes are limited to this dossier and
P. The interpreted OCaml probe loaded existing libraries and emitted sample
UPLC; it did not build libraries. Finite probes are not a proof over
arbitrary Data; the dominance/check accounting above supplies the source
argument for the exact reviewed diff.
