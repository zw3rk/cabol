verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)

Independent round 2, narrow review of **adabasic-context-once-no-fc07**.
Fix author: **muse**. Baseline: `6b4acb99d`.
Reviewed `git diff 079137742 e7364c790` (fix `0612c37ea`, regression
`e7364c790`) and the whole experiment's `git diff 6b4acb99d e7364c790 -- src`.
Checkout HEAD: `e7364c790b64088080421168b3c0addafb797c37`, branch
`family/cost-exp/adabasic-context-once-no-fc07-rejudge`. The checkout began clean.
No blocking findings remain within the four requested checks.

Probe/evidence directory `P`:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2b-adabasic-r2-probes
```

**Findings.**

**F1 resolved — datum scalars precede context validation.**
At `src/adabasic/basic_context_residual.ml:929`, the original checked datum
envelope now wraps `bind_fields envelope decoded specs`. Each declaration-order
projection wraps the context decoder returned at :934. This uses the same
`with_spending_datum_checked` and `with_datum_field_in_decoded` operations as
baseline `nest_datum_fields`, including fields unused by the selected arm.
The decoder returns ownerless (:1501 in `residual_sc_fragment.ml`), so the
envelope-owned projections may consume it under `accept_downstream` (:319).
There is no foreign-owner adoption or loss of the envelope guard.

Independently parsed the freshly emitted UPLC: every scalar continuation is
applied to its actual `unBData`/`unIData`, and its body contains the first
checked context `unConstrData`. The nesting and scalar declaration order match
baseline for FC01 claim/port, FC05 Claim/Cancel and FC06 Claim/Refund.
All **48** formerly evaluator-to-check rows now reproduce baseline's evaluator
fault. The single-invalid controls retain their original results.

**F2 resolved — hashlock-first fallback preserves order and branch isolation.**
At :316, `hashlock_before_context_leg` detects a hashlock followed by any
context-reading REQUIRE. `lower_arm_in_context` (:612) then delegates the
whole arm to unchanged `lower_arm`, preserving redeemer field unwraps and
written REQUIRE order. The enclosing MATCH already decoded context in the
baseline; the fallback adds no decode before that dispatch. Its legacy field
walk and signer wrapper remain inside the selected Claim branch, after the
hashlock. Ownerless branches are explicitly accepted by the owned dispatch
(`residual_sc_fragment.ml:1564`, `accept_downstream` at :319).

`direct_context_plan` (:526) also excludes mixed direct bodies that would
otherwise cross a hashlock. For admitted shared bodies, every context leg
precedes every hashlock, so the retained partition preserves written order.
Unsupported statements/expressions still reach the existing lowering errors.

The emitted FC06 Claim tag-success subtree, including its exact-arity guard,
legacy preimage projection, hashlock and signer, matches baseline after
canonicalizing bound names and compiler numeric suffixes. The emitted FC05
Claim/Cancel and FC06 Refund tag-success subtrees match the round-1 outputs
under the same syntax comparison. This is static corroboration, separately
supported by actual paired evaluator results; it is not a substitute evaluator.
All **4** formerly check-to-evaluator rows now stop at the baseline hashlock
check, including malformed signatory lists/elements. All 12 separate
`f/order_probes.json` arguments also match baseline.

After the unchanged purpose/spent-reference gates and checked datum envelope,
the observable operation order is now:

| Path | Baseline | Fixed |
|---|---|---|
| FC01 claim/port | all scalars; context; signer; context; validity | all scalars; context; signer; validity |
| FC05 Claim | all 4 scalars; dispatch context; Claim exact0; signer context; validity context; paid context | all 4 scalars; dispatch context; Claim exact0; signer; validity; paid |
| FC05 Cancel | all 4 scalars; dispatch context; Cancel exact0; signer context | all 4 scalars; dispatch context; Cancel exact0; signer |
| FC06 Claim | all 4 scalars; dispatch context; Claim exact1; preimage; hashlock; signer context | same as baseline, including the legacy walks |
| FC06 Refund | all 4 scalars; dispatch context; Refund exact0; strict validity context; signer context | all 4 scalars; dispatch context; Refund exact0; strict validity; signer |

**Remaining check removals are dominated duplicate evaluations.**
Each removed full context wrapper checked precisely ScriptContext tag 0,
ScriptContext exact 3 fields, TxInfo tag 0 and TxInfo exact 16 fields:
two `equalsInteger`, two terminal `nullList`, four associated `ifThenElse`.
The retained first decoder establishes those same predicates on the immutable
original `ctx`, its field-0 TxInfo and equal fixed list suffixes, before each
removed wrapper site. Raw redeemer/output/range/signatory captures are heads
of lists whose exact shapes are established on that path; their payloads are
still decoded by the original leg cores at the original leg positions.

| Accepting path | Full wrappers baseline → fixed | Removed equalsInteger / nullList / ifThenElse |
|---|---:|---:|
| FC01 claim/port, both seeds | 2 → 1 | 2 / 2 / 4 |
| FC05 Claim | 4 → 1 | 6 / 6 / 12 |
| FC05 Cancel | 2 → 1 | 2 / 2 / 4 |
| FC06 Claim | 2 → 2 | 0 / 0 / 0 |
| FC06 Refund | 3 → 1 | 4 / 4 / 8 |

Compared legacy `wrap_context` (:704) with `with_decoded_context` (:1342),
and the legacy/in-context signer, validity and paid constructors in
`src/backend/residual_sc_fragment.ml`. They retain `signer_present_core`,
`validity_starts_core` (same strictness) and
`bounded_value_paid_to_at_least_core`, including the bound minimum's
nonnegative guard. `Enrolled_sc_fragment` selects the same unbounded walks
on both routes. No Maybe Just/Nothing, datum tag/arity/scalar, purpose,
selected redeemer tag/arity, membership, interval/closure, output/value,
threshold or hashlock predicate is removed. FC06 Claim now removes no full
wrapper checks. This updates round 1's F3 inventory for the fallback.

All **439 accepting rows** in the four changed programs' original matrices
have CPU and memory no greater than baseline. The eight declared accepting
seeds reproduce these pinned evaluator costs exactly:

| Program / context | CPU baseline → fixed | Memory baseline → fixed |
|---|---:|---:|
| FC01 claim and port / both seeds (4 rows) | 29,782,891 → 25,016,125 | 88,984 → 78,222 |
| FC05 Claim | 53,785,616 → 38,756,924 | 164,704 → 126,514 |
| FC05 Cancel | 26,404,541 → 21,703,966 | 79,589 → 67,355 |
| FC06 Claim | 27,635,417 → 27,635,417 | 81,481 → 81,481 |
| FC06 Refund | 37,940,315 → 27,791,524 | 112,499 → 86,707 |

**Scope, locked equality and regression discrimination pass.**
Freshly compiled the full 71-case manifest with the supplied installed
binaries: **66 emitted**, **5 declared gaps**, no unexpected compile errors.
Compared every emitted UPLC byte-for-byte against baseline `measure.work`:
only `fc01-adabasic-claim`, `fc01-adabasic-port`, `fc05-adabasic-port` and
`fc06-adabasic-port` differ. All other **62** emitted artifacts, including
FC07, all **54 non-AdaBasic** artifacts and all five locked fixtures, are
byte-identical. The five gaps remain excluded coverage, not runtime results.
The experiment's production source diff changes only
`src/adabasic/basic_context_residual.ml`; the fix/test diff adds only that
fix, the new test and its Dune declaration. Harness, manifest sources and
locked fixture sources have no diff against baseline.

Replayed all five original locked matrices: **175 rows each**, including the
standard 118-row matrix and supplement; each has **48 accept / 127
reject/check**, zero evaluator faults/errors. Row names, context digests,
verdicts and rejection kinds are equal across all five languages and match
their respective baselines.

Read all four cases in `test/adabasic/test_a4o_context_once_order.ml` and its
Dune dependencies/environment. Reproduced their mutation scenarios through
the public compiler outputs and full-path pluc: wrong-kind final scalar plus
wrong TxInfo tag for FC01/FC05/FC06, and bad preimage plus malformed
signatories for FC06, with single-invalid/accept controls. All **4 groups**
pass on baseline and fixed output, and fail on the saved pre-fix output.
The pre-fix artifacts' digests match the original round-1 evidence.
The OUnit executable itself uses `Eval_reference`; it was **not run** under
the instruction to evaluate only with the pinned pluc. Discrimination here
is independently established at the explicit-check versus builtin-fault
boundary by pluc, alongside source review of the exact OUnit assertions.

**What was checked.**

Replayed the exact stored arguments in every round-1 `checked/*.json` file:
**13 files / 3,507 pairs**, plus **12 pairs** in `f/order_probes.json`.
Across all **3,519 pairs**: **0 verdict flips, 0 rejection-kind changes,
0 evaluator/tool errors**. Every baseline result was actually reevaluated and
matched its original result; baseline UPLC digests and original row/argument
coverage also match. The experiment's four changed programs account for
**1,368 + 12 = 1,380 pairs**, including all **48 + 4** previous kind changes.
The other four non-AdaBasic round-1 files were also replayed, using this
experiment's freshly emitted, baseline-identical outputs.

All runtime evaluations used only:

```text
/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
```

Each paired call is `PLUC --costs-stdout PROGRAM --arg ARG`, with a 60-second
subprocess timeout. Acceptance requires the actual unit result and complete
cost line; explicit error is `check`, builtin fault is `evaluator`.
No setup/parse/timeout failure was counted as a script rejection.

Commands actually run (set `P` to the directory above):

```sh
git diff 079137742 e7364c790
git diff 6b4acb99d e7364c790 -- src
git diff --check 079137742 e7364c790
python3 -B -u "$P/review_r2.py" scope
python3 -B -u "$P/review_r2.py" replay
python3 -B -u "$P/replay_controls.py"
python3 -B -u "$P/regression_discrimination.py"
python3 -B -u "$P/emitted_structure.py"
```

Final runs completed with exit 0. The emitted-structure probe was corrected
during development: comparing the entire FC01 decoder continuation also
included the intentionally relocated datum projections. Final assertions
check scalar dominance and compare the selected MATCH subtrees instead.
This probe correction changed no product code or runtime test expectation.

Evidence in `P`: `scope.json`, `tools.json`, `baseline_provenance.json`,
`checked/*.json`, `f/order_probes.json`, `summary.json`,
`non_adabasic_replay.json`, `costs.json`, `accepting_costs_all.json`,
`regression_discrimination.json`, and `emitted_structure.json`.
`scope.json` records each actual public compile argv and compiler digest;
`tools.json` pins HEAD, evaluator and installed compiler digests.

This is bounded conformance evidence plus source/dominance review, not a
proof over arbitrary Data or a new release qualification. Used the supplied
prebuilt compilers without rebuilding. No dune, lake, build, other evaluator,
source/test edit, commit or push was performed. Only this dossier and files
under the requested probe directory were written.
