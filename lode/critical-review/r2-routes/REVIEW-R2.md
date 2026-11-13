Reviewer: codex gpt-6.1-sol, lane 77 review r2 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-11

## Verdict: REVISE

Round-1 B1's root TxInfo kind/tag/arity cases are fixed. The required **field-kind** part of the TxInfo envelope is still missing. The new no-read R2 head accepts all 64 tested single-field wrong-kind mutations at default and -O1. The named spending head accepts them too: equivalence with that head does not establish conformance to the owner's specification supplied for this review.

Reviewed worktree `/Users/angerman/Projects/zw3rk/cabol-r2routes`, branch `family/r2-routes-20261112`, HEAD `feb1a8cd5799abf8d16f8f1aec3dcb1af060d0a3`; freshly built main baseline `af229f683`. Reviewed the complete `git diff 6d57e6ce7 feb1a8cd5`, round-1 review/probe driver and artifacts, both author reports and both orders. No project source or tracked file changed.

All runtime conclusions below use only `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc` on freshly compiled production CLI output. Paths below are relative to this review directory unless stated otherwise.

## BLOCKING

### B1. The R2 TxInfo envelope check discards the fields without checking their Data kinds

Minimal complete program (`probes/r2-unused.clog`):

```prolog
:- module(review_probe, [main/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(main/1).
main(script_context(_Tx, _R, _Info)).
```

Start with the valid spending context in `contexts.json` (`valid-spending`). Replace exactly TxInfo field 0 (`inputs`, expected List) with `I 0`, or field 3 (`fee`, expected Integer) with `B #00`. Keep TxInfo as Constr 0 with exactly 16 fields and every other value unchanged. The complete evaluator arguments are stored under `field:0:inputs:I` and `field:3:fee:B`; `probe.py` constructs them directly from `cost.contexts`, not from reconstructed evaluator output.

| Program / input | main default | HEAD default | main -O1 | HEAD -O1 | Required for R2 |
|---|---|---|---|---|---|
| R2 no-read, inputs = I 0 | success/unit | success/unit | success/unit | success/unit | error |
| R2 no-read, fee = B #00 | success/unit | success/unit | success/unit | success/unit | error |
| Named unused spending, either mutation | success/unit | success/unit | success/unit | success/unit | comparison control |

This is not limited to those examples. For each of the 16 fields, I substituted each of the other four Data kinds while preserving all other values: **64/64 accept** for R2 no-read and the named unused spending head, at both default and -O1, on both main and HEAD. Expected kinds are List for fields 0/1/2/5/8/13, Integer for 3, Map for 4/6/9/10/12, Bytes for 11, and Constr for 7/14/15. The transaction-reading R2 signer probe also accepts 60/64; only wrong kinds in its consumed signatories field reject.

**Changed location:** `src/cardalog/locked_lower_common.ml:1093-1097`. `lower_tx` calls `decode_constr` and then `(fun _ -> lower ())`, discarding the decoded fields. `decode_constr` (`:762-858`) proves constructor kind, tag and arity, but does not validate the kinds of those fields. The existing named-head gate has the same omission at `src/cardalog/purpose_shape_gate.ml:451-459`; that explains the matching named-head results and is a baseline limitation, not a newly introduced named-head regression.

The specification explicitly requires “exactly 16 fields, each field of the expected Data kind,” irrespective of body reads. D2 cannot justify these successes: no builtin consumes the ignored fields and faults on their wrong kinds. The r3 order also explicitly includes “field kinds per the family envelope law.” The new check therefore does not complete the authorized fix. Correct the required field-kind checks and pin them through real evaluator inputs; keep the single-walk and unchecked contracts.

Evidence: `HEAD/results.json`, `MAIN/results.json`, `comparison.json`, `contexts.json`, and the corresponding `.uplc` files. Each result records verdict, reject kind, evaluator exit code, diagnostics and successful-run CPU/memory.

## Nonblocking notes

1. **Regression pins are value-level but omit the remaining gap.** `test/cardalog/test_locked_purpose.ml:126-148` adds actual Data inputs for wrong root kind/tag and the existing short/long TxInfo cases. No new case corrupts an individual field inside an otherwise valid 16-field TxInfo. The new PasCard/AdaBasic/Karda cases also evaluate concrete Data rather than inspect source text. Their helpers use `Eval_reference`; I did not run those reference-evaluator suites under the review's pluc-only rule. Instead I reproduced their time-lock programs and bound-passing/non-Constr-SI inputs through the production CLIs and fixed pluc (`pins.py`, `HEAD/pins-results.json`, `MAIN/pins-results.json`). Those rejection expectations fail on main and hold on HEAD at default and -O1.

2. **Docs accurately describe the narrower implemented checks, but do not state the complete required envelope.** `USAGE.md:218-220`, `WO-EP-CARDALOG.md:37-42` and `lode/DEBT.md:3141-3162` describe tag 0 / exactly 16 fields and the no-read fix. Those claims reproduce. Their treatment of the fix as complete omits the required field kinds (B1). The original “Envelope checks held everywhere” remains immediately above the explicit historical correction in DEBT; the correction makes the history understandable. The mixed R2/R1 sentence and the two stale-prose corrections requested in round 1 are present. The two cost-only follow-ups are recorded in DEBT. I found no additional blocker in the requested diff.

## What was verified

### 1. No-read R2, D2, valid purposes, R1 and unchecked

For `main(script_context(_Tx,_R,_Info)).`, actual main → HEAD results:

| TxInfo input | main default / -O1 | HEAD default | HEAD -O1 |
|---|---|---|---|
| I 0 | success / success | error: evaluator fault | error: error term |
| Constr 1 with 16 valid fields | success / success | error: error term | error: error term |
| Constr 0 with 15 fields | success / success | error: error term | error: error term |
| Constr 0 with 17 fields | success / success | error: error term | error: error term |
| Constr 0 with 0 fields | success / success | error: error term | error: error term |

All six valid purposes succeed for both R2 variants at default, -O1 and unchecked, on both revisions. On HEAD, non-Constr ScriptInfo (Integer, Bytes, List, Map) rejects by evaluator fault at default and by error term at -O1; Constr 99 [], Constr 7 [], and Constr 99 with arbitrary Integer/Bytes/List payload succeed. Thus ScriptInfo tag/arity/payload remain uninspected. Wrong ScriptContext kind/tag/arity rejects.

Additional HEAD no-read probes at -O0/-O3 (`levels.json`) reproduce the D2 split: -O0 retains error terms for all malformed root/SI cases; -O3 matches default. Field-kind mutations still succeed there.

CardaLog R1 `main(_).` accepts all 86 contexts and is byte-identical to main at default, -O1 and unchecked. Default is `(program 1.1.0 (lam ctx_0 (con unit ())))`; -O1 retains the same pre-existing wrapper as main. For **both** R2 variants, unchecked UPLC text and pluc-produced Flat bytes equal main byte-for-byte (45 bytes no-read, 299 bytes transaction-reading). There are no unchecked verdict or cost changes.

### 2. Named-head equivalence

Compared the R2 no-read head with `test/family/ledgershape/cardalog-unused-spending.clog`, using the same valid spending ScriptInfo and the same 64 wrong-kind TxInfo mutations. Both succeed on every mutation at default and -O1, on main and HEAD. There is **no** tested wrong-field-kind input where that named head errors and R2 succeeds. Both nevertheless violate the field-kind requirement if used as evidence that the required envelope has been checked; the R2 violation is B1.

### 3. Single transaction walk and unchanged routes

The transaction-reading R2 program is the round-1 signer probe:

```prolog
:- traversal_bound(tx_signer/2, signatories_of(1)).
main(script_context(Tx,_R,_Info)) :-
    tx_signer(Tx, pkh('61616161616161616161616161616161616161616161616161616161')).
```

All 86 pluc rows match main except the four intended non-Constr-ScriptInfo accept→reject changes. HEAD default and -O1 each contain exactly three `unConstrData` applications: ScriptContext, TxInfo and ScriptInfo. Main contains two, with the ScriptInfo projection still raw. The default TxInfo decode/body subtree is **identical** after pluc alpha-normalization (`decode-subtrees.json`, 2,717-character normalized subtree); there is one TxInfo walk. Default Flat size stays 350 bytes. -O1 grows 848→891 bytes for the named SI check; unchecked is identical.

Source analysis agrees: `src/cardalog/locked_lower.ml:1183-1199` uses the existing per-clause skip analysis, so this proven body decode suppresses the new head check. The r3 change does not alter the existing skip-analysis implementation. This is evidence for the tested transaction-reading variant, not a claim that every conceivable body/call graph is optimized to one walk.

All six named unused-purpose fixtures are byte-identical to main in UPLC text **and** Flat bytes at default, -O1 and unchecked: 18/18 identical artifacts. Each still succeeds on its matching valid purpose. Their 86-row evaluator results are unchanged. R1 is also byte-identical. No named-route regression found.

### 4. Tests and docs

The new CardaLog no-read root-kind/tag/short/long rejection assertions fail against main's actual output: main succeeds and HEAD errors, as tabulated above. The added SI-kind rejection cases in PasCard, AdaBasic and Karda likewise fail against main and pass against HEAD with the time bound satisfied. The positive controls succeed on both. These are real behavioral changes, independently confirmed with pluc; the missing field-kind cases explain why those pins do not catch B1. Documentation assessment is in note 2.

### 5. Commands, scope and evidence limits

- HEAD: `DUNE_CACHE=disabled timeout 900 direnv exec . dune build -j 1 @install` — exit 0.
- Baseline: the requested original-repository `git worktree add --detach <review-dir>/main-wt af229f683` failed because the sandbox denies writes to the parent repository's `.git/worktrees`. I made a bare shared clone under this review directory, then used `git --git-dir=<review-dir>/review.git worktree add --detach <review-dir>/main-wt af229f683`. No original Git metadata was changed. Build, from that baseline worktree: `DUNE_CACHE=disabled timeout 900 direnv exec /Users/angerman/Projects/zw3rk/cabol-r2routes dune build -j 1 @install` — exit 0, using the same approved development shell. The baseline worktree was removed with `git --git-dir=<review-dir>/review.git worktree remove <review-dir>/main-wt` after the comparisons.
- Focused executable build: `DUNE_CACHE=disabled timeout 180 direnv exec . dune build -j 1 test/cardalog/test_ledgershape_payload.exe test/cardalog/test_purpose_shape_gate.exe` — exit 0.
- Ran those executables directly from the scratch directory with `OUNIT_RUNNER=sequential`, scratch `TMPDIR`, and the fixed pluc directory first on PATH: ledger-shape **74 tests OK** (`ledgershape.log`), purpose-shape **8 tests OK** (`purpose-shape.log`). The ledger-shape executable received the absolute `CARDALOG_FC05_DISPATCH` fixture path. Both runs were bounded by `timeout 180`.
- `PYTHONDONTWRITEBYTECODE=1 python3 <review-dir>/probe.py HEAD <HEAD-worktree>` and the same for MAIN — exit 0; nine CardaLog programs × three configurations × 86 contexts on each revision, **4,644 pluc evaluations**. `pins.py` adds 24 evaluations; `levels.py` adds 172. `compare.py` compares text/Flat hashes, verdicts and reject kinds. Scripts, arguments, results and compiled artifacts remain here.
- `git diff --check 6d57e6ce7 feb1a8cd5` — exit 0. Worktree status remained clean. No full `dune test`, pushes, stash operations, code fixes, or in-tree review write.

The requested diff adds the two lowering changes, value-level pins and documentation. I found no further blocking issue beyond B1. Passing baseline equivalence and focused suites do not establish the missing field-kind contract.


## Round 2b (corrected specification)

**Verdict: ACCEPT** for the reviewed R2 scope at HEAD `feb1a8cd5799abf8d16f8f1aec3dcb1af060d0a3`. The controller's correction holds. **B1 is withdrawn; no other blocking issue remains.** This section supersedes the original REVISE verdict and every conclusion above that depends on mandatory per-field TxInfo kind checks. The original review and runtime observations are preserved unchanged.

The established family TxInfo law is envelope-only: the TxInfo node must be a constructor with tag 0 and exactly 16 fields. Its fields remain opaque until a reader consumes them. The sources agree:

- [src/common/purpose_payload.mli:3-14](/Users/angerman/Projects/zw3rk/cabol-r2routes/src/common/purpose_payload.mli:3) describes first-level field kinds for **ScriptInfo** shapes. The `spec` declaration explicitly calls itself the ScriptInfo law at lines 34-36. [Lines 86-90](/Users/angerman/Projects/zw3rk/cabol-r2routes/src/common/purpose_payload.mli:86) expose only `txinfo_tag = 0` and `txinfo_arity = 16`, with no TxInfo field-kind table. This distinction does not remove purpose-specific ScriptInfo payload checks on named routes; R2's own ScriptInfo policy remains constructor-only.
- [src/backend/purpose_gate.ml:348-361](/Users/angerman/Projects/zw3rk/cabol-r2routes/src/backend/purpose_gate.ml:348) expressly leaves TxInfo field contents to readers. `check_tx_info` checks constructor kind, tag and exact arity, then discards the fields. The exact-length walk is defined at lines 135-156; it does not inspect the fields' Data kinds.
- [lode/critical-review/txinfo-envelope/REVIEW.md:207-225](/Users/angerman/Projects/zw3rk/cabol-r2routes/lode/critical-review/txinfo-envelope/REVIEW.md:207), especially lines 218-223, records the lane-67 adversarial result across all five languages and explicitly identifies the family law as envelope-only.

The named CardaLog implementation independently states the same contract at [src/cardalog/purpose_shape_gate.ml:446-459](/Users/angerman/Projects/zw3rk/cabol-r2routes/src/cardalog/purpose_shape_gate.ml:446). The R2 implementation at [src/cardalog/locked_lower_common.ml:1069-1097](/Users/angerman/Projects/zw3rk/cabol-r2routes/src/cardalog/locked_lower_common.ml:1069) implements that contract for the no-read head. Repository searches for TxInfo field-kind requirements found no document establishing a blanket per-field-kind requirement for the family. The original review's stronger requirement came from the supplied review specification, now corrected, rather than these sources.

The retained real-pluc evidence already satisfies the corrected requirement. I re-read `HEAD/results.json`, `MAIN/results.json` and `comparison.json` with Python assertions: all **64/64** single-field kind mutations accept with matching verdict/reject-kind on R2 no-read and the named unused spending head, at default and -O1 on both revisions. Those accepts are expected under the envelope-only law. The original root-kind/tag/short/long probes establish the repaired envelope rejection; the valid-purpose, ScriptInfo-kind, D2, single-walk, R1, named-route and unchecked results above remain applicable. The retained comparison also confirms unchanged named/R1 artifacts and unchanged unchecked artifacts for both R2 variants.

Consequently, the field-kind objections in nonblocking notes 1 and 2 and verification sections 2 and 4 are withdrawn too: neither missing per-field rejection pins nor documentation stating tag 0 / exactly 16 fields is a gap under this law. The existing cost-only follow-ups remain nonblocking. No additional blocking issue was identified in round 2, and none remains after this correction.

This is a specification reassessment using unchanged round-2 runtime evidence, not a new full qualification. No new build, reference-evaluator suite or pluc run was needed. Worktree HEAD and clean status were checked; this review file is the only file written for round 2b.
