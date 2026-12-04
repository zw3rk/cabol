verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Round 1. Author: muse, worker of `scripts/cost/loop.py`. Reviewed exactly
`git diff b8c0dec22..83bb32076`, on
`family/cost-exp/pascard-decode-reuse`; HEAD was
`83bb320768374744648f9f24bdc46b3cf7cc97ed` and the checkout began clean.
Scope: the three specified backend/PasCard files and their relevant callees.
The saving is reproduced, but two changes are required to satisfy the order.
There are no accept/reject flips in the fresh probes; there are **six
rejection-kind changes**. Stored guard equality does not cover those inputs.

**F1 — Claim drops every explicit Nothing-tag predicate on its Maybe datum.**

Location: `src/pascard/family_fc_residual.ml:267`, `:272`;
old predicate: `src/backend/residual_sc_fragment.ml:2591`, `:2626`;
replacement envelope: `src/backend/residual_sc_fragment.ml:2772`.
The two old `with_datum_field` calls each compared the tag of
`Context.ScriptInfo.fields[1]` with `P.Maybe.nothing_tag` (1), branching to
an explicit rejection. Both new `with_datum_field_in_decoded` calls project
from the shared datum field list and do not make that comparison.
The shared envelope compares this same wrapper's tag with `just_tag` (0).
These are different equality tests. Nothing=1 and Just=0 in
`src/common/plutus_v3.ml:137`.

Independent emitted-code evidence: baseline UPLC lines 29 and 31 compare
`datum_bind_maybe_pair` tags with integer 1 at the claim signer and hashlock
sites. The changed claim arm has no corresponding comparison; its shared
Maybe comparison is with 0 at UPLC line 23. The integer-1 Maybe comparisons
remaining at changed lines 39 and 41 belong exclusively to Refund. The
original UPLC line numbers are preserved in `P/baseline.decoded.uplc.txt`
and `P/changed.decoded.uplc.txt`; only identifier spelling is decoded there.
Fresh claim trace builtin indices 100 and 120 are the two removed comparisons
with operands 0,1. The changed trace has neither. Raw and decoded predicate
records are saved in `P/predicates.claim.{baseline,changed}.json`.

The earlier Just test logically guarantees that these Nothing comparisons
are false. That explains equal single-fault verdicts, but does not meet the
order's requirement that every baseline test still occur on the same or an
equal value on that path. This is not evidence of an acceptance vulnerability,
and it is not a builtin-fault substitution; it is a distinct removed predicate.

Required change: retain **one explicit `Maybe tag == Nothing` rejection on
the shared wrapper in Claim**, in addition to the Just/envelope checks, and
share it between the two field reads. Place it in the selected Claim arm
before its first datum projection; do not add a new field-kind check to an
unread field or move Claim reads into Refund. Keeping the old two field
walkers is a conservative alternative that also satisfies this requirement.
Confirm the integer-1 predicate in emitted Claim UPLC and remeasure.

**F2 — Moving the context decoder before the datum envelope changes failure
order and decodes TxInfo on previously non-decoding paths.**

Location: `src/pascard/family_fc_residual.ml:254`, `:261`;
baseline nesting: `b8c0dec22:src/pascard/family_fc_residual.ml:290`, `:303`.
Baseline executes the Spending purpose gate, then the Maybe/datum envelope,
then `with_decoded_context` (including TxInfo), then action dispatch.
Changed code executes the purpose gate, then `with_decoded_context`, then
the Maybe/datum envelope. The decoder validates ScriptContext tag/arity and
TxInfo tag/arity and projects raw fields before invoking its callback
(`src/backend/residual_sc_fragment.ml:1434`, `:1467`). Dominance of the new
bindings is correct; the earlier execution point is not.

Executed counterexamples, each applied separately to both accepting seeds:

- Datum `I 0` and TxInfo tag 99: baseline rejects with an `unConstrData`
  evaluator fault; changed rejects with an explicit error term.
- Datum `I 0` and a 17-field TxInfo: baseline evaluator fault; changed explicit
  error term.
- Datum tag 99 and TxInfo `I 0`: baseline explicit error term; changed
  `unConstrData` evaluator fault. The datum's explicit rejection has been
  preempted by a new earlier builtin fault.

These are actual fixed-pluc results, not predictions from an unavailable
changed compiler. Diagnostics and exact arguments are retained in P. All
six accept/reject verdicts remain reject, but their rejection kinds differ.
The last example directly fails the explicit-check-versus-fault requirement
through reordering, even though the explicit datum check still exists later.

Even with a well-formed TxInfo, datum tag 1 previously rejected without
decoding TxInfo. The new trace adds that object's `UnConstrData`, its checks,
and field projections before the same explicit rejection. For either seed,
this probe executes **153 -> 292 CEK steps**, **36 -> 72 builtin calls**, and
**6 -> 7 UnConstrData calls**. The additional structural hash is the accepting
seed's TxInfo. See `P/trace.{claim,refund}.datum_tag_1.{baseline,changed}.json`.
Thus the no-added-work-on-previously-non-decoding-paths requirement also fails,
without requiring any budget exhaustion assumption. The comment at
`family_fc_residual.ml:250` claiming identical malformed-datum failure is too
broad when another input is malformed.

Required change: preserve the baseline ordering **purpose gate -> full
Maybe/datum envelope -> full context/TxInfo decoder -> action dispatch**.
A bounded repair is to restore the original outer
`guard_spending_datum_constr` with its original site/reject before the current
`with_decoded_context`, retaining the inner owned datum scope if needed for
field reuse. If retaining both scopes, give the inner one a distinct stable
site name (for example `fc06.datum.reuse`), preserving its source span/reject;
the outer guard keeps `fc06.datum.constr`. Otherwise normal evidence-name
collision checking would reject the composed fragment. Alternatively
bind/reuse the validated datum before entering
the context decoder, without moving that decoder across the envelope.
Keep branch field unwraps after dispatch. Correct the comment and rerun the
saved dual-invalid and early-envelope probes; all six rejection kinds must
match baseline and early datum rejection must not decode TxInfo.

Exact revision list: (1) restore the Claim Nothing predicate as above;
(2) restore the envelope-before-TxInfo execution order as above;
(3) compare the revised emitted predicates and all saved probes, then rerun
the two cost rows and existing matrix comparisons. The new backend redeemer
helper itself needs no identified change. No relaxation of the order's rule
or new blanket validation of unread Data is proposed.

Probe table:

**122 distinct rows, 244 fresh fixed-pluc evaluations; 0 verdict flips,
6 rejection-kind differences, 0 setup/evaluator-tool errors.** Each row
below represents one mutation applied to each of the two accepting contexts
from `scripts/cost/contexts.py`. `A` = accept; `C` = explicit error-term
rejection (`check`); `E` = builtin evaluation/type fault (`evaluator`).
`B/C` in column titles means baseline/changed. The full outcomes, costs,
argument/artifact hashes, stdout and stderr are in P.

| Mutation | Claim B | Claim C | Refund B | Refund C |
|---|---|---|---|---|
| accepting | A | A | A | A |
| datum_tag_1 | C | C | C | C |
| datum_tag_7 | C | C | C | C |
| datum_short_0 | E | E | E | E |
| datum_short_1 | E | E | E | E |
| datum_short_2 | E | E | E | E |
| datum_short_3 | E | E | E | E |
| datum_long_integer | C | C | C | C |
| datum_long_map | C | C | C | C |
| datum_kind_integer | E | E | E | E |
| redeemer_kind_integer | E | E | E | E |
| datum_kind_bytes | E | E | E | E |
| redeemer_kind_bytes | E | E | E | E |
| datum_kind_list | E | E | E | E |
| redeemer_kind_list | E | E | E | E |
| datum_kind_map | E | E | E | E |
| redeemer_kind_map | E | E | E | E |
| datum_field_0_wrong_kind | A | A | E | E |
| datum_field_1_wrong_kind | E | E | A | A |
| datum_field_2_wrong_kind | E | E | A | A |
| datum_field_3_wrong_kind | A | A | E | E |
| maybe_nothing | C | C | C | C |
| maybe_nothing_extra | C | C | C | C |
| maybe_tag_2 | C | C | C | C |
| maybe_just_empty | E | E | E | E |
| maybe_just_long | C | C | C | C |
| maybe_integer | E | E | E | E |
| redeemer_claim_empty | E | E | E | E |
| redeemer_claim_integer | E | E | E | E |
| redeemer_claim_long | C | C | C | C |
| redeemer_refund_empty | C | C | A | A |
| redeemer_refund_long | C | C | C | C |
| redeemer_unknown | C | C | C | C |
| purpose_minting | C | C | C | C |
| purpose_rewarding | C | C | C | C |
| purpose_certifying | C | C | C | C |
| purpose_voting | C | C | C | C |
| purpose_proposing | C | C | C | C |
| context_wrong_tag | C | C | C | C |
| context_short | E | E | E | E |
| context_long | C | C | C | C |
| context_integer | E | E | E | E |
| txinfo_wrong_tag | C | C | C | C |
| txinfo_short | E | E | E | E |
| txinfo_long | C | C | C | C |
| txinfo_integer | E | E | E | E |
| scriptinfo_wrong_tag | C | C | C | C |
| scriptinfo_short | E | E | E | E |
| scriptinfo_long | C | C | C | C |
| scriptinfo_integer | E | E | E | E |
| reference_wrong_tag | A | A | A | A |
| reference_short | A | A | A | A |
| reference_long | A | A | A | A |
| reference_integer | A | A | A | A |
| signatories_integer | E | E | E | E |
| signatories_empty | C | C | C | C |
| valid_range_integer | A | A | E | E |
| outputs_integer | A | A | A | A |
| datum_integer_and_txinfo_bad_tag | **E** | **C** | **E** | **C** |
| datum_integer_and_txinfo_long | **E** | **C** | **E** | **C** |
| datum_bad_tag_and_txinfo_integer | **C** | **E** | **C** | **E** |

Unread field probes are deliberate: Claim does not read datum seller (0) or
deadline (3), and Refund does not read buyer (1) or hashlock (2). Their wrong
kinds already accept in baseline, and still accept. The four datum fields
still participate in the exact envelope-arity check on both arms. This review
does not invent missing baseline leaf-kind tests. Likewise, malformed spent
references and Claim's unread validity/outputs accept on both sides; the
purpose gate checks ScriptInfo tag/arity, not the reference's children.
`redeemer_refund_empty` selects Refund on the Claim seed, where the buyer
signature cannot satisfy the seller requirement, hence C. Short lists already
fault in baseline: the fixed tail walk precedes the terminal null test.

What I checked:

**Removed-test accounting and path coverage.** The four removed claim tag
comparisons and two removed null tests are individually accounted for:

| Removed test, baseline site/value | Same test retained on an equal value? |
|---|---|
| Claim signer datum: Maybe wrapper tag == Nothing (1) | **No** on Claim; F1. Just==0 is a different predicate. |
| Claim hashlock datum: same wrapper tag == Nothing (1) | **No** on Claim; F1. The two old occurrences could be shared into one. |
| Claim signer context wrapper: ScriptContext tag == 0 | Yes: the shared `fc06.redeemer.projection` decoder tests the same immutable Context. |
| Claim signer context wrapper: TxInfo tag == 0 | Yes: that decoder tests the same Context field 0. |
| Claim signer: nullList after 3 tails of ScriptContext's fields | Yes: shared decoder tests the suffix after exactly 3 fields of the same Context. |
| Claim signer: nullList after 16 tails of TxInfo's fields | Yes: shared decoder tests the suffix after exactly 16 fields of the same TxInfo. |

For the last two, provenance is established from `wrap_context` at
`residual_sc_fragment.ml:701`, `validate_exact_list` at `:574`, the retained
field variant at `:599`, and the shared decoder at `:1434`, `:1470`.
All terminal-empty lists have the same structural hash; that hash alone
does not prove that unrelated lists received the same arity check. These are
the matching suffixes of the same root records, with unchanged tail counts.
The removed trace null tests are baseline builtin indices 146 and 171;
retained corresponding tests are changed indices 24 and 50. The retained
tag tests are changed indices 16 and 28. Refund retains its existing separate
signer/validity checks and both explicit Nothing tests.

Every entry first passes the same Spending ScriptInfo tag-1 and exact-arity-2
gate (`src/backend/purpose_gate.ml:52`). Each other purpose rejects before
the body; all five were probed from both seeds. The envelope still requires
Just tag 0 with exactly one field, and datum tag 0 with exactly four fields.
Its `UnConstrData`, field tails and terminal emptiness checks remain; F2 is
the altered order relative to the context decoder. Context still has tag 0
and exactly 3 fields, and TxInfo tag 0 and exactly 16 fields, including its
unread fields. No new leaf validation of raw outputs/validity is introduced.

After a valid envelope and context, the unchanged constructor dispatch
(`residual_sc_fragment.ml:1527`) unwraps the redeemer, tests Claim tag 0 /
Refund tag 1, and checks exact arities 1 / 0 before entering the branch.
Unknown tags reject explicitly. Claim still unwraps buyer bytes, hashlock
bytes and preimage bytes, checks signer membership, hashes the preimage and
compares the digest. The original field indices 1,2 and redeemer index 0 are
unchanged. Refund retains seller bytes (index 0), deadline integer (index 3),
signer membership and strictly-after validity. Its interval/bound/extended
constructor tests, `chooseData` integer-kind test, unwraps and comparisons
remain in the unchanged validity helper. Fresh traces preserve its one
`chooseData` call and all equality/unwrap counts. The selected-arm field
reads have not been hoisted. No other dropped predicate or direct replacement
of an explicit test by a partial builtin was found. F2 nevertheless preempts
an explicit check with an earlier fault on the demonstrated paths.

**Backend hygiene and source metadata.** Reviewed the new helper at
`src/backend/residual_sc_fragment.ml:3407` and additive `.mli` export at
`:553`, including a separate read-only backend examination. It uses the
same redeemer projection as the old helper at `:3337`:
`UnConstrData -> SndPair -> tails(index) -> HeadList -> UnIData/UnBData`.
Only repeated ScriptContext navigation is replaced by `context.raw_redeemer`.
Neither old nor new helper independently asserts redeemer tag/exact arity;
the caller's retained dispatch supplies those checks.

`builder` receives the real callback fragment (`:3418`) and reserves all its
free/bound term names (`:433`); `fresh` (`:359`) refuses temporary collisions.
The new `redeemer_field_*` roles differ from the outer decoder's `redeemer`
role. The deliberately exposed `redeemer_value` binder uses
`bind_downstream_name` and is checked against the callback name (`:3432`).
The helper validates downstream scope/owner and finishes with the same
physical context owner (`:3459`); foreign owners fail, and owned fragments
cannot be finalized without their decoder. All generated CPS nodes use the
requested site span. `fresh`/`bind_downstream_name` record matching evidence
and generated-name entries; `finish` merges the actual downstream lists
(`:443`). The enclosing datum scope also explicitly preserves callback
evidence/names (`:2816`). No new capture/shadowing or metadata-loss defect
was found in this helper or its concrete caller. No `.uplc.map` files were
supplied for these artifacts, so final emitted maps were not dynamically
compared; metadata conclusions are from source inspection.

**Saving and refund trade-off.** Fresh traces reproduce every controller
total and builtin aggregate; each attribution has zero residual and agrees
exactly with the fixed-pluc accepting costs.

| Accepting path | CPU baseline -> changed | Memory baseline -> changed | Builtin CPU delta | CEK-step CPU delta |
|---|---:|---:|---:|---:|
| Claim | 25,366,668 -> 15,770,048 | 69,705 -> 46,715 | -6,252,620 | -3,344,000 |
| Refund | 35,624,168 -> 35,489,588 | 100,423 -> 100,559 | -166,580 | +32,000 |

| Claim builtin | Count delta (changed - baseline) | CPU saved |
|---|---:|---:|
| equalsInteger | -4 | 209,332 |
| fstPair | -4 | 567,580 |
| headList | -9 | 748,350 |
| ifThenElse | -6 | 456,294 |
| nullList | -2 | 148,866 |
| sndPair | -12 | 1,703,904 |
| tailList | -26 | 2,123,238 |
| unConstrData | -12 | 295,056 |

The structural objects decoded on Claim are unchanged, with these measured
`UnConstrData` counts (their full hashes are in the raw traces):

| Data object | Baseline | Changed |
|---|---:|---:|
| ScriptContext | 7 | 2 |
| Spending ScriptInfo | 4 | 2 |
| Maybe datum | 3 | 1 |
| Datum record | 3 | 1 |
| TxInfo | 2 | 1 |
| Claim redeemer | 2 | 2 |

All six structural hashes remain; total decodes fall 21 -> 9. There is still
one purpose-gate context decode plus one shared context decode; this is not
literally one context decode for the entire executable. Reusing the datum
eliminates two Context/ScriptInfo/Maybe/datum traversals (8 decodes); reusing
the raw redeemer eliminates one Context decode; reusing signatories eliminates
one Context and one TxInfo decode; deriving the envelope from shared context
fields eliminates one more Context decode: **12** in total. Nine removed
heads comprise six ScriptInfo/Maybe/datum heads, one raw-redeemer head, and
the signer's TxInfo/signatories heads. Twenty-six removed tails comprise six
per-datum-field envelope-navigation tails, one redeemer tail, and the signer's
3-field Context plus 16-field TxInfo validations. The selected datum field
tail counts and actual signer comparisons remain. The four removed tag and
two terminal tests account for the six fewer conditional branches; F1
identifies which two predicates were not just duplicates.

Claim has 648 -> 439 CEK steps: var -70, lam -5, apply -96, force -12,
delay -6, const -4, builtin -16. At 16,000 CPU per step, the 209 removed
steps save 3,344,000 CPU. Combined with builtins this accounts exactly for
**9,596,620 CPU**. `unBData` stays 4 -> 4, `unListData` 1 -> 1,
`equalsByteString` 2 -> 2, and SHA-256 1 -> 1.

Refund keeps the old arm, so it does not obtain Claim's field/signatory
reuse. The shared envelope eliminates one `UnConstrData` and one `sndPair`:
24,588 + 141,992 = 166,580 builtin CPU and 64 builtin memory saved. The
rearranged binding scaffold executes lam +2, var +1, builtin-step -1;
all other step counts are unchanged. That is 939 -> 941 steps, adding
32,000 CPU and 200 memory. Net: **-134,580 CPU and +136 memory**. There is
no new refund preimage decode or buyer/hashlock unwrap; its trade-off is
binding/CEK overhead, not a newly validated field. This successful-path
explanation does not excuse the malformed-envelope early TxInfo work in F2.

The order's 2,844,988 metric was 147,528 repeated-decode CPU plus 2,697,460
same-valued pair reprojection CPU. It is now 49,176 + 425,976 = 475,152.
That narrow metric excludes full navigation costs, identical checks/control,
and CEK evaluation steps; it was not an upper bound on this broader rewrite.
The observed 9.6M saving is fully accounted for, so **the claimed 2.9M upper
bound is refuted**. Moreover, the saving includes removal of F1's explicit
predicate, so it is not all an admissible gain under the order. The reuse
tool's exact repeated-walk cost is separately 0 -> 408,315 on Claim; it
tracks physical list spines and should not be conflated with the decode/pair
metric. No decoded-object disappearance or lost hash/signature comparison
explains the saving.

**Other languages and stored guards.** The new backend export is additive;
existing helpers are unchanged, and its sole caller is PasCard FC06. Compared
all 66 `.uplc` files in each supplied `measure.work` and `matrix.work` pair:
exactly one differs in each pair, `fc06-pascard-port.uplc`. Every measured
artifact of the other four languages is byte-identical. The stored matrices
have 71 cases (66 evaluated, five excluded), 8,963 rows, and identical row
lists. The real `guard.py compare` returned exit 0, `no flips`; `guard.py
equal` returned exit 0 for the five locked FC01 fixtures (118 rows each),
all equal to locked-fc01-pascard. These checks replay stored evidence; they
are not a new full campaign or new compiler builds. Their bounded mutation
set does not include the dual-invalid combinations that expose F2. Broader
arbitrary-source output identity was not dynamically tested without a changed
compiler; the unchanged four-language code paths support the scoped result.

**Commands, provenance and limits.** P is:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-probes
```

Executed from this worktree (P denotes the absolute directory above):

```sh
git diff b8c0dec22..83bb32076 -- src/backend/residual_sc_fragment.ml src/backend/residual_sc_fragment.mli src/pascard/family_fc_residual.ml
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/probe_fc06.py"
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/trace_fc06.py"
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/evidence.py"
```

All completed with exit 0 after fixing a probe-side trace-scope formatting
error. `probe_fc06.py` collects differences rather than treating its exit 0
as conformance acceptance. Its JSON is the evidence for the six differences.
`trace_fc06.py` invokes the supplied prebuilt tracer by full path, and uses
the project's `attribute`/`regions` and `reuse` analysis functions with the
pinned cost model. It cross-checks the four accepting evaluations with the
fixed evaluator. Ten raw traces (four accepting, six rejection-path traces)
and their attribution/reuse/predicate summaries are retained in P.
`evidence.py` records the exact guard argv/stdout/stderr and all artifact
hashes in `corpus_comparison.json`; its two guard subcommands return 0.
`trace_comparison.json` records the fresh cost decomposition. The controller
`ctl-verify-keep3/attr.*.json` totals and builtin aggregates match these fresh
measurements exactly. The experiment order and loop log line 5 were read;
the two sibling reviews informed method only.

Only evaluator used:
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`
(the stored matrix reports `pluc version 0.2.0`). Tracer:
`/Users/angerman/Projects/zw3rk/cabol-r4ri-res01/_build/default/src/tools/cost_trace/cost_trace_main.exe`.
Every subprocess is bounded. Direnv reported denied cache-maintenance writes
in the main checkout, then used the cached shell and ran the commands.

Artifact SHA256:

- Baseline: `df2257e79a7804979763fb04c42c114c59ecb8cefcd27bb7b8fb62a9565bdc79`.
- Changed: `b0bcec7624a6422e41f377c1c8b0dc16a84be076a55dd39721d5984c33967431`.

No changed-compiler source probe is claimed: the supplied UPLC was evaluated
directly, and no compiler/toolchain build, dune/lake build job, source/test
edit, or commit was made. Writes are limited to this dossier and P. Revisions
must be evaluated again from their own artifacts; these measurements qualify
only the supplied pair.
