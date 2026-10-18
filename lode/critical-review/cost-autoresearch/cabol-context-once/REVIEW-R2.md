verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)
author: muse
experiment: cabol-context-once, round 2 (narrow)
reviewed HEAD: 49017fbcbd800020a4f868cf308ecbd1aeef082a
fix/test comparison: 6b779eaa5 -> 49017fbcb
whole-experiment comparison: a50423328 -> 49017fbcb -- src
review date: 2026-10-18

F1a — Blocking: the scan records surface destinations, missing actual lowered writes.
Locations: `src/cps/transform.ml:6889`, `:6891`, `:6934`, `:6963`;
`src/cps/transform_v3_helpers.ml:668`.

The original raw-Data MOVE is fixed, but `txinfo_root_write_targets` does not
prove that the current binding is still the entry TxInfo. Three existing mutation
paths write names absent from its result:

- SEARCH without VARYING, including SEARCH ALL, binds `table_name ^ "_IDX"`
  (`transform.ml:2586`, `:2609`). The scan records only an explicit VARYING
  identifier. The index's `local_overrides` entry applies inside SEARCH;
  the following statement is transformed in the original context, while sequence
  splicing puts it beneath the generated integer binding.
- MOVE CORRESPONDING writes `qualified_field_name dest_record dest_name`,
  i.e. `<record>_q_<field>` (`transform.ml:5040`, `:5042`), rather than the
  destination group that the scan records. These are legal source identifiers;
  the lexer preserves their spelling, including lowercase `q` and underscores.
- MOVE through a REDEFINES item can write its base (`transform.ml:2066`;
  `transform_expr.ml:2234`, `:2263`). The scan records only the overlay/leaf.
  The reproducer uses an accepted group overlay whose second digit has
  offset 1 over a one-digit base: `p = q = 0`, so this path directly binds the
  base to the numeric result. No earlier arithmetic fault masks the stale read.

All the following public sources compile successfully with both supplied
compilers. Each has an entry TxInfo range [1000,2000), EXPIRY 3000, followed by
`VALIDATE TIME-RANGE IS BEFORE EXPIRY. ACCEPT.`. The baseline decodes the current
binding at the read. The experiment reuses the entry field list and accepts.

| Probe | Actual replacement of TxInfo root | Baseline | Fixed experiment | Pairs |
|---|---|---|---|---:|
| search-root.cabol | implicit NUMS_IDX = native integer 1 | reject/evaluator | accept | 4 |
| search-all-root.cabol | implicit NUMS_IDX = native integer 1 | reject/evaluator | accept | 4 |
| move-corresponding-root.cabol | generated DST_q_F = native integer 0 | reject/evaluator | accept | 4 |
| redefines-window-root.cabol | CORRUPT-DIGIT writes base TX-INFO = native integer 0 | reject/evaluator | accept | 4 |

Each four-pair set is checked/`--unchecked=ledger-context` x O0/O3. All 16 pairs
flip. The direct pinned-pluc baseline diagnostic is
`Type mismatch: Expected data constant` (exit 6); the experiment returns unit
(exit 0). These are runtime verdicts, not compiler/setup failures.

For SEARCH, the essential source is a WS `NUMS ... OCCURS 1 TIMES`, a first
context child `05 NUMS_IDX USAGE DATA.`, then:

```cobol
           SEARCH NUMS
               WHEN 1 = 1 CONTINUE
           END-SEARCH.
           VALIDATE TIME-RANGE IS BEFORE EXPIRY.
           ACCEPT.
```

SEARCH ALL has the same defect. MOVE CORRESPONDING uses WS groups SRC and DST,
each containing F, with first context child `05 DST_q_F USAGE DATA.` and
`MOVE CORRESPONDING SRC TO DST.`. The REDEFINES probe declares
`05 TX-INFO PIC 9 USAGE DATA.` and a fourth context sibling
`05 OVERLAY REDEFINES TX-INFO.` with PREFIX-DIGIT and CORRUPT-DIGIT children,
then `MOVE 0 TO CORRUPT-DIGIT.`. The complete accepted sources, compiler argv,
UPLC and evaluator arguments are retained in the probe directory.

F1b — Blocking: even a procedure with no writes can start with a rebound root.
Locations: `src/cps/transform.ml:5942`, `:6143`, `:7082`;
`src/common/linkage_role.ml:58`, `:83`; `src/cps/transform_v3_helpers.ml:668`.

The preamble binds the Spending datum after it decodes TxInfo. A declared datum
with the same name as the first context child shadows that child. The new flags
prove only that the field-list binder exists and the procedure has no recorded
write; they do not check these later preamble bindings. This accepted source has
no MOVE or other procedure assignment:

```cobol
       01 SCRIPT-CONTEXT.
          05 TX-INFO USAGE DATA.
          05 REDEEMER USAGE DATA.
          05 SCRIPT-INFO.
             10 TX-INFO USAGE DATA.
```

The body contains only the same VALIDATE and ACCEPT. The baseline reads the
current datum binding. The experiment reads the entry transaction instead.
`payload-root.cabol` and `payload-valid-values.json` demonstrate both removal
and introduction of explicit rejection, including entirely valid TxInfo values:

| Entry upper bound | Datum bound to TX-INFO | Baseline | Fixed experiment | Pairs |
|---:|---|---|---|---:|
| 2000 | Constr 0 [] | reject/evaluator | accept | 4 |
| 2000 | TxInfo with range [1000,4000) | reject/check | accept | 4 |
| 4000 | TxInfo with range [1000,2000) | accept | reject/check | 4 |

These 12 pairs cover the same four configurations. The first baseline diagnostic
is `Evaluation error: tailList: empty list`; valid-value rows preserve the
baseline check/accept distinction. Together F1a/F1b yield 28 verdict differences,
with zero compiler failures or evaluator-tool errors.

Required revision: conservatively disable sharing for actual lowered destinations,
including REDEFINES bases, MOVE CORRESPONDING qualified targets and implicit
SEARCH indices; also account for root/sharing-name shadowing by later preamble
bindings. Apply the proof to both `extract_txinfo_field_shared` and
`linkage_record_fields_term`. An unproved read must retain its original decode
location. Preserve the accepted source behavior; rejecting these sources would
change the public contract instead of fixing this optimization. Add the failing
value-level cells alongside the original regression tests.

F3 — Resolved in this candidate.

`v3_preamble_binds_txinfo_fields` defaults false and `txinfo_root_reassigned`
defaults true (`transform_context.ml:239`). Only CABOL's preamble-producing
program path enables the binder flag (`transform.ml:7082`, `:7107`). Both sharing
seams call the same predicate. Karda's synthetic value_view context and generic
callers retain the old decode; no generic `Any_purpose`/default-name inference
supplies binder evidence.

Fresh compilation found all 15 manifest Karda programs byte-identical to baseline.
The four round-1 routes (mint asset quantity, whole mint count, policy mint count,
lovelace paid to a pubkey) and native outputs-count control compile successfully
and accept at O0/O3 on both compilers: 10 matching pairs, with all 10 corresponding
UPLC artifacts byte-identical. No former KARD-E2706 free-variable error remains.

Manifest savings and locked behavior — preserved, within their exercised scope.

All 10 freshly emitted CABOL manifest artifacts equal the kept b3494b466/D
artifacts byte-for-byte. Twenty checked/unchecked CABOL artifacts also equal
round 1's reviewed outputs. For these immutable, non-colliding programs, source
review preserves the preamble/ScriptInfo/purpose/check ordering. Rechecking the
round-1 builtin traces against those exact artifacts finds only removed
`unConstrData`/`sndPair` calls; every removed call has an earlier retained call
with equal structural argument identity and sizes. Every other builtin remains
in order. This evidence does not extend to the F1 counterexamples above.

Fresh evaluation with the pinned pluc confirms the round-1 cost totals, with no
CPU or memory increase on any of the 12 accepting paths:

| CABOL program / seed | Baseline CPU | Fixed CPU | Memory delta |
|---|---:|---:|---:|
| fc00-cabol-ref / fc00_byte | 19,006,574 | 19,006,574 | 0 |
| fc01-cabol-ref / vesting_claim | 27,852,158 | 27,390,998 | -928 |
| fc02-cabol-ref / hello_constr | 23,614,207 | 23,383,627 | -464 |
| fc03-cabol-ref / cabol_multisig | 67,453,801 | 66,300,901 | -2,320 |
| fc04-cabol-ref / mint_cabol_auth | 30,719,858 | 29,980,118 | -1,692 |
| fc05-cabol-ref / vesting_claim | 28,633,760 | 28,172,600 | -928 |
| fc05-cabol-ref / vesting_at_deadline | 28,633,760 | 28,172,600 | -928 |
| fc06-cabol-ref / htlc_cabol_claim | 25,422,880 | 25,192,300 | -464 |
| fc06-cabol-ref / htlc_cabol_refund | 29,516,986 | 29,055,826 | -928 |
| fc07-cabol-ref / gift_locked | 22,919,381 | 22,688,801 | -464 |
| locked-fc01-cabol / vesting_claim | 49,323,223 | 49,323,223 | 0 |
| rewarding-cabol / reward_cabol | 17,569,013 | 17,569,013 | 0 |

This uses the existing round-1 instrumentation, recomputed attribution/subsequence
checks and fresh pluc costs. No tracer or alternative evaluator was executed in
round 2. The whole-program F1 sharing hypothesis remains false despite these
preserved manifest savings.

What was checked

- Read exactly `git diff 6b779eaa5 49017fbcb` (fix f3f345e3d plus its tests)
  and `git diff a50423328 49017fbcb -- src`, the round-1 dossier and author's
  report. Read the affected lowerers, preamble, context defaults, caller paths,
  condition-parent mapping and statement/paragraph sequencing. A same-identity
  read-only sub-review cross-checked mutation enumeration; all reported failures
  above were independently exercised through public compilers and fixed pluc.
- The original three rebinding cases now match baseline verdict AND rejection
  kind in all four configurations: 12/12 pairs. Malformed rebound faults,
  late rebound explicitly rejects, valid rebound accepts.
- Additional ordinary-path scan probes: 24 source shapes x four configurations,
  96/96 verdict/kind matches and 96/96 identical baseline/review Flat encodings.
  They cover raw/group MOVE; SET and 88-parent SET; COMPUTE and extra targets;
  ADD/SUBTRACT; CALL RETURNING; EVALUATE MATCHING binds; MOVE/ADD/SUBTRACT array
  destinations; paragraph/THRU writes; VARYING/UNTIL body writes and VARYING
  root; either IF branch; ordinary EVALUATE; size-error-handler continuation;
  and writes to v3txInfo/v3_txinfo_fields. Dead branches keep arithmetic/array
  operands from obscuring the read; accepted numeric declarations are used for
  numeric operations. O0 Flat equality also checks that the program-wide scan
  disabled sharing even for an untaken write. This passing subset does not
  establish completeness: F1a tests actual destinations missing from the scan.
- Fresh checked and unchecked standard matrices: 1,776 pairs per mode
  (1,304 CABOL plus 472 other locked-language rows), zero differences in either
  verdict or rejection kind. The 1,508 additional context probes also have zero
  differences. Both strict `guard.py compare` commands exit 0.
- All five checked locked fixtures remain one 118-row matrix: 48 accepts and
  70 explicit check rejections. `guard.py equal --reference locked-fc01-pascard`
  exits 0 for baseline and review. `equal --profile unchecked` also exits 0 for
  both. Raw unchecked cross-language equality is already false on baseline;
  its ledger-data differences are unchanged and are not claimed as full equality.
- Reviewed the four added OUnit assertions (`test_txinfo_rebound_sharing.ml`).
  Extracted their exact source strings, checked rebound source identity with
  the round-1 reproducer, and replayed their exact constructed contexts through
  public baseline/current UPLC at checked/unchecked x O0/O3: 16/16 current
  source/control cells meet the assertions. Replaying the preserved b3494b466
  rebound artifacts on those same inputs violates each of the three new
  rebinding assertions in all configurations (12 failures); the immutable
  control passes on current/baseline. The tests discriminate against the old
  defect, but do not cover F1a/F1b. No OUnit executable was run: all new runtime
  observations use the requested evaluator, and no build was allowed.

Evidence and reproduction

Probe root: [costexp-r2-cabol-r2-probes](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cabol-r2-probes).

Blocking results: [indirect-writes-accepting.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cabol-r2-probes/indirect-writes-accepting.json), [indirect-writes-raw.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cabol-r2-probes/indirect-writes-raw.json), [payload-valid-values.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cabol-r2-probes/payload-valid-values.json).

Original regressions and write sweep: [rebound-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cabol-r2-probes/rebound-results.json), [mutation-scan.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cabol-r2-probes/mutation-scan.json), [test-discrimination.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cabol-r2-probes/test-discrimination.json).

Scope/cost identity: [scope.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cabol-r2-probes/scope.json), [karda-scope-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cabol-r2-probes/karda-scope-results.json), [round1-artifact-equality.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cabol-r2-probes/round1-artifact-equality.json), [cost-dominance.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cabol-r2-probes/cost-dominance.json), [environment.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cabol-r2-probes/environment.json).

Matrices: [matrix-summary.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cabol-r2-probes/matrix-summary.json), [unchecked-summary.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cabol-r2-probes/unchecked-summary.json), [extra-probes.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cabol-r2-probes/extra-probes.json), [locked-equal.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cabol-r2-probes/locked-equal.json), [guard-commands.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cabol-r2-probes/guard-commands.json).

Set P to that absolute probe root. The exact replay commands are:

```sh
python3 -B "$P/indirect_writes.py"
python3 -B "$P/payload_valid_values.py"
python3 -B "$P/rebound_probe.py"
python3 -B "$P/mutation_scan.py"
python3 -B "$P/karda-scope-probe.py"
python3 -B "$P/review_driver.py" scope
python3 -B "$P/review_driver.py" matrices
python3 -B "$P/review_driver.py" extras
python3 -B "$P/cost_dominance.py"
python3 -B "$P/test_discrimination.py"
python3 -B "$P/guard_replay.py"
```

Probe drivers record observations; exit 0 does not assert compiler conformance.
Compiler commands and all evaluator arguments are recorded in their JSON.
All compiler/evaluator subprocesses are bounded. Every new evaluation used only
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc` by full path.
No dune, lake, build, source/test edit, commit, push or publication was performed.
Only this dossier and files in the authorized round-2 probe directory were written.
