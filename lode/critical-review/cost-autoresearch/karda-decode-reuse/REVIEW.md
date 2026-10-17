verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Round 1. Author: muse, worker of `scripts/cost/loop.py` run 1.
Reviewed exactly `git diff b8c0dec22..20668fed0` on
`family/cost-exp/karda-decode-reuse`; HEAD was
`20668fed06453d51b696ee5e592a0943dc4581c6`. The checkout began clean.
Scope: the specified three files and the production helpers they compose.
The rejudge's saving and Cancel trade-off are reproduced. All fresh verdicts
and rejection kinds agree, but the strict dropped-check rule fails.

**F1 — Every selected arm loses its explicit Maybe Nothing predicate.**

Location: `src/karda/constr_dispatch.ml:230`, especially `:234`;
new shared scope at `:287`. Old predicate:
`src/backend/residual_sc_fragment.ml:2626`; replacement field helper at
`:2823`; shared envelope predicate at `:2772`.

Each old `with_datum_field` compares the tag of
`ScriptContext.ScriptInfo.fields[1]` with `P.Maybe.nothing_tag` and explicitly
rejects when equal. Each replacement `with_datum_field_in_decoded` only
projects and unwraps a field. Neither the existing outer datum guard nor
the new shared datum scope makes the Nothing comparison: both compare the
same wrapper's tag with `just_tag`. Just=0 and Nothing=1
(`src/common/plutus_v3.ml:137`). These are different predicates.

Direct evidence in the supplied UPLC (original line numbering, with only
identifier encodings decoded in the saved copies):

| Program / path | Baseline Maybe comparisons | Changed |
|---|---|---|
| fc05 / Claim | Just at line 12; Nothing at 30, 32, 34 | Just at 12 and 27; no Nothing |
| fc05 / Cancel | Just at line 12; Nothing at 180 | Just at 12 and 27; no Nothing |
| fc06 / Claim | Just at line 11; Nothing at 29, 31 | Just at 11 and 26; no Nothing |
| fc06 / Refund | Just at line 11; Nothing at 47, 49 | Just at 11 and 26; no Nothing |

`P/artifact-audit.json` records each predicate's pair binder, constant and
line. The corresponding `*.decoded.uplc` files preserve the full programs.
There is no surviving Nothing predicate on an equal wrapper on these paths.
The first Just check logically guarantees the later Nothing tests are false;
this explains matching verdicts but does not satisfy ruling 28. This finding
is a removed explicit test, not a discovered acceptance vulnerability or a
replacement of that test by a builtin fault.

Exact revision list:

1. Retain at least one explicit `Maybe tag == Nothing` rejection in **each
   selected arm with datum projections**, after redeemer tag/arity dispatch
   and before the first datum-field unwrap. A concrete minimal repair is to
   pass `scope` and `context_var` into `bind_datum_fields`, bind its first
   field with the original `F.with_datum_field`, and bind the remaining
   fields with `F.with_datum_field_in_decoded`. Use the first field's original
   index, element, site and reject message. The retained predicate then tests
   the same immutable Maybe value for all subsequent field projections.
   An empty projection list must continue directly to its body. A helper
   that explicitly retains this predicate using the shared wrapper/tag is
   also valid, provided it preserves this placement and evidence/hygiene.
2. Keep the outer datum guard, purpose gate, context/TxInfo order, selected
   field set and field order. Do not compensate with new unwraps of unread
   fields or with a Nothing check on unknown-redeemer/no-projection paths.
3. Inspect the revised emitted predicates, rerun the saved differential
   probes and guard comparisons, byte-compare the other languages, and
   remeasure all four changed cost rows. The current cost saving includes
   deletion of every Nothing predicate and does not qualify the repair.

No separate repair is identified for the new redeemer helper. The repeated
envelope validation and Cancel regression below are real cost trade-offs,
not additional rejection-kind findings.

**Probe table**

352 rows, 704 fresh fixed-pluc evaluations: **zero verdict differences, zero
rejection-kind differences, zero setup/tool errors**. Every cell below is
**baseline = changed**. `A` = accept; `C` = explicit error-term rejection
(`check`); `E` = builtin evaluation/type fault (`evaluator`).
VC/VT are `fc05-karda-port` with `vault_family_cancel`/`vault_family_claim`;
HC/HR are `fc06-karda-port` with `htlc_family_claim`/`htlc_family_refund`.
These are all accepting contexts declared for the two changed programs.
Names below are the exact `probe.py`/`results.tsv` row names.

| Probe | VC | VT | HC | HR |
|---|---|---|---|---|
| `control` | A | A | A | A |
| `maybe_nothing` | C | C | C | C |
| `maybe_nothing_extra` | C | C | C | C |
| `maybe_tag_2` | C | C | C | C |
| `maybe_just_extra` | C | C | C | C |
| `maybe_just_empty` | E | E | E | E |
| `maybe_integer` | E | E | E | E |
| `datum_tag_1` | C | C | C | C |
| `datum_extra_field` | C | C | C | C |
| `datum_missing_field` | E | E | E | E |
| `datum_integer` | E | E | E | E |
| `reference_tag_1` | A | A | A | A |
| `reference_extra_field` | A | A | A | A |
| `reference_integer` | A | A | A | A |
| `datum_field_0_wrong_kind` | A | E | A | E |
| `datum_field_1_wrong_kind` | E | A | E | A |
| `datum_field_2_wrong_kind` | A | E | E | A |
| `datum_field_3_wrong_kind` | A | E | A | E |
| `datum_kind_bytes` | E | E | E | E |
| `datum_kind_list` | E | E | E | E |
| `datum_kind_map` | E | E | E | E |
| `redeemer_integer` | E | E | E | E |
| `redeemer_bytes` | E | E | E | E |
| `redeemer_list` | E | E | E | E |
| `redeemer_map` | E | E | E | E |
| `redeemer_constr_empty` | C | A | E | E |
| `redeemer_constr_one_integer` | C | C | E | E |
| `redeemer_unknown_tag` | C | C | C | C |
| `redeemer_one_short` | A | A | E | A |
| `redeemer_one_long` | C | C | C | C |
| `purpose_minting` | C | C | C | C |
| `purpose_rewarding` | C | C | C | C |
| `purpose_certifying` | C | C | C | C |
| `purpose_voting` | C | C | C | C |
| `purpose_proposing` | C | C | C | C |
| `context_wrong_tag` | C | C | C | C |
| `context_one_short` | E | E | E | E |
| `context_one_long` | C | C | C | C |
| `script_info_one_short` | E | E | E | E |
| `script_info_one_long` | C | C | C | C |
| `txinfo_integer` | E | E | E | E |
| `txinfo_wrong_tag` | C | C | C | C |
| `txinfo_short` | E | E | E | E |
| `txinfo_long` | C | C | C | C |
| `txinfo_field_2_wrong_kind` | A | E | A | A |
| `txinfo_field_7_wrong_kind` | A | E | A | E |
| `txinfo_field_8_wrong_kind` | E | E | E | E |
| `dual_datum_tag_txinfo_integer` | C | C | C | C |
| `dual_datum_tag_txinfo_wrong_tag` | C | C | C | C |
| `dual_datum_tag_txinfo_short` | C | C | C | C |
| `dual_datum_tag_txinfo_long` | C | C | C | C |
| `dual_datum_kind_txinfo_integer` | E | E | E | E |
| `dual_datum_kind_txinfo_wrong_tag` | E | E | E | E |
| `dual_datum_kind_txinfo_short` | E | E | E | E |
| `dual_datum_kind_txinfo_long` | E | E | E | E |
| `dual_datum_short_txinfo_integer` | E | E | E | E |
| `dual_datum_short_txinfo_wrong_tag` | E | E | E | E |
| `dual_datum_short_txinfo_short` | E | E | E | E |
| `dual_datum_short_txinfo_long` | E | E | E | E |
| `dual_datum_long_txinfo_integer` | C | C | C | C |
| `dual_datum_long_txinfo_wrong_tag` | C | C | C | C |
| `dual_datum_long_txinfo_short` | C | C | C | C |
| `dual_datum_long_txinfo_long` | C | C | C | C |
| `dual_datum_maybe_tag_txinfo_integer` | C | C | C | C |
| `dual_datum_maybe_tag_txinfo_wrong_tag` | C | C | C | C |
| `dual_datum_maybe_tag_txinfo_short` | C | C | C | C |
| `dual_datum_maybe_tag_txinfo_long` | C | C | C | C |
| `dual_datum_field_kind_txinfo_integer` | E | E | E | E |
| `dual_datum_field_kind_txinfo_wrong_tag` | C | C | C | C |
| `dual_datum_field_kind_txinfo_short` | E | E | E | E |
| `dual_datum_field_kind_txinfo_long` | C | C | C | C |
| `dual_datum_tag_redeemer_integer` | C | C | C | C |
| `dual_datum_kind_redeemer_integer` | E | E | E | E |
| `dual_datum_short_redeemer_integer` | E | E | E | E |
| `dual_datum_long_redeemer_integer` | C | C | C | C |
| `dual_datum_maybe_tag_redeemer_integer` | C | C | C | C |
| `dual_datum_field_kind_redeemer_integer` | E | E | E | E |
| `dual_datum_tag_redeemer_unknown` | C | C | C | C |
| `dual_datum_kind_redeemer_unknown` | E | E | E | E |
| `dual_datum_short_redeemer_unknown` | E | E | E | E |
| `dual_datum_long_redeemer_unknown` | C | C | C | C |
| `dual_datum_maybe_tag_redeemer_unknown` | C | C | C | C |
| `dual_datum_field_kind_redeemer_unknown` | C | C | C | C |
| `purpose_minting_bad_txinfo` | C | C | C | C |
| `purpose_rewarding_bad_txinfo` | C | C | C | C |
| `purpose_certifying_bad_txinfo` | C | C | C | C |
| `purpose_voting_bad_txinfo` | C | C | C | C |
| `purpose_proposing_bad_txinfo` | C | C | C | C |

There are 88 rows per accepting context. Empty redeemers' one-short variants
repeat their controls. Replacing an HTLC redeemer with `Constr 0 []` selects
Claim and faults on its missing payload, including when starting from the
Refund seed; it is not a claim that malformed Refund is accepted.

Unread data behavior remains visible: malformed beneficiary/deadline/minimum
does not reject Vault Cancel; malformed custodian does not reject Vault
Claim; malformed seller/deadline does not reject HTLC Claim; malformed
buyer/hashlock does not reject Refund. Baseline has those same accepts.
Spent-reference mutations also accept on both sides; these paths did not
validate the reference payload. The datum envelope still validates all four
field-list positions even on arms that unwrap only a subset.

Short-list faults predate this change. `validate_exact_list` at
`src/backend/residual_sc_fragment.ml:574` performs the fixed tail chain before
its final null test; the new scope's named-field validator at `:671` has the
same tail/null behavior. The original outer guard still executes first.
No explicit test was found replaced by a fault, and the dual-invalid probes
retain both the verdict and rejection kind.

**What was checked**

Path and test retention:

| Program / selected arm | Datum scalar unwraps, in index order | Redeemer unwraps |
|---|---|---|
| fc05 Claim | 0 beneficiary B; 2 deadline I; 3 minimum I | none; Constr 0 arity 0 |
| fc05 Cancel | 1 custodian B | none; Constr 1 arity 0 |
| fc06 Claim | 1 buyer B; 2 hashlock B | field 0 preimage B; Constr 0 arity 1 |
| fc06 Refund | 0 seller B; 3 deadline I | none; Constr 1 arity 0 |

`datum_fields_used` and its sorting are unchanged (`constr_dispatch.ml:240`);
`lower_arm` retains datum projections, then redeemer projections, then the
same operations (`:260`). Redeemer tag dispatch and each selected exact
arity test still execute before those scalar unwraps. Unknown tags reject
without scalar datum/redeemer reads. Non-Spending purposes still reject at
the purpose gate. F1 is the distinct baseline predicate removed by the
changed projection path.

The original mandatory execution order is retained:

```text
Spending purpose/ScriptInfo gate
  -> outer Maybe Just + exact arity 1 + datum tag + exact arity 4
  -> ScriptContext tag/arity + TxInfo tag/arity/raw field capture
  -> [new repeated Maybe/datum envelope and shared field-list binding]
  -> redeemer constructor dispatch and selected arity
  -> selected datum unwraps -> selected redeemer unwraps -> business checks
```

The new shared pass is before dispatch; the old per-field walks were inside
the selected arm. This is added work, including on an unknown redeemer, but
the same ScriptInfo/Maybe/datum records were already decoded by the unchanged
outer guard on every path reaching it. It adds no TxInfo decode to an early
datum rejection. Its duplicate Just/datum tag and exact-arity checks cannot
newly reject an immutable envelope that passed that guard. In particular,
it adds no scalar-kind check for a field an arm does not read. The broad
comment at `constr_dispatch.ml:276` is accurate for the original failure
order, not a literal claim that the entire operation sequence is unchanged.

Fresh negative-path traces (`P/path-audit.json`) establish the early-path
claim independently of accepting costs:

| Input / program | Baseline CEK steps / builtin calls | Changed |
|---|---:|---:|
| Wrong datum tag / fc05, either seed | 157 / 36 | 157 / 36 |
| Datum integer / fc05, either seed | 142 / 33 | 142 / 33 |
| Minting purpose / fc05, either seed | 66 / 9 | 66 / 9 |
| Wrong datum tag / fc06, either seed | 153 / 36 | 153 / 36 |
| Datum integer / fc06, either seed | 138 / 33 | 138 / 33 |
| Minting purpose / fc06, either seed | 62 / 9 | 62 / 9 |
| Unknown redeemer tag / fc05, either seed | 356 / 88 | 453 / 115 |
| Unknown redeemer tag / fc06, either seed | 352 / 88 | 449 / 115 |

All these trace pairs decode the same sets of Data structural hashes. The
early-failure builtin operation/size/identity sequences agree throughout.
The unknown-redeemer increase is the new pass's 27 builtin calls and 97 CEK
steps; it is repeated decoding/validation of existing values, not decoding a
previously unread record. Every accepting trace also retains exactly the
baseline set of decoded hashes, with no new or lost hash.

Inspected the complete diff, the old and new field walkers, shape validators,
context ownership/composition, final purpose gate, constructor dispatch,
typed-plan construction and both sample sources. `lower_ops` and its enrolled
business helpers are unchanged. Parsed emitted UPLC and compared complete
business subtrees after the initial operation's context-pair binder for
fc05 Claim/Cancel, fc06 Refund, and fc06 Claim's signer continuation after
its digest check. All four match after decoding generated names and removing
only their final numeric identifier suffix. This includes downstream
chooseData tests, unwraps, exact-list tests and equality/business branches.
For fc06 Claim, separately checked that the preceding sha2_256 equality
still uses redeemer field 0 and datum field 2 through the new projections.
This is source/path and structural evidence, not a formal equivalence proof.

Hygiene and source-map metadata:

The new `with_redeemer_field_in_context` obtains its real callback before
creating its builder (`residual_sc_fragment.ml:3418`–`:3420`). Thus normal
`builder` reservation at `:433` sees the callback's free and bound term
names, not only its evidence. New temporaries use `fresh` with the distinct
`redeemer_field_ctx_` role; only the deliberately exposed existing
`redeemer_field_binder` is reserved with `bind_downstream_name` (`:3433`).
Negative indexes are rejected. The helper preserves `context.owner`, checks
downstream ownership through `in_context_builder`, and `finish` at `:3459`
retains callback evidence/generated names via `:443`. Every new primitive
and binder has the supplied site's span. No dummy-callback metadata loss or
new unreserved temporary was identified in this helper.

The new datum scope uses the existing owned helper. Its `-decoded` site has
the original span and a distinct stable name (`constr_dispatch.ml:278`),
avoiding the outer guard's evidence names. That helper explicitly appends
callback evidence and generated names (`residual_sc_fragment.ml:2817`);
dispatch also retains all branch inventories (`:1643`). All four supplied
changed/baseline UPLC programs have unique lambda binder names. Final source
map construction remains `to_source_map_locs` (`:6945`); the existing Karda
route clears use-site lists at `constr_dispatch.ml:362` on both sides.
No `.uplc.map` artifacts were supplied, so final map serialization and general
adversarial callbacks to pre-existing scope helpers were not runtime tested.
The new helper's hygiene/metadata conclusion is source-level review, supported
by the emitted fixture bindings, not a new compiler regression test.

Other languages and existing guard evidence:

Byte-compared all 66 supplied `measure.work/*.uplc` pairs. Exactly
`fc05-karda-port.uplc` and `fc06-karda-port.uplc` differ. All other 64,
including every CABOL, AdaBasic, CardaLog and PasCard artifact, are identical.
Both sides' measure artifacts also match their corresponding matrix artifacts
byte-for-byte. The backend change is additive and its only caller is Karda
`constr_dispatch.ml:217`; no existing backend helper changed. This establishes
unchanged output for the supplied other-language corpus, not a universal
equivalence proof for all possible programs.

Re-ran `guard.py compare` on the supplied baseline/rejudge matrices: exit 0,
`[]`, no flips. Both matrices contain 71 cases, 66 measured and 5 excluded,
with 8,963 rows; fc05 has 247 rows and fc06 has 215. Re-ran `guard.py equal`
for all five `locked-fc01-*` fixtures against `locked-fc01-pascard`: exit 0,
zero differing rows. These stored-matrix comparisons supplement the fresh
probes and do not establish compliance with ruling 28.

Cost explanation and reproduced measurements:

Fresh traces reproduce all eight controller attribution/reuse records under
`ctl-verify-keep5`, including builtin totals and all three repeat metrics.
All fixed-pluc accepting controls agree with trace CPU/memory; attribution
residuals are zero.

| Row | Baseline CPU | Changed CPU | Delta | Baseline memory | Changed memory |
|---|---:|---:|---:|---:|---:|
| Vault Cancel | 21,493,536 | 23,138,512 | +1,644,976 (+7.65%) | 61,303 | 66,699 |
| Vault Claim | 54,063,123 | 51,406,027 | -2,657,096 (-4.91%) | 158,838 | 154,270 |
| HTLC Claim | 25,270,668 | 24,305,215 | -965,453 (-3.82%) | 69,105 | 68,591 |
| HTLC Refund | 35,624,168 | 35,118,108 | -506,060 (-1.42%) | 100,423 | 100,837 |

Old per-field datum reads each walked Context -> ScriptInfo -> Maybe ->
datum. New code shares ScriptInfo/Maybe/datum extraction and the datum field
list. HTLC Claim additionally removes the Context walk for its preimage;
the redeemer record itself is still decoded/projected in the selected arm.
Outer datum validation and the separate business-leg context/TxInfo walks
remain. Nothing-predicate deletion contributes to the measured changes (F1).

The **two added nullList calls on every row are real new runtime checks**:
one for the new scope's exact Maybe arity 1, one for exact datum arity 4.
They repeat checks already done by the outer guard, not checks of a new
record. They bring five validation tails and two conditional branches.
The new scope also repeats the Just and datum-tag comparisons. Against the
old per-field Nothing comparisons this gives the following net builtin
counts (changed minus baseline):

| Builtin | Cancel | Vault Claim | HTLC Claim | HTLC Refund |
|---|---:|---:|---:|---:|
| unConstrData | -1 | -9 | -6 | -5 |
| sndPair | -1 | -9 | -6 | -5 |
| headList | 0 | -6 | -4 | -3 |
| tailList | +5 | -1 | +1 | +2 |
| fstPair | +1 | -1 | 0 | 0 |
| equalsInteger | +1 | -1 | 0 | 0 |
| ifThenElse | +3 | +1 | +2 | +2 |
| nullList | +2 | +2 | +2 | +2 |

Cancel previously read just custodian. Sharing one field cannot amortize the
new complete-envelope pass: it saves one Context unConstrData/sndPair, adds
five arity-check tails, and replaces one Nothing comparison with Just plus
datum-tag comparisons. Therefore it gains one fstPair/equality/branch plus
two arity branches. Its other builtin counts, including headList and scalar
unwraps, are unchanged. Added builtin CPU is 812,976; added CEK CPU is
832,000; together they exactly explain +1,644,976 CPU. Thus Cancel **does
work the baseline did not do**, but does not decode a previously undecoded
record or newly unwrap unread fields. This is not a hidden TxInfo hoist.

HTLC Claim saves 949,453 builtin CPU and 16,000 CEK CPU. Its decode/projection
repeat metric falls from 2,844,988 to 1,943,860 (saving 901,128), while
`repeat_walk_cpu` rises from 0 to 408,315 because multiple field accesses now
walk the same physical field list. Including that metric gives a net exact
repeat reduction of 492,813. The actual CPU saving is 965,453; the order's
2.9M decode-only bound was not realized as a total reduction.

For that row, fresh hash-group counts are Context 7 -> 4, ScriptInfo 4 -> 3,
Maybe datum 3 -> 2, datum 3 -> 2; the two other decoded value groups stay
2 -> 2. For Cancel, Context falls 5 -> 4 while ScriptInfo stays 3 -> 3,
Maybe and datum stay 2 -> 2. Counts of decoded hashes alone cannot establish
test retention: the changed equality constants in F1 are decisive.

The fee reduction is dominated by smaller Flat scripts, despite larger
pretty text. fc05 Flat bytes fall 2,074 -> 1,991 (witness 2,080 -> 1,997);
fc06 fall 1,326 -> 1,235 (witness 1,332 -> 1,241). Recorded Cancel fee falls
96,606.8670456 -> 93,384.8190152 despite its CPU/memory increase. Rejudge line
4 records Karda fee total 815,983.3795868 -> 800,534.3152475 (-1.8933%).
These are the controller's fee-model numbers, with the execution-cost
measurements independently reproduced here.

Reproduction and evidence:

`T` is
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover`;
`P` is `T/codex/eq/costexp-karda-probes`.

```sh
T=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
P="$T/codex/eq/costexp-karda-probes"
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/probe.py"
python3 -B "$P/artifact_audit.py"
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/trace_audit.py"
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/path_audit.py"
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/guard_audit.py"
git diff --check b8c0dec22..20668fed0
```

Final runs of these commands exited 0. The trace audit's initial list/tuple
comparison assertion was corrected in the probe script; no product or
expected outcome changed. Direnv attempted cache-maintenance writes outside
the allowed roots; those were denied, and its cached shell ran successfully.

Only evaluator used:
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`, by full
path, with a 20-second timeout per probe. Tracer:
`/Users/angerman/Projects/zw3rk/cabol-r4ri-res01/_build/default/src/tools/cost_trace/cost_trace_main.exe`,
with a 60-second timeout. No dune, lake, build, compilation or commit was run.
Writes are limited to this dossier and P.

The exact arguments, evaluator stdout/stderr, return codes, classifications,
costs and artifact SHA256 values are in `P/results.json`; the expanded
differential table is `P/results.tsv`. `artifact-audit.json` records byte
comparisons, predicates and business-subtree results. `trace-audit.json`,
`path-audit.json` and their raw trace/attribution/reuse JSON files preserve
the fresh measurements. `guard-commands.json` records exact guard argv and
output; `guard-compare.json` is `[]`, and `locked-equal.json` records equality.

| Artifact | Baseline SHA256 | Changed SHA256 |
|---|---|---|
| fc05-karda-port.uplc | `6b0f488fce2e3f5e934a932fa1141fba92e51b73eee141cf5d6e8515445552d2` | `d3e6a600f2763b4eeb444c1802f7a2dc9647632b1adb41152753fccf13049c9e` |
| fc06-karda-port.uplc | `8d94cc0a2969850de46034d19775908f4b0278e4c0e46d089797e54d84a87d03` | `b6347a4139215afbf2f4a49d3b700bdbb928cb78520d065c04b74ed0ec02ad80` |

Read the experiment order, rejudge row 4, supplied controller measurements,
contexts/classifier/guard logic and sibling reviews for method. No sibling
finding was presumed to apply. No changed compiler was invoked from the
slot that has since moved on. Limits: the supplied artifact pair and source
paths were reviewed; no rebuild, full-suite rerun, final-map rendering or
universal equivalence proof is claimed. A revised candidate needs its own
emitted-code and cost evidence.
