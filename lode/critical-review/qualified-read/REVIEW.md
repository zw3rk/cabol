Reviewer: Claude Fable (subagent), lane 70 review r1, 2026-11-11

Lane: worktree /Users/angerman/Projects/zw3rk/cabol-qualread, branch
family/qualified-read-20261111, HEAD 15b07b404 (5 commits over BASE
25b018ee2: 364a53602 f39f52fc5 84dc4be74 a695ee481 15b07b404; all
signed, `%G?` = G). Read-only review; no lane files changed. BASE was
built from a detached worktree of 25b018ee2 under
T/qualread/review-r1/base-wt (removed after the review; `git worktree
prune` run). Evaluator: /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
(reports `pluc version 0.2.0`). Evidence: T/qualread/review-r1/
(gen.py, run.sh, probes/*.cbl + *.datum + manifest.txt, results.txt,
results-collapsed.txt, out/, sweep/, head-wob.log, base-wob.log,
head-cbl77.log, head-registers.log).

# Verdict: ACCEPT

No BLOCKING findings. Every qualified subscripted read I probed yields
the value of the unqualified read of the declaration the qualifier
selects, at default (-O3), -O1 and budget 0 (shared PERFORM body,
`__cabol_perf_fn_` present) and in an over-budget paragraph at the
default budget; every malformed-datum twin rejects with the same pluc
status and the same fault head as the unqualified read; every
unqualified read I compiled is byte-identical to BASE; the author's
799-file sweep claim checks out against its own evidence and against my
own 44-cell cmp spot check; the regressions fail on BASE.

# BLOCKING findings

None.

# Nonblocking notes

N1. The new tests evaluate with `pluc` from PATH (test/reg_WOB_occurs_index.ml
    lane70_pluc_path / lane70_eval_pluc, `Sys.command "pluc --timeout 60 ..."`,
    fail-closed when absent). The common rules ask for the exact store
    path in tests and evidence. Under `direnv exec` the PATH `pluc` is
    the store binary (verified: `command -v pluc` =
    /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc),
    so the suite is correct today; pin the path (or honour a
    CABOL_PLUC override) in a follow-up so a stray PATH pluc cannot
    silently change the oracle.

N2. Two doc comments are stale after commit f39f52fc5 rerouted the
    LINKAGE flat qualified leaf:
    - src/cps/transform_expr.ml:11609-11617 (`lower_flat_occurs_element_from`
      header): "LINKAGE flat leaves keep the legacy anchored lowering in
      [legacy_flat_qualified_read]" -- they do not; the OpQualifiedArray
      arm (`No_occurs_above` / `Some leaf_result`, ~10135-10160) lowers
      them through `field_access_from_result` + PUnListData +
      `lower_flat_occurs_element_from`.
    - src/cps/transform_expr.ml:11992-11998 (`legacy_flat_qualified_read`
      header): "Kept byte-for-byte for flat LINKAGE leaves" -- it is now
      reached only when neither `resolve_qualified_field` nor
      `ws_qualified_chain` resolves (probes BADQ2 `INPUT-N OF TX (2)`,
      BADQ3 `NOSUCH OF REC2 (2)`: `[BE-CODEGEN] Cannot resolve field ...`,
      identical text on HEAD and BASE). ~120 lines kept solely to
      preserve an unlocated diagnostic; a located CBL-7x/82 refusal
      would be smaller and better. Backlog.

N3. Duplication (pre-existing, now more visible): the dynamic-index
    fix-combinator walker exists in four copies
    (`lower_flat_occurs_element_from`, `lower_direct_occurs_child`,
    `transform_nested_occurs_read`, `legacy_flat_qualified_read`),
    ~60 lines each. The lane moved code verbatim (sweep-proven), which
    was the right call for byte identity; factoring the walker is
    backlog, not lane 70.

N4. WORKING-STORAGE same-named subordinates: `T OF G (2)` with
    `01 G. 05 T PIC 9 OCCURS 3 TIMES VALUE 4.` and `01 H. 05 T ...`
    refuses `[CBL-77] T is ambiguous (T OF G, T OF H); qualify it` on
    HEAD (BASE: unlocated `[BE-CODEGEN] Cannot resolve field 'T'`;
    probe WDUPQ). COBOL would read 4 here: the WS qualified path
    (`ws_qualified_chain` -> `lower_flat_occurs_element ctx field`)
    resolves the bare WS binding, so the qualifier cannot select among
    WS duplicates. Safe (a refusal, never a wrong value) and strictly
    better located than BASE, but it is a language gap worth a
    lode/GAPS.md line. The CBL-77 pin repoint (Q5) records exactly this.

N5. Pre-existing, out of lane 70's scope, identical on HEAD and BASE
    and for qualified/unqualified alike (for the owners of the loop
    and MOVE seams; probes under T/qualread/review-r1/probes/):
    - LUU1/LUU/LUQ: inline `PERFORM UNTIL K = 2 / ADD 1 TO K / ADD
      INPUT-N(K) TO L / END-PERFORM` in a performed paragraph returns
      L = 0 on the pasted path (def and -O1), 24 (correct, two
      PERFORMs) only at budget 0. Same on BASE. Lane 68 area.
    - LTU/LAU (and the Q twins) at budget 0: `PERFORM 3 TIMES ... END-PERFORM`
      and `PERFORM WITH TEST AFTER UNTIL ... END-PERFORM` in a shared
      paragraph make `GOBACK RETURNING L` yield `(con unit ())` instead
      of 132; def/-O1 give 132. Same on BASE. Lane 68 area.
    - DMVU/DMVQ: `MOVE DN(2) TO WD` with `DN USAGE DATA OCCURS 3` and
      `01 WD USAGE DATA` applies unIData to the element (faults on
      `Constr 3 [I 200]`); the MOVE M2 raw-Data rule has no array arm.
      Same on BASE for the unqualified form; the qualified form now
      agrees with it (parity, as required).
    - MBXQ/MB9Q: the type checker resolves a qualified MOVE destination
      `ARR OF G (2)` by the other same-named declaration (TYPE003 /
      TYPE004 on both compilers).
    - Wrong Constr tags are not checked by either form (MTFQ/MTDQ/MTNQ
      read 22/22/7 like the unqualified MTFU/MTDU/MTNU): the reader
      destructures with unConstrData + sndPair and ignores the tag.
      Parity holds; strictness policy is not lane 70's.
    - `LENGTH OF BS OF REC2 (2)` / `LENGTH OF BS(2)` is a
      CABOL-SYNTAX-ERROR on both compilers (no subscripted LENGTH OF).

# What I verified

## Q1 Values (T/qualread/review-r1/results.txt; 198 probes x {HEAD,BASE} x {def,o1,b0} = 1188 cells)

Every row of the author's matrix reproduced independently with my own
sources and datums; in every HEAD cell the qualified value equals the
unqualified read of the selected declaration at def, -O1 and b0
(fn=3 at b0, fn=0 pasted). Selected cells (HEAD def/o1/b0 agree
unless noted; BASE in brackets):

- Flat leaf `INPUT-N OF REC2 (2)` (REC2 + same-named nested INPUT-N
  under G OCCURS): COMPUTE 22 [BASE: `(con data (I 22))`]; declaration
  order reversed (FQR) 22; MOVE+100 122 [BASE fault `Expected integer
  constant`]; IF `= 22` 1 / `= 99` 9; `>` 1; `NOT = 33` 9; `= K` 1;
  `(1)+(2) = 33` 1 [BASE fault]; GOBACK RETURNING raw `(con data (I 22))`
  parity with FRU; FUNCTION ADD-INTEGER 122; FUNCTION LESS-THAN-INTEGER 1.
- Direct child `15 REC2 OCCURS 3 TIMES. 20 INPUT-N`: COMPUTE/MOVE/IF/
  FUNCTION 22/122/1/122 [BASE: `unConstrData((List ...))` fault].
- Nested `INPUT-N OF H (2)` and `INPUT-N OF G (2)` (qualifier at either
  ancestor level): 7 [BASE: CBL-82 refusal]; MOVE 107; IF 1; FUNCTION
  107; GOBACK raw `(con data (I 7))`.
- Double nested `INPUT-N OF H (2, 1)` 21, `INPUT-N OF G (1, 2)` 12.
- QDUP shapes: on the dup layout `INPUT-N OF H (1)` reads the nested 5
  and `INPUT-N OF G (2)` the nested 7 (never REC2's 11/22); reversed
  order (QDUPHR) 7. CBL-77 ambiguous: `INPUT-N OF DATUM (2)`,
  `INPUT-N OF SCRIPT-INFO (2)`, bare `INPUT-N(2)` refuse
  `[CBL-77] ... is ambiguous (INPUT-N OF REC2, INPUT-N OF H); qualify it`
  on both compilers, identical text.
- Flat leaf under an intermediate group (`15 REC2. 20 SUB. 25 INPUT-N
  OCCURS 3`): `INPUT-N OF SUB (2)` 22 [BASE Data], `INPUT-N OF REC2 (2)`
  22 [BASE BE-CODEGEN].
- Group element `REC2 OF DATUM (2)` (REC2 OCCURS) via data-equals: 1.
- PIC X (`XN PIC X(3)`, datum B #414141/#424242/#434343): MOVE then
  `WX = "BBB"` 1; `= "BBB"` 1; `= "AAA"` 9; `NOT = "AAA"` 1;
  `XN OF REC2 (1) = XN OF REC2 (1)` 1; `(1) = (2)` 9; `(3) = WX` 1
  [BASE: BE-CODEGEN]; nested `XN OF H (2) = "EEE"` 1; MOVE nested 1;
  FUNCTION EQUALS-BYTESTRING 1; APPEND-BYTESTRING into PIC X(6) 1.
  [BASE: `Expected bytestring constant` faults.]
- USAGE BYTE-STRING (`BS PIC X(3) USAGE BYTE-STRING OCCURS 3`): MOVE
  then compare 1; direct IF 1 [BASE faults].
- USAGE DATA: `CALL "data-equals" USING DN OF REC2 (2) EXPECTED` 1,
  negative twin 9; GOBACK raw `(con data (Constr 3 [I 200]))` parity.
- LINKAGE vs WS: WS table `WXN OF TBL (2)` COMPUTE 22, MOVE 122, IF 1
  [BASE: BE-CODEGEN]; WS group-under-group `WXN OF SUB (2)` and
  `WXN OF TBL (2)` 22; WS PIC X table IF and MOVE 1.
- OCCURS DYNAMIC: flat DYNAMIC leaf `INPUT-N OF REC2 (2)` 22 and MOVE 122
  (= unqualified DYFU/DYFMU) [BASE Data / fault]; direct child of a
  DYNAMIC group and nested-under-DYNAMIC qualified reads refuse
  `[CBL-82] ... cannot be read through DYNAMIC group ...` with the same
  text as the unqualified reads (DYDQ/DYDU, DYNQ/DYNU); TAG twin the
  same (TAGQ/TAGU).
- Variable subscripts: WS K (flat/direct/nested/double, both positions)
  22/22/7/21/12; LINKAGE index `INPUT-N OF REC2 (IDX)` 33 (idx_is_data
  path); qualified index `INPUT-N OF REC2 (INPUT-N OF REC2 (1))` 22.
- Loops: PERFORM VARYING sum 132 (two PERFORMs); PERFORM n TIMES 132 at
  def/-O1 (b0 unit on both forms and both compilers, N5); PERFORM WITH
  TEST AFTER 132.
- SEARCH WHEN (lane 65): LINKAGE `G OCCURS 2 TIMES INDEXED BY GI` with a
  same-named flat INPUT-N under REC2: `WHEN INPUT-N OF G (GI) = 7 COMPUTE
  L = GI` gives 2, `= 8` hits AT END 9 [BASE: unConstrData fault]; WS
  `WXN OF TBL (TI)` 2.
- Over-budget (800 `ADD 0 TO K` pads, default budget, fn=3): flat 22,
  direct 22, nested 7, MOVE 122, PIC X IF 1.
- MINTING map group (`SCR-MINTED-VALUE FIELD-INDEX MINT OCCURS 5 TIMES`,
  `QUANTITY OF SCR-MINTED-VALUE (1)/(2)`): 107/109 = unqualified
  [BASE: `unConstrData((Map ...))` fault]; HEAD qualified and
  unqualified UPLC byte-identical at def/o1/b0.
- Byte identity qualified vs unqualified on HEAD for every same-layout
  pair (FQ1/FU, NQ/NU, NGQ/NU, DBQ/DBU, DQ/DU, NMQ/NMU, NIQ/NIU,
  NFQ/NFU, NRQ/NRU, VNQ/VNU, VBQ/VBU, VBQ2/VBU2, LUQ/LUU, GRQ/GRU,
  MSNQ/MSNU, MKNQ/MKNU, MSIQ/MSIU, MTNQ/MTNU, MAPQ/MAPU, MAPQ2/MAPU2,
  WQ/WU, WMQ/WMU, WIQ/WIU, WXQ/WXU, WXMQ/WXMU, WSRQ/WSRU, MB88NQ/MB88NU):
  81/81 cells `cmp` identical. (The 9 DIFF cells in my first pass were
  pairs with different datum layouts, XNQ/XNU, XNMQ/XNMU, SRQ/SRU, not
  compiler differences.) "One lowering path" holds at the byte level.

## Q2 Strictness twins (same datum, U on the unique layout, Q on the dup layout)

Same pluc status and same fault head on HEAD for every twin:
short flat list `headList: empty list` (MSFQ/MSFU; also at a variable
subscript, `tailList: empty list`, MVSQ/MVSU); short direct list
`headList: empty list` (MSDQ/MSDU) [BASE qualified diverged:
`unConstrData((List [Constr 0 [I 11]]))`]; short outer nested list and
empty inner Constr (MSNQ/MSNU, MSIQ/MSIU); wrong element kind flat
`unIData((B #bb))` for COMPUTE, MOVE and IF (MKFQ/MKFU, MKFMQ/MKFMU,
MKFIQ/MKFIU) [BASE qualified COMPUTE silently returned `(con data (B
#bb))`, now rejected]; direct element not a Constr `unConstrData()
failed: empty Data` (MKDQ/MKDU); nested element and nested leaf kinds
(MKNQ/MKNU, MKLQ/MKLU); record not a Constr (MLFQ/MLFU); Map in place of
List `unListData((Map ...))` (MMFQ/MMFU); PIC X leaf fed an integer
`unBData((I 22))` (MXKQ/MXKU). Wrong Constr tags accept on both forms
(N5).

## Q3 Collateral

- Author sweep (T/qualread/r1/sweep/results.txt): 799 rows = 799
  files.txt; def:SAME 670, b0:SAME 651, DIFF 0, RCDIFF 0; 148 BOTHFAIL
  rows (LINK004 77, MIDNIGHT-PRODUCT-ENVIRONMENT 19, NAMING003 16,
  MIDNIGHT-PRODUCT-INPUT 8, CBL-82 2, CBL-62 2, syntax 2, DATA005 1,
  TARGET-UNSUPPORTED 1) plus 19 `def:SAME b0:BOTHFAIL(rc=1,diag-differ)`
  rows: I diffed the saved HEAD/BASE b0 logs for two of them
  (curve_stableswap, CU-044) after stripping scratch paths; each is
  the same single line `CPS transformation error: cannot lower PERFORM
  of ...: it may halt and the caller continues; please restructure` on
  both compilers. The saved logs do not show what the author's
  classifier saw as differing (nonblocking; the label is a sweep-tool
  artefact, both compilers refuse the same way, def is SAME).
- My own cmp spot check (T/qualread/review-r1/sweep/): 22 tracked
  sources with OCCURS / qualified reads (examples/aiken, complex,
  opshin, plutarch, pluts, plutustx, scalus, nft-minting-example) x
  {def, b0}: 44/44 byte-identical HEAD vs BASE.
- Unqualified probe programs: 264/264 cells (every *U probe x
  {HEAD,BASE} x {def,o1,b0}) byte-identical HEAD vs BASE, including the
  multiply-bound MOVE cases.
- Multiply-bound MOVE (`compute_cbl62_multiply_bound`: a name declared
  twice or bound by an 88 is multiply-bound): MBLU (LINKAGE `XN PIC X(3)
  OCCURS 3` plus `88 XN VALUE 1`; `MOVE XN(2) TO WX`) keeps BASE's
  integer fallthrough verbatim: `unIData((B #424242))` fault on HEAD
  and BASE, bytes identical at def/o1/b0. MBLNU (PIC 9 twin) 122 on
  both, bytes identical. MB88U/MB88NU (WS tables) likewise identical.
  The qualified twins MBLQ `MOVE XN OF REC2 (2) TO WX` now unwrap by the
  selected declaration's PIC: HEAD 1 (BASE faulted `Expected bytestring
  constant`); MBLNQ 122 (BASE `Expected integer constant`). The
  author's claim that no working BASE behaviour existed for a qualified
  MOVE source is confirmed by code: BASE's `src_needs_unwrap`
  (src/cps/transform.ml ~2165) had no OpQualifiedArray arm, so
  `src_unwrap_primop` (and its exempt branch) was never consulted for
  that shape; the destination was bound to raw Data.

## Q4 Lane 64 interaction

- Arity: `INPUT-N OF H (1)` and `(1, 1, 1)` on the double shape, and
  `INPUT-N OF H (1, 1)` on the single-nested shape, refuse with the
  located unqualified text: `ARQ1.cbl:28:24: error: [CBL-82] INPUT-N
  needs 2 subscripts (one per OCCURS level: G, H); got 1` (same
  line:col and text as ARU1; BASE gave the generic "qualified
  subscripted reads through nested groups are not supported").
- DYNAMIC (outer, direct-child, base-like) and TAG descents refuse
  located with the same text as the unqualified read (DYDQ/DYDU,
  DYNQ/DYNU, TAGQ/TAGU). The flat DYNAMIC leaf reads (DYFQ 22 =
  DYFU), matching lane 64's "a leaf carrying its own OCCURS DYNAMIC
  still reads".
- Register and USAGE: lode/language-family/corpus-translation-2026-09-17/sections/cabol.md
  CBL-82 now says a well-supplied qualified nested read reads the
  value and a wrong count or blocked descent refuses the same way
  (lane 70, 2026-11-11); USAGE.md:545-553 says the same. Both match
  the probes. The lane 64 historical evidence sentences remain
  truthful as history. Test names updated ("lane64r3: qualified nested
  reads value/blocked"); the blocked cell (TAG) still asserts the
  located message. `make test-register-numbers` passes (no duplicate
  rule numbers).

## Q5 Tests

- HEAD: reg_WOB_occurs_index.exe 25/25 (OUNIT_RUNNER=sequential,
  under direnv); reg_CBL77_ambiguous_names.exe 134/134 with
  CABOL_REVIEW_CLI pointing at the HEAD exe (without it the suite
  fails closed by design, 68 "require CABOL_REVIEW_CLI" failures).
- Discriminating: I built the HEAD test/reg_WOB_occurs_index.ml
  against the BASE compiler in the detached worktree:
  `FAILED: Cases: 25 Tried: 25 Errors: 1 Failures: 3` -- the four lane 70
  cells fail on BASE: "lane64r3: qualified nested reads value/blocked"
  (CBL-82 refusal on BASE), "lane70: qualified reads equal unqualified
  on real pluc" (first failing cell `flat-qualified-compute opt=O3:
  pluc value`), "lane70: qualified reads share at budget 0", "lane70:
  malformed datums reject as unqualified" (`wrong-kind-flat: status
  parity`, BASE accepts the B #bb element). Cells are real-pluc values
  at default and -O1, plus a forked b0 child for four cells, plus
  status-and-fault-head parity for the malformed twins. The base-wt
  test file was restored before the worktree was removed.
- CBL-77 pin repoint (test/reg_CBL77_ambiguous_names.ml
  test_r3_subscript_gap): legitimate. It still asserts a refusal
  (status <> 0) and now the located `[CBL-77]` instead of the unlocated
  backend crash `[BE-CODEGEN]`; the pinned pre-lane-39 BASE vector keeps
  `BRefuses "[BE-CODEGEN]"`. Not a weakened assertion. It does document
  the WS-duplicate gap in N4.

## Q6 Code quality

- Single lowering path: the OpQualifiedArray arm
  (src/cps/transform_expr.ml ~10108-10160) dispatches on lane 64's
  `find_occurs_descent_qualified`: Unsupported -> same located CBL-82;
  single `Field` step -> `lower_direct_occurs_child`; multi-step ->
  `transform_nested_occurs_read`; No_occurs_above -> LINKAGE leaf via
  `field_access_from_result` + PUnListData + `lower_flat_occurs_element_from`,
  WS via `lower_flat_occurs_element` (bare binding), else legacy. The
  unqualified arms call the same helpers with the bare name. Byte
  identity Q==U on 81/81 same-layout cells confirms it.
- Helpers are verbatim moves (`lower_flat_occurs_element_from` ~135
  lines, `lower_direct_occurs_child` ~215, `legacy_flat_qualified_read`
  ~120); comments carried over intact, lane 70 headers added. Two
  stale headers (N2); walker duplication (N3). transform_expr.ml is
  past 12k lines (pre-existing).
- src/cps/transform.ml ~2222: the exempt decision is now explicit per
  arm with a comment stating why the qualified form takes the PIC
  rule; `is_linkage_field_expr` gained the OpQualifiedArray arm with a
  comment. Accurate.
- Commits: five small signed commits with descriptive subjects, no
  trailers. Lane worktree clean.

## Commands (abridged)

- `DUNE_CACHE=disabled timeout 1500 direnv exec <wt> dune build @install -j 1` on HEAD and on the detached BASE worktree (both rc=0).
- `python3 -I gen.py` -> 189 probes (+9 added by hand: MBLU/MBLQ/MBLNU/MBLNQ, BADQ1-3, FQ1, LUU1, MAPQ/MAPU/MAPQ2/MAPU2 via a heredoc).
- `./run.sh` -> results.txt (compile `cabol.exe compile [-O 1] f -o u`, b0 via `CABOL_DEBUG_PERFORM_CALL_BUDGET=0`, `pluc --timeout 60 u --arg '(con data (Constr 0 [TX, Constr 0 [], Constr 1 [Constr 0 [B #00, I 0], Constr 0 [DATUM]]]))'`).
- `OUNIT_RUNNER=sequential timeout 900 direnv exec <wt> ./_build/default/test/reg_WOB_occurs_index.exe -runner sequential` on HEAD (OK 25) and on BASE with the HEAD test file (FAILED 4).
- `CABOL_REVIEW_CLI=<HEAD cabol.exe> ... reg_CBL77_ambiguous_names.exe -runner sequential` (OK 134).
- `make test-register-numbers` (OK).
- cmp spot checks: sweep/ (44 cells), out/ (264 unqualified cells HEAD vs BASE; 81 Q-vs-U cells on HEAD).
