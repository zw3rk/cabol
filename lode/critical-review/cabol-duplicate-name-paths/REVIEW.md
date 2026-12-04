# Lane 40 (duplicate-name lowering paths) — independent review, round 1

Reviewer: Claude Fable 5.1 (substituting for gpt-6.1-sol by user decision).
Worktree /Users/angerman/Projects/zw3rk/cabol-dupfix, HEAD 28097b952, change = `git diff 6bc8f3e79..HEAD`.
HEAD exe built explicitly (`DUNE_CACHE=disabled dune build -j 1 src/cabol.exe`, no-op): md5 dfc16853891d065b668080873f5a91fb = HEADL. B3 = 837dc8b0..., B2 = 0ea5286b....
Evaluator: /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc. All probes at -O 1 and default; every value below is identical at both levels unless stated.
Probe dir: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/dupfix-probes/r1/ (= R below). Harness `R/rv.py` (B2/B3/HEAD x O1/default, pluc with the reviewer context; datum/redeemer sidecars), generators `R/gen.py gen2.py gen3.py`, logs `R/step1.log .. step4.log`, D1 survey `R/survey.py -> R/survey.log`, tests `R/tests.sh -> R/tests/SUMMARY.txt`, mutation `R/mut/`.

## Verdict: REVISE

All five R5 inputs and the three controller probes are fixed at value level, D1 differences are justified, no assertion was weakened, and the battery is green. Two wrong values remain inside the lane's own scope (P2 THRU as the sole loop-body statement; P6 skips a dataless 88 item), and the round-2 paragraph-marker splice changes published source maps of four tracked programs although the author reported them unchanged.

## BLOCKING

### B1. PERFORM p THRU q as the only statement of a loop body: the range's writes stay confined to the body — stale value or non-termination (P2 shape).
- src/cps/transform_perform.ml:1125-1130 (`transform_perform_stmt`, the no-rest dispatcher used for a single-statement body) -> `transform_perform_thru` (:576) -> `Utils.CpsPatterns.sequence` (src/cps/transform_utils.ml:364-373): for located markers the sequence is `TLet (ignore, m1, m2)` with the tail marker bare, i.e. no terminal VUnit; `extend_body_with_recurse` (:208-212) therefore wraps it in `TLet (body_result, <seq>, recursive_call)`; `marker_target` (:289-293) only sees `TVar`/`TLocated` RHSs, so the round-2 splice does not fire and the recursive call lands outside the paragraphs' rebindings. The same mechanism the author fixed for `PERFORM p` (4f9d5ff1c/28097b952), not fixed for THRU.
- Inputs (WS `01 N PIC 9 VALUE 0. 01 I PIC 9 VALUE 0.`):
  - `R/p2_thru_single_vary.cabol`: `PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2 PERFORM PA THRU PB END-PERFORM. GOBACK RETURNING N.` with `PB. ADD 2 TO N.` -> HEAD `(con integer 0)`, expected 4 (B3 0, B2 0). Control `R/p2_thru_vary_plus.cabol` (same body plus `CONTINUE`) -> HEAD 4.
  - `R/p2_thru_single_counter_head.cabol` / `_tail.cabol`: `PERFORM UNTIL I > 1 PERFORM PA THRU PB END-PERFORM.` with the counter `ADD 1 TO I` in PA (or PB) -> HEAD `Memory limit exceeded` (non-terminating) at O1 and default; control `R/p2_thru_plus_stmt.cabol` (body `PERFORM PA THRU PB CONTINUE`) -> HEAD 4. `R/p2_thru_single_until_n.cabol` (`UNTIL N > 3`, PB adds 2) -> HEAD `Memory limit exceeded`.
  - Contrast: the single-paragraph form is fixed: `R/p2_single_para_counter_vary.cabol` (`PERFORM PB` alone, VARYING) -> HEAD 4 (B3 0); `R/p2_counter_in_para.cabol` -> HEAD 3 (B3 memory limit).
- Command: `direnv exec $W python3 R/rv.py R/p2_thru_single_vary.cabol ...` (log `R/step4.log`).
- Pre-existing on B2/B3, but P2 names `PERFORM p THRU q` explicitly and the lane's own splice fix targets exactly this single-statement-body shape.

### B2. P6 leaf rule: a dataless item that carries only 88 conditions is real storage in CABOL but CORRESPONDING skips it silently (regression vs main before lane 39).
- src/cps/transform_expr.ml:4811-4840 (`corr_leaf_paths`): an item with no data subordinates is a leaf only when it has PIC/VALUE/USAGE/REDEFINES, "else []".
- Input `R/p6_dl_corr_ret.cabol` (WS `01 G. 05 A. 10 F. 88 ON-A VALUE "1". 01 H. 05 B. 10 F. 88 ON-B VALUE "1".`): `SET ON-A TO TRUE. MOVE CORRESPONDING A TO B. GOBACK RETURNING F OF H.` -> HEAD `(con bytestring #)` (empty, the initial value, nothing moved) = B3; B2 `(con integer 1)` (moved). Evidence that F is storage: `R/p6_dl_set_read_g.cabol` (`SET ON-A TO TRUE. GOBACK RETURNING F OF G.`) -> 1 on all three exes; `R/p6_dl_uniq_move_in.cabol` (`MOVE "1" TO F. GOBACK RETURNING F.`) -> `#31` on all three; the PIC sibling in the same pair moves (`R/p6_dl_corr_pic_sibling.cabol` -> 7).
- COBOL rule check for P6: condition names are never moved and never block a pair; an elementary item with 88s under it is paired. The author's rule is right for PIC/VALUE/USAGE-marked items (p6_value88_nopic 1, p6_bytes88 "ABC", p6_corr88_9to9 "007" on HEAD; B3 kept the stale 0/"XYZ"/"042"). It is wrong for the dataless 88-flag item above, which is elementary and writable. Fix: an item with no data subordinates is a leaf unconditionally.
- Backlog note (not this lane): the dataless flag's own representation is inconsistent (SET stores integer 1, MOVE stores bytes #31, on all exes).

## NONBLOCKING

### N1. Round-2 marker splice drops the call-site location in its no-terminal-unit branch: source maps of four tracked programs change with byte-identical UPLC (author reported "published maps byte-identical").
- src/cps/transform_perform.ml:316-330: the `has_terminal_unit body'` branch re-applies `marker_locs e`, the else branch emits `TLet (x, body', rest')` and loses the `TLocated` that B3 kept around the pasted body. The pasted paragraph then inherits the enclosing statement's location.
- Survey (`R/survey.log`, 792 tracked files x 2 levels, same output path for both exes): DIFF-MAP with identical UPLC: CU-103 (O1+default), CU-150 (O1+default), CU-153 (O1+default), CU-163 (O1). `python3 R/mapcmp.py examples/.../CU-103-....cabol $W` -> `O1 UPLC-SAME ... moved {(295,24)->(291,24): 161, (306,24)->(302,24): 145}`: the bodies pasted at `PERFORM CHECK-LP-MINT-PRESENT` (line 295/306) are now attributed to the preceding `IF` (291/302).
- Minimal reproducer `R/sm6d.cabol` (MAIN: `IF I > 5 REJECT ... END-IF. PERFORM Q. REJECT BECAUSE "X".`, Q = a VARYING loop followed by `IF R < 1 REJECT ... END-IF`): `python3 R/mapcmp.py sm6d.cabol` -> `O1 UPLC-SAME moved {(26,8)->(23,8): 8}`, default `{(26,8)->(23,8): 1}`. Q ending in the loop alone (sm6b) or the IF alone (sm6c) does not move.
- Fix: `TLet (x, rewrap (marker_locs e) body', rest')` in the else branch. Not value-affecting, so NONBLOCKING by the severity rule; recommended for this round because it is a lane-introduced regression in published artifacts and `make test-example-sourcemaps` does not cover these corpus files.

### N2. MATCHING binder whose name is declared twice with different kinds: first-match rule applied silently (P3-binders) — controller decision.
- be0de5489: `bind_map_decl` (transform_expr.ml:4953) and the pattern-bound read arms (:5494-5500, :6507-6517) use the FIRST declaration. B3 used "any map wins" for the bind and the last-match PIC for the read, so the two exes disagree in both orders: `R/p3_bind_pic_first.cabol` (G.M PIC 9(3), H.M MAP-OF; datum Constr 0 [Constr 0 [I 42]]) B3 fault `Expected bytestring constant` -> HEAD `#3034322d2d` ("042--"); `R/p3_bind_map_first.cabol` (declarations swapped) B3 `#3034322d2d` -> HEAD fault `Type mismatch: Expected bytestring constant`. HEAD is self-consistent (bind and read agree; `p3_bind_map_first_count` -> 2 where B3 faulted), but a binder with conflicting same-named declarations gets no diagnostic on either exe. Recommend a CBL-77-style refusal for binder names with conflicting declarations, or document first-match.

### N3. A loop inside a PERFORMed paragraph loses its writes for the rest of the program, also mid-paragraph and for direct writes (lane 41 class, sharper than the recorded "loop at the end" item).
- `R/p2_lip_direct_mid.cabol`: MAIN `PERFORM P. GOBACK RETURNING M.`; `P. PERFORM UNTIL I > 0 MOVE 7 TO N ADD 1 TO I END-PERFORM. MOVE N TO M.` -> 0 on B2/B3/HEAD, expected 7. Same for VARYING (`p2_lip_direct_mid_vary`), paragraph-called writes (`p2_lip_para_mid`, `p2_lip_para_first_stmt`), and the known end-of-paragraph form.

### N4. CORRESPONDING pairs bypass the MOVE kind check: X(3) -> 9(3) moves raw bytes (all exes) while the direct MOVE is refused `[TYPE003] MOVE: alphanumeric source to numeric destination` (`R/p6_x_to_9_direct.cabol`).
- `R/p6_corr_x_to_9_no88.cabol` (no 88s) -> `#412c422d2d` ("A,B--") on B2/B3/HEAD. The 1c3b4c1cc re-pin of r8-corr88-both/dst/src ("042..." -> "A,B...") is therefore the unblocked-pair value this compiler already produced without 88s; pairing is COBOL-correct, base stays `BaseFault`, no assertion weakened. The X->9 laxity itself is pre-existing backlog.

### N5. WORKING-STORAGE group moved into a USAGE DATA item yields an empty bytestring (pre-existing, unique names too).
- `R/p4_ws_group_bare_uniq.cabol` (`01 H. 05 N. 10 X PIC 9 VALUE 7. 01 D USAGE DATA.` `MOVE N TO D.`) -> `(con bytestring #)` on all exes; qualified form and the WS-duplicate form (`p4_ws_dup_group`) identical. P4's declaration rule now returns the right description; WS groups have no Data carrier, so this should refuse.

### N6. STRING with a LINKAGE PIC X source faults at run time even flat and unique (pre-existing, not duplicate-related).
- `R/p5_string_lk_x_flat.cabol` (`15 N PIC X(3).`, `STRING N DELIMITED BY SIZE INTO R`) -> `Type mismatch: Expected bytestring constant` on B2/B3/HEAD; WS source works (`p5_string_ws_x` -> ABC). P5 is consistent: `N OF H OF SCRIPT-CONTEXT` now behaves exactly like `N OF H` (both fault here; RETURNING/MOVE/IF forms both give ABC, see P5 below).

### N7. CBL-67 false refusal for an 88 under the second of two same-named dataless parents (pre-existing).
- `R/p6_dataless88b.cabol`: `IF ON-B ...` (ON-B VALUE "1" under H.B.F, F also under G.A) refused `[CBL-67] cannot compare F with numeric condition value 1 (88 ON-B)` on all exes, while `IF ON-A` in the same program is accepted (`R/p6_dl_if_a.cabol` -> 1 on B3/HEAD; B2 refuses both).

### N8. Undeclared write target is accepted silently; undeclared read gives an internal error (pre-existing front-end gap).
- `R/p2_undeclared_main.cabol` / `_para.cabol`: `MOVE 9 TO R` with no R declared compiles and runs (returns N=0) on all exes. `R/p2_set_read_in_para.cabol` (undeclared R returned) -> `[BE-CPS-WF] Free variable in CPS (compiler bug): R` on all exes.

### N9. MOVE CORRESPONDING into a LINKAGE group is not refused at compile time (pre-existing; contradicts the audit's "LINKAGE-CORR-destination refusal" for this shape).
- `R/p1_link_dest.cabol` (WS `H.B.N`, LINKAGE `A.M`; loop `MOVE CORRESPONDING B TO A`) -> run-time `unIData((Constr 0 [I 7])) failed` on B2/B3/HEAD, byte-identical UPLC.

### N10. INSPECT TALLYING ... FOR ALL <identifier> faults at run time even directly (`R/p2_inspect_direct.cabol` -> `Expected integer constant` at O1, `Expected list constant` at default, all exes); the P2 INSPECT write form could not be exercised. Pre-existing.

### N11. Minor: the paragraph-cycle diagnostic is unlocated on all exes (`R/p2_mutual.cabol` -> `Unsupported pattern: PERFORM paragraph reference does not converge ...`).

## Checks performed

### 1. P1-P6 at value level (R/step1.log, step2.log, step3.log, step4.log)
- R5 inputs: r5-loop-corr-2/-3/-top B2 2, B3 2, HEAD 1; r5-para-set and r5-transitive-set B2 2, B3 0, HEAD 1; r5-map-G-False B2/B3 `unBData((I 7))` fault, HEAD 7; r5-move-group-scalar-D B2/B3 `unIData((Constr 0 [I 7]))` fault, HEAD `(con data (Constr 0 [I 7]))`; r5-move-scalar-group-R B2/B3 refuse "Cannot MOVE group item N", HEAD 7; r5-link-skip-G-OF-SCRIPT-CONTEXT B2/B3 `unConstrData((B #00))` fault, HEAD `#303432`. All controls byte-identical across the three exes (except corr-direct-control, where B2 = 2 and B3 = HEAD = 1, as the author recorded).
- Controller probes u-move/u-set/u-vary: HEAD 7/1/6 (B2/B3 0/0/0); u-direct 7 everywhere.
- P1 break attempts, all right on HEAD and wrong on B3: VARYING (1 vs 2), multiple leaves (p1_multi_leaf 18 vs 29), nested groups (p1_nested 1), top-level CORR with nested groups (p1_nested_top 1), UNTIL reading the destination (p1_until_reads_dest 1; B2/B3 non-terminating), cross-iteration chain B->C then A->B (p1_chain_iter 1 vs 3), two destinations (p1_two_dests 11 vs B3 23/B2 33), CORR via paragraph (p1_para_loop 1), CORR inside IF in a loop (p1_if_in_loop 1), VARYING ... IN MAP with WS groups (p1_vary_in_map2 1, p1_vary_in_map_para 1). Same-record duplicate refuses CBL-77 on B3/HEAD; LINKAGE-sourced CORR is impossible (CBL-61 WS/LINKAGE clash).
- P2, all right on HEAD, stale on B3: THRU with a body statement (p2_thru 1), three-level nest (p2_nested3 1), COMPUTE 3, SUBTRACT 8, STRING #4142, UNSTRING #42, CALL map-entry-count RETURNING 2, counter written in the paragraph (p2_counter_in_para 3, B3 non-terminating), paragraph in and out of the loop (6), two writes (45), VARYING counter read (6), two paragraphs with data flow (3), IF/EVALUATE/SEARCH inside the paragraph (3/7/8), UNTIL reading the paragraph write (8), VARYING-IN-MAP paragraph (5), diamond PA->PB + PB (2), paragraph bumping the counter (3), two loops sharing a paragraph (6), dup SET+SET (12) and SET+CORR (11), nested IF/EVALUATE containing PERFORM in a single-paragraph body (2/6). Mutual recursion refuses (unlocated, N11). THRU alone in the body: B1.
- P3: map-value-of-key via `M OF G`, `M OF G OF INPUT-DATA`, in a loop-called paragraph and under VARYING (7 on HEAD; bases fault); `M OF H` #41/#42; map-entry-count and map-contains-key on both homonyms correct everywhere (1/2, 0/1); bare `M` in VARYING-IN refuses CBL-77 on B3/HEAD (B2 faulted); qualified VARYING-IN is a syntax error on all three. Binders: N2.
- P4: `MOVE N OF H TO R` now a located compile refusal (bases: run-time fault); OpQualifiedMulti and three-declaration shapes give `(con data (Constr 0 [I 7]))`; scalar `N OF K` 3; qualified scalar in a loop-called paragraph 3 (bases refused); bytes scalar `#4142`, USAGE DATA scalar `List [I 5]`; group->WS group equals its control. Qualified WS write refuses "Qualified field assignment in MOVE not yet supported" on all exes, so direct qualified-write slots are unreachable. WS group -> DATA: N5.
- P5: `N OF G OF SCRIPT-CONTEXT`, `N OF A OF G OF SCRIPT-CONTEXT`, `N OF G OF SCRIPT-INFO OF SCRIPT-CONTEXT`, RETURNING/MOVE/IF forms of both homonyms all equal their short forms on HEAD (#303432 / #414243 / 1); bases fault on every long form. Ambiguous `N OF A OF SCRIPT-CONTEXT` and `N OF INPUT-DATA` refuse CBL-77. Redeemer/datum homonym records (`G` under RED and under INPUT-DATA) resolve to their own declaration on all exes (005 vs 042).
- P6: see B2 and N4; unrelated-88 control and reversed CORR agree with the author's cells.

### 2. Audit list
SET inside IF/ELSE, EVALUATE and SEARCH arms of loops: 11/1/1 on all exes. CORR+SET orderings in one loop body: a_set_then_corr_loop 1 (B3 2), a_corr_then_set_loop 10 (B3 12, B2 11), a_corr_reverse_set 22 (B3 12, B2 11), all right on HEAD. Bare duplicate slots refuse CBL-77 identically on B3/HEAD (p1_same_rec, p3_vary_in_bare, p5_indata_only, p5r_bare_g). "Unique by construction" claims hold except N9 (LINKAGE CORR destination not refused) and the THRU gap (B1).

### 3. D1
`R/survey.py`: 792 tracked .cabol (minus locked_fc01) x 2 levels, B3 vs HEADL, uplc and map hashes with the same output path: 1571 SAME, 6 DIFF-UPLC (CU-138, CU-229, CU-230 at both levels, as the author reported), 7 DIFF-MAP with identical UPLC (N1). Justifications checked: CU-138 `WS-TARGET-COUNT` appears only as declaration (VALUE 0), comment and `UNTIL WS-IDX > WS-TARGET-COUNT` -> dead loop; CU-229 `WS-ROOT` is never assigned and `R/spaces.cabol` shows `FUNCTION LENGTH-BYTES` of `PIC X(32) VALUE SPACES` = 0 on B3 and HEAD, so the digest-size gate fail-closes; CU-230 `WS-JM1`/`WS-NEWVAL` are COMPUTEd (393, 397-399) before each read (394, 400). No other unique-name UPLC difference in the tree or in my probes (e.g. p3_count_g/h, p4_*_ctl, p5 controls byte-identical).

### 4. Tests (R/tests/SUMMARY.txt; HEAD exe dfc16853; OUNIT_RUNNER=sequential; one build/test at a time)
reg_CBL40_duplicate_name_paths 50 OK 0 skips (CABOL_CBL40_BASE3=B3, BASE2=B2; base assertions skip only without the exes, checked in `check_base`); reg_CBL77_ambiguous_names 134 OK; reg_CBL37_unknown_is_main 279 OK (L37F, MAIN0); reg_CBL37 api_conformance 59, string_digits_length 98, string_digits_parity 3, binder_scope 19 OK; lane 38 (homonyms_precedence_unknown 33, write_precision 15, r5 25, r6 10, r7 19, r4 14, CBL74 19, CBL75 19, CBL67_bool_utxo 25) OK with CABOL_L38_BASE=l36; lane 36 (condition_bool 20, mixed_comparison 14, move_literal_width 11, homonyms 36, r7 19, r8 29, r9 8, r10 11, lane37_deferred 11, precedence 7) OK (r7-r10 need CABOL_LANE37_F; first attempt without it exits before running); test/lsp/test_diagnostics_parity 3 OK; reg_CBL62_table_field 70 OK and reg_CBL62_operand_matrix 3244 OK, 0 failures 0 skips (CABOL_MATRIX_BASE=R13); make test-register-numbers rc 0.
`git diff 6bc8f3e79..HEAD -- test/`: only test/dune (new stanza), the new suite, and the three r8-corr88 head re-pins (+ comments); nothing weakened (N4 for the value judgement). CBL-40 pins agree with my pluc values for every shape I re-derived.
Mutation (`R/mut/mut.sh`): field_resolver.ml `outer` reverted to stop at the first containing record -> mutant exe 0981c8f1; CBL-40: `FAILED: Cases: 50 Tried: 50 Failures: 1` = p5_link_skip only, and the mutant reproduces B3's `unConstrData((B #00))` fault byte-identically (sha d2737adcf6d0). Restored by copy (md5 979abada... before and after), `dune build -j 1 src/cabol.exe` -> dfc16853 again, `git diff -- src` empty, `git status` clean, HEAD 28097b952.

### 5. Midnight / parser / AST / examples
`git diff 6bc8f3e79..HEAD -- 'src/midnight*' test/golden/midnight 'examples/midnight*' '*.compact'` and `git diff --stat 6bc8f3e79..HEAD -- examples src/parser src/common/ast.ml src/common/ast.mli` are both empty.

## Not run
Full `dune test`, lake/Lean, make test-pluc-integration, scripts/test_pluc_integration.sh, the evaluate_range golden; no edit to any repository other than the mutation above, restored exactly.
