# REVISE — HEAD 4b50dd5c9 — Reviewer: gpt-6.1-sol (Codex)

**BLOCKING B3: USAGE-first array decoding changes existing programs outside the datum boundary.** `src/cps/transform_expr.ml:2199-2218` applies `elem_kind_of_decl` (`src/cps/transform_v3_helpers.ml:448-456`) to every array reference, including WORKING-STORAGE and fully untagged LINKAGE. MAIN selects the unwrap from PIC; HEAD gives USAGE precedence. This changes accepting programs into evaluator faults. The changed decision also reaches MOVE, CONSTR-DATA and comparison classification (`transform_expr.ml:7744-7761`).

All cases below compile successfully on both binaries, at default and `-O 1`. MAIN evaluates to `(program 1.1.0 (con unit ()))`, rc=0; HEAD faults, rc=6.

| Probe in R | Declaration/input and consumed operation | HEAD output |
|---|---|---|
| `ws-x-int.cabol` | WS `PIC X(3) USAGE INTEGER OCCURS 2 TIMES VALUE "abc"`; `FUNCTION EQUALS-BYTES(TBL(2), "abc")` | `Type mismatch: unIData((B #616263))` |
| `ws-x-int-move.cabol` | Same WS table; `MOVE TBL(2) TO RES`, then compare RES with `"abc"` | Same `unIData` fault |
| `lk-x-int.cabol` | Untagged LINKAGE `PIC X(3) USAGE INTEGER`; datum `Constr 0 [List [B #616263, B #616263]]` | Same `unIData` fault |
| `lk-9-bytes.cabol` | Untagged LINKAGE `PIC 9 USAGE BYTE-STRING`; datum `Constr 0 [List [I 7, I 7]]`; `FUNCTION EQ-INTEGER(TBL(2), 7)` | `Type mismatch: unBData((I 7))` |
| `lk-9-bytes-constr.cabol` | Same numeric table plus an empty fields list; `FUNCTION CONSTR-DATA(TBL(2), LK-FIELDS)` must build `Constr 7 []` | Same `unBData` fault |
| `lk-x-range.cabol` | Untagged LINKAGE `PIC X(3) USAGE POSIX-TIME-RANGE`; bytes table and EQUALS-BYTES as above | `unIData((B #616263))` fault |

The RANGE helper's claim that untagged reads retain their legacy unwrap is therefore false for PIC X/A. Preserve the established PIC/legacy decoding outside the checked datum path while repairing gate/reader agreement inside it. A global precedence change violates this review's explicit compatibility requirement.

**NONBLOCKING — N2 remains incomplete for PIC-only subordinate fields.** `src/cps/transform_v3_helpers.ml:626-631` excludes scalar PIC-only children from group checks. The original group declaration already contains `20 GA PIC X(28).` beneath `G OCCURS 2 TIMES`. `group-ga.cabol` reads `FUNCTION EQUALS-BYTES(GA(2), "b")`:

- Valid `Constr 0 [List [Constr 0 [B #61, I 5], Constr 0 [B #62, I 7]]]` ACCEPTs.
- Replacing the second GA with `I 7` faults: `Type mismatch: unBData((I 7)) failed: expected B (bytestring), got major type 0 (integer)`.
- Replacing only the unused first GA with `I 7` still ACCEPTs.

These results hold on HEAD and MAIN, at default, O1, ledger-context off and fault-guards off. `group-pic.cabol` also demonstrates the corresponding PIC 9 child gap. This is pre-existing and retains round 1's NONBLOCKING classification, but N2 cannot be described as fully closed. Evidence: `group_pic.py`, `group_pic.jsonl`, `group-ga-*.log`.

**Round-1 reproductions.** Reran `probe.py`, `followup.py` and `finish.py` with only their output directory and frozen compiler paths adapted: 492, 180 and 87 JSON rows, all runners rc=0. B1's BYTE-STRING table now ACCEPTs its correct bytes and rejects every original malformed vector in the error term. B2's unread, untagged RANGE table compiles to byte-identical MAIN/HEAD UPLC and ACCEPTs at both levels (`range_verify.jsonl`). N1's PIC-only and implicit-integer tables, N2's original constructor/typed-child/arity vectors, and N3's ordinary/tagged nested-table vectors now ACCEPT valid values and reject malformed values with `Encountered error term`, at default and O1. The PIC-only group-child case above remains uncovered. The separate raw-arithmetic `two` probe still faults; the corrected `two-native` value probe ACCEPTs. All 30 spot-check compilation pairs remain byte-identical.

**Nested groups without static OCCURS.** The new checks match the four named programs' own declarations and banners: CU-094 requires Address TAG 0 with two fields, its payment credential TAG 0 with one PAYMENT-KEY-HASH child, and an opaque stake child; CU-105/CU-234 require VENDOR TAG 0 with exactly two opaque children; CU-127 requires ORDER TAG 0 with its four declared fields. The new checks leave those opaque children opaque.

Fresh accepting-policy probes supply the seller/owner/creator signature and Close/Unlist/Cancel redeemer. Every well-formed case ACCEPTs on MAIN and HEAD at default and O1. Removing a nested field gives HEAD's error term in all four; MAIN faults for CU-094 and ACCEPTs the malformed CU-105/CU-234/CU-127 records. Ledger-context off preserves HEAD's checks, and fault-guards off preserves these arity rejections. Evidence: `corpus.py`, `corpus.jsonl`, `CU-*-valid.arg`, `CU-*-bad.arg`.

The supplied `T/occurs/r2/vectors.py:35-54` puts an extra `Constr 0 [spending_ref, datum]` inside the datum passed to `ctx`; its all-reject “valid” cells do not establish these accepting paths. My corpus runner removes that wrapper and supplies the required policy inputs. I inspected the other three newly changed corpus declarations; their checks follow their nested TAG/field declarations, but I did not independently establish accepting transactions for CU-103/118/132.

**Check classes and tests.** Rulings 17-20 hold for the repaired original vectors: ledger-context off retains datum rejections; fault-guards off changes kind failures to builtin faults, while count/tag failures remain error terms. Additional O1 profiles cover each switch and both together (`final_checks.jsonl`); no original malformed vector becomes ACCEPT. The existing N2 hole is unchanged by the switches. `git diff d70c5959e..4b50dd5c9 -- test/` only adds 381 lines; no assertion is weakened. The diff touches only the three CPS files and the lane test file, so every requested protected path is unchanged. `git diff --check d70c5959e..4b50dd5c9` passes. No repository edits, builds or independent full-suite rerun.

Here T is the takeover directory in the request and R is `T/codex/eq/occurs-probes/r2g`. Verified frozen HEAD md5 `d3e63bbf0b8337b256294a363db74306`; MAIN `main-c456346e3/cabol.exe` md5 `60e1b28137c6bdf405e25921385e8ca5`. Only the specified fixed pluc was used. Reproduction commands (all completed, rc=0):

```sh
"$T/bin/heavy.sh" l52-review-r2g-runners timeout 1800 python3 -u "$R/runners.py"
"$T/bin/heavy.sh" l52-review-r2g-extras timeout 1800 python3 -u "$R/extras.py"
"$T/bin/heavy.sh" l52-review-r2g-nested-values timeout 1800 python3 -u "$R/extras2.py"
"$T/bin/heavy.sh" l52-review-r2g-classes timeout 600 python3 -u "$R/final_checks.py"
"$T/bin/heavy.sh" l52-review-r2g-range timeout 60 python3 -u "$R/range_verify.py"
```

Per-command compile/evaluator outputs and JSON summaries are retained in R. One initial supplemental RANGE evaluation had a filename typo; the corrected `range_verify.jsonl` contains two completed ACCEPT evaluations. No review processes remain running.
