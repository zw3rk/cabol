# Independent review r2 of lane 61 (b19373e3f..316cfa4de)

Reviewer: Claude Fable (subagent), the campaign reviewer by user decision 2026-11-09. Date 2026-11-10. Verbatim. Probes: scratchpad takeover/ledgershape/review-r2/.

Reviewer: Claude Fable (subagent), lane 61 review r2, 2026-11-10

**Verdict: ACCEPT**

Scope: `git diff b19373e3f 316cfa4de` in /Users/angerman/Projects/zw3rk/cabol-ledgershape (4 commits), author report, r2/full.json (212 records). Worktree rebuilt at 316cfa4de (`dune build @install -j 1`, clean). Probes and outputs under `.../scratchpad/takeover/ledgershape/review-r2/` (probe_datum/fc06/general from r1, plus probe_canon.py, probe_general_tags.py). Fixed pluc via `direnv exec` throughout.

## BLOCKING

None.

## B1-B3 closure (re-run of r1 probes, HEAD at 316cfa4de; MAIN as r1)

- **B1** `src/pascard/datum_bound_core.ml:211-212` (`max record_width ...`), `src/pascard/v2_teaching_core.ml:893-896`, `src/karda/surface.ml:1835-1837,1900,1919` (unchecked walk restored). pascard-rec3 `datum3` accept (= MAIN); karda-ben-only `datum1/2/3/tag1` accept (= MAIN); `outref-int` rejects on all FC01 programs. Closed.
- **B2** `src/cardalog/fc06_dispatch_family.ml:671-682`. FC06 dispatch, `htlc_family_claim` base: `outref-int`, `outref-tag1`, `outref-arity1`, `txid-int`, `index-bytes` all reject/check at default, `-O 1` and `--unchecked` (route ignores the flag, same safe direction as FC05); valid accepts; `maybe-extra`, `scriptinfo-arity3` still reject. Closed.
- **B3** `src/adabasic/basic_general_cps.ml:371` (`~check_payload:true`). General const-IF programs: minting currency `I 0` reject (bytes `B ""` accept, lawful); rewarding credential `I 0`/`B ""` reject; certifying cert `I 0`/`B ""` reject (index `I 0` accept, lawful); spending Maybe `I 0`, `Constr 5 []`, `txid-int` reject. Default and `-O 1`. Closed.

## (2) False rejects

- Survey r2: 0 valid-control diffs, 0 MAIN-reject/HEAD-accept rows across 212 records; new compile failures are only `--unchecked` refusals on route-gated programs (rec3, ben-only), same code path as the 36 documented in r1.
- **PasCard rec3 with a width-2 datum now rejects.** Evaluated on the same program family (probe_canon.py): `rec3-ben-only` (same width-3 record, one datum leg, a sibling teaching route) rejects `datum2` and `datum4` on **MAIN** already; `locked-pascard` (canonical route, declared width 2) rejects `datum1/3/4` on MAIN. So the exact-shortcut route now matches what the canonical and sibling teaching routes already did for the same declared type: exact declared width. This is type-directed datum decoding, i.e. the program's own declared check, not a family-imposed ledger shape, so it stays within the contract (datum contents are user data: the compiler pins only what the source declared). Not a hole, not a defect. Note the kind: `datum2` rejects with an evaluator fault at `-O 1` as well as default (reading field 2 of a 2-list faults before the exact-list test); MAIN's sibling route behaves identically, so this is pre-existing, nonblocking.
- Pre-existing inconsistency, unchanged by the lane: `rec3-deadline-only` (fixed-signers-plus-deadline route) accepts `datum4` on both MAIN and HEAD, so that route does not pin the declared width. Backlog note only.
- AdaBasic general route, all six purposes (probe_general_tags.py, HEAD default and `-O 1`): valid accepts; lawful alternative tags accept: script credential (rewarding, ProposalProcedure return address), TxCert 0/2/4/9/10, Voter 0/1/2, GovAction 0/2/3/5; spending datum `Nothing`, extra-field datum and integer datum accept (unread datum contents stay readers' business). Fee deltas (survey, valid row, default): spending 10274->13068, minting 7238->8010, rewarding 7238->9840, certifying 7442->8961, voting 7238->7912, proposing 7442->14273 lovelace.

## (3) FC06 gate and re-pins

The gate is **not** inside the shared decode walk: `Purpose_shape_gate.gate_term ~skip_txinfo_envelope:true` wraps the fragment term, so it re-decodes ScriptContext, ScriptInfo, TxOutRef and the Maybe tag before the shared envelope decodes them again. Default artifact: unConstrData 14->18, chooseData 3->11, error terms 32->55, 24771->30888 text bytes; fee 26252->39175. Correct and in the FC05 pattern; the TxInfo skip avoids the largest duplicate. The O0 pin (32,4,48) reflects the gate splicing the body once per Maybe arm; arms are exclusive, so one execution path runs once (F1 "2 at O0, 1 at O1+" is justified). The re-pins carry a one-line reason and the suite is green here (`test_fc06_datum_envelope.exe`: 3 tests OK, OUNIT_RUNNER=sequential). Folding the gate into the shared envelope (the author's own follow-up) would recover most of the +12.9k lovelace. Nonblocking.

## (4) EQ total-decode 167-168

`test/adabasic/test_eq_total_decode.ml:170-174` flips only the two Maybe-envelope rows (`datum option is an integer`, `Just has no payload`) to must-reject; datum contents rows (`datum is an integer`, `one field`, `beneficiary is an integer`) and TxInfo content rows (27-byte signatory, integer signatory) remain unread-accepted (`false`). Suite 7/7 OK here. Matches the decision and the payload law.

## (5) D2 / level

New checks are named at `-O 1` on every closed row in my probes (PasCard/Karda ports, FC06, general route). At default, AdaBasic general nested envelopes show evaluator faults only where `with_unconstr` follows (rewarding credential, spending Maybe, certifying cert); scalar kinds (`minting currency`, `certifying index`) stay named. Survey default and o1 hole sets identical. Consistent with D2.

## Nonblocking notes

- Fee overhead remains dominated by duplicated walks (r1 Q6; now also FC06). Recorded as a follow-up by the author; agree it is out of lane scope.
- CardaLog locked unused routes still do not check the TxInfo envelope (MAIN parity). Backlog row, as recorded.
- Karda fingerprint re-pins (`public_compile_profile_suite.ml:980,1031`) are consistent with the B1 restoration plus the unchanged payload gate.
