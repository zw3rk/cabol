Reviewer: Claude Fable (subagent), lane 64 review r1, 2026-11-10

Lane: worktree /Users/angerman/Projects/zw3rk/cabol-occnested, branch
family/occurs-nested-20261110, HEAD b7ab9d10a (7 commits on top of main
13d1e16ea incl. merge of main 7a0dfcc8f). Diff reviewed:
`git diff 7a0dfcc8f...b7ab9d10a` (8 files, +1078/-62). MAIN = 7a0dfcc8f,
built in a detached worktree (T/occnested/review-r1/main-wt, DUNE_CACHE=disabled,
dune -j 1; removed after the review). HEAD = the lane's own
_build/default/src/cabol.exe after an incremental `dune build @install -j 1`.
Evaluator: /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc only.
Scratch: T/occnested/review-r1/ (probes/, sweep/, tests.log).

# Verdict: REVISE

No BLOCKING finding under the Q1/Q2 value criteria: every nested read I probed
returns the contracted value on HEAD at default, -O 1 and budget 0, on the
pasted and the shared-PERFORM path; the nested reader is exactly as strict as
the flat-leaf reader on MAIN; writes stay refused (CBL-57); WORKING-STORAGE
nested tables and all 760 tracked sources are byte-identical to MAIN.

The revision is for one defect in lane-added code (R1 below): when the
OCCURS table is itself the datum piece (`10 G OCCURS 2 TIMES.` directly under
SCRIPT-INFO, the base-root form the lane's own depth-3 test uses) and a
nested OCCURS sits below it, the resolver ignores the root table. The legal
read `INPUT-N(2, 1, 2)` is refused with a wrong, misdirecting CBL-82 message
("needs 2 subscripts (one per OCCURS level: H, J); got 3"), and the read the
message asks for compiles and faults at run time. MAIN faulted on this shape
too (no regression), but the registered CBL-82 rule "exactly one subscript per
OCCURS level above the leaf" is false for it and the diagnostic is not
actionable. It is a one-line resolver fix plus one cell.

# BLOCKING findings

None.

# REVISE-required finding

R1. Base-root table with a nested OCCURS below: wrong CBL-82 arity, no working read.
  Shape (levels force the base-root form; `10` is the datum piece itself):
    05 SCRIPT-INFO.
       10 G OCCURS 2 TIMES.
          15 H OCCURS 2 TIMES.
             20 J OCCURS 2 TIMES.
                25 INPUT-N PIC 9(3).
    COMPUTE L = INPUT-N(2, 1, 2) * 10 + INPUT-N(1, 2, 1).
  Datum: List [Constr 0 [List [Constr 0 [List [Constr 0 [I 1], Constr 0 [I 2]]],
         Constr 0 [List [Constr 0 [I 3], Constr 0 [I 4]]]]], Constr 0 [List [...5,6...],[...7,8...]]]
  Probe: T/occnested/review-r1/probes/OO3.cbl (OO3DAT.cbl = same with the root named DATUM).
    HEAD def/o1/b0: NOCOMPILE  OO3.cbl:28:48: error: [CBL-82] INPUT-N needs 2 subscripts
                    (one per OCCURS level: H, J); got 3        (expected value 63)
    MAIN def/o1/b0: compiles, rc=6 unConstrData((List ...)) fault
  Following the message (OO3U.cbl, `INPUT-N(1, 2)`): HEAD compiles and faults
    rc=6 unConstrData((List ...)) at def/o1/b0 (MAIN: same fault).
  Two-level twin `10 G OCCURS 2 TIMES. 15 H OCCURS 3 TIMES. 20 INPUT-N`
    (OOBASE2A.cbl `INPUT-N(1, 3)` expected 13; OOBASE2B.cbl `INPUT-N(2)`):
    HEAD compiles both (no CBL-82 at all) and faults rc=6 unConstrData((List ...)); MAIN: same fault.
  Cause: src/cps/field_resolver.ml:387-398 (`consider_leaf`): `static_above`
    is built from the ancestor stack only; the base root (`record_group_desc`,
    :357) is consulted only when `static_above = []`. With a static table
    below the root, `outermost` becomes the inner table (H), `group_path`
    = [H] is selected out of the root list (fault), and `need` counts only
    the inner levels (src/cps/transform_expr.ml:11520-11526). The base-root
    branch works when no inner table exists (D3/D3V/BASENEST below), which is
    why the lane's depth-3 cell passes.
  Fix sketch: seed `static_above` with the base description when `base`
    is `Some`, so the root table is the outermost level and the steps start
    with its element; add a base-root OCCURS-in-OCCURS value cell and pin the
    arity message for it.

# Nonblocking notes

N1. USAGE.md:519-535 and the cabol.md CBL-82 entry say a descent "crossing a
    DYNAMIC table" is a located compile error. Only a DYNAMIC table below a
    static OCCURS is refused (`occurs = None` for DYNAMIC, so
    `is_static_table` at field_resolver.ml:335 never makes it the outermost
    level). `15 G OCCURS DYNAMIC. 20 H. 25 INPUT-N` + `INPUT-N(1)`
    (probes/DYNOUTER.cbl) compiles on HEAD and faults at run time exactly as
    MAIN (rc=6 unConstrData((List ...)) at def/o1/b0). Not a regression; the
    register text over-claims. Either refuse it too or narrow the wording.
N2. Qualified subscripted nested reads are not routed through the new
    resolver: `INPUT-N OF H(1)` (probes/N1QUAL.cbl) compiles and faults at run
    time on HEAD and MAIN alike (OpQualifiedArray arm, transform_expr.ml:10251
    ff.); `INPUT-N OF G(1)` dies with the unlocated `[BE-CODEGEN] Cannot
    resolve field 'G.INPUT-N'` on both. Unchanged behaviour; backlog.
N3. `Field_resolver.Table of string * int option`: the count payload is never
    read (`Table (name, _)` at transform_expr.ml:11513 and :11670). Either use
    it (static bound check of a literal subscript would be a cheap located
    refusal) or drop it.
N4. test/reg_WOB_occurs_index.ml evaluates with Cabol_backend.Eval_reference
    (the in-process CEK), not pluc; the file's pre-existing cells do the same.
    The combo cell in reg_CBL58 is real-pluc. My pluc matrix covers the same
    shapes, so the claim stands, but the lane's "value-level" wording for
    reg_WOB should say reference-evaluator.
N5. transform_expr.ml is 12979 lines (+234 from this lane); field_resolver.ml
    544. Pre-existing size debt, not for this lane.
N6. Midnight route: `raise_cbl82` is gated by `ctx.cbl57_active`
    (transform_expr.ml:1649; set from `compiler_target = CardanoUplcV3` at
    transform.ml:10561), and `Unsupported` falls back to a `TError` term
    instead of the old flat lowering. Whether a MIDNIGHT-ZKIR-V1 program with a
    LINKAGE OCCURS-under-group read ever reaches this arm I did not verify
    (Midnight files are out of scope for this review).
N7. The level-token set (01/05/10/15/20/25) makes depth 4 under a datum
    group inexpressible; depth 3 is only reachable in the base-root form.
    Not a lane defect; noted because the order asked for depth 4.
N8. Author r1 probe `dynnest.cbl` (outer DYNAMIC) compiled on HEAD ("Wrote
    out-dynnest.uplc") and the report did not list it as unrefused; see N1.

# What I verified

Builds/tests. HEAD: reg_WOB_occurs_index 13/13 OK, reg_CBL58_perform_occurs_capture
11/11 OK (OUNIT_RUNNER=sequential, pluc present). Same two HEAD test files
run against the MAIN compiler (copied into the MAIN worktree): reg_WOB 7
failures, all lane-64 cells (nested literal/dynamic/depth3/occurs-in-occurs
reject with `unConstrData: expected Constr Data`, arity and blocked-dynamic
"compiled clean", shared-perform not ACCEPT-SHARED); reg_CBL58 1 failure
(`combo default forced well: expected ACCEPT, got 6 ... unConstrData((List
...))`). So the cells discriminate (Q6). `make test-register-numbers`: clean.
Lane commits 078a65714..b7ab9d10a all signed (G), configured identity, no
attribution trailers; no stale `find_occurs_parent` reference remains.

Q1 values (probes/res_q1_*.txt; datum per Table 4.2: OCCURS = List, group =
Constr 0 [fields]; HEAD def / o1 / b0 all equal; b0 and the padded combo show
fn=3 `__cabol_perf_fn_` markers; MAIN faults rc=6 unConstrData((List ...))
on every one of these at def/o1/b0):
  N1A INPUT-N(1)=5, N1B INPUT-N(2)=7, N1ARI INPUT-N(1)*2+INPUT-N(2)=17,
  N1MOVE MOVE INPUT-N(2) TO L=7, N1CMP IF INPUT-N(2) > INPUT-N(1)=1,
  N1EQ IF INPUT-N(1) = 5 =1, N1VAR INPUT-N(K) K=2 =7,
  N1VARY PERFORM VARYING K ... ADD INPUT-N(K) (x2 PERFORMs)=24, N1DIR direct=7;
  D3 (base root G>H>J>leaf) INPUT-N(2)=7, D3DIR=7, D3V INPUT-N(K)*10+A(2)=52;
  OO2A INPUT-N(2,1)=21, OO2B INPUT-N(1,3)=13, OO2V INPUT-N(K,K) K=2 =22;
  POSA leaf at position 2 after an 88-level: INPUT-N(2)*10+A(2)=72;
  POSB IF B(1) = "ABCD" (PIC X)=1, POSC IF B(2) = "ABCD"=2,
  POSD IF B(2) = "EFGH" AND INPUT-N(1) = 5 =1;
  MULTI (P, G>{H1{A},H2{B,INPUT-N}}, Q>R>C) P+INPUT-N(1)+C(1)+A(2)*100+B(2)*10=285;
  OOPOS (G>{X, H OCCURS>{Y,INPUT-N}}) INPUT-N(2,2)+Y(1,2)+X(2)*100=264;
  TYPEDLEAF (`25 INPUT-N USAGE INTEGER`)=7; BASENEST (`10 DATUM OCCURS 2 TIMES. 15 H. 20 INPUT-N`)=7;
  BASEDIRECT (`10 DATUM OCCURS 2 TIMES. 15 INPUT-N`)=7 (MAIN: rc=6 unListData((Constr 0 [B #00, I 0])), i.e. MAIN never read this shape either);
  LEAFOCC2 (`20 INPUT-N PIC 9(3) OCCURS 3 TIMES` under G) INPUT-N(1,2)=12 (MAIN rc=6);
  COMBOPAD (author's 800-pad combo) INPUT-N(1)+F-LEAF(2)=9 at def/o1/b0, fn=3 (MAIN rc=6).

Q2 strictness (probes/res_q2.txt; nested N1 shape vs flat twin `15 G OCCURS 2
TIMES. 20 INPUT-N` on MAIN): rejected on HEAD nested: empty list (headList),
short list for (2), index 3 literal, K=0 (tailList: empty list), K=3, K=-1,
elements `I n`, elements missing the H wrapper, `Constr 0 []` element,
`Constr 0 [Constr 0 []]`, leaf `B #05` into COMPUTE (unIData), G = `I 5`, G =
`Map []`, datum a bare list, H a list. Accepted with the correct value on HEAD
nested AND on the MAIN flat reader: wrong Constr tag at element/group/datum
level (tagElem, tagH, tagDatum -> 5), extra trailing field at group/element/datum
level and a third element (extraH/extraElem/extraDatum/extra3 -> 5/7). The
flat reader on MAIN accepts exactly the same tag and extra-field twins
(FLATA tagElem/tagDatum/extraElem/extraDatum -> 5) and rejects the same
malformed ones. No input is accepted nested where the flat reader rejects; no
malformed input reaches a wrong value.

Q3 writes (probes/res_q3.txt): `MOVE 9 TO INPUT-N(1)` and `ADD 1 TO
INPUT-N(1)` on the nested LINKAGE leaf: located `[CBL-57] INPUT-N is a LINKAGE
item (read-only transaction input)` at 28:22 / 28:21 on HEAD and MAIN, def and
b0. WORKING-STORAGE nested tables (`05 WG OCCURS 2 TIMES. 10 WH. 15 WN`):
WSNEST=357, WSNESTV WN(K)=7 on both compilers, UPLC byte-identical MAIN vs
HEAD at def/o1/b0. WS/LINKAGE same-name leaf (DUPNAME): `[CBL-77] INPUT-N is
ambiguous (INPUT-N OF WG, INPUT-N OF H)` on both.

Q4 refusals (probes/res_q4.txt): the six descents (DYN OCCURS DYNAMIC, H
USAGE DATA TAG 1, H MAP-OF INTEGER TO INTEGER, H REDEFINES BASE-GRP, H USAGE
DATA OPTIONAL, H USAGE INTEGER) each give a located `[CBL-82] <name> cannot
be read through <KIND> group <name>; subscripted reads through it are not
supported` at the read (28:24 / 30:24) on HEAD at def and b0; on MAIN each
compiles and faults rc=6 unConstrData((List ...)). Arity: N1TWO
`INPUT-N(1, 1)` under one level -> `[CBL-82] INPUT-N needs 1 subscript (one
per OCCURS level: G); got 2`; OO2U/OO2O -> `needs 2 subscripts (one per OCCURS
level: G, H); got 1/3`; LEAFOCC1 `INPUT-N(1)` with the leaf's own OCCURS ->
`needs 2 ... (G, INPUT-N); got 1` (MAIN: rc=6 unIData((List [I 11, I 12, I
13])) for COMPUTE and for `IF INPUT-N(1) = INPUT-N(2)`; `MOVE INPUT-N(1) TO
WT` refused by CBL-62 on MAIN; `LENGTH OF INPUT-N(1)` is a syntax error on
both) - no refused form had a working value on MAIN. Bare `INPUT-N` ->
CBL-62 on both. Gate: `raise_cbl82` runs only when `ctx.cbl57_active`
(Cardano target). Exceptions: R1 (wrong arity on the base-root nested shape)
and N1 (outer DYNAMIC not refused).

Q5 sweep (sweep/results.txt, sweep/one.sh): all 760 tracked .cbl/.cabol under
examples/, test/contracts/, test/golden/, test/family/, test/fixtures/ and
lode/language-family/packages/ (Midnight paths excluded), compiled from the
lane tree with MAIN and HEAD at default and at CABOL_DEBUG_PERFORM_CALL_BUDGET=0,
`-I <dir> -I copybooks`, 120 s bound, 3 workers:
  648 byte-identical at both budgets;
  93 fail identically on both compilers at both budgets (same rc, same first diagnostic);
  17 byte-identical at default, fail identically at budget 0;
  1 (CU-132-cardano-options-catalyst-milestone) MAIN hit the 120 s bound at default
    while HEAD compiled, both fail identically at b0 - recompiled with a 580 s
    bound: both compile, 502204 bytes each, byte-identical (the 124 was host load);
  1 (CU-229-scalus-merkle-patricia-forestry) both hit the 120 s bound at default, both
    fail identically at b0 - recompiled: both compile under a 580 s bound, 1359667 bytes each, byte-identical.
No DIFF row. Flat reads are byte-identical to MAIN.

Q6: see Builds/tests above; the combo cell and the lane-62 shared-PERFORM
capture interact correctly (COMBOPAD 9/9/9 with fn=3 on HEAD; the b0 rows of
every Q1 probe show the shared markers with MAIN values).

Q7 code: single lowering path kept - the pasted and shared-PERFORM bodies
both reach `transform_operand`'s OpArrayAccess arm (transform_expr.ml:9770),
the direct-child shape keeps the historical inline lowering bit-for-bit
(sweep), and only multi-step descents enter `transform_nested_occurs_read`
(:11491). Comments are adequate and current; .mli documents the new types;
the compat shim was removed (74031a607); `transform_validate.ml` guards route
through the new resolver. Dead code: unreachable defensive `TError` arms in
`descend` (:11661-11672, protected by the arity check) are acceptable; the
unused `Table` count is N3. R1 is the only logic defect found.
