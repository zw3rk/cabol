# R-L lane review — cardalog redeemer-payload clause schema (`constr_redeemer`)

reviewer: GLM-5.3 (gap-closure w1 lane review, fresh context)

Range reviewed: `0de2afb39b6ebe75eaf2eae2b4253ea33d41fb19..HEAD` on
`family/rl-gap01` (worktree `/Users/angerman/Projects/zw3rk/cabol-rl-gap01`),
the lane's three commits `69614af7e`, `8fa7101d6`, `ac3878d22`.

**Dispatch disclosure.** A concurrent review dispatch committed a dossier at
this exact path (`c6e116491`, ~17:18 today) while my review was in flight;
this file replaces it (its text remains in history at `c6e116491`). I
independently re-ran and confirmed its two substantive findings (my
findings 2 and 3 below, with my own command evidence), and I supersede its
"zero failures in `test/cardalog` … I did verify" note: that claim rested
on a cached `dune test` run; a forced run against a current `@install`
tree fails (finding 1). Its operational note about a "controller-side
dune test --force" contending the build lock was my own forced run, not a
controller process.

## Verdict: REVISE

The lane's substance is verified good: genuinely additive-only (no grammar
edits at all; a marker-gated recognizer; no pre-existing program changes
route), a real fail-closed lowering onto pre-existing backend fragments,
20 genuine value-level tests (compile → evaluate the residual against
concrete ScriptContext data), byte-identical fixture pins and corpus
baselines, clean ACL, and a substantially honest report. Two blocking but
narrow, in-ACL findings force a round: an existing cardalog suite breaks
in any fully-built tree (and the report's green-suite claim is false
there), and the route's located diagnostics never surface on the default
`cardalog compile` route. Neither is a fundamental flaw; both are
one-round fixes.

## Findings

1. **[blocking] The lane breaks `test/cardalog/test_ox_h11_installed_client.ml`
   in any tree where `@install` is current; the report's §3 "zero failures
   in `test/cardalog`" is false for a fully-built tree.** Adding
   `constr_redeemer_head` to the PUBLIC module set of `cabol.cardalog`
   (`src/cardalog/dune` modules list) puts
   `cabol_cardalog__Constr_redeemer_head.cmi` into
   `_build/install/default/lib/cabol/cardalog/` (verified present: 42 CMIs
   installed vs the suite's pinned `baseline_public_cmis` of 41 —
   `test/cardalog/test_ox_h11_installed_client.ml:181` ff.), so the exact
   pinned inventory assertion fails. Evidence, both directions run by me:
   - HEAD: `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force
     test/cardalog` → exit 1, 50 suites OK, exactly one FAILED —
     `ox-h11-installed-client:1:exact public API delta … "complete public
     CardaLog CMI inventory" not equal`.
   - Base `0de2afb39` (fresh `/tmp` worktree, `nix develop -c dune build
     -j 1 @install`, then the same suite) → `Ran: 2 tests … OK`.
   Fix is inside the ACL: record the new interface in the suite's
   sanctioned baseline/approved-delta tables (its own evolution mechanism,
   e.g. `approved_tooling_addition` / `baseline_interfaces` /
   `baseline_public_cmis`), or make the module private with a test seam so
   the public inventory is unchanged. The author's full-suite run was green
   only because `_build/install` was stale at that moment — the exact
   partially-built-tree masking mode the author itself documented for
   pascard (`pc03-installed-api`, report §3) but did not re-check for
   cardalog. I read this as an oversight of a known failure mode (the
   author demonstrably reports adjacent, more damning facts elsewhere),
   not concealment — hence REVISE, not REJECT.

2. **[blocking] The route's located diagnostics CLOG-E2900..E2909 never
   reach the user through the default `cardalog compile` route.** For a
   marked-but-malformed program, the fall-through envelope replaces the
   route's located refusal with the stale, unlocated bounded-auth message.
   Verified by me, both directions, on `claim(N) :-
   constr_redeemer(-1, N).` (route computes `CLOG-E2902` at the tag):
   - `cardalog compile /tmp/rl_negtag.clog -o … --source-map` → exit 1,
     `CLOG-LC2-E-SIGNATORY: …:1:1-1:1: missing distinguished external
     relation 'tx_signatory(payment_key_hash::out)'` — points the user at
     the wrong fix.
   - `cardalog compile --source … --family-diagnostic …` → exit 2,
     `{"code":"CLOG-E2902","span":{"line_start":3,"column_start":29,
     "line_end":3,"column_end":31}}` — the real diagnostic.
   Root cause: `is_family_fe` at `src/cardalog/cardalog_tooling.ml:1748-1756`
   whitelists only `CLOG-E27xx`/`CLOG-E28xx` in the bounded-auth →
   surface fall-through; this route's E29xx range is the first outside it
   and is swallowed. Every sibling typed port's refusal code is inside the
   whitelist (`family_ports.ml:74` E2759, `:106` E2781, FC06 E2772). Fix is
   in-ACL and one line (admit `"29"`, or move the route's codes into the
   whitelisted range). The WO's definition-of-done (c) demands located
   diagnostics, and the lane's tests assert them only at `build_plan`
   level (`test/cardalog/test_constr_redeemer_head.ml:61-67`) — no
   CLI-level diagnostic test exists.

3. **[minor] Report §2 mis-attributes the variable-tag refusal.** The
   semantics table says a non-literal tag is "refused by the checked In
   discipline (unground input) before the route". Verified by me: the
   declarative checker PASSES `claim(N) :- constr_redeemer(T, N).` — the
   `--source --family-diagnostic` profile surfaces the ROUTE's
   `CLOG-E2902` at 3:29-3:30 (`constr_redeemer_head.ml:497-502`), which is
   only reachable if `check_declarative_program` accepted the program.
   Behavior is fail-closed and located either way; the mechanism claim in
   the report is wrong for the CLI-relevant declarative path — correct it.

4. **[minor] Body legs execute in reverse source order; projection
   comment backwards.** `post_legs`
   (`src/cardalog/constr_redeemer_head.ml:712-751`) threads `~success:acc`
   through `List.fold_left`, so the LAST leg is outermost and runs first
   (e.g. `tx_signatory(Who), tx_validity_lower(L), L >= Deadline` checks
   validity before the signer); and the comment at `:758-761` says "Field
   0 wraps innermost, the last field outermost" while the code projects
   field 0 first (outermost, `project_fields 0 after_legs` at `:780`). All
   legs are conjunctive pure guards and every field is decoded before any
   leg consumes a binder, so accept/reject semantics are unchanged (the
   evaluation matrix would catch a real effect); only runtime
   reject-message priority is reversed. Note or fix; no semantic risk.

5. **[minor] Two inventory refusals are unlocated.** The "unrelated
   predicate declaration" and "facts and queries" refusals use
   `default_span filename` (1:1) instead of the offending statement's span
   (`src/cardalog/constr_redeemer_head.ml:621-626`, `:637-639`), unlike
   every other refusal in the route. Fail-closed regardless;
   diagnostic-quality gap.

6. **[minor] Duplicate-tag diagnostic locates the first occurrence.**
   `build_plan`'s duplicate-tag check
   (`src/cardalog/constr_redeemer_head.ml:597-607`) reports at the FIRST
   clause carrying the duplicated tag; the second occurrence is the more
   actionable location.

7. **[minor] REGISTER PROPOSAL paste block is malformed markdown.** The
   ` ```markdown ` fence opened at `RL-REPORT.md:252` cannot nest the
   inner ` ```prolog ` at `:261` (CommonMark does not nest fences); the
   bare ` ``` ` at `:267` closes the outer block, so the DON'T
   counter-example (`:274-284`) escapes the verbatim paste region. Given
   the campaign's prior "nested-backtick syntax fix" gate, reshape (e.g. a
   4-backtick outer fence) so the controller can paste verbatim.

8. **[minor] Bytes-field-as-validity-deadline diagnostic is generic.**
   `L >= Who` with `Who` a `payment_key_hash` field falls through
   `validity_leg_error`'s named-unbound branch
   (`src/cardalog/constr_redeemer_head.ml:311-333`) to the generic shape
   message. Cosmetic.

9. **[note — judged acceptable] WO constraint 4's literal "forms must check
   via `dune exec cardalog -- check`" is not met; honestly reported.** I
   verified the underlying claim: `check` accepts only the L-C2
   bounded-auth shape for every general-surface program (code:
   `cmd_bounded_auth "check"` → `prepare_bounded_auth_structured`,
   `src/cardalog/cardalog_main.ml:824-830`,
   `src/cardalog/cardalog_tooling.ml:1231`; no Family_ports engagement);
   `cardalog check` refuses the marked program and the pre-lock exemplar
   `FC05-vault-claim-cancel/cardalog/dispatch.clog` identically at base and
   HEAD (exit 1 `CLOG-LC2-E-SHAPE`, both run by me). The parenthetical
   that matters — locked fixture and corpus baselines unchanged — holds
   (checks below). The report's §1 admission is accurate; the compile
   route claim is also accurate for VALID programs: plain
   `cardalog compile FILE -o … --source-map` on a valid marked program
   exits 0 (verified, residual 362,897 B + map), via
   `compile_bounded_auth_structured`'s surface fall-through.

## Checks run (all by me, in this worktree; dune serialized per host-load law)

- **Scope/law:** `git log --format=fuller 0de2afb..HEAD` → 3 commits, plain
  messages, no attribution trailers, author = configured identity only.
  `git remote -v` → empty; `git branch -r --contains HEAD` → empty — no
  push. `git diff --stat` → exactly 7 files, all inside WO-ACL
  (`src/cardalog/`, `test/cardalog/`, the report path); campaign ledgers,
  `corpus-idiomatic/`, `examples/corpus-idiomatic/`,
  `test/family/locked_fc01/`, `flake.nix` untouched. No ACL amendments
  needed and the report carries none; the worktree's `WO-RL.md` is
  byte-identical to the controller-side integration-branch copy
  (`git show integration/…:…/WO-RL.md | diff -` → identical), so no
  mid-lane ruling exists to reconcile.
- **Lane tests:** `DUNE_CACHE=enabled direnv exec . dune exec -j 1
  test/cardalog/test_constr_redeemer_head.exe` → `....................`
  `Ran: 20 tests in 0.26 seconds. OK`. `DUNE_CACHE=enabled direnv exec .
  dune test -j 1 test/cardalog` (cached) → exit 0; forced (see finding 1)
  → exit 1 with exactly the ox-h11 failure (50 OK / 1 FAILED). The tests
  are genuine value-level evaluations (compile →
  `Eval_reference.evaluate_validator_with_data` on concrete Constr
  redeemers over `Sc_fixture.to_script_context_data`, accept/reject at and
  around bounds), located-diagnostic tests with line/column asserts
  (E2900/E2902/E2904/E2906/E2909, checker E2002 at 3:32 and scheduled
  E2003 at 5:64, parse arity conflict at 3:13), artifact/source-map
  discipline, and the unmarked-program regression through
  `Family_ports.try_compile`. Test diff purely additive — nothing weakened.
- **Existing-suite base comparison (finding 1):** `/tmp` worktree at
  `0de2afb39`, `nix develop -c dune build -j 1 @install` then
  `dune exec -j 1 test/cardalog/test_ox_h11_installed_client.exe` →
  `Ran: 2 tests in 4.09 seconds. OK`; same suite at HEAD → FAILED (details
  in finding 1). Worktree removed after the check.
- **Fixture pin check (run myself at HEAD):** `shasum -a 256` on the five
  locked fixtures → `e04afa5e…` .cabol, `3a8ae2ce…` .pascard, `964b9604…`
  .abas, `ad279f33…` .karda,
  `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` .clog
  — identical to the report and to `test/family/locked_fc01/manifest.json`
  and the migration-ledger pin. Route rejections all reproduce exactly:
  `cabol parse` exit 1 `[CABOL-SYNTAX-ERROR] …:10:36`; `pascard parse`
  exit 1 `[PASC-E2001] …:2:5`; `adabasic parse` exit 1 `[ABAS-E2101] …:2:1
  TARGET requires a dotted target name`; `karda check` exit 1
  `unexpected character` at 1:1; `cardalog check` exit 1 `CLOG-LC2-E-PARSE:
  …:1:33-1:33: invalid character '['` — the recorded HARNESS.md baseline
  (`HARNESS.md:74`).
- **Corpus spot-checks (route behavior unchanged):** `cardalog check` at
  HEAD on five cardalog corpus units vs each unit's `VERIFICATION.md` —
  all exit 1 `CLOG-LC2-E-PARSE … invalid character '['` at exactly the
  recorded positions: CU-111 `99:47`, CU-108 `83:52`, CU-146 `149:49`,
  CU-116 `121:57`, CU-026 `109:59`.
- **Additive-only analysis:** no grammar/parser file touched at all; the
  sole hook is `Constr_redeemer_head.try_compile` first in
  `first_some` (`src/cardalog/family_ports.ml:3794-3801`), returning
  `None` without the marker (declaration + rule-body use,
  `constr_redeemer_head.ml:159-168, 916-925`). `git grep constr_redeemer`
  at base finds no cardalog program/test/example using the name (only an
  unrelated karda test-function name). All backend fragments used
  (`dispatch_redeemer_constr`, `with_redeemer_field`,
  `redeemer_field_binder`, `signer_present_bound`,
  `validity_starts_at_or_after{,_bound}`, `unit_success`, `make_scope`)
  pre-exist at base in `src/backend/residual_sc_fragment.ml` — no backend
  file touched. Field binders derive from the same projection site the
  projection passes to `with_redeemer_field` (`:700-711` vs
  `residual_sc_fragment.ml:3164,3239-3249`), so no dangling CPS variable.
  `validate_semantics = false` in the route's backend config matches all
  nine sibling cardalog routes — not a weakening.
- **Lowering semantics (full read + runtime):** per dispatch arm, exact-tag
  `PEq` plus exact-arity list check
  (`residual_sc_fragment.ml:1604-1612`, `validate_exact_list`), next arm on
  mismatch, terminal reject when no arm matches; non-Constr redeemer dies
  in `PUnConstrData` (fail-closed; exercised by
  `test_non_constr_redeemer_fails`); every enumerated field, ignored ones
  included, is projected and decoded (LD-D1 holds). Tag mismatch = next
  clause (CLG-03) verified at runtime by `test_multi_clause_dispatch`.
- **CLI probes (findings 2, 3, 9):** negative-tag program — plain compile
  exit 1 `CLOG-LC2-E-SIGNATORY` envelope vs profile exit 2 located
  `CLOG-E2902` at 3:29-31; variable-tag program — profile exit 2 located
  `CLOG-E2902` at 3:29-30 (so the declarative checker passed it); valid
  marked two-clause program — plain `compile … -o … --source-map` exit 0
  (residual 362,897 B + map) and `compile --source … --family-diagnostic`
  exit 0 (residual 362,896 B + map 74,881 B); my own CLG-07 typo
  (`_RefundAt` ignored, `RefundAt` compared) → located
  `{"code":"CLOG-E2909","span":{"line_start":6,"column_start":97,…}}`
  through the profile route; `cardalog check` on marked program and on the
  FC05 exemplar → exit 1 `CLOG-LC2-E-SHAPE`, identical at base and HEAD.
- **Not run by me:** the whole-repo `dune test -j 1` (the controller runs
  the serialized full suite at merge; I ran the full cardalog scope), and
  `make test-golden-uplc` / `make compile-examples` — the author's
  base-comparison claims for those gates were not independently verified.

## Report honesty judgement

The report is present, complete (all seven mandated sections in order) and
substantially honest: §1's route honesty is accurate everywhere I probed it
and admits the `check` non-reachability up front; §4 pins are exact; §5
narrows rather than over-claims the GAP-class retirement; §6 admits the
tag-pattern-only, two-field-kinds, and minimal-body-language limitations —
all of which match the code I read. Two defects: the §3 "zero failures in
`test/cardalog`" claim is false in a fully-built tree (finding 1), and the
§2 located-diagnostics story does not match what the default compile CLI
delivers (finding 2). Neither is concealment of broken semantics; both are
exactly what a revise round is for.

## Disposition

REVISE. Blocking: findings 1 and 2 (both one-round, in-ACL: baseline the
new public interface or privatize the module; admit `"29"` in
`is_family_fe`; correct the report's §3 claim and §2 mechanism note).
Minor: findings 3-8 cheaply land in the same round. Everything else —
additive-only, fixture pins, corpus baselines, lowering semantics,
value-level tests, ACL/commit/push law — verified clean and ready to merge
after the round.
