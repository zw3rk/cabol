Reviewer: Claude Fable (subagent), lane 77 review r1, 2026-11-12

Lane: worktree /Users/angerman/Projects/zw3rk/cabol-r2routes, branch
family/r2-routes-20261112, base main c81482db2, HEAD c8310023b (six commits
18b9c5f2e, d59ff203f, 811b2e4de, 2b8a9c048, 81b34b74d, c8310023b). Read-only
review; no lane file touched. MAIN baseline built in a detached worktree at
T/r2routes/review-r1/main (c81482db2) and removed afterwards.

Evaluator: /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
on every verdict below. Probe driver: T/r2routes/review-r1/probe.py; results in
T/r2routes/review-r1/out-{base,var,var2,var3,lib}/{HEAD,MAIN}.json and the
.uplc artefacts next to them. Fee = 44*flat + 0.0577*mem + 0.0000721*cpu.

## Verdict: REVISE

The code change itself is correct and safe: in all four walks a non-Constr
ScriptInfo now rejects (named check at -O1, bare `unConstrData` fault at
default), every Constr accepts whatever its tag/arity/payload, all six valid
purposes accept, `--unchecked=ledger-context` is byte-identical to MAIN, the
named-purpose and R1 routes are byte-identical to MAIN, and the author's fee
table reproduces exactly. One finding blocks: the DEBT closure and the r1
survey summary claim the TxInfo envelope is checked on every R2 route, and the
author's own survey data (and mine) show the CardaLog variable head WITHOUT a
tx read accepts a malformed TxInfo, unlike the other three R2 walks, CABOL ANY,
and CardaLog's own named heads. That cell is a class-(a) gap under the order's
own classification, it was recorded as closed, and the user decision was taken
on a table that hid it.

## BLOCKING

### B1. CardaLog R2 variable head without a tx read: TxInfo envelope unchecked, misreported as checked

Probe (T/r2routes/review-r1/probe-base/cardalog-r2-var.clog, the author's own
survey probe):

    main(script_context(_Tx, _R, _Info)).

Context: valid spending context with the TxInfo replaced by `I 0`, by
`Constr 1 [...16 fields]`, or by a 15-field `Constr 0`.

| config    | MAIN                | HEAD                | PasCard/AdaBasic/Karda R2 accept-only probes | CardaLog named head `cardalog-unused-spending.clog` |
|-----------|---------------------|---------------------|-----------------------------------------------|------------------------------------------------------|
| default   | accept (all three)  | accept (all three)  | reject (I0 evaluator; Constr1/15 check)        | reject (evaluator)                                   |
| O1        | accept (all three)  | accept (all three)  | reject/check                                   | reject/check                                         |
| unchecked | accept              | accept              | txinfo:I0 reject/evaluator, others accept      | n/a                                                  |

The same rows are in the author's own survey: T/r2routes/r1/work/survey-out/
results.json `programs.cardalog-R2-var.default` has `txinfo:kind_int/bytes/
list/map`, `txinfo:tag1`, `txinfo:15`, `txinfo:17`, `txinfo:0` all
`accept/None` (MAIN == base). The r1 report's survey table lists the CardaLog
row only as "var head + tx read: TxInfo envelope reject", and the r2 docs
record the whole class as closed:

- lode/DEBT.md:3044-3046 (HEAD): "Envelope checks held everywhere. The one
  family gap — non-Constr ScriptInfo accepted in the four non-CABOL walks — is
  closed" — false for this route.
- The user decision text the lane implements says R2 scripts "keep checking
  the ScriptContext and TxInfo envelopes"; on this route the TxInfo envelope
  was never checked, so there is nothing kept.
- The ruling-18 order (r1 step 2a) classifies any malformed-context accept on
  an R2 route as a gap; r1 step 2 also required a STOP when the languages
  disagree. They disagree here (PasCard `params ctx` + `accept`, AdaBasic
  `ANY CONTEXT` + `ACCEPT`, Karda `anyValidator[{[ctx] 1b}]` and CABOL ANY all
  reject a wrong-kind TxInfo without reading it), and so do CardaLog's own
  named heads with an unread `_Tx`.

Where it lives: src/cardalog/locked_lower_common.ml:1055-1064 adds `lower_si`
for the ScriptInfo position only; the `_Tx` position of a `script_context`
head still binds raw when nothing reads it (the TxInfo envelope is produced by
the tx read, not by the head pattern). The lane-73 pin
test/cardalog/test_locked_purpose.ml:107-114 (`test_variable_info`) uses the
tx-reading program only, so the unread-Tx variant has never been pinned.

Minimal fix, author's choice after a ruling: (i) have the `script_context`
head pattern decode the TxInfo envelope (tag 0, 16 fields, kind) in the
variable-head case when no body read already does, exactly as the named heads
do, and re-survey this probe; or (ii) obtain a user ruling that CardaLog's
variable head checks the TxInfo envelope only when the transaction is read,
then correct lode/DEBT.md, USAGE.md:213-217 and the WO-EP-CARDALOG R2 note so
the claim matches the measured behaviour, and pin the accept cell with the
ruling cited. Either way the DEBT closure text must stop saying "envelope
checks held everywhere".

## Nonblocking notes

N1. No regression pin for the new reject in three of the four languages. The
search found no PasCard/AdaBasic/Karda test that asserts accept on a non-Constr
R2 ScriptInfo (the order's re-pin task was therefore vacuous there), but none
now asserts the reject either; only CardaLog got one (81b34b74d). The new
family rule is unprotected against a later refactor in
test/pascard/test_ep_locked_m2.ml (r2_timelock_src/r2_const_src),
test/adabasic/test_ep_m2_general.ml (r2_time_lock) and
test/karda/test_ep_karda_m1.ml (R2 contexts). Ready-made helpers exist
(`Ctx.with_script_info (Ctx.bstr ..)`, `with_script_info`, `M.with_script_info`).

N2. Redundant head check when the body narrows the ScriptInfo later
(CardaLog). `main(script_context(_Tx,_R,Info)) :- spending_outref(Info,_Ref).`
rejects every non-spending and non-Constr SI identically on MAIN and HEAD, but
HEAD is +5 flat bytes at default (157->162, about +220 lovelace) and +44 at
-O1 (500->544) because `lower_si` fires before the body's own `unConstrData`.
The "never a purpose constructor, whose own walk proves the kind" exemption in
locked_lower_common.ml:1045-1049 covers head patterns only, not body
narrowing. Cost only; verdicts unchanged.

N3. Karda: `expect_data_kind` (locked_emit.ml:1831-1838) does not register
the unwrap as an opening, so in an R2 body that reads a mint view
`derive_own_policy` (locked_emit.ml:1580, `lookup_opening scriptinfo = None`
branch) unwraps the same cell again. Double `unConstrData`, cost only; the
D2 fault is still exactly the non-Constr set. The `~is_r2` threading through
the six `emit_stmts` sites is mechanical and readable; a field in `lenv` or a
`cp_kind` ref would save the churn but is not required. Comments at the four
sites are accurate and cite the decision.

N4. Mixed R2/R1 clause lists are accept-any. `main(script_context(Tx,_R,_Info))
:- tx_signer(Tx, pkh('6262..')). main(_).` accepts `I 0` as SI, `I 0` as ctx
and a 2-field ctx at default and -O1 on MAIN and HEAD alike (the catch-all
clause). That is R1 semantics (user decision 2026-11-11) and not a lane defect,
but worth one sentence in the CardaLog R2 note. A two-clause R2 program
(both heads `script_context(Tx,_R,_Info)`) rejects non-Constr SI on HEAD at
default (evaluator) and -O1 (check), as intended; the non-terminal first clause
keeps its named check and the terminal second clause carries the fault.

N5. Stale prose outside the lane's doc set:
lode/language-family/corpus-translation-2026-09-17/sections/cabol.md:2043
("PasCard leaves the raw script info untouched") and
lode/language-family/explicit-purpose-2026-10-12/lanes/EP-KARDA-REPORT.md:17
("R2+malformed-scriptInfo accepts (scriptInfo never read)"; its malformed
value was `constr 7 []`, which still accepts). Historical reports may stay;
the corpus-translation section is a living doc and should get one line.

N6. Default fee deltas being negative is explained, not a regression. MAIN
bound the unused ScriptInfo projection as a dead but may-fail `headList`
(e.g. pascard-r2-accept.MAIN.default.uplc `[(lam fh_28 ...) [(force (builtin
headList)) t]]`); HEAD applies `unConstrData` to the already-projected head
instead, one `force` fewer (-1 flat byte, -100 mem, -74k cpu on
pascard-r2-accept and cardalog-r2-var; mem/cpu only elsewhere). The -O1 cost
(+1566..+2235) is the named check itself: `chooseData` with seven arguments,
`equalsInteger`, `ifThenElse`, an `error` and the `unConstrData`, 30-44 flat
bytes plus their steps. Under the D2 contract the named check must exist at
-O0/-O1, so the cost is inherent to the contract; only dropping the message
text or sharing a dispatch could shave it, neither applicable here.

N7. Setup notes for the author's checks: test_ep_karda_m1 and
test_ep_locked_params need the stanza-injected CLI paths (KARDA_EP_M1_CLI,
PASCARD_PUBLIC_CLI/PASCARD_WORKSPACE_ROOT) when run as bare executables; with
them set they pass (29 OK, 30 OK). Sixteen ledgershape fixtures refuse
`--unchecked=ledger-context` by route policy (ABAS-CHECK-ROUTE, KARD-E2840,
PASC-CHECK-ROUTE) identically on MAIN and HEAD.

## What was verified (real pluc unless stated)

Q1. Base probes (the author's nine, T/r2routes/review-r1/probe-base), HEAD vs
MAIN, default / -O1 / --unchecked=ledger-context, 20 contexts each (six valid
purposes; SI = I 0, B, [], {}; SI = Constr 7 [], Constr 1 [5 ints],
Constr 0 [I], Constr 99 [B, List]; ctx = I 0 and 2 fields; TxInfo = I 0,
Constr 1, 15 fields):
- Moved cells, MAIN->HEAD: exactly `si:I0/B/List/Map` in PasCard, AdaBasic,
  Karda, CardaLog (both var and tx probes): accept -> reject/evaluator at
  default, accept -> reject/check at -O1. Nothing else moved in 27 program x
  config cells. CABOL ANY unchanged (reject on both).
- Default fault is the guarded builtin: pluc diagnostic `Type mismatch:
  unConstrData(...) failed: expected Constr` / `empty Data` on every
  non-Constr SI cell; every Constr SI (tags 0, 1, 7, 99; arities 0, 1, 2, 5;
  int/bytes/list payloads) accepts with the valid-spending cpu/mem.
- All six valid purposes accept on every route at every config (the CardaLog
  tx probe with its signer present).
- `--unchecked=ledger-context`: flat sha256 identical HEAD vs MAIN for all
  nine programs; fee delta +0.00.
- Fees (valid spending, default, HEAD-MAIN): pascard-accept -55.15,
  pascard-tx -11.15, adabasic-accept/tx -11.15, karda-accept/tx -11.15,
  cardalog-var -55.14, cardalog-tx -4.22, cabol +0. -O1: adabasic +1566.29,
  pascard-accept/karda/cardalog-tx +2190.58, pascard-tx +2146.58,
  cardalog-var +2234.59. Matches the author's table.

Q2. Variants (T/r2routes/review-r1/probe-var*, probe-lib):
- CardaLog variable head with tx read (cardalog-r2-tx) and without
  (cardalog-r2-var): both reject non-Constr SI on HEAD; see B1 for the
  TxInfo envelope on the latter.
- CardaLog SI bound and ignored (`_Info`) and SI bound and narrowed in the body
  (`spending_outref(Info,_)`): reject non-Constr; the second also rejects
  non-spending Constr on MAIN and HEAD (N2 for cost).
- CardaLog two-clause R2 and R2-then-spending heads: reject non-Constr SI; the
  R2-then-`main(_)` program is accept-any on both (N4).
- CardaLog library destructuring without a head pattern (`main(Ctx) :-
  context_tx_info(Ctx,Tx)`, `main(_) :- own_tx_info(Tx)`, `context_redeemer`):
  refused at compile time on MAIN and HEAD ("requires any purpose, but this
  clause runs for no purpose"), so the head pattern is the only CardaLog R2
  route.
- Karda anyValidator with `si:ctx`scriptInfo;` bound and unused, and with a
  redeemer read: non-Constr SI rejects on HEAD (default evaluator, -O1 check),
  unchecked identical to MAIN. A user-side narrowing cast of the SI does not
  exist in Karda (KARD-E2905/E2903 refuse reads below it; the library adapter
  owns the only casts), so "anyValidator with a later narrowing cast" has no
  surface to probe.
- PasCard cast in one branch is refused by design (PASC-EP-E007, ep_check.ml:
  651-653); an uncast `ctx.TxInfo.Fee` read is PASC-EP-E008. The `None, None`
  arm in ep_lower.ml:472-485 is the only R2 arm; `_, Some _` without a gate is
  a failwith.
- AdaBasic purpose-specific read under ANY CONTEXT is ABAS-E2311 (pinned in
  test_ep_m1_purpose, 24 OK). `Some Core.Any` reaches only
  Basic_general_cps.with_context (adabasic_canonical_cli.ml:1928-1940); the
  residual/core routes `invalid_arg` on Any; ledger-context off takes
  `project_context_unchecked` before the changed arm, so unchecked equals MAIN
  by construction and by bytes.
- R1 unchanged: the five USAGE R1 forms compile byte-identically on HEAD and
  MAIN at default and -O1 (and unchecked where the route allows it).
- Purpose-declaring routes byte-identical: all 41 test/family/ledgershape
  fixtures at default and -O1, plus unchecked where accepted: 119 identical
  artefacts, 0 differing, 16 refusals equal on both sides (N7).

Q3. D2 soundness at default. PasCard `provide_unwrapped` (ep_decode.ml:
270-297), AdaBasic `with_unwrapped` (basic_ctx_decode.ml:72-82), Karda
`expect_data_kind` (locked_emit.ml:207-227) and CardaLog `expect_data_tag
~fault:true` (locked_lower_common.ml:432-470) each bind the strict
`unConstrData` on the drop path; the UPLC shows it applied as a strict
argument (`[(lam cp_30 ...) [(builtin unConstrData) h]]`), kept by
may-fail dead-binding rules even though the result is unused. The fault set
is exactly non-Constr Data (verified on I, B, List, Map; no Constr of any
shape faults). When the ScriptInfo is never read (pascard-r2-accept,
adabasic-r2-accept, karda-r2-accept, cardalog-r2-var) the unwrap is still
present and rejects. CardaLog's drop fires only at a Bool terminal point; in a
non-terminal clause the named check stays and fails the clause (false), which
is the correct clause-selection semantics; the terminal clause then faults.
Fault-guards: the drop conditions are `unwraps && (not Fault_guards || d2)`,
`skips_kind`, `not keep_kind ()`, `fault && terminal && (not fault_guards
|| d2)` respectively; -O1 (no D2 bit) keeps the named check, confirmed by
reject/check at -O1 everywhere.

Q4. Recomputed above; see N6 for the explanation of the negative default
deltas and the inherent -O1 cost.

Q5. The pin change test/cardalog/test_locked_purpose.ml:103-114 cites the
2026-11-12 decision and flips only the `not-constr` cell; the suite passes
(8 OK). A thorough search of test/, scripts/ and fixtures found no other pin
that asserts accept on a non-Constr SI for an R2 program; the remaining
non-Constr accepts are all R1 (test_ep_locked_m2 test_m2_r1_accepts_all,
test_locked_purpose test_no_purpose, test_ep_purpose CABOL R1) and stay
correct under the 2026-11-11 decision. CABOL R2 already pinned the reject
(test_ep_purpose.ml:761-764). N1 records the missing new pins.

Q6. Single lowering path per language preserved: PasCard one arm in
ep_lower.ml; AdaBasic one arm in with_context; Karda one guarded arm in the
ctx-cast CBind case with `is_r2` from `cp_kind` at locked_decode.ml:44;
CardaLog one `lower_si` wrapper around the existing `Skip_record` path.
Comments at each site state the decision, the D2 split and the unchecked
contract accurately.

Suites run on HEAD (dune exec, -j 1, OUNIT_RUNNER=sequential,
DUNE_CACHE=disabled): test_locked_purpose 8 OK; ledgershape_payload cardalog,
karda, pascard, adabasic all OK; test_ep_karda_m1 29 OK; test_ep_m1_purpose
OK; test_ep_locked_params 30 OK; test_ep_m2_general OK.
`dune build @install` on HEAD and MAIN: exit 0.
