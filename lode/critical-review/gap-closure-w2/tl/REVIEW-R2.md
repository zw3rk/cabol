# T-L LANE ROUND-2 REVIEW — cardalog validity upper bound + strict fences (gap-closure W2)

reviewer: GLM-5.3 (gap-closure w2 round-2, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-tl-gap01`, branch `family/tl-gap01`
(no upstream — never pushed; `git for-each-ref` → empty). Round-1 dossier commit
`a6bcfda2b` (found via `git log -- lode/critical-review/gap-closure-w2/tl/REVIEW.md`);
fix round = `a6bcfda2b..HEAD` = `40e2df578` (4 commits: b6031dd2e F3, 6b08b36de F2,
8095af6cf F1, 40e2df578 report). Working tree clean at review start. Controller
rulings read verbatim in the controller repo (read-only):
`/Users/angerman/Projects/zw3rk/cabol/lode/language-family/gap-closure-2026-10-03/workflows/w2-revise.dwf.ts`
(T-L entry, lines 50–52). WO-ACL: `src/cardalog/`, `test/cardalog/`,
`lanes/TL-REPORT.md`.

## Verdict: ACCEPT

All three actionable round-1 findings are fixed exactly as the rulings demanded,
with the demanded tests present and green, and I re-derived every load-bearing
claim myself: the five re-pinned API digests reproduce under the test's own
digest methods against an install tree I verified byte-identical to the sources;
the forced cardalog runtest (the round-2 gate of record) exits 0 with every
suite OK; my own independent probe — not the lane's test — confirms the negated
fence now refuses with a located CLOG-E2301 at both the finite and infinite
corners while the positive control still derives; the five locked fixtures and
all five route rejections are byte-identical to the campaign baseline; and the
fix-round diff is additive-only, in-ACL, extension-only on tests, and free of
trailers. One cosmetic observation (below) does not affect merge correctness.

## Per-finding dispositions

### F1 (blocking — stale API-digest pins) — VERIFIED FIXED

Ruling: re-pin the three stale digests through the OX-H11 pipeline so the
forced cardalog runtest is green at a clean state.

- The fix (commit `8095af6cf`) re-pins **five** digests in
  `test/cardalog/test_ox_h11_installed_client.ml` with T-L comments: the ruled
  three (`cardano_relations.mli` :203, `reference_runtime.ml` :301,
  `reference_types.ml` :302) plus `planner.mli` :225 and `planner_schedule.ml`
  :291, both legitimately changed by the F2 plumbing (disclosed in the report
  §3b/§6 and in the commit message).
- **Independently recomputed this session** (not trusting the lane's green):
  install tree first verified byte-identical to `src/cardalog/` for all five
  files (`diff -q` → install==src ×5, so no stale-install-tree replay); then
  with the test's own methods — raw installed file text for `.mli` pins,
  `ocamlfind ocamlc -package cabol.cardalog -open Cabol_cardalog -I .private -i`
  for `.ml` pins:
  `cardano_relations.mli → 19ac259cf6f2309274872574b001018c`,
  `planner.mli → 747032af60c61773dc001f0bc6f8f00b`,
  `planner_schedule.ml → 163a9ba82a4787ccbc7473ef3fcde1e9`,
  `reference_runtime.ml → 1d4c1f1faf79e1ff5bfd2e2aa00273ad`,
  `reference_types.ml → 096ea145242ca3359c43bb1606dc80d7` — all five equal the
  new pins.
- **Gate of record re-run**: `DUNE_CACHE=enabled direnv exec . dune build
  --force @test/cardalog/runtest -j 1` → **exit 0**, 53 suite summaries `OK`,
  zero `FAILED` lines; `dune exec -- test/cardalog/test_ox_h11_installed_client.exe`
  directly → `Ran: 2 tests in 2.61 seconds. OK`.
- **Cross-check "42 pins, only 5 moved, 37 unchanged"** (report §3b): re-derived
  by parsing both revisions' pin tables — r1 42 entries, r2 42 entries, moved =
  exactly {cardano_relations.mli, planner.mli, planner_schedule.ml,
  reference_runtime.ml, reference_types.ml}. Accurate.
- **Report honesty corrected as demanded**: §3 now carries the round-1 honesty
  correction in place (the false "every cardalog suite is green" claim is
  retracted with the stale-install-tree/dune-cache explanation), and the
  report's §6 digest-method note is itself verified: under the dossier's
  `ocamlc -i` command shape `cardano_relations.mli` does compute
  `1e20df8afcf79e7a05b91a83a42c2916` (I reproduced it), while the `.mli` pin
  method is raw file text (`19ac259c…`). The explanation is exact, not
  hand-waving.

### F2 (blocking — negated computed fence vacuously TRUE) — VERIFIED FIXED

Ruling: fail-closed located refusal for negated computed-relation goals at the
planner (extending the out-argument refusal), a test proving the negated fence
rejects, and a report disclosure.

- **Planner layer** (`src/cardalog/planner_schedule.ml:103-145`): the refusal
  sits in `block_for_negative_goal`'s `[], []` base case — reachable only when
  every In argument is ground and no Out argument exists, i.e. exactly the
  ruling's all-In computed class; Out-carrying relations (the summed-asset
  relations) still hit the pre-existing `Checked.Out` arm first, unchanged.
  Located at the goal span, description "negative goal over a computed
  relation". The computed set reaches the scheduler through
  `Planner.plan ?computed_relations` (`planner.ml:807-812`), supplied by
  `cardano_relations.ml:225-254` (`computed_relation_names`) at the analyze
  seam (`cardano_relations.ml:910-913`). Narrow routes keep base behavior
  (`schedule_single_rule` passes `~computed_for:(fun _ -> false)`,
  `planner.ml:580-586`); `reference_executor.ml:86`'s canonical rebuild uses
  the empty default, which is sound because any plan divergence there hits the
  pre-existing E2617 negation-authority refusal, and the refusal is total at
  analyze time on the cardalog route. Classification-subset check:
  planner-side classification ⊇ runtime-side (`reserved_relations ⊆
  declarations`), so no fail-open drift is possible; over-classification only
  over-refuses (fail-closed direction).
- **Runtime backstop** (`reference_runtime.ml:428-454`): `negative_inspection`
  refuses `relation.computed <> None` with located CLOG-E2617 "no inspectable
  absence"; materialized relations keep ordinary absence. Both callers
  (`reference_executor.ml:292`, `reference_runtime.ml:837`) route through it.
  Top-level source Queries are refused outright by the pre-existing E2601
  (`reference_executor.ml:396`), so the query-shaped surface is closed too.
- **Independent probe (mine, not the lane's)** — compiled against the lane's
  installed library (`/tmp/tl_r2_probe.ml`, ocamlfind + str, stublibs path),
  program with `not_late() :- deadline(D), not tx_validity_strict_before(D).`,
  u=1000, deadline fact 1001:

  ```
  PROBE1 (finite corner): refused code=CLOG-E2301 line=8 col=28
    msg: rule `not_late` has no mode-safe schedule: goal `tx_validity_strict_before` is blocked (negative goal over a computed relation; variables: none)
  PROBE2 (infinite corner): refused code=CLOG-E2301 line=8 col=28
    (same shape — fixture-independent)
  PROBE3 (control): late rows = 1
  ALL PROBES PASS
  ```

  Line 8 col 28 is the negated goal's own line (1-based lines, per the lane's
  sibling span test at 4:37), inside the `not …` goal region — *located*, as
  demanded. Round 1's vacuous state (fence AND its negation both deriving) is
  gone: the negated program no longer analyzes at all, and the positive
  control still derives.
- **Demanded tests present and run**: three new cases registered in
  `test_validity_upper.ml` (`negated_computed_fence_is_refused`,
  `negated_computed_fence_is_refused_on_the_infinite_corner`,
  `negative_inspection_refuses_computed_relations` — the last pins the runtime
  backstop with a materialized-empty control proving the refusal keys on
  computed-ness, not emptiness). Suite re-run this session:
  `Ran: 17 tests in: 0.10 seconds. OK` (14 round-1 + 3 new).
- **Disclosure present**: semantics table §2's strict-fence row now carries the
  negated spelling's failure mode (located CLOG-E2301 refusal, runtime backstop
  E2617), and §8's DON'T block spells the complement positively. Both accurate
  against the code I read and the probe I ran.

### F3 (minor — E2612 message misindentation) — VERIFIED FIXED

`src/cardalog/reference_runtime.ml:599-601`: the message literal is re-indented
to align as the `error "CLOG-E2612" term.span` call's continuation argument,
matching the neighboring E2611 style at :612-613. Commit `b6031dd2e` touches
exactly this one line. Formatting-only: the `reference_runtime.ml` pin is an
inferred-interface digest and my recomputed value matches the new pin, so the
interface is unchanged.

### F4 (minor, round-1: synthetic empty-plan span — "no action required") — CORRECTLY NOT ACTED ON

The round-1 dossier marked F4 "no action required" / "noted for the record
only", and the controller ruling for T-L names no action for it. The fix round
correctly leaves it alone (the `None -> Ok { … }` arm pattern is unchanged).
Nothing dropped, nothing waived-without-record.

## Fix-round law compliance

- **ACL**: `git diff --stat a6bcfda2b..HEAD` = 8 files —
  `src/cardalog/{cardano_relations,planner,planner_schedule,reference_runtime}.ml`,
  `planner.mli`, `test/cardalog/{test_ox_h11_installed_client,test_validity_upper}.ml`,
  `lanes/TL-REPORT.md` — all inside WO-ACL ∪ report file. No
  ledger/corpus/`test/family/locked_fc01`/`flake.nix` path touched. Per-commit
  stats match each commit's stated purpose (F3 = 1 line in reference_runtime.ml;
  F2 = the five src files + 120 test lines; F1 = the pins file only; report =
  the report only) — no scope creep beyond the findings. The planner/planner_schedule
  touches are the ruling's own demanded mechanism ("extend the refusal", which
  lives in the planner), and the two extra re-pins are forced consequences,
  disclosed in the report.
- **No weakened assertions**: `test_validity_upper.ml` diff is pure addition
  (3 cases + 2 module aliases); `test_ox_h11` diff replaces exactly the five
  pin values upward with T-L comments (the ruled OX-H11 re-pin, V-L+R-L
  precedent) — no other assertion touched anywhere.
- **Commits**: 4 commits, plain messages, no attribution trailers of any kind,
  author `Moritz Angermann <moritz@angermann@gmail.com>` only. No push, no
  tags, no rebase.
- **Fixture pins (COMMON-LAWS check, run this session)**:

  ```
  e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  …cabol
  3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  …pascard
  964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52f00fab57f8e8f281f649d9  …abas
  ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  …karda
  a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  …clog
  ```

  byte-identical to the report §4 table. Route exits (this session, built
  executables): cabol parse → exit 1 `[CABOL-SYNTAX-ERROR] …:10:36`; pascard
  parse → exit 1 `PASC-E2001` at 2:5; adabasic parse → exit 1 `ABAS-E2101` at
  2:1; karda check → exit 1 `unexpected character` 1:1; cardalog check →
  exit 1 `CLOG-LC2-E-PARSE …:1:33-1:33: invalid character '['` — all five
  identical to the recorded campaign baseline.
- **Additive-only (live)**: no parser/grammar file touched; the new refusal
  can only fire for negated goals over computed relations — the fence is this
  lane's own new surface, and the summed-asset relations were already refused
  under negation by the out-argument law (Out arm fires before the new base
  case). Three pre-existing cardalog corpus units re-run through the lane
  binary: CU-001 → `97:59-97:59: invalid character '['`, CU-005 → `31:59`,
  CU-011 → `128:59`, all exit 1 — identical to round 1's table and their
  VERIFICATION baselines.

## Report accuracy spot-checks (three demanded; all re-derived, all pass)

1. **"42 pins … only the five above moved; the other 37 verified
   byte-identical" (§3b)** — re-derived by parsing both revisions' pin tables:
   42/42 entries, moved set exactly the five. PASS.
2. **Census claims (§5)**: `validity-upper-bound` cardalog 26 of TOTAL 122;
   `strict-upper-infinite-fences` cardalog 21 of TOTAL 108 — re-derived from
   `census-stage0.json` (`classes` → both entries match exactly, including
   TOTALs). PASS.
3. **"Ran: 17 tests" (§3b, 14 round-1 + 3 F2)** — my own run: `Ran: 17 tests
   in: 0.10 seconds. OK`. PASS. (Bonus re-derivations: the five re-pinned
   digest values, the five fixture sha256s, the five route diagnostics, the
   dossier-method digest `1e20df8a…` — all reproduce.)

The round-1 false "every cardalog suite is green" claim is retracted and
correctly explained in the report (§3 correction + §3b forced-run gate); no
second false quantitative claim found — every number I re-derived was exact.

## Checks run this session (all serialized, `DUNE_CACHE=enabled`, worktree)

```
$ DUNE_CACHE=enabled direnv exec . dune build -j 1
  → exit 0 (no output; direnv banner only)
$ direnv exec . dune exec -- test/cardalog/test_validity_upper.exe
  ...............
  Ran: 17 tests in: 0.10 seconds.
  OK
$ DUNE_CACHE=enabled direnv exec . dune build --force @test/cardalog/runtest -j 1
  → exit 0; 53 suite summaries "OK"; zero FAILED lines; tail:
  Ran: 10 tests in: 2.66 seconds.
  OK
$ direnv exec . dune exec -- test/cardalog/test_ox_h11_installed_client.exe
  ..
  Ran: 2 tests in: 2.61 seconds.
  OK
$ /tmp/tl_r2_probe (independent, against the installed lane library)
  PROBE1/PROBE2 refused CLOG-E2301 located; PROBE3 control derives — ALL PROBES PASS
```

Not run by me: the full-repository `dune test -j 1` (report §7's "exactly the
11 baseline signatures, zero new" is author-claimed with capture paths; the
cardalog-scoped portion — the part this lane can affect — is independently
verified green by the forced runtest above, and the no-new-failing-signature
merge gate is the controller's serial post-ACCEPT step). `make
test-golden-uplc` / `make compile-examples`: not run — the WO flags no codegen
impact and the fix round touched analysis/planner/runtime only, consistent with
round 1's verification of the same claim.

## New findings

- **N1 (observation, cosmetic — no action demanded)**: report §1's "Touched:"
file enumeration was written in round 1 and not extended for round 2 — it omits
`planner.ml`, `planner.mli`, and `planner_schedule.ml`, which the lane now
touches. Those changes are disclosed accurately elsewhere in the same report
(round-2 dispositions, §3b digest table, §6 "two extra re-pins" note) and in
the commit list, so no reader can be misled about what changed; recorded here
so the controller can extend the list if it merges the report verbatim. Not a
honesty violation: the omission is stale enumeration, not a false claim, and
the same report states the planner plumbing explicitly in three places.

## Conclusion

The two blocking findings are closed with exactly the demanded mechanisms,
tests, and disclosures; the minor finding is fixed; nothing was silently
dropped; the diff stays additive-only and in-ACL; the report's numbers
re-derive exactly. Merge-ready.

verdict: ACCEPT
