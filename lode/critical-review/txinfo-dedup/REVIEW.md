Reviewer: Claude Fable (subagent), lane 71 review r1, 2026-11-11

Lane: worktree /Users/angerman/Projects/zw3rk/cabol-txdedup, branch
family/txinfo-dedup-20261111, HEAD 7b4fed875 (ac06dfe4e implementation,
7b4fed875 DEBT closure), BASE df6a25d4a. Compilers: HEAD
`_build/install/default/bin/cardalog` (rebuilt, `dune build @install -j 1`,
DUNE_CACHE=disabled, rc=0, binary unchanged), BASE built in
T/txdedup/r1/base-wt (rc=0). Evaluator:
/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc. All
scratch under T/txdedup/review-r1/ (probes/, out/, rows-report*.txt,
rows-results*.json, probe_rows*.py, build-*.log, test_*.log).

# VERDICT: REVISE

The skip is unsound. The analysis counts a decode under negation
(`not(...)`) as proof of the TxInfo envelope, but negation lowers in
Count mode where a malformed TxInfo is a skipped row, not a reject. On
programs that qualify through such a goal HEAD ACCEPTS a tag-1 or
17-field TxInfo that BASE (and MAIN) reject, at default, -O0 and -O1.
A second, verdict-preserving defect moves -O0/-O1 named checks to
evaluator faults when a `count` aggregate or a negation over the
transaction runs before the Bool-mode decode in a callee clause.

# BLOCKING

## B1. `not(reader(Tx, ...))` counts as a decode: malformed TxInfo accepted

Probe T/txdedup/review-r1/probes/p1_not.clog (header as the locked
vesting fixture; cancel-style path "accept when the beneficiary did NOT
sign"):

    claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, _D))))) :-
        not(tx_signer(TxInfo, B)).

Compiles on both sides; HEAD takes the skip (flat default 793 -> 634,
-O1 2069 -> 1658, -O0 2086 -> 1676). Real-pluc verdicts (rows from
`vesting_context(signatories=())`, the well-formed accept path, and the
signed context; BASE -> HEAD; T/txdedup/review-r1/rows-report.txt and
rows-report-o0.txt):

| row (TxInfo mutation) | default BASE -> HEAD | -O1 BASE -> HEAD | -O0 BASE -> HEAD |
|---|---|---|---|
| unsigned (well-formed) | accept -> accept | accept -> accept | accept -> accept |
| unsigned/tag1 (Constr 1, 16 fields) | reject/check -> **accept** | reject/check -> **accept** | reject/check -> **accept** |
| unsigned/17 (Constr 0, 17 fields) | reject/check -> **accept** | reject/check -> **accept** | reject/check -> **accept** |
| unsigned/15 | reject/evaluator -> reject/evaluator | reject/check -> **reject/evaluator** | reject/check -> **reject/evaluator** |
| unsigned/0 | reject/evaluator -> reject/evaluator | reject/check -> **reject/evaluator** | reject/check -> **reject/evaluator** |
| unsigned/int, /list, /map, /bytes (TxInfo not a Constr) | reject/evaluator -> reject/evaluator | reject/check -> **reject/evaluator** | reject/check -> **reject/evaluator** |

The `signed/*` twins behave identically (the negated reader fails on the
well-formed signed row, so the signed base rejects on both sides, and
every malformed signed twin flips exactly as above). Same table for
p2_nothelper.clog (the negation wraps a user helper
`signed(Tx, K) :- tx_signer(Tx, K).`) and p3_twoclause.clog (callee
`ok(Tx,K) :- tx_signer(Tx,K).  ok(Tx,K) :- not(tx_signer(Tx,K)).`,
whose second clause makes `ok/2` total: HEAD accepts tag-1/17-field
TxInfo on the signed row too, BASE rejects/check).

Root cause (file:line on the lane HEAD):
- src/cardalog/locked_fold.ml:444-449 `lower_negation` lowers `not(G)`
  as `count(G, N), N =< 0`, i.e. the inner goal runs in Count mode.
- src/cardalog/locked_lower_common.ml:735-738 `constr_skips` is
  (false,false,false) in Count mode, but the Count-mode arm of
  `decode_constr` (locked_lower_common.ml:791-809) unwraps with a raw
  `PUnConstrData` (no kind test, so a non-Constr faults: the -O0/-O1
  named->evaluator shift) and turns a tag mismatch or a surplus field
  into the fold's `fail` (a skipped row, count 0), which `not` then
  turns into success: the accept of tag-1 and 17-field TxInfo.
- src/cardalog/locked_lower.ml:957-958 `txinfo_skip_goal_decodes`
  recurses into `T.G_not { inner }` and credits the inner call as a
  decode; locked_lower.ml:926-932 `txinfo_skip_goal_disqualifies`
  only disqualifies a `G_not` whose inner is an aggregate/compare, which
  the parser forbids (locked_parse.ml:288-320: `not` takes a plain
  relation call), so a negated call never disqualifies.
- The comment at locked_lower.ml:872-873 ("Negation runs its goal
  before negating, so a decoding call under [\+] still counts") and
  :924 ("Calls (negated or not) never disqualify") state the false
  premise.

Contract impact: ruling 18 (envelope tag 0 / exactly 16 fields checked
by default) is lost on these programs; D2 (-O0/-O1 keep every named
check) is broken on the kind/15/0 rows. BASE and MAIN reject every row
above; this is a BASE-reject -> HEAD-accept.

Required fix: a `G_not` that mentions the variable anywhere in its
inner goal must disqualify the clause (like aggregates), and must never
count as a decode; apply the same rule inside callee clauses (B2).

## B2. Aggregates/negation in callee clauses are not disqualified: -O0/-O1 named checks become evaluator faults

Probe T/txdedup/review-r1/probes/p5_count_callee.clog (CU-144 idiom
moved into a helper that also decodes in Bool mode):

    present(Tx, K) :- tx_signer(Tx, K).
    checks(Tx, B, D) :-
        count(present(Tx, _), N), N >= 1,
        tx_signer(Tx, B), tx_validity_start(Tx, From), From >= D.
    claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, D))))) :-
        checks(TxInfo, B, D).

HEAD takes the skip (flat default 1211 -> 1036, -O1 3248 -> 2837).
Verdicts are unchanged on every row, but at -O1 and -O0 the rows
`signed/15`, `signed/0`, `signed/int`, `/list`, `/map`, `/bytes` (and
their unsigned twins) move reject/check -> reject/evaluator (BASE named
the check in the gate; on HEAD the Count-mode `count(present(Tx,_))`
runs first and its raw `PUnConstrData`/`PHeadList` fault). Default is
unchanged (D2 already raw there).

Root cause: `txinfo_skip_goal_disqualifies` is applied only to the
entry clause (locked_lower.ml:991-1004, `txinfo_skip_entry_clause`);
`txinfo_skip_relation_decodes` (locked_lower.ml:961-989) accepts a
callee clause as soon as some body goal decodes the head variable,
without checking the other goals of that clause. p4_not_then_bool.clog
(`not(tx_signer(TxInfo,B)), tx_validity_start(TxInfo,From), From >= D`
at the entry) shows the same -O0/-O1 named -> evaluator shift at the
entry level through the G_not path of B1.

Per the order ("an -O1 named check that becomes an evaluator fault is
BLOCKING") and D2, this blocks on its own even after B1 is fixed.

Required fix: the disqualification rule must hold for every clause on
the decode path (entry and callee): if any goal of the clause mentions
the position's variable inside a `count`/`sum`/`not`/comparison, the
clause does not qualify for that position. Add p1/p2/p3/p4/p5 (or
equivalents) as value-level regression rows in a cardalog suite at
default, -O0 and -O1.

# Nonblocking notes

N1. DEBT-TXINFO-GATE-DUPLICATE-WALK is closed in 7b4fed875 (lode/DEBT.md).
With B1/B2 open the closure is premature; reopen or narrow it until the
fix lands and the regression rows exist.

N2. locked_lower.ml:997: the entry-head branch
`pattern when txinfo_skip_full_pattern pattern -> true` is unreachable:
the checker refuses an inline `tx_info(...)` in script_context field 1
of an entry head (CLOG-E3007 "script_context field 1 (tx_info) is a
variable position", probes/refused/p6_fullhead.clog + .log). Harmless
(the same predicate is live for callee/library heads at :978), but the
header comment (:862-864) describes it as a qualifying entry shape.

N3. Author report byte ranges: the sweep diff is default -159..-192,
-O0 -411..-413, -O1 -410..-415, -O2 -358..-359 (my recomputation from
T/txdedup/r1/sweep-{base,new}/summary-base.txt); the report says
default -146..-181, -O0/-O1 -407..-415. Direction and counts (88 cells,
22 programs, 0 rises, 0 rc changes, 0 blueprint changes) agree.

N4. The survey and the 19-row adversarial sweep cannot see B1/B2: no
surveyed or swept module has a qualifying clause that mentions the
transaction under `not`/`count` (the author's own census found the
count-only clauses, e.g. CU-032/CU-144-style, do not qualify because
they have no Bool decode). Equality there is necessary, not sufficient.

N5. Observed while probing: p5 at -O0 on BASE evaluates but does not
flat-encode (pluc flat 0 bytes) while HEAD does (2872): the N8 nesting
headroom motivation is real on deeper programs. Not a lane-71 defect.

# Answers to the order's questions

Q1 (soundness): NOT sound; see B1 and B2. Checked constructions:
- decoding goal under negation-as-failure: B1 (accept flips).
- only some callee alternatives decode: p8_mixed_callee.clog
  (`ok(Tx,K,_) :- tx_signer(Tx,K).  ok(_,_,D) :- D >= 10^12.`): walk
  kept, HEAD byte-identical to BASE (854 / 2457), all rows equal. OK.
- head that ignores the transaction: p7_ignores.clog: walk kept,
  byte-identical (566 / 1781 / unchecked 208), all rows equal. OK.
- disjunction / if-then-else / cut: not goal forms of the typed AST
  (locked_typed.ml:60-85 has only G_call/G_compare/G_aggregate/G_not);
  clause-level disjunction is covered by p3/p8.
- decode after an accepting goal: bodies are conjunctions; the only
  early "accept" is the fold/negation semantics of B1/B2.
- callee head with fewer than 16 fields / wrong tag:
  `txinfo_skip_full_pattern` requires tag 0 and exactly 16 (:890-894);
  a non-matching constr head returns false (:984). OK by reading.
- var passed to a primitive/external: callee has no clauses -> false
  (:969-972). OK by reading.
- recursion: `seen` cycle guard + memo (:961-989). OK by reading.
- tag+arity without kinds (FC05/FC06 style): those call sites are
  unchanged (family_ports.ml:1005, fc05_dispatch_family.ml:1344,
  fc06_dispatch_family.ml:678 pass no flag). OK.
- unchecked=ledger-context: both sides identical on every probe.
- policy predicate (:1014-1016): ledger && txinfo_arity && (fault_guards
  || d2 || not field_kinds): correct mirror of the gate's with_pair /
  check_tx_info conditions (purpose_shape_gate.ml:270-278, 468-476).

Q2 (survey/adversarial equality): CONFIRMED from the author's JSON
(T/txdedup/r1/survey-{base,new}.json): 212 records, same keys, 0 compile
changes, 0 verdict changes, exactly 2 kind changes (locked-cardalog
default txinfo:15 and txinfo:0, evaluator -> check), 0 flat rises, 2
falls (locked-cardalog default 992->818, o1 2956->2545). -O1 cardalog
kinds unchanged vs BASE (the 10 non-named -O1 rejects are
port-cardalog-fc05 payload rows, identical on BASE). Adversarial:
adv-new.json vs T/txinfoenv/review-r1/adv/probe-results.json head side,
456 cells, 0 diffs (3 fc04 default-unchecked cells COMPILE-FAIL on both,
pre-existing). See N4 for why this does not establish soundness.

Q3 (bytes, fees, headroom): CONFIRMED. p0_base.clog (= the vesting
fixture) HEAD vs BASE with pluc --costs-stdout on the valid row:
default flat 992 -> 818, mem 94238 -> 75849, cpu 23546874 -> 17990512,
fee 50783.26 -> 41665.60; -O1 flat 2956 -> 2545, mem 335133 -> 282417,
cpu 84966693 -> 71004210, fee 155527.27 -> 133394.86; -O0 2986 -> 2575.
Sweep: 764 cells, 0 rises (N3 for the ranges). Survey: 0 flat rises.
Headroom floors 371/85/96/232: `test_guard_blueprint.exe` on the HEAD
binary (OUNIT_RUNNER=sequential) "Ran: 4 tests OK" with the suite's own
wrap probe, so the floors are value-backed (T/txdedup/review-r1/
test_guard_blueprint.log); headroom-new.json fixture minima match.

Q4 (test_locked_purpose.ml): main 9b3329676 keeps `if own = "spending"`
and flips the pinned verdict to `false` for the two TxInfo columns on
the spending head only; the lane removes the `if` and pins `false` on
every named head. Same hunk, different comment and code lines, so the
merge conflicts textually. Semantically the lane's assertion is a strict
superset of main's and passes on the lane tree (`test_locked_purpose.exe`
"Ran: 8 tests OK", T/txdedup/review-r1/test_locked_purpose.log); main's
version passes trivially on the lane tree. Resolution: take the lane's
loop (stronger pin) and merge the two comments (keep main's ruling-18
sentence, drop the lane's "verified failing" sentence or move it to the
commit message). Headroom re-pins: value-backed per Q3.

Q5 (code quality): the analysis sits on the typed AST, is memoized and
cycle-guarded, treats an unknown callee (primitive, no clauses, foreign
head shape) as "keep the walk", touches one call site and leaves the
single lowering path intact (only the existing `~skip_txinfo_envelope`
flag is driven). The defects are modal: it reasons about goal structure
without the lowering mode (Bool vs Count/Fold) that decides whether a
mismatch rejects or skips (B1), and it applies the disqualification rule
to the entry clause only (B2). The comments at :872-873 and :924 must be
corrected with the fix; N2 for the dead branch.

# What I verified (commands and outcomes)

- `git diff df6a25d4a 7b4fed875 --stat`: 4 files (DEBT.md, locked_lower.ml,
  test_guard_blueprint.ml, test_locked_purpose.ml); read in full.
- `DUNE_CACHE=disabled timeout 1500 direnv exec <lane> dune build @install -j 1`
  in the lane (rc=0) and in T/txdedup/r1/base-wt (rc=0).
- 9 probe programs compiled with both compilers at default, -O1,
  --unchecked=ledger-context (and -O0 for p0/p1/p5):
  T/txdedup/review-r1/out/compile-summary.txt.
- probe_rows.py / probe_rows_o0.py / probe_rows_p8.py: 26 rows per
  artifact (signed and unsigned contexts x {well-formed, tag1, 15, 17, 0,
  int, list, map, bytes, fee_bytes, range_list, sigs_map, txid_int,
  all16_ints}) evaluated with pluc --costs-stdout, BASE vs HEAD:
  rows-report.txt, rows-report-o0.txt, rows-report-p8.txt,
  rows-results*.json.
- Survey, adversarial and sweep equality recomputed from the author's
  JSON/summary files (python, above).
- `test_guard_blueprint.exe` 4/4 OK and `test_locked_purpose.exe` 8/8 OK
  on the HEAD binary, OUNIT_RUNNER=sequential, under timeout.
- Read: purpose_shape_gate.ml gate_term (171-500), locked_lower.ml
  analysis (857-1023) and call site (1118-1135), locked_lower_common.ml
  expect_data_tag/constr_skips/decode_constr (395-470, 735-850),
  locked_fold.ml lower_negation (444-449), locked_typed.ml, locked_parse.ml
  (count/sum/not forms), check_policy.ml (d2 at O3 only), lib
  cardano_plutus_v3.clog readers (200-330), lode/DEBT.md diff, main's
  9b3329676.
- Not run (per rules): full dune test, lake/Lean, heavy.sh sweep; the
  191-module sweep is taken from the author's summaries (byte columns
  recomputed, not re-measured).
