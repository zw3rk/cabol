# Gap-closure QR-adabasic lane review — route landing (locked FC01 surface)

reviewer: GLM-5.3 (gap-closure qr lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-qr-adabasic-gap01`, branch
`family/qr-adabasic-gap01`, range `b85d086497d7e8ffbf37ca317742a0293412c81f..HEAD`
(3 commits: `0c1809708`, `3515cb8bd`, `e64f8a5c5`). Work order read from the
integration branch (`git show integration/corpus-idiomatic-translation-20260917:
lode/language-family/gap-closure-2026-10-03/work-orders/WO-QR-adabasic.md`) —
the worktree's own WO copy predates the QR work orders, as the review brief
notes. COMMON-LAWS read from the worktree. The author's report was read after
the diff.

## Verdict: ACCEPT

The lane does exactly what its WO rules: the adabasic base `parse` route
accepts the locked FC01 surface per-form (undotted TARGET, USES lines,
two-token VALIDATOR + `SPENDING CONTEXT` purpose line, initialized DIM),
the frozen fixture bytes are unchanged, the five fixture route behaviors
match the recorded baseline with the one WO-designed flip (adabasic parse
exit 1 → exit 0), the campaign sweep gate is green (154 rows, IMPROVE 151,
HOLD 3, REGRESS 0), the checked routes stay honestly fail-closed
(ABAS-E2279 / ABAS-E2201), and base-vs-HEAD comparisons on the FC00–FC07
canonical examples are identical (including byte-identical compiled UPLC
for FC00 and FC07). Four minor findings below; none blocking, none hidden
by the author (three of the four are disclosed in the report itself).

## Findings

1. **[minor] The undotted TARGET arm is gated on the form, not the locked
   spelling.** `src/adabasic/syntax_parser.ml:1180-1188` accepts any
   `TARGET <identifier>` (`TARGET Banana` now parses exit 0 where the base
   rejected it at parse); the value gate lives at check
   (`src/adabasic/basic_check.ml:1885-1889`, only `plutusv3`/
   `cardano.plutusv3` check OK, else ABAS-E2210). This mirrors the pre-lock
   dotted form's existing shape-vs-value split (the 4-token arm at
   `syntax_parser.ml:1164-1174` accepted any dotted pair and let check gate
   the value), so it is per-form additive at the form level and the report
   discloses it (semantics table row 1: "any non-PlutusV3 spelling still
   rejects at check"); but a strict reading of WO constraint 2 ("gated on
   the locked-surface spellings") would gate the spelling at parse. No
   corpus row or test relies on garbage-target parse rejection (the sweep
   shows REGRESS 0; the three HOLD rows reject later for unrelated
   grammar classes). Not blocking.

2. **[minor] Two already-rejecting shapes changed diagnostic text/position.**
   `TARGET <malformed>` now says "TARGET requires a target name (PlutusV3
   or Cardano.PlutusV3)" instead of "…dotted target name"
   (`src/adabasic/syntax_parser.ml:1173-1174,1187-1188,1189-1194`); a
   two-token `VALIDATOR <name>` header without a purpose line now errors at
   the offending next line instead of the header
   (`src/adabasic/syntax_parser.ml:1470-1490`). Both still reject located
   with ABAS-E2101 (I ran both through the route: `/tmp/qr-m3` bare-USES at
   4:1 and the missing-purpose case behave as the new tests pin). Disclosed
   in report §6.4; I verified the claim that no test pins the old texts:
   `grep -rn "requires a dotted target name" test/` and
   `grep -rn "requires a name and purpose" test/` → zero hits.

3. **[minor] USES is accepted anywhere in the contract declarations phase,
   not only immediately after TARGET.** `src/adabasic/syntax_parser.ml:1527-1546`
   interleaves USES with TYPE lines (a `USES` line after a `TYPE` block but
   before functions/validators is accepted), which is wider than the style
   guide's fixed skeleton (ABA-01: `CONTRACT` → `TARGET` → `USES*` →
   validators, `sections/adabasic.md:57-60`). The gate is still the exact
   2-token shape (`parse_uses_line`, `syntax_parser.ml:1497-1521`), the
   report's semantics table ("between TARGET and the validators") describes
   the implementation accurately, and ordering enforcement is a
   register/controller concern (the REGISTER PROPOSAL ABA-27 DO example
   shows the canonical order). Not blocking.

4. **[minor] The report's quoted test tail does not match the scoped run it
   claims to quote.** Report §3 says `dune test -j 1 test/adabasic/` →
   "tail: `Ran: 26 tests in: 8.51 seconds. OK` / `Ran: 1 tests in: 7.98
   seconds. OK`". The actual scoped run at HEAD produces seven suites with
   24/12/25/10/13/8/11 tests (`test/adabasic/dune` registers exactly seven
   test executables; my forced rerun output below) — no 26-test or 1-test
   block exists in the scoped run; the quoted lines appear to come from the
   full-repo run mentioned in the adjacent bullet. The substance (all
   adabasic suites green at HEAD) is true — I verified it myself — so this
   is an evidence-quotation inaccuracy, not a false gate claim. Flagged so
   the controller discounts that specific quotation.

Non-findings verified clean:

- **ACL / law compliance (dimension A):** the diff touches exactly
  `src/adabasic/{syntax_ast.ml,syntax_ast.mli,syntax_format.ml,
  syntax_parser.ml,basic_check.ml,syntax_validation.ml}`,
  `test/adabasic/{dune,test_qr_route_landing.ml}`, and the report file —
  all inside the WO ACL. No amendment entries are needed and none are
  claimed; the cabol-lane substrate amendment `dwfq-2d399863-1` named in
  the review brief belongs to the QR-cabol lane and is not applicable here
  (this lane's diff contains no `src/parser` or cps paths). Campaign
  ledgers, `corpus-idiomatic/`, `examples/corpus-idiomatic/`,
  `test/family/locked_fc01/`, and `flake.nix` are untouched
  (`git diff --name-only` lists nothing outside the ACL; the locked-fixture
  diff is empty: `git diff b85d08649..HEAD -- test/family/locked_fc01/ |
  wc -l` → 0). Commit messages carry no attribution trailers
  (`git log --format='%B'` grep → none). The branch has no upstream/remote
  config and no remote refs exist in the worktree (never pushed).
  Worktree was clean before this review's dossier commit.
- **Fixture pins (dimension A/B):** the five working-tree digests match the
  report §4 values and the style-guide pin (`sections/adabasic.md:9` pins
  the `.abas` at `964b9604…f649d9`); see the check outputs below.
- **Per-form gating, no blanket flag (dimension B):** every acceptance is a
  separate grammar arm gated on the locked spelling shape — DIM-init
  requires the 5th token to be `=` and keeps the 4-token `Dim` constructor
  intact (`syntax_parser.ml:112-138`); the purpose line requires exactly
  `SPENDING CONTEXT <name>` with non-spending purposes rejecting
  ABAS-E2280 (`syntax_parser.ml:1298-1345`); USES is soft-keyword gated
  (`syntax_parser.ml:1489-1521`); the target arm is per-form (finding 1
  notes its spelling looseness). No mode flag, env var, or CLI switch was
  added anywhere in the diff.
- **Fail-closed checked routes (dimension C):** `Dim_init` resolves the
  declared type first and then rejects with located ABAS-E2279
  (`src/adabasic/basic_check.ml:771-781`); an unresolved datum-module type
  reports ABAS-E2201 first (the real problem). The `Dim` constructor's
  check path is untouched. The target alias addition at
  `basic_check.ml:1882-1889` is purely additive (`String.lowercase_ascii`
  was already case-insensitive for the dotted spelling). No silent
  fallbacks or swallowed errors in any hunk (I read the full diff).
- **Test quality (dimension D):** `test/adabasic/test_qr_route_landing.ml`
  is value-level throughout — the frozen fixture parsed through the real
  CLI (lines 119-141), full parse-tree pins for every locked form
  (144-218), route classification (222-225), per-form minimal programs with
  malformed located-diagnostic variants (230-362), checked-route gates
  (367-392), format round-trip (394-419), and FC00–FC07 regression through
  the real route (424-451). The test-file diff is pure addition (new file +
  dune stanza); no existing test was modified or weakened.
- **Report honesty:** every checkable claim in the report reproduced
  exactly (digests, route exits and diagnostics, sweep numbers, HOLD-row
  first errors and positions, E2279/E2280 novelty, no-pins-on-old-text).
  The one inaccuracy found is finding 4. Claims I could not independently
  verify: the author's full-repo `dune test -j 1` failure-set comparison
  against `base-test-failures.txt` (I did not run the full repo suite — the
  review brief assigns that to the controller at merge).

## Checks run (all in this session, in the worktree unless noted)

1. `git diff --name-only b85d086497d7e8ffbf37ca317742a0293412c81f..HEAD` →
   9 files, all inside ACL ∪ report. `git log --format='%B' … | grep -iE
   'co-authored|generated-by|assisted-by'` → no trailers. `git config --get
   branch.family/qr-adabasic-gap01.remote` → empty; `git for-each-ref
   refs/remotes` → empty. `git merge-base b85d08649 HEAD` → `b85d08649…`.
2. Fixture pins: `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}` →
   `e04afa5e…379e3c` / `3a8ae2ce…36196` / `964b9604…f649d9` /
   `ad279f33…b6153` / `a806be07…22ff5` — byte-identical to the report §4
   and to the style-guide pin (`sections/adabasic.md:9`).
3. `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
4. Five fixture routes (exit codes captured without pipes):
   `cabol parse …cabol` → **1**; `pascard parse …pascard` → **1**
   (`[PASC-E2001] …:2:5`); `adabasic parse …abas` → **0**
   (`contract: FamilyVestingClaim / target: PlutusV3 / validators: 1 /
   validator 1: Claim (purpose: SPENDING, body items: 4)`) — the
   WO-designed flip; `karda check …karda` → **1** (`unexpected character
   1:1`); `cardalog check …clog` → **1** (`CLOG-LC2-E-PARSE …1:33`).
   `adabasic check …abas` → **1**
   (`…abas:7:23: [ABAS-E2201] unknown type "VestingDatum"`).
5. Malformed spot-checks through the route (dimension B): unknown
   statement → exit 1 `/tmp/qr-m1.abas:4:3: [ABAS-E2101] malformed
   assignment`; IF-without-ELSE → exit 1 `…:6:3: IF requires ELSE before
   END IF`; bare `USES` → exit 1 `…:4:1: USES takes exactly one module
   name`; `MINTING CONTEXT Ctx` → exit 1 `…:4:3: [ABAS-E2280] …MINTING
   CONTEXT is not sanctioned…`; `DIM Fee AS INT = 3` at check → exit 1
   `…:4:3: [ABAS-E2279] DIM with an initializer has no checked lowering
   yet…`. All located with exact positions.
6. Corpus (read-only): `coverage.jsonl` → 770 rows total, 154 adabasic, all
   `parse-rejected-route-prelock` / `accepted-pending-route` (so adabasic
   has no "currently-clean" corpus rows — the flip is the ruled direction
   for all of them; the WO's currently-clean set is pascard's, untouched by
   this lane). Four sampled rows (CU-010/CU-012/CU-022/CU-038) now parse
   **exit 0** with correct contract summaries; CU-010's `VERIFICATION.md`
   records the adabasic baseline `exit: 1 / parse-rejected-route-prelock`.
   The three HOLD rows reject at exactly the report's positions:
   CU-212 `.abas:112:14 [ABAS-E2101] CASE expects an integer, boolean, or
   string literal`; CU-132 `.abas:160:56 [ABAS-E2101] expected an
   identifier`; CU-028 `.abas:150:13 [ABAS-E2101] IF requires ELSE before
   END IF`.
7. Sweep gate: `DUNE_CACHE=enabled direnv exec . python3
   scripts/test/family/route_sweep.py --langs adabasic` → exit 0, `sweep:
   154 rows  HOLD 3  IMPROVE 151  REGRESS 0 / adabasic HOLD 3 IMPROVE 151
   REGRESS 0` — exactly the report's numbers; REGRESS (the hard gate) is 0.
8. Language-scoped tests: `DUNE_CACHE=enabled direnv exec . dune test -j 1
   --force test/adabasic/` → exit 0, seven suites all OK:
   `Ran: 24 tests … OK / Ran: 12 … OK / Ran: 25 … OK / Ran: 10 … OK /
   Ran: 13 … OK / Ran: 8 … OK / Ran: 11 tests in: 0.87 seconds. OK`.
   (A plain `dune test -j 1 test/adabasic/` exited 0 from cache with no
   output; `--force` is the real rerun. The 11-test suite is the new one —
   run directly: `./_build/default/test/adabasic/test_qr_route_landing.exe`
   → `Ran: 11 tests in: 0.48 seconds. OK`, exit 0.)
9. Base-vs-HEAD identical-outcome check (dimension B): base tree extracted
   read-only via `git archive b85d08649` into /tmp, base binary built with
   the shared dune cache; FC00/FC01/FC03 `parse`/`check`/`format` outputs
   and exits identical base↔HEAD; `contract compile` on FC00/Port and
   FC07/Gift → **byte-identical UPLC** (19051 and 63972 bytes, exit 0 both
   sides); FC01/Claim compile probed through five CLI-parameter states —
   identical exits and diagnostics on both binaries at every step (full
   `.uplc` generation blocked by the pre-existing
   `[ABAS-A4G-FC05-ENVELOPE]` envelope constraint, identical on both
   sides).
10. Error-code novelty: `git grep -n "E2279\|E2280" b85d08649 -- src/ test/`
    → no matches (both codes are new, no collisions).

## Checks NOT run by this reviewer

- The full-repo serialized `dune test -j 1` and its failure-set comparison
  against `base-test-failures.txt` (controller runs the full suite at
  merge, per the review brief). The report's §3 account of it is therefore
  unverified here, except that its scoped-run quotation is inaccurate
  (finding 4).
- `make test-golden-uplc` / `make compile-examples` — not flagged by this
  lane's WO, and the diff's codegen-neutral argument is corroborated by my
  byte-identical base↔HEAD UPLC comparison on FC00/FC07.
