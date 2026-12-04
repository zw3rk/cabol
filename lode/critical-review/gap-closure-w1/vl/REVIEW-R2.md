# V-L lane round-2 review — cardalog value relations (gap-closure W1, fix round)

reviewer: GLM-5.3 (gap-closure w1 round-2, fresh context)
date: 2026-10-03
worktree: `/Users/angerman/Projects/zw3rk/cabol-vl-gap01` (branch `family/vl-gap01`,
HEAD `63261b8b9`, working tree clean)
round-1 dossier: `lode/critical-review/gap-closure-w1/vl/REVIEW.md` (commit
`f1ca9a95f`, verdict REVISE, four findings, none blocking)
fix-round range: `f1ca9a95f..HEAD` — 4 commits (`e82a1f639`, `cc33f4ee3`,
`4b6f50ce8`, `63261b8b9`), touching exactly three files:
`src/cardalog/cardano_relations.ml`, `test/cardalog/test_value_relations.ml`,
`lode/language-family/gap-closure-2026-10-03/lanes/VL-REPORT.md`
controller rulings: `w1-revise.dwf.ts` V-L entry (read verbatim in the
controller repo, read-only)

## Verdict: ACCEPT

Every round-1 finding is correctly fixed or explicitly ruled on, every
demanded test exists and passes (I ran the suites myself), the fix-round
diff is confined to the findings with zero scope creep, assertion strength
only increased, the locked-fixture pins and route rejections are unchanged
(I re-ran the COMMON-LAWS pin check end to end), and the report's
quantitative claims re-derive true. One new nit-level observation
(register wording, controller-owned) — not verdict-affecting.

## Per-finding dispositions

### Finding 1 (per-form located-diagnostic tests) — VERIFIED FIXED

Ruling F1 demanded: a malformed-use test for `tx_output_lovelace/2` (any
of `CLOG-E2556..E2560`) and span assertions on the `tx_mint` and
`tx_input_value` malformed-use cases.

Delivered in `cc33f4ee3` (`test/cardalog/test_value_relations.ml`):
- lovelace **arity** `CLOG-E2556` span `Some (2, 6)`
  (`test_value_relations.ml:442-446`), **mode** `CLOG-E2558` span
  `Some (2, 43)` (`:447-452`), **determinism** `CLOG-E2559` span
  `Some (2, 65)` (`:453-458`) — three rows where the ruling demanded one
  code;
- `tx_mint` mode case `CLOG-E2570` now `Some (2, 31)` instead of `None`
  (`:459-464`);
- `tx_input_value` arity case now binds the error and asserts the span:
  `assert_span_is 2 6 input_arity_error` (`:500-503`), replacing the old
  `ignore (expect_error ...)`.

The spans are asserted by OUnit expected/actual equality on line and
column (`assert_span_is`, `:102-106`), not by construction — and I
re-derived three of them by hand: `tx_output_lovelace(` after `pred `
puts the name at col 6; `payment_key_hash::` ends at col 42 so `in`
starts at 43; `pred tx_mint(currency_symbol::` ends at col 30 so `in`
starts at 31; the `semidet` token in the lovelace determinism row starts
at 65. The mapping-table arm added at `:477-479` routes the
`E2556..E2560` block to the `"tx_output_lovelace"` message needle —
additive and strictly stronger than the previous fallthrough (which
matched the raw code string).

**Test run by me**: `DUNE_CACHE=enabled direnv exec . dune exec
test/cardalog/test_value_relations.exe` → `Ran: 23 tests in: 0.25
seconds. OK` (23 cases counted in the suite list, `:671-710`; round 1
had 22; the single added case is the F2 test below — the F1 work added
rows inside existing cases plus the suite entry count is 22+1=23,
consistent).

### Finding 2 (WO "usable as sum/3 inputs" + untested DON'T example) — VERIFIED FIXED (test half) + WAIVED PER CONTROLLER RULING (clause half), recorded

Ruling F2: the WO clause is **RECORDED AS DEFERRED** (both readings need
aggregate-layer substrate changes; backlog to S-C/backlog lane); back the
register DON'T example's sum-rejection with a test if a one-liner.

- The deferral is recorded in the report twice: §6 item 5 ("**Controller
  ruling (round 2): the WO's 'usable as `sum/3` inputs' clause is
  RECORDED AS DEFERRED** — both readings need aggregate-layer substrate
  changes, backlogged to the S-C/backlog lane", `VL-REPORT.md:295-297`)
  and §6 item 9's finding-2 disposition (`:334-336`). Waiver recorded —
  requirement met.
- The test landed in `4b6f50ce8`:
  `test_sum_aggregate_over_computed_relation_is_rejected`
  (`test_value_relations.ml:630-646`) executes a **fully ground**
  `twice(X) :- sum(sum_output_asset(ben, <cs>, <tn>, T), T, X)` through
  `analyze` + `E.execute` and asserts the execution-level failure
  `CLOG-E2617` with `sum_output_asset` named in the message — mirroring
  the existing Count case (`:615-628`). Grounding the key is the only
  spelling that reaches the E2617 path (an unground key refuses earlier
  at check — see new nit N1 below), so the test isolates exactly the
  double-aggregation rejection the DON'T example claims. Suite green in
  my run (23/23 OK).

### Finding 3 (CLOG-E2619 reused for two unrelated conditions) — VERIFIED FIXED

Ruling F3: fresh code from the open block instead of reusing E2619.

Delivered in `e82a1f639`: the unreachable tx_mint tuple-shape backstop at
`src/cardalog/cardano_relations.ml:1319` now emits `CLOG-E2589` (with a
five-line comment explaining the unreachability and the code's purpose,
`:1315-1318`). Independently verified by me:
- `git grep -n "CLOG-E2589" 0de2afb39 -- 'src/**'` → **no matches**
  (exit 1) — genuinely fresh at the lane base; at HEAD it appears only in
  this arm and the report text (repo-wide grep excluding `_build`).
- E2619 occurrence counts are back to the pre-lane baseline:
  base `0de2afb39` = `cardano_relations.ml`:9, `reference_aggregate.ml`:3,
  `reference_runtime.ml`:1; HEAD = identical 9/3/1 — round 1's tenth use
  (the backstop) is gone, so E2619 keeps its single
  aggregate-certified-subset meaning.
- No `.mli` or interface change in the fix round (diff touches one `.ml`
  body), so the OX-H11 digest pins needed no recompute — and I ran
  `test_ox_h11_installed_client.exe` green (2 tests, OK), confirming.

### Finding 4 (synthetic span on fixture-data errors, nit) — WAIVED, recorded

Round 1 itself said "No action required unless the controller prefers
the declaration span"; the V-L ruling is silent on F4 (rules only
F1-F3). The report records the disposition honestly (§6 item 9:
"Finding 4 ... no action, per the review's own 'no action required'",
`VL-REPORT.md:342-344`). Nothing silently dropped.

## Fix-round diff hygiene (ask item 2)

- **Paths/ACL**: `git diff --name-only f1ca9a95f..HEAD` → exactly the
  three files above; the lane-own range `0de2afb39..HEAD` summarizes to
  `src/cardalog` (16), `test/cardalog` (10), and two `lode` files (the
  round-1 review dossier + the lane report — both sanctioned non-code
  records). No ACL amendment exists or is needed; no `corpus-idiomatic/`,
  `examples/corpus-idiomatic/`, `test/family/locked_fc01/`, or
  `flake.nix` path is touched. **No scope creep**: every hunk maps to a
  ruling (F1 test rows/spans, F2 test, F3 code swap, report update).
- **No weakened assertions**: the two modifications to existing test
  code are `None` → `Some (2,31)` (strictly stronger) and
  `ignore (expect_error ...)` → bind + `assert_span_is` (strictly
  stronger); everything else is new cases/arms. The report diff is
  purely additive (nothing deleted; "22 cases" → "23 cases" honestly
  annotated; date line extended).
- **Additive-only**: the only source change is the ruling-mandated
  diagnostic-code swap in an arm that is unreachable after
  `validate_typed` — behavior-identical on every reachable input; no
  grammar/parser/interface change anywhere in the fix round.
- **No attribution trailers**: `git log --format='%B'
  integration/corpus-idiomatic-translation-20260917..HEAD | grep -inE
  'co-authored|generated-by|assisted-by|signed-off'` → no matches
  (exit 1).
- **Not pushed**: `git rev-parse --abbrev-ref @{u}` → "fatal: no upstream
  configured for branch 'family/vl-gap01'".

## Report accuracy spot-checks (ask item 3) — all re-derived TRUE

1. **"23 cases, all green"** — suite list has exactly 23 `>::` case
   entries; my direct run printed `Ran: 23 tests ... OK`.
2. **"51 cardalog suites"** — counted 51 `(test`/`(tests` stanzas in
   `test/cardalog/dune` (the 53 `.ml` files include non-suite helpers,
   e.g. `retained_uplc.ml`); the scoped run executed with exit 0.
3. **"dune test -j 1 test/cardalog → exit 0, zero FAILED lines"** —
   re-run by me: exit 0, `grep -c FAILED` → 0.
4. **Fixture pins before/after identical + routes unchanged** — re-run
   by me (below); digests byte-identical to both the report's records
   and round 1's independent record.

No false quantitative claim found after the round-1 honesty round. One
cosmetic observation (not a claim): the §1 lane-commit list omits
`6f00953ad` (the round-1 final-report commit) — self-referential commit
listing; no false statement is made.

## Checks run (commands + output)

1. Serialized build: `DUNE_CACHE=enabled direnv exec . dune build -j 1`
   → **exit 0** (dune silent; tail is the direnv banner).
2. Scoped lane tests: `DUNE_CACHE=enabled direnv exec . dune test -j 1
   test/cardalog` → **exit 0**, `grep -c FAILED` → **0**.
3. Ruling-demanded suite, direct: `DUNE_CACHE=enabled direnv exec .
   dune exec test/cardalog/test_value_relations.exe` →
   ```
   Ran: 23 tests in: 0.25 seconds.
   OK
   ```
4. Digest-pin suite, direct: `DUNE_CACHE=enabled direnv exec . dune exec
   test/cardalog/test_ox_h11_installed_client.exe` → `Ran: 2 tests in:
   6.23 seconds. OK`.
5. COMMON-LAWS fixture pin check (all run by me at HEAD):
   ```
   $ shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}
   e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  …cabol
   3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  …pascard
   964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  …abas
   ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  …karda
   a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  …clog
   ```
   byte-identical to the report's before AND after records. Routes (each
   `direnv exec . dune exec <frontend> -- parse|check <fixture>`, exit
   codes captured):
   ```
   cabol    parse → exit 1  [CABOL-SYNTAX-ERROR] …cabol:10:36 "Unknown keyword '0'"
   pascard  parse → exit 1  …pascard:2:5: error: [PASC-E2001] syntax error near unexpected token…
   adabasic parse → exit 1  …abas:2:1: [ABAS-E2101] TARGET requires a dotted target name
   karda    check → exit 1  karda syntax line 1, column 1-…: unexpected character
   cardalog check → exit 1  cardalog check: CLOG-LC2-E-PARSE: …clog:1:33-1:33: invalid character '['
   ```
   — exactly the recorded baseline; five digests, five rejections.
6. Not run: the full-tree `dune test -j 1` (the round-2 ask scopes gates
   to build + language-scoped tests + pins + ruling tests; the report
   explicitly and honestly records the full-tree run as not re-run this
   round, with the round-1 pre-existing-red record standing — round 1
   demonstrated those failures exist identically at the pristine base).
   The V-C-specific instruction in the round-2 ask (eleven CALL-name
   compile probes in both configurations) is lane V-C's gate and has no
   V-L counterpart — V-L's rulings demand the value-relations tests,
   which I ran (check 3).

## New findings

- **N1 [nit, register wording, controller-owned]**: the REGISTER PROPOSAL
  DON'T line `twice(X) :- sum(sum_output_asset(ben, Cs, Tn, T), T, X).
  % double aggregation — CLOG-E2617` (`VL-REPORT.md:388`) annotates
  E2617, but its literal spelling leaves `Cs`/`Tn` unbound inside the sum
  filter, which refuses **earlier** at check with `CLOG-E2003`
  (`src/cardalog/checked.ml:540-548`, "sum filter variable `%s` is not
  bound before this goal") — the E2617 annotation holds for the
  ground-key spelling, which is what the new test covers (and the example
  block's first line already names the unground-key DON'T). The register
  is controller-applied; suggest annotating the ground-key spelling or
  citing both codes when applying CLG-15. No code or test change needed.

## Recommendation to the controller

ACCEPT. Merge-ready: findings closed per rulings, gates green at the
fixed HEAD, pins and route rejections byte- and behavior-identical to the
campaign baseline, report accurate. N1 is a one-word register edit at
application time. The deferred `sum/3`-inputs clause is backlogged to
S-C/backlog per the controller's own ruling — track it there.
