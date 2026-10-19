verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)

Round 1. Experiment H, `karda-constr-case-context-once-3`; author: muse,
worker of `scripts/cost/loop.py`, loop run 3. Reviewed `git diff 587fdcaeb
91ccef7f4`, four files. Code locations below refer to commit `91ccef7f4`
unless stated otherwise. No blocking finding remains for this experiment.

Evidence directory `P` is
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r3-probes/H`.
The baseline is integration `587fdcaeb`, its supplied `baseline-r4/measure.work`
UPLC; changed artifacts are the supplied
`run3/work/karda-constr-case-context-once-3.ea997f76bf39.measure.work` UPLC.

**F1 — All removed predicates have equal, earlier retained evaluations.**

Locations: `src/karda/constr_dispatch.ml:117`, `:127`, `:139`, `:149`,
`:165`, `:278`, `:299`; `src/karda/surface.ml:1399`, `:1511`;
`src/backend/residual_sc_fragment.ml:577`, `:613`, `:674`, `:704`,
`:1199`, `:1342`, `:3182`, `:6442`.

Each removed wrapper tested the ScriptContext tag == 0, its field-list
suffix after 3 tails is empty, TxInfo tag == 0, and its field-list suffix
after 16 tails is empty. These exact predicates remain before the affected
leg, over the same immutable context and its field 0, with the same exact
suffixes. All following tables use zero-based indices in
`P/traces/PROGRAM.CONTEXT.SIDE.trace.json`'s `builtins` array. Each predicate
has its associated `ifThenElse` at index + 1. Therefore every removed
`ifThenElse` is accounted for with a removed predicate, rather than silently
replacing a rejection by an unwrap fault.

For the two Constr-dispatch programs the dominating decoder was already in
the baseline. Its retained indices are **47** (context tag), **55** (context
arity), **59** (TxInfo tag), **81** (TxInfo arity), unchanged in the candidate.

| Program / entry | Removed context tag | Removed context arity | Removed TxInfo tag | Removed TxInfo arity | Total removed equalsInteger / nullList / ifThenElse |
|---|---|---|---|---|---:|
| fc05-karda-port / Claim | 103, 145, 226 | 109, 151, 232 | 114, 156, 237 | 134, 175, 256 | 6 / 6 / 12 |
| fc05-karda-port / Cancel | 97 | 103 | 108 | 128 | 2 / 2 / 4 |
| fc06-karda-port / Claim | 107 | 113 | 118 | 138 | 2 / 2 / 4 |
| fc06-karda-port / Refund | 101, 182 | 107, 188 | 112, 193 | 131, 213 | 4 / 4 / 8 |

For `fc05-karda-claim / vault_literal_claim`, the first signer wrapper's
context tag/arity and TxInfo tag/arity **16/22/27/47** are replaced by the
shared decoder's **16/24/28/50**, before signer membership. The validity
wrapper's **58/64/69/88** and paid wrapper's **139/145/150/169** use those
same retained evaluations. Net removal is **4 equalsInteger, 4 nullList,
8 ifThenElse**. These are all predicate and branch reductions on the five
accepting paths. Predicate counts are respectively **15/17/39 -> 11/13/31**,
**21/22/51 -> 15/16/39**, **10/9/20 -> 8/7/16**,
**9/9/20 -> 7/7/16**, and **17/13/33 -> 13/9/25** in the order
literal Claim, family Claim, family Cancel, HTLC Claim, HTLC Refund.

The equal-value justification is structural: each removed context decode
uses the same context variable; each removed TxInfo decode uses its field
0; both shape helpers walk the same immutable field lists by exactly 3 and
16 tails. This is more than observing that two terminal empty lists match.
Short prefixes still produce the baseline builtin fault, and excess fields
still reach the retained explicit empty-list predicate. Fields the selected
arm does not read remain included in the exact outer arity tests.

No datum predicate is removed by H. In both Constr-dispatch programs the
unchanged checked envelope retains Just == 0 and the explicit Nothing == 1
predicates at **25/27**, exact Just arity at **31**, datum tag at **36** and
exact datum arity at **43**. Claim/Cancel and Claim/Refund dispatch tag and
arity predicates also remain. Unknown redeemer arms still stop after the
existing shared prefix. Non-spending purposes still reject at the unchanged
purpose gate (**7/12**), before the affected context/TxInfo decoder.

The core interval, bound, closure, finite endpoint, effective endpoint,
strict/inclusive comparison, signer cardinality and membership, output,
address, credential, value-map, payment-threshold and overflow checks use
the same underlying helper cores on equal operands. Their builtin counts
remain unchanged. The only changed builtin counts are `unConstrData`,
`sndPair`, `fstPair`, `headList`, `tailList`, and the four predicates/branches
accounted for above. FC06 retains SHA-256 and bytes comparison.

**F2 — Check/decode order, unread payloads and unchecked reachability are preserved.**

Locations: `src/karda/constr_dispatch.ml:117`, `:173`, `:278`, `:299`;
`src/karda/surface.ml:1412`, `:1436`, `:1446`, `:1511`;
`src/backend/residual_sc_fragment.ml:1342`, `:3182`, `:3842`.

FC05/FC06 Constr dispatch still runs purpose -> Maybe/datum envelope ->
context/TxInfo tags and shapes -> redeemer dispatch -> selected field
unwraps -> operations in the original plan order. FC05 Claim remains
signer, validity, paid; Cancel remains signer only. FC06 Claim remains
hashlock before signer; Refund remains strict validity before signer.
The hash wrapper now accepts an owned downstream fragment but calls the
same SHA-256 and comparison core, with the same already bound operands.
It performs no context decode. Negative probes put a bad preimage together
with malformed signatories, and a failing refund time together with malformed
signatories, preserving explicit checks before later builtin faults.

Literal FC05 still runs purpose -> context/TxInfo shape checks -> signer ->
validity -> paid. Its new shared decoder captures raw redeemer, output,
validity and signatory fields during the already-required fixed outer-list
walks. These extra raw `headList` projections are total on every prefix on
which they are reached: their corresponding tails must exist for the old
fixed-length validation. They add no nested payload decode, kind predicate
or traversal. In particular, a failing signer does not start walking the
validity or outputs payloads. The literal program still never unwraps the
datum, Maybe or redeemer. Unread fields with wrong kinds continue accepting
where the baseline accepts, including malformed datum/Maybe payloads in the
literal program and Claim-only datum fields during Cancel.

`P/extra.*.json` additionally tests all TxInfo list lengths 0 through 18,
ScriptContext lengths 0 through 4, ScriptInfo lengths 0 through 3, Maybe
tags 0/1/2 with arities 0/1/2, malformed datum constructors/kinds and their
cross products with malformed TxInfo. Long outer contexts are not newly
rejected: the baseline's own exact arity predicates already reject them;
unchecked/unread nested values accepted by the baseline remain accepted.

Both baseline and merged public Karda compilers refuse all three changed
programs with `--unchecked=ledger-context`, exit 1, `KARD-E2840: route
canonical refuses unchecked check classes: ledger-context (command line)`
for the literal program, and `route constr refuses...` for both dispatch
programs. No UPLC was produced. The exact six compile argv/results are in
`P/unchecked-ledger-context/*.json`. This configuration does not reach the
changed lowering, and these are compile refusals, not runtime rejections.

**F3 — Source-map ownership stays visible; names and backend ownership are sound.**

Locations: `src/backend/residual_sc_fragment.ml:3671`, `:3708`, `:3842`;
`src/karda/constr_dispatch.ml:184`, `:203`, `:212`;
`src/karda/surface.ml:1411`, `:1516`.

The three new helpers retain their standalone counterparts' validation,
fresh-role allocations, comparison/hash primitives and rejection paths.
They use `in_context_builder` and return `owner = Some context.owner`, so
live operations compose with the existing decoded-context ownership
protocol. They do not allocate another context decoder. The old APIs and
existing users are unchanged. Stable operation/overflow sites remain
distinct; the one new shared literal projection has its own site.

Fresh baseline and merged source-map compilations produce UPLC byte-equal
to each experiment's supplied old/new artifacts, proving the maps belong
to the artifacts evaluated. `P/maps.json` and `P/maps/{old,new}/*.decoded.json`
decode every actual source-map segment, not just its names array.
**No source occurrence loses all map entries.** Reduced mappings are:

| Program | Source position | Mapped segments baseline -> H |
|---|---:|---:|
| fc05-karda-claim | 1:1 (existing synthetic family route location) | 1474 -> 1162 |
| fc05-karda-port | 14:12 signer | 154 -> 42 |
| fc05-karda-port | 15:14 validity | 322 -> 200 |
| fc05-karda-port | 21:13 paid threshold | 912 -> 688 |
| fc05-karda-port | 25:12 Cancel signer | 150 -> 38 |
| fc06-karda-port | 15:12 Claim signer | 148 -> 36 |
| fc06-karda-port | 19:14 Refund validity | 326 -> 204 |
| fc06-karda-port | 20:12 Refund signer | 296 -> 72 |

All other mapped source positions retain their counts. Raw source-map
`names` arrays contain respectively 93, 105 and 74 distinct names, with no
duplicates; fresh map compilation succeeds. The builder's existing metadata
validation/fresh-name reservation remains in force.

**F4 — Saving and scope match the actual generated artifacts.**

Locations: `src/karda/surface.ml:1399`, `:1511`;
`src/karda/constr_dispatch.ml:127`, `:139`, `:149`, `:165`.

| Program / accepting context | CPU baseline -> H | Memory baseline -> H | tailList baseline -> H |
|---|---:|---:|---:|
| fc05-karda-claim / vault_literal_claim | 35,590,328 -> 25,943,661 | 110,135 -> 86,975 | 77 -> 30 |
| fc05-karda-port / vault_family_claim | 48,026,397 -> 32,997,705 | 145,694 -> 107,504 | 109 -> 43 |
| fc05-karda-port / vault_family_cancel | 19,758,882 -> 15,058,307 | 58,123 -> 45,889 | 51 -> 32 |
| fc06-karda-port / htlc_family_claim | 20,925,585 -> 16,225,010 | 60,015 -> 47,781 | 54 -> 35 |
| fc06-karda-port / htlc_family_refund | 31,738,478 -> 21,589,687 | 92,261 -> 66,469 | 82 -> 37 |

`P/traces.json` reproduces every total from both the baseline cost tracer
and the pinned pluc; CPU and memory residuals are zero for all ten runs.
The savings come from removing repeated context/TxInfo unwraps, fixed
shape walks, and field re-projections, with their CEK plumbing. The claim
row removes six unwraps, six tag predicates and six arity predicates;
109 -> 43 tails explains its largest cost reduction. No business-condition,
signer-list, interval or payment-map predicate disappears.

The main review's `../per-experiment-scope.json` compares all 66 supplied
H manifest UPLC files against baseline: exactly the listed three change.
`../scope.json` freshly compiles all 66 non-gap manifest programs with the
merged installed compilers and confirms the expected seven-program union;
all H changed artifacts are byte-identical to their merged counterparts.
There is no H/I/J overlap among H's three changed programs. Five declared
gaps remain gaps. `../locked-summary.json` records all five locked fixture
matrices identical (118 rows each, 48 accept/70 reject-check, all 590 baseline
pairs equal). The main review's `../refund-regression.json` proves the
single-leg `fc01-karda-refund` artifact is byte-identical and
`refund_custodian` still accepts at CPU **8,105,207**, memory **24,420**.
The branch at `surface.ml:1512` keeps the baseline direct readers for one
leg, preventing the run-2b regression.

Probe table (baseline/H verdict and rejection-kind pairs)

| Accepting seed and its malformed/dual-invalid descendants | Pairs | Equal accept | Equal reject/check | Equal reject/evaluator | Differences |
|---|---:|---:|---:|---:|---:|
| vault_literal_claim | 215 | 87 | 52 | 76 | 0 |
| vault_family_claim | 307 | 74 | 116 | 117 | 0 |
| vault_family_cancel | 273 | 79 | 102 | 92 | 0 |
| htlc_family_claim | 278 | 77 | 108 | 93 | 0 |
| htlc_family_refund | 269 | 63 | 110 | 96 | 0 |
| Purpose and manifest rejection controls, three programs | 25 | 3 | 22 | 0 | 0 |
| **Total** | **1367** | **383** | **510** | **474** | **0** |

Per-program totals are fc05-karda-claim **223** (88/59/76), fc05-karda-port
**589** (154/226/209), fc06-karda-port **555** (141/225/189), in
accept/check/evaluator order. There were no evaluator setup errors. The
base suite uses the guard's depth-8 bounded-preorder mutation generator for
every accepting context, purpose controls, manifest rejecting contexts,
explicit malformed Maybe/datum fixtures, wrong field kinds, wrong redeemer
shapes, malformed signatories/ranges and datum/TxInfo cross products.
`P/extra.py` adds complete bounded outer arity sweeps, unread datum injection
for the literal route, and malformed redeemer plus unread payload pairs.
The raw arguments, verdicts, error kinds and evaluator outputs are retained
in `P/checked/*.json` and `P/extra.*.json`.

What was checked

- The actual order file, exact baseline-to-H source diff and shared primitive
  cores; every accepting arm, unknown action and all six purpose paths.
- Fresh source-map compilation with baseline and merged installed binaries,
  exact artifact equality, decoded mappings and unique names.
- 1,367 baseline/H fixed-pluc evaluation pairs (2,734 executions), plus ten
  accepting cost-trace/pluc cross-checks and six unchecked compile refusals.
- Full manifest/single-leg/locked-matrix evidence from the integrated review,
  as cited above. No compiler build, lake job, source edit or commit was performed.

Reproduction commands (run from the review worktree):

```sh
python3 -B "$P/review.py"
python3 -B "$P/extra.py"
python3 -B "$P/supplement.py" maps
python3 -B "$P/supplement.py" traces
```

The initial probes used `direnv exec /Users/angerman/Projects/zw3rk/cabol
python3 ...`; its cached dev shell loaded, with sandbox-denied attempts to
touch its external `.direnv` metadata. Those messages did not prevent the
run. Later direct Python runs and installed compiler/tracer calls succeeded.
Every runtime verdict uses only
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.
This is a bounded conformance review of H and the specified corpus, not a
whole-compiler qualification.

The integrated review was also checked independently from the per-experiment
probes. `PARENT/provenance.json` pins merged HEAD
`a8b60beef49d5f52d03ff8d060bbe05203474ab1`, installed compiler digests and
the evaluator digest. Here `PARENT` is the common `costexp-r3-probes` root.
The full manifest compile records every actual public compile argv in
`PARENT/scope.json`; `PARENT/independent-result-validation.json` verifies
all persisted experiment outcomes independently of their printed summaries.
The integrated commands were:

```sh
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$PARENT/integrated_scope.py"
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$PARENT/scope_and_locked.py"
python3 -B "$PARENT/validate_evidence.py" --dossiers
```
