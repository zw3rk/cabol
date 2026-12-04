# Lane 41 round 1 review — loop-boundary write threading

Reviewer: Claude Fable (claude-fable-5-1), substituting for gpt-6.1-sol by user decision.
Worktree /Users/angerman/Projects/zw3rk/cabol-loops, HEAD f04ea6b09 (diff 490959a65..HEAD).
Exes: MAIN = l40-ff8e8f3e8, HEADL = l41-f04ea6b09 (md5 09e3f5ff0f81cfa462d46b1adf2bdda9 = worktree _build exe), BASE3 = l39-9f2f437af, R13 = baseline-r13-wt.
Evaluator: /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc (0.2.0). Every probe at -O 1 and default; both levels always agreed, so one value is quoted per exe.
Probes, logs, CPS dumps and UPLC: .../codex/eq/loops-probes/r1/ (a/, a2/, a3/, a4/, b/, b2/, c/, d/, corpus/, cps/, *.log, suites-results.txt). Harness: run.sh (adapted run2.sh; per-probe `.args` = datum lines).

## VERDICT: REVISE

The four lane goals are repaired in the authors' shapes and in most of my variants (N12 in particular held up on every shape I tried). Three silent wrong-value defects remain inside the lane's own scope: the new group-MOVE byte copy reads the source leaves' declared VALUE instead of their live state; a GOBACK/ACCEPT after or inside a loop in a PERFORMed paragraph is still erased when the caller has a rest (wrong values and wrong rejections); and a loop body that ends with `PERFORM p` after a preceding write still recurses with stale state (never-ending UNTIL nest, lost writes). The second and third exist on MAIN too, but they are L2/N12 and L1 shapes the lane must fix.

## BLOCKING

### B1. Group MOVE copies the source leaves' initial VALUE, not their current value (group-MOVE shape, lane-introduced)

src/cps/transform.ml:7222-7228 (`transform_group_move_bytes` / `read_leaf`): every sending leaf is read as `transform_operand ctx (OpQualified (leaf, top))`. That qualified read resolves to the declaration, not to the live binding of the plain name, so any earlier write to a source leaf is ignored.

Inputs (b2/, b/; G1 = `05 A PIC X(2) VALUE "AB". 05 B PIC 9(3) VALUE 1.`, G2 = `05 C PIC X(3). 05 D PIC 9(2) VALUE 99.`):

| probe | program | COBOL | HEADL | MAIN |
|---|---|---|---|---|
| b2/b08b | `ADD 5 TO B. MOVE G1 TO G2. GOBACK RETURNING D.` | 6 | **1** | 99 (stale dest) |
| b2/b08e | `MOVE 7 TO B. MOVE G1 TO G2. GOBACK RETURNING D.` | 7 | **1** | 99 |
| b2/b08f | `MOVE "XY" TO A. MOVE G1 TO G2. GOBACK RETURNING C.` | "XY0" | **#414230 "AB0"** | #5a5a5a |
| b/b08 | loop `ADD I TO B, MOVE G1 TO G2` (I=1..3), return D | 6 | **0** | 99 |
| b/b12 | para: loop `ADD 10 TO B` x2 then `MOVE G1 TO G2`; return D | 21 | **1** | 99 |
| b2/b12b | para: `ADD 20 TO B. MOVE G1 TO G2.`; return D | 21 | **1** | 99 |
| b2/b15 | `MOVE G1 TO G2. MOVE 4 TO D. MOVE G2 TO G1. GOBACK RETURNING B.` | 4 | **1** | 1 |

Evidence (cps/b08b.cps, `HEADL cps b2/b08b-straight-add-then-move.cabol`): `letcont add_k_1(add_result_2) = ...` — `add_result_2` is never referenced again; the byte form is built from the literals: `modInteger(1, 1000) -> v3_k_201` (line 442) and `appendByteString(#4142, gm_cat_115)` (line 288). Control b2/b08c (same loop, `GOBACK RETURNING B`) gives 7 on both exes, so the leaf itself is written; only the group-MOVE read is stale. All 12 L3 suite cells have source leaves that are never written before the MOVE (VALUE 1 -> 1), which is why they pass. Fix: read each leaf through the live environment for the plain name (the same lookup `MOVE B TO X` uses), falling back to the qualified declaration only when the name is ambiguous; add cells with a prior scalar write, a prior write inside a loop, and a round trip (b15).

### B2. GOBACK/ACCEPT after (or inside) a loop in a PERFORMed paragraph is erased when the caller has a rest; the paragraph's loop writes are lost too (L2 + N12 shape)

src/cps/transform_perform.ml:764-790 (`substitute_paragraph_markers`, TLet-marker arm), :814-825 (THRU arm) and :646-650 (`extend_body_with_recurse`): when `append_after_loop_exits body' rest'` returns `None` because the pasted body ends in a loop application whose exits halt, `reaches_thalt` (:485-491) is consulted — but it never descends into the loop's `fix` spine, so the `TLet (x, body', rest')` fallback is taken. Codegen erases `halt(N)` in value position, so the caller's rest runs, reading the caller's (literal-folded) stale storage. The gate `loop_push_needed` (:446-455) also sees no accumulator name in `rest'` because the rest's read of N was already folded to the literal 0 (`+(0, 100)` in cps/a16d.cps).

Inputs (a2/, a3/; LOOP = `PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO N END-PERFORM.`; all WS start at 0):

| probe | MAIN-LOGIC | PA | COBOL | HEADL | MAIN |
|---|---|---|---|---|---|
| a/a16 | `PERFORM PA. GOBACK RETURNING 99.` | LOOP `GOBACK RETURNING N.` | 3 | **99** | 99 |
| a2/a16d | `PERFORM PA. ADD 100 TO N. GOBACK RETURNING N.` | LOOP `GOBACK RETURNING N.` | 3 | **100** | 100 |
| a2/a16e | `PERFORM PA. GOBACK RETURNING 99.` | loop with `IF I = 2 GOBACK RETURNING N` inside | 2 | **99** | 99 |
| a2/a16f d1 | same, datum 3 | LOOP `IF N = INPUT-N GOBACK RETURNING N END-IF.` | 3 | **99** | 99 |
| a2/a16h | `PERFORM PA. REJECT.` | LOOP `ACCEPT.` | accept | **reject (error term)** | reject |
| a2/a16i d1 | `PERFORM PA. REJECT.`, datum 3 | LOOP `IF N = INPUT-N ACCEPT END-IF.` | accept | **reject** | reject |
| a3/a16n d1 | `PERFORM PA. REJECT.`, datum 2 | LOOP `IF N < INPUT-N REJECT ELSE ACCEPT END-IF.` | accept | **reject** | reject |
| a3/a16m | `PERFORM PA. IF N = 3 REJECT END-IF. GOBACK RETURNING N.` | LOOP `GOBACK RETURNING 7.` | 7 | **0** | 0 |
| a2/a16k | `PERFORM PA. GOBACK RETURNING 99.` | LOOP `MOVE N TO M. GOBACK RETURNING M.` | 3 | **99** | 99 |

Controls that pass on HEADL: a2/a16b (same without the loop) 3; a2/a16c (inline `LOOP GOBACK RETURNING N. GOBACK RETURNING 99.`) 3; a3/a16l (no caller rest) 3; a2/a16g (LOOP then REJECT) rejects — `error` propagates from value position, which is why only halts are affected. CBL41b has no cell with a loop followed by a halt inside a PERFORMed paragraph (the eight loop+halt cells all halt inside IF/WHEN arms of inline loops or in the caller). Fix: `reaches_thalt`/`branch_halts` (and the push gate) must look through a loop application into its exit rests exactly as `splice_loop_exits`/`splice_kernel` do; when some exits halt and others complete, push `rest'` into the completing exits (the halting ones keep no continuation); when all exits halt, drop `rest'`. Note that this is the one remaining path where the sentence in the `body_has_thalt` comment (see N1) is still literally true.

### B3. A loop body ending with `PERFORM p` after a preceding statement recurses with stale state: UNTIL nests never end, VARYING nests lose the body's writes (L1 shape)

src/cps/transform_perform.ml:646-650 (`extend_body_with_recurse`): a body whose last statement is `PERFORM p` ends in a bare marker with no completion point, so `append_after_loop_exits` returns `None`, `reaches_thalt` is false, and the fallback `TLet (body_result, body_term, recursive_call)` sequences `self I N` outside the body's bindings with the kernel's original lambda parameters. After substitution (non-ignore TLet arm, :830-845) nothing re-splices it. Lane 40's single-statement dispatcher covers `PERFORM p` alone; one preceding statement defeats it.

| probe | program (INNER = `PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2 ADD 1 TO N END-PERFORM.` unless noted) | COBOL | HEADL | MAIN |
|---|---|---|---|---|
| a2/a07e | `PERFORM UNTIL I >= 3 ADD 1 TO I PERFORM INNER END-PERFORM. GOBACK RETURNING N.` | 6 | **never ends** (Memory limit exceeded) | never ends |
| a2/a07f | same, INNER an UNTIL loop | 12 | **never ends** | never ends |
| a3/a07l | same with `PERFORM INNER THRU INNER2` | 36 | **never ends** | never ends |
| a3/a07m | the UNTIL nest itself inside a PERFORMed paragraph | 6 | **never ends** | never ends |
| a3/a07h | `PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 ADD 1 TO K PERFORM INNER END-PERFORM. GOBACK RETURNING K.` | 3 | **0** | 0 |
| a3/a07i (minimal) | `PERFORM UNTIL I >= 3 ADD 1 TO I PERFORM INNER END-PERFORM.` with INNER = `ADD 2 TO N.` | 6 | **never ends** | never ends |
| a4/a07o / a07p | VARYING outer, `ADD 1 TO K PERFORM INNER` with INNER = `ADD 2 TO N.`; return K / N | 3 / 6 | **0 / 0** | 0 / 0 |

Controls on HEADL: a2/a07c (`PERFORM INNER ADD 1 TO I`, write after the PERFORM) 6; a2/a07b (inner loop inline) 12; a2/a07d (VARYING outer, body only `PERFORM INNER`) 12; a3/a07k (`ADD 1 TO I PERFORM INNER ADD 1 TO K`) 6; a4/a07q (same as a07o plus a trailing `CONTINUE`) 3. Evidence cps/a07i.cps: `let body_result_12 = letcont add_k_10(add_result_11) = letcont add_k_1(add_result_2) = () in +(N, 2) -> add_k_1 in +(I, 1) -> add_k_10 in (self_4 I N)` — both `add_result_11` (the new I) and `add_result_2` (the new N) are dropped and the recursion passes the lambda parameters. a07i/a07o have no inner loop, so the root is lane 40's PERFORM-in-loop threading, but a07e/f/l/m/h are exactly "nested PERFORM loops lose the inner loop's writes or never end". Fix: treat a bare trailing paragraph marker as a completion point (wrap it `TLet (ignore, marker, VUnit)` before `extend_body_with_recurse`, so the marker splice threads the recursion inside the body's and the pasted paragraph's bindings), or thread the recursive call through the environment's final names in the fallback; add cells for `[write; PERFORM p]` bodies under UNTIL and VARYING, with and without a loop in p.

## NONBLOCKING (backlog)

- N1. src/cps/transform_perform.ml:2505-2514 `body_has_thalt` doc comment: "pasted, a THalt value in sequencing position is discarded and the caller continues" describes the pre-N12 lowering; the code it guards (halting paragraphs stay pasted, :2634-2636, :2715-2719) is still correct and still needed. Rewrite the comment once B2 lands (until then it accidentally describes B2's path).
- N2. Group-to-scalar MOVE silently yields an empty bytestring: b/b13 `MOVE G1 TO S` (S PIC X(5)) returns `#` on HEADL and MAIN (expected "AB005"). The scalar-vs-group refusal at transform.ml:2240 does not cover this direction. Pre-existing.
- N3. LINKAGE-source group MOVE stays silently stale (GmHistorical): b/b07 `MOVE INPUT-DATA TO G2` with datum `Constr 0 [B #41, I 5]` returns D = 9 (declared VALUE) on both exes, expected 5. Out of the lane's WS-to-WS contract, but it should refuse rather than return the stale leaf.
- N4. b/b06 (group with an OCCURS leaf): both exes refuse with `[CBL-62] A is a table field (A OCCURS 3); use A(n)` pointing at `MOVE G1 TO G2`, which names a leaf the user did not write. Safe but misleading; pre-existing.
- N5. Not in the grammar / lowering on either exe (confirmed, so the coverage list is exact): `PERFORM p n TIMES`, `EXIT PARAGRAPH`, `STOP RUN`, `ADD a b GIVING c`, qualified destinations (`ADD 1 TO X OF G1`, `MOVE n TO X OF G1`: "not yet implemented"). CALL ... RETURNING inside loops could not be probed with a builtin that needs no script-hash argument.
- N6. test/reg_CBL37_string_digits_parity.ml r8 re-pins (fault -> 1 / "A,B"): COBOL-correct, the body GOBACKs before the BY step is evaluated. A `BY K` with alphanumeric K would better be a compile-time type error (pre-existing).
- N7. test/reg_CBL62_operand_matrix.ml `ibytes = false` on r12-ex-match-elt-write / r12-ex-match-in-loop / r12-sg-match-in-loop relaxes only the byte-identity-to-R13 check; value/verdict pins stay and passed (3244 OK, 0 skips). Acceptable.

## Item-by-item

1. Fixes at value level (MAIN -> HEADL, both levels, pluc).
   - L1: nest-ij 0 -> 12, nest-samei 0 -> 2, nest-until never-ends -> 9, a/a06 3-deep 0 -> 8, a/a09c EXIT PERFORM in inner loop 0 -> 36, a/a11 GOBACK from inner loop 99 -> 5, a/a11b REJECT in inner loop (datum 5 / 50) 0,0 -> reject,9, a/a13 COMPUTE+MOVE 0 -> 9, a/a13b SET 88 0 -> 1, a/a13c STRING 0 -> "AAAA", a2/a13g UNSTRING "" -> "B", a/a14 VARYING IN MAP outer + inner VARYING 0 -> 28, a2/a07b UNTIL outer inline inner never-ends -> 12, a2/a07d VARYING outer + paragraph loop 0 -> 12. Still broken: B3 shapes.
   - L2: para-loop 0 -> 7, loop-para-loop 0 -> 21, a/a08 `PERFORM PA THRU PB` x2 with a loop in PA 20 -> 26, a/a09b EXIT PERFORM loop then ADD in paragraph 100 -> 1106, a/a14b MAP loop in a paragraph called from a loop 0 -> 28, b/b12 (dest part) 99 -> written. Still broken: B2 shapes (loop followed by a halt), and B1 contaminates L2 (b/b12, b2/b12b).
   - Group MOVE (b/, b2/): split across leaves b02 99 -> 5 and C = "AB0"; shorter source space-padded b03 "YYY" -> "B  " (#422020), b03b PIC 9 receiving spaces -> 0; longer source truncated b04 "YY" -> "CD"; PIC 9 source into PIC X b05 -> "04207"; PIC X "00042" into 9(3)/9(2) b05b -> 0/42; 88 under a leaf b06c 99 -> 2 (88 test true after the copy); same shape b09 0 -> 34 (MAIN wrong even here); nested subgroups b11 0 -> 42; b14 -> 71/234; REDEFINES b06b and signed b10 refuse with a located `Cannot MOVE group ...` where MAIN silently returned the stale leaf. Broken: B1 (any prior write to a source leaf), N2, N3.
   - N12 (c/): all 20 shapes correct on HEADL and repaired vs MAIN where MAIN was wrong — `IF ... PERFORM PA END-IF. REJECT.` unit -> reject (c01); IF-arm/EVALUATE WHEN OTHER/EVALUATE TRUE/EVALUATE without OTHER/nested IF/IF without ELSE/THRU arm/PERFORM arm inside a loop/SEARCH WHEN arm/nested PERFORM halting on some paths/IF-ELSE both PERFORM then REJECT/mid-paragraph REJECT: c01b 101/100, c02 101/110, c03 101/100/100, c05 111/100, c06 101/999, c06b 7/101, c06c 7/reject (MAIN 100), c07 accept/reject, c08 31, c09 101/110, c10 101/110/100, c11 mid-list GOBACK 1 (MAIN 101), c12 103/100, c13 1101/999, c14 31/999, c15 101, c16 1/reject, c17 reject/100.
2. r6 repair claim. d/d01 (f5 shape) datum 1: MAIN reject -> HEADL 37; datum 2: reject on both. d/d04 (transitive) identical. d/d02 (CHECK-IT halts on some paths only, `GOBACK RETURNING WS-X` caller): 37 / 37 / 2 for datum 1 / 2 / 5 on both exes, d/d02b (caller `REJECT`): 37 / 37 / reject — the caller's rest runs exactly on the non-halting paths. c06/c13/c14 agree. GOBACK inside a PERFORMed paragraph ending the program with its value is COBOL-correct, so the f5 limit-1 move reject -> accept 37 is a repair, and the limit-2 assertions are unchanged. Left-tail-loop: d/d03 HEADL accepts 6 and rejects 7; MAIN rejects both — the (6,false) -> (6,true) re-pin is the repaired value. `body_has_thalt` comment: stale but the guarded code is still right (N1).
3. Corpus. Compiled 8 changed programs with both exes at both levels (corpus/): CU-044, CU-032, CU-061, CU-228, CU-083, CU-146, CU-160, CU-163. 17 inputs (generic spending context for all eight; the author's r5 datums/redeemers for CU-083 x3, CU-146 x2, CU-160 x2 with the zero-hash withdrawal, CU-163 x2): every cell MAIN == HEADL (corpus-eval.log) — cu146_ping_stop accepts (unit) on both, the rest reject/fault identically (error term, `headList: empty list`, `unBData`/`unIData` type mismatch). CU-044: CPS 29817 -> 43846 lines, 203 hunks, all duplicated `builtin:fix` continuation blocks; the source shape (CU-044 lines 502-517: VALIDATE-BATCHING-KEY's `PERFORM VARYING ... IN WITHDRAWALS` writes WS-WDRL-MATCH, `IF WS-WDRL-MATCH IS LESS THAN 1` reads it after the loop in the same paragraph) is the L2 MAP paragraph shape; the same shape in a/a14b gives 0 on MAIN and 28 on HEADL, i.e. MAIN's post-loop check always saw 0 and rejected every batching transaction. No accept-path context for CU-044 was available; I did not rerun the judge. No changed value that is not an L1/L2/N12 repair was found in this sample.
4. Tests (suites-results.txt; HEADL exe, OUNIT_RUNNER=sequential, direnv pluc; CBL41/CBL41b exes rebuilt one at a time with `DUNE_CACHE=disabled dune build -j 1`, the CBL41b exe was older than its last cell commit): reg_CBL41 48 OK; reg_CBL41b 39 OK; reg_D9_perform_calls 27 OK (run from test/); reg_CBL40 84 OK; reg_CBL77 134 OK; reg_CBL62_operand_matrix 3244 OK, 0 skips (CABOL_MATRIX_BASE=R13); reg_CBL62_table_field 70 OK, 0 skips; `make test-golden-uplc` 97 passed / 0 failed / 18 skipped; `make test-register-numbers` clean. Expected values match pluc (the suites run the real evaluator) and, for every shape I re-derived by hand, COBOL. Weakened-assertion scan of `git diff 490959a65..HEAD -- test/`: reg_D9 f5/f5-transitive/f5-shipping limit-1 reject -> accept-37 (repair, limit-2 asserts unchanged), left-tail-loop (6,false)->(6,true) (repair), reg_CBL37 r8 rows (repair, N6), reg_CBL62 ibytes (N7), goldens: cdp_vault and marketplace_listing_cip68 are identical after stripping binder numbers (renumber-only), treasury differs structurally where WHEN APPROVE ends in `PERFORM CHECK-THRESHOLD` and the trailing `ACCEPT` is now threaded (N12 shape), loop_test re-pin is the L1 nest (l1_looptest_nest cell 6 -> 24, same shape as nest-ij). Own mutation: skipped — it needs a scratch compiler build, which I did not run on the contended host; the MAIN-vs-HEADL value flips above discriminate each fix instead.
5. Protected files: `git diff 490959a65..HEAD -- 'src/midnight*' test/golden/midnight 'examples/midnight*' '*.compact' test/family/locked_fc01` empty; `--stat -- src/parser src/common/ast.ml src/common/ast.mli` empty.

Not run: full dune test, make test-pluc-integration, lake/Lean, the judge. No background processes left running; nothing in the repository was modified.
