Reviewer: Claude Fable (subagent), lane 69 review r2, 2026-11-12

Lane: worktree /Users/angerman/Projects/zw3rk/cabol-namecase, branch family/name-case-20261111,
HEAD 1a0fc1972, BASE 28cc6df71 (merge of main a8e5dff6e; the compiler under review is the
diff 28cc6df71..1a0fc1972). Read-only review; detached builds under
T/namecase/review-r2/{base-wt,head-wt} (removed after the review). Evaluator:
/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc. Probes: review-r2/probes
(the r1 sets re-run, 317 files) and review-r2/probes4 (27 files); results probes.tsv,
probes4.tsv, summary.txt; compiler output out/, out4/. Every "key" probe exists as .pasted
(inline) and .shared (paragraph M performed twice) and was compiled at the default budget
and at CABOL_DEBUG_PERFORM_CALL_BUDGET=0 with BASE and HEAD.

# VERDICT: REVISE

The r1 BLOCKING items B1-B3 are fixed: SCRIPT-PARAMETERS, SELECT binders (read, write,
arithmetic, FUNCTION argument, STRING, VALIDATE SIGNATURE, DISPLAY, SEARCH VARYING over
INDEXED and non-INDEXED tables) and flow-local binders (MATCHING binds, PERFORM VARYING
counters declared or not, MAP key and value, SEARCH stepped names, nested and co-binder
shapes) all refuse a located CBL-84 naming the binding spelling and site on the pasted
and shared paths at default and b0; exact uses are byte-identical to BASE; the
non-INDEXED VARYING carve-out is gone; the re-pins are legitimate; the parser change is
span-only and Midnight is unaffected. Three gaps remain, one of them a tracked suite
that is red on HEAD.

# BLOCKING

## B1. test/reg_CBL37_binder_scope.ml is red on HEAD (2 cells), not run by the author

`dune exec test/reg_CBL37_binder_scope.exe` on HEAD (with CABOL_REVIEW_CLI and the
`make reference-exes` base): `Ran: 20 tests ... Failures: 2` — `search-lower` and
`search-lower-o1`: "compile rc expected: 0 but got: 1" (suites.log). The cell
(test/reg_CBL37_binder_scope.ml:378-387) is
```
       01 RAW PIC X(3) VALUE "A,B".
       01 K REDEFINES RAW PIC 9(3).
       01 T PIC 9 OCCURS 1 TIMES VALUE 1.
           SEARCH T VARYING k ... WHEN 1 = 1 MOVE K TO N END-SEARCH.
```
and asserts that HEAD agrees with the reference compiler ("the lowering misses the
override (case-sensitive assoc) and reads the WS alias"). Under the decision and the
removed carve-out, `VARYING k` is a case-only mismatch of the alias `K` and HEAD now
refuses CBL-84 at the VARYING operand — the requested behaviour, so the cell needs the
same kind of re-pin as `t_search_case_refused` (expect the located CBL-84, keep
`search-upper` as the exact control). The author's check list (report "Suites at final
HEAD") does not include reg_CBL37_binder_scope; the batched staging gate would fail on
it. The sibling cell `map-upper-read` (K vs binder k, reads the WS homonym) still
passes, which is right under case-sensitivity.

## B2. `PROCEDURE DIVISION USING <name>` matches the LINKAGE record case-insensitively (silent)

Probe: probes/using2_lower_clause.full.cbl and probes4/using3_lower_clause.full.cbl
(`PROCEDURE DIVISION USING script-context.` with LINKAGE `01 SCRIPT-CONTEXT`).
BASE: compiles. HEAD: compiles, UPLC byte-identical to the exact-spelled twin
(USING-LOWER-EQ-EXACT), default and b0. The clause IS a checked position: an undeclared
name is a located `PURP004 PROCEDURE DIVISION USING ZZZ-CTX names no LINKAGE SECTION 01
record` (probes4/using3_undeclared_clause), so the case variant is a silent
case-insensitive match (src/validation/validator.ml:647-657, `String.uppercase_ascii`
comparison in the same block). The controller ruling names USING parameters; the author
covered uses of the name in statements (probes/using2_lower_use, using2_lower_leaf ->
CBL-84) but not the clause itself, and USAGE.md/the register claim "PROCEDURE DIVISION
USING names (through the LINKAGE item they must denote)" are covered. Fix: compare the
USING name exactly in the PURP004 check (Cardano-only; `ENTRY-POINT ... USING` on
Midnight is a different check and must stay unchanged) or add a CBL-84 for it in the
pre-pass, with a cell.

## B3. Binder used after its loop: case variant silently reads the binder (MAP) or crashes unlocated (counter)

Probes (probes4): after `PERFORM VARYING k, v IN M ... END-PERFORM.`, the statement
`MOVE K TO WS-B` compiles on the pasted route at default and b0 on BASE and HEAD with
UPLC byte-identical to the exact `MOVE k TO WS-B` twin (AFTER-LOOP-UPPER-EQ-EXACT): the
lowering's case-insensitive `lookup_var` fallback (transform_context.ml:629) resolves `K`
to the binder `k`. After `PERFORM VARYING QQ ... END-PERFORM.`, `COMPUTE L = L + qq` is an
unlocated `[BE-CPS-WF] Free variable in CPS: qq` on every route (probes4/
pv3_undecl_after_lower), while the exact `QQ` after the loop compiles on the pasted route
(pv3_undecl_after_exact). Cause: the pre-pass drops the binder from
`cbl84_binder_locs` at END-PERFORM (transform_expr.ml ~4318-4331, ~4343-4352) while the
lowering keeps the binder visible after the loop on the pasted route, so the reference
is `R_unknown` with no in-scope binder and `refuse_cbl84_unknown_binder` is a no-op;
the lowering then either finds the binder case-insensitively (silent) or not at all
(unlocated). Both outcomes are the ones the decision removes. Fix: keep each
binder's spelling/site in `cbl84_binder_locs` for the remainder of the enclosing
statement list (mirroring the lowering's scope), or compare `R_unknown` names against
every binder recorded in the program so far; add after-loop cells for MAP k/v and
VARYING counters. (The exact-use inconsistency — `k`/`QQ` after the loop compiles
pasted but is BE-CPS-WF on the shared route, probes4/*after_*exact.shared — is
pre-existing and outside this decision; see N4.)

# Nonblocking notes

N1. Stale comment at the lowering backstop, src/cps/transform_expr.ml
`refuse_undeclared_search_varying` (~12966-12971): "and only over an INDEXED BY table"
no longer holds after 1a0fc1972/2ac6d3396.

N2. Type checker false refusal (pre-existing, not a regression): a MAP binder `k`
(bytestring) next to a WS item `01 K PIC 9(3)` makes `MOVE k TO WS-B` fail
`[TYPE004] MOVE: numeric source to alphanumeric destination` on BASE and HEAD
(probes4/map3_tc_homonym): the validation-phase type checker keys its symbol table
case-insensitively and types the binder as the WS item. Inventory row 21 called this
"advisory warnings only"; TYPE004 is a hard error. Under the decision this is a wrong
refusal of an exact-spelled program; it belongs in the backlog or a follow-up, with
the Midnight gate in mind (src/validation is linked by Midnight).

N3. "declared at" for a MATCHING bind is the EVALUATE statement and for a MAP k/v the
PERFORM statement (e.g. `did you mean amt (declared at 41:12)`), while VARYING counters
and SEARCH VARYING names get their operand span. Acceptable (statement-level site); the
binder token spans would be better if the parser recorded them.

N4. Pre-existing scope inconsistency, outside the decision: an exact binder use after
its loop compiles on the pasted route and is an unlocated BE-CPS-WF on the shared route
(probes4/map3_after_loop_exact.shared, pv3_undecl_after_exact.shared-b0). Worth a
backlog entry (lane 68 area).

N5. `match2_shadow_mixed` (`WHEN CONSTR 0 (ws-x) COMPUTE L = Ws-X` with `01 WS-X`)
refuses CBL-84 naming the WS declaration `WS-X (declared at 9:11)` rather than the
binder `ws-x`; both are candidates, naming one is fine.

N6. Docs: with B2/B3 open, USAGE.md:631-663 and the register entry overstate coverage
for USING names and binder-after-loop uses; otherwise the tolerance list (names nothing
declares or binds, implicit write-locals `MOVE 1 TO ZZZ`, Midnight incl. ENTRY-POINT
USING, CBL-61/77 grouping, keywords, CBL-67 void over-approximation) is consistent with
the decision, and USAGE.md:1107-1110 (old :1033) now states the CBL-84 for `SET gi`.

# What I verified (controller items 1-6)

(1) B1-B3 from r1 and the new variants. All refuse `<file>:<line>:<col>: error: [CBL-84]
<ref> is not declared; did you mean <BIND> (declared at <site>)? Names are
case-sensitive.` on pasted and shared at default and b0 (summary.txt / probes4.tsv):
- SCRIPT-PARAMETERS `k` for `05 K USAGE DATA`: read `IF k = K`, write `MOVE 1 TO k`,
  `DISPLAY k` -> CBL-84 naming `K (declared at 9:11)` (BASE: compiled / SUB-PARAM-1).
- SELECT `SLX`/`U1`: `IF slx = SLX`, `IF u1 = U1` (BASE: BE-CPS-WF), `COMPUTE L = slx + 1`,
  `DISPLAY FUNCTION LENGTH-BYTESTRING(slx)`, `STRING slx ... INTO WS-T END-STRING`,
  `VALIDATE SIGNATURE OF slx`, `MOVE 1 TO slx`, `DISPLAY Slx`, `SEARCH T VARYING slx`
  (non-INDEXED, BASE compiled) and `SEARCH TBL VARYING slx` (INDEXED) -> all CBL-84
  naming `SLX (declared at 4:8)` (the ENVIRONMENT DIVISION span).
- MATCHING bind `amt`: `COMPUTE L = AMT`, `MOVE 1 TO AMT`, `IF AMT > 1` -> CBL-84 naming
  `amt (declared at <EVALUATE line>:12)` (BASE: BE-CPS-WF or compiled for the write).
  Shadowing a WS name: bind `ws-x` + read `Ws-X` -> CBL-84 naming WS-X; bind `WS-X` +
  read `ws-x` -> CBL-84 naming WS-X; bind `ws-x` + read `WS-X` (exact WS) and bind
  `ws-x` + read `ws-x` compile byte-identically to BASE.
- PERFORM VARYING undeclared counter `QQ`: `qq` in UNTIL, in the body, under WITH TEST
  AFTER, in a nested loop -> CBL-84 naming `QQ (declared at <counter operand>)`;
  exact `QQ` compiles. Declared counter `WS-I` with `ws-i` in UNTIL/body/FROM/after
  the loop -> CBL-84 naming the WS declaration.
- MAP binders: `MOVE K TO WS-B` and `MOVE V TO WS-B` inside the loop -> CBL-84 naming
  `k`/`v (declared at <PERFORM line>:12)`; nested inner `K2` with use `k2` -> CBL-84;
  `IN m` for `M` -> CBL-84 naming M. Co-binders: `PERFORM VARYING k, v IN M` with inner
  `WHEN CONSTR 0 (K) COMPUTE L = K` and `... MOVE k TO WS-B` compile byte-identically;
  nested same-name binders (`k` inside `k`, `amt` inside `amt`, `QQ` inside `QQ`) and
  case-differing nested binders used exactly (`AMT` inside `amt`, `K` inside `k`) all
  compile byte-identically (map2_cobinder_*, map3_*, match2_nested_*, pv2_nested_same).
- Non-INDEXED `SEARCH T2 VARYING ws-i` with `01 WS-I` -> CBL-84 at the VARYING operand
  (was compiling in r1); exact `VARYING WS-I` byte-identical; undeclared `VARYING ZQ`
  keeps the legacy binder and `F(zq)` -> CBL-84 naming `ZQ` at the VARYING operand.
- USING names used in statements: `DISPLAY script-context`, `COMPUTE L = input-n` ->
  CBL-84 (the clause itself: B2).
- Remaining silent/unlocated: B2 (USING clause), B3 (binder after loop). The generic
  undeclared name (`COMPUTE L = ZZZ` BE-CPS-WF, `MOVE 1 TO ZZZ` compiles) is unchanged
  and disclosed.

(2) No false refusals. 60+ exact-spelling controls compile byte-identically to BASE
(summary.txt: every *_ok/*_exact/kw_lower/prefix/filler/copy_exact/copy_replacing_exact/
decl_scope_leaf_qual/decl_two_groups_qual/select_exact/sp_read_exact/fieldindex_exact/
using3_exact/map3_exact/match2_nested_*/map2_cobinder_*). Copybook names: COPY and COPY
REPLACING exact uses byte-identical; case variants CBL-84 with the copybook path in
"declared at". Spot sweep of 74 tracked sources (examples/*.cabol, every 6th
test/contracts file, test/fixtures/cbl57_span): 65 SAME-OK, 9 SAME-FAIL with identical
codes (spot_sweep.tsv). Author's sweep list (787) equals the tracked non-Midnight
.cbl/.cabol/.cabal set at HEAD (comm: no omissions).

(3) Re-pins. reg_CBL61 `t_search_case_refused`: `SEARCH WS-ROW VARYING n` with LINKAGE
`N` now expects CBL-84 at the VARYING operand naming `N (declared at 16:7)`; the old
CBL-57-at-MOVE assertion is subsumed (the program is refused earlier), the same-case
control `t_search_same_case_allowed` still pins the write-through-binder path, and the
assertion keeps code, message, line and column — a requested behaviour change, not a
weakening. reg_CBL67 r11 Z1 x6 (`slx` VARYING, `u1`/`sh`/`ri` reads, `MOVE 1 TO k`,
`SEARCH T VARYING k` over MAP binder `K`): each old cell pinned case-insensitive
SELECT/binder membership; each new cell asserts a non-zero exit and the exact CLI
CBL-84 line at -O0..-O3 (`assert_cli_c84_refused_every_level`) — legitimate and still
discriminating (the suite fails on BASE, see below). Carve-out removal: correct under
the ruling (VARYING-introduced names over non-INDEXED tables are user-defined; r1 N3
showed the carve-out only protected the old CBL-57 pin). B1 is the one re-pin missed.

(4) Parser. `git diff 28cc6df71 1a0fc1972 -- src/common` is empty: the AST types are
unchanged; `indexed_clause` and the plain/THRU `perform_statement` productions only call
`cbl62_note_id_span` (parser.mly:297), which appends `(OpIdentifier id, loc)` to the
existing `program.read_operand_spans` table. Its only consumers are
`resolve_operand_loc`/`resolve_id_loc` (transform_expr.ml:1826-1860, physical identity
`==` of the token object only, no string fallback), `refuse_cbl84_index_case` (:2020)
and the FUNCTION-argument span lookup (:9537), all location-only. Menhir conflicts:
see the suites tail below (regenerated on both worktrees). Midnight: all 26 tracked
Midnight sources (examples/midnight, test/golden/midnight, midnight_product fixtures)
give byte-identical stderr and exit codes on BASE and HEAD (midnight.tsv); the
reg_CBL84 Midnight twins pass; test_midnight: see suites tail.

(5) Docs. USAGE.md:594-663 and the register list the ruling classes and the kept
tolerances with reasons; consistent with the decision except for the two overstatements
in N6 (USING clause, binder after loop). USAGE.md:1107 fixed (r1 N1).

(6) Rest of the diff. transform.ml sets `select_env_loc`; transform_context adds two
context fields with accurate comments; `select_binding` now returns the authored
spelling and the lowering's `R_select` arm still reads through `id` (transform_expr.ml
~10206), so exact uses are unchanged and no behaviour changes off the gate;
`refuse_cbl84_index_case` deduplicates the r1 index rule (r1 N7 addressed); paragraph
refusals now at the name span (r1 N4), index "declared at" at the INDEXED BY name
19:41 (r1 N5). Nothing else blocking.

# Suites (HEAD, -j 1, sequential, CABOL_REVIEW_CLI set; suites.log)

reg_CBL84 95/95 OK; reg_CBL61 61 OK; reg_CBL67 85 OK; reg_CBL77 134 OK; reg_CBL57 33 OK;
reg_CBL58 47 OK; reg_search_indexed 34 OK; reg_WOB_occurs_index 25 OK;
reg_CBL37_binder_scope 20 run, 2 FAILED (B1); reg_CBL62_operand_matrix 3244 OK;
reg_CBL62_table_field 70 OK; test_located_cps 45 OK; make test-register-numbers OK;
make test-golden-uplc 97 passed / 0 failed / 18 skipped.
make test-example-sourcemaps PASS (83 tracked UPLC/map pairs); make test-golden-sourcemaps
"All tests with golden files passed". reg_CBL84 built and run against BASE (28cc6df71,
which already carries the r1 CBL-84): 36/95 fail — the 32 new refusal cells minus
USING-PROC x4, plus the 8 re-pinned para/IDX-SET cells; the USING-PROC cells pass on BASE
because `DISPLAY script-context` was already a LINKAGE-read CBL-84 in r1, i.e. they do
not exercise the USING clause (see B2). Menhir, parser regenerated on both worktrees
(parser.ml/.mli deleted, `dune build @install`): identical counts on BASE and HEAD —
"10 states have shift/reduce conflicts", "8 states have reduce/reduce conflicts", "12
shift/reduce conflicts were arbitrarily resolved", "220 reduce/reduce conflicts were
arbitrarily resolved", 2 productions never reduced (blaster_integer_comparison). (The
"16 states / 26 shift/reduce" lines seen during `make test-example-sourcemaps` come from
another grammar rebuilt by that target and are identical on both as well.)
test_midnight (Midnight unit suite, parser linked) on HEAD: Ran 773 tests in 1097 s, OK
(3 skips), so the parser span change leaves the Midnight route unaffected.

Commands: `dune build @install` in both detached worktrees (BASE 3.5 min, HEAD 4 min);
run_probes.sh / run_probes4.sh; run_suites.sh; T/namecase/r1/sweep.sh over
spot_files.txt; Midnight source comparison loop (midnight.tsv). No lake/Lean, no push,
no stash operations, lane worktree untouched.
