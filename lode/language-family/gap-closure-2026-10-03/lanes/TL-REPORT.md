# T-L LANE REPORT — cardalog validity upper bound + strict fences

Lane: T-L (stage W2, P2). Worktree `cabol-tl-gap01`, branch `family/tl-gap01`,
base `ac04a625e` (controller HEAD at W2 dispatch). Work order:
`gap-closure-2026-10-03/work-orders/WO-T-L.md`; common laws binding.

**Round 2 (review dispositions)** — the round-1 dossier
(`lode/critical-review/gap-closure-w2/tl/REVIEW.md`, verdict REVISE) required
three fixes; all three landed on this branch, gates re-run (§3b, §7):

- **F1 (re-pin, fixed)** — the three stale API-digest pins are re-pinned in
  `test/cardalog/test_ox_h11_installed_client.ml` with T-L comments, and the
  forced cardalog runtest is green at the fixed tree (`dune build --force
  @test/cardalog/runtest -j 1` → exit 0, every suite OK, including
  `ox-h11-installed-client`). F2's refusal plumbing additionally changed
  `planner.mli` and `planner_schedule.ml`, so those two digests are also
  re-pinned with T-L comments (five pins total; §3b records the values and
  §6 the method note). The report's round-1 "every cardalog suite is green"
  claim was a false green through the stale-install-tree/dune-cache trap the
  reviewer named — corrected below and replaced by the forced-run evidence.
- **F2 (negation fail-open, fixed fail-closed)** — `not
  tx_validity_strict_before(D)` no longer schedules: the planner's
  negative-goal refusal is extended to all-In computed relations (located
  CLOG-E2301 "negative goal over a computed relation"), the runtime
  `negative_inspection` refuses computed relations with a located E2617
  backstop, three tests pin the behavior (negated fence refused at the
  finite and infinite corners; materialized-empty control keeps ordinary
  absence), and the semantics table discloses the failure mode (§2).
- **F3 (misindentation, fixed)** — the CLOG-E2612 message literal in
  `computed_in_key` (`src/cardalog/reference_runtime.ml:584`) is re-aligned
  with its `error` call; formatting only.

Round-2 commits on `family/tl-gap01` (continuing round 1's 1–4):

5. `b6031dd2e` — cardalog T-L round 2: restore the E2612 message
   indentation (review F3).
6. `6b08b36de` — cardalog T-L round 2: refuse negated goals over computed
   relations, planner block + runtime backstop + tests (review F2).
7. `8095af6cf` — cardalog T-L round 2: re-pin the installed-client API
   digests for the fixed tree (review F1).
8. `<this commit>` — lane report round 2.

## 1. Summary

Closed the cardalog half of the **validity upper bound / strict fences /
infinite-bound** gap class on the C4g reserved-relation route (the machinery
nearest the surface: `src/cardalog/cardano_relations.ml` et al., the same
route that carries `tx_validity_lower`), additive-only. Two new reserved
relations plus one fixture seam:

- **`tx_validity_end(integer::out) is semidet.`** — the validity-interval
  UPPER bound as a readable value (finite case). The fixture upper bound `u`
  materializes the single closed row "valid through u" with typed external
  provenance; an absent (infinite) bound materializes **exactly zero rows** —
  the view fails, never a sentinel, never a clock read. Non-strict fences
  spell as the attested CLG-07 comparison over it: `tx_validity_end(E), E <= t`.
- **`tx_validity_strict_before(integer::in) is semidet.`** — the strict
  upper-bound fence, **computed at call time** (the same seam the V-L
  summed-asset relations use): finite `u` accepts ground bound `t` exactly
  when `u < t` (at `u = t` it rejects — the one-tick corner pinned); an
  infinite upper bound is **FALSE for every bound** (no row, no proof).
- **`analyze_source ~validity_upper:Z.t option`** — the fixture seam. `Some u`
  is the finite closed bound; `None` is the infinite corner (and the
  absent-fixture case; both fail closed). Admissible only when the program
  declares one of the two views (CLOG-E2512 otherwise) — reject-on-malformed,
  no defaults.

Touched: `src/cardalog/{cardano_relations.ml,.mli}, reference_types.ml,
reference_runtime.ml, reference_executor.ml, reference_aggregate.ml,
cardalog_tooling.ml, fc01_live_plan.ml, fc03_live_plan.ml, fc05_claim_plan.ml,
bounded_auth_plan.ml` (the plan files only gain the new proof constructor in
existing leaf arms) and `test/cardalog/` (new `test_validity_upper.ml`, dune
registration, and mechanical leaf-arm exhaustiveness updates in seven
existing proof matches — no assertion changed).

Commits on `family/tl-gap01`:

1. `2f9f9a68b` — cardalog T-L: validity upper bound — tx_validity_end view +
   tx_validity_strict_before computed fence (src/cardalog).
2. `662411826` — cardalog T-L: extend proof leaf arms in existing tests for
   the fence proof (mechanical exhaustiveness, no assertion weakened).
3. `1b6ff0eac` — cardalog T-L: value-level tests for the validity upper
   bound and strict fence (test_validity_upper.ml + dune).
4. `5da4f58ec` — lane report (round 1).

Also shipped inside commit 1 (honesty fix, required by the fence): the
reference executor/aggregate now report the **observed** computed match
count (`Z.of_int (List.length candidate_rows)`) where they previously
hardcoded a success count (`Ok Z.one`) for computed relations. Sums are
unchanged (always exactly one row); a FALSE fence now replays honestly as
`match_count=0`.

## 2. Semantics table

| Form | Surface spelling | Argument types | Return | Lowering (one sentence) | Failure mode on missing/malformed data |
|---|---|---|---|---|---|
| Readable finite upper bound | `pred tx_validity_end(integer::out) is semidet.`; goal `tx_validity_end(E)` | `integer::out` | 0-or-1 solution `[Integer u]` | materialized typed fixture table (Set semantics, zero-based provenance) read like `tx_validity_lower` | infinite/absent bound → exactly zero rows (binds nothing); fixture without an exact declaration → CLOG-E2512; wrong shape → CLOG-E2590..E2594; duplicate → parse-level CLOG-E2100 (registry seam: CLOG-E2595) |
| Non-strict upper fence | `tx_validity_end(E), E <= t` | `t` ground integer (literal or previously bound) | bool in scheduling | the existing planner-certified Integer comparison (`<=`) over the bound row — no new comparison machinery | unbound `t` → CLOG-E2301 located at the operand; infinite `u` → the view is empty so the fence never fires (fail-closed) |
| Strict upper fence | `pred tx_validity_strict_before(integer::in) is semidet.`; goal `tx_validity_strict_before(t)` | `integer::in` (datum/literal bound) | semidet solution with `Validity_strict_before { relation; bound; upper }` provenance | computed at call time from the captured interval bound: finite `u` accepts ground `t` iff `u < t`; `Computed_validity_strict_before of Z.t option` carries the captured bound through the computed-relation seam | infinite `u` → FALSE for every `t` (no row, no proof, honest `match_count=0` call check); unbound `t` → CLOG-E2301; wrong shape → CLOG-E2596..E2600; duplicate → CLOG-E2100 (registry seam: CLOG-E2620); **negated** `not tx_validity_strict_before(t)` → refused at scheduling with located CLOG-E2301 "negative goal over a computed relation" (round-2 review F2: a computed relation materializes no rows, so negation over it has no inspectable absence and would otherwise succeed vacuously for every bound — fail-closed, never vacuous; runtime backstop CLOG-E2617) |

Helper-mapping law (CLG-16 family, upper half): the closed bound `t` means
"valid through t", so the inclusive reading accepts at `u = t`
(`E <= t`) while the strict reading (`tx_validity_strict_before(t)`,
vodka `valid_before(t)` mirror) rejects there — the two spellings disagree
exactly at the bound tick, and both fail closed on the infinite corner.
Bounds are POSIX ms. The lower-bound family (`tx_validity_lower`, CLG-16
inclusive `>=`) is untouched.

## 3. Test evidence

New suite `test/cardalog/test_validity_upper.ml` (14 cases), registered in
`test/cardalog/dune` like the V-L lane's file. Commands run in this session
(all serialized, `DUNE_CACHE=enabled`, `-j 1`):

- `direnv exec . dune build -j 1` — green (final run after all edits: no
  output, exit 0).
- `direnv exec . dune exec test/cardalog/test_validity_upper.exe` — tail:

  ```
  ..............
  Ran: 14 tests in: 0.13 seconds.
  OK
  ```

  Cases: check-positive minimal modules; readable finite bound (concrete
  fixture 1704067200000 ms, typed provenance, zero-based index); non-strict
  boundary ticks 999/1000/1001 with recorded `Less_equal` comparison
  evidence (left=u, right=tick, passed flags); strict fence ticks
  999/1000/1001 with observed `match_count` 0/0/1 and
  `validity-strict-before-proof relation=tx_validity_strict_before
  bound=1001 upper=1000`; literal-bound fence accept/reject; the combined
  program where strict and non-strict disagree exactly at `u = t`;
  infinite corner (zero rows, `admitted_count=0`, fence FALSE for bound
  999999999999, explain states `upper_bound=infinite`); unbound fence
  variable (CLOG-E2301 at 4:37, "variables: B"); unbound comparison operand
  (CLOG-E2301 "unbound comparison input" at 4:38); wrong
  mode/type/determinism declarations (CLOG-E2592/E2597/E2599/E2593);
  duplicate declarations (CLOG-E2100 at 3:6); upper fixture with no
  declaring view (CLOG-E2512); fence-only program admissible; lower-bound
  family unchanged (inclusive `>=` at the tick + E2512 lower law).
- `direnv exec . dune test -j 1` (full suite) — exit 1 from **pre-existing
  baseline failures only**; see §7 for the signature-by-signature
  demonstration. (**Round-1 honesty correction (review F1):** the claim
  "every cardalog suite is green" made here in round 1 was false at a clean
  state — the pinned `test_ox_h11_installed_client` digests were stale, and
  the suite's plain run replays green from dune cache because its declared
  deps do not cover the install tree it reads. Round 2 re-pinned and now
  records the *forced* run as the cardalog gate; see §3b.)
- `make test-golden-uplc` / `make compile-examples` — not run: the work
  order does not flag codegen impact (no residual/lowering path changed;
  the new views live in the analysis + reference executor). The full
  `dune test -j 1` covers all cardalog suites including the golden-adjacent
  cardalog compile tests.

## 3b. Round-2 gate evidence (all commands this session, serialized, `DUNE_CACHE=enabled`, `-j 1`)

- `direnv exec . dune build -j 1` — exit 0 (no output).
- `direnv exec . dune exec -- test/cardalog/test_validity_upper.exe` — tail:

  ```
  .................
  Ran: 17 tests in: 0.13 seconds.
  OK
  ```

  14 round-1 cases still green plus the three new F2 cases:
  `negated_computed_fence_is_refused` (ground `D`, finite `u < t` = the exact
  vacuous-derivation state; asserts CLOG-E2301, the "negative goal over a
  computed relation" block, `rule \`not_late\``, and the goal's location
  8:28; control proves the same program without the negated rule still
  derives the fence), `negated_computed_fence_is_refused_on_the_infinite_corner`
  (no fixture; the refusal is static and fixture-independent), and
  `negative_inspection_refuses_computed_relations` (the runtime backstop:
  located CLOG-E2617 "no inspectable absence" on the computed relation; the
  control pins that an empty *materialized* relation keeps ordinary
  negative absence — the refusal keys on computed-ness, never emptiness).
- `DUNE_CACHE=enabled direnv exec . dune build --force @test/cardalog/runtest -j 1`
  — **exit 0, every cardalog suite OK**, including the re-pinned contract:

  ```
  Ran: 2 tests in: 4.34 seconds.      # ox-h11-installed-client — OK
  Ran: 17 tests in: 0.14 seconds.     # validity-upper (14+3) — OK
  ...
  FAILED: (none — no suite summary carries a failure)
  ```

  This forced run is the cardalog gate of record from round 2 on. (The
  non-forced `dune build @test/cardalog/runtest -j 1` was observed this
  round replaying green **from dune cache** while the pins were still
  stale — first-hand confirmation of the reviewer's stale-install-tree
  trap; only the forced run exercises the digest contract honestly.)
- Re-pinned digests (all computed this session by the test's own
  machinery — raw-file-text digest for `.mli` pins, `ocamlfind ocamlc -i`
  inferred-interface digest for the `.ml` pins):

  | pin | round-1 value (stale) | round-2 value |
  |---|---|---|
  | `cardano_relations.mli` | `9ab3d030e872451a4459a5875894a711` | `19ac259cf6f2309274872574b001018c` |
  | `planner.mli` (F2 plumbing) | `ca06e9a6180c11819e63187f17e427ef` | `747032af60c61773dc001f0bc6f8f00b` |
  | `planner_schedule.ml` (F2 plumbing) | `2e45338948a2cd0cb117622c6342b107` | `163a9ba82a4787ccbc7473ef3fcde1e9` |
  | `reference_runtime.ml` | `a4f3e2bdbff990844b20f7d0bc4a2525` | `1d4c1f1faf79e1ff5bfd2e2aa00273ad` |
  | `reference_types.ml` | `7749854305f45c40d0edbee7dc25ec89` | `096ea145242ca3359c43bb1606dc80d7` |

  All other pinned interfaces verified unchanged this session (full
  actual-vs-pin cross-check over all 42 pins: only the five above moved;
  the other 37 verified byte-identical).

## 4. Fixture pin check

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}` —
before (`/tmp/tl-pins-before.txt`, recorded before any edit) and after:
byte-identical.

| fixture | sha256 (before = after) |
|---|---|
| `family_vesting_claim.cabol` | `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` |
| `family_vesting_claim.pascard` | `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` |
| `family_vesting_claim.abas` | `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` |
| `family_vesting_claim.karda` | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` |
| `family_vesting_claim.clog` | `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` (matches the manifest pin quoted in CLG-01) |

Route exits (run after the implementation landed; all exit 1 as the
campaign baseline requires — the pre-lock route state, unchanged by this
lane):

```
src/cabol.exe          parse test/family/locked_fc01/family_vesting_claim.cabol   → exit 1
src/pascard_main.exe   parse test/family/locked_fc01/family_vesting_claim.pascard → exit 1
  [PASC-E2001] syntax error near unexpected token or incomplete construct (2:5)
src/adabasic_main.exe  parse test/family/locked_fc01/family_vesting_claim.abas    → exit 1
  [ABAS-E2101] TARGET requires a dotted target name (2:1)
src/karda_main.exe     check test/family/locked_fc01/family_vesting_claim.karda   → exit 1
  karda syntax line 1, column 1: unexpected character
src/cardalog_main.exe  check test/family/locked_fc01/family_vesting_claim.clog    → exit 1
  CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
```

The cardalog diagnostic is byte-for-byte the HARNESS.md/CLG-01 baseline
(`CLOG-LC2-E-PARSE …1:33-1:33: invalid character '['`). This lane is not
the route-landing lane (Q-R); the locked fixture still rejects exactly as
before. **Round 2:** digests re-recorded after the review fixes
(`/tmp` capture `/tmp/tl-r2-pins-after.txt`) — byte-identical to the table
above; `git status` on `test/family/locked_fc01/` is clean; all five route
exits re-run post-fix — still exit 1 with the identical diagnostics.

## 5. GAP-class retirement claim

- **`validity-upper-bound`** (census-stage0.json: cardalog **26** of TOTAL
  122; the sibling T-P/T-A/T-K/T-C lanes close their own language counts):
  the cardalog cells in this class could not read or fence the interval's
  upper half at all ("no validity upper bound", GAP-ANALYSIS-2026-10-02 §2
  CLG-15 register line). This lane retires that register line for the
  C4g route: the upper bound is now readable (`tx_validity_end`), fencible
  inclusively (`E <= t`) and strictly (`tx_validity_strict_before`).
- **`strict-upper-infinite-fences`** (census-stage0.json: cardalog **21**
  of TOTAL 108): narrows for cardalog — the strict-vs-inclusive one-tick
  discrimination and the infinite-corner fail-closed posture are now
  sanctioned spellings (REGISTER PROPOSAL CLG-20 below), so the
  one-tick corner classes the campaign recorded (CU-112 interval corner,
  GAP §9 P2 "removes the one-tick corner classes") stop forcing
  fail-closed-everything or one-tick fail-open renderings in this language.
- **LIMITATIONS-bullet shape unblocked**: units whose LIMITATIONS recorded
  an unusable "validity-interval upper bound" leg (the
  `validity-upper-bound` census class) can now translate the upper-half
  legs faithfully — including "value reads on outputs"-style datum
  deadline comparisons against the upper bound — with the net-acceptance
  sentence of CLG-17 unchanged.

## 6. Uncertainties / findings

- **`tx_validity_end/2` arity**: the work order's style line names
  `tx_validity_end/2` (the locked-fixture corpus spelling with the TxInfo
  handle, CLG-07). The C4g reserved-relation route has no TxInfo handle —
  every validity relation there is unary (`tx_validity_lower(integer::out)`,
  CLG-16's `tx_validity_strict_after/1`). The lane ships the route-native
  unary spellings and pins the corpus correspondence in the REGISTER
  PROPOSAL; the locked-surface arity-2 spelling lands with the Q-R route
  lane, not here.
- **Absent fixture = infinite corner**: the reference model's `None` upper
  fixture does double duty (no harness data / interval genuinely infinite).
  Both fail closed by design (a fence demanding a finite bound must not
  pass on missing data); never a default, never a wall-clock read. The
  analysis `explain` states `upper_bound=infinite` so the posture is
  visible in plan output.
- **Registry duplicate codes E2595/E2620 are checked-program-seam codes**:
  through `analyze_source`, duplicate declarations die earlier at the parse
  conflict (CLOG-E2100, located at the second declaration). The tests
  assert the observable route behavior and name the seam in comments.
- **Pre-existing hardening observed, not changed**: `computed_sum_rows`'
  hardcoded `Ok Z.one` replay count was only honest for sums; the fence
  made the dishonesty visible, so the count is now derived (commit 1). No
  existing assertion depended on the hardcoded value (full suite green).
- **Nothing outside the ACL needed editing.** The seven existing test
  files' leaf-arm updates and the nine src files are all inside
  `src/cardalog/` + `test/cardalog/`.

Round-2 additions:

- **Digest-method note (F1).** The dossier quotes the stale
  `cardano_relations.mli` digest as `1e20df8a…`; the pin the test actually
  compares for `.mli` files is the digest of the raw installed file text,
  which is `19ac259c…` (the dossier value reproduces only under the
  `ocamlc -i` command shape, which is the method for the `.ml` pins, not
  the `.mli` pins). The values recorded in §3b are the ones the test's own
  code computes, and the forced runtest verifies them green.
- **Two extra re-pins were necessitated by the F2 fix.** Extending the
  planner's refusal requires the scheduler to know which relations are
  computed (`Planner.plan` gained `?computed_relations`), which changes
  `planner.mli` and the inferred interface of `planner_schedule.ml`; both
  are re-pinned with T-L comments like the F1 three. All within the ACL
  (`src/cardalog/` + `test/cardalog/`).
- **Layering of the F2 refusal (two layers, mirroring the out-argument
  precedent).** Primary: the planner block (`block_for_negative_goal`
  refuses after all-In arguments ground — the summed-asset relations keep
  their pre-existing out-argument refusal, so the computed check only ever
  fires for all-In computed relations, exactly the ruling's class).
  Backstop: `Reference_runtime.negative_inspection` refuses computed
  relations with located CLOG-E2617, covering call paths that bypass the
  cardalog analysis planner (e.g. the narrow-route `schedule_single_rule`
  seam, whose computed set is empty by construction). A negated fence
  *query* is likewise caught by the backstop at execution.
- **Why `reference_executor.ml` needed no change.** The executor rebuilds
  a canonical plan and compares it to the supplied one (E2617 on negation
  mismatch). The computed set only ever *blocks* scheduling, and blocking
  is a total refusal (analysis error), so every program that reaches the
  executor has no negated computed goal in any rule — supplied and
  canonical plans are identical with or without the set. Verified by the
  forced runtest (all executor suites green) and the full-suite signature
  equality with the baseline.

## 7. Full-suite evidence

`DUNE_CACHE=enabled direnv exec . dune test -j 1` (full repository suite,
serialized) exits 1 — **entirely from the campaign's recorded pre-existing
baseline failures, with no new failing signature**:

- My run's failing signatures (extracted from the full capture
  `/tmp/tl-full-test.txt`): `constant provenance:6`, `constant provenance:7`,
  `CPS producer seams:0/1/10/11/12/13`, `flagship-envelope:5`,
  `test_blaster_theorem_keywords:2`, `threshold-v2:15` — 11 signatures, all
  present in `gap-closure-2026-10-03/base-test-failures.txt` (the
  campaign's reviewer-verified pre-existing failure set at the base).
  **Zero new signatures** (the merge gate "no NEW failing signature vs
  this record" holds). Two baseline signatures (`a4g-fc05-residual:12`,
  `pascard-pc03-installed-api:0`) did NOT reproduce in my run — fewer
  failures than baseline, the allowed direction.
- Base-commit demonstration (COMMON-LAWS pre-existing-breakage law): at a
  scratch worktree of the clean branch base `ac04a625e` (no lane changes),
  the same suites fail identically —
  `dune exec ./test/backend/test_constant_provenance.exe` →
  `constant provenance:6/7/8/9…`; `dune exec
  ./test/backend/test_cps_producer_seams.exe` → `CPS producer
  seams:14/15/16/17…`; `dune exec ./test/pascard/test_flagship_envelope.exe`
  → `flagship-envelope:5`, `FAILED: Cases: 16 … Failures: 1`. None of these
  suites reads `src/cardalog/`.
- Every cardalog suite passes at lane HEAD, including the new
  `test_validity_upper` (14/14) and all pre-existing cardalog suites
  (`test_cardano_relations`, `test_value_relations`, `test_c4g_extensional`,
  `test_reference_executor`, `test_count_execution`, `test_fc01_live`,
  `test_fc03_live`, `test_fc05_claim_live`, `test_redeemer_relation`,
  `test_constr_redeemer_head`, `test_bounded_auth`, …).

**Round 2 re-run** (`DUNE_CACHE=enabled direnv exec . dune test -j 1`,
capture `/tmp/tl-r2-full-test.txt`): exit 1 from **exactly the same 11
baseline signatures** — `constant provenance:6/7`, `CPS producer
seams:0/1/10/11/12/13`, `flagship-envelope:5`,
`test_blaster_theorem_keywords:2`, `threshold-v2:15` — each individually
verified present in `gap-closure-2026-10-03/base-test-failures.txt`.
**Zero new signatures**; the merge gate holds at the fixed tree. The
cardalog suites contribute no failure (§3b's forced runtest is the cardalog
gate of record and exits 0).

## 8. REGISTER PROPOSAL

Verbatim-ready amendment for
`lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
(controller-owned file; the lane does not edit registers). Numbering
continues CLG-01..CLG-19 as a v1.2 addition.

---

### v1.2 additions (2026-10-04, gap-closure W2)

Numbering continues CLG-01..CLG-19; cite the new rule as CLG-20.

**CLG-20 — Validity upper bound: the readable finite end and the
strict/inclusive fences.** The interval's UPPER half is read through the
imported checked views after grounding, mirroring CLG-07; the closed bound
`t` means "valid through t" (bounds are POSIX ms; reject-on-malformed, no
defaults). Ground (WO-T-L semantics; the CLG-16 helper-mapping law extended
to the upper half):

- **Inclusive upper fence** — `tx_validity_end(E), E <= Deadline` (the
  opshin-`contains`-family reading: accepts at the tick `u = t`). DO
  (T-L route semantics, `E <= 500` with `u = 500` accepts):

  ```prolog
  pred tx_validity_end(integer::out) is semidet.
  pred inclusive(integer::out) is semidet.
  inclusive(E) :- tx_validity_end(E), E <= 500.
  ```

- **Strict upper fence** — `tx_validity_strict_before(t)` (the vodka
  `valid_before(t)` reading, strict `< t` on the effective upper bound):
  accepts exactly when `u < t`; at `u = t` it rejects. Preserve the helper
  difference (CLG-16 law on the upper half): the same datum deadline takes
  `E <= t` under the inclusive helpers and `tx_validity_strict_before(t)`
  under the strict helpers.

  ```prolog
  pred tx_validity_strict_before(integer::in) is semidet.
  pred strict() is semidet.
  strict() :- tx_validity_strict_before(500).
  ```

- **The infinite-upper-bound corner is fail-closed**: when the interval's
  upper bound is infinite, `tx_validity_end` binds nothing (exactly zero
  rows — never a sentinel value, never a clock read) and
  `tx_validity_strict_before(t)` is FALSE for every `t`. A fence demanding
  a finite bound never passes on missing data.

DON'T: hand-roll the strict reading as `E <= t` for a strict helper — at
`u = t` that is the recorded one-tick fail-open class (CU-112 family); the
same deadline takes `E <= t` only under an inclusive helper. DON'T compare
before grounding (the planner refuses with a located no-mode-safe-schedule
error naming the unbound variable). DON'T negate the computed fence —
`not tx_validity_strict_before(D)` is a located scheduling refusal
(CLOG-E2301 "negative goal over a computed relation"; round-2 review F2: a
computed relation materializes no rows, so its negation has no inspectable
absence — before the refusal it evaluated vacuously TRUE for every bound).
Spell the complement positively instead: "the deadline has not passed" is
the inclusive reading `tx_validity_end(E), E >= t`. DON'T default a missing
or malformed bound — an upper-bound fixture with no exact
`tx_validity_end` / `tx_validity_strict_before` declaration is a located
CLOG-E2512, and the locked-surface corpus spelling is the arity-2
`tx_validity_end(TxInfo, End)` (CL-07 shape), which corresponds 1:1 to the
route's unary `tx_validity_end`.

**CLG-15 amendment**: the register row "no validity upper bound" (and the
`strict-upper-infinite-fences` entries it fed) is retired for this surface —
the constructs above are the sanctioned spellings; remaining CLG-15 rows are
unchanged.

---
