# D-L lane round-2 review — cardalog output-datum / continuation reads (gap-closure W2, fix round)

reviewer: GLM-5.3 (gap-closure w2 round-2, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-dl-gap01`, branch `family/dl-gap01`.
Whole lane range `ac04a625e..HEAD`; fix round = the two commits after the
round-1 dossier commit `d3b0d1c19`: `3f7bfff8e` (review fixes) and
`c607b8867` (report refresh). Reviewed against the round-1 dossier
(`lode/critical-review/gap-closure-w2/dl/REVIEW.md`), the controller rulings
in `lode/language-family/gap-closure-2026-10-03/workflows/w2-revise.dwf.ts`
(D-L entry), the refreshed `lanes/DL-REPORT.md`, and
`work-orders/COMMON-LAWS.md`. Every check below was run by this review in
the worktree unless stated otherwise.

## Verdict: ACCEPT

All three actionable round-1 findings (the blocking order-dependence and
both minors) are fixed correctly in the demanded shape, each with its
demanded test, and every gate re-run green by this review. The fix diff is
exactly the three findings plus the report refresh — no out-of-ACL path, no
weakened assertion (the test diff is +69/−0), no trailers, no push, the
five locked-fixture pins and route baselines are byte-identical, and five
quantitative report claims re-derived true (three demanded; a second false
claim would have been REJECT — none found).

## Per-finding dispositions

### F1 (blocking, soundness — order-dependent CLOG-E2632): FIXED, tested

- **Fix code**: `src/cardalog/cardano_relations.ml:806-835`. The contiguous
  per-party run walk is gone; the replacement is exactly the demanded
  order-insensitive fold — `add_party` (lines 812-818) accumulates each
  party's datum-row total across the whole `validated` list (keyed by
  `Pub_key_hash.equal`, same equality as `party_occurs`/`party_output_count`
  at :761-774), then `close_out` (lines 820-829) compares each total against
  `party_output_count`. Monotonicity check: a party's total ≥ any of its
  contiguous runs, so the new check is never more permissive than the old
  one, and the interleaved shape `[(aaa,0),(bbb,0),(aaa,1)]` now reaches the
  same verdict as the grouped one. Ordering of `close_out` (first-seen party
  order) is deterministic; E2631 (`party_occurs`, :794) guarantees every
  counted party has ≥ 1 output before the comparison.
- **Demanded test**: the ruling demanded "an interleaved-shape test
  asserting the rejection". Added:
  `test/cardalog/test_output_datum_relations.ml:570-596`
  (`test_interleaved_datum_rows_are_totaled_across_the_fixture_list`) — the
  interleaved listing is accepted with two aaa outputs (asserting
  `admitted_count = 3`, all rows admitted) and rejected `CLOG-E2632` with
  one aaa output, exactly like the grouped control. The test is
  discriminating: the round-1 reviewer's replication showed the old walk
  ACCEPTED the one-output interleaved shape, so this test fails on the old
  code.
- **Run by this review**: the whole suite end-to-end through
  `R.analyze_source` —
  `DUNE_CACHE=enabled direnv exec . dune exec test/cardalog/test_output_datum_relations.exe`
  → `Ran: 25 tests in: 0.17 seconds. OK` (exit 0), which includes this test.

### F2 (minor — query goals skipped by `validate_datum_read_goals`): FIXED, tested

- **Fix code**: `src/cardalog/cardano_relations.ml:923-927` — the walk's
  statement filter now maps `Checked.Query query -> Some query.goals`
  (shape verified: `query.goals : goal list`, `src/cardalog/checked.ml:85`,
  statement form at :91), so a negative tag/index literal in a top-level
  `?-` datum-read goal gets the located `CLOG-E2633`/`E2634` at the
  literal's span. Facts remain excluded, correctly: a fact over a reserved
  datum relation is refused outright by E2508 (covered by an existing test
  in the suite).
- **Demanded test**: `test/cardalog/test_output_datum_relations.ml:644-658`
  (`test_negative_tag_literal_in_a_query_goal_is_located`) —
  `?- tx_output_datum_integer(contract, -1, 0, V).` must yield
  `CLOG-E2633` at the exact line/column of the `-1` literal (asserted via
  `assert_span_is` on the `locate`d position) and the message must name the
  read position ("constructor tag").
- **Run by this review**: green in the 25-case suite above.

### F3 (minor — fixture-diagnostic span fell back to `default_span`): FIXED, tested (the "fix if cheap" branch of the ruling)

- **Fix code**: `src/cardalog/cardano_relations.ml:1296-1315` — the span
  passed to `datum_fixture_rows` now chains
  `registry.output_datum` → `registry.output_datum_integer` →
  `registry.output_datum_bytes` → `default_span`. The default is
  unreachable when a datum fixture is supplied: E2512
  (`cardano_relations.ml:1110-1123`) rejects a datum fixture with none of
  the three declared, and with no fixture the validated list is empty so no
  error is raised. The report's §2 wording ("the declared `tx_output_datum`
  relation first, then the declared field-read relations") matches the
  implemented chain order.
- **Demanded test**: `test/cardalog/test_output_datum_relations.ml:660-676`
  (`test_fixture_malformation_span_names_the_declared_read_relation`) — a
  module declaring ONLY `tx_output_datum_integer` (no `tx_output_datum`),
  with a negative-tag fixture, must yield `CLOG-E2628` located at the
  declared `pred tx_output_datum_integer` line/column with filename
  `dl.clog` (not the internal `<cardano-relations>` default span).
- **Run by this review**: green in the 25-case suite above.

### F4 (CU-057 cardalog baseline stale by one line — controller-side): not the lane's; unchanged, still pending controller refresh

Round 1 itself scoped this "controller-side … flagged here for awareness
only" and its Required-for-round-2 assigned it to the controller; the D-L
controller ruling is silent on it. The lane correctly did not touch corpus
records (COMMON-LAWS forbids it). Re-verified by this review, read-only:
lane-built `cardalog check` on the controller corpus CU-057 artifact still
reports `CU-057-fluidswaps.clog:115:29-115:29: invalid character '['` (exit
1, same mechanical state) vs the recorded `114:29` — unchanged, awaiting
the controller-side record refresh noted in round 1.

### F5 (reserved-name family growth — note): no action demanded, none taken

Round-1 Required-for-round-2: "finding 5 needs no action." The reserved
`tx_output_datum{,_integer,_bytes}` declarations and the E2508 refusal for
user predicates of those names are unchanged this round; the V-L precedent
comment remains at the pin site. Report §2 documents the reserved
declarations.

## Fix-round law compliance

- **Diff scope** (all of `d3b0d1c19..HEAD`): exactly 3 files —
  `src/cardalog/cardano_relations.ml`, `test/cardalog/test_output_datum_relations.ml`,
  `lode/language-family/gap-closure-2026-10-03/lanes/DL-REPORT.md` — all
  inside the WO-D-L ACL (`src/cardalog/`, `test/cardalog/`, the report
  file); `c607b8867` is report-only (1 file), `3f7bfff8e` is code+tests.
  Whole-lane `git diff --stat ac04a625e..HEAD` = 8 files (adds the .mli,
  reference_runtime.ml, test/dune, the OX-H11 pin, and the round-1 dossier
  itself — reviewer-authored), all in ACL ∪ the dossier path. No
  controller-ruled ACL amendment exists or is needed; no
  ledger/corpus/examples/flake/locked-fc01 path touched
  (`git log ac04a625e..HEAD --name-only -- test/family/locked_fc01/ flake.nix examples/`
  → empty).
- **No weakened assertions**: the test diff is +69/−0 (pure additions; three
  new tests + three suite registrations). No existing test edited anywhere
  in the fix round.
- **Additive-only still holds**: no grammar/syntax file in the lane diff;
  the `.mli` is untouched by the fix round (digest pin unchanged, see
  below); the implementation change only tightens E2632 (total ≥ run) and
  extends two diagnostic paths.
- **No attribution trailers**: `git log --format='%B' ac04a625e..HEAD |
  grep -iE "co-authored|generated-by|assisted-by"` → no matches (plain
  author identity only).
- **No push**: `git remote -v` → empty (no remotes configured).

## COMMON-LAWS fixture pin check (run by this review, quoted)

Digests `git show ac04a625e:<path>` (base) vs `shasum -a 256` at HEAD —
all five IDENTICAL:

```
cabol:    IDENTICAL e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c
pascard:  IDENTICAL 3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196
abas:     IDENTICAL 964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9
karda:    IDENTICAL ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153
clog:     IDENTICAL a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5
```

Five routes via `DUNE_CACHE=enabled direnv exec . dune exec <lang> -- <verb> <fixture>`
— all exit 1 with the recorded pre-lock baselines, unchanged:

```
cabol    parse …cabol   exit=1  (error: [CABOL-SYNTAX-ERROR] …family_vesting_claim.cabol:10:36)
pascard  parse …pascard exit=1  (…pascard:2:5: error: [PASC-E2001] syntax error near unexpected token …)
adabasic parse …abas    exit=1  ([ABAS-E2101] TARGET requires a dotted target name, at …abas:2:1)
karda    check …karda   exit=1  (karda syntax line 1, column 1-line 1, column 1: unexpected character)
cardalog check …clog    exit=1  (CLOG-LC2-E-PARSE: …clog:1:33-1:33: invalid character '[')
```

## Gates run by this review (tails)

- **Serialized build**: `DUNE_CACHE=enabled direnv exec . dune build -j 1`
  → exit 0.
- **New suite**: `DUNE_CACHE=enabled direnv exec . dune exec
  test/cardalog/test_output_datum_relations.exe` →
  `Ran: 25 tests in: 0.17 seconds.` / `OK` (exit 0).
- **OX-H11 installed client**: `DUNE_CACHE=enabled direnv exec . dune exec
  test/cardalog/test_ox_h11_installed_client.exe` →
  `Ran: 2 tests in: 4.40 seconds.` / `OK` (exit 0).
- **Lane-scoped suite (scope from the rulings' demanded tests = the
  cardalog language tests)**: `DUNE_CACHE=enabled OUNIT_RUNNER=sequential
  direnv exec . dune test -j 1 test/cardalog --force` → exit 0, **53
  `Ran:` lines, 53 `OK` summaries, 0 FAILED** (the 107 grep hits for
  "FAILED\|Error" in the log are expected-rejection case labels, e.g.
  "fc01-claim-accept S9 needed last: expected=reject actual=Failure(…)",
  i.e. tests asserting rejection and observing it).
- **Full workspace suite** (re-deriving the report's §3.1 claim):
  `DUNE_CACHE=enabled OUNIT_RUNNER=sequential direnv exec . dune test -j 1`
  → `full dune exit=1`; `grep -oE "Error: [a-zA-Z0-9 _-]+:[0-9]+" … | sort
  -u` yields **exactly 11 signatures** —
  `constant provenance:{6,7}, CPS producer seams:{0,1,10,11,12,13},
  flagship-envelope:5, test_blaster_theorem_keywords:2, threshold-v2:15` —
  all a subset of the controller's 13-signature
  `base-test-failures.txt` record, i.e. **zero new failing signatures**,
  all outside this lane's ACL.

## Report accuracy spot-checks (three demanded, five re-derived)

1. §3 "25 tests … OK" — re-derived by this review's run (25/25 OK). ✓
2. §3.1 "53 test targets, 53 OK summaries, 0 FAILED" for the forced
   cardalog dir — re-derived (53/53/0, exit 0). ✓
3. §3.1 full suite "exactly 11 failing signatures … zero new" — re-derived
   (exit 1, the exact 11, subset of the 13-record). ✓
4. §3 OX-H11 pin `cardano_relations.mli` md5
   `1dfcf3609267a639c6caac10bd533743` — re-derived (`md5 -q` = the same;
   matches the pin at `test/cardalog/test_ox_h11_installed_client.ml:202`;
   the fix round touched no `.mli`, so the round-1 pin legitimately
   stands). ✓
5. §1/§5 census "86 cardalog bullets of 375" — re-derived from
   `gap-closure-2026-10-03/census-stage0.json`
   (`/classes/output-datum-continuation/cardalog = 86`, `TOTAL = 375`). ✓

The report-refresh diff removes only superseded round-1 text (22→25 cases,
×9→×12 diagnostics, round-1 gate outputs replaced by round-2 ones, the
tail-pipe process note kept as an honesty note); E2512/E2616 and the
corpus/V-L-precedent passages survive in the updated sections. §6.5
recounts both E2632 stumbles honestly. No claim was found false after the
round-1 honesty correction.

## Scope creep

None. The fix round touched exactly the three findings plus the report
refresh demanded by the revise workflow; nothing else in the diff.

## New findings

None blocking. One non-blocking observation, recorded for completeness:
`validate_datum_read_goals` now covers rule bodies and query goals but not
negated goals specially — in fact `check_goal` inspects `goal.atom`
regardless of `goal.negated`, so a negated datum-read goal with a negative
literal also receives the located diagnostic (coverage is wider than the
finding demanded, not narrower). No action required.
