Reviewer: Claude Fable (subagent), lane 72 review r1, 2026-11-11

Lane: worktree /Users/angerman/Projects/zw3rk/cabol-movedata, branch
family/move-data-20261111, HEAD 57ca63ede (4d0c8e5e2 fix +
57ca63ede tests), BASE 8a2445b7f (lane 70 tip), MAIN column =
7ceed7f4a (the author's MAIN; current main a8e5dff6e adds lanes 67/68,
which do not touch the MOVE lowering; not rebuilt here).

Compilers used: HEAD = lane worktree `_build/default/src/cabol.exe`
(mtime 23:01:55, newer than every tracked `src/` file; the suite exe is
newer than its `.ml` and `test/dune`); BASE/MAIN = the author's pristine
detached worktrees `T/movedata/r1/{base,main}-wt` (verified `rev-parse`
8a2445b7f / 7ceed7f4a, clean status, one-entry reflog). The BASE run of
the new suite used my own detached worktree `T/movedata/review-r1/base-wt`
at 8a2445b7f (built `dune build -j 1 test/reg_CBL72_move_data_element.exe`
with DUNE_CACHE=disabled under `direnv exec`, removed afterwards).
Evaluator: /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
only. Probes: `T/movedata/review-r1/probes/*.cbl` (+ `.datum`), runner
`rr.sh`, results `results-def.txt`, `results-paths.txt`,
`results-extra.txt`, `spot/results.txt`, `base-run/out.txt`.

# Verdict: REVISE

One BLOCKING finding (a new silent accept on an undocumented cell, pinned
by a regression test), plus nonblocking notes. The core fix (USAGE DATA
table element into USAGE DATA copies the Data; into PIC 9 / PIC X it
unwraps by the destination PIC) is correct, value-verified on all paths,
and collateral-free. The group-destination cell must not ship as an
accept.

# BLOCKING

## B1. `MOVE <USAGE DATA table element> TO <WS group>` turns a reject into a silent no-op accept; the cell is undocumented and is pinned as an accept by `test_data_elem_to_group`

Where: src/cps/transform.ml:2309-2353 (new `desc_of` arms route the
element into the M2 arm), whose `bind_src` (transform.ml ~2358-2366)
treats ANY group destination as `dest_keeps_data` (`has_data_children d`
is true for every group, not only USAGE DATA groups) and binds the group
NAME raw with `bind_scalar`. Test: test/reg_CBL72_move_data_element.ml
`test_data_elem_to_group` (REG-D72-GRP) asserts `(con integer 0)`.

What the group holds afterwards (real pluc, pasted path, default level;
`T/movedata/review-r1/results-def.txt`):

| probe | program | MAIN | BASE | HEAD |
|---|---|---|---|---|
| GRP-SC-READ | `MOVE EXPECTED TO GD` (LINKAGE DATA scalar = `Constr 3 [I 200]`), then `IF GA = 0 AND GB = "abc"` → 1 | 1 | 1 | 1 |
| GRP-SC-WHOLE | `MOVE EXPECTED TO GD`, `CALL "data-equals" USING GD EXPECTED` | FAULT `Expected integer constant` | same | same |
| GRP-EL-INT | `MOVE DN(3) TO GD` (element `I 300`), then members check | 1 (silent) | 1 | 1 |
| GRP-EL-READ | `MOVE DN(2) TO GD` (element `Constr 3 [I 200]`), then members check | FAULT `unIData((Constr 3 [I 200]))` | same | **1 (silent)** |
| GRP-EL-WHOLE | `MOVE DN(2) TO GD`, `data-equals USING GD EXPECTED` | FAULT unIData | same | FAULT `Expected integer constant` |

GD is `01 GD. 05 GA PIC 9(5) VALUE 0. 05 GB PIC X(3) VALUE "abc".`
So after a Data value is MOVEd into a WS group: the members GA/GB keep
their VALUE defaults (the group receives nothing), and the group used as
a whole is not the Data either (it faults). The scalar D-TO-GRP on MAIN
is therefore a silent misbind, not a defined "bind raw" semantics; the
MOVE is simply dropped. HEAD extends that misbind to Constr-kind table
elements, which on MAIN and BASE always rejected (the fault was
incidental to the misapplied unIData, but it was a reject). Same on the
shared path at `CABOL_DEBUG_PERFORM_CALL_BUDGET=0` (GRP-EL-READ-S:
HEAD fn=3 rc=0 value 1; BASE/MAIN fault), in an over-budget paragraph at
the default budget with 2500 pads (GRP-EL-READ-B: HEAD 1; BASE/MAIN
fault), and at -O1 (GRP-EL-READ o1: HEAD 1; BASE/MAIN fault).

Why blocking: a validator written as `MOVE DN(2) TO GD. IF GA ... REJECT`
checks stale VALUE defaults on HEAD and can accept a transaction it was
written to reject; on MAIN/BASE it always rejected. No document defines a
MOVE of a Data value into a group: USAGE.md has no MOVE-into-group rule
(only CBL-62 group-move table refusals, CBL-68 literal widths, lane 41
group-to-group byte copy for WS pairs), docs/MOVE-vs-SET.md is generic
COBOL text, docs/CABOL_DATA_TYPES.md does not mention USAGE DATA, and
the register (lode/language-family/corpus-translation-2026-09-17/
sections/cabol.md) only says "MOVE stores values verbatim" (:2183) and
"LENGTH OF a group item is not defined in CABOL (members are separate
values)" (USAGE.md:946). The lane order said: "If the docs do not define
a cell, report BLOCKED with both readings and an example; do not
choose." The author chose parity with the scalar misbind and pinned the
silent accept as a regression test, so a future located refusal would
"break" the suite.

Required to clear: keep the Data-element → group cell on a rejecting
path (preferred: a located compile refusal at the MOVE, e.g. "Cannot
MOVE USAGE DATA item DN(2) into group GD: group members are separate
values; MOVE into a leaf or a USAGE DATA item"), and report the scalar
form (D-TO-GRP, silent on MAIN) as BLOCKED with both readings for the
user (refuse both, or document the drop). Replace `test_data_elem_to_group`
with the refusal (or remove the accept pin). The five D2D accept cells
and the PIC conversions are unaffected by this: the guard belongs in the
M2 `bind_src` arm for a group destination whose `usage <> Some Data`
when the source came through the new array arms (a LINKAGE group →
WS group historical path must stay as it is).

# Nonblocking

N1. Suite name. `reg_CBL72_*` names an EXISTING rule: CBL-72 is "UNSTRING
source is numeric" (USAGE.md:420-425, src/cps/transform.ml:3567/3582,
test/reg_CBL37_unknown_is_main.ml, test/reg_CBL62_operand_matrix.ml:3058),
and the sibling files reg_CBL74_function_arg_kind / reg_CBL75_arith_operand_kind /
reg_CBL77_ambiguous_names are rule-named. The 72 here is a lane number;
the name misleads the register (`make test-register-numbers` does not
read test file names, so it did not catch it). Rename, e.g.
`reg_lane72_move_data_element` or `reg_M2_move_data_element`, and the
dune comment accordingly.

N2. Documentation anchor (Q1). There is no documented MOVE contract for
USAGE DATA sources in USAGE.md or docs/: the author's "documented"
column rests on the M2 arm's code comment (transform.ml ~2295) and on
CBL-67 (USAGE.md:746-752: "A written item takes the kind of its
writes"), CBL-43 (which lives in the register cabol.md:1745, not in
USAGE.md as the report says) and the register's "MOVE stores values
verbatim" (cabol.md:2183). D2D raw copy follows "values verbatim";
Data → PIC by destination PIC follows only the code. Recommend one
USAGE.md sentence under the USAGE DATA material: a USAGE DATA scalar or
table element MOVEd into a USAGE DATA item copies the Data unchanged;
into a PIC 9 / PIC X item it unwraps by the destination PIC and the
transaction faults when the Data is of another kind.

N3. Gap in the same defect class, not covered: a USAGE DATA leaf UNDER an
OCCURS group (`20 ROW OCCURS 3 TIMES. 25 DV USAGE DATA.`, `MOVE DV(2) TO
WD`) still applies unIData on HEAD — GRPEL-DV-TO-DATA faults
`unIData((Constr 3 [I 200]))` on HEAD, BASE and MAIN
(`results-extra.txt`). `is_data_leaf_array` requires the OCCURS on the
leaf itself. Record in GAPS/DEBT or extend the arm (the element read
path for such leaves may differ; value-check before extending).

N4. Pre-existing, out of lane: writing bytes into a WS USAGE DATA table
element wraps with iData — `MOVE "abc" TO WS-T(2)` faults `Expected
integer constant` at -O0 on HEAD and BASE (WSB-WRITE-ONLY; at default
level the dead store is eliminated and the program returns). So the
author's D-TO-DATAEL note ("array-destination wrap seam") also covers
bytes; HEAD = BASE there. Worth a DEBT line.

N5. The suite resolves `pluc` from PATH (`require_pluc`, `Sys.command
"pluc ..."`), as the sibling reg_CBL_data_array_remainder does, while the
common rules ask tests to use the exact store path. Under `direnv exec`
PATH resolves to the store pluc (verified); the ambient shell has none and
the suite fails closed. Acceptable by precedent; a follow-up could pin the
path in both suites.

N6. Report nit: `results-part1.txt` shows the HEAD column faulting on ELU
(it was recorded before the fix was built); the final report's HEAD values
are the post-fix ones and I reproduced them.

# What I verified (answers to Q1-Q6)

Q1 Semantics. See N2 for the documentary basis. Every changed matrix cell
reproduced with real pluc at the default level, pasted path
(`results-def.txt`, author probes re-run through my own programs where
noted):
- ELU/ELQ/ELU-INT/WST-EL/WST-ELQ (D2D): HEAD 1 on all five via the suite
  and via VARSUB (`MOVE DN(K) TO WD` with a variable subscript: HEAD 1;
  BASE/MAIN fault unIData) and DYN-EL-TO-DATA (`DN USAGE DATA OCCURS
  DYNAMIC`: HEAD 1; BASE/MAIN fault unIData).
- PICDATA-EL-TO-DATA (`DN PIC 9(3) USAGE DATA OCCURS 3`, element `I 300`
  → WD, compared with `I 300`): HEAD 1; BASE/MAIN fault `Expected data
  constant` (bound a native integer). PICDATA-EL-TO-N → PIC 9: 300 on all
  three (unchanged).
- Shared path b0 (ELU-S: HEAD fn=3 value 1; BASE/MAIN fault), over-budget
  default (ELUB, 2500 pads: HEAD fn=3 value 1; BASE/MAIN fault), -O1
  (ELU-O1: HEAD 1; BASE/MAIN fault).

Q2 Accept/reject changes.
- (a) ELU-GRP: BLOCKING, see B1. MAIN's scalar D-TO-GRP is a silent
  misbind (members unchanged, whole-group use faults); the integer-element
  form was already silent on MAIN (GRP-EL-INT), the Constr form rejected.
- (b) ELU-INT-TO-X: correct tightening. MAIN/BASE applied unIData to
  `I 300` and bound an integer into `WO PIC X(3)` (wrong kind, silent);
  HEAD faults `unBData((I 300))`, exactly the scalar LKSC-TO-X head on
  BASE. The accept twin BYTES-EL-TO-X (element `B #616263` → `WO PIC
  X(3)`, `IF WO = "abc"`) gives 1 on HEAD at default and -O1 where
  MAIN/BASE faulted `unIData((B #616263))`; BYTES-EL-TO-DATA gives 1 on
  HEAD (MAIN/BASE fault unIData); BYTES-EL-TO-N (bytes → PIC 9) faults
  unIData on all three (malformed twin unchanged).
- (c) ELQ / WST-ELQ: MAIN NOCOMPILE (BE-CODEGEN, pre lane 70) → BASE
  fault → HEAD accept; same values as the unqualified forms (parity).
  No other verdict changes found; the controls (LKSC, WSCP, PIC9EL-TO-N,
  PICXEL-TO-X, ELU-INT-TO-N, FN-CONSTR-TO-DATA) agree across all three.

Q3 Malformed twins. Constr element → PIC 9 faults unIData on all three
(suite `malformed_constr_to_pic9`, same head as BASE); Constr element →
PIC X faults unBData on HEAD (MAIN/BASE unIData; both reject); bytes
element → PIC 9 faults unIData on all three; integer element → PIC X
faults unBData on HEAD (MAIN/BASE silent, see Q2b). DUAL-DN (WS `DN
USAGE DATA OCCURS 3` plus the LINKAGE `DN`): `[CBL-77] DN is ambiguous
(DN, DN OF REC2); qualify it` on all three, so the WS-first fallback in
`data_leaf_desc` cannot pick a declaration the read does not use.

Q4 Collateral. Author sweep `T/movedata/r1/sweep/results.txt`: 799 files
/ 1598 cells, SAME 1315, DIFF 0, BOTHFAIL 283, MIXED 0, written 23:26:37
after the HEAD exe (23:01:55). My spot-check (`spot/results.txt`, cmp of
HEAD vs BASE UPLC at default and b0): CU-005, CU-028, CU-051 (the corpus
files with `USAGE DATA OCCURS DYNAMIC`; none MOVEs an element),
CU-229, CU-230, nft_minting, nft-minting-example, ref — SAME on every
cell where both compile, identical failure codes otherwise. The seven
tracked sources declaring USAGE DATA tables never MOVE an element
(grep), so the corpus cannot observe the changed path, as the author
says.

Q5 Tests. HEAD: 12/12 OK (`_build/default/test/reg_CBL72_move_data_element.exe`,
OUNIT_RUNNER=sequential, under `direnv exec`). BASE (my detached
worktree at 8a2445b7f, suite copied in, stanza appended): 9 failures /
3 passes — failing: lk_elem_constr_to_data, lk_elem_qual_constr_to_data,
lk_elem_int_to_data, ws_elem_int_to_data, ws_elem_qual_int_to_data,
lk_elem_constr_negative, malformed_constr_to_picx, malformed_int_to_picx,
data_elem_to_group; passing: lk_scalar_to_data, data_elem_int_to_pic9,
malformed_constr_to_pic9 (identical heads on both). The tests are
value-level (real pluc, exact output line, unwrap counts pinned) and
discriminating. `data_elem_to_group` pins the B1 misbind and must go.
Name: see N1.

Q6 Code. Single lowering path kept: the change adds two `desc_of` arms in
the existing `src_raw_data_desc` and reuses the M2 `bind_src` arm;
`src_needs_unwrap` / `src_unwrap_primop` untouched, no new Error.raise.
Exempt guard: the bare `OpArrayAccess` arm returns None for
`is_cbl62_exempt` names (BASE integer fallthrough kept, G2 rule); the
`OpQualifiedArray` arm is unguarded, consistent with lane 70's
`src_unwrap_primop` decision (the qualifier selects the declaration).
`is_data_leaf_array` excludes groups and non-tables; `data_leaf_desc` is
LINKAGE-first like `bare_desc`, WS fallback through `find_data_desc`.
Comments are accurate and cite the rules. One semantic weakness is the
inherited `dest_keeps_data` (any group counts as "keeps Data"), which is
what B1 exercises.

Not run (per the order): dune test, lake/Lean, pushes. Scratch and the
detached BASE worktree were under `T/movedata/review-r1/`; the worktree
was removed after the BASE suite run.
