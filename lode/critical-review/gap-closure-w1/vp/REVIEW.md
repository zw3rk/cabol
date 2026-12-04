# V-P lane review — gap-closure W1 (pascard value/token predicates)

reviewer: GLM-5.3 (gap-closure w1 lane review, fresh context)

Worktree `cabol-vp-gap01`, branch `family/vp-gap01` (local, no upstream),
range `0de2afb39b6ebe75eaf2eae2b4253ea33d41fb19..HEAD` = 3 commits
(`546713ee0`, `575133ff8`, `89ce904e9`), 15 files, +2947/−19.

## Verdict: REVISE

One blocking finding (declared-purpose silently ignored on the value route,
contradicting the report's own semantics table) plus three minor findings.
The core lowering is sound and genuinely value-tested; the law checks
(ACL, fixture pins, additivity, corpus spot-checks, no-push, no trailers,
no weakened tests) all pass, and every admitted limitation in the report
checked out as true — including the three pre-existing suite failures,
which I reproduced at the base commit myself.

## Findings

### F-1 (blocking) — a declared non-Spending purpose is silently ignored on the value route

`Value_predicates.compile_program`/`check_program` never read
`program.P.purpose`: `purpose_diagnostics`
(`src/pascard/value_predicates.ml:1256-1265`) inspects only the caller-passed
`~purpose` (default `None` from the CLI), and the gate is hardcoded to
Spending (`src/pascard/value_predicates.ml:1357-1364`). The parser accepts
all six purposes on shell 2 (`src/pascard/surface_bridge.ml:772-797`), so a
file declaring `purpose minting` with a value predicate checks clean and
compiles into a **Spending-gated** residual with zero diagnostics — while
the same declaration with a legacy predicate routes to the teaching route
and honors the declared purpose (`src/pascard/canonical_v2.ml:1488-1494`),
and the canonical fragment route refuses non-Spending with PASC-P5-E013
under the repo's source-wins convention
(`src/pascard/canonical_v2.ml:1515-1541`;
`src/pascard/product_compile.ml:170-183`, DEF-H-07).

Probe evidence (run this review, CLI from the lane worktree):

- `/tmp/vp-probe-minting.pascard` (shell 2, `purpose minting`,
  `MintsAssetAtLeast(policyA, tokenA, 1)`) → `pascard check` = `ok: …`,
  exit 0; `pascard compile -o` → exit 0, 12898-byte residual (only a
  BE-UPLC-STRUCT-W nesting warning). The emitted validator rejects every
  minting ScriptContext at run time (S-02 Spending gate) — an unusable
  validator with no compile-time signal.
- Control `/tmp/vp-ctrl-minting.pascard` (`purpose minting` + `SignedBy`)
  → also `ok`, but routes to teaching (declared purpose honored there).

This contradicts the report's semantics table
(`lode/language-family/gap-closure-2026-10-03/lanes/VP-REPORT.md:64-66`:
"a non-Spending purpose refuses located"). Fix is localized: the value route
should compute the effective purpose from `program.P.purpose` first (as
`admit_canonical_typed` does) and refuse non-Spending located (PASC-P5-E013)
or route to teaching; add the located-diagnostic test for it. This is the
silent-swallow class the fail-closed law forbids, not a style nit.

### F-2 (minor) — symbol-level duplicate Value entries are not rejected; first match wins

The report and the module header claim duplicate matching entries reject,
mirroring the backend mint walk ("a second entry for our own policy is
rejected rather than merged", `src/backend/residual_sc_fragment.mli:140-143`;
claim at `src/pascard/value_predicates.ml:28-31` and VP-REPORT.md:84-86).
The implementation rejects duplicates only **within one token map**
(`src/pascard/value_predicates.ml:248`); at the symbol level, `enter_inner`
always exits through `done_k`
(`src/pascard/value_predicates.ml:302-311`), abandoning the outer loop, so a
second cs-identical map entry is never examined and the first entry's
quantity is returned (e.g. mint `[(cs,{(tn,5)}), (cs,{(tn,7)})]` with bound 5
accepts instead of rejecting). Only reachable with hand-forged Value Data
(ledger-legal Values have unique map keys), and never merges quantities, so
no unsoundness for real transactions — but the documented law overstates.
Align the walk (continue scanning after a cs match and reject a second
cs+tn hit) or narrow the documented claim.

### F-3 (minor) — no negative guard on datum-driven bounds of the two existence legs

`guard_non_negative` is applied on `AssetPaidToAtLeast`
(`src/pascard/value_predicates.ml:849-851`), `MintsAssetAtLeast` (:943) and
`SpendsAssetAtLeast` (:983-985), but not in `output_existence_leg`
(:773-814), used by `OutputPaysAssetAtLeast` and `OutputPaysLovelaceAtLeast`.
A live negative datum `n` makes `bound ≤ have` trivially true, degrading the
guard to "party receives some output" instead of rejecting (negative literal
bounds do refuse at resolve, `src/pascard/surface_resolve.ml:1594-1641`,
PASC-P5-E009). Asymmetric with the sum legs and not documented; the report's
operand-policy bullet ("bounds ≤ 0 reject only via the negative-bound
guard", VP-REPORT.md:78-80) reads as if a guard exists on every leg. Add the
guard or document the asymmetry.

### F-4 (minor) — new spellings exist only on shells 1/2; shells 3/4 (era/menhir route) reject them

The era route has per-predicate grammar productions
(`src/pascard/parser.mly:2749-2767` for `ValuePaidToAtLeast` et al.); the
lane did not add productions for the five new forms, so PAS-17 shell-3/4
artifacts keep rejecting them. Additive (a previously rejected program stays
rejected), and honestly recorded with reasons in VP-REPORT.md §6.6
(:236-244). Recording for the controller: W1 corpus rows pinned to shells
3/4 cannot use these predicates; confirm no such row needs them (the
mission's exemplars and the corpus campaign's translate-to shells are 1/2,
so I judge this in-scope, but it is the controller's call).

## Checks run (this review, all in the lane worktree unless noted)

1. **ACL / diff surface** — `git diff --name-only 0de2afb39..HEAD`: 13 ×
   `src/pascard/`, 2 × `test/pascard/`, 1 × lane report. All inside WO-ACL
   (`src/pascard/`, `test/pascard/`, report path). No `corpus-idiomatic/`,
   no `examples/corpus-idiomatic/`, no `test/family/locked_fc01/`, no
   `flake.nix`, no campaign ledgers. No ACL amendments claimed or needed.
   PASS.
2. **Commits / push** — `git log --format="%h %B"` over the range: three
   plain messages, no `Co-authored-by:`/`Generated-by:`/attribution
   trailers. `git branch -vv`: `family/vp-gap01` has no upstream (local
   only); no tags. PASS.
3. **Build** — `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
   PASS.
4. **Fixture pin check (COMMON-LAWS)** —
   `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`:
   `e04afa5e…`, `3a8ae2ce…`, `964b9604…`, `ad279f33…`, `a806be07…` — all
   five identical to the report's recorded values. Route exits: `cabol
   parse`=1, `pascard parse`=1 (`:2:5: error: [PASC-E2001] syntax error
   near unexpected token …` — the recorded baseline diagnostic), `adabasic
   parse`=1, `karda check`=1, `cardalog check`=1. PASS.
5. **Additivity / corpus spot-checks** — parsed 5 pre-existing pascard
   corpus artifacts (read-only) with the worktree binary; all exit 0
   matching each unit's VERIFICATION.md baseline: CU-001, CU-005, CU-010,
   CU-019 (diagnostic `params: [Context] / body: [require; require;
   accept]` reproduced exactly), CU-023. Grammar diff is five new
   exact-lowercase-match arms in `v2_context_requirement`
   (`surface_bridge.ml:248-316`) + additive AST/pascore constructors; no
   existing arm, keyword, or field position changed. PASS.
6. **Lane tests** — focused suite
   `dune exec -j 1 test/pascard/test_vp_value_predicates.exe` → `Ran: 9
   tests in: 0.75 seconds. OK` exit 0. Full language scope
   `DUNE_CACHE=enabled direnv exec . dune test -j 1 ./test/pascard --force`
   → 56 suites ran, 53 OK, 3 FAILED, exit 1; the three failures are
   `flagship-envelope:5:native artifact and sizes`,
   `threshold-v2:15:v2 size and cost envelopes`,
   `pascard-pc03-installed-api:0:Lower and Pascard CMI digests match
   approved PC-03`. PASS with pre-existing failures only (see 7).
7. **Pre-existing failures verified at base** — scratch detached worktree at
   `0de2afb39` (`git worktree add`), built `@install`, then ran all three
   suites: each fails with the identical case name at base (pc03 first ran
   all-skipped without the install tree; after `dune build -j 1 @install`
   it fails identically on `Cabol_pascard__Lower`). Also diffed the
   installed CMI inventories base↔branch: identical 21 `.cmi` files, no
   `value_predicates.cmi` — the `private_modules` sealing claim
   (VP-REPORT.md §6.3) verified. Scratch worktree removed afterwards. PASS —
   the report's "zero new failures" is true.
8. **Purpose probes (F-1)** — as described in F-1: minting-declared value
   program checks `ok` and compiles a Spending-gated residual; control
   SignedBy variant routes to teaching. CONFIRMS F-1.
9. **Test-file diff direction** — `git diff` on `test/pascard/dune` is a
   pure new-stanza addition; `test_vp_value_predicates.ml` is a new file.
   No existing test edited or weakened anywhere in the range. PASS.
10. **Report honesty** — report present and complete (all 7 mandated
    sections). Admitted limitations checked against the diff: §6.1 fragment
    seam (true: no `src/backend` edit; composition refusals are located
    PASC-P5-E025 and tested), §6.2 pre-existing failures (verified at
    base), §6.3 CMI pin (verified), §6.4 size observation (consistent with
    the ~1.19 MB two-leg pretty residual claim; not re-measured), §6.6
    menhir-route scope (verified: `parser.mly` untouched). The one
    inaccurate claim is F-1's
    "a non-Spending purpose refuses located" sentence; F-2's duplicate-entry
    claim is overstated at the symbol
    level. No hidden limitation found that the diff contradicts.

Not run: the full repo suite (controller runs it serialized at merge, per
the review brief); golden `.uplc` regeneration (WO-VP demands no goldens
for this lane; the suite asserts residual structure markers and evaluates
the residual on concrete fixtures instead).

## Assessment for the controller

The lowering itself is solid: the five walks decode the real Plutus V3
shapes with the documented tag-equality-before-projection law, absent-as-0
vs reject-on-malformed is implemented and tested per predicate, the
distinct-output dedup matches the backend's verified Set semantics
(`src/backend/residual_sc_fragment.ml:5050-5055`), and the tests are true
value-level evaluations (`Eval_reference.evaluate_validator_with_data` on
`Sc_fixture` contexts), not structural smoke. The blocking issue is narrow
and one-place; F-2/F-3 are small walk/report alignments; F-4 is a scope
confirmation. REVISE — one round should clear it.
