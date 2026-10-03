# R-L lane review — gap-closure W1 (cardalog `constr_redeemer` payload clause schema)

reviewer: GLM-5.3 (gap-closure w1 lane review, fresh context)

Range reviewed: `0de2afb39b6ebe75eaf2eae2b4253ea33d41fb19..HEAD` (3 commits:
`69614af7e`, `8fa7101d6`, `ac3878d22`), worktree `cabol-rl-gap01`, branch
`family/rl-gap01`.

## Verdict

**REVISE** — the lane's substance is sound and verified (real value-level
evaluation tests, green; additive-only holds; fixture pins and corpus
baselines byte-identical; ACL clean), but one fixable blocking finding and
one report inaccuracy should be addressed before merge. No fundamental flaw;
no dishonesty found — the report is notably candid (§1 route honesty), with
one material omission (finding 1) and one mechanism mis-attribution
(finding 2).

## Findings

1. **[blocking] The route's located diagnostics CLOG-E2900..E2909 never
   reach the user through the product CLI.** For a marked-but-malformed
   program, `cardalog compile` (with or without `--family-diagnostic`)
   reports the stale, unlocated bounded-auth envelope instead of the route's
   located refusal. Reproduced: `constr_redeemer(-1, N)` — the route
   computes `CLOG-E2902` at the tag literal (verified by probe: `route
   refused: CLOG-E2902: probe.clog:3:29-3:30: the constr_redeemer tag must
   be a non-negative integer literal …`), but
   `cardalog compile negtag.clog -o nt.uplc` exits 1 with
   `CLOG-LC2-E-SIGNATORY: negtag.clog:1:1-1:1: missing distinguished
   external relation 'tx_signatory(payment_key_hash::out)'` — a diagnostic
   that tells the user to fix the wrong thing. Root cause: the fall-through
   envelope in `src/cardalog/cardalog_tooling.ml:1748–1758` preserves only
   codes matching `CLOG-E27xx`/`CLOG-E28xx` (`is_family_fe`); every sibling
   typed port's refusal code is inside that whitelist
   (`src/cardalog/family_ports.ml:74` CLOG-E2759, `:106` CLOG-E2781, FC06
   CLOG-E2772 per the ADDENDUM comment at `family_ports.ml:3832–3838`), so
   this lane's E29xx range is the first to be swallowed. The report's §2
   semantics table and §3 present the located diagnostics as delivered and
   do not admit this; the tests assert them only at `build_plan` level
   (`test/cardalog/test_constr_redeemer_head.ml:61–67`). Fix is inside the
   ACL and one line: admit `"29"` in `is_family_fe` (or move the route's
   codes into the whitelisted range). Until then, every malformed use of the
   new form mis-diagnoses on the CLI.

2. **[minor] Report §2 mis-attributes the variable-tag refusal.** The
   semantics table says a non-literal tag is "refused by the checked In
   discipline (unground input) before the route". Probe against the lane's
   built libraries: `check_declarative_program` **passes**
   `claim(N) :- constr_redeemer(T, N)` ("declarative OK; marker=true") and
   the refusal comes from the route itself, located at the tag
   (`src/cardalog/constr_redeemer_head.ml:497–502`). Behavior is fail-closed
   and located either way (probe-verified), but the mechanism claim is
   wrong for the CLI-relevant declarative path; correct it in the report
   (and optionally mirror the E2902-vs-E2003 distinction the tests already
   draw for comparisons, `test_constr_redeemer_head.ml:339–368`).

3. **[minor] Body legs execute in reverse source order.**
   `post_legs` (`src/cardalog/constr_redeemer_head.ml:712–751`) threads
   `~success:acc` through `List.fold_left`, so the LAST leg in source order
   is outermost and runs first (e.g. `tx_signatory(Who),
   tx_validity_lower(L), L >= Deadline` checks validity before the signer).
   All legs are conjunctive pure guards, so accept/reject semantics are
   unchanged (the evaluation matrix would catch any real effect); only the
   priority of runtime reject messages is reversed vs source order. Note it
   or fix the fold; no semantic risk either way.

4. **[minor] Backwards comment on projection nesting.**
   `src/cardalog/constr_redeemer_head.ml:759–761` says "Field 0 wraps
   innermost, the last field outermost" — the code projects field 0 first
   (outermost in execution order: `project_fields 0 after_legs` at
   `:780`). Comment-only inaccuracy; the LD-D1 property it documents (every
   enumerated field decoded before any leg consumes a binder) holds.

5. **[minor] Two inventory refusals are unlocated.** The "unrelated
   predicate declaration" and "facts and queries" refusals use
   `default_span filename` (span 1:1) rather than the offending
   declaration's own span (`src/cardalog/constr_redeemer_head.ml:621–626`,
   `:637–639`), unlike every other refusal in the route which carries a
   real span. Fail-closed regardless; diagnostic-quality gap on those two
   paths.

6. **[note, judged acceptable] WO constraint 4's literal "must check via
   `dune exec cardalog -- check`" is not met.** `cardalog check` accepts
   only the L-C2 bounded-auth shape for *every* general-surface program
   (pre-existing CLI structure; verified: `check` on a marked program exits
   1 with a bounded-auth shape refusal, and on the pre-lock exemplar
   `FC05-vault-claim-cancel/cardalog/dispatch.clog` exits 1
   `CLOG-LC2-E-SHAPE`). The report admits this prominently (§1 "Route
   honesty") with a reasoned rejection of un-keyed fall-through, and the
   additive reading — locked fixture and corpus baselines unchanged — is
   exactly what I verified. I concur with treating this as a scoped,
   honestly-admitted limitation; the route is fully exercised through
   `parse → check_declarative_program → recognizer` and
   `cardalog compile FILE` (verified: valid marked program compiles, exit
   0, residual 192,251 B + source map 42,848 B).

## Checks run (all by me, in the worktree, serialized where dune was used)

Operational note: a controller-side `dune test -j 1 --force test/cardalog`
was running in this worktree during the review and contended the dune build
lock twice; one earlier stale lock (dead pid 21924, no dune process alive)
was removed before rerunning. Fixture/corpus/CLI checks were run against the
already-built `_build/install/default/bin` executables (no lock) — these are
the lane-HEAD binaries, since the scope test run had just rebuilt them.

- **Diff/ACL/commits/push**: `git diff --stat 0de2afb..HEAD` — 7 files:
  `src/cardalog/{constr_redeemer_head.ml,new .mli,dune,family_ports.ml}`,
  `test/cardalog/{dune,test_constr_redeemer_head.ml}`,
  `lanes/RL-REPORT.md` — all inside WO-ACL (src/cardalog/, test/cardalog/,
  report file); no ACL amendments claimed, none needed. `git log` full
  bodies: plain messages, no attribution trailers, author Moritz Angermann
  only. `git remote -v` → empty; `git branch -r --contains HEAD` → empty;
  `git tag --contains HEAD` → empty; working tree clean. Campaign ledgers,
  `corpus-idiomatic/`, `examples/corpus-idiomatic/`, `test/family/locked_fc01/`
  untouched by the diff.
- **Fixture pins (bytes)**: `shasum -a 256` on the five locked fixtures →
  `e04afa5e…` (.cabol), `3a8ae2ce…` (.pascard), `964b9604…` (.abas),
  `ad279f33…` (.karda), `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`
  (.clog) — identical to report §4; the .clog digest matches
  `test/family/locked_fc01/manifest.json:21` and the register pin at
  `sections/cardalog.md:7`.
- **Fixture pins (routes)**, via `_build/install/default/bin`:
  cabol parse → exit 1 `[CABOL-SYNTAX-ERROR] …cabol:10:36`; pascard parse →
  exit 1 `[PASC-E2001] …pascard:2:5`; adabasic parse → exit 1
  `[ABAS-E2101] …abas:2:1 TARGET requires a dotted target name`; karda
  check → exit 1 `karda syntax line 1, column 1…: unexpected character`;
  cardalog check → exit 1 `CLOG-LC2-E-PARSE: …clog:1:33-1:33: invalid
  character '['` — all byte-matching the recorded baselines.
- **Additive-only**: no grammar change exists at all — the form reuses the
  typed Datalog surface; the sole hook is `Constr_redeemer_head.try_compile`
  inserted first in `first_some` (`src/cardalog/family_ports.ml:3795–3801`),
  returning `None` unless the program both declares `constr_redeemer` and
  uses it in a rule body (`constr_redeemer_head.ml:161–168, 916–925`);
  `git grep constr_redeemer <base>` finds no cardalog program/test/example
  using the name (only an unrelated karda test-function name,
  `test/karda/test_fc05_dispatch.ml:155`). All backend fragment primitives
  used (`dispatch_redeemer_constr`, `with_redeemer_field`,
  `redeemer_field_binder`, `signer_present_bound`,
  `validity_starts_at_or_after{,_bound}`, `unit_success`, `make_scope`)
  pre-exist at base (`src/backend/residual_sc_fragment.ml` at 0de2afb).
  Corpus spot-checks (cardalog units, `examples/corpus-idiomatic/cardano-2026-08-29/`,
  read-only): CU-111 (99:47), CU-116 (121:57), CU-159 (207:47), CU-108
  (83:52), CU-146 (149:49) — all exit 1 with the exact recorded
  `CLOG-LC2-E-PARSE … invalid character '['` diagnostic at the same
  position as each unit's VERIFICATION.md.
- **Lowering semantics**: read the full 925-line implementation. Per arm:
  exact-tag `PEq` + exact-arity list check
  (`residual_sc_fragment.ml:1604–1612` + `validate_exact_list`), next arm on
  mismatch, terminal reject when no arm matches; non-Constr redeemer dies in
  `PUnConstrData` (fail-closed, exercised by
  `test_non_constr_redeemer_fails`); every enumerated field — ignored ones
  included — is projected and decoded (`project_fields`,
  `constr_redeemer_head.ml:762–780`), matching the LD-D1 claim; field
  binders are derived from the exact projection site so legs reference bound
  names (`:700–711` vs `residual_sc_fragment.ml:3164,3249` — the
  same-site derivation is what the second commit's "route hardening" fixed).
  `validate_semantics = false` matches every sibling cardalog route
  (11 occurrences, all false) — not a lane weakening. No existing test file
  modified; test diffs are pure additions.
- **Lane tests (run by me)**:
  `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/cardalog` → exit 0
  (full language scope, quiet on success); direct suite run
  `dune exec -j 1 test/cardalog/test_constr_redeemer_head.exe` →
  `....................` / `Ran: 20 tests in: 0.24 seconds.` / `OK`. The 20
  tests are genuine value-level evaluations (compile →
  `Eval_reference.evaluate_validator_with_data` on concrete Constr redeemers
  over `Sc_fixture.to_script_context_data`, accept/reject asserted at/around
  bounds), plus located-diagnostic tests (E2900/E2902/E2904/E2906/E2909 with
  line/column asserts, checker E2002/E2003, parse-level arity conflict at
  3:13) and the unmarked-program regression through
  `Family_ports.try_compile` — this is the test shape COMMON-LAWS §"Value-level
  tests" demands.
- **Checker/CLI probes**: standalone ocamlfind program linked against the
  worktree's built `cabol.cardalog` — variable tag: `declarative OK;
  marker=true` then `route refused: CLOG-E2902 … 3:29-3:30`; legitimate
  marked program: `plan OK, entry=claim clauses=1`. CLI:
  `cardalog compile marked.clog -o marked.uplc --source-map` → exit 0
  (residual + map); `cardalog check marked.clog` → exit 1 (bounded-auth
  envelope; the report's §1 admission is accurate); bare `_` twice in one
  pattern → located `CLOG-E2011` at 4:39 (pre-existing anonymous-variable
  law; named `_Memo` ignores are the sanctioned spelling, as the register
  proposal documents); FC05 exemplar `dispatch.clog` check → exit 1
  `CLOG-LC2-E-SHAPE`, matching the report.
- **Not re-verified by me** (reported by the author with a base-commit
  reproduction method; the controller runs the full serialized suite at
  merge): the full-repo `dune test -j 1` exit-1 with the 7 out-of-ACL
  failing suites, the `make test-golden-uplc` single `always_accept` golden
  failure, and the `make compile-examples` 161-✗ mass. The lane-relevant
  portion of those claims (zero failures in `test/cardalog`) I did verify.

## Report honesty judgement

The report is present, complete (all seven mandated sections, in order) and
substantially honest: §1's "Route honesty" admits the `cardalog check`
non-reachability up front with evidence I reproduced; §6 admits five further
limitations (tag binding pattern-only, two field schema terms only, minimal
body language, pre-existing breakage, rejected alternatives); §5 narrows
rather than over-claims the GAP-class retirement. One material omission
(finding 1: the CLI envelope swallows the route's located diagnostics — the
§2/§3 located-diagnostics story is not what a CLI user sees) and one
mechanism error (finding 2). Neither is concealment of broken semantics;
both are addressable in a short revise round, which is what REVISE is for.
