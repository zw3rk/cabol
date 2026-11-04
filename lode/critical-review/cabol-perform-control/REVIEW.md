# Lane 44 review r1 — PERFORM control flow: EXIT PERFORM transfers control at once

Reviewer: Claude Fable (claude-fable-5-1), substituting for gpt-6.1-sol by user decision.
Reviewed: worktree /Users/angerman/Projects/zw3rk/cabol-perfctl, HEAD 2eaea696c, change `git diff 3b46a4858..2eaea696c`.
Exes: MAIN = cost-run/l41-a92a71e7d/cabol.exe (md5 60e1b281…), HEADL = cost-run/l44-2eaea696c/cabol.exe (md5 05e2a56c9db079b4eecfee0e761a7314, byte-identical to the worktree's _build/default/src/cabol.exe), R13 for controls. Evaluator: the fixed pluc /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc. All probes under …/codex/eq/perfctl-probes/r1/ (p1…p7, l41/, corpus/, tests/; runner run.sh copied from loops-probes/r4). Nothing in the repository was edited.

## Verdict: REVISE

One BLOCKING defect in a shape lane 44 changed: an `EXIT PERFORM` inside a `SEARCH … AT END` (and, by the same code path, any statement arm that `body_has_exit_perform` does not scan) in an inner loop is bound to the OUTER loop's exit join when the outer loop owns one. HEADL accepts the program and returns a wrong value where MAIN refused it. Everything else checked is correct: the four reviewer repairs, 22 of my own attack shapes, the MAP / VARYING / UNTIL / nested / paragraph / hybrid routes, the lane-41 batteries (950 rows unchanged except the EXIT PERFORM repairs), the corpus spot-check, the tests, and the protected files.

## Findings

### BLOCKING

**B1 — EXIT PERFORM in an unscanned statement arm binds the enclosing loop's join (wrong loop).**
`src/cps/transform_perform.ml:1517-1534` `body_has_exit_perform` descends only `IfStmt` and `EvaluateStmt`; it ignores `SearchStmt` (`at_end`, `when_clauses`), `EvaluateMatchingStmt` arms and the `ON SIZE ERROR` / `NOT ON SIZE ERROR` arms of ADD/SUBTRACT/COMPUTE (`src/common/ast.ml:244-265,304,346-352`). A loop whose only EXIT PERFORM sits in such an arm therefore installs no join (`prepare_exit_join` → `None`). Before lane 44 that was a located refusal (the flag was `None`). Lane 44 additionally makes the inner body inherit the outer stack (`transform_perform.ml:1935-1940, 2081-2084, 2272-2290`: "inherit the enclosing loop-exit stack (no reset)"), so when the outer loop owns a join the inner arm's `ExitPerformStmt` lowers to `TContApp` of the OUTER join (`transform.ml:2711-2716` takes the head of `current_loop_exits`).

Input p3/d01-search-at-end-exit-inner-loop-outer-has-exit.cabol:
```
       MOVE 7 TO NUMS(2).
       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
         PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3
           ADD 1 TO N
           SEARCH NUMS
             AT END EXIT PERFORM
             WHEN NUMS(NUMS_IDX) = INPUT-N CONTINUE
           END-SEARCH
           ADD 10 TO M
         END-PERFORM
         ADD 100 TO K
         IF I = 9 EXIT PERFORM END-IF
       END-PERFORM.
       COMPUTE N = N + M + K.
       GOBACK RETURNING N.
```
COBOL: the inner loop ends at the first AT END on every outer iteration → N=3, M=0, K=300 → **303** (d1, INPUT-N=9); 399 when the WHEN always hits (d2, INPUT-N=7).
Evidence (`bash run.sh p3 MAIN=… HEADL=… R13=…`, p3.log):
```
d01-… [O1] [MAIN]  COMPILE: CPS transformation error: Unsupported pattern: EXIT PERFORM outside an enclosing PERFORM loop
d01-… [O1] [HEADL] d1: (program 1.1.0 (con integer 1))      <- outer loop exited on the first AT END
d01-… [O1] [HEADL] d2: (program 1.1.0 (con integer 399))
(default identical; R13 refuses like MAIN)
```
`cabol cps` on d01 shows one join only: `letcont exit_k_48(I, K, M, N)` (the outer loop's counter + accumulators) and the SEARCH AT END site `jump exit_k_48(I, K, M, add_result_66)` inside the inner kernel. Control p4/d01b (same program without the outer `IF I = 9 EXIT PERFORM`): HEADL refuses with the same message as MAIN — the acceptance exists only because the outer join is in scope. Control p5/e02 (single loop that owns a join via an IF exit, SEARCH AT END EXIT in the same loop): HEADL 2 / 37 = COBOL, i.e. the join machinery handles SEARCH arms correctly once the right loop installs the join. Related single-loop shapes p2/c10 and p3/d03 (SEARCH AT END / WHEN EXIT, no sibling EXIT) keep the pre-existing refusal on both exes, with the misleading text "outside an enclosing PERFORM loop".

Fix direction: make `body_has_exit_perform` complete over every nested-statement field of the AST except `PerformStmt` (SEARCH at_end/when_clauses, EVALUATE MATCHING arms/when_other, ON SIZE ERROR / NOT ON SIZE ERROR), or make the inner loop shadow the outer stack with an empty entry when it has no join (so the arm refuses instead of binding the wrong loop). The first repairs c10/d03 as well; add cells for d01 (both datums), d03 and e02 to reg_CBL44. p3/d02 (ON SIZE ERROR EXIT PERFORM) returned the COBOL value 306 on HEADL, but that is inconclusive: PIC 9(5) overflow does not raise SIZE ERROR here, so the arm is never taken.

### NONBLOCKING (lane 44)

**N1 — `tail_applies_var` widened to look through the join argument (`transform_perform.ml:286-291`, commit 49202ecdb).**
The K4 guard `assert_no_halt_erase` (`transform_perform.ml:1075-1114`) skips the `may_halt` refusal for `TLet (lv, fix, b)` when `tail_applies_var lv b`. With the new arm `TLetCont (_, _, c, arg) -> … || tail_applies_var lv arg`, a term `TLet (lv, fix, TLetCont (k, [r], REST, TApp (TVar lv, _)))` with a halting kernel now passes the guard although the kernel's halt value would flow into `k` and REST would run — exactly the erasure the guard exists for (the walk then visits `TApp` as a non-halting operand). The guard is not exempted, but it is less tight than at 3b46a4858. In lane 44's final placement the join is bound OUTSIDE the `TLet` (`TLetCont (k_exit, ps, rest, TLet (lv, fix, TApp (lv, …)))`, `transform_perform.ml:2030-2046, 2114-2127, 2409-2417`), so the loop application is a direct `TApp` under the `TLet` and the new arm is not needed for any of the three lowerings; the comment ("the invocation sits in the argument") describes the 1f6cdeb26 placement that 49202ecdb replaced. Empirical confirmation: I built a variant of 2eaea696c (git archive into r1/variant/, the arm reverted to `TLetCont (_, _, cont_body, _) -> tail_applies_var lv cont_body`, `DUNE_CACHE=disabled dune build -j 1 src/cabol.exe` via `direnv exec`, rc=0, variant-build.log) and ran it as CABOL_REVIEW_CLI: reg_CBL44 `Ran: 22 tests … OK`, reg_CBL41 177 OK (Skip on bases), reg_CBL41b 52 OK; all 152 probe rows of p1/p2/p3 identical to HEADL (variant-probes.log, with CABOL_DEBUG_REFUSAL_SITE=1: no REFUSAL-SITE / final-guard line); the 14 corpus spot files incl. the four EXIT PERFORM users byte-identical to HEADL at both levels (corpus/variant.txt 28/28). So the widening is not needed by any lowering in the change, and no pipeline producer of the dangerous shape was found; this is not a miscompile today but a latent loosening of the always-on guard and should be reverted to `tail_applies_var lv cont_body` with the comment corrected. If the author keeps it, the guard needs a positive unit cell showing the shape above is refused.

**N2 — Misleading refusal text for an EXIT PERFORM that the scanner does not see** (p2/c10, p3/d03: "EXIT PERFORM outside an enclosing PERFORM loop" while the statement is inside a loop). Pre-existing wording, but with B1 fixed the message should either disappear or say which construct is unsupported.

**N3 — Scanner/lowering asymmetry worth a test cell:** `EVALUATE I WHEN 3 EXIT PERFORM …` (reg_CBL44 `exit_evaluate_when`) and `EVALUATE TRUE WHEN … EXIT PERFORM` (p2/c01, c01b, p3/d11) are correct; EVALUATE MATCHING arms are not scanned (code reading only, same class as B1). Add an EVALUATE MATCHING cell or document the exclusion.

### NONBLOCKING (pre-existing, outside lane 44 — backlog)

- **P1 — Inner VARYING counter invisible after the outer loop.** p3/d07 (no EXIT anywhere): `PERFORM VARYING I … PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3 ADD 1 TO N END-PERFORM END-PERFORM. COMPUTE N = N*100 + J*10 + I` → COBOL 643, MAIN and HEADL 603 (J reads 0), R13 3. Same loss explains p2/c23 (114 vs 116), c35 (7 vs 11), c40 (16/66 vs 19/69), c43 (29 vs 32): in every case HEADL = COBOL minus the final J. Reading J inside the outer body is correct (p2/c03 45, p3/d09 443).
- **P2 — Table element writes inside a loop are not visible after the loop.** p3/d10 (no EXIT): `MOVE I TO NUMS(I)` in a loop, `COMPUTE N = NUMS(1)+NUMS(2)+NUMS(3)+NUMS(4)+I` → COBOL 6, all three exes 3. (p2/c28 HEADL 3 = I only, consistent.)
- **P3 — Undefined identifier under a MAP linkage dies with "CPS well-formedness failed after optimize; this is a frontend/compiler bug"** instead of a located error (p3/d06, no EXIT PERFORM; identical on MAIN, HEADL, R13). My first c07b hit this through a typo; d04/d05 with the typo removed are correct (25 / 40).
- **P4 — MAIN under `CABOL_DEBUG_PERFORM_CALL_BUDGET=0` returns `unit` for p3/d12** (paragraph loop with EXIT performed twice; `GOBACK RETURNING N` lost) while HEADL returns the COBOL values 2124/130; MAIN also loses paragraph-loop writes in p2/c13 (1100 for both datums). Lane-41/main hybrid behaviour, not introduced here.

## What was checked (brief)

1. **Author repairs (p1, MAIN vs HEADL, -O 1 and default):** b01 3→**2**, b02 3→**2**, b03 32→**22**, a06 d1 103→**22** (d2 105 both), a14 d1 103→**102** (d2 3, d3 2 both). All COBOL values.
2. **Attack shapes (p2 35 programs, p3 12, p5 4, p6 hybrid 7; MAIN vs HEADL, both levels; COBOL value in each .expect):** HEADL is the COBOL value in every row except B1 and the pre-existing P1/P2 losses: EVALUATE WHEN OTHER exit (c01 25, c01b 25/61, d11 25/77/77), IF three deep (c02 127), inner exit with outer code after END-PERFORM (c03 45), outer exit after an inner loop finished (c04 29; MAIN refused), VARYING counter after exit (c05 4, c05b 205 — not incremented), counter written before exit (e03 42), UNTIL reading a value written just before EXIT (c06 505), VARYING … IN MAP (c07 91/152/0 incl. empty map; d04 25 with an outer exit; d05 40; MAIN refused all), EXIT followed by GOBACK in the same arm (c08 102, dead halt dropped), EXIT then REJECT/ACCEPT after the loop (c09 error/unit/6), two EXITs (c11 25/14/109), EXIT as first statement (c12 1), zero iterations (c21 7), EXIT in an IF-arm loop (c34 112/1100), loop with EXIT followed by another loop (c14 39/71), EXIT in an IF/ELSE chain beside a halt (e04 2/25/120; a13b unchanged), both nested loops exiting (c23/c40/c43 modulo P1), paragraph loop with caller rests (c13 1104/1112, c44 22/108/112, c38 31, c16 36, d12 2124/130; THRU c15b 113) and the same seven programs under `CABOL_DEBUG_PERFORM_CALL_BUDGET=0` (p6: identical HEADL values on the DEBT-D9 function path), loop as last statement of MAIN (c29 unit/3 both). Out-of-line EXIT PERFORM keeps the located refusal on both exes: bare paragraph (c15), paragraph performed inside a loop (c17), and a paragraph performed inside a loop that owns a join (e01) — the pasted paragraph does not see the caller's join. No new refusal of a program MAIN compiled: every HEADL refusal row is also a MAIN refusal.
3. **Lane 41 invariants (l41/, 20 directories = r4 x/x2/x3/k/k2/a + r2battery e,e2,e3,f,g,t + r1battery a,a2,a3,a4,b,b2,c,d; MAIN vs HEADL, both levels):** `compare.py` over 950 rows: 4 differ, exactly a06 d1 (103→22) and a14 d1 (103→102) at both levels. Guard: `git diff 3b46a4858..2eaea696c -- src/cps/transform_perform.ml` leaves `assert_no_halt_erase` textually unchanged and adds no `Sys.getenv_opt` or exemption; the only guard-relevant change is N1. No probe row carried a final-guard or REFUSAL-SITE refusal.
4. **Corpus (corpus/result.txt):** 10 tracked programs byte-identical at both levels (CU-083, CU-160, amm_pool, CU-006, CU-081, CU-150, ref, bank_11_cheques_unbound_key_defect, blaster_function_token_name_theorem_test, blaster_proposal_action_data_field_compare_accepts_theorem_test); the four EXIT PERFORM users are STRUCTURAL as reported. Values: exit_perform_test and cabol_anti_exit ACCEPT (unit) on both exes at both levels (p7). CU-059/CU-229 I did not value-check (no hand-built contexts in this round); their EXIT sites (CU-059:761 inside an IF followed by `MOVE FUNCTION TAIL-LIST…`, CU-229:650 followed by `HEAD-LIST` on the remaining proof) are the b01 class, consistent with the author's decode_probe account. Judge "keep" not independently re-run.
5. **Tests:** `git diff 3b46a4858..2eaea696c -- test/` adds only test/dune stanza + test/reg_CBL44_perform_control.ml; no existing assertion touched. Cells are value-level (real exe, real pluc, prefix match on the pluc line incl. the closing parens) and the pinned HEAD values are the COBOL values (checked each by hand). Ran the worktree's _build test exes (sources identical to the committed files): reg_CBL44 with CABOL_REVIEW_CLI=HEADL, CABOL_CBL44_MAIN=MAIN: `Ran: 22 tests … OK`; with CABOL_REVIEW_CLI=MAIN: 15 distinct cells fail on value (e.g. `exit_two_arms-default: HEAD value "…21" lacks prefix "…11"`), proving the cells discriminate. reg_CBL41: 177 run, HEAD pins pass then skip on the absent base exe (`OK: Cases: 177 Skip: 177`); reg_CBL41b: 52 likewise. Missing cells: B1's shapes (d01, d03, e02) and the ON SIZE ERROR / EVALUATE MATCHING arms.
6. **Protected files:** `git diff 3b46a4858..2eaea696c -- 'src/midnight*' test/golden/midnight 'examples/midnight*' '*.compact' test/family/locked_fc01 test/golden/sourcemaps/evaluate_range_test` is empty (0 bytes).

No lake/Lean, no full dune test, no edits/commits/stashes in any repository; no background processes left running.
