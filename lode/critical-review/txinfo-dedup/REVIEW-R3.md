Reviewer: Claude Fable (subagent), lane 71 review r3, 2026-11-12

Lane: /Users/angerman/Projects/zw3rk/cabol-txdedup, branch
family/txinfo-dedup-20261111, HEAD d54ec39ad (441e7bbdd sibling-call
rule, 85f0872d5 cells, d54ec39ad DEBT note) on de62f86ee (review r2).
BASE for value comparisons: df6a25d4a (T/txdedup/r1/base-wt). HEAD
rebuilt: `DUNE_CACHE=disabled timeout 1500 direnv exec <lane> dune build
@install -j 1` rc=0. Evaluator:
/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc. Scratch:
T/txdedup/review-r3/ (probes/, out/, skip-table.txt, rows-report.txt,
rows-results.json, probe_rows.py, build-head.log,
test_ledgershape_payload.log).

# VERDICT: ACCEPT

B3 is repaired and I could not break the rule again. Every probe that
takes the skip (fixture, q4, s2, s5) rejects every malformed TxInfo row
with the named check at -O0/-O1, keeps BASE's verdict at default and
accepts its valid row; every probe that consumes the transaction under
`not`/`count` anywhere reachable, aliases it into a non-decoding
position, or passes it to a clauseless helper keeps the walk and is
byte-identical to BASE at default/-O0/-O1. Nothing BLOCKING in the
lane's r3 diff. One nonblocking recommendation on the CU-125 headroom.

# BLOCKING

None.

# Nonblocking notes

N1 (question 3, CU-125 headroom). With the walk back, CU-125 measures
327/11/19/171 (author's headroom-r3.json; all four levels compile and
flat-encode, blueprint ok), i.e. lane 67's state, and it is now the
thinnest tracked program (-O0: 11 wrap layers). The guard test
(test/cardalog/test_guard_blueprint.ml:165-166 `envelope_sources`, one
shared `headroom_floor` per level at :174-178, applied to every source
at :366) covers only the fixture and owner_wins, whose floors
371/85/96/232 say nothing about CU-125. Recommendation: add CU-125 as
a third `envelope_sources` entry with a per-source floor table (CU-125:
default 327, -O0 11, -O1 19, -O2 171; fixture/owner_wins unchanged)
instead of lowering the shared floors, so the guard asserts the
compile + flat-encode + blueprint coherence of the thinnest program and
a future walk/gate change that eats CU-125's 11 layers at -O0 fails a
tracked test. A regression of up to 10 layers at -O0 on CU-125 is
otherwise invisible until pluc refuses to encode. Not blocking: nothing
encode-fails today, and the state equals lane 67's accepted state.

N2. r1 N2 (dead entry full-pattern branch, now :1084) stands, harmless.

N3. s8_clauseless_helper (a declared-but-clauseless helper next to a
real decode, the CU-063/CU-125/CU-154 pattern) rejects every row on both
sides, including the valid ones: fail-closed by construction, so it has
no accepting valid row. It is a walk-kept control, byte-identical to
BASE.

N4. DEBT-TXINFO-GATE-DUPLICATE-WALK stays CLOSED with the r3 note; the
note's facts (19 programs keep the skip, 25629 bytes, three programs
lose it to clauseless helpers, floors unchanged) match my recomputation.

# Answers

(1) Probes on HEAD d54ec39ad vs BASE, 26 rows each (signed and unsigned
vesting contexts x {well-formed, tag1, 15, 17, 0, int, list, map,
bytes, fee_bytes, range_list, sigs_map, txid_int, all16_ints}) at
default/-O0/-O1 (rows-report.txt, rows-results.json):
- -O0/-O1: 0 row differences HEAD vs BASE over all 20 programs. For the
  four skip-taking programs (p0_base, q4_cmp_callee, s2, s5) every
  malformed row is reject/check at -O0 and -O1 (the field-level rows
  that the readers accept, e.g. fee_bytes/txid_int, accept on both
  sides as before: the gate never checked field kinds).
- default: 0 verdict differences; the only kind moves are the N3
  evaluator->check moves on the 15/0-field rows of the four skip-taking
  programs (allowed direction).
- valid rows: every program/level has its accepting context accepting
  (p1/p2/q1/q2/q3 unsigned, p0/p5/q4/q5/s1/s2/s5 signed, p3/p7 both),
  except the s8 control (N3).
- p1..p5, q1/q2/q3/q5, p7, p8 are byte-identical to BASE at all three
  levels (skip-table.txt "same").
- The author's cell suite test_ledgershape_payload.exe: 74 tests OK on
  the HEAD binary (OUNIT_RUNNER=sequential), programs byte for byte the
  review probes.

(2) Break attempts (probes/s*.clog; skip-table.txt):
- same actual at two positions, only one decoded (s1: `h(_A, B, K, D)
  :- tx_signer(B,K), ...`, call `h(TxInfo, TxInfo, B, D)`): position 0
  fails `relation_decodes` (head `_`), the clause fails
  `txinfo_skip_calls_decode` -> walk kept, byte-identical (999/2963;
  -O0 does not flat-encode on either side, pre-existing depth).
- same actual at two positions, both decoded (s2): skip taken
  (999->825, 2963->2552, -O0 encodes only on HEAD); all -O0/-O1
  malformed rows reject/check, default N3 moves only. Sound.
- callee decoding only through a further callee that negates (s3:
  `a(Tx,K) :- b(Tx,K). b(Tx,K) :- not(tx_signer(Tx,K)).`): walk kept,
  byte-identical (808/2102/2084).
- mutual recursion (s4): refused by the checker, "recursive relation
  `m/2`: unrestricted recursion is outside the locked surface (CLG-15);
  entry and helper relations must be acyclic" on both sides. The
  analysis's `seen` guard is therefore never exercised by a compiling
  program; it fails closed by reading (:1037).
- callee with one decoding and one non-decoding clause: p8 (second
  clause ignores Tx) keeps the walk, byte-identical; s5 (both clauses
  decode through different readers, one guarded by a comparison) takes
  the skip soundly (1272->1092, 3462->3051, 3432->3021; -O0/-O1 rows
  all reject/check).
- the variable passed to the imported reader directly under count (s6:
  `count(tx_signer(TxInfo,_), N)` next to Bool decodes): accepted by the
  parser; the G_aggregate mention disqualifies -> walk kept,
  byte-identical (1204/3241).
- callee head matching the full envelope at position 0 while negating
  the alias at position 1 (s7: `h(tx_info(_x16), B, K) :-
  not(tx_signer(B,K))`, call `h(TxInfo, TxInfo, B)`): position 1 is
  disqualified -> walk kept, byte-identical (1009/2534/2516).
- clauseless helper taking the transaction (s8): walk kept,
  byte-identical (826/2437/2422).
Rule reading (locked_lower.ml): `txinfo_skip_call_tracked_positions`
(:977-987) collects every (callee, position) at which a top-level call
passes the tracked name; `txinfo_skip_calls_decode` (:1018-1032)
requires `txinfo_skip_relation_decodes` for each; it is conjoined into
the callee-clause check (:1070) and the entry check (:1093), each
clause still also requiring disqualification-freedom and at least one
decoding call. Memoised decisions are sound: a `true` never depends on
`seen` (cycles only produce `false`), so caching cannot turn a
conservative result permissive. Unknown callee (no clauses) -> false.
The header comment (:893-912) now states aliasing across the call
boundary correctly.

(3) See N1. Recommendation: add CU-125 to the guard sources with its
own floor row (327/11/19/171); do not lower the shared floors.

(4) `git diff de62f86ee d54ec39ad`: 3 files (lode/DEBT.md,
src/cardalog/locked_lower.ml, test/cardalog/test_ledgershape_payload.ml),
no Midnight or locked_fc01 files, no other call sites touched
(family_ports.ml:1005, fc05:1344, fc06:678 unchanged). Author
evidence recomputed: survey-r3.json vs survey-base.json 212 records, 0
verdict changes, exactly the 2 N3 kind moves, 0 flat rises; adv-r3.json
vs the lane-67 head side 456 cells, 0 diffs; sweep-r3/summary-r3.txt
vs r1 sweep-base 764 cells, 0 rc changes, 0 rises, 76 falls over 19
programs, 25629 bytes saved, and exactly CU-063, CU-125, CU-154 lost
the skip relative to r2 (each declares a tx_info-taking helper with no
clauses: CU-125 `claim_increment/2`, `recover_outputs/1`, 0 clauses
each). Fixture bytes/fees unchanged from r1/r2 (818/2575/2545/2180;
default 41665.60, -O1 133394.86). Nothing BLOCKING.

# What I verified

- Read: 441e7bbdd diff (header 885-912, :977-987, :1018-1032, :1070,
  :1093), the cells diff, the DEBT note, test_guard_blueprint.ml
  sources/floors/application.
- Compiled 21 probes with HEAD and BASE at default/-O0/-O1
  (out/compile-summary.txt, skip-table.txt); s4 refused by the checker
  on both sides.
- probe_rows.py: 26 rows x 20 programs x 3 levels with pluc
  --costs-stdout, BASE vs HEAD.
- test_ledgershape_payload.exe 74/74 OK on the HEAD binary.
- Recomputed survey, adversarial, sweep and headroom from the author's
  r3 JSON/summaries; checked CU-125's clauseless helpers in its source.
- Not run: full dune test, lake/Lean, heavy.sh (sweep bytes taken from
  the author's summary and recomputed, not re-measured).
