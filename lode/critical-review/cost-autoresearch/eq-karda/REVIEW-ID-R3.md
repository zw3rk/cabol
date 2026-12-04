verdict: ACCEPT
# Independent review: Karda identical-matrix lane, narrow third round
reviewer: gpt-6.1-sol (codex CLI; third round, narrow); author: grok-4.7

## scope

Reviewed exactly `git diff d9738beca..HEAD` on `family/eq-karda`, HEAD
`9f6a8fbcc574fc901746164d8121aab4713f718d`: `4266a11e9` (opening scope)
and `9f6a8fbcc` (strict closure). Four files changed: `src/karda/locked_emit.ml`,
`test/karda/dune`, `test/karda/test_karda_boundary_strict.ml`, and the new
`test/karda/test_karda_opening_scope.ml`. `git diff --check d9738beca..HEAD`
exits 0. Read R2, the end of the author's supplied run log, the register
proposal, and the implementation needed to assess these changes. No accepted
point was reopened. Ruling 9 preserves each language's own law beyond the
fixture; ruling 16 requires strict closure tags on a finite bound being read.

Evidence directory, **P** below:

`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/karda-id3-probes/`

**Fixed** throughout the production-compiler probes, matrices, register
examples and costs is
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`, SHA-256
`83dfbc92344eb01df30a7c4c4446cb464626dde345d74b358d030986d5654ef8`.
Every invocation passes that path explicitly. The defective PATH evaluator
was not run. `check` means the script error term; `evaluator` means a builtin
fault. Compiler failures and evaluator setup/parse failures are experiment
errors, never script rejections. Supplementary prebuilt OUnit results use
**Eval_reference**, named separately below; they do not substitute for Fixed
value evidence.

`P/binary-hashes.json` binds the executables actually run:

| Compiler | SHA-256 |
| --- | --- |
| Final installed Karda | `3cba8a249b1e17aa72efaf51bf877be8c1a3a89a511c78f1139a89882045eb18` |
| Before this round, `id3/bin-id2/karda` | `4ceccdebb50f7e2050ee4fcc3311e1dcef1e41e8e16b9ab079b667629d126532` |
| Before reuse, `id2/bin-id1/karda` | `10220f356dbcbb2ce3685a6018272adb41e9cbb676b2906af8e1591fcc4518e2` |
| Round-1 Karda | `e89e6a71534b7b303f1b1289aab95743e534c42899177402a66f4e4de5aeadd5` |
| Strict PasCard | `de3541e21c86084856edbfc42777b5efbff7cab1276a6720e4184562b77279fb` |

Strict PasCard is the installed executable in `/Users/angerman/Projects/zw3rk/cabol-pas-closure`,
branch `family/pascard-strict-closure`, commit `322dced7873d0ec7bfbd5820921130d7709d7014`.

## the scope fix with probes

**R2's remaining finding is resolved.** At `locked_emit.ml:399–407`, the
interval walk saves its incoming opening table and restores it before building
the enclosing `k_eff` body. The walk's interval/Bound slots therefore cannot
be reused by that sibling continuation. The body itself is built with
`emit_isolated` at line 411, so its new records also stay within that copy.

The infinite argument is now a thunk. `infinite_arm` invokes it once at line
332, inside `emit_isolated infinite_arm` at line 361; the finite arm is
independently isolated at line 360. The single generated infinite term is
used for both infinite tags, with its bindings inside each lexical copy.
Neither infinite-path records nor records constructed by the finite
continuation can populate a sibling's cache. Incoming records remain usable
where their bindings already dominate both paths. Existing Boolean sibling
isolation at lines 968–995 stays intact. CPS well-formedness validation is
retained. This fixes the demonstrated dominance errors rather than hiding
them or introducing language refusals.

Copied the two R2 sources byte for byte and compiled them with bin-id1,
bin-id2 and final. Bin-id2 reproduces both `BE-CPS-WF` failures, including
`lk_slot_126`/`lk_slot_127` and the cast's `lk_cast_flds_113`/
`lk_shape_head_115`/`lk_shape_head_118`. Bin-id1 and final both compile.

| R2 source | Fixed results, bin-id1 versus final |
| --- | --- |
| `adv4-repeat-validity.karda` | Seven contexts agree in verdict and kind: all six unread-upper variants accept; an integer lower Bound rejects/check. |
| `adv5-upper-then-cast.karda` | Nine contexts: positive infinity, negative infinity and finite false fences accept on both; finite true, malformed nested integer and 27-byte nested key reject/check on both; an unread integer lower Bound accepts on both. The upper integer and list each change reject/evaluator to reject/check. |

Those **two** kind changes are the required upper-kind guard, already accepted
in R2. `expect_data_kind ~cell:ext ~want:0` still precedes the upper
`unConstrData` at lines 350–351. Both programs now compile, both malformed
upper values reach an explicit script check under Fixed, and both genuine
infinite constructor paths run their downstream cast correctly. These are
not compilation failures or scope artefacts.

Exactly four retained new scope programs were used. All compile with bin-id1
and final; **26 paired contexts / 52 Fixed evaluations have zero verdict or
kind differences and zero experiment errors**:

| Program in P | Probe and result |
| --- | --- |
| `scope1-third-lower-after-fence.karda` | Read lower once, use a second lower read in a fence against that value, then read lower a third time. Four good/unread-upper contexts accept; a zero lower time fails the final predicate and an integer lower Bound rejects/check. |
| `callback/scope2-library-callback.karda` | A sibling adapter's `probeInvoke` calls a program callback that casts/projects raw Data. The library then uses its opening for tag/field-count reads; the program casts/projects an alias again after the call. Two good records accept; low time, integer, extra field, 27-byte key and bytes time reject/check. The scratch adapter preserves the shipped library and appends only this probe helper. |
| `scope3-different-datums-branches.karda` | Two independent raw datums are cast in the Boolean arms, then cast/projected again afterward. Left-true and left-false/right-true accept. Both predicates false, malformed first datum, malformed initially skipped second datum, and extra second field reject/check. |
| `scope4-alias-after-false-branch.karda` | An inline cast's time predicate can be false before the OR fallback succeeds; a preexisting alias is cast/projected afterward. Times 1000 and 2000 accept; time 999 and malformed kind/arity/scalars reject/check. A false predicate does not lend a different datum's proof to the alias. |

Together the reproducers and new probes give **42 paired contexts / 84 Fixed
evaluations**, with only the two required upper-kind changes. No final
compilation failure occurred. Evidence: `P/scope-probes.py`,
`P/scope-probes.log`, `P/probe-{compiles,results,summary}.json`, complete
sources, actual Data arguments, emitted UPLC and compiler logs.

## strict closure

**Pass.** `with_closure` at `locked_emit.ml:245–276` checks constructor kind,
exactly zero fields, then tag 1 or tag 0. Closed preserves the raw time; open
adds one on lower and subtracts one on upper. Every other tag reaches
`C.TError reject`. Both finite paths use this same function. The unread-bound
and infinite-upper exceptions remain the recorded Karda law.

Under **Fixed**, lower closure tags **2, 3, 7 and 200 reject/check** both on
the fixture and on `scope1-third-lower-after-fence.karda`. Tags 0 and 1 accept
good lower times on both. At the boundary, closed 999 rejects and open 999
accepts on the fixture; closed 0 rejects and open 0 accepts on the repeated-read
program. This distinguishes preservation of the two valid tags' semantics
from merely admitting their shapes.

Also checked the finite upper path in the repaired upper/cast source, with
upper time 1000 and a policy requiring its `>=1000` fence to be false: open
tag 0 accepts, closed tag 1 rejects/check through the policy predicate, and
tags 2, 3, 7 and 200 reject/check through the closure check. **22 Fixed value
checks, no experiment errors or unexpected results.** A negative constructor
tag cannot occur in Plutus Data; no synthetic negative-tag verdict is claimed.

The **fresh Fixed fixture matrix is 118 rows: 48 accept / 70 reject/check**.
The fresh target generated by the strict PasCard compiler is also 48/70.
Context digests, row names, verdicts and rejection kinds agree on every row;
zero differences and zero experiment errors. This uses the strict target,
not the earlier loose-closure 49/69 matrix. Evidence:
`P/all-final-fixed.json`, `P/strict-target-fixed.json`, `P/matrix-summary.json`.

## the fixture

**Pass.** Fresh fixture UPLC SHA-256 is
`28fb3cc12318709412de5019f557e50e1e72aa9e36b835534ab637837cd13bd8`.
The independent matrix, measurement and accepting-path count use that same
term; it also matches the author's final fixture artifact.

Auxiliary instrumentation of the actual fresh accepting term executes
**10 `unConstrData`**: one each for ScriptContext, TxInfo, SpendingScript,
TxOutRef, Maybe, datum, Interval, lower Bound, lower Finite and lower closure.
It executes 17 `headList` and 32 `tailList`; TxInfo has one 16-step field
walk. `P/count_uplc.py` and `P/uplc-counts.json` retain the events by input
cell. This counting helper is not the verdict authority or cost model;
Fixed independently evaluates and measures the production term.

| Evaluator | CPU | Memory | Witness bytes | Fee score, lovelace |
| --- | ---: | ---: | ---: | ---: |
| **Fixed**, accepting `vesting_claim` | **55,008,134** | **217,642** | **1,948** | **102,236.0298614** |

Rounded fee: **102,236**. The harness uses double-CBOR witness size and the
existing protocol parameters, SHA-256
`66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7`.
This is its script fee score, not a complete transaction fee. These fixed
numbers reproduce the author's reported CPU/memory/size/rounded fee.
Evidence: `P/cost-final-fixed.{json,log}`.

Independently compiled **all 178 `.karda` sources under `examples/` and
`test/family/`** with bin-id1, bin-id2 and final. **140 succeed on all three;
38 exit 1 on all three; zero exit-code mismatches.** Bin-id2/final have
119 identical successful UPLC outputs and 21 changed outputs. Compiler
diagnostics, exact argv and hashes are saved in `P/compile-sources.json`;
summary in `P/compile-summary.json`.

Freshly regenerated both round-1 and final matrices under **Fixed**, rather
than relying on the author's stored round-1 matrix. Across **14 Karda cases /
1,942 rows**, only **28 `locked-fc01-karda` rows** change: **24
reject/evaluator → reject/check**, and **4 accept → reject/check**. No
reject → accept transition; no changes in the other 13 cases. The fourth
accept-to-check change is the strict lower-closure-tag-2 row
`mutate.vesting_claim.root.0.7.0.1:wrong_tag`. All manifest sources used by
the harness match the reviewed tree; the PasCard fixture source matches its
strict lane. Evidence: `P/source-hashes.json`, `P/all-{round1,final}-fixed.json`,
`P/changes-fixed.json`, `P/matrix-summary.json`.

Only the two affected prebuilt suites were run, with `OUNIT_RUNNER=sequential`
and scratch cwd: opening scope **2 tests**, boundary strictness **3 tests**;
both exit 0. Their evaluator is **Eval_reference**. Their logs are
`P/test_karda_{opening_scope,boundary_strict}.log`; Fixed supplied all the
independent production-value evidence above.

## register text

**Pass.** The supplied `register-proposal-id.md` states the strict finite
closure law and withdraws the loose reading. Its current fixed fixture count
is 48/70; 49/69 is explicitly historical. It limits PasCard parity to the
118-row fixture and preserves Karda's own laws beyond it. The eager declared
PubKeyHash/POSIXTime casts, purpose casts, spent-reference checks, membership
contracts and selective exceptions agree with the implementation and the
accepted R2 findings. In particular, ordinary byte-list width, unread views,
signatory count/bind paths, raw schema fields, infinite-upper fields/closure,
raw mint/own-policy paths, empty-list `first`, and older routes are not
incorrectly described as uniformly strict. No new library call is shipped.

Ran its **DO** through the real fixture's `PlutusV3.spendingValidator` route:
**10 Fixed acceptances** covering closed/open/negative-infinity/positive-infinity
unread upper points, several signatories including the beneficiary, empty
TxOutRef and TxInfo transaction ids, index 0, negative index, and a negative
deadline with a matching lower bound. The ordinary single-signer case also
accepts in the matrix and closure controls.

Ran its **DON'T**: **26 Fixed reject/check cases** covering integer, missing
and extra fields on context/TxInfo/datum/Maybe/Interval/read lower Bound;
noninteger declared time and finite time; nonbytes/27-byte datum key and
later signatory; extra lower Finite and closure fields. The invalid closure
tags are separately proved above on the fixture and other programs. No
builtin fault or experiment error stands in for these promised checks.

Evidence: `P/probe-results.json` (`register-do`, `register-dont`, `strict`),
`P/register-extra.json`, and `P/register-proposal-reviewed.md`, a snapshot
of the supplied proposal, SHA-256
`4abf2903fb2851a27abaa0ad91624456f362cdae0d0fd63da0327ca68fa24434`.

Principal commands (P is the absolute evidence directory above):

```sh
git diff d9738beca..HEAD
git diff --check d9738beca..HEAD
PYTHONDONTWRITEBYTECODE=1 python3 "$P/matrices.py"
PYTHONDONTWRITEBYTECODE=1 python3 "$P/compile-sources.py"
PYTHONDONTWRITEBYTECODE=1 python3 "$P/scope-probes.py"
PYTHONDONTWRITEBYTECODE=1 python3 "$P/count_uplc.py"
```

The harness commands recorded in `P/all-{round1,final}-fixed.log` and
`P/strict-target-fixed.log` run `guard.py matrix` with the appropriate scratch
`--bindir`, case selections, `--out` and explicit `--pluc` Fixed path.
`P/cost-final-fixed.log` records `measure.py --case locked-fc01-karda` with
the same explicit evaluator and final bindir. All final scripts exit 0.
Compiler calls are bounded at 30 seconds, direct value checks at 15 seconds,
matrix/measurement subprocesses at 180–300 seconds, corpus work at 600 seconds
overall, and prebuilt suites at 120 seconds. No build command was invoked.

## findings

none. No remaining change is required by this narrow third round.

## what you did not check

- No dune, lake, build, evaluator rebuild, full repository suite, release
  qualification, commit, push, deployment, or production-code/test edit.
  Only this new dossier was added to the worktree; scratch evidence is in P.
- No defective-evaluator result was used. No negative constructor tag was
  injected. No accepted round-1/R2 point or other language's law beyond the
  fixture was reopened.
- No exhaustive proof of all possible CPS programs, nested control flow,
  deep Data, older routes or all 178 sources' value behavior. Corpus exit
  equality and the bounded matrix are reported at their actual scope.
- An initial third-read draft combined three lower reads with an upper fence;
  Fixed's text parser refused both bin-id1 and final terms with
  `Parse error: Term nesting too deep (max 1024)`. Those errors are retained
  in `P/draft-*` and supply no rejection or equality evidence. The retained
  third-read program uses a lower fence and evaluates normally. Shared
  callback-draft syntax/library errors were corrected before its comparisons.
  These drafts do not establish runtime correctness.
- No transaction submission or ledger-node execution. The auxiliary builtin
  counter supplies counts only; Fixed supplies verdicts, kinds and costs.
