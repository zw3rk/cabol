# REVISE — HEAD c9fffa090 — Reviewer: gpt-6.1-sol (Codex)

**BLOCKING B3 remainder: the new scope predicate includes unchecked DYNAMIC elements.** `src/cps/transform_v3_helpers.ml:1038-1042` treats `occurs = None` as an element-checked leaf without distinguishing `occurs_dynamic`. Consequently `src/cps/transform_expr.ml:2323-2325` selects USAGE-first decoding inside a tagged datum even when `check_declared` checks only the list container (`transform_v3_helpers.ml:634-636`). That is not the gate's element boundary.

Fresh probes put the following declaration under `03 D USAGE DATA TAG 0 OPTIONAL`, with no static OCCURS anywhere in the program. Each consumes `TBL(2)` through the indicated native function. All compile rc=0 at default and `-O 1`.

| Probe | Declaration; datum; operation | MAIN | HEAD |
|---|---|---|---|
| `dynamic-x-int` | `04 TBL PIC X(3) USAGE INTEGER OCCURS DYNAMIC.`; `Constr 0 [List [B #616263, B #616263]]`; `EQUALS-BYTES(TBL(2), "abc")` | ACCEPT, rc=0 | `Type mismatch: unIData((B #616263))`, rc=6 |
| `dynamic-9-bytes` | `04 TBL PIC 9 USAGE BYTE-STRING OCCURS DYNAMIC.`; `Constr 0 [List [I 7, I 7]]`; `EQ-INTEGER(TBL(2), 7)` | ACCEPT, rc=0 | `Type mismatch: unBData((I 7))`, rc=6 |
| `dynamic-bytes` | Same integer input/function, `USAGE BYTE-STRING OCCURS DYNAMIC` without PIC | ACCEPT, rc=0 | Same `unBData` fault, rc=6 |

The UPLC differs at both levels; for `dynamic-x-int` at default, MAIN md5 is `7b2d5bc80c3eb202609e25d17f922687`, HEAD is `4c5ca2e823aaf7ef0da3e021c4f6a06b`. R2 also faults: this is an unclosed part of B3, not a newly introduced R3 regression. Preserve the legacy element rule where the gate proves only a list container. Distinguish this from PAYMENT-KEY-HASH DYNAMIC, whose elements the gate does check. Do not silently broaden the public DYNAMIC contract to repair the reader.

Reproduction, completed rc=0; compiler/evaluator results are in `scope_dynamic.jsonl` and individual logs:

```sh
"$T/bin/heavy.sh" l52-review-r3g-dynamic timeout 120 python3 -u "$R/scope_dynamic.py"
```

**NONBLOCKING N4: shared PERFORM captures PIC-bearing tables as scalars (pre-existing).** `src/cps/transform_perform.ml:3185-3186`, `3310-3312`, and `3694-3708` classify a LINKAGE name with any PIC as a scalar capture and unwrap its entire Data list. A checked `TBL PIC 9 USAGE BYTE-STRING OCCURS 2 TIMES` with bytes passes the datum gate and ACCEPTs in a small performed paragraph. A helper containing 700 copies of that same element comparison, PERFORMed twice, reaches the default sharing threshold and faults before entering the helper:

```text
Type mismatch: unIData((List [B #616263, B #616263])) failed: expected I (integer), got major type 4 (array)
```

Both default and O1 compile rc=0 and evaluate rc=6, without a debug override. The `PIC X(3) USAGE INTEGER` twin similarly applies `unBData` to `List [I 7, I 7]`. The no-PIC BYTE-STRING twin ACCEPTs. A minimal two-call helper also reproduces with `CABOL_DEBUG_PERFORM_CALL_BUDGET=0`. R2 has the same capture fault; a PIC-only table reproduces it on MAIN too. Thus this is an existing paragraph-capture defect, not a blocker introduced by this diff, but in-path agreement does not hold for every paragraph route. Evidence: `shapes.jsonl`, `perform_large.jsonl`, `shapes_followup.jsonl`.

```sh
"$T/bin/heavy.sh" l52-review-r3g-perform-large timeout 300 python3 -u "$R/perform_large.py" > "$R/perform_large.jsonl"
```

**Original B3 cells pass.** All six requested probes (`ws-x-int`, `ws-x-int-move`, `lk-x-int`, `lk-9-bytes`, `lk-9-bytes-constr`, `lk-x-range`) ACCEPT on HEAD and MAIN at both levels, with byte-identical UPLC. Additional opaque TxInfo-descendant and MOVE CORRESPONDING table probes also ACCEPT with byte-identical UPLC. WORKING-STORAGE and LINKAGE REDEFINES probes compile byte-identically and retain their MAIN evaluator faults. A raw script-parameter list read likewise retains MAIN's bytes and fault; declaring static OCCURS on a script parameter is refused identically with PARSE-043. These fault/refusal cases establish compatibility, not working table support. The initial LINKAGE overlay used unrepresentable levels; the corrected level-family probe is `lk-redefines-valid-levels`.

**Original in-path results hold; N2 remainder is closed.** Reran `runners.py` (492 probe, 180 followup, 87 finish rows), `extras.py`, `extras2.py`, `final_checks.py`, and `range_verify.py`; every runner completed rc=0. B1 without PIC, N1, N3, ordinary/tagged nested groups, CU-032/144, and CU-061 retain their R2 value-level results at default/O1. CU-061 Sign/Update/Remove ACCEPT; its unsupported arm rejects. Nested CU-094/105/234/127 accepting and malformed vectors retain their R2 results. The 30 existing spot-check compilation pairs remain byte-identical. The old raw-arithmetic `two` and malformed legacy-wrapper probes retain their documented faults; the corrected `two-native` and `legacy-real` probes ACCEPT.

`group-ga` and `group-pic` now ACCEPT correct values and reject both bad consumed and bad unused PIC-only fields with `Encountered error term` at default/O1 and with ledger-context off. With fault-guards off, bad field kinds become builtin faults and unused malformed fields no longer ACCEPT. No original runtime verdict changed from R2 except the intended B3 and N2 repairs. This evidence does not cover up the fresh counterexample above.

**Tests and limits.** `git diff 5ec2a4c10..c9fffa090 -- test/` adds 238 lines only; no assertion is weakened. The complete diff touches only the three CPS files and `test/reg_CBL52_occurs_datum_list.ml`, so the requested protected paths are unchanged. `git diff --check 5ec2a4c10..c9fffa090` passes. No repository writes, build, full-suite rerun, or independent full tracked-source survey. Worktree remains clean.

Here T is the takeover directory in the request and R is `T/codex/eq/occurs-probes/r3g`. Frozen HEAD md5 verified as `d237f573f797d78b4db8d942e4159d9e`; R2 `d3e63bbf0b8337b256294a363db74306`; MAIN `60e1b28137c6bdf405e25921385e8ca5`. Only `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc` was used. All heavy jobs used `T/bin/heavy.sh`; all probe outputs and TMPDIR stayed in R. No review processes remain running.
