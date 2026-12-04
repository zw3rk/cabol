# R-L lane round-2 review — fix-round verification (`constr_redeemer`)

reviewer: GLM-5.3 (gap-closure w1 round-2, fresh context)

Range reviewed: the fix round `588f7c163..174ddaffa` on `family/rl-gap01`
(worktree `/Users/angerman/Projects/zw3rk/cabol-rl-gap01`), i.e. the four
commits after the round-1 dossier commit: `b62ab28cf` (F1), `f48b8a786`
(F2), `3f9d18884` (F4/F5/F6/F8), `174ddaffa` (report round 2). Read
against: round-1 dossier `lode/critical-review/gap-closure-w1/rl/REVIEW.md`
(9 findings), the controller rulings verbatim in
`/Users/angerman/Projects/zw3rk/cabol/lode/language-family/gap-closure-2026-10-03/workflows/w1-revise.dwf.ts`
(LANES entry `id: "R-L"`, line 43), the updated
`lanes/RL-REPORT.md`, and `work-orders/COMMON-LAWS.md`. Worktree clean at
`174ddaffa`; every check below was run by me in this worktree, serialized
`-j 1` per the host-load law.

## Verdict: ACCEPT

Both blocking findings are fixed exactly as the rulings demanded, with the
demanded tests, and I re-derived every claim I could reach: the forced
cardalog scope is green on a current `@install` tree, the located E29xx
refusals now surface through the product CLI, all five minors are fixed or
honestly disclosed with probe evidence I reproduced independently, the
report's round-1 false claim is corrected and now true on my own runs, the
fix-round diff is exactly six files all inside the R-L ACL with zero
weakened assertions, and the five locked-fixture pins and recorded route
rejections are unchanged. No new findings.

## Per-finding dispositions

1. **F1 (blocking, OX-H11 inventory break + false §3 claim) — FIXED,
   verified by my own forced run.** The fix lands the new public interface
   through the suite's own sanctioned tables (`b62ab28cf`):
   `baseline_public_cmis` gains `cabol_cardalog__Constr_redeemer_head.cmi`
   (`test/cardalog/test_ox_h11_installed_client.ml:239-241`),
   `baseline_interfaces` gains `("constr_redeemer_head.mli",
   "3c9cc851bb3881200b69e1d345ea9d96")` (`:200-202`) — I re-derived that
   digest: `md5 -q _build/install/default/lib/cabol/cardalog/constr_redeemer_head.mli`
   → `3c9cc851bb3881200b69e1d345ea9d96` — and the generated-facade check
   keeps its pre-R-L digest while stripping the exact approved alias via
   `remove_once` plus a no-leftover assertion (`:298-317`) — a
   strengthening (the alias must be present exactly once), not a weakened
   digest. My runs, in the masking-exposed direction the ruling demanded:
   `dune build -j 1 @install` → exit 0, install dir holds **42 CMIs
   including `cabol_cardalog__Constr_redeemer_head.cmi`**; then
   `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force test/cardalog`
   → **exit 0, 51 `Ran:`/`OK` suite blocks, zero failures**; direct
   `dune exec -j 1 test/cardalog/test_ox_h11_installed_client.exe` →
   `Ran: 2 tests in: 3.47 seconds. OK`. The report's §3 now records the
   round-1 staleness masking explicitly and honestly (RL-REPORT.md:171-184).
2. **F2 (blocking, E29xx never surfaced on default compile route) — FIXED,
   verified at CLI level by me.** `is_family_fe` now admits the E29xx
   family with one additive match arm `"27" | "28" | "29"` at
   `src/cardalog/cardalog_tooling.ml:1758` (with an ownership comment;
   exactly the ruling's named smaller change). The demanded CLI-level test
   exists and runs green
   (`test/cardalog/test_constr_redeemer_head.ml:513-601`, registered
   `:632-633`; asserts exit 1, `CLOG-E2902`, the `<file>:3:` location, and
   NOT `CLOG-LC2-E-SIGNATORY`; the dune stanza gained `unix` + a dep on
   `cardalog_main.exe` — extension only). My own probe, plain route:
   `dune exec cardalog -- compile /tmp/rl_r2/negtag.clog -o … --source-map`
   → exit 1, `cardalog compile: CLOG-E2902: /tmp/rl_r2/negtag.clog:3:29-3:31:
   the constr_redeemer tag must be a non-negative integer literal …`, and
   `grep -c CLOG-LC2-E-SIGNATORY` on the stderr → **0**. The round-1
   failure mode (stale unlocated envelope at 1:1) is gone. `cardalog check`
   is untouched (my valid-program probe below).
3. **F3 (minor, §2 mechanism mis-attribution) — FIXED and re-derived.**
   RL-REPORT.md §1 (`:20-22`) and the §2 tag row (`:85`) now state the
   variable tag passes the declarative checker and is refused by the ROUTE
   with located CLOG-E2902. My probe: plain compile on
   `claim(N) :- constr_redeemer(T, N).` → exit 1,
   `CLOG-E2902: …:3:29-3:30` (a route code — only reachable if the checker
   accepted the program).
4. **F4 (minor, reverse-order legs + backwards projection comment) — FIXED
   per ruling (document).** The projection comment is corrected in code
   (`src/cardalog/constr_redeemer_head.ml:782-783` "Field 0 is projected
   first and wraps outermost; the last field wraps innermost, directly
   around the legs") and the clause-type doc states the last-first nesting
   with the order-independence reasoning (`:226-230`); the one-sentence
   execution-order note is in the report §2 (`:97-102`). No reordering of
   `post_legs` — as the ruling chose.
5. **F5 (minor, unlocated inventory refusals) — FIXED.** The
   unrelated-declaration refusal now locates at the offending declaration's
   span via the pre-existing `find_declaration` (`constr_redeemer_head.ml:631-642`,
   helper at `:135`), and the facts/queries refusal locates at the first
   offending statement's span (`:645-659`). Tests pin line 1 and line 5
   (`test_constr_redeemer_head.ml:606-630`); the helpers are genuine
   route-level checks (`expect_refusal` → parse →
   `check_declarative_program` → `R.build_plan`, `:52-67`). Green in my
   24-test run.
6. **F6 (minor, duplicate-tag locates first occurrence) — FIXED.** The
   culprit is now the SECOND occurrence (`constr_redeemer_head.ml:605-618`,
   `List.nth occurrences 1` — safe: a duplicated tag implies ≥2 clauses
   carrying it); test pins line 5 (`test_constr_redeemer_head.ml:632-643`),
   green.
7. **F7 (minor, malformed REGISTER paste fence) — FIXED.** §7's paste block
   is now fenced with a 4-backtick outer fence (RL-REPORT.md:364 `````markdown`
   … `:397` ```` `), so the inner ```prolog block (`:373-379`) and the DON'T
   counter-example (`:387-396`) stay inside the verbatim region (CommonMark
   shorter-fence nesting).
8. **F8 (minor, generic bytes-field-deadline diagnostic) — disclosed, not
   changed; premise re-verified unreachable BY ME.** My probes on
   `claim() :- constr_redeemer(1, Who), tx_validity_lower(L), L >= Who.`:
   `cardalog compile` → exit 1 `CLOG-E2004: …:4:64-4:67: variable 'Who' was
   previously used as payment_key_hash and is used as integer here`;
   `cardalog check` → exit 1, same; the `_Who` spelling also refused
   (exit 1). The checked type law fires before any route engagement, so the
   route's generic message cannot surface; the disposition (route-code
   comment `constr_redeemer_head.ml:313-317` + checker-first regression
   test `CLOG-E2004` at 4:64, green) records this in §6a honestly. This is
   within the ruling's "fix if cheap, else waive to controller-at-merge;
   record which" — recorded, with evidence stronger than a bare waiver.
9. **F9 (round-1 note, judged acceptable) — still honestly disclosed and
   re-confirmed.** `cardalog check` on a VALID marked program → exit 1
   `CLOG-LC2-E-SHAPE` (unchanged posture); plain `cardalog compile … -o …
   --source-map` on it → **exit 0**, residual 192,251 B + source map
   42,854 B. Matches §1's route-honesty text at the fixed tree.

No finding was silently dropped: all eight round-1 actionable findings have
§6a dispositions (`RL-REPORT.md:303-346`) that match what I verified in the
code and by running things.

## Fix-round diff audit (law)

- **Files:** `git diff --stat 588f7c163..HEAD` → exactly 6 files —
  `src/cardalog/cardalog_tooling.ml` (+8/−1), `src/cardalog/constr_redeemer_head.ml`
  (+51/−14 … net comment/locate changes), `test/cardalog/dune` (+6/−1),
  `test/cardalog/test_constr_redeemer_head.ml` (+155),
  `test/cardalog/test_ox_h11_installed_client.ml` (+38/−6),
  `lanes/RL-REPORT.md`. **All inside the WO-RL ACL** (`src/cardalog/`,
  `test/cardalog/`, the report path); no controller-ruled ACL amendment
  exists for R-L and none is needed. Frozen paths (migration-ledger,
  `corpus-idiomatic/`, `examples/corpus-idiomatic/`,
  `test/family/locked_fc01/`, `flake.nix`) untouched.
- **No weakened assertions:** the OX-H11 changes are baseline extensions
  through the suite's own sanctioned mechanism plus an exact-strip that
  asserts the addition present-once-and-no-more; all other test changes are
  new tests; the whitelist arm extends user-visible diagnostics for a code
  range with exactly one owner (`git grep CLOG-E29 -- src test` → only
  `constr_redeemer_head.ml`, 10 hits), so no pre-existing program's route
  outcome changes (additive-only holds; `check` path untouched).
- **Commits:** plain messages, author = configured identity only, no
  attribution trailers (`git log --format=fuller 588f7c163..HEAD | grep -iE
  'co-authored|generated-by|assisted-by|signed-off'` → no matches); no
  remotes (`git remote -v` empty), no remote branch contains HEAD — no
  push.
- **Scope creep:** none — every hunk maps to a named finding/ruling (F2
  comment + arm; F5/F6 spans; F4/F8 comments; F1 tables; F3/F7 report).

## Checks run (all by me, in this worktree; serialized per host-load law)

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- `DUNE_CACHE=enabled direnv exec . dune build -j 1 @install` → exit 0;
  42 public cardalog CMIs installed incl. the new module and its `.mli`.
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force test/cardalog`
  → **exit 0**; log `/tmp/rl_r2_forced_cardalog.log`: 51 `Ran:` blocks, 51
  `OK`, zero failures (the round-1 reviewer's same command failed exactly
  ox-h11; now green).
- `dune exec -j 1 test/cardalog/test_ox_h11_installed_client.exe` →
  `Ran: 2 tests in: 3.47 seconds. OK`.
- `dune exec -j 1 test/cardalog/test_constr_redeemer_head.exe` →
  tail: `........................` / `Ran: 24 tests in: 0.32 seconds.` / `OK`
  (24 = round-1's 20 + F2's CLI test + F5/F6/F8's three; `cardalog_main.exe`
  present so the CLI test ran, not skipped).
- Full suite `DUNE_CACHE=enabled direnv exec . dune test -j 1` → exit 1
  with **exactly the 7 failing suites the report names** —
  `test/backend/test_constant_provenance` (2 failures, incl.
  `constant provenance:6:array equal-value producer/use controls`),
  `test/backend/test_cps_producer_seams` (6 errors, incl.
  `CPS producer seams:13:nested IF preserves child sequence boundaries`),
  `test/pascard/test_threshold_v2` (1; `threshold-v2:15` in my run-order —
  the report itself notes the case index varies), `test/pascard/
  test_flagship_envelope` (`flagship-envelope:5:native artifact and sizes`),
  `test/pascard/test_pc03_installed_api`, `test/adabasic/
  test_a4g_fc05_residual` (`a4g-fc05-residual:12:source map references`),
  `test/blaster_theorem_keywords` (`:2:ordinary_names_emit_byte_identically`)
  — and **zero failures in test/cardalog**, on a fully-built tree (log
  `/tmp/rl_r2_full_suite.log`; the fix worker's own `/tmp/rl_full_test.log`
  also exists, 18:01).
- **COMMON-LAWS pin check (run and quoted):** `shasum -a 256
  test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  → `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3e` .cabol,
  `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` .pascard,
  `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52f00fab57f8e8f281f649d9` .abas,
  `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` .karda,
  `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` .clog
  — identical to report §4, `manifest.json`, and the migration-ledger pin.
  Route rejections all reproduce exactly: `cabol parse` exit 1
  `[CABOL-SYNTAX-ERROR] …cabol:10:36`; `pascard parse` exit 1
  `[PASC-E2001] …:2:5`; `adabasic parse` exit 1 `[ABAS-E2101] …:2:1 TARGET
  requires a dotted target name`; `karda check` exit 1 `karda syntax line 1,
  column 1…: unexpected character`; `cardalog check` exit 1
  `CLOG-LC2-E-PARSE: …clog:1:33-1:33: invalid character '['`.
- **CLI probes:** negative tag (F2, above), variable tag (F3, above),
  bytes-field deadline ×2 spellings ×2 routes (F8, above), valid marked
  program (compile exit 0 with residual+map; check exit 1
  `CLOG-LC2-E-SHAPE`).

Not run / not applicable: the ask's V-C-specific demand (end-to-end compile
probes for eleven CALL names in both configurations) belongs to the V-C
lane's rulings and has no R-L counterpart — R-L's rulings instead demand
the CLI-level E29xx test and the forced cardalog scope run, both run above.
`make test-golden-uplc` / `make compile-examples` were not re-run by me (the
report marks them round-1 evidence not re-run in round 2; the round-2 diff
cannot reach the CABOL golden path — no non-cardalog source touched — and
the round-1 reviewer's not-run note stands as the honest record).

## Report accuracy after the honesty corrections (spot-checks re-derived)

1. "24 lane tests" (§3) → my run: `Ran: 24 tests … OK`. ✓
2. "forced cardalog scope exit 0, every suite green" (§3) → my run: exit 0,
   51/51 OK. ✓
3. "full suite: same 7 failing suites outside the ACL, zero failures in
   test/cardalog" (§3) → my run: exit 1, exactly those 7 suites by name,
   zero cardalog failures. ✓ (Plus: pinned `.mli` digest re-derived; five
   fixture pins re-derived.) The round-1 false claim is not merely
   retracted — its corrected replacement is now true on a fully-built tree,
   which was the point of the ruling.

## New findings

None. (One non-finding noted for the record: `is_family_fe` admits the
whole E29xx range rather than an enumerated code list; this is literally
what the ruling prescribed and the range has a single owner today — grep
evidence above — so it introduces no behavior change for any existing
program.)

## Disposition

ACCEPT — ready for controller merge gates. The round-1 substance (verified
sound then) is untouched except where findings demanded it; both blocking
findings and all five minors are fixed or ruling-compliantly disclosed; the
report is now accurate everywhere I probed it, including the claims that
were false in round 1.
