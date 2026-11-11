Reviewer: Claude Fable (subagent), lane 71 review r2, 2026-11-11

Lane: /Users/angerman/Projects/zw3rk/cabol-txdedup, branch
family/txinfo-dedup-20261111, HEAD 7d85b63c9 (e12869525 merge of main
a8e5dff6e, fa634f214 allow-list, 0cd3600e4 cells, 7d85b63c9 DEBT note).
BASE for value comparisons: df6a25d4a (T/txdedup/r1/base-wt, r1 build).
HEAD rebuilt: `DUNE_CACHE=disabled timeout 1500 direnv exec <lane> dune
build @install -j 1` rc=0. Evaluator:
/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc. Scratch:
T/txdedup/review-r2/ (probes/, probes/refusals/, out/, skip-table.txt,
rows-report.txt, rows-results.json, probe_rows.py, build-head.log,
test_ledgershape_payload.log).

# VERDICT: REVISE

B1 and B2 are repaired: p1..p5 keep the gate walk and are byte-identical
to BASE at default, -O0 and -O1, every malformed row rejects with the
named check at -O0/-O1, verdicts at default equal BASE, valid rows
accept. The allow-list is still breakable on the D2 axis: a plain call
to a user relation that consumes the transaction under `not`/`count`
is neither a decode nor a disqualifier, so it is ignored, and when it
runs before the credited Bool decode the -O0/-O1 named checks of the
gate become evaluator faults. Four probes (one by aliasing the same
actual into two formals, which the new header comment says cannot
arise) take the skip and lose the named checks. No verdict flips: this
is the B2 class (D2), not the B1 security class.

# BLOCKING

## B3. Transaction consumption through a non-decoding plain call is not disqualified (-O0/-O1 named checks become evaluator faults)

The r2 rule (src/cardalog/locked_lower.ml:953-956) disqualifies only a
`G_not`/`G_aggregate`/`G_compare` goal that itself mentions the
variable; a `G_call` never disqualifies (:955 `T.G_call _ -> false`).
`txinfo_skip_goal_decodes` (:971-986) and
`txinfo_skip_relation_decodes` (:988-1026) descend only into the call
that is being credited as the decode. A sibling call, a call inside the
credited decoder's clause, or a second formal bound to the same actual
is therefore never inspected, although it lowers in Count mode on the
same value before the Bool decode runs.

Probes (header as the vesting fixture; T/txdedup/review-r2/probes/):

q1_sibling.clog
    a(Tx, K) :- not(tx_signer(Tx, K)).
    b(Tx, _K, D) :- tx_validity_start(Tx, From), From >= D.
    claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, D))))) :-
        a(TxInfo, B), b(TxInfo, B, D).

q2_alias.clog (same actual in two formals; the header comment :892-896
"no second name for the same value can arise" is false across the
clause boundary)
    h(A, B, K, D) :- not(tx_signer(A, K)), tx_validity_start(B, From), From >= D.
    claim(...) :- h(TxInfo, TxInfo, B, D).

q3_chain.clog (depth 2 inside the credited decoder)
    b(Tx, K) :- not(tx_signer(Tx, K)).
    a(Tx, K, D) :- b(Tx, K), tx_validity_start(Tx, From), From >= D.
    claim(...) :- a(TxInfo, B, D).

q5_count_sibling.clog (CU-144 idiom in a sibling helper)
    present(Tx, K) :- tx_signer(Tx, K).
    enough(Tx) :- count(present(Tx, _), N), N >= 1.
    claim(...) :- enough(TxInfo), tx_signer(TxInfo, B), tx_validity_start(TxInfo, From), From >= D.

All four take the skip on HEAD (skip-table.txt: q1 default 1129->962,
-O0 3090->2679, -O1 3058->2647; q2 1121->954 / 3082->2672 / 3050->2639;
q3 = q1; q5 default 1211->1036, -O1 3248->2837). Real pluc, BASE ->
HEAD (rows-report.txt), identical pattern on all four at -O0 and -O1,
on both the signed and the unsigned context:

| TxInfo row | default | -O0 | -O1 |
|---|---|---|---|
| well-formed accepting row | accept -> accept | accept -> accept | accept -> accept |
| well-formed rejecting row | reject/check -> reject/check | same | same |
| tag1, 17 fields | reject -> reject (same kind) | reject/check -> reject/check | reject/check -> reject/check |
| 15 fields, 0 fields | reject/evaluator -> reject/evaluator | reject/check -> **reject/evaluator** | reject/check -> **reject/evaluator** |
| int / list / map / bytes (not a Constr) | reject/evaluator -> reject/evaluator | reject/check -> **reject/evaluator** | reject/check -> **reject/evaluator** |

Cause at value level: the sibling/inner `not`/`count` goal lowers in
Count mode (locked_fold.ml:444 `lower_negation`, `lower_count`), whose
`decode_constr` arm (locked_lower_common.ml:791-809) is a raw
`PUnConstrData` + `PHeadList` walk; on a non-Constr or short TxInfo it
faults before the Bool decode (or the gate, on BASE) can name the
check. Contract: D2 (-O0/-O1 keep every named check) and the r1 order's
BLOCKING criterion ("an -O1 named check that becomes an evaluator
fault").

Required fix (keeps the allow-list spirit): every goal that mentions
the tracked variable must be on the allow-list, not only one of them.
Concretely, for every `G_call` in the clause that passes the variable
at any position (including the same actual at two positions), require
`txinfo_skip_relation_decodes` at that position (every callee clause
disqualification-free and decoding), and let any such call that fails
disqualify the clause. Then q1 (a/2 at 0 is disqualified), q2 (h/4 at
0), q3 (b/2 at 0, inside a/3) and q5 (enough/1 at 0) keep the walk;
the fixture, owner_wins, CU-125 and the 22 sweep programs still
qualify only if all their transaction-mentioning calls decode (the
author must re-measure the sweep; a program that passes the
transaction to a non-decoding helper will legitimately lose the skip).
Add q1/q2/q3/q5 (and their `not`/`count`-removed twins) to the
test_ledgershape_payload cells.

# Nonblocking notes

N1. The DEBT note (7d85b63c9) keeps DEBT-TXINFO-GATE-DUPLICATE-WALK
CLOSED and the header comment (:860-918) claims completeness ("the
whole-goal mention check below covers every channel"). Both need the
B3 correction; the aliasing sentence at :892-896 must be rewritten
(aliasing across the call boundary is expressible).

N2. r1 N2 (dead entry full-pattern branch at :1034) stands, harmless.

N3. The new cells classify an evaluator reject by the substring
"Type mismatch" in pluc's output (test_ledgershape_payload.ml, txd_got);
pluc's `PHeadList` on an empty list reports differently in some
versions. It passed 47/47 here with the pinned pluc; keep the pinned
path.

# Answers

(1) r1 probes on HEAD 7d85b63c9 vs BASE (rows-report.txt, 26 rows per
artifact, default/-O0/-O1): p1_not, p2_nothelper, p3_twoclause,
p4_not_then_bool, p5_count_callee, p7_ignores, p8_mixed_callee are
byte-identical to BASE at all three levels (skip-table.txt "same") and
every row is identical: all malformed TxInfo rows reject/check at
-O0/-O1, default verdicts equal BASE, valid rows accept (p1/p2 unsigned,
p3 both, p4 unsigned, p5 signed). p0_base (the fixture) still takes the
skip (992->818, 2986->2575, 2956->2545) with only the two N3 rows
moving evaluator->check at default. q4_cmp_callee (user predicate whose
body is only a comparison, next to a real decode) takes the skip
soundly: same two N3 moves at default, -O0/-O1 identical. The author's
cell suite `test_ledgershape_payload.exe` runs 47/47 OK on the HEAD
binary (OUNIT_RUNNER=sequential); its programs match my probes and pin
named checks at -O0/-O1, verdict-only for the D2 rows at default. The
fail-proof T/txdedup/r2/buggy-failproof.txt shows p1..p3 tag1/17 accept
on 7b4fed875.

(2) Breaking attempts:
- variable through a second argument / aliased: q2_alias BREAKS (B3).
- sibling or nested plain call that negates/counts: q1, q3, q5 BREAK (B3).
- if-then-else, disjunction, cut, `\+`, `=`, findall, forall,
  aggregate_all: none is CardaLog. Compiles of probes/refusals/*.clog on
  HEAD: `\+` "invalid character '\'"; `;` "invalid character ';'";
  `->` "invalid term: `-` must be followed by decimal digits"; `!`
  "Prolog cut (!) is not CardaLog"; `=` "invalid character '='";
  findall/3 and aggregate_all/3 "unknown relation" (CLOG-E3008);
  forall parse error. Grammar: locked_parse.ml:326-398 `parse_goal`
  admits only `not(Rel(args))`, `count(...)`/`sum(...)`, a relation
  call, or a variable/integer comparison with `>=`/`>`/`<=`;
  syntax.ml tokens have no `;`, `->`, `!`, `=`, `\`. The typed AST
  (locked_typed.ml:60-85) has the same four goal forms.
- "no intra-clause aliasing is expressible": TRUE inside one clause body
  (no unification/equality goal; comparisons are on integers), FALSE
  across the call boundary: the same actual can bind two formals (q2),
  and a repeated head formal is an alias the lowering itself handles
  (locked_lower.ml:453 "Head unification of a repeated formal ... adds
  an alias"). The analysis matches by position, so the alias escapes it.
- decode only in a clause the checker never reaches: a callee whose
  other clause does not decode fails `for_all` (p8_mixed_callee keeps
  the walk, byte-identical); a never-matching literal head cannot make
  a non-decoding clause disappear from `for_all`. Conservative.
- recursion through a callee that eventually negates: q3 (depth 2)
  breaks per B3; deeper chains behave the same. The `seen` cycle guard
  returns false on a cycle (conservative).
- a user predicate whose body is only a comparison: q4 sound (above).

(3) Sweep: T/txdedup/r2/sweep-fixed/summary-fixed.txt vs r1
sweep-base: 764 cells, same keys, 0 rc changes, 0 rises, 88 falls over
22 programs; vs the r1 (buggy) head summary: 0 cells differ, so no
swept module lost the skip. Headroom: headroom-fixed.json minima over
fixture/owner_wins/cu125/rewarding are default 360 (fixture 371),
-O0 85, -O1 96, -O2 232; the pinned floors 371/85/96/232
(test_guard_blueprint.ml:175-178) are the two-guard-source minima the
suite asserts (4/4 OK in r1 on the same bytes; the fixture artifacts
are byte-identical to r1: 818/2575/2545/2180). Survey
(survey-fixed.json vs survey-base.json): 212 records, 0 verdict
changes, exactly the 2 N3 kind moves, 0 flat rises. Adversarial
(adv-fixed.json vs lane-67 head side): 456 cells, 0 diffs.

(4) `git diff e15caa09f 7d85b63c9` is dominated by the main merge
(CABOL cps/parser/test files, 36 files); the lane's own changes after
the merge are 3 files (lode/DEBT.md, src/cardalog/locked_lower.ml,
test/cardalog/test_ledgershape_payload.ml), and the merge brought
nothing beyond main plus the lane's 5 r1 files (`git diff a8e5dff6e
e12869525 --stat`). test_locked_purpose.ml resolution: the lane's loop
with the merged ruling-18 comment, as recommended; `if own = "spending"`
removed, every head pins reject on the TxInfo columns. No other
BLOCKING item. The "no purpose accepts everything" cells are untouched.

# What I verified

- Read: fa634f214 diff of locked_lower.ml (allow-list 860-918,
  disqualify 953-956, decode 971-986, relation 988-1026, entry
  1028-1041), the cells diff, the DEBT note, the merge resolution,
  locked_parse.ml parse_goal/parse_not_goal/parse_aggregate_goal,
  syntax.ml tokens.
- Compiled 14 probes (p0..p8 from r1, q1..q5 new) with HEAD and BASE at
  default/-O0/-O1 (out/compile-summary.txt, skip-table.txt) and 8
  refusal spellings on HEAD (probes/refusals/*.log).
- probe_rows.py: 26 rows x 13 programs x 3 levels, pluc
  --costs-stdout, BASE vs HEAD (rows-report.txt, rows-results.json).
- test_ledgershape_payload.exe 47/47 OK on the HEAD binary.
- Recomputed survey, adversarial, sweep and headroom comparisons from
  the author's r2 JSON/summaries.
- Not run: full dune test, lake/Lean, heavy.sh (sweep taken from the
  author's summaries, bytes recomputed).
