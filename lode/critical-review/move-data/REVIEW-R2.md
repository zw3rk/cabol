Reviewer: Claude Fable (subagent), lane 72 review r2, 2026-11-11

Lane: worktree /Users/angerman/Projects/zw3rk/cabol-movedata, branch
family/move-data-20261111, HEAD 403f45468 (c2aec76dc = clean signed merge
of main a8e5dff6e: `git diff a8e5dff6e c2aec76dc --stat` lists only the
lane's own four files; 403f45468 = CBL-85 + N3 + suite + docs). MAIN =
a8e5dff6e via the author's pristine detached worktree
`T/movedata/r2/main-wt` (rev-parse verified, clean, one-entry reflog, exe
06:52). HEAD exe `_build/default/src/cabol.exe` 06:37:35, no `src/` file
newer; suite exe 06:44:30, newer than its `.ml` and `test/dune`.
Evaluator: /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
only. Scratch: `T/movedata/review-r2/` (probes/, out/, rr.sh, spot.sh,
results-*.txt, spot/results.txt, head-run/out.txt). No worktree created
this round.

# Verdict: ACCEPT

The r1 BLOCKING (B1) is closed by the user decision 2026-11-11 and its
implementation: `MOVE <USAGE DATA value> TO <group>` is now a located
compile error [CBL-85] for the scalar and element forms, on every path,
and nothing else changes (byte-identical to main on every unchanged
cell and over the 799-file sweep). N1-N4 are addressed as ordered. No
BLOCKING findings. Nonblocking notes below.

# (1) CBL-85: fires located, for Data-into-group only

Reviewer CLI probes (`results-refusals.txt`; `GD` = `01 GD. 05 GA PIC
9(5) VALUE 0. 05 GB PIC X(3) VALUE "abc".`; MAIN column = what main
a8e5dff6e does with the same program):

| probe | source form | path | HEAD | MAIN |
|---|---|---|---|---|
| R-SC | LINKAGE DATA scalar `MOVE EXPECTED TO GD` | pasted def + b0 | `R-SC.cbl:27:12: error: [CBL-85] cannot MOVE a USAGE DATA value into the group GD; MOVE it into a USAGE DATA item or a PIC field.` | compiles, rc 0 value 0 (silent no-op) |
| R-EL | LINKAGE DATA element `MOVE DN(2) TO GD` | pasted def + b0 | CBL-85 at 27:12 | FAULT unIData |
| R-WSSC | WS DATA scalar `MOVE WS-D TO GD` | pasted def | CBL-85 at 29:12 | rc 0 value 0 (silent) |
| R-WSEL | WS DATA element `MOVE WS-T(2) TO GD` | pasted def + b0 | CBL-85 at 28:12 | FAULT `unIData((B #))` |
| R-QEL | qualified element `MOVE DN OF REC2 (2) TO GD` | pasted def | CBL-85 at 27:12 | FAULT unIData |
| R-QSC | qualified scalar `MOVE EXPECTED OF DATUM TO GD` | pasted def | CBL-85 at 27:12 | rc 0 value 0 (silent) |
| R-N3EL | nested leaf `MOVE DV(2) TO GD` (DV under `ROW OCCURS 3`) | pasted def | CBL-85 at 28:12 | FAULT unIData |
| R-SHARED | element MOVE inside twice-performed `M.` | def and b0 | CBL-85 at 31:12 | FAULT unIData (fn=3 at b0) |
| R-OVER | same, 2500 `ADD 0 TO K.` pads (over budget at default) | def | CBL-85 at 2531:12 | FAULT unIData, fn=3 |

Every reported line is the MOVE statement's own line (checked with
`grep -n 'TO GD'`), column 12 = area-B statement start, matching the
user's message style. The CLI surface is `CPS transformation error:
<file>:<l>:<c>: error: [CBL-85] ...`, the same wrapper CBL-62/CBL-82
lowering-time refusals use (N3-DYN below prints CBL-82 the same way).

Unchanged cells, HEAD vs MAIN, value and `cmp` of the UPLC
(`results-unchanged.txt`): GG-LK (LINKAGE group `PAIR` -> WS group GD)
SAME, value 9 on both; GG-WS (WS group -> WS group, byte form) SAME,
value 1; G-TO-D (LINKAGE group -> `WD USAGE DATA`, data-equals) SAME;
LKD-TO-N / LKD-TO-X / LKD-TO-D (LINKAGE DATA scalar -> PIC 9 / PIC X /
DATA) SAME, values 300 / 1 / 1; WSD-TO-N / WSD-TO-X / WSD-TO-D (WS DATA
scalar -> PIC 9 / PIC X / DATA) SAME, 5 / 1 / same pre-existing fault;
WSDP-TO-X (`PIC 9(3) USAGE DATA` WS scalar -> PIC X) SAME; PIC9EL-GRP
(PIC 9 element -> group, pre-existing silent) SAME; GRP-EL-DEST (DATA
scalar -> OCCURS-group element destination) SAME. At b0: GG-LK, G-TO-D,
WSD-TO-N, LKD-TO-D SAME. So the new `OpIdentifier` WS-DATA-leaf
fallback and the `not src_needs_unwrap` raw-bind guard
(transform.ml ~2357 / ~2485) change no non-group destination: the
only diversion is the CBL-85 arm.

Suite: `reg_CBL85_move_data_to_group.exe` 28/28 OK on HEAD
(OUNIT_RUNNER=sequential, under `direnv exec`; `head-run/out.txt`). The
12 refusal cells pin exact `file:line:col: error: [CBL-85] ...` text at
default and budget 0, pasted and shared, through a forked child; my CLI
probes show main compiles every one of those programs, so they are
discriminating. The r1 nine discriminating value cells are kept
verbatim.

# (2) N3: nested DATA leaf under a static OCCURS group

`results-n3.txt`, `results-2lvl.txt`: N3-DV (`20 ROW OCCURS 3 TIMES. 25
DV USAGE DATA.`, `MOVE DV(2) TO WD`, data-equals with `Constr 3 [I
200]`): HEAD 1 at default, -O1 and b0; shared path N3-DV-S at b0 HEAD
fn=3 value 1; MAIN faults `unIData((Constr 3 [I 200]))` on all. Malformed
twin N3-DV-MAL (`MOVE DV(2) TO WN PIC 9`): faults `unIData` on HEAD and
MAIN, bytes SAME. Two static levels N3-2LVL (`15 G OCCURS 2. 20 H OCCURS
2. 25 DV USAGE DATA.`, `MOVE DV(1, 2) TO WD`): HEAD 1 at default, -O1,
b0; MAIN faults unIData. One subscript on two levels N3-2LVL-1SUB:
`[CBL-82] DV needs 2 subscripts (one per OCCURS level: G, H); got 1` on
both compilers (lane 64's rule unchanged).

Static gate vs DYNAMIC / TAG: N3-DYN (`20 ROW OCCURS DYNAMIC. 25 DV USAGE
DATA.`, `MOVE DV(2) TO WD`) is refused `[CBL-82] ROW cannot be read
through DYNAMIC group ROW; subscripted reads through it are not
supported` at 26:17 on HEAD and MAIN alike, so the `classify_chain`
DYNAMIC exclusion in `nested_data_leaf_desc` is never reached by a
compiling program: no misfire, no new accept. TAG descents (lane 52
layout, `10 V-DATUM USAGE DATA TAG 0 OPTIONAL.` with `15 ROW OCCURS 3
TIMES. 20 DV USAGE DATA.` and the flat `15 DN USAGE DATA OCCURS 3
TIMES.` twins, `PROCEDURE DIVISION USING SCRIPT-CONTEXT`, omitted guard):
both compilers reject my context in the shared gate's error term before
the MOVE runs (`Encountered error term`, same on HEAD and MAIN at
default, -O1, b0); the only UPLC difference is the lane's raw bind
replacing the unIData in the unreached MOVE (`results-tag-counts.txt`).
No TAG misfire observable; a gate-passing TAG vector was not
constructed (limit of this review, not of the lane).

# (3) Survey and sweep

Author survey (`T/movedata/r2/survey.py`, `survey2.py`; re-run with
`python3 -I`): 799 tracked .cabol/.cbl files, 254 declare USAGE DATA, 0
MOVE a USAGE DATA name into a group name (single-line and 3-line
window). Independent evidence: the sweep is the stronger check, since a
tracked program that MOVEs Data into a group would now refuse where
main compiles (a MIXED cell). `T/movedata/r2/sweep/results.txt` (written
07:05, after the HEAD exe 06:37, against `r2/main-wt` a8e5dff6e): 799
files / 1598 cells, SAME 1315, DIFF 0, BOTHFAIL 283, MIXED 0. My
spot-check of 8 USAGE-DATA programs with bare MOVEs at default and b0
(`spot/results.txt`): 15 SAME, 1 both-fail (CU-163 at b0, same rc).

# (4) Register code

`make test-register-numbers`: "registers: no duplicate rule numbers"
(all five sections). CBL-85 appears in USAGE.md:607/627/644, cabol.md
:2235/:2237, transform.ml. CBL-84 exists only on
family/name-case-20261111 (USAGE.md:609 "Case-only name mismatches are
errors (CBL-84)"); neither branch uses the other's code. No collision.

# (5) Rest of `git diff c2aec76dc 403f45468`

- transform.ml: `leaf_desc`, `nested_data_leaf_desc` (static-OCCURS gate
  through `lane37_element_chain` / `classify_chain`, the read's own
  chain), the `OpArrayAccess` fall-through (exempt guard kept),
  `OpQualifiedArray` nested twin requiring the chain to end at the
  selected declaration (`same_ident last.name desc.name`), the
  `OpIdentifier` WS DATA-leaf fallback (leaf-only, groups excluded), the
  CBL-85 arm placed before `dest_keeps_data`, and the `not
  src_needs_unwrap` raw-bind guard. `src_needs_unwrap` is false for every
  bare WS name (only LINKAGE names resolve in `find_field_hierarchical`),
  so the guard reproduces the historical raw bind exactly; the probes
  above confirm it byte-for-byte. Single lowering path kept; no second
  MOVE site.
- transform_expr.mli: exposes `classify_chain` and `lane37_element_chain`
  with accurate doc comments.
- test/dune, suite rename (N1): `reg_CBL72_*` deleted, `reg_CBL85_*`
  added; no stale references outside the suite header's historical note
  and the r1 review.
- USAGE.md:607-644 (N2): defines MOVE for USAGE DATA sources (raw into
  DATA, by destination PIC into PIC, refusal into a group, nested static
  leaf reads raw) and lists what stays legal. The order's "CBL-43 route"
  citation was dropped with a correct reason: register CBL-43 is the
  keyed datum-map CALL family, not a MOVE conversion rule.
- cabol.md:2235/2237: rule + DON'T, Midnight gate stated.
- N4 reported, not fixed, with the correct cause (destination
  `array_elem_wrap_primop`, a different site); my r1 probe
  WSB-WRITE-ONLY at -O0 agrees.

# Nonblocking notes

N-a. Data-valued names that are not DATA DIVISION items (MAP-OF / SELECT
binders, FUNCTION results) MOVEd into a group are outside the user
decision and keep the historical raw bind; a PIC 9 element into a group
(PIC9EL-GRP) also stays the pre-existing silent L=0 on both compilers.
Not probed for binders; worth a GAPS line if the group-destination
story is to be closed.
N-b. The refusal is raised at lowering time, so it surfaces as `CPS
transformation error: ...` like CBL-62/CBL-82, while pre-pass rules
(CBL-77) print the bare `file:line:col: error:` line. Consistent with the
existing split; a cosmetic unification is out of scope.
N-c. Suite still resolves `pluc` from PATH (sibling precedent; store
pluc under direnv; fails closed otherwise).
N-d. A gate-passing TAG datum vector with a USAGE DATA element table was
not found by this review; lane 52's element-kind gate may be what
rejects it. If TAG datums with USAGE DATA tables are a product shape,
a follow-up value cell there would be the first.

# Not run

dune test, lake/Lean, pushes, no MAIN build of the suite (the refusal
and N3 cells are shown discriminating by CLI probes against the main
exe instead).
