Reviewer: Claude Fable (subagent), lane 76 review r1, 2026-11-12

Lane: worktree /Users/angerman/Projects/zw3rk/cabol-datagroup, branch
family/data-group-20261111, HEAD ff3775605, BASE c81482db2 (own detached
worktree built under T/datagroup/review-r1/base-wt, removed after the review).
Evaluator: /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc.
Probes: T/datagroup/review-r1/probes/*.cabol (generator gen.py), runner run.sh,
raw results results.txt / results2.txt, condensed results-condensed.txt.
Every probe was compiled with BASE and HEAD at default, -O 0 and
CABOL_DEBUG_PERFORM_CALL_BUDGET=0 and evaluated with pluc.

# VERDICT: REVISE

ITEM A refuses every Data-valued source the order lists (Q2) and ITEM B stores
the write's kind correctly at every consumer I probed except the pre-existing
FUNCTION-argument path (Q3); non-DATA table writes are byte-identical (Q4) and
the new cells are discriminating (Q5). The lane fails Q1: the marked-name arm
of src_is_data_value refuses programs that compiled and ran on BASE and whose
moved value is not Data.

# BLOCKING

## B1. False CBL-85 refusals from the flow-insensitive mark (src/cps/transform.ml:2461-2470)

src_is_data_value's identifier arm ends in `|| Utils.is_data_bound src_id`.
Utils.data_bound_names is a program-global table filled by every CALL ...
RETURNING Data lowering (transform.ml:5690, 5797, 5893, 6079, 6205, 6574,
6621), by MAP-OF ... TO DATA loop binders (transform_perform.ml:3866-3869) and
by PIC-less EVALUATE MATCHING binds (transform.ml:7866, 7879). Nothing
unmarks a name on a later plain write, and the scope gate
`Transform_expr.is_pattern_bound ctx src_id && Utils.is_data_bound src_id`
is dead code because the same `|| Utils.is_data_bound src_id` follows
unconditionally. So a name once marked is "Data" at every later MOVE site,
whatever it holds there. The refusal message then claims a USAGE DATA value
is being moved while the moved value is bytes or an integer, which the user
decision does not cover ("the value moved really is Data" is the order's
test). Three minimal probes, each BASE compiled and ran to 7 (silent no-op,
members unchanged) at default, -O 0 and b0; HEAD refuses with CBL-85 at
default, -O 0, -O 1, -O 3 and b0:

1. CALL RETURNING name rewritten with a literal (probes/q1-call-rewrite.cabol)
       01 MV PIC X(3).
       01 GD.  05 GA PIC 9(5) VALUE 0.  05 GB PIC X(3) VALUE "abc".
           CALL "map-value-of-key" USING MD2 "k" RETURNING MV.
           MOVE "xyz" TO MV.
           MOVE MV TO GD.          <- HEAD: q1-call-rewrite.cabol:28:12: error: [CBL-85] cannot MOVE a USAGE DATA value into the group GD; ...
   BASE: compiled, (con integer 7). The value MV holds at that MOVE is the
   bytestring "xyz": probes/q1-call-rewrite-holds.cabol (`IF MV = "xyz"`)
   evaluates to 1 on BASE and HEAD, byte-identical. Same refusal on the
   shared path (q1-call-rewrite-shared, M performed twice, b0: 32:12) and
   across paragraphs (q1-call-rewrite-para: CALL in P1, rewrite in MAIN,
   group MOVE in P2: 34:12).
2. MAP-OF Data loop binder with a WS homonym (probes/q1-map-homonym.cabol)
       01 VD PIC X(3) VALUE "zzz".
           PERFORM VARYING KD, VD IN MD  MOVE 1 TO K  END-PERFORM.
           MOVE VD TO GD.          <- HEAD: 29:12 [CBL-85]; BASE: 7
   After END-PERFORM the name resolves to the WS item (lane 34 round 12 F1
   comment, transform_expr.ml ~7900); q1-map-homonym-holds (`IF VD = "zzz"`)
   gives 1 on BASE and HEAD. The loop binder's global mark refuses the WS
   bytes item.
3. MATCHING no-PIC bind on a PIC-less WS name (probes/q1-match-binary.cabol)
       01 MB USAGE BINARY VALUE 5.
           EVALUATE MATCHING MM WHEN CONSTR 0 (MB) ... END-EVALUATE.
           MOVE 5 TO MB.
           MOVE MB TO GD.          <- HEAD: 33:12 [CBL-85]; BASE: 7
   q1-match-binary-holds (`MOVE 6 TO MB. IF MB = 6`) gives 1 on both.

The author's report names this limitation ("a rewrite-then-MOVE-into-group
of a CALL/MATCHING-marked name would newly refuse") and the survey found no
tracked instance, but the order's acceptance rule makes a BASE-working
program that now refuses BLOCKING unless the moved value is Data. It is not
Data in any of the three. The code comment at transform.ml:2426-2440
("voided or re-bound names stay on the historical path", "in the arm's
scope") describes the lane-34 arm only and is false for the mark arm.

Direction (author's choice): make the mark arm sound in the lane-34 sense
("Unknown never refuses"): consult the existing write facts
(ctx.lane34_void_spellings / lane34_rebind_counts, or the lane-37 write join
ctx.lane34_data_kinds) and refuse a marked name only when no procedure write
other than its Data binds exists; or restrict the mark arm to names whose
every write is a Data write. Then drop the dead `is_pattern_bound &&` clause
and fix the comment. Re-run q1-* (expect: compile, 7, byte-identical to BASE
for the three probes; q2-call / q2-match / q2-map still refuse).

Same root cause on the ITEM B path (nonblocking because BASE also faults):
probes/q1-call-rewrite-elem.cabol writes the rewritten bytes name into
WS-T(2); raw_store is true via the stale mark, so HEAD conses a bytestring
into a List Data and faults `in mkCons: element type does not match list
element type` (BASE: `Expected integer`). The documented rule would store
bData and read back "xyz".

# Nonblocking

N1. UTXO-REFERENCE SELECT binder is a Data term. transform_context.ml:251-253
    and transform_expr.ml:7960 (lane 34 U2) say the name binds a TxOutRef
    Data constant; probes/q2-utxo-isdata.cabol (`MOVE SLU TO WD` then
    `data-equals WD SLU`) evaluates to 1 on BASE and HEAD. The lane excludes
    it by kind label (`Utxo`), so `MOVE SLU TO GD` stays a silent no-op
    (q2-utxo: 7, byte-identical). The order prescribes this exclusion; the
    decision's wording ("every Data-valued source") does not. Needs a ruling;
    the USAGE.md:624-625 sentence "(except UTXO-REFERENCE binds, which are
    Utxo)" should then say the value is a TxOutRef Data left out by decision,
    not that it is not Data.
N2. Preamble Data names are not covered: `MOVE CURRENT-POLICY-ID TO GD`
    (MINTING) and `MOVE CURRENT-SPENDING-UTXO TO GD` compile and run as
    silent no-ops on BASE and HEAD, byte-identical (q2-current-policy,
    q2-current-utxo). These names are treated as already-Data at every read
    (transform_expr.ml:9871-9883, 10341-10349, 12121-12129). Not among the
    order's enumerated forms; ruling or backlog row.
N3. FUNCTION argument of a DATA table element always unwraps with unIData.
    `MOVE "abc" TO WS-T(2). MOVE FUNCTION LENGTH-BYTESTRING(WS-T(2)) TO K`
    faults `unIData((B #616263))` on HEAD (q3-bytes-fn-arg). Pre-existing and
    independent of this lane: a LINKAGE DATA element holding bytes faults the
    same way on BASE and HEAD (q3-fn-arg-linkage, byte-identical), while a WS
    DATA scalar works (q3-fn-arg-wsdata: 1 on both). Backlog (DEBT) row: the
    element-read path for FUNCTION arguments ignores the parameter kind.
N4. Stale evidence file: T/datagroup/r1/head-matrix-eval.txt shows
    w-bytes-shared = 9 at default, -O 0 and b0 (file written 08:21, before
    commit b07d4c6d2 at 08:26). My HEAD build gives 1 for the same program
    (q3-bytes-shared, all three modes) and the suite's shared_b0 cell passes.
    Regenerate the head matrix at ff3775605 so the report's evidence matches
    its table.
N5. q1-map-after (MAP-OF binder, no homonym, read after END-PERFORM): BASE
    default compiles (7) but BASE -O 0 fails `[BE-CPS-WF] Free variable in
    CPS (compiler bug): VD`; HEAD refuses CBL-85 at every level. The program
    is ill-formed on BASE (dead free variable hidden by the optimiser), so
    the new refusal is not a regression, but its message is wrong for an
    unbound name. Backlog.
N6. Code (Q6): single lowering path kept (one bind_src site; one ListUpdate
    helper with ?raw; comments and .mli entries present and accurate for the
    ListUpdate change and the lane34_binder_kind export). Minor: the dead
    `is_pattern_bound && is_data_bound` disjunct (B1); `data_table_wrap`
    computes a placeholder `PIData (* unused *)` when raw_store is true,
    fold it into the raw_store branch; the src_is_data_value comment must be
    corrected with B1.
N7. Test convention (pre-existing from lane 72): the suite finds pluc with
    `command -v pluc` on PATH. Under `direnv exec` that is the nix pluc
    (verified: /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
    in both worktrees), but the common rules ask for the exact path.

# Verified

Q1 (false refusals): see B1. Probes q1-call-rewrite{,-shared,-para},
q1-map-homonym, q1-match-binary: BASE compiled and evaluated to 7 at
default/-O 0/b0; HEAD refuses [CBL-85] at default/-O 0/-O 1/-O 3/b0.
Holds-probes show the moved values are "xyz" (bytes), "zzz" (bytes), 6
(integer).

Q2 (coverage): HEAD refuses with the exact text
`<file>:<line>:<col>: error: [CBL-85] cannot MOVE a USAGE DATA value into the group GD; MOVE it into a USAGE DATA item or a PIC field.`
at the MOVE statement's start, pasted and shared (M performed twice),
default/-O 0/b0, for: SELECT KEY-HASH name (q2-sel 30:12, q2-sel-shared
34:12), MAP-OF BYTESTRING TO DATA value binder (q2-map 26:16), MATCHING
no-PIC bind (q2-match 27:20), CALL map-value-of-key RETURNING PIC X name
(q2-call 27:12), FUNCTION LIST-DATA (q2-fn-list 27:12), FUNCTION TAIL-LIST
(q2-fn-tail 27:12); the author's suite adds B-DATA, I-DATA, CONSTR-DATA,
SCRIPT-PARAMETERS (56/56 on HEAD). BASE compiled all of these and ran to 7
(silent no-op). Exclusions byte-identical BASE vs HEAD (cmp) at all three
modes and evaluating to 7: UTXO-REFERENCE SELECT (q2-utxo), MAP-OF INTEGER
binder (author's cell), FUNCTION LENGTH-BYTESTRING (q2-fn-len),
PIC X-converted MATCHING bind (q2-match-picx). Dynamic-subscript DATA
element (q2-elem-dyn) refuses identically on BASE and HEAD (lane 72). Data
sources into a USAGE DATA scalar stay byte-identical and round-trip
(q2-call-into-data-ok: 1). Exclusion correctness: MAP-OF INTEGER binder and
LENGTH-BYTESTRING are integer values (not Data); the UTXO binder is a Data
term (N1).

Q3 (ITEM B): with `MOVE "abc" TO WS-T(2)` (WS USAGE DATA OCCURS 3), BASE
faults `Type mismatch: Expected integer constant` in every cell below; HEAD
evaluates to 1 at default/-O 0/b0 (and -O 1/-O 3 for q3-bytes-dataequals):
data-equals via a DATA scalar (q3-bytes-dataequals) and directly on the
element (q3-bytes-dataequals-direct); `IF WS-T(2) = "abc"` true and
`= "abd"` false (q3-bytes-compare, -neg); MOVE to PIC X and compare
(q3-bytes-to-picx); PIC X scalar source (q3-picx-compare); FUNCTION
APPEND-BYTESTRING result (q3-fnbytes); Data source DN(3) then MOVE to PIC 9
(q3-data-to-pic9); shared path with write+read inside M performed twice
(q3-bytes-shared) and write in M, read after the PERFORMs
(q3-bytes-shared-readafter); PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3 with
dynamic subscript, read at exit (q3-loop-dyn); mixed kinds in one table
(bytes at 1, int at 2, Constr at 3; q3-mixed). Integer writes: byte-identical
to BASE and 1 (q3-int-compare, q3-int-to-pic9, q3-int-shared,
q4-data-int-only). Malformed twins reject: bytes element compared with an
integer faults unIData (q3-bytes-compare-int-twin); integer element moved to
PIC X faults unBData, byte-identical to BASE (q3-int-to-picx-twin). This
matches USAGE.md:655-660 ("a written DATA item takes its writes' kind").
FUNCTION argument: N3.

Q4 (collateral): own cmp spot-checks, BASE vs HEAD at default and b0:
12 tracked programs with subscripted table writes (sweep-results.txt:
SAME=22 DIFF=0 BOTHFAIL=2, the two BOTHFAIL are identical b0 PERFORM
failures) and 70 further tracked OCCURS programs (sweep2-results.txt: SAME=132
DIFF=0 BOTHFAIL=8 MIXED=0, BOTHFAIL = identical failures on both). Probe controls byte-identical: PIC 9 table
static+dynamic writes and ADD (q4-pic9-table), PIC X table (q4-picx-table),
PIC 9 table writes in a twice-performed paragraph at b0
(q4-pic9-table-shared), DATA table with integer-only writes
(q4-data-int-only). Author's 799-file sweep file T/datagroup/r1/sweep/
results.txt has no `:DIFF` cell. The fresh-variable order pin
(transform_utils.ml:504-510) is what keeps the static path identical; the
dynamic raw path skips `upd_newd`, which only affects programs that faulted
on BASE.

Q5 (tests): HEAD suite reg_CBL85_move_data_to_group.exe: 56/56 OK
(OUNIT_RUNNER=sequential, direnv). The HEAD test file compiled and run
against the BASE compiler in my base worktree: 20 of the 28 new cells fail
on BASE (12 refusal cells "compiled clean", 6 ITEM B accept cells fault, 2
bytes/Data twins fault with the BASE head instead of unIData); the 8 that
pass on BASE are the byte-identity/out-of-scope accepts and the unchanged
unBData twin, which is what they pin. Cells are value-level (pluc) and
located (exact file:line:col text).

Q6 (code): see N6. dune build @install clean on HEAD (own run).

Commands: direnv exec <wt> dune build @install -j 1 (DUNE_CACHE=disabled,
timeout); run.sh (compile x3 modes x2 compilers, cmp, pluc --timeout 60);
sweep.sh / sweep2.sh; dune build test/reg_CBL85_move_data_to_group.exe -j 1
and the exe directly in both worktrees. No lake/Lean, no push, no Midnight
files, no stash operations. Base worktree removed after the review.
