Reviewer: Claude Fable (subagent), lane 65 review r3, 2026-11-11

Lane: worktree /Users/angerman/Projects/zw3rk/cabol-searchidx, branch family/search-indexed-20261110,
HEAD e46402a0b (68d107269 refusals, 7c555e499 cells, 727b60f3f docs, 92ac1cffc B5 scope, e46402a0b
CBL-82 -> CBL-83 renumber), reviewed against r2 at 886502a99 and MAIN 7a0dfcc8f (author's main-wt exe).
Read-only. HEAD exe rebuilt with `dune build -j 1 @install` plus the suite executables (DUNE_CACHE=disabled,
under timeout); before the rebuild the exe already printed CBL-83, so it was post-final-commit.
Evaluator: the exact nix-store pluc through T/searchidx/review-r3/run.sh (r2 runner copy).
Probes: T/searchidx/review-r3/probes/ (r1+r2 probes copied, plus r3_*); results out/r3-probes.txt,
out/r3-vs-r2-values.txt, out/suites.txt, out/cmp-*, out/fx-*. Datum notation as before; the LINKAGE
VARYING programs use `Constr 0 [I 5, List [Constr 0 [I 5], Constr 0 [I 7]]]` (JJ = 5, table [5,7]).

# Verdict: ACCEPT

B5 and N1 are closed as located refusals exactly where the r2 defects were; the compiler-bug exit is gone
from every reachable integer-reading VARYING-LINKAGE form; the scoping is sound by value evidence; the
parser change preserves ASTs and the Menhir conflict set; codegen of accepted programs is unchanged from
r2; all suites pass. Two nonblocking items below, one of them (a mixed-case spelling crash) worth a
follow-up in the same family.

# (1) B5: located CBL-57 on every path

| probe | form | HEAD default / b0 / -O1 | r2 HEAD | MAIN |
|---|---|---|---|---|
| r2_vary_link | pasted, INDEXED BY table, `SEARCH G VARYING JJ` (LINKAGE JJ) | `r2_vary_link.cbl:25:29: error: [CBL-57] JJ is a LINKAGE item (read-only transaction input); MOVE it into a WORKING-STORAGE item and write that.` (all three) | `[BE-CPS-WF] Free variable JJ` | 15 |
| r2_vary_link_shared | twice-performed paragraph | same text at `:30:29`, default and b0 | BE-CPS-WF / b0 125 | 15 / b0 Free variable GI |
| r2_vary_link_loop | inside `PERFORM 1 TIMES` | same text at `:26:33`, default and b0 | 126 (accumulator masked it) | 15 |
| r3_sall_vary | `SEARCH ALL G VARYING JJ` | `[CABOL-SYNTAX-ERROR] 24:32` on both compilers: the grammar has no SEARCH ALL VARYING, so SearchAll passes `None` and the question is moot | | |

The location is the VARYING operand (column 29 = the `J` of `JJ` after `SEARCH G VARYING `), recorded by
the parser's new write span and read through `write_operand_loc ~target:0`. The hook sits on
`offset_varying` (`src/cps/transform.ml:4832-4854`), i.e. before the stepped binders install and before
the `with_entry` unwrap that crashed, so the pasted and shared paths and every budget go through it. No
VARYING-LINKAGE form that reads the entry value reaches the old `mk_var vv` any more.

# (2) Scoping: the still-allowed form does not write the LINKAGE item

| probe | program | HEAD d / b0 / -O1 | MAIN | COBOL |
|---|---|---|---|---|
| r3_link_noidx | table WITHOUT INDEXED BY, `SEARCH G VARYING JJ WHEN INPUT-N(JJ) = 7`, `R = L*10 + JJ` | 15 (L = 1 found at 2; JJ reads 5 after END-SEARCH) | 15 | no value: COBOL cannot SEARCH a table without INDEXED BY |
| r3_link_noidx_before | same, `R = JJ` before, `R*100 + L*10 + JJ` after | 515 | 515 | as above |
| r3_link_alpha | INDEXED BY table, VARYING a LINKAGE `PIC X(3)` (non-integer: legacy literal, not refused) | 12 (L=1, GI=2) | 1 | COBOL rejects a non-integer VARYING item |
| r3_link_group | INDEXED BY table, VARYING a LINKAGE group | 12 | 1 | rejects |

So in the allowed form the VARYING name is a pure flow-local binder: inside the SEARCH `JJ` is the position
literal (the WHEN finds 7 at 2), and after END-SEARCH a read of JJ resolves the script-context field again
and yields the datum's 5 (exactly MAIN's behaviour, UPLC byte-identical, cmp at default and b0). Nothing is
written to LINKAGE storage, and no later read observes a changed value, so CBL-57 ("writes to LINKAGE
items") is not contradicted; the pre-existing CBL-57 register text already says "the SEARCH index ... is a
flow-local binder and never refused". The refusal fires precisely where the search does read and write the
item's entry value (the offset rule). I agree with the scoping; extending the refusal to the no-INDEXED
form would be a policy choice, not a correctness need. The two non-integer LINKAGE cases are programs
COBOL rejects; they keep the documented legacy literal and are observable-write-free too.

Tracked users: the author's `git grep` over `*.cabol`/`*.cbl` missed two `.cabal` fixtures that do use
SEARCH VARYING: test/fixtures/cbl57_span/search_local.cabal (`SEARCH WS-ROW VARYING N`, WS table without
INDEXED BY, N undeclared) and search_local_write.cabal. search_local: HEAD and MAIN UPLC byte-identical at
default and b0 (its `base-search_local.uplc` golden is 12357 bytes vs 62773 from a plain compile, so it
was produced with other options; HEAD == MAIN is the relevant fact). search_local_write: refused
`[CBL-61] N is declared in both WORKING-STORAGE ...` identically on both compilers. No other tracked source
contains SEARCH VARYING; search_test/search_all_test are byte-identical (cmp, default and b0).

# (3) N1: CBL-83 is located and fires only for undeclared names on INDEXED BY tables

| probe | VARYING name | HEAD default / b0 | MAIN | note |
|---|---|---|---|---|
| r2_vary_undecl | undeclared `Q`, INDEXED BY table | `r2_vary_undecl.cbl:24:29: error: [CBL-83] Q is not declared (no DATA DIVISION item, INDEXED BY index, or flow-local binder spells it); SEARCH VARYING needs a declared data item or index name.` (also -O1) | 12 | located, both budgets |
| r3_undecl_noidx | undeclared `Q`, table without INDEXED BY | 12 | 12 | not refused, byte-identical (cmp) |
| r3_ws_group | WS group `GRP` | 12 | 1 | not refused (legacy literal, documented) |
| r2_vary_alpha | WS `J PIC X` | 12 | 12 | not refused (documented) |
| r3_ws_cond | 88 condition-name `FLAG` | `[CBL-83] FLAG is not declared ...` at 26:29 | 1 | refused; COBOL also rejects a condition-name here, so the refusal is right, but the text "is not declared" is inaccurate for a declared 88 (N-r3-2) |
| r3_binder | loop counter `K` (`PERFORM VARYING K ... SEARCH G VARYING K`) | 123 (= COBOL: K 1 -> 2 by the offset rule, +1 by the loop) | 13 | flow-local binder exempt, offset rule applies |
| r3_idx_case | `VARYING gi` with `INDEXED BY GI` | 1 | 1 | exempt via `same_ident`; silent wrong value vs COBOL 12, identical to MAIN; documented case-sensitivity |
| r3_ws_case | `VARYING j` with `01 J PIC 9(3)` | `[BE-CPS-WF] Free variable in CPS (compiler bug): j` (default and b0) | 11 | N-r3-1 below |

# (4) Parser

`search_varying_opt` returns `(id, loc) option` and the action uses `Option.map fst varying`, so the
`SearchBasic` record is unchanged; the only new effect is `cbl57_record_write_span stmt [lloc]` for SEARCH
VARYING statements. `parser.conflicts` HEAD vs MAIN: 10 shift/reduce + 8 reduce/reduce states, 18 total,
674 lines in both; the conflict bodies are identical and only the state numbers shift (1185 vs 1186 ...),
as expected from one added production. Midnight shares the grammar but sees the same AST; the write spans
feed only `ctx.cbl57_spans` (transform_context.ml:386, transform.ml:10788), read solely by
`write_operand_loc` for refusal locations (transform_expr.ml:3366-3392), so a non-refusing program's
lowering is unaffected.

# (5) Sweep skip

Agreed, with evidence rather than argument alone. Both new checks are predicates that either raise before
lowering or do nothing; the parser adds span rows consumed only by refusal locations. r3 HEAD vs r2 HEAD
UPLC on 11 accepted probe programs (q2_varyj, q2_varyj_off, q2_varyhi, q4_nested_search2, q1_pv2,
r2_vary_miss, r2_loop_vary_j, q3_sall_start2, q1_hit, q1_later, r2_vary_alpha) at default, b0 and -O1: 33/33
byte-identical, and the values are the r2 ones (122, 121, 126, 222, 12, 32, 126, 11, 12, 1212, 12). HEAD
vs MAIN cmp: search_test, search_all_test, search_local.cabal, q2_noidx_vary, q2_noidx_impl, r3_link_noidx,
r3_undecl_noidx all IDENTICAL at default and b0; q4_times_vary_shared differs only by the r2 B4 change
already explained (21 -> 22). No program that compiles on both r2 and r3 can change codegen.

# (6) Diff 886502a99..e46402a0b, checks

`search_varying_is_undeclared` (transform_expr.ml:12167) is Cardano-gated (`cbl57_active`) and gated on
`program_binders_available`; exemptions (own index, implicit alias, local overrides, ScriptInfo names,
declared items) are as documented. `check_write_target ctx ~target:0` on `offset_varying` reuses the
existing CBL-57 machinery (WS-first, iteration binders exempt), so a WS item of the same name stays a WS
write (cell vary-shared-ws 127). `.mli` updated; comments accurate; USAGE and corpus text match the probed
behaviour (CBL-57 list, SEARCH section, CBL-83 section and DON'T). Register numbers: `make
test-register-numbers` clean (CBL-83 unique). No Midnight or lane-64 files touched beyond the shared
parser.mly production.

Suites on HEAD (CABOL_REVIEW_CLI = HEAD exe, OUNIT_RUNNER=sequential, direct executables; wall times
inflated by the host sleeping mid-run, all OK): reg_search_indexed 34, reg_CBL57_linkage_readonly 33,
reg_CBL57_r2_probes 25, test_search 3, test_located_cps 45, reg_C04 5, reg_C05 4, reg_CBL41_loop_boundaries
177, reg_CBL41b 52, reg_CBL58 10. The six new cells are value/refusal-level (forked compile, code and
operand-location pinned) and discriminate against r2 (r2 gave BE-CPS-WF / 125 / 3 where the cells expect
CBL-57 / CBL-57 / CBL-83).

# Nonblocking

N-r3-1. Mixed-case WS VARYING spelling crashes: `01 J PIC 9(3)` with `SEARCH G VARYING j` on an INDEXED BY
table gives an unlocated `[BE-CPS-WF] Free variable in CPS (compiler bug): j` on HEAD (default and b0),
where MAIN compiled it (11, legacy literal). Cause: `search_varying_reads_as_integer` finds the declaration
case-insensitively (`find_data_desc`), so the offset rule applies, but the CPS binder is the exact spelling
`J`, so `mk_var "j"` is free. Not blocking: the language's data-name binders are case-sensitive on MAIN
as well (r1 N2: `COMPUTE l = 4` binds a new variable; `WHEN INPUT-N(gi)` already crashes MAIN with the same
BE-CPS-WF), the lane documents index spelling as case-sensitive, and no tracked program mixes case. Fix
in the same family: require the exact spelling in the declared-item arm, or refuse a mixed-case VARYING
spelling with a located error.
N-r3-2. CBL-83 text for a condition-name (`VARYING FLAG` with `88 FLAG`) says "is not declared"; the
refusal is right (COBOL rejects it too) but the wording should say the name is an 88 condition, not a data
item or index.
N-r3-3. The author's tracked-source search should include `*.cabal` (two SEARCH VARYING fixtures exist,
both unchanged, see (2)).
