Reviewer: Claude Fable (subagent), lane 64 review r2, 2026-11-10

Lane: worktree /Users/angerman/Projects/zw3rk/cabol-occnested, branch
family/occurs-nested-20261110, HEAD 76078c868 (round-3 commits b043e8bfd,
38a7c248a, 76078c868 on top of 049723480 = b7ab9d10a + review r1). Diff
reviewed: `git diff 049723480 76078c868` (6 files, +340/-32). MAIN = 7a0dfcc8f
and b7ab9d10a each built in a detached worktree under T/occnested/review-r2/
(DUNE_CACHE=disabled, dune build @install -j 1, bounded; both removed after
the review). HEAD = the lane's _build/default/src/cabol.exe after an
incremental `dune build @install -j 1`. Evaluator:
/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc only. No full
`dune test --force`, no heavy.sh (r2 speed rules). Scratch:
T/occnested/review-r2/ (probes/, sweep/, tests.log, tests-b7ab.log).

# Verdict: REVISE

R1 is fixed and verified (values 63 / 13 at default, -O 1 and budget 0 on the
pasted and the shared path; located arity refusals at both roots; twins
reject). The two corpus programs the any-level DYNAMIC refusal now rejects
(CU-063, CU-085) have no accept path on MAIN: every context faults at the
refused read itself, so that refusal takes nothing away. But the qualified
read change introduces a regression: a qualified subscripted read that
disambiguates a same-named leaf (`INPUT-N OF REC2 (2)`, where REC2's INPUT-N
is a plain table and another INPUT-N sits under `G OCCURS > H`) evaluates
correctly on MAIN and is refused with CBL-82 on HEAD, because the new
OpQualifiedArray hook resolves the descent by the field name alone and never
consults the qualifier. That is a shape MAIN evaluated correctly that HEAD
refuses: BLOCKING. A second, smaller defect: the "DYNAMIC at any level"
claim is still false for a DYNAMIC table above a static inner table (the new
`dyn_above_outermost` scans below the outermost group, not above it), so the
docs and code do not agree exactly.

# BLOCKING findings

B1. Qualified subscripted read resolved by field name only: a working MAIN
    program is refused.
  Probe: T/occnested/review-r2/probes/QDUP.cbl (QDUP2.cbl = same with the
  declarations in the other order; QDUPCTL.cbl = control with the nested leaf
  renamed OTHER-N).
    10 DATUM.
       15 REC2.
          20 INPUT-N PIC 9(3) OCCURS 3 TIMES.
       15 G OCCURS 2 TIMES.
          20 H.
             25 INPUT-N PIC 9(3).
    COMPUTE L = INPUT-N OF REC2 (2).      GOBACK RETURNING L.
  Datum: Constr 0 [Constr 0 [List [I 1, I 2, I 3]], List [Constr 0 [Constr 0 [I 5]], Constr 0 [Constr 0 [I 7]]]]
    MAIN def: rc=0 (con data (I 2))       MAIN b0 (fn=3): rc=0 (con data (I 2))
    HEAD def/o1/b0: NOCOMPILE QDUP.cbl:30:24: error: [CBL-82] INPUT-N OF REC2 with
      subscripts cannot be read through nested OCCURS levels; qualified
      subscripted reads through nested groups are not supported
    QDUP2 (G first, REC2 second): same — MAIN (I 2) at def/b0, HEAD refused.
    QDUPCTL (no same-named nested leaf): (I 2) on both compilers at def/b0.
  Cause: src/cps/transform_expr.ml:10251-10268 — the OpQualifiedArray arm
    calls `Field_resolver.find_occurs_descent ... field` with `field` only;
    `record` is never used to pick the declaration, and the resolver returns
    the first same-named occurrence with an OCCURS above it (the nested one),
    so the legacy qualified lowering at :10268 ff. (which does resolve
    `record` and worked here) is bypassed and :10389-10396 refuses.
    The hook must resolve the qualifier first (e.g. only consult the descent
    when `record` is an ancestor of the nested occurrence, or resolve the
    leaf through `resolve_qualified_field` and compare the declaration), and
    a value cell for the disambiguating read must be added. The pre-existing
    qualified direct-child lowering is itself broken (see N1), which also
    argues for routing qualified reads through the descent rather than
    refusing them, but that is the author's call; the regression is not.

# REVISE-required finding

R2-1. "DYNAMIC at any level" still misses a DYNAMIC table above a static inner table.
  Probe: probes/DYNOUTSTAT.cbl
    10 DATUM.  15 G OCCURS DYNAMIC.  20 H OCCURS 2 TIMES.  25 INPUT-N PIC 9(3).
    COMPUTE L = INPUT-N(1, 2).
  Datum: Constr 0 [List [Constr 0 [List [Constr 0 [I 11], Constr 0 [I 12]]], Constr 0 [List [Constr 0 [I 21], Constr 0 [I 22]]]]]
    HEAD def/o1/b0: compiles, rc=6 Type mismatch: unConstrData((List [...]))  (not refused)
    MAIN def/o1/b0: same fault.
  USAGE.md:530-533 and the cabol.md CBL-82 entry say a descent crossing a
  DYNAMIC table "at any level (an outermost or middle DYNAMIC group, ...)" is
  a located compile error; this outermost DYNAMIC group is not refused.
  Cause: src/cps/field_resolver.ml:424-440 — `above` is outermost-first, and
    `drop_through` returns the elements AFTER `outermost`, i.e. the groups
    below it toward the leaf (already covered by the `build` blocker), never
    the ancestors above it. With statics = [H], outermost = H, the DYNAMIC G
    above it is not seen; the descent then takes the direct-child legacy path
    with group_path [G; H] and faults like MAIN. Fix: scan the prefix of
    `above` before `outermost` (and keep the dynamic-base check); add a cell
    for `G OCCURS DYNAMIC > H OCCURS n > leaf`. No regression (MAIN faults),
    but the register claim is false for this shape and the code comment
    describes behaviour the code does not have.

# Nonblocking notes

N1. The legacy qualified direct-child lowering is broken on MAIN and HEAD
    alike: `INPUT-N OF G (2)` with `15 G OCCURS 2 TIMES. 20 INPUT-N`
    (probes/QFLAT.cbl) compiles and faults rc=6 unConstrData((List [Constr 0
    [I 5], Constr 0 [I 7]])) on both, byte-identical. `INPUT-N OF DATUM (2)`
    dies with the unlocated `[BE-CODEGEN] Cannot resolve field 'INPUT-N' in
    record 'DATUM'` on both. Pre-existing; backlog. The author's rationale for
    refusing rather than routing ("the qualifier cannot select among
    same-named declarations here", transform_expr.ml:10252-10259) is only in
    the code comment; the r3 report does not state it.
N2. The `IN` qualifier form with a subscript (`INPUT-N IN H (1)`,
    probes/N1INQUAL.cbl) is a `[CABOL-SYNTAX-ERROR]` at 28:34 on both
    compilers: there is no IN form to refuse or route.
N3. CU-063 and CU-085 now fail to compile (located CBL-82 at
    CU-063-zklogin-aiken.cabol:208:21 `PROOFS cannot be read through DYNAMIC
    group PROOFS` and CU-085-merkleized-validator.cabol:245:21
    `DELEGATED-REDEEMERS cannot be read through DYNAMIC group
    DELEGATED-REDEEMERS`). Their recorded mechanical route (`cabol parse`,
    VERIFICATION.md) still exits 0 on HEAD, so the corpus ledger state
    "parsed-clean" is unchanged; whether the compile-status change needs a
    LIMITATIONS/ledger note is the controller's call. Value evidence is in
    "What I verified" (3).
N4. The author's r3 report is still "IN PROGRESS" and does not contain the
    sweep's two RCDIFF rows' value evidence (it cites the DYNTAG shape probe
    only); this review supplies it.
N5. reg_WOB cells remain Eval_reference-backed (as r1 N4); the author's r3
    pluc matrix (T/occnested/r3/matrix.txt) and mine agree on all values.

# What I verified

(1) R1. probes/res_r2.txt, real pluc, HEAD def / -O 1 / budget 0 (b0 rows
show fn=3 shared markers, direct variant fn=0):
  OO3  `10 G OCCURS 2 TIMES. 15 H OCCURS 2 TIMES. 20 J OCCURS 2 TIMES. 25 INPUT-N`
       INPUT-N(2,1,2)*10 + INPUT-N(1,2,1) = 63 / 63 / 63; OO3DIR (direct,
       variable K=2: INPUT-N(K,1,K)*10+INPUT-N(1,K,1)) = 63 / 63 / 63.
       MAIN: rc=6 unConstrData((List ...)) at def/o1/b0.
  OOBASE2A `10 G OCCURS 2 TIMES. 15 H OCCURS 3 TIMES. 20 INPUT-N` INPUT-N(1,3)
       = 13 / 13 / 13; MAIN rc=6.
  Twins (HEAD, all three modes): OO3 short inner list -> headList: empty
       list; OO3 element `Constr 0 [I 5]` in place of a group -> unListData((I
       5)); OO3 inner elements `I n` -> unConstrData() empty Data; OOBASE2A
       short -> headList: empty list; OOBASE2A elements `I n` -> unConstrData()
       empty Data. MAIN faults on all.
  Arity, located at the read, def/o1/b0: OO3U INPUT-N(1,2) -> `[CBL-82]
       INPUT-N needs 3 subscripts (one per OCCURS level: G, H, J); got 2`;
       OO3W (1,2,1,1) -> `... got 4`; OOBASE2B INPUT-N(2) -> `needs 2 subscripts
       (one per OCCURS level: G, H); got 1`; OOBASE2W (1,2,3) -> `... got 3`.
       MAIN compiles all four and faults.
  Controls unchanged from r1: N1A 5, D3 7, OO2A 21, LEAFOCC2 12, MULTI 285,
       COMBOPAD 9 (fn=3 at default too), FLATA 5 on both compilers and
       byte-identical MAIN vs HEAD; QFLAT byte-identical.

(2) Qualified reads. `INPUT-N OF H(1)` (N1QUAL): HEAD located `[CBL-82]
INPUT-N OF H with subscripts cannot be read through nested OCCURS levels; ...`
at 28:24, def/o1/b0; MAIN compiles and faults rc=6. `INPUT-N OF DATUM (1)` and
`INPUT-N OF G (1)`: HEAD the same CBL-82; MAIN unlocated BE-CODEGEN. `IN` form:
syntax error on both (N2). No qualified NESTED form evaluated correctly on
MAIN. The refusal is justified only for those; it is not justified where the
qualifier names a different, working declaration (B1).

(3) CU-063 / CU-085 on MAIN 7a0dfcc8f (probes/corpus_eval.sh; the UPLC
compiled by MAIN at default and at budget 0; redeemers = TxInfo field 9):
  CU-085 (`DELEGATED-REDEEMERS OCCURS DYNAMIC > RDMR-PAIR TAG 0 > PAIR-PURPOSE`,
  read `PAIR-PURPOSE (WS-DELEGATED-INDEX)` at :245, the only path to the
  ACCEPT at :294):
    ledgerMap1  redeemers Map [(Constr 2 [Constr 1 [B #20x28]], Constr 0 [I 7])],
                redeemer Constr 0 [I 0, I 0], datum Just (Constr 0 [I 7])
                -> rc=6 Type mismatch: unConstrData((Map [...]))
    ledgerMap2  two entries, index 1 -> rc=6 unConstrData((Map [...]))
    listShape1/2 (the artifact's own assumed List-of-Constr-0 pairs shape)
                -> rc=6 unConstrData((List [...]))
    listMismatch -> rc=6 unConstrData((List [...]))
    emptyMap    -> rc=6 unConstrData() empty Data
    datumNothing -> rc=6 error term (the :219 REJECT, before the read)
    negIndex    -> rc=6 error term (the :227 REJECT, before the read)
    budget 0 twins: same faults.
  Every path that reaches ACCEPT passes the :245 read, and that read faults
  on every redeemers shape (Map and List); the only rejections before it are
  the explicit REJECTs. CU-085 has no accept path on MAIN; the refused read
  cannot be avoided by a valid transaction.
  CU-063 (`PROOFS OCCURS DYNAMIC > PROOF TAG 0 > PROOF-PI-A`, read
  `PROOF-PI-A (1)` at :208, first statement; the program ends in an
  unconditional REJECT at :246 by design):
    fourLegs (non-empty proofs, blake2b_224(key) in signatories, validity
      upper open Finite 1000 = MAX-EPOCH) -> rc=6 unConstrData((List [Constr 0
      [B #01, B #02, B #03]])); emptyProofs -> rc=6 unConstrData() empty Data;
      noSigDefaultRange -> same read fault; budget 0 -> same.
  CU-063 has no accept path on MAIN (and none by construction). Neither
  program is BLOCKING under (3). `cabol parse` still exits 0 for both on HEAD.

(4) Tests. HEAD 76078c868: reg_WOB_occurs_index 19/19 OK,
reg_CBL58_perform_occurs_capture 11/11 OK (OUNIT_RUNNER=sequential, pluc
present). The HEAD test files run against MAIN 7a0dfcc8f: reg_WOB fails
every lane-64 and lane-64r3 cell (base-root (2,1,2)=12 and (1,3)=13 rejected
with `unConstrData: expected Constr Data`; base-root arity, outer-dynamic and
qualified refusals "compiled clean"; nested literal/dynamic/depth3/oo and the
shared-PERFORM cell as in r1); reg_CBL58 combo cell fails (`got 6 ...
unConstrData((List ...))`). Against b7ab9d10a (the lane before round 3): reg_WOB 19 cells, 5 fail - all
five lane-64r3 cells (base-root (1,3)=13 rejected `unConstrData: expected
Constr Data`, base-root 3-level errors, base-root arity / outer-dynamic /
qualified refusals "compiled clean"); reg_CBL58 11/11 OK there, as expected:
round 3 added no reg_CBL58 cell and b7ab9d10a already carries the nested-read
fix the combo cell checks (it fails on MAIN only). So the new cells
discriminate round 3 from both b7ab9d10a and MAIN.
Docs/code agreement: USAGE.md:519-537 and the cabol.md CBL-82 entry match the
emitted messages and the base-root count; the "at any level" DYNAMIC claim
is not exact (R2-1); the register's "Each refused form had no working value
on any compiler" is false for B1.

(5) Rest of the diff. field_resolver.ml: `Table of string` (count payload
removed as asked), `record_group_desc` now also matches a DYNAMIC root,
seeded base root is the outermost level (:398-408), DYNAMIC-base and
no-static DYNAMIC refusals (:441-458) verified by probes DYNBASE / DYNOUTER /
DYNMID3 / DYNBASEDIR / DYNDIRECT / DYNDIRECT2 / DYNDIRDATA (all located
CBL-82 on HEAD; all fault rc=6 on MAIN, including the direct-child reads
under a DYNAMIC group, so no DYNAMIC-group element read ever worked on
MAIN). A leaf carrying its own OCCURS DYNAMIC (DYNLEAF `15 INPUT-N PIC 9(3)
OCCURS DYNAMIC`, INPUT-N(2)) still reads 7 on both compilers. transform_expr.ml:
`outer_name` falls back to `param_name` for the base root (message "G, H, J"
verified). Sweep: the author's r3 sweep (760 files, default and budget 0)
shows 646 SAME, 93 BOTHFAIL, 17 SAME+BOTHFAIL(b0), 2 RCDIFF (CU-063, CU-085,
explained above), 2 dual timeouts (CU-132, CU-229; byte-identical in r1
under a 580 s bound). My own default-budget sweep with the r2 compilers
(sweep/results.txt, 760 files, 60 s bound, 4 workers): 662 SAME, 93 BOTHFAIL
(identical rc and first diagnostic), 2 RCDIFF = CU-063 and CU-085 (HEAD
CBL-82, explained in (3)), CU-132 and CU-229 both hit the bound (byte-identical
in r1 under 580 s; untouched by round 3), CU-181-marlowe-example MAIN 0 / HEAD
124 under the 60 s bound - recompiled under 580 s: both compile, 372167 bytes each, byte-identical (the 124 was host load). Lane commits b043e8bfd, 38a7c248a, 76078c868 signed,
configured identity. Lane worktree has three untracked author artifacts
(`_HEAD_PLACEHOLDER.{def,o1,b0}.log`) at the root; harmless, should be removed.
