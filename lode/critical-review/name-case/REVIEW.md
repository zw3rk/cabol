Reviewer: Claude Fable (subagent), lane 69 review r1, 2026-11-11

Lane: worktree /Users/angerman/Projects/zw3rk/cabol-namecase, branch family/name-case-20261111,
HEAD 77738b28f, BASE 25b018ee2. Read-only review; builds in detached worktrees under
T/namecase/review-r1/{base-wt,head-wt} (removed after the review). Evaluator:
/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc.
Probe sources: T/namecase/review-r1/probes{,2,3}/, results probes{,2,3}.tsv, compiler
output out{,2,3}/. Each "key" probe exists as .pasted (inline) and .shared (paragraph M
performed twice) and was compiled at the default budget and at
CABOL_DEBUG_PERFORM_CALL_BUDGET=0 with BASE and HEAD.

# VERDICT: REVISE

The core of the decision is implemented and well covered: DATA DIVISION names (WS,
LINKAGE, group qualifiers, subscripted leaves, INDEXED BY indexes, SEARCH tables and
VARYING over INDEXED BY tables, PERFORM VARYING counters, 88 names, paragraph targets,
REDEFINES aliases and targets, COPY/REPLACING-expanded names, FIELD-INDEX aliases,
VALIDATE/INSPECT/STRING/CALL/DISPLAY/GOBACK operands) refuse a located CBL-84 naming the
declared spelling and location on all four paths, exact spellings are byte-identical to
BASE, CBL-61/CBL-77 are kept, keywords stay case-insensitive, Midnight is unchanged, and
the 55-test suite fails 48/55 on BASE. Three user-defined name classes still accept or
crash on a case-only mismatch, which the decision does not allow; they are the BLOCKING
items below.

# BLOCKING

## B1. SCRIPT-PARAMETERS names resolve case-insensitively and compile (silent)

Probe: probes/sp_read_lower.full.cbl
```
       SCRIPT-PARAMETERS SECTION.
       05 K USAGE DATA.
       ...
           IF k = K COMPUTE L = 1 ELSE COMPUTE L = 2 END-IF.
```
BASE: compiles. HEAD: compiles, UPLC byte-identical to the exact-spelling twin
(probes2/v_sp_lower vs v_sp_exact: SP-LOWER-EQ-EXACT), default and b0.
Cause: src/cps/transform_expr.ml:1141-1153 `resolve_bare_decl` matches
`ctx.script_params` with `same_ident` (case-insensitive) and returns `R_script_param`;
`check_cbl77_bare` skips it at :2026 (`| R_select _ | R_script_param _ -> ()`), and
`check_cbl84_varying` at :1975 likewise. A SCRIPT-PARAMETERS entry is a user-declared
DATA DIVISION item with a location; under the decision `k` must be a located CBL-84
naming `K`. (The write twin probes/sp_write_lower.full.cbl is refused by the existing
SUB-PARAM-1 rule, located, on both BASE and HEAD, but its message is about the
read-only constant, not the spelling.) Author inventory rows 14/19 record this as kept.

## B2. SELECT binder names: case-variant read crashes unlocated, case-variant VARYING compiles

Probe: probes/select_lower.full.cbl (`SELECT SLX ASSIGN TO KEY-HASH "4142"`, then
`IF slx = SLX COMPUTE L = 1 END-IF.`)
BASE: `error: [BE-CPS-WF] Free variable in CPS (compiler bug): slx` (unlocated).
HEAD: identical unlocated BE-CPS-WF, default and b0. Same for
probes/select_utxo_lower.full.cbl (`u1` for `SELECT U1 ... UTXO-REFERENCE`).
Probe: probes/select_search_varying_lower.full.cbl (`SEARCH T VARYING slx ...
IF slx = 1 ...` over a non-INDEXED table): compiles on BASE and HEAD, byte-identical.
Cause: src/cps/transform_expr.ml:1130-1137 `select_binding` compares with `same_ident`
and returns the *reference* spelling, so `resolve_bare_decl` yields `R_select "slx"`;
`check_cbl77_bare` :2026 and `check_cbl84_varying` :1975 skip `R_select`, and the
lowering then finds no binder spelled `slx`. This is exactly the "Ws-X crashed with
BE-CPS-WF" failure mode the decision removes, now for SELECT names. The kept behaviour
is pinned by test/reg_CBL67_binder_select_data.ml r11 Z1 cells ("case-variant SELECT
SEARCH rebind compiles with value", `t_r11_utxo_lower_refuses`); those pins encode the
old case-insensitive rule and need updating for the user-requested change (or an
explicit user ruling that SELECT names are exempt). Author inventory row 14 records
this as kept without a ruling.

## B3. Flow-local binder names: case-variant reference crashes unlocated

Probes (all BASE = HEAD = unlocated `[BE-CPS-WF] Free variable in CPS`, default and
b0, pasted and shared):
- probes/match_binder.*.cbl: `EVALUATE MATCHING RDM WHEN CONSTR 0 (amt) COMPUTE L = AMT`
  -> `Free variable ... AMT`
- probes/pv_undeclared_mixed.*.cbl: `PERFORM VARYING QQ FROM 1 BY 1 UNTIL qq > 3`
  -> `Free variable ... qq`
- probes3/map_binder_upper.full.cbl: `PERFORM VARYING k, v IN M MOVE K TO WS-B`
  -> `Free variable ... K`
Exact twins (match_binder_ok, map_binder_ok) compile byte-identically to BASE.
Cause: binders are installed with their authored spelling in `ctx.local_overrides`
(exact assoc, transform_expr.ml:1143) and no check compares a `R_unknown` name against
the in-scope binder spellings; `check_cbl77_bare`'s `R_unknown` arm (:2027-2046) only
knows INDEXED BY indexes. Inventory row 15 calls these "exact already; shadowing, not
resolution" and adds no located refusal, so the unlocated crash the decision targets
remains for every binder class (MATCHING arm binders, MAP key/value, PERFORM VARYING
counters without a DATA declaration). The controller's rule for this review ("any
remaining ... unlocated crash for a case mismatch is BLOCKING") applies. A suggested
fix: in the `R_unknown` arm, find a `local_overrides` key with `same_ident` and raise
CBL-84 naming the binder spelling (location: the binder's install statement, or the
reference statement when no span is recorded).

# Nonblocking notes

N1. USAGE.md:1073 (the order's ":1033") is now stale: "Index spelling is case-sensitive
as in the rest of the compiler: `SET gi TO 2` with `INDEXED BY GI` binds a different
spelling than the declared index the scan starts from." On HEAD `SET gi TO 2` is a
located CBL-84 (probes/idx_set.*: `ti is not declared; did you mean TI (declared at
19:11)?`). The order asked for :1033 to be made consistent; the author's report lists
only :303/:754/:887.

N2. Disclosure: the USAGE CBL-84 section (USAGE.md:594-625) and the corpus register
entry say the refusal "covers every reference position the CBL-77 pre-pass walks" and do
not mention the kept tolerances (SELECT names, SCRIPT-PARAMETERS names, flow-local
binders, VARYING over tables without INDEXED BY). Whatever B1-B3 resolve to, the docs
must state the actual rule.

N3. `SEARCH <non-INDEXED table> VARYING ws-i` with `01 WS-I` compiles on HEAD
(probes/t2_search_varying_wsi, probes2/t2_varying_lower_ws_n,
t2_varying_lower_linkage_n; carve-out in 77738b28f, check_cbl84_varying :1947
`if indexed`). Value probes show the lowercase and exact spellings produce
byte-identical UPLC (probes2/v_t2_wsi vs v_t2_WSI -> 104; v_t2_wsi_body vs
v_t2_WSI_body -> 102, cmp equal), so there is no silent value divergence: on such
tables VARYING introduces a binder in both spellings (as the lane-65 CBL-83 register
text documents). I therefore do not block on it, but the carve-out exists only to keep
reg_CBL61 `t_search_case_refused`'s CBL-57 pin, and that choice should be shown to the
user with the evidence rather than decided in the lane; and it must be disclosed (N2).

N4. Paragraph target location is inconsistent: `PERFORM my-para.` and
`PERFORM my-para THRU P2.` are located at the statement start (41:12, the PERFORM
keyword; check_cbl84_paragraph :1023 uses `st.loc`), while `PERFORM my-para 2 TIMES.`
is located at the name (41:20). The test pins the statement-start column for the plain
form. Prefer the name span for all PERFORM forms.

N5. Index "declared at" renders the *table's* position: `did you mean TI (declared at
19:11)` where 19:11 is `TBL` (`{ t with c77_spelling = idx }` at :1986 and :2045). The
line is right, the column is the table's; acceptable, but note it in the comment or
record the INDEXED BY span.

N6. Qualifier mismatches are located at the operand start (`N OF g` -> 41:24, the `N`)
while the message names `g`; acceptable (operand span), could use the qualifier token.

N7. Code structure (Q6): one message/raise helper (`refuse_case_mismatch[_at]`,
:1006-1017) but seven hook sites: `refuse_ambiguous_at` single-candidate arm (:1038),
`check_cbl77_qualified` (:2230, field + qualifier walk), `check_cbl77_cond` (:2342, 88
fallback), `check_cbl77_bare` R_unknown arm (:2027), `check_cbl84_varying` (:1939, called
from the pre-pass SearchStmt arm and again as a lowering backstop at :12733),
`check_cbl84_paragraph` (:1023), `check_cbl84_redefines_targets` (:3902). The INDEXED BY
index rule is duplicated verbatim between :1977-1990 and :2031-2046 (extract one
helper). `indexed_by_tables` rebuilds the index list per reference (unmeasured; fine
for now). Comments are accurate and cite the decision; the `refuse_ambiguous_at` hook
comment explains why two case-variant declarations still reach CBL-77. The gate
(`ctx.cbl57_active`) matches CBL-57/81/82/83.

N8. The CBL-84 suite's exact-value cells call `pluc` from PATH (test file :119) rather
than the pinned store path the common rules name; under the dune/nix env PATH resolves
to the pinned binary (verified with `direnv exec head-wt command -v pluc`).

N9. Pre-existing, outside the decision: `MOVE 1 TO ZZZ` with no declaration compiles
on BASE and HEAD (probes2/undeclared_write, invisible variable), and `COMPUTE L = ZZZ`
is an unlocated BE-CPS-WF on both (probes2/undeclared_plain). The decision only covers
case mismatches; a follow-up "undeclared name" rule would close the same failure mode
generally. Also pre-existing: WS `input-n` + LINKAGE `INPUT-N` gives CBL-77 ("qualify
it") rather than CBL-61 on both (probes/decl_ws_lk).

N10. Author's sweep: survey_files.txt lists 709 of 814 tracked .cbl/.cabol/.cabal files;
the 105 omitted are lode/language-family/packages/** (92), lode/critical-review/** (12)
and comparison/** (1). I swept the 104 non-Midnight ones: 99 SAME-FAIL (identical
LINK004 / syntax / target errors on both), 5 SAME-OK, no code flip, no CBL-84
(sweep_missing.tsv). The order's corpus-translation directory holds no CABOL sources.
The one NEWLY-REFUSED row in sweep3.tsv (CU-229, exit 124) was a 120 s timeout: with a
900 s bound BASE (107 s) and HEAD (82 s) compile it byte-identically (cu229.log).

# What I verified (Q1-Q6)

Q1 Coverage. For each class, a case-only mismatch at the listed positions gives the
located CBL-84 on pasted and shared paths at default and b0 (probes.tsv, probes2.tsv,
probes3.tsv; "B:" = BASE behaviour):
- WS scalar: read (B: BE-CPS-WF), write MOVE (B: compiles, wrong value), COMPUTE dest
  (B: compiles), ADD/SUBTRACT, DISPLAY, EVALUATE subject and WHEN operand, IF condition,
  IF rhs, MOVE source, PERFORM UNTIL condition, PERFORM n TIMES count, GOBACK RETURNING,
  INSPECT target/TALLYING counter/FOR item, INSPECT REPLACING target, STRING source and
  INTO target, CALL USING and RETURNING, mixed case `Ws-X`.
- Table leaf and index: subscripted read/write with lowercase leaf (`e(1)`), lowercase
  index subscript (`E(ti)`), subscript with lowercase data item (`E(j)`), IF on a
  subscripted leaf, index read/condition, SET ti (B: compiles, binds another spelling),
  SET J TO ti, SEARCH tbl / SEARCH ALL tbl (B: compiles), SEARCH TBL VARYING ti
  (B: compiles), VARYING j (B: BE-CPS-WF), index in WHEN subscript, WHEN body, AT END.
- LINKAGE: read (B: compiles, value 10), write (B: CBL-57; HEAD CBL-84 at the operand),
  condition, subscripted leaf and index (`lv(1)`, `LV(li)`), qualifier `INPUT-N OF
  datum` and field `input-n OF DATUM`, LINKAGE table `SEARCH lt`, `VARYING li`,
  `DISPLAY datum` (group), `VALIDATE SIGNATURE OF owner-key`, FIELD-INDEX alias
  `scr-fee` (row 24: covered by the pre-pass; B: compiles).
- Qualifiers: field side, qualifier side, write with either side, condition. (`IN` is
  not parsed by this grammar on BASE either.)
- 88: bare IF, IF NOT, SET matched TO TRUE (B: compiles). Qualified 88 syntax does not
  exist in the grammar except OMITTED.
- Paragraphs: PERFORM, THRU from/to, n TIMES, nested PERFORM inside a performed
  paragraph (B: unlocated "cannot lower PERFORM"/"Unsupported pattern"/BE-CPS-WF).
  `PERFORM para UNTIL/VARYING` are not grammar forms.
- REDEFINES: alias read (B: BE-CPS-WF), alias write (B: compiles), target at the
  declaration (B: compiles; HEAD 10:11 naming A-BASE 9:11).
- PERFORM VARYING: counter, UNTIL reference, body reference, FROM operand, read after
  END-PERFORM.
- MAP: `IN m` table name (B: unlocated Unsupported pattern; HEAD CBL-84).
- Kept-tolerance rows: 23 (SEARCH table) and 24 (FIELD-INDEX) are in fact covered by
  the pre-pass (acceptable); 19 VALIDATE/INSPECT covered; 14 SELECT and SCRIPT-PARAMETERS
  not covered (B1, B2); flow-local binders not covered (B3); non-INDEXED VARYING not
  covered (N3).
Message text: `<file>:<line>:<col>: error: [CBL-84] <ref> is not declared; did you mean
<DECL> (declared at <line:col | file:line:col>)? Names are case-sensitive.` Columns are
1-based at the reference token (verified by hand for MOVE/COMPUTE/SET/IF cells).
COPY-expanded declarations render the copybook path (probes/copy_lower:
`declared at .../cpy/rv84names.cpy:1:11`).

Q2 No false refusals. 31 exact-spelling controls compile byte-identically to BASE at
default and b0 (ws_prefix_ok with WS-X/WS-X1/WS-9A, filler_lower with `filler`/`FILLER`
and a lowercase-only item `ws-low`, copy_exact, copy_replacing_exact, kw_lower,
exact_all covering every construct, c88_ok, qual_ok, para_ok, match_binder_ok,
select_exact, sp_read_exact, fieldindex_exact, lk_validate_sig_ok, ws_inspect_ok,
ws_string_ok, call_ok, decl_scope_leaf_qual, decl_two_groups_qual). Value: v_exact gives
`(con integer 6)` on HEAD at default and b0; BASE gives 1 for `MOVE 5 TO ws-x`
(v_lower_ws) and 10 for `input-n` (v_lower_lk), both now CBL-84 on HEAD. Author sweep3:
668 SAME-OK / 40 SAME-FAIL re-read; CU-229 re-verified SAME (N10); omitted files swept
(N10).

Q3 Ambiguity rules. decl_ws_ws (`01 WS-X` + `01 ws-x`): CBL-77 at the second
declaration, same text as BASE. test/fixtures/cbl57_span/search_local_write.cabal: CBL-61
on HEAD (sweep3 and reg_CBL61 green; the 54b10300c fix). decl_scope_leaf (`01 WS-X`,
`05 ws-x` under H, reference `ws-x`): CBL-77 "ambiguous" on both; the qualified exact
reference `ws-x OF H` compiles byte-identically; `WS-X` bare is also CBL-77 on both.
decl_ws_lk (WS `input-n`, LINKAGE `INPUT-N`): CBL-77 on both (N9).

Q4 Messages/docs. Located at the reference token for data names, 88s, SET, VARYING,
subscripts; statement start for plain PERFORM/THRU (N4). Declared spelling and location
named in every cell. USAGE.md:303, :789 (old :754), :920-928 (old :887) are consistent
with the decision; :1073 (old :1033) is stale (N1); the CBL-84 section and register
entry overstate coverage (N2). `make test-register-numbers`: no duplicates.

Q5 Tests. test/reg_CBL84_case_sensitive_names.ml: 55 cells, exact refusal text with
line:col per class, pasted/shared x default/b0, twins (CBL-77, CBL-83 x2, Midnight x2),
exact-value controls through pluc (6 at default and b0). On HEAD: 55/55 OK. Built and
run against BASE (test + dune stanza copied into the detached BASE worktree): 48/55
fail, the 7 passing are the kept-behaviour twins and exact controls, so every refusal
cell discriminates. Also green on HEAD: reg_CBL57 (33), reg_CBL58 (11), reg_CBL61 (61),
reg_CBL77 (134, with CABOL_REVIEW_CLI), reg_search_indexed (34), reg_WOB_occurs_index
(22), reg_CBL67 (85), test/cps/test_located_cps.

Q6 Code quality: see N7. 325 lines in src/cps/transform_expr.ml (+310/-15) plus docs,
register, test and stanza; no other source files touched; Midnight files untouched
(git diff --stat). Midnight probes (midnight_ws, midnight_case) give byte-identical
stderr and exit codes on BASE and HEAD.

Commands (all under `direnv exec <wt>`, DUNE_CACHE=disabled, -j 1, timeout):
`dune build @install` (BASE 4 min, HEAD 3 min); probe runs via
T/namecase/review-r1/run_probes{,2,3}.sh; suites via run_suites.sh and the
CABOL_REVIEW_CLI rerun (suites.log, suites2.log); `make test-register-numbers`;
`sweep.sh` over missing_nonmid.txt (sweep_missing.tsv). No lake/Lean, no push, no
stash operations, lane worktree untouched.
