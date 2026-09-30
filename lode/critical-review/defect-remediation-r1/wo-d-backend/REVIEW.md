# WO-D (backend) defect-remediation r1 review — ACCEPT

**Verdict: ACCEPT** — all four DEFs verified: every packet citation is real at the
audit pin, each fix implements the packet's Fix text, each fix ships a regression
test whose fail-before mechanism is sound (D-01/D-02: `assert_failure` on the
silent-acceptance `Ok` path; D-04: guard asserted via `assert_raises`, with the
pre-fix divergence statically evident and the hang-not-fail caveat honestly
recorded in the commit message), and the gate claims are consistent with the
diff. Two non-blocking findings are recorded below (a residual doc inconsistency
the packet itself miscited, and the fact that the "full runtest failures are all
pre-existing" claim has no recorded evidence in the repository — it is plausible
and consistent with the diff's blast radius, but unverifiable from the tree).

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md);
  date 2026-09-28; defect-remediation r1 per-WO review (packet §2 rule 1).
- **WO:** WO-D (backend) — DEF-D-01..D-04 (4 fixed, 0 not-reproduced, 0
  withdrawn), substrate, main checkout.
- **Diff range reviewed:** `39b708eb6..457b9f6eb`, scoped to
  `src/ test/ scripts/ examples/ Makefile` excluding `examples/corpus-idiomatic/`.
- **Audit pin for citations:** `4bb9e39c4e750112415365345b379ce2a02b9e9f`.
- **Method:** read-only. Citations checked via
  `git show 4bb9e39c4e750112415365345b379ce2a02b9e9f:<path>`; fixes and tests
  read via `git show`/`git diff` in the range and in the working tree (verified
  no later commit touched the WO-D paths: `git log --oneline 457b9f6eb..HEAD --
  src/backend/ test/backend/ src/cps/cps_ast.ml` is empty). No builds, no test
  runs, no dune, no make; no writes outside this dossier.

## WO commits in scope (2)

```
227dac33c fix(backend): DEF-D-03 chooseData and Bool-Data comment corrections
457b9f6eb fix(backend): DEF-D-01/D-02/D-04 fragment binder-name hygiene
```

The third commit in the range, `722d56eba` (midnight MZK-O shape inventory,
touching `src/midnight/` + `test/test_midnight.ml`), is a non-WO interleaved
commit — out of scope per the review brief, not a finding.

Scope discipline verified: `git diff 39b708eb6..457b9f6eb --stat -- src/ test/
scripts/ examples/ Makefile ':!examples/corpus-idiomatic'` yields, besides the
out-of-scope midnight files, exactly the WO-D files (`src/backend/eval_reference.ml`,
`src/backend/residual_line_dsl.mli`, `src/backend/residual_sc_fragment.ml`,
`src/backend/residual_sc_fragment.mli`, `src/backend/residual_sc_pred.ml`,
`src/cps/cps_ast.ml`, `test/backend/dune`,
`test/backend/reg_D4_tails_to_guard.ml`, `test/backend/test_residual_sc_fragment.ml`)
— no stray source edits, no scripts/Makefile changes, no golden changes.

## Per-DEF verification

### DEF-D-01 [LOW, latent] dispatch_redeemer_int skips reserve_term_names — VERIFIED (fix + test)

- **Citation real at pin.** `git show 4bb9e39c:src/backend/residual_sc_fragment.ml`
  lines 3279–3336 are exactly `dispatch_redeemer_int`'s builder setup;
  line 3320 is `Hashtbl.add reserved context_var ();` — the only reservation;
  line 410 is `reserve_term_names reserved success.body;` — the normal builder
  reserving every name in its downstream. All three packet anchors match.
- **Mechanism confirmed from the pin source.** `fresh` (pin :356–362) checks
  only `Hashtbl.mem b.reserved name`, then `add_evidence` (pin :336–341) checks
  only `b.used`. In `dispatch_redeemer_int`, `used` holds only branch evidence
  names, site stable names, and branch generated names — a branch-body **free**
  variable is in neither table, so a dispatcher binder minted onto that name
  compiles with a silent capture. The defect is real as described.
- **Fix implements the packet text.** Packet Fix: "reserve both branch bodies'
  names before the `fresh_dispatch` calls." Commit 457b9f6eb adds
  `reserve_term_names reserved first_branch.body;` /
  `reserve_term_names reserved second_branch.body;`
  (src/backend/residual_sc_fragment.ml:3368-3369) immediately after the
  `context_var` reservation and before the builder record and `fresh_dispatch`
  calls — exactly the builder's own downstream treatment (mirrors :410).
  `reserve_term_names` (pin :252–278) collects binders **and** free `TVar`
  references (`TVar name -> Hashtbl.replace`), so free branch-body names are
  covered; it uses `Hashtbl.replace`, so the pre-existing `context_var` entry
  cannot cause a false duplicate.
- **Regression test read; fail-before mechanism assessed as sound.**
  `test_dispatch_reserves_branch_body_names`
  (test/backend/test_residual_sc_fragment.ml:1606-1641) plants
  `deadline_var:<trap>` into a branch built by `validity_starts_after_bound`,
  whose `deadline_term:(fun sp -> v sp deadline_var)` (src/backend/
  residual_sc_fragment.ml:5035) emits the trap as a free `TVar`. The trap
  string is constructed with the test's `encoded_name` (:206–212), which I
  compared byte-for-byte against the library's `encode_name` (:226–233) —
  identical hex encoding — and it names the exact first dispatcher binder:
  role `"redeemer_context_unconstr_k"`, index 0, on the projection site
  (the first `fresh_dispatch` call, src/backend/residual_sc_fragment.ml:3389,
  was `fresh_dispatch ~role:"redeemer_context_unconstr_k" projection_site`
  at the pin :3339). Pre-fix the build returns `Ok` and the test hits
  `assert_failure "dispatcher generated a binder that captures a branch-body
  name"` — a genuine red; post-fix it asserts error code
  `A4G-E-DUPLICATE-NAME` (pin :306–309). The test is registered in the suite.

### DEF-D-02 [LOW, latent] ad-hoc generated names bypass reservation — VERIFIED (fix + tests)

- **Citations real at pin.** `:1851–1863` is `project_mint` with `"%s_m%d"`
  derived step binders (`mint_k`/`mint_data` suffixed, pin :1855–1856, plus the
  `last = …_m1` reference at :1860); `:2215–2226` is `tails_to` with `"%s_s%d"`
  (pin :2221–2222). Both match the packet.
- **Fix implements the packet's stronger option.** Packet Fix offered "route
  derived names through the builder's used/reserved tables, or document the
  invariant"; the worker routed them. New `claim_generated`
  (src/backend/residual_sc_fragment.ml:380-398) refuses a name already in
  `b.used`/`b.reserved` via `duplicate_name` (A4G-E-DUPLICATE-NAME), else adds
  it to both tables so later `fresh`/`fresh_private` allocations avoid it
  (`private_name_taken` checks both tables, pin :280–281). `minting_exactly_one_token`
  claims `<mint_k>_m<N>`/`<mint_data>_m<N>` for N = `P.TxInfo.mint`(=4,
  src/common/plutus_v3.ml:25) down to 1 (:1875-1880) — exactly the index range
  the `tails` walk derives (walk starts at `P.TxInfo.mint`, stops at 0, derives
  at each index ≥ 1). `tails_to` now takes the builder and claims
  `<k>_s<N>`/`<var>_s<N>` for N in 1..count−1 (:2252-2270) — exactly what its
  walk derives. Coverage is complete: no other derived-name sites exist in the
  mint walk (verified by reading the full `project_mint` at pin and post-fix).
- **No emitted-artifact delta (claim consistent with the diff).** Binder
  strings are still produced by `Cps_builder.letcont` with explicit names;
  `fresh`/`binder_name` mint `a4g_*` names as a pure function of
  scope/site/role/index (no table-driven renaming), and `fresh_private`'s
  candidate scan only changes outcome if a candidate equals a newly claimed
  derived name — which would itself have been a capture. The WO commits contain
  no golden changes, consistent with "No golden delta". (The ~60 modified
  golden files in the working tree have mtime Sep 28 02:38 — before the WO-D
  commits at 18:09 — and are not part of this WO; not a WO-D contradiction.)
- **Regression tests read; fail-before mechanisms sound.**
  `test_mint_claims_derived_names` (:1643-1673) and
  `test_datum_deadline_claims_derived_names` (:1675-1700) plant the exact
  derived binder strings — `<mint_data binder>_m1` and `<at7_k binder>_s1` —
  as free `TVar`s in the downstream (builder :410 reserves downstream body
  names, so the trap is in `reserved`; the claims then collide). I verified the
  trap strings against the actual mint roles: `minting_exactly_one_token` mints
  via `n role index = fresh b ~role:("mint1_" ^ role) ~index site`
  (:1724, `mint_data = n "mint_data" 0` at :1750) and
  `validity_lower_at_least_datum_deadline` via
  `n role = fresh b ~role:("datum_deadline_" ^ role) ~index:0 site` (:4740,
  `at7_k = n "at7_k"` at :4786). Both tests assert the error code and
  `assert_failure` on `Ok` — pre-fix (claims absent) they fail via the
  `assert_failure` arms. Both registered in the suite.
- **Refactor equivalence checked.** The `tails_valid_range` hoist in
  `validity_lower_at_least_datum_deadline` (:4813-4821) binds exactly the term
  that was previously inline and splices it in the same position — the emitted
  CPS term is structurally identical (single-use let-binding of a pure
  construction), and the "tails count is P.TxInfo.valid_range, not a raw 7"
  comment is preserved.

### DEF-D-03 [LOW] documentation corrections — VERIFIED (fix; one residual note)

All five sub-items, citations first checked at the pin:

1. `eval_reference.ml:136-139` — pin shows exactly the wrong comment
   ("chooseData takes the scrutinee plus SIX branch thunks … 7 arguments
   total"). Rewritten at both sites (arity table :136-143 and the reducer NOTE
   :854-860) to: on-chain builtin = scrutinee + FIVE branches (constr, map,
   list, int, bytestring), arity 6; the 7-arg shape is the in-tree emission
   convention (extra unreachable string branch). Factually correct: PlutusTx
   `Data` has five constructors so `chooseData` is arity 6, and this repo's own
   codegen enforces the 7-arg convention (`src/uplc/codegen_textual.ml:376`
   "PChooseData expects exactly 7 arguments (data + 6 branches)"). ✓
2. `cps_ast.ml:55` — pin line is `| PChooseData (* … (6 branches) *)`;
   rewritten to distinguish the in-tree 6-branch-thunk CPS shape from the
   5-branch on-chain builtin. ✓ (Residual note on `uplc_ast.ml:132` — finding 1
   below.)
3. Bool-Data comments — pin `residual_sc_fragment.ml:4539` and
   `residual_sc_pred.ml:118` both read `Closure = True (Constr 0 []) | False
   (Constr 1 [])` (inverted). Both corrected to `False (Constr 0 []) | True
   (Constr 1 [])`. The code was and is correct: both sites test
   `PEq [closure_tag; i 1]` → closed/True (`residual_sc_fragment.ml:4623-4627`,
   `residual_sc_pred.ml:182-186`), i.e. tag 1 = True — the corrected comments
   now match the code and the PlutusTx Bool↔Data convention. ✓
4. `residual_sc_fragment.mli:238-246` — the detached
   `dispatch_redeemer_int` doc block (pin: sitting between
   `validity_lower_at_least_datum_deadline` and the `{1 Binding a field…}`
   section header) moved to sit directly above `val dispatch_redeemer_int`
   (now at :546 — the packet's own number). Text unchanged. ✓
5. `residual_line_dsl.mli:113` — pin references `[Leg_mint] /
   [Leg_authority]`; `Leg_authority` confirmed not to exist in `leg_class`
   (pin :86–94 lists Leg_signer/valid/paid/count/mint/redeemer/always_accept/
   datum_deadline/datum_bound). Reference removed. ✓

Commit 227dac33c is comment/doc-only (no behavior delta — diff confirms only
comment and doc-block moves in 6 files).

### DEF-D-04 [LOW] tails_to diverges for count <= 0 — VERIFIED (fix + test)

- **Citation real at pin.** `:2226` is `walk from_var (count - 1)`; with
  `count <= 0` the walk's `index` starts ≤ −1 and the recursive step
  (`walk step (index - 1)` at :2223) never reaches the `index = 0` leaf —
  divergence is statically evident from the pin source. "Unreachable today":
  confirmed — `tails_to` is module-internal (absent from the `.mli`) with a
  sole caller passing `P.TxInfo.valid_range` = 7
  (src/backend/residual_sc_fragment.ml:4817;
  src/common/plutus_v3.ml:28).
- **Fix implements the packet text verbatim.** Packet Fix:
  `if count < 1 then invalid_arg "tails_to"` — present at
  src/backend/residual_sc_fragment.ml:2253.
- **Regression test read; fail-before honestly justified.**
  `test/backend/reg_D4_tails_to_guard.ml` asserts
  `Invalid_argument "tails_to"` for count 0 and −3 (`assert_raises`), plus a
  positive leg: count = 1 still builds the single `k`-binding step
  (unwrapped binder list `["k"]`). The test compiles a copy of
  `residual_sc_fragment.ml` via a dune rule that reproduces the backend
  library's own `Purpose_gate_names` injection (compared against
  `src/backend/dune`'s per_module preprocess — same injection) plus module
  aliases; I verified the copy's environment resolves: the only real-code
  sibling-module references are `Cps_builder`, `Purpose_gate`,
  `Purpose_gate_names` (all provided), with `Cps_ast` via `open Cabol_cps`;
  the `Residual_sc_pred`/`Backend_input` mentions are inside comments, and
  `purpose_gate_names.ml` is self-contained. Pre-fix, the count ≤ 0 legs hang
  rather than fail — the commit message says so explicitly and reports the
  fail-before evidence as a bounded run (timeout kill after 20 s; post-fix
  returns instantly). The bounded-run demonstration itself is not recorded in
  the tree (see not_checked), but the divergence it demonstrates is a static
  property of the pre-fix code, which I verified by reading it.

## not_reproduced / withdrawn items

None — the WO reports all four DEFs fixed; nothing was marked not-reproduced
or withdrawn, so there is nothing to adjudicate.

## Gate-claim consistency

- **Claimed:** the three trap tests fail-before/pass-after with
  A4G-E-DUPLICATE-NAME; reg_D4's pre-fix divergence demonstrated by a bounded
  run; no golden delta; comment-only DEF-D-03. **Versus the diff:** consistent.
  The trap tests' `assert_failure`-on-`Ok` arms make the red state mechanical;
  the claimed error code exists in the code path the fixes add; the commits
  touch no golden files and no emitted-term construction; DEF-D-03's diff is
  comments/doc-blocks only.
- **Claimed (per the worker's report, relayed in the review brief): full
  `dune runtest` failures are all pre-existing.** This is the one claim whose
  evidence I could not find in the repository: no runtest log, no failure
  enumeration, no base-vs-fixed comparison is committed anywhere (commit
  messages are silent on it), and the worker's lane report is not a tree
  artifact. What I could verify, and did: (a) the WO-D diff's blast radius is
  limited to `src/backend/residual_sc_fragment.ml` (sole behavioral file), five
  comment-only files, and `test/backend` additions — no other package's tests
  can be affected by this diff, so failures outside backend are necessarily
  not introduced by this WO; (b) the tree demonstrably carries known
  pre-existing failures in this period (lode/MIDNIGHT_NEXT.md:295 "the
  pre-existing group-22 lifecycle test timed…", :346 "1 INCONCLUSIVE
  (group-26…)"); (c) for the backend package itself, the changes only add
  table bookkeeping that errors solely on name-shape collisions that would
  otherwise be captures (analyzed above), so a new backend failure would
  require a collision among existing in-tree callers, which reading the
  call sites does not produce. Plausible and consistent — but the claim as
  stated is unverifiable from the tree, and the supporting log should have
  been recorded. Recorded as finding 2; not ACCEPT-blocking because nothing
  contradicts it and the worker reported failures honestly rather than
  claiming a green suite.

## Findings

1. **[LOW, doc residual — packet miscitation]** Packet DEF-D-03 asserts
   `src/uplc/uplc_ast.ml:132` "(says 5 — correct)". At the pin the line
   actually reads `| ChooseData (* ∀a. Data -> a -> a -> a -> a -> a -> a *)`
   — 7 arrow-split components = Data + **6** branch a's = the 7-arg in-tree
   shape (verified: `git show 4bb9e39c:src/uplc/uplc_ast.ml | sed -n '132p' |
   tr … split on "->"` → 7 components). The worker left it untouched —
   reasonable, since the packet implied it needed no change — but after the
   D-03 corrections this is now the only chooseData arity comment that does
   not distinguish the in-tree 7-arg convention from the on-chain arity-6
   builtin. One-line follow-up annotation suggested; the packet's own
   parenthetical was factually wrong about the pin content, so this is not a
   worker error.
2. **[process/evidence]** The "full runtest failures are all pre-existing"
   report has no recorded evidence in the repository (no log, no failure
   list, no base comparison; commit messages silent). Adjudication above:
   plausible and consistent with the diff's blast radius and the documented
   pre-existing midnight failures, but unverifiable as stated. A future WO
   should commit or quote its failure enumeration.
3. **[note]** reg_D4's compile-a-copy harness is sound by reading (module
   environment verified complete), but it duplicates ~6.3k lines of library
   source into a test target; any future edit to `residual_sc_fragment.ml`
   that adds a sibling-module reference will break reg_D4's build. Acceptable
   for an internal invariant; worth knowing.

## What I did NOT check

- Any build or test execution — `dune build -j 1`, `dune runtest`, and
  `make test-*` are prohibited for this review (workers ran the gates). The
  commands I would run to close the open items:
  `dune build -j 1 && dune runtest test/backend` (the three trap tests +
  reg_D4 legs), and a full `dune runtest` at both `39b708eb6` and `457b9f6eb`
  to diff the failure sets and settle the pre-existing-failures claim.
- The worker's bounded 20-second-timeout divergence demonstration for reg_D4
  (no artifact in the tree); I verified the divergence statically from the
  pin source instead.
- Actual red-state execution of the three trap tests at base (requires a
  build); assessed analytically via the `assert_failure`-on-`Ok` arms and the
  verified trap-string/mint-role match.
- The ~60 uncommitted working-tree golden modifications (mtime Sep 28 02:38,
  pre-WO-D) — out of WO-D scope, unattributable from here.

## Reviewer identity

GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
reasoning max — review provider per the user's 2026-09-28 direction (fourth
substitution) after the Kimi allowance was exhausted; recorded per packet
§2 rule 1. Date 2026-09-28. Defect-remediation r1 per-WO review of WO-D.
