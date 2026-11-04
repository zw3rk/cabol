# REVISE — HEAD d03614e17 — Reviewer: gpt-6.1-sol (Codex)

The CU-032/CU-144/CU-061 fix works on the reported vectors, and the List wire shape is established. Two findings block acceptance: the new BYTE-STRING table gate admits values its reader cannot consume, and the new RANGE refusal changes compilation outside DATA TAG datum groups. The broader claim that every static OCCURS datum item receives total shape validation is also untrue; the remaining gaps below reproduce on MAIN and are NONBLOCKING under the review rules.

Reviewed `git diff 3b46a4858..d03614e17`. Frozen HEAD md5 verified: `12f27de3349a0152a59cbeb20ebc0d99`; MAIN: `60e1b28137c6bdf405e25921385e8ca5`. Only the specified fixed pluc was used. Here `T` is the takeover directory from the request, `R=$T/codex/eq/occurs-probes/r1g`, `H=$T/cost-run/l52-d03614e17/cabol.exe`, `M=$T/cost-run/main-3b46a4858/cabol.exe`, and `P=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.

**BLOCKING B1 — BYTE-STRING gate and indexed reader disagree without PIC.** `src/cps/transform_v3_helpers.ml:470` checks bytes, but `src/cps/transform_expr.ml:2116` chooses `unIData` for an array element without PIC. In `bytes.cabol`, the optional TAG-0 datum contains `04 TBL USAGE BYTE-STRING OCCURS 2 TIMES INDEXED BY TI.` and an integer PAD. The policy compares `FUNCTION EQUALS-BYTES(TBL(1), "abc")`. Datum `Constr 0 [List [B #616263, B #616263], I 0]` passes the new gate and faults:

```sh
export TMPDIR="$R"
"$T/bin/heavy.sh" l52-b1 timeout 45 "$H" compile "$R/bytes.cabol" -o "$R/bytes-head-default.uplc"
"$T/bin/heavy.sh" l52-b1-eval "$P" --timeout 15 "$R/bytes-head-default.uplc" --arg "$(cat "$R/bytes-valid.arg")"
# compile rc=0; evaluator rc=6:
# Type mismatch: unIData((B #616263)) failed: expected I (integer), got major type 2 (bytestring)
```

Same result at `-O 1`, with `--unchecked=ledger-context`, and with `--unchecked=fault-guards`. Adding `PIC X(3)` makes the valid datum ACCEPT at both levels (`bytes-pic` probes). MAIN rejects the List at its old scalar gate; HEAD newly reaches this incompatible decode. The PIC fallback itself predates this lane, but the added BYTE-STRING branch does not deliver the promised gate/reader agreement. Align the supported declaration's decode and check, or provide a located refusal for an unsupported combination; do not emit a valid-shape evaluator fault. Evidence: `probe.jsonl`, `bytes-head-*-valid.log`, `followup.jsonl`.

**BLOCKING B2 — RANGE scan rejects working programs outside the changed boundary.** `src/cps/transform_v3_helpers.ml:715-728`, called from `src/cps/transform.ml:8689`, recursively scans every LINKAGE record without restricting the refusal to DATA TAG datum checks. `range-untagged.cabol` declares an untagged `03 D.` with `04 R-TBL USAGE POSIX-TIME-RANGE OCCURS 2 TIMES.`; its procedure simply ACCEPTs and never indexes R-TBL.

```sh
"$T/bin/heavy.sh" l52-b2-main timeout 45 "$M" compile "$R/range-untagged.cabol" -o "$R/range-untagged-main-default.uplc"
# rc=0; fixed-pluc evaluation rc=0: (program 1.1.0 (con unit ()))
"$T/bin/heavy.sh" l52-b2-head timeout 45 "$H" compile "$R/range-untagged.cabol" -o "$R/range-untagged-head-default.uplc"
# rc=1: range-untagged.cabol:41:20: OCCURS item R-TBL declares USAGE POSIX-TIME-RANGE:
# an interval table has no datum-boundary check and an indexed read would fault; ...
```

Identical compile regression at `-O 1`; MAIN's O1 output also ACCEPTs. This violates the requested preservation of untagged/outside-boundary LINKAGE tables. Restrict the new refusal to the unsupported boundary path. Evidence: `probe.jsonl`, `range-untagged-*-compile.log`, `finish.jsonl`.

**Wire authority — confirmed.** CU-032 lines 102-104 describe two fields, owner entries then required count; CU-144 has the same positional description. CU-061's banner explicitly identifies field 0 as the signer list. `sections/cabol.md:1930` states “every array is a `List Data`”; `ast.mli:199-200` documents the DYNAMIC list convention; CBL-09 (`STYLE-GUIDE.md:539`) establishes positional children and a DYNAMIC table as one child. Most decisively, `test/reg_CBL_data_array_builtin_args.ml:476` already supplies `Constr 0 [List [B #647374, B #647374]]` for static `OCCURS 2 TIMES`. One field containing a Data List follows existing wire practice. Exactly n slots follows static OCCURS n, rather than DYNAMIC; no new public encoding was invented.

**Gate/reader coverage and NONBLOCKING backlog.** At default and O1, INTEGER and POSIX-TIME tables ACCEPT their correct selected values and reject wrong kinds, short/long lists, scalar fields and missing fields with `Encountered error term`. BYTE-STRING with PIC X works. `two-native.cabol` combines two tables, INDEXED BY, a variable subscript, a constant subscript and PERFORM VARYING: valid values ACCEPT; a short second table reaches the error term. Group and PIC-only valid inputs ACCEPT. These successes do not establish total decoding for every shape:

- **N1, pre-existing PIC-only/implicit-integer element gaps:** `transform_v3_helpers.ml:482-484` checks only table kind/count for declared_type=None. `picx.cabol`, datum `Constr 0 [List [I 7, B #616263], I 0]`, faults in `unBData`; replacing the unused second element with I 7 instead ACCEPTs. `untyped.cabol` similarly faults on a consumed B through the documented missing-PIC integer fallback. MAIN has the same outcomes. Default and O1 logs are in `probe.jsonl`.
- **N2, pre-existing group-element gaps:** the same no-op element checker validates neither group constructors nor subordinate fields. `group.cabol` reads GB(2). `Constr 0 [List [Constr 0 [B #61, I 5], I 7]]` faults in `unConstrData`; an integer-typed GB supplied as B faults in `unIData`; a missing GB gives `Evaluation error: headList: empty list`. An invalid unused first group element ACCEPTs. All reproduce on MAIN at both levels. Evidence: `group-*-bad-element.log`, `*-bad-field.log`, `*-missing-child.log`, `*-bad-unused.log`.
- **N3, pre-existing nested-table gap:** `validate_exact_typed` (`transform_v3_helpers.ml:596-617`) checks immediate children without recursing into ordinary groups. In `nested.cabol` and `nestedtag.cabol`, TBL OCCURS 2 is under NEST and the policy reads TBL(2). `Constr 0 [Constr 0 [List [I 5, I 7, I 9]]]` ACCEPTs despite the long table; a short table faults in headList; a scalar faults in unListData. HEAD and MAIN are byte-identical for these sources at both levels. These need backlog work, rather than a claim of complete nested shape checking.

**Check classes — correct on the repaired optional datum path.** Rulings 17-20 keep user-chosen Data checks under ledger-context suppression, while fault-guards may replace an explicit guard with the failing builtin. CU-032's nine vectors were rerun at both levels with ledger-context, fault-guards, and both off. Ledger-context preserves all datum rejections as error terms. Fault-guards preserves verdicts: scalar-table and integer-element inputs become builtin faults; short/long lists, missing count and flat layout still reach error terms. Integer/POSIX-TIME probes agree. No flag makes an invalid checked-table shape ACCEPT. This does not repair N1-N3.

**Values — reproduced using fresh frozen-binary compilation.** Each CU-032/CU-144 result below holds at default and O1:

| Input | MAIN | HEAD |
|---|---|---|
| Correct five-slot List, 1-of-1 signed | error term | ACCEPT, unit |
| Correct List, threshold 2, 2-of-3 signed | error term | ACCEPT, unit |
| Threshold unmet | error term | error term |
| Four/six elements; integer element | error term | error term |
| Missing required count; flat scalar layout | error term | error term |
| Single scalar owner field | unListData fault | error term |

`followup.jsonl` contains all 72 evaluations. CU-061's five-field datum ACCEPTs on HEAD and rejects at MAIN's gate; threshold 5 with one signer rejects in HEAD's policy. Additional Sign, Update and Remove redeemers ACCEPT at both levels; an unknown constructor rejects. Those legs call the source's own signer-count/threshold paragraphs (`CU-061…cabol:164-229`). The banner explicitly records its missing continuation/token/value policies; this lane does not implement or alter those legs. FC03 ACCEPT/reject vectors and emitted bytes remain identical to MAIN at both levels.

**Regression survey and tests.** The author's survey has exactly the same 765 unique paths as the tracked inventory after exclusions. Its three substantive changes are CU-032/061/144; the additional CU-132 row records MAIN timeouts, not a semantic difference. Retained default CU-132 artifacts are identical (2,383,855 bytes, md5 `dfca2451329acc094484925671fdb019`). Fresh HEAD O1 produces 49,221,490 bytes, md5 `4610716f22420bc8174946467e321f8a`, matching the retained MAIN O1 artifact. Fresh MAIN O1 timed out at 120 seconds, so that side relies on retained author evidence; the timeout does not establish a root cause. Results are in `cu132.jsonl`.

Independent 15-file spot-check: all 30 level pairs compile rc=0 and have identical complete UPLC hashes. Files: FC03 CABOL; `test/contracts/{array_assign_dynamic_test,simple_array,array_assign_test,search_test,search_all_test,length_of_test,inspect_all_test,string_unstring_test,validate_signature_test,vesting}.cabol`; CU-017/026/139/148. Separate DYNAMIC datum, fully untagged LINKAGE table and WORKING-STORAGE table probes preserve bytes and ACCEPT values at both levels (`finish.jsonl`, `followup.jsonl`). The survey does not cover B2's new untracked counterexample.

The test diff adds 19 cells and Dune registration; no existing assertion is removed or weakened. Reject helpers require the error term and exclude type-mismatch output. Coverage misses B1 and N1-N3's discriminating elements/nesting. No OUnit/build/full-suite rerun was performed under the read-only review instruction. `git diff --check` passes. The diff of all requested protected paths is empty, including evaluate_range_test UPLC/maps.

Reproduction runners: `heavy.sh l52-review-r1g timeout 600 python3 -u "$R/probe.py"`, then the analogous `followup.py` (600 seconds), `finish.py` (300 seconds), and `cu132.py` (260 seconds). Each sets TMPDIR to R; per-command outputs and JSON summaries remain there. Only completed, parsed evaluations cited above count as evidence. No repository edits, builds or commits; no background processes left running.
