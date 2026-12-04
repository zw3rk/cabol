# ACCEPT

Reviewer: Claude Fable (subagent), standing in for gpt-6.1-sol (quota exhausted; user chose a Claude Fable reviewer).
Scope: lane 57 round 2 (focused), semantic-equivalence review of the kind-probe (D2) drops after round 3.
Lane HEAD `d46b414dd` (family/gate-cost-20261104) against reference MAIN `fda5feb4a`. Repositories untouched;
two detached scratch worktrees were built with `DUNE_CACHE=disabled timeout 3000 dune build -j 1 @install`
through heavy.sh (main 157 s, head 163 s, both rc=0) and removed afterwards. UPLC was evaluated only with
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc FILE.uplc --arg '(con data (...))'`.
No lake/Lean, no make test-pluc-integration, no background processes left.

## BLOCKING

None.

## NONBLOCKING

1. `test/golden/sourcemaps/evaluate_range_test/evaluate_range_test.uplc.map:2` (lane) — the `"file"` field
   was re-pinned as `"/tmp/ev-o1.uplc"` (MAIN: `"test/golden/sourcemaps/evaluate_range_test/evaluate_range_test.uplc"`),
   introduced by the allowed FIX1 re-pin `6edc690c4`. `test/backend/test_cps_producer_seams.ml:187` compares the
   map through `map_without_file`, so the gate is unaffected; it is a cosmetic provenance regression in a protected
   file. Suggest restoring the repository path on the next authorised touch of that pair (no further re-pin is
   needed for correctness).
2. Coverage note, not a defect: for the four non-CABOL languages the public `compile` route of the FC00/FC04
   portfolio examples produces byte-identical UPLC on MAIN and HEAD at default and -O1 (the D2 sites are not
   reached by those programs). The D2 behaviour of PasCard, AdaBasic, Karda and CardaLog was therefore exercised
   on the locked FC01 fixtures (`test/family/locked_fc01/family_vesting_claim.*`) and on purpose-cast programs
   written for this review (listed below), where HEAD default output does differ from MAIN.
3. Karda has no typed non-spending validator spelling (only `PlutusV3.spendingValidator`), so a Karda
   "unused ScriptInfo payload" program for minting/rewarding could not be written; Karda coverage is the locked
   FC01 spending fixture (TxOutRef, datum, signatories, interval; 180 mutations) and FC04 (payload used).

## 1. Round-1 reproduction (shipped minting theorem test)

`test/contracts/blaster_mint_policy_asset_theorem_test.cabol` (body `ACCEPT`, payload unread), compiled on both
builds at default and `-O 1`, evaluated against the round-1 context with ScriptInfo field 0 varied
(`harness: P/probe.py`, results `P/artifacts/mint-shipped/results.json`):

| ScriptInfo | MAIN default | MAIN O1 | HEAD default | HEAD O1 |
|---|---|---|---|---|
| `Constr 0 [B #7070…70]` (control) | OK `(con unit ())` | OK | OK | OK |
| `Constr 0 [I 0]` | error term | error term | **fault** `unBData … expected B (bytestring), got major type 0` | error term |
| `Constr 0 [Map []]` | error term | error term | fault `expected B, got major type 5 (map)` | error term |
| `Constr 0 [List []]` | error term | error term | fault `expected B, got major type 4 (array)` | error term |
| `Constr 0 [Constr 0 []]` | error term | error term | fault `expected B, got major type 6 (tagged)` | error term |
| `I 0` (not Constr) / tag 1 / arity 2 | error term | error term | error term | error term |

Round-1's defect (HEAD default accepted `Constr 0 [I 0]` with `(con unit ())`) is fixed: default now faults in the
forced `unBData`, -O1 keeps the named S-02A check. Sizes: MAIN default 12667 B, HEAD default 4976 B, MAIN O1 42653 B,
HEAD O1 41107 B. The new cell `test/test_v3_preamble.ml` (`test_v3_minting_currency_kind_forced`, commit `701b3ddce`)
locks exactly this: default must end in `Failure "unBData: expected B Data"` for I/Map/List/Constr, O1 in the error
term.

## 2. Structural rule per language (helpers read at HEAD)

Shared backstops: `src/cps/optimize.ml:1089 cps_may_fail` returns true for every `TPrimApp`, so CPS rule 2B/2D never
drop or move a failing argument; `src/uplc/optimize.ml:447 eliminate_dead_bindings` keeps an unused binding unless
`Totality.asked "deadbind"` proves it total, and `src/uplc/builtin_domain.ml:14 may_fail` lists
unConstrData/unMapData/unListData/unIData/unBData/headList/tailList; `src/uplc/cse.ml:127` re-exports the same
table; `src/uplc/share_post_factor.ml:17-31` only abstracts strict-headed occurrences into a lambda called at the
same site (never under Delay/Lambda), preserving failure order. So a discarded forced unwrap survives every later pass.

- **CABOL** `src/cps/transform_v3_helpers.ml:169 unwrap_of_kind`, `:188 require_kind`: the `~unwraps:true && drop_guards`
  branch now binds `unwrap_of_kind kind` to a fresh `v3_fault_unwrap` before `body` instead of returning `body`; the
  caller flag is no longer trusted. Every other `drop_guards` site (`:58/:101` arity walks → head/tail fault; `:213`
  expect_constr_exact → unConstrData; `:347`; `:450` expect_bytes28 → unBData+length; `:500`/`:532` → unListData;
  `:777` → forced unBData/unIData; `:982` → unConstrData), `transform.ml:9328` (`require_kind` only around a following
  `PUnConstrData`) and `transform_si_walker.ml:280` (`opened` starts with `PUnConstrData`) all keep a faulting builtin
  on the drop path. Minting arm `transform.ml:9476` still passes `~unwraps:true`; the helper supplies the unBData.
  Round-3 CABOL source change is confined to that drop branch (diff `7739d1433..701b3ddce -- src/cps`), i.e. inert
  at -O0/-O1.
- **PasCard** `src/pascard/ep_decode.ml:276 provide_unwrapped`, `:299 expect_data_tag`: both the named path and the
  `guard_dropped` (fault-guards off or `d2_on`) path go through `provide_unwrapped`, which binds the matching unwrap
  (`TLetCont … TPrimApp (op, [d], k')`) and passes it to `k`; all 16 `~unwraps:true` call sites consume the provided
  value (one faulting operation per site).
- **AdaBasic** `src/adabasic/basic_ctx_decode.ml:65 skips_kind`, `:72 with_unwrapped`: `unwrap ()` is emitted on both
  branches; the probe only wraps it. `:383` (reference kind) is followed by `with_unconstr`; `:484 kind` drop leaves
  the `PUnBData`/`PUnListData` it guarded (`:521-523`). Pre-existing on MAIN: no probe on an unused ScriptInfo payload
  (see 3).
- **Karda** `src/karda/locked_emit.ml:207 expect_data_kind` and `:976 expect_tag_strict` bind `unwrap_of_want want` to the
  caller-supplied `unwrapped` on both paths (`emit ()`); `:633/:693` else-branches emit `PUnBData`/`PUnListData`
  directly; `:1074` non-ledger int drop emits a bare `PUnIData`; forced shapes use the always-probed `expect_tag_keep`.
  `9fb168d98` only builds each arm's term once (fresh numbering), no semantic change.
- **CardaLog** `src/cardalog/locked_lower_common.ml:417 forced_unwrap_op`, `:432 expect_data_tag`: with `~fault:true`
  the drop path is `with_prim … (forced_unwrap_op want) [scrutinee] k` and the named path wraps the same `with_prim`;
  every `~fault:true` caller (`locked_lower.ml:59/104/556`, `locked_lower_common.ml:518/705/707/853`) consumes the
  provided value. `purpose_shape_gate.ml:234` drop → bare `PUnConstrData`; `:276` → head/tail chain; the end surplus
  null test and `expect_kind` field probes stay. Drops fire only at Bool terminal points (`terminal_bool`).

### Runtime probes (harness `P/family.py`, artifacts `P/artifacts/<case>/{main,head}-{default,O1}.uplc`, `mutations.json`)

Every node of a ledger-shaped V3 ScriptContext (TxInfo with 16 fields, redeemer, ScriptInfo) to depth 8 was replaced,
one at a time, by each other Data kind (`I 0`, `B #`, `List []`, `Map []`, `Constr 0 []`), and every Constr node also
got tag+1, one field dropped, one field added. 31 programs, 5475 mutations, 21 900 pluc runs; all 31 base controls
accept on all four builds.

| Program(s) | lang | purpose | main/head default bytes |
|---|---|---|---|
| shipped mint theorem test, FC00, FC04, locked FC01, review REWARDING/CERTIFYING/PROPOSING/VOTING (`P/src/cabol-unused-*.cabol`, body ACCEPT) | CABOL | all six | differ |
| FC00, FC04, locked FC01, `P/src/pascard-unused-{Minting,Rewarding,Certifying,Proposing}.pascard` (`Si := ctx.ScriptInfo as PlutusV3.<P>Script; accept`) | PasCard | 5 purposes | FC00/FC04 identical; others differ |
| FC00, FC04, locked FC01, `P/src/adabasic-unused-{MINTING,REWARDING,CERTIFYING}.abas` (`WITH CTX.SCRIPT AS <P> ACCEPT END WITH`) | AdaBasic | 4 purposes | FC00/FC04/unused identical; FC01 differs |
| FC00, FC04, locked FC01 | Karda | spending, minting | FC00/FC04 identical; FC01 differs |
| FC00, locked FC01, `P/src/cardalog-unused-{minting,rewarding,certifying,voting,proposing}.clog` (`main(script_context(_Tx,_R,<head>)).`) | CardaLog | 6 purposes | FC00 identical; others differ |

Aggregate (all 31 cases, both levels): main-error/head-success cells **0**; main-success/head-error cells 0;
O1 verdict or reject-kind differences 0 (non-CABOL O1 outputs are byte-identical to MAIN; CABOL O1 differs only by
round-1 deletions, see 4). Default-level shifts are exclusively named-check → evaluator fault: 444 `unXData`
faults plus 16 `headList`/`tailList: empty list` faults (CABOL TxInfo/field short lists, the D2-permitted
arity-walk drop). Examples: PasCard `pascard-unused-mint` ScriptInfo field 0 as I/List/Map/Constr: MAIN default
error term → HEAD default fault, O1 error term on both; Karda locked FC01 non-Constr TxOutRef: fault at default,
named at O1 (matches the lane's re-pinned `test_karda_txoutref_strict.ml`).

## 3. AdaBasic unused payload (pre-existing)

`P/src/adabasic-unused-MINTING.abas` compiles byte-identically on MAIN and HEAD (940 B default, 3233 B O1). With
ScriptInfo `Constr 0 [I 0]`, `[Map []]`, `[List []]`, `[Constr 0 []]` both builds return `(con unit ())` at default
and at -O1; tag (`Constr 2 […]`, `Constr 1 […]`), arity and a non-Constr ScriptInfo (`I 0`) reject with the error
term on both. The same holds for the REWARDING and CERTIFYING variants (payload fields 0/1 of any kind accepted on
both builds at both levels). Confirmed identical on MAIN and HEAD, so not introduced by lane 57; the author's
statement is accurate. (Disclosure only — whether an unread payload must be kind-checked is a product decision outside
this lane.)

## 4. O1

- Non-CABOL: every compiled O1 artifact (15 programs) is byte-identical between MAIN and HEAD.
- CABOL: normalized token diff (identifiers alpha-ignored) of MAIN O1 vs HEAD O1 for 8 programs shows **no added
  tokens**; removed tokens are exactly the round-1 FIX1 probe (`chooseData`, `equalsInteger`, `ifThenElse`, `error`,
  constants) and/or the FIX2 round-trip equality (`unBData`/`bData`/`equalsData` or `iData`/`equalsData`). In the
  minting arm the O1 `chooseData` kind probe remains (cabol-fc04: 4 probes on both builds), so FIX2's removed
  `unBData` is covered by the named check at O1. VOTING is byte-identical.
- Protected pair: `git log fda5feb4a..d46b414dd -- test/golden/sourcemaps/evaluate_range_test/` touches the compact
  `.uplc`/`.uplc.map` only in `6edc690c4` (FIX1) and the merge; `7f5876029` touched only the `.golden` siblings.
  `.uplc`: MAIN 16856 B → lane 16003 B, 1 line changed; normalized tokens 3356 → 3257, added = {} ,
  removed = one chooseData probe block (`lam`×8, `force`×3, `builtin`×3, `chooseData`, `equalsInteger`, `ifThenElse`,
  `delay`×2, `error`, 7 integer constants). Deletion-only. `.uplc.map`: 3 lines (`file`, `names`, `mappings`).
  Fresh HEAD compile `cabol compile evaluate_range_test.cabol -O 1 --compact --source-map` equals the lane's pinned
  `.uplc` byte-for-byte and the pinned map minus `file`; fresh MAIN compile equals MAIN's pin likewise.

## Verdict

ACCEPT. Round-1's blocking defect is closed by construction (helpers own the forced unwrap) and by evidence (no
input in 21 900 evaluations turns a MAIN rejection into a HEAD acceptance; O1 unchanged except round-1 deletions).
The two nonblocking notes are a cosmetic `file` field in the protected map and coverage disclosures. Sampling is
bounded (single-node mutations, depth 8, 31 programs), not exhaustive.
