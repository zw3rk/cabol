# T-P lane review — gap-closure W2 (pascard validity upper bound + strict fences)

reviewer: GLM-5.3 (gap-closure w2 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-tp-gap01`, branch
`family/tp-gap01`, range `ac04a625e..HEAD` (3 commits: `a64129cbf`
implementation, `dcebcaffd` tests, `a6d1b2dca` report). Reviewed
2026-10-04 against `work-orders/COMMON-LAWS.md` and `work-orders/WO-T-P.md`
(worktree copy verified byte-identical to the integration-branch copy —
`git show integration/corpus-idiomatic-translation-20260917:...WO-T-P.md |
diff - <worktree copy>` → WO-IDENTICAL; no mid-lane amendment exists).

## Verdict

**ACCEPT** — merge as-is. All four review dimensions pass with evidence
below; the findings list contains only minor, non-blocking observations.
The author's report is honest: every limitation I could find in the diff
is disclosed in it (composition posture §6.1, PC-03 pin §6.2, PAS-15
deviation §6.3, menhir shells §6.6, environment inversion §6.7), and every
claim I spot-verified held exactly.

## Findings

1. **minor** — TP-REPORT.md §3 wording "flagship-envelope:5 and
   threshold-v2:15 fail byte-identically at base" is slightly stronger
   than what a scratch base run shows: in my base extraction
   (`git archive ac04a625e` → /tmp) `threshold-v2` additionally fails
   cases :16/:17/:18 with `v2 CLI test could not find source root
   (dune-project + .git)` — an artifact of a `.git`-less scratch tree,
   i.e. exactly the environment-sensitivity class the report itself
   discloses for `pascard-installed-elements-client` (§3, §6.7). The
   claim about the *named* failures holds (case :15 fails at base and on
   the branch with the same assert,
   `test/pascard/test_threshold_v2.ml:896-897`; flagship with the same
   "re-pin deliberately" message). No honesty problem; recorded for
   precision only.
2. **minor** — `src/pascard/validity_upper.ml:594-616`
   (`check_program`) re-derives the purpose/placement/datum checks that
   `compile_program` (`:507-529`) also performs, rather than sharing one
   function; the two copies must be kept in sync by hand. Same shape as
   the V-P route it mirrors; no behavioral divergence observed (both
   gate identical diagnostic lists for the tested cases).
3. **minor (observation, no action)** — in a flat body a `V2_accept`
   preceding a fence is dropped by the fence chain
   (`src/pascard/validity_upper.ml:390-397` filters `V2_require` only),
   so a fence after an accept is still enforced. Require-after-accept is
   dead code on this surface and the forms are new (no compatibility
   surface); the conservative reading (enforce everything) is the safe
   one. Not a defect.
4. **minor** — WO §Definition-of-done says "REGISTER PROPOSAL amends the
   PAS-15 register rows you close"; the register's PAS-15 is the
   never-write gap list (`sections/pascard.md:347`), so the WO reference
   is a typo. The lane amends PAS-10 (`sections/pascard.md:249`,
   "Deadlines and validity intervals") and PAS-16 (`:396`, "Pinned
   helper mappings") and discloses the deviation (report §6.3). Verified
   accurate against the register; the proposal's strict `valid_before`
   mapping matches PAS-16's existing pin ("`valid_before(t)` is the
   mirror image on the effective upper bound: `< t`").

No blocking findings. No hidden limitations found: every gap I could
construct from the diff (no composition with legacy/value legs, no
shell-3/4 spellings, PC-03 digest break, redeemer operands refused) is
disclosed in the report with the same scope the code shows.

## Checks run (with output tails)

All commands run in the lane worktree, serialized per the host-load law
(`-j 1`, `DUNE_CACHE=enabled`, `direnv exec .`).

### A. Law compliance

- **Diff surface** — `git diff --name-only ac04a625e..HEAD`: exactly 17
  files, all inside the ACL (`src/pascard/` ×13, `test/pascard/` ×2,
  `lanes/TP-REPORT.md`). No ledger, corpus, locked-fixture, or flake
  path touched; no ACL amendments claimed and none needed. The only
  deletions in the whole diff are 2 lines in `canonical_v2.ml` — the
  `check_typed`/`compile_typed` definition lines, renamed to
  `*_without_fences` and re-wrapped by new functions with identical
  exposed signatures (`canonical_v2.mli:15,43` unchanged in the diff).
- **Fixture pins** — `shasum -a 256
  test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  → `e04afa5e…379e3c / 3a8ae2ce…36196 / 964b9604…f49d9 /
  ad279f33…b6153 / a806be07…2ff5`, identical to the report's §4
  before/after record.
- **Route rejections** — all five COMMON-LAWS commands exit 1 with the
  recorded baseline first diagnostics: cabol `[CABOL-SYNTAX-ERROR]
  …:10:36`; pascard `…pascard:2:5: error: [PASC-E2001] syntax error near
  unexpected token…`; adabasic `…abas:2:1: [ABAS-E2101] TARGET requires
  a dotted target name`; karda `karda syntax line 1, column 1…:
  unexpected character`; cardalog `CLOG-LC2-E-PARSE: …clog:1:33-1:33:
  invalid character '['`.
- **Attribution / push** — `git log --format='%B' ac04a625e..HEAD |
  grep -in 'co-authored|generated-by|assisted-by|signed-off'` → no
  match; `git branch -vv` shows `family/tp-gap01` with no upstream and
  `for-each-ref refs/remotes` contains no tp-gap01 ref (not pushed).
- **Report present** — `lanes/TP-REPORT.md` (385 lines) with all seven
  COMMON-LAWS sections in order plus REGISTER PROPOSAL.

### B. Additive-only

- **No pre-existing meaning** — `git grep -c -i -E
  'endsbefore|endsatorbefore' ac04a625e -- src test` → no matches
  (exit 1): both spellings are new surface, nothing was renamed.
- **Corpus spot-checks** (lane binary, controller corpus read-only;
  baselines from each unit's VERIFICATION.md `## pascard` section) —
  CU-013 exit 0 `name: CardanoFoundationTemplateDecentralize`; CU-045
  exit 0 `name: MinswapStableswap`; CU-111 exit 0 `name:
  OpshinExampleSimpleScript`; CU-116 exit 0 `name:
  MuesliswapOnChainTokenVerification`; CU-146 exit 0 `name:
  PlutusAppsUseCasePingPong` — five for five, exits and diagnostics
  identical to the recorded baselines.
- **Shell-3 isolation** (the disclosed menhir-route limit) — the real
  CU-032 shell-3 artifact parses clean under the lane binary (exit 0,
  `name: CardanoFoundationTemplateSimpleWallet`); the same file with one
  `require Context.Validity.EndsBefore(5000);` spliced after `begin`
  rejects located: `/tmp/cu032-fence.pascard:46:10: error: [PASC-E2001]
  syntax error near unexpected token…` exit 1. Previously-rejected stays
  rejected on the unextended route.
- **No test reductions** — the test diff is one new file
  (`test/pascard/test_tp_validity_upper.ml`, 560 lines) plus a new dune
  stanza (`test/pascard/dune` +12, additions only). No existing test
  file is modified.

### C. Implementation correctness

- **Walk vs the Plutus V3 ABI** — every constant the new walk uses is
  the real one in `src/common/plutus_v3.ml`: `TxInfo.valid_range = 7`
  (:28), `Interval.constr_tag = 0 / upper_bound_idx = 1` (:116-118),
  `Bound.constr_tag = 0 / extended_idx = 0 / closure_idx = 1` (:120-123),
  `Extended.finite_tag = 1 / finite_value_idx = 0` (:126-130),
  `ScriptInfo.spending_tag = 1 / Spending.maybe_datum_idx = 1` (:63,72),
  `Maybe.just_tag = 0 / just_value_idx = 0` (:136-139).
- **Mirror claim** — `validity_upper.ml:252-355` reproduces the backend
  `validity_starts_core` walk (`src/backend/residual_sc_fragment.ml:4580+`)
  on the upper side: same exact-two-field arity law (tails×2 then
  `PNullList`, `validity_upper.ml:332-353` vs backend `arity_tail1/tail2/
  exact`), same tag-equality-before-projection (`expect_constr`,
  `value_predicates.ml:137-143`), same closure-tag-1-is-closed read, and
  the mirror effective endpoint: open upper → `t-1` via `PSub`
  (`validity_upper.ml:284-288`) where the backend lower walk uses `t+1`
  via `PAdd`. Consistent with kernel `src/kernel/interval.ml:49-54`
  (`upper_closed → t <= u`, open → `t < u` ⇒ effective endpoint u-1 on
  integer ms).
- **Fail-closed corners** — non-Finite Extended (PosInf tag 2, NegInf
  tag 0) take the `reject` branch (`validity_upper.ml:303-317`: `TIf
  (finite, decode, reject)`), i.e. the fence is FALSE — no wall-clock,
  no sentinel; wrong Interval/Bound tags reject via `expect_constr`;
  excess interval fields reject at the null check; short lists error the
  builtin (`PTailList`/`PHeadList` on empty); non-integer POSIXTime
  errors `PUnIData`; a Nothing spending datum rejects at the prologue
  (`:483-487`). Verified behaviorally by the suite (below).
- **Strictness** — `EndsBefore` lowers `PLt [eff; bound]`,
  `EndsAtOrBefore` `PLte` (`:261-264`), matching the WO constraint and
  PAS-16's pinned strict `valid_before`.
- **Routing/additivity of the compiler** — the fence scan runs before
  the V-P scan in both entry points (`canonical_v2.ml` new
  `check_typed`/`compile_typed`); fence-free programs fall through to
  `check_typed_without_fences`/`compile_typed_without_fences`, whose
  bodies are the pre-lane functions verbatim. Other predicate matches
  gained only total-match arms (`v2_teaching.ml:82-86`,
  `v2_teaching_core.ml:233-239`, `value_predicates.ml:1237-1241`,
  `datum_bound_core.ml:29-30`) and are unreachable for fence programs.
- **Resolve layer** — the new arms call the family's existing
  `expect_int_operand` (`surface_resolve.ml:1363`) and
  `validate_int_operand` (`:1556`) with the family's PASC-P5-E009 law;
  no new or weakened validation was written.

### D. Test quality (run by me)

- **Focused suite** — `DUNE_CACHE=enabled direnv exec . dune exec -j 1
  test/pascard/test_tp_validity_upper.exe` →
  `Ran: 11 tests in: 0.48 seconds. OK` (exit 0).
- **Language scope** — `DUNE_CACHE=enabled direnv exec . dune test -j 1
  ./test/pascard --force` → exit 1; **58 suites, 55 OK, 3 FAILED**:
  `flagship-envelope:5`, `threshold-v2:15`,
  `pascard-pc03-installed-api:0` — exactly the report's §3 disclosure,
  same failing cases, same messages ("FC01 pretty ceiling status changed
  (re-pin deliberately)…", "FC03 FC03-v2: pretty finite envelope",
  "Cabol_pascard__Lower CMI digest must match PC-03").
- **Base-commit verification** (independent; `git archive ac04a625e` →
  /tmp scratch, direnv allowed, same three executables serialized):
  `test_flagship_envelope` exit 1 (case :5 fails — pre-existing),
  `test_threshold_v2` exit 1 (case :15 fails — pre-existing; extra
  :16/:17/:18 failures are the scratch tree's missing `.git`, see
  finding 1), `test_pc03_installed_api` exit 0 (`OK: Cases: 3 Skip: 3`)
  — i.e. the PC-03 failure is genuinely this lane's installed-interface
  consequence (pascore.mli/surface_ast.mli gained constructors), and the
  controller-owned re-pin precedent exists: controller commit
  `e09c16cdf` "gap-closure(w1): deliberate PC-03 re-pin for the merged
  pascard interfaces (R-P directive)".
- **Value-level, not smoke** — the suite compiles through the public
  `Canonical_v2.compile_source` and evaluates via
  `Eval_reference.evaluate_validator_with_data` on real ScriptContext
  fixtures with the interval surgically replaced
  (`test/pascard/test_tp_validity_upper.ml:76-135`), asserting
  accept/reject outcomes per tick: closed-5000 t-1/t/t+1 under both
  spellings (`:189-225`), open-5000 effective-endpoint shift (`:234-258`),
  PosInf at 5000 and 10^12 plus NegInf (`:268-288`), datum-bound expiry
  (`:297-320`), composite ordering (`:326-341`), residual markers +
  residual-mode + source map v3 (`:347-369`), eight located-diagnostic
  cases with line assertions (`:431-461`), and additivity (legacy
  StartsAtOrAfter + the FC05 vault program, `:511-531`). This satisfies
  the WO definition of done (a)–(d) with real semantics, and the
  report's non-vacuity claim (the suite caught two real walk bugs
  mid-lane) is corroborated by the `dcebcaffd` commit message fixing
  exactly those two defects.

## Posture notes for the controller (not findings)

- Merge requires the usual PC-03 re-pin (same as W1's `e09c16cdf`) for
  the extended `pascore.mli`/`surface_ast.mli` CMI digests.
- The REGISTER PROPOSAL (PAS-10 amendment + PAS-16 third bullet) is
  verbatim-ready and consistent with the register's existing pins; the
  controller owns applying it.
