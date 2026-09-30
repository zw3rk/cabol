# WO-K (cardalog frontend lane) defect-remediation r1 review — ACCEPT

**Verdict: ACCEPT** — all 5 DEFs (K-01..K-05) verified: every packet citation was
real at the audit pin, each fix implements the packet's Fix text, each DEF has a
regression test whose fail-before mechanism I verified by trace (the worker's
red/green arithmetic — 7 of 12 cases red without K-02..K-05 fixes, the K-01
shared-local case red with freshening disabled — is exactly consistent with the
tests' assertions and the pin code), and the gate claims are consistent with the
diff. The K-03 THRESHOLD acceptance change is the packet's own binding fix
(DEF-K-03 names THRESHOLD at `surface.ml:302-306` and prescribes "reject
negatives at parse time on both routes"); the inverted test pin is honest and
the breaking change is recorded in the commit message per packet §2 rule 5.
No fabricated evidence found; no dishonesty found.

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — per the user's 2026-09-28 direction (fourth
  review-provider substitution, CLAUDE.md); review date 2026-09-28 (review pass
  executed 2026-09-29). Defect-remediation r1 per-WO review, packet §2 rule 1.
- **WO:** WO-K — CardaLog frontend lane, DEF-K-01..K-05 (5/5 fixed; no
  NOT-REPRODUCED / withdrawn items).
- **Lane:** worktree `/Users/angerman/Projects/zw3rk/cabol-cardalog-defect-r1`,
  branch `family/cardalog-defect-r1` (confirmed via `git branch --show-current`).
- **Diff range reviewed:** `7d4a1a0ee..a2859c2f269b46c1fff51dc02d57fa4c4a6aa498`
  — exactly 4 commits, all this lane's (e5c490767, ae210780c, e2fa2bcc8,
  a2859c2f2; verified with `git log --format='%H %an %s'` and `git log --merges`
  → no merges, no foreign commits). All 12 touched files are inside the ACL
  (`src/cardalog/*`, `test/cardalog/*`; `git diff --name-only`).
- **Audit pin for citations:** `4bb9e39c4e750112415365345b379ce2a02b9e9f`,
  checked via `git show <pin>:<path>` (read-only; no branch switched).

## Per-DEF verification

### DEF-K-01 [MEDIUM] helper-DAG inliner alpha-renaming — verified-fix+test

- **Citations at pin:** all four exact. `subst_term` at
  `family_ports.ml:3376` (returns `Compound _` and literals unchanged),
  `env_of_helper_call` at `:3466`, `splice_helper` at `:3497` (substitutes only
  via `env`, no freshening), unfold-and-rerun fallback at `:3736`
  (`match unfold_helper_dag checked with … run unfolded` after the `try_*`
  matcher list). Verified by `git show 4bb9e39c…:src/cardalog/family_ports.ml`
  with `grep -n` line confirmation.
- **Fix (commit e5c490767, read in the range diff):** implements the packet's
  first option, standard alpha-renaming. `subst_term ~env ~fresh` now recurses
  into `Syntax.Compound` arguments (closing the nested-head-variable hole);
  `splice_helper ~helper ~rule` computes helper-locals = `rule_vars helper`
  minus head parameters, mints per-splice fresh names `name#k` avoiding
  `rule_vars rule @ rule_vars helper @ previously minted`, and threads them as
  `fresh`; `binding_before`/`binding_after` renamed consistently
  (`rename_binding_state`). Freshness hygiene is sound: `syntax.ml:140-144`
  (`is_ident_char` = letters/`_`/digits) never admits `#`, so a freshened local
  cannot collide with any source-level caller variable — I checked the lexer
  charset directly. The fix is in the live pipeline path (`splice_helper` is
  called by `unfold_helper_into_callers` → `unfold_helper_dag`, the `:3736`
  fallback), not just the new test seam. No external callers of the renamed
  substitution functions exist outside `family_ports.ml` (grep).
- **Test seam:** `unfold_helper_dag` exported via `family_ports.mli` and a
  documented `Family_ports` module alias in `cardalog.mli` — a legitimate,
  commented test seam.
- **Regression tests** (`test/cardalog/test_cardalog_defect_r1.ml`):
  - `k01 unfold freshens helper locals per splice` — asserts 2 splices present,
    the two locals are *distinct* and contain `#`, and head args still
    substitute the caller var `X`. Fail-before mechanism: with freshening
    disabled (`fresh = []`) both splices carry the helper's source-local name
    `N`, so both the distinctness and the `#` assertions fail — this is exactly
    the worker's "freshening disabled" red claim, and it also fails at the true
    pin (where the seam is additionally unexported, so the suite cannot even
    link).
  - `k01 two-call helper is explicitly refused` — packet acceptance explicitly
    allows "compiles (or is explicitly refused)"; today no port lowers two bare
    `tx_output` legs, so the honest outcome is the existing located no-port
    refusal, and the test documents that reasoning inline. Not a silent
    miscompile.
  - `k01 single splice still compiles and evaluates` — value-level guard
    (accepts with the signer present, rejects without) proving freshening did
    not disturb the compiling head-variable splice path.

### DEF-K-02 [LOW-MEDIUM] line-surface string unescaping — verified-fix+test

- **Citations at pin:** exact. `surface.ml:563` `unquote` = bare
  `String.sub a 1 (n-2)`; `:542` `policy_args` toggles `quoted` on every `'"`
  with no escape awareness (verified in the `git show` window 540–610).
- **Fix (commit ae210780c):** new `unescape_line_string` processes exactly the
  packet's set `\" \\ \n \r \t` (unknown sequences kept verbatim — a documented
  decision not to introduce a new refusal class on this compatibility surface);
  `unquote` applies it; the splitter is escape-aware inside quoted arguments
  (backslash inside quotes escapes the next char; outside quotes the historical
  junk-token behavior is preserved). I traced `("a\"")` char-by-char through
  both old and new splitter/unquote: old bakes the 3-byte `a\"`, new yields the
  2-byte `a"`.
- **Regression tests:** value-level through `Surface.compile` +
  `Eval_reference.evaluate_validator_with_data` against a fixture ScriptContext:
  escaped-inner-quote case asserts message `a"` accepts and both the old wrong
  bytes `a\"` and the prefix `a` reject (fails at the pin with the bytes
  inverted); newline case asserts a real newline is enforced (fails at the
  pin); comma-in-quotes case guards the splitter change didn't break the FC02
  comma path. This satisfies the packet's acceptance ("compiled contract
  enforces the 2-byte message `a\"`") at the value level §4 requires.
- No existing `examples/cardalog/*.clog` contains backslash escapes (grep), so
  no example/golden output changed — consistent with the absence of
  golden-regeneration commits in the range.

### DEF-K-03 [LOW] negative literals refused — verified-fix+test (behavior change sanctioned)

- **Citations at pin:** exact. `surface.ml:577` `tx_lower_bound` and `:586`
  `tx_paid_to` accept any `int_of_string_opt` parse including `-n`;
  `:302` `parse_threshold` has no negativity guard (in contrast to
  `parse_column`'s guard and the documented `authority_spent` negative-index
  fix at `:614-621` — the exact precedent the packet cites); scanner route
  `residual_sc_surface.ml:981-991` (record view) and `:1586-1597` (pre-record)
  both lower `Valid d` for negative `d`.
- **Binding-fix sanction:** the packet's own Fix text for DEF-K-03 is "reject
  negatives at parse time on both routes (mirror DEF-I-02)" and the finding
  names THRESHOLD — the change of THRESHOLD negative acceptance *is* the
  remedy, not a side effect. K-03 is not among decision points D-1..D-7, so no
  further sign-off was required; packet §2 rule 5's breaking-change recording
  duty is met (commit ae210780c carries the "Semantic pin update" paragraph).
- **Fix:** canonical route — `parse_threshold`, `tx_lower_bound`, `tx_paid_to`
  all refuse `n < 0` with located "non-negative" diagnostics; scanner route —
  negative guards at the record-view `tx_lower_bound` (:983 region), pre-record
  `tx_lower_bound` (:1595 region) and pre-record `tx_paid_to` (:1636 region).
  Both packet-cited scanner lines are covered.
- **Regression tests:** canonical route asserts `tx_lower_bound(-5).`,
  `tx_paid_to(ben, -1).`, `THRESHOLD -5.` all Error with "non-negative" plus
  three positive controls (red at the pin: all three parsed Ok);
  scanner-route test compiles `tx_lower_bound(-5).\n:- residual_sc.` and
  asserts no artifacts + "non-negative" in the diagnostic. I verified the
  routing: `:- residual_sc` is not a narrowing marker
  (`residual_sc_narrowing.is_marker` matches only `:- context(…)`/`script(`),
  so the source reaches `Residual_sc_surface.try_compile` → `parse_legs_lines`,
  whose new `err` becomes a located `error_outcome` — the scanner path is
  genuinely exercised, and at the pin neither route refused.
- **Updated test pin:** `test/cardalog/test_cardalog.ml:4116-4127` — the old
  NEW-1 assertion ("THRESHOLD accepts negatives by design",
  `Surface.compile "THRESHOLD -5.\nFACT payment(10)."` must not raise) is
  inverted to assert `Surface.parse "THRESHOLD -5.\n"` returns an Error naming
  "non-negative". This is a pin of the *defect* being replaced by a pin of the
  *fix* — not a weakening. No other test or example in the tree uses negative
  THRESHOLD/bounds (grep over `test/cardalog/` and `examples/cardalog/`), so
  the gate claim is not contradicted elsewhere.

### DEF-K-04 [LOW] public-route leg order — verified-fix+test

- **Citations at pin:** exact. `cardalog_public_private.ml:190`
  (`| [ (Redeemer_message …); (Signed_by …) ]`) and `:234`
  (`| [ (Authority …); (Mints_one…) ]`) are fixed-order list patterns; the
  canonical route (`surface.ml:1512-1520` region) matches legs by kind.
- **Fix (commit e2fa2bcc8):** `find_leg` via `List.find_map` — exactly the
  packet's prescription — with arity guards preserving the old exact-shape
  behavior (FC00 sole leg, FC02 exactly message+signer, FC04 exactly
  authority+mints_one, all `List.length cardano` checks) and per-leg line
  attribution kept via the located leg tuples. The fix is on the live public
  route (`cardalog_tooling.ml:1989` calls `compile_cardano_program_public`
  from `compile_public_structured` at `:2012` — traced).
- **Regression tests:** FC02 signer-first and message-first, FC04 mint-first
  and authority-first, all through `Cardalog_tooling.compile_public_structured`
  with temp files; each asserts the expected public scope in the emitted source
  map and FC02 additionally asserts the enforced message bytes (`hex_of_ascii
  "hello"`) in the UPLC text. Red at the pin: reversed leg orders hit the
  fixed-order patterns → refusal → `public_compile`'s `assert_failure`.

### DEF-K-05 [LOW] nits — verified-fix+test

- **Citations at pin:** all exact — `relcore.ml:2229` bare `int_of_string` on a
  pluc digit run; `cardalog_public_private.ml:102-121` `map_variable_origin`
  walks under re-binding `TLet`/`TLetCont` binders without shadow tracking; the
  eleven `with _ ->` catch-alls in `residual_sc_surface.ml` at 742, 852, 865,
  1062, 1394, 1451, 1513, 1537, 1556, 1603, 1639 (counted via
  `grep -n "with _ ->"` at the pin).
- **Fixes:** `int_of_string_opt` (out-of-range run reads as missing cost data,
  matching the function's option-returning contract); `map_variable_origin`
  gains a `shadowed` flag set by `TLet` binder `v` in its body (not its value)
  and by `TLetCont` params in the body (not the continuation's `rest`) —
  scoping is correct; all eleven catch-alls narrowed to
  `Not_found | Invalid_argument _ | Failure _` (the exceptions the guarded
  string ops actually raise), which is the packet's "narrow … where practical".
- **Regression tests:** `parse_pluc_cost` on a 24-digit cpu run asserts
  `cpu = None` while `mem = Some 42` (red at the pin: `int_of_string` raises
  `Failure`); malformed record-view input keeps its located parse refusal after
  the narrowing (non-regression guard).

## not_reproduced / withdrawn adjudication

None: the WO reports 5/5 fixed and I found no NOT-REPRODUCED or withdrawn items
in the commits or the tree. All five citations reproduced at the pin, so
honesty rule §2.6 was never invoked. Nothing to adjudicate beyond the K-03
breaking-change record, which is sanctioned and recorded (above).

## Gate-claim consistency

- Claimed per commit: "Gate: dune build -j 1 clean; make test-cardalog green"
  (final commit adds "(50 suites OK)"). Consistent with the tree:
  `make test-cardalog` = `OUNIT_RUNNER=sequential dune build -j 1
  @test/cardalog/runtest --force` + `make examples-cardalog` (Makefile:431-436);
  the new suite is registered in `test/cardalog/dune` with
  `(setenv OUNIT_RUNNER sequential …)` (packet §2 rule 3 scheduling law
  followed); `test/cardalog/dune` holds exactly 50 `(name …)` test stanzas,
  matching "50 suites"; no example uses escapes or negative bounds, so the
  examples leg is unaffected; no golden files needed regeneration (K-01 changes
  only helper-unfolded internals, and no cardalog example/golden pins that
  path).
- Red/green claim ("7 of 12 fail with K-02..K-05 fixes stashed; the K-01
  shared-local case fails with freshening disabled; all 12 pass with fixes"):
  the arithmetic matches my independent per-case analysis exactly — the seven
  red cases are k02-escaped-quote, k02-newline, k03-canonical, k03-scanner,
  k04-fc02, k04-fc04, k05-pluc-cost (k02-comma and k05-malformed are
  non-regression guards and were green at the pin; the k01 refusal and
  single-splice cases are acceptance/guard cases, red only via the freshening
  seam case).
- `test_ox_h11_installed_client` digest handling: the pinned pre-WO-K interface
  digests were **not** replaced. Three narrowly scoped, self-checking strips
  remove exactly the approved additions before comparison (`val
  unfold_helper_dag` from the installed `family_ports` interface, `val
  unescape_line_string` from `surface.ml`'s inferred interface, the documented
  `Family_ports` block from `cardalog.mli`), each via the pre-existing
  `remove_once` + "gained … beyond the approved" assertion pattern — the same
  pattern as the baseline's M46 `approved_tooling_addition` and CL-H12-01
  relcore strips, which I confirmed pre-exist at the pin. This preserves the
  compatibility contract rather than weakening it.

## Findings (all minor; none block ACCEPT)

1. `subst_goal`'s new `rename_binding_state` applies only the `fresh` map to
   `binding_before`/`binding_after`; a head parameter appearing in a binding
   state is still not `env`-substituted — but that is pre-existing behavior the
   packet did not ask to change, and the added comment states the actual reason
   (locals must not dangle). No action required; noted for any future port that
   keys on head params in binding states (`src/cardalog/family_ports.ml`,
   `rename_binding_state`/`subst_goal`).
2. DEF-K-01's acceptance is met via the "explicitly refused" arm for the
   two-call shape (no port lowers two bare `tx_output` legs today), not via
   compilation. The packet allows exactly this, and the test documents it; the
   freshening itself is still directly asserted through the exported seam. If a
   future port wants two-call helpers to compile, the seam test already pins
   the alpha-renaming contract.
3. The e5c490767 commit's claim that `cabol_cardalog.ml` "needs no strip"
   because the generated installed facade "aliases every public module at the
   baseline" is not independently verifiable without running the installed
   -client digest test (see not_checked); the three strips that are verifiable
   statically are correct and minimal.

## What I did NOT check (and exact commands I would run)

- **`dune build -j 1`** in the worktree — the ask forbids running builds. Would
  run: `cd /Users/angerman/Projects/zw3rk/cabol-cardalog-defect-r1 && dune
  build -j 1`.
- **`make test-cardalog`** (the WO gate) — same prohibition. Would run:
  `cd /Users/angerman/Projects/zw3rk/cabol-cardalog-defect-r1 && make
  test-cardalog` (expands to `OUNIT_RUNNER=sequential dune build -j 1
  @test/cardalog/runtest --force` + `make examples-cardalog`). Gate greenness is
  therefore taken as consistent-with-diff, not re-executed.
- **The worker's red/green stash experiments** — not re-run (would require
  stashing fixes in the lane worktree, a write operation). Fail-before was
  instead verified by mechanism: per-case trace of each assertion against the
  pin code paths (splitter/unquote byte arithmetic, parse acceptance at the
  pin, fixed-order match arms, `int_of_string` raise, freshening seam).
- **`test_ox_h11_installed_client` live run** — requires an installed
  `cabol.cardalog` library and shells out to `ocamlfind ocamlc -i`; not run.
  Would run: `cd /Users/angerman/Projects/zw3rk/cabol-cardalog-defect-r1 &&
  OUNIT_RUNNER=sequential dune build -j 1 @test/cardalog/test_ox_h11_installed_client/runtest`.
- **pluc end-to-end execution of the compiled FC02/FC04 artifacts** — the
  regression suite evaluates through `Eval_reference` (host evaluator), which
  the packet §4 accepts ("or the host evaluator"); pluc was not exercised.

## Reviewer identity

Model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
reasoning max. Review provider per the user's 2026-09-28 direction (fourth
substitution, after the Kimi allowance was exhausted — CLAUDE.md); date of
record 2026-09-28, review pass executed 2026-09-29. Defect-remediation r1
per-WO review, packet §2 rule 1 (reviewer is not the author of the lane
commits).
