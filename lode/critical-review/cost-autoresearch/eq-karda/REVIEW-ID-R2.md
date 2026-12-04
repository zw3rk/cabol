verdict: REVISE
# Independent review: Karda identical-matrix lane, narrow second round
reviewer: gpt-6.1-sol (codex CLI; second round, narrow); author: grok-4.7

## scope

Reviewed exactly `git diff c759cff5b..HEAD`, branch `family/eq-karda`, HEAD `3874830144f4c2fd523412c08b26f05e4834f800`: `c6c060a11`, `b29880c78`, `ea79f7faa`, and `387483014`. Ten files changed: five Karda implementation files and five Karda test/build-declaration files. `git diff --check c759cff5b..HEAD` exits 0. The original membership and upper-kind findings are fixed; the count/cost and description changes reproduce. The remaining blocker is introduced by decoded-record reuse: cached variables escape their CPS continuation/branch scopes, making two valid programs fail compilation.

This is the requested bounded assurance review. Accepted round-1 points were not reopened. Ruling 9 permits each language's own law beyond the 118-row fixture. The 2026-10-14 strict-closure ruling is a separate implementation step; `mutate.vesting_claim.root.0.7.0.1:wrong_tag` is not a finding here.

Evidence directory, **P** below:

`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/karda-id2-probes/`

Read the first dossier, the author's run-log report and register proposal. Probe programs, actual Data arguments, compiler commands/diagnostics, evaluator outcomes, hashes and reports are in P. A read-only delegated source analysis examined reuse scoping; I independently ran and assessed the executable probes and wrote this dossier under the identity above.

Evaluator identity applies to every result below:

| Name | Executable | SHA-256 |
| --- | --- | --- |
| **Pinned** | `/nix/store/2wj6ag35y9zwl0ci9kw7lnadlhmpg09b-pluc-0.1.0/bin/pluc` (PATH pluc) | `3e9abb12f8c881f26a7b81e861958710078a6a01118fc8c18dbbc7b7a04d968f` |
| **Fixed** | `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc` (pluc-private d35af1cc, user-selected revision) | `83dfbc92344eb01df30a7c4c4446cb464626dde345d74b358d030986d5654ef8` |

Pinned misclassifies constructor tag 2 and tags 7–126; its `unConstrData` also faults on tags 7–126. Fixed is the authority for those values. Both evaluators were used for the explicitly requested matrix comparisons. Independent upper-tag-2, tag-7 and malformed-signatory-constructor checks use Fixed. `check` denotes the script error term; `evaluator` denotes a builtin fault. A compile/parse failure is neither a rejection nor a matching verdict.

`P/binary-hashes.json` records the installed final Karda executable SHA-256 `4ceccdebb50f7e2050ee4fcc3311e1dcef1e41e8e16b9ab079b667629d126532`; reviewed-state `id2/bin-id1/karda` `10220f356dbcbb2ce3685a6018272adb41e9cbb676b2906af8e1591fcc4518e2`; lane round-1 Karda `e89e6a71534b7b303f1b1289aab95743e534c42899177402a66f4e4de5aeadd5`; and PasCard `81192f3ac0da5f070adc98b5005241ae799bf4c4b7ad24897c12169d1810b867`. The actual installed executable hash differs from the author's reported executable hash. Its freshly compiled fixture UPLC matches the author's artifact exactly: `d17ce4375322cb3c323d8ea121353246fa7cab20759e4ed74d57764f7b1b71b8`; its measured costs also match exactly. Evidence here binds the executable actually run.

## P1 membership

**Resolved.** `locked_ast.ml:362–369` maps only `T_list T_pub_key_hash` to `TBytesList BEHash28`; Bytes, ScriptHash and string lists map to `BEPlain`. `locked_resolve.ml:176` marks the signatories view `BEHash28`. `locked_check.ml:323–340` takes the contract from the RHS type, including bindings/aliases, and treats raw Data membership as plain. Both scalar and vector emission pass that contract to the same element walk. `locked_emit.ml:418–436` guards kind and width only for `BEHash28`; plain membership retains any width and its previous raw `unBData` fault on non-bytes.

`P/probes.py` independently replays the one-byte raw Data membership and `PoolConfigV1.PoolConfig.stakeAdminPolicy` probes, directly and through two bindings. All four accept under **Pinned and Fixed**; bin-id1 rejects/check. Matching 28-byte plain elements still accept. `P/width-results.json` additionally proves ordinary declared Bytes and raw Data membership through aliases with matching widths **0, 1, 27, 28, 29 and 32**, all accepting under **Pinned and Fixed**. ScriptHash/string list contracts were checked in the exhaustive type mapping and shared emitter; no shipped locked datum declaration provided those two typed-list forms for a separate direct value probe.

Declared `MultisigDatumV1.MultisigDatum.signers` and the signatories view keep the 28-byte contract through aliases. Matching 28-byte elements accept; 27/29-byte elements reject/check; a matching element followed by a malformed element still rejects/check. A later `Constr 7 []` in signatories rejects/check under **Fixed**. Plain raw/Bytes membership with a matching element followed by an integer rejects/evaluator under **Pinned and Fixed**, which is the documented partial-decoding law, not a promised total decoder. Bin-id1's check rejection on that plain path was part of the erroneous universal hash contract.

Evidence: `P/probe-results.json` (42 membership contexts, 166 evaluations), `P/width-results.json` (12 contexts, 24 evaluations), compile logs, and `P/test_karda_membership_elem.log` (prebuilt executable: 3 tests, exit 0).

## P1 upper Extended

**Resolved.** `src/karda/locked_emit.ml:310` wraps the upper Extended `unConstrData` in `expect_data_kind ~want:0`. The evaluator-specific bypass and its accommodation comments are removed. The finite/infinite fence law remains Karda's own law.

Independent value checks use **Fixed pluc-private d35af1cc** throughout:

| Upper Extended | Policy requires the comparison to be false | Policy requires the comparison to be true |
| --- | --- | --- |
| Well-formed `Constr 2 []` (positive infinity) | accept | reject/check |
| Integer, list, map, or bytes | reject/check, each | reject/check, each |
| `Constr 1 [I 3000]` | reject/check | accept |
| `Constr 7 []` | reject/check | reject/check |

Thus positive infinity produces false, while a malformed Data kind aborts through the script check even on a policy that would accept false. Bin-id1 faults/evaluator on each of the four non-constructor kinds; final rejects/check. The change is genuine under Fixed, rather than a workaround for Pinned.

Evidence: `P/probe-results.json` (14 upper contexts, 28 evaluations), `P/upper-{false,true}.karda`, their compiler logs, and `P/test_karda_upper_kind.log` (prebuilt Eval_reference executable: 3 tests, exit 0).

## P2 reuse: counts, cost, soundness probes

**Count/cost reproduced; scope correctness requires revision.** The opening stores the decoded tag, field list and selected slots beside the original Data variable (`locked_emit.ml:14–23`). Aliases carry that same CPS variable; source rebinding selects a different environment entry, rather than using a source-name cache key (`:570`, `:1518–1527`). `locked_decode.ml:25` resets the table for each policy. Successful casts return the original Data variable (`locked_emit.ml:750`); Data equality remains `equalsData` on that variable.

Compiled the fixture afresh with final and bin-id1. Re-ran the accepting-path auxiliary counting instrumentation on those actual terms (`P/count_uplc.py`, `P/count_id1.py`). It is instrumentation, not the authority for verdicts or costs; pluc supplies those independently.

| Constructor cell | bin-id1 executed `unConstrData` | Final executed `unConstrData` |
| --- | ---: | ---: |
| ScriptContext | 3 | 1 |
| TxInfo | 3 | 1 |
| SpendingScript | 4 | 1 |
| TxOutRef | 1 | 1 |
| Maybe | 2 | 1 |
| Datum | 3 | 1 |
| Interval / lower Bound / Finite / closure | 1 each | 1 each |
| **Total** | **20** | **10** |

Final executes one unwrap per constructor cell, 17 `headList` and 32 `tailList`; the TxInfo field list has one 16-step walk. Evidence: `P/uplc-counts{,-id1}.json` and `P/count-{final,id1}.log`.

Re-ran snapshot `measure.py` on final and bin-id1, with PasCard in each run, under **Pinned**:

| Compiler | CPU | Memory | Witness bytes | Fee score (lovelace) |
| --- | ---: | ---: | ---: | ---: |
| bin-id1 Karda | 63,460,106 | 249,258 | 2,202 | 115,845.6602426 |
| Final Karda | 55,008,134 | 217,642 | 1,934 | 101,620.0298614 |
| PasCard | 55,800,042 | 222,339 | 2,033 | 106,304.1433282 |

Rounded final fee is **101,620**. These are execution units and the harness's fee score using its pinned protocol parameters and double-CBOR witness, not compiler latency or a complete transaction fee. Evidence: `P/cost-{final,id1}-pinned.{json,log}`. All requested numbers reproduce exactly.

Exactly **five** final adversarial programs were used. All value outcomes in this table use **Fixed pluc-private d35af1cc**. The scripts save the complete contexts and compiler diagnostics in `P/probe-results.json` and `P/probe-compiles.json`; final compilation failures are recorded separately, not counted as script rejection.

| Program in P | Coverage and result |
| --- | --- |
| `adv1-shadow-alias-data.karda` | A raw container carries independent Vesting records. Cast the first; preserve aliases; rebind both `raw` and `a` to the second; project both; compare the original raw alias as Data. 7 contexts: good accepts; independently too-small time, integer, extra field or 27-byte key rejects/check. **bin-id1 and final agree on all verdicts/kinds.** |
| `adv2-branch-cast.karda` | A `skip` flag short-circuits an inline cast in one Boolean branch; another cast of the same raw value runs afterward. Exercise skip/run with good, integer, short and malformed-key records. 8 contexts: good accepts on both branches; malformed values reject/check. **Both compilers agree; a skipped/failed branch does not lend a proof to the later cast.** |
| `adv3-stronger-cast.karda` | Cast raw Data first as unshaped StakeDatum, then the same cell through an alias as shaped VestingDatum; cast it again, read the time, and use original Data equality. 7 contexts: good accepts; malformed scalar, extra field, `Constr 7` or non-constructor rejects/check. **Both compilers agree; previously decoded fields do not suppress the stronger cast's checks.** |
| `adv4-repeat-validity.karda` | Two sequential lower-bound reads. **bin-id1 compiles, final fails compilation** with `BE-CPS-WF` free variables `lk_slot_126`, `lk_slot_127`. Fixed bin-id1 accepts five contexts whose upper bound is unread (including positive infinity and malformed unread upper values), and rejects/check on a malformed lower Bound. No final verdict exists. |
| `adv5-upper-then-cast.karda` | Bind an upper-fence result, then cast/project a raw nested Vesting record. **bin-id1 compiles, final fails compilation** with free variables `lk_cast_flds_113`, `lk_shape_head_115`, `lk_shape_head_118`. Fixed bin-id1 accepts well-formed positive infinity or a finite false fence, rejects/check on a true fence or malformed nested record, and faults/evaluator on a wrong-kind upper point (the already-fixed P1 defect). No final verdict exists. |

The first three give **22 paired contexts / 44 evaluations with zero differences**. The last two give **two compile regressions**, with 14 bin-id1 value checks retained as expected-behavior evidence. No evaluator errors occurred in the final probe run. Earlier probe drafts refused equally on unsupported/ill-typed expressions were corrected before these comparisons; no refusal established runtime correctness.

Two minimal complete reproducers are included under findings. Their failures occur before either evaluator runs. The identity/alias probes did not demonstrate a decomposition belonging to a different runtime value. The demonstrated defect is use of cached variables outside the lexical scope that binds them.

Independently compiled **every `.karda` source under `examples/` and `test/family/`** with bin-id1 and final: **178 sources; 0 exit mismatches; 140 compile successfully on both; 38 exit 1 on both; 22 identical UPLC; 118 changed UPLC**. The two new adversaries are outside that source set and explain why its matching exit codes do not establish general reuse soundness. Evidence: `P/compile-sources.py`, `P/compile-sources.log`, `P/uplc-compare.txt`, and authentic outputs in `P/uplc-compare/`.

Sampled six changed sources: **CU-005 auction, CU-007 bet, CU-010 constant-product pool, CU-011 crowdfunding, CU-046 freezer, CU-204 vesting**. Built nine contexts for each: well-formed declared datum; integer/extra-field/tag-7 datum; integer TxInfo; integer spent reference; unsigned; matching signer followed by malformed signer; early lower bound. **54 contexts / 204 evaluations, zero verdict/kind differences, zero experiment errors.** Ordinary contexts ran under **Pinned and Fixed**; tag-7 datum checks ran under **Fixed**. Four business policies accept their good context; CU-010 and CU-046 keep their intentional reject/check posture. Evidence: `P/sample.py`, `P/sample-results.json`, `P/sample-summary.json`.

## results preserved under both evaluators

Used the unchanged snapshot harness `/Users/angerman/Projects/zw3rk/cabol-cost-harness-snap/scripts/cost/guard.py`. `P/source-hashes.json` verifies all 14 Karda manifest sources and the PasCard fixture equal both `c759cff5b` and the harness source snapshot.

| Evaluator | Karda fixture | PasCard fixture | Differing verdict/kind rows |
| --- | --- | --- | ---: |
| Pinned | 118: 48 accept / 70 reject/check | 118: 48 accept / 70 reject/check | **0** |
| Fixed pluc-private d35af1cc | 118: 49 accept / 69 reject/check | 118: 49 accept / 69 reject/check | **0** |

Pinned also matches the saved PasCard target on all 118 rows. Fixed differs from that pinned target only on the lower-closure-tag-2 row; both languages accept it under Fixed. This is the present pre-strictness implementation and is explicitly excluded as a finding in this round.

The lane round-1 versus final never-looser comparison covers **14 Karda cases / 1,942 rows per evaluator**. Only `locked-fc01-karda` changes:

- **Pinned:** 28 rows: 24 reject/evaluator → reject/check; 4 accept → reject/check.
- **Fixed:** 27 rows: 24 reject/evaluator → reject/check; 3 accept → reject/check. The difference from Pinned is the excluded closure-tag-2 row.
- No reject → accept transition; no changed row in the other 13 cases.

Evidence: `P/run-matrices.py`, `P/matrix-{pinned,fixed}.{json,log}`, `P/matrix-summary.json`, `P/all-{round1,final}-{pinned,fixed}.{json,log}`, `P/changes-{pinned,fixed}.json`.

The colliding-helper program `P/scope-collision.karda` supplies its own `count:{[x] 7}`. Its callback observes 7 and accepts; malformed reference and extra-field Maybe still reject/check through the library's own helpers. Three contexts, both compilers, **Pinned and Fixed**, all agree. The prebuilt library-scope suite also passes 9 tests. The round-1 library-scope rule remains intact.

Ran the exact requested route sweep:

```sh
python3 scripts/test/family/route_sweep.py --langs karda --out /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/karda-id2-probes/sweep-id2.jsonl
```

Exit 0: **155 HOLD, 0 IMPROVE, 0 REGRESS**. HOLD includes preserved route rejections; it is not evidence that every source compiles or that every rejected policy accepts.

## register and tests

**The previous P2 description finding is addressed.** The supplied `register-proposal-id.md` now states fixture-only parity, each language's own law, eager declared PubKeyHash/POSIXTime validation versus PasCard's use-time checks, purpose-payload casts, and the round-1 spending-reference difference. It lists the actual selective exceptions: unread views; signatory count/bind paths; ordinary scalar/list/Data fields and nested nominal records; infinite-upper fields/closure; empty-list `first`; older routes; raw mint maps; and raw own-policy ScriptInfo/input/address/credential resolution. Ordinary byte-list membership and upper finite/infinite behavior are described accurately. Evaluator-specific tag-2 results are attributed to Pinned versus Fixed; the exact executable identities used in this review are bound above. Its loose-closure sentences describe the current implementation, with the user's strictness ruling reserved for the separate step.

`test_karda_certifying_route.ml` accurately labels the declared Parties record as synthetic, with two PubKeyHash fields, rather than ledger RegStaking. `test_karda_proposing_route.ml` labels synthetic TimeLockDatum and its actual field types rather than ledger ProposalProcedure. `test_eval_malformed_beneficiary` now calls `assert_error_term`, which requires exactly `Failure("error term")` (`:186–191`, `:444–456`). These retain the requested negative assertion.

Ran only existing prebuilt executables, with `OUNIT_RUNNER=sequential`, in P: membership **3**, upper-kind **3**, certifying **24**, proposing **17**, library scope **9** tests; all exit 0. These suites use **Eval_reference**, not either pluc executable. Logs: `P/test_karda_*.log`. No build was run.

## findings

**P1 — Decoded openings escape continuation/branch scope, rejecting valid source programs at compile time.** This is introduced by `ea79f7faa`, not an accepted law or the strict-closure step.

1. At `src/karda/locked_emit.ml:370–377`, `interval_walk` records interval/Bound slot variables before `finite endpoint` is emitted as the body of an enclosing `TLetCont`. Those variables are bound inside the walk, not in the continuation body's lexical scope. A second lower-bound read reuses them and final compilation fails with `BE-CPS-WF` free variables. bin-id1 compiles and **Fixed** accepts the well-formed context.

```karda
imports:`PlutusV3`VestingDatumV1;
logic:{[tx;datum]
  require["first";tx[`validity;`from]>=0];
  require["second";tx[`validity;`from]>=1];
  1b
 };
c:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum;logic];
PlutusV3.exportValidator[`c;c];
```

2. At `locked_emit.ml:1068–1077`, the upper infinite arm calls the downstream continuation through `fence_infinite ~upper ~k` without isolating its opening-table updates. The separately emitted finite continuation then reuses the raw-record cast's branch-local fields. This program fails final compilation with `BE-CPS-WF` free variables while bin-id1 compiles and **Fixed** accepts both a well-formed positive-infinity upper bound and a finite false fence:

```karda
imports:`PlutusV3`StakeDatumV1`VestingDatumV1;
logic:{[tx;datum]
  f:tx[`validity;`to]>=1000;
  raw:datum`data;
  r:cast[VestingDatumV1.VestingDatum;raw];
  alias:r;
  require["time";alias`deadline>=1000];
  require["upper";0b=f];
  1b
 };
c:PlutusV3.spendingValidator[StakeDatumV1.StakeDatum;logic];
PlutusV3.exportValidator[`c;c];
```

The first good context is the harness `named_context('vesting_claim')`. For the second, replace its datum at `(2,1,0)` with `Constr 0 [I 0; Constr 0 [B <vesting beneficiary>; I 1000]]`; keep the standard `Constr 2 []` upper point, or replace the upper Extended at `(0,7,1,0)` with `Constr 1 [I 500]`. Exact rendered arguments and the other malformed contexts are in `P/probe-results.json`.

**Required change:** confine opening records to the CPS scope where their tag/field/slot variables dominate the use. Isolate table updates while constructing sibling continuations and both upper finite/infinite paths, or thread a scoped opening environment. In particular, do not export `interval_walk` bindings into the enclosing `k_eff` body, and do not let an infinite-arm continuation populate the finite arm's cache. Add focused regressions for these two complete sources, proving successful compilation and the well-formed/malformed verdict/kind outcomes through the production compiler and Fixed evaluator. Preserve the already-correct membership/upper guards and fixture reuse. Do not suppress CPS validation or turn these compiler failures into language refusals.

No other remaining change is required by this narrow review. The first three reuse probes, the sampled corpus values, the matrix, and the corrected descriptions passed; they do not cover away these two concrete regressions.

## what you did not check

- No dune, lake, build, evaluator rebuild, pin change, full repository suite, release qualification, commit, push, deployment, or production-code/test edit.
- No strict-closure implementation or finding on the excluded closure-tag-2 fixture row. No accepted round-1 point reopened.
- No value evaluation of all 178 corpus sources: all compile exits were compared, and six changed sources were sampled at value level. Matching compile exits and HOLD status are not general semantic proof.
- No final runtime verdict for either compile-regressing adversary. Compilation failures are explicitly distinguished from rejection; no mismatch was hidden as an equal rejection.
- No separate public-value injection of typed ScriptHash/string lists, no exhaustive binding/control-flow proof, no deep-Data or older-route assurance beyond the requested preserved results, and no ledger-node execution or transaction submission.
- No fixed-evaluator cost measurement; the requested accepting-row cost reproduction used Pinned. Fixed supplied the tag-sensitive semantic evidence and matrix comparison.

All subprocesses were bounded (compiler 30–120 seconds, direct evaluator 15 seconds, matrix/measurement/sweep 180 seconds, prebuilt tests 120 seconds). The principal scripts are `P/run-matrices.py`, `P/compile-sources.py`, `P/probes.py`, `P/sample.py`, and `P/evidence.py`; commands and exits are retained in their reports/logs. Only this new dossier was added to the worktree; scratch evidence lives in P. No commit was made.
