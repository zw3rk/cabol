Reviewer: Claude Fable (subagent), lane 64 review r3, 2026-11-10

Lane: worktree /Users/angerman/Projects/zw3rk/cabol-occnested, branch
family/occurs-nested-20261110, HEAD 1cfb4cc2c (one signed commit on top of
8d27b8ffe = 76078c868 + review r2). Diff reviewed: `git diff 8d27b8ffe
1cfb4cc2c` (6 files, +233/-73). MAIN = 7a0dfcc8f, the author's build at
T/occnested/r4/main-wt (exe used read-only, worktree untouched). HEAD = the
lane's _build/default/src/cabol.exe after an incremental `dune build @install
-j 1`. Evaluator: /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
only. No full `dune test`, no heavy.sh (speed rules). Scratch:
T/occnested/review-r3/ (probes/, tests.log). Lane worktree clean at 1cfb4cc2c.

# Verdict: ACCEPT

B1 and R2-1 are fixed and verified with real pluc at default, -O 1 and budget
0: the qualifier now selects the declaration (QDUP / QDUP2 / QDUPCTL give
(I 2) on HEAD and MAIN, byte-identical in all nine pairs), a DYNAMIC table
above a static inner table is a located CBL-82, the DYNAMIC leaf still reads
7, and no refused form has a working value on MAIN in any probe I could
construct. Nothing BLOCKING in the diff.

# BLOCKING findings

None.

# Nonblocking notes

N1. A value cell for the qualifier-selected read is feasible in-suite. The
    author is right that `IF INPUT-N OF REC2 (2) = ...`, `MOVE ... TO WS`
    and `COMPUTE` all fault at run time on both compilers (`Expected integer
    constant`: the legacy qualified lowering yields Data and the consumers do
    not unwrap it; probes/QDUPIF.cbl, QDUPMV.cbl). But
    `CALL "data-equals" USING INPUT-N OF REC2 (2) EXPECTED RETURNING K`
    followed by `IF K = 1 ACCEPT ELSE REJECT` works: with `15 EXPECTED PIC 9(3)`
    as a LINKAGE Data leaf, probes/QDUPEQ3.cbl gives 1 for datum `... I 2`
    and 9 (the else arm) for `... I 3` on HEAD and MAIN at def/-O1/b0
    (QDUPEQ2 returns the raw 1/0). The reg_WOB `hdr` template already carries
    `EXPECTED`, so the compile-clean cells can become value cells with one
    CALL each. The committed compile-clean cells plus the real-pluc matrix
    are acceptable evidence for landing; adding the data-equals value cells
    is recommended as a follow-up in the lane's next touch.
N2. The author's matrix (T/occnested/r4/probes/matrix.txt) shows QDUP2
    faulting on both compilers, while the report claims "(I 2) with
    declaration-order-swapped datum": the matrix rows were run with the
    QDUP datum (the fault shows the G list in field 0). With the swapped
    datum QDUP2 gives (I 2) on both compilers at def/-O1/b0 (probes/res_r3.txt).
    Report/evidence mismatch only; the code is right.
N3. Pre-existing, unchanged, backlog: the legacy qualified subscripted
    lowering yields Data (N1), and a qualified read of a direct child of a
    static OCCURS group (`INPUT-N OF REC2 (2)` with `15 REC2 OCCURS 3 TIMES.
    20 INPUT-N`, probes/QOCCDIR.cbl; also QFLAT) faults
    `unConstrData((List ...))` on both compilers, byte-identical.
N4. Multi-qualifier subscripted forms (`INPUT-N OF REC2 OF DATUM (2)`,
    `INPUT-N OF REC2 OF SCRIPT-INFO (2)`, `INPUT-N OF H OF G (1)`) are
    `[CABOL-SYNTAX-ERROR]` on both compilers: the grammar has no such form,
    so there is nothing to route or refuse. Noted for the docs: "deeper
    qualifier chains" cannot occur with a subscript.
N5. field_resolver.ml is now 650+ lines with `find_occurs_descent_qualified`
    at ~300 lines; the hoisted `outer_ancestors_of` (:151) is shared with
    `linkage_declarations` (de-duplication, good). The `[]`-qualifier wrapper
    `find_occurs_descent` (:647) keeps the bare-read first-match walk
    unchanged (sweep byte identity confirms).

# What I verified

(1) B1. probes/res_r3.txt, real pluc:
  QDUP   `15 REC2. 20 INPUT-N PIC 9(3) OCCURS 3 TIMES.` + `15 G OCCURS 2 TIMES. 20 H. 25 INPUT-N`,
         `COMPUTE L = INPUT-N OF REC2 (2)`: HEAD def/o1/b0 (con data (I 2));
         MAIN def/o1/b0 (con data (I 2)); UPLC bytes identical MAIN vs HEAD at def, o1, b0.
  QDUP2  (declarations in the other order, datum swapped): same values and
         byte identity at def/o1/b0.
  QDUPCTL (nested leaf renamed): same.
  Other qualifiers on the QDUP shape (HEAD vs MAIN):
    `INPUT-N OF DATUM (2)`, `OF SCRIPT-INFO (2)`, `OF SCRIPT-CONTEXT (2)`:
      `[CBL-77] INPUT-N OF <q> is ambiguous (INPUT-N OF REC2, INPUT-N OF H); qualify it`
      on both compilers (identical text and location).
    `INPUT-N (2)` unqualified, both declarations: `[CBL-77] INPUT-N is
      ambiguous (INPUT-N OF REC2, INPUT-N OF H); qualify it` on both.
    `INPUT-N OF G (1)`: HEAD located `[CBL-82] INPUT-N OF G with subscripts
      cannot be read through nested OCCURS levels; ...` at 30:24; MAIN
      unlocated `[BE-CODEGEN] Cannot resolve field 'G.INPUT-N' in record 'DATUM'`.
    `INPUT-N OF H (1)`: HEAD located CBL-82; MAIN compiles and faults rc=6
      unConstrData((List ...)) at def/b0.
    Deeper chains: syntax error on both (N4).
  A WORKING-STORAGE table named like the nested LINKAGE leaf (probes/QWS.cbl)
  is `[CBL-61] INPUT-N is declared in both WORKING-STORAGE and LINKAGE` on both.

(2) DYNAMIC ancestors (all HEAD def/o1/b0 located CBL-82 at the read; MAIN
compiles and faults rc=6 on the contracted datum):
  DYNOUTSTAT `15 G OCCURS DYNAMIC. 20 H OCCURS 2 TIMES. 25 INPUT-N`, INPUT-N(1, 2)
    -> `DYNOUTSTAT.cbl:28:24: error: [CBL-82] G cannot be read through DYNAMIC group G; ...`
  DYNOUTSTATK (variable subscript INPUT-N(K, 1)) -> same at 29:24.
  QDYNABOVE (`INPUT-N OF H (1, 2)` under the same shape) -> same at 28:24.
  DYNOUTER (G DYNAMIC > H > leaf), DYNBASE (base root DYNAMIC > H > leaf),
  DYNMID3 (G static > H DYNAMIC > J static > leaf, names H), DYNBASEDIR
  (`10 DATUM OCCURS DYNAMIC. 15 INPUT-N`, names DATUM): all located CBL-82;
  MAIN faults on each.
  DYNLEAF `15 INPUT-N PIC 9(3) OCCURS DYNAMIC`, INPUT-N(2) = 7 on HEAD and
  MAIN at def/o1/b0, byte-identical.

(3) Register claim "each refused form had no working value on any compiler":
every HEAD-refused form I probed either faults on valid data on MAIN
(N1QUAL, QDUPH, QDYNABOVE, DYNOUTSTAT, DYNOUTSTATK, DYNOUTER, DYNBASE,
DYNMID3, DYNBASEDIR, OO3U/OO3W/OOBASE2B/OOBASE2W from r2) or does not
compile on MAIN (QDUPG, N1QUALG, N1QUALDAT: BE-CODEGEN; QDUPDAT, QDUPSC,
QDUPSI1, QDUPAMB: CBL-77 on both). The r2 counterexample class (qualifier
naming a flat declaration) now resolves to the flat read. No remaining
counterexample found; the claim stands.

(4) Diff. field_resolver.ml: `occurrence_matches` (:589) builds the
occurrence's ancestor chain (outer ancestors of the exploded record, the
record, then the stack) and requires `qualifiers_match` (:221, ordered
subsequence with skips, COBOL-style); an occurrence that does not match is
skipped and the walk continues, so a qualifier naming only the flat
declaration never reaches the nested one. `take_before` (:452) now scans the
ancestors above `outermost`; the dynamic-base check is kept. transform_expr.ml
:10266 passes `[record]`. Unqualified reads go through the `[]` wrapper and
are unchanged (controls N1A 5, OO3 63, OOBASE2A 13, MULTI 285, COMBOPAD 9
with fn=3, FLATA 5 byte-identical, QFLAT byte-identical). Docs: USAGE.md
:533-538 and the cabol.md CBL-82 entry now state the qualifier-selects-
declaration rule and the DYNAMIC-above-static coverage; both match the
emitted messages. Tests: HEAD reg_WOB_occurs_index 22/22 OK,
reg_CBL58_perform_occurs_capture 11/11 OK (OUNIT_RUNNER=sequential, -j 1).
The three compile-clean cells fail on 76078c868 by construction (my r2
probes showed that compiler refusing QDUP/QDUP2 via the same transform); the
DYNOUTSTAT refusal cell fails on MAIN and on 76078c868 (both compile it
clean); the DYNLEAF cell passes everywhere, as intended. Author's sweep
(T/occnested/r4/sweep/results.txt, 760 files, default): 663 SAME, 93
identical BOTHFAIL, 2 RCDIFF (CU-063, CU-085: no accept path on MAIN, r2
section 3), 2 dual timeouts (CU-132, CU-229: byte-identical under 580 s in
r1); consistent with r2's independent sweep (662 SAME there, with CU-181 a
load timeout later shown byte-identical; no corpus file exercises the
qualified-read lowering B1 changed). Commit 1cfb4cc2c signed, configured
identity; the `_HEAD_PLACEHOLDER` scratch files are gone.
