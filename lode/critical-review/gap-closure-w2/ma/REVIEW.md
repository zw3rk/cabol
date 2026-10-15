# Lane M-A review — gap-closure W2 (adabasic mul/div/mod)

reviewer: GLM-5.3 (gap-closure w2 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-ma-gap01`, branch `family/ma-gap01`,
range `ac04a625ecd12eba89f9ddd314b8e6dce8824bee..HEAD` (4 commits). Reviewed
2026-10-04. Every check below was executed in this session unless marked
"author-claimed, not run by reviewer".

## Verdict

**REVISE** — one blocking, fixable finding. The surface, check, evaluator and
lowering layers are sound and honestly reported (substrate semantics verified
against the audited record; the 21-case suite is genuinely value-level and
passes under `--force`), but the new parameterized-arithmetic plan recognizer
accepts bodies containing **zero COMPUTE binds**, which changes the compile
result — and in one class silently weakens the runtime semantics — of
pre-existing programs that use no new form. That contradicts the
COMMON-LAWS additive-only law and the report's own compliance claim. The fix
is a one-line recognizer change plus pin tests; everything else can stand.

## Findings

### F1 (blocking) — arithmetic plan steals pre-existing programs; one class loses its purpose guard. Additive-only violated; not disclosed.

`parameterized_arithmetic_plan` (`src/adabasic/adabasic_canonical_cli.ml:763`)
recognizes "a Spending validator with ≥1 all-Integer `PARAMETER`, body =
COMPUTE binds + comparison REQUIRE legs + terminal ACCEPT". But its `walk`
(`adabasic_canonical_cli.ml:768-770`) returns true for a body of `[Accept]`
**alone** and for Require-only chains — zero COMPUTE binds required. Since
the plan is tried ahead of the legacy shapes (`adabasic_canonical_cli.ml:1015`),
pre-existing programs that use no new surface form change compile behavior.
Both classes demonstrated empirically (probe sources and both artifacts
preserved under `/tmp/ma-probe/`, reproducible from the commands in the
checks section):

- **P2 — `PARAMETER A AS INT` / `ACCEPT` (accept-only, no new form).**
  At base `ac04a625e`: `dune exec adabasic -- compile` exit **0**, artifact
  `p2-base.uplc` = **19052 bytes** of structural-accept machinery — it decodes
  the script context and rejects on purpose mismatch (the legacy route builds
  `with_decoded_context ~purpose:Guard_spending ~reject:"AdaBasic accept:
  script purpose mismatch"`, `adabasic_canonical_cli.ml:1032-1039`). At HEAD:
  exit 0, artifact `p2-head.uplc` = **77 bytes**:
  `(program 1.1.0 (lam adabasic_parameter_0_0 (lam ctx_1 (con unit ()))))` —
  accepts **unconditionally**, context and parameter both unused (the lane's
  own "Unused binding: ctx" warnings). An existing compilable program's
  artifact and runtime semantics changed: the purpose guard is silently
  dropped. This is exactly the class of quiet weakening the additive-only
  law ("existing programs must keep … compiling to the same result",
  `work-orders/COMMON-LAWS.md:35-36`) exists to prevent. (The base artifact
  also ignored the parameter — pre-existing oddity — but fixing that is a
  controller-level decision to record, not a lane-side silent change.)
- **P1 — `PARAMETER A AS INT` / `PARAMETER B AS INT` / `REQUIRE A >= B` /
  `ACCEPT` (comparison-only, no new form).** At base: rejected, exit≠0,
  `ABAS-LOWER [ABAS-E2401] checked validator body has no supported AdaBasic
  lowering` (require legs over parameters were never intrinsics —
  `require_intrinsic` at `adabasic_canonical_cli.ml:273-295` handles only
  signer/validity forms). At HEAD: compiles to a 299-byte program computing
  `lessThanEqualsInteger B A` — semantically correct, but a program that was
  rejected now compiles without using any new form, against
  `COMMON-LAWS.md:42-44` ("a program that was rejected stays rejected unless
  it uses the new forms") and outside the WO's sanctioned vehicle (WO-M-A
  design constraint 1: a COMPUTE-shaped statement).

Not disclosed: `MA-REPORT.md` §2 describes the plan as "body = COMPUTE binds +
comparison REQUIRE legs + terminal ACCEPT" (implying binds are required) and
claims "Scope guards honored … additive-only (154-artifact route sweep HOLD)"
(§2, line 82-84); §6.2 asserts shapes outside the plan are "unchanged
behavior". The 154-entry sweep is **parse-only** (`dune exec adabasic --
parse`), so it cannot see compile-route changes; no existing test pinned
these shapes, so nothing failed. The report's additive-only compliance claim
is therefore true at parse level and false at compile level.

Fix (one line + tests): require at least one `Core.Bind` (COMPUTE) in the
plan's walk — e.g. track "saw a bind" and return `false` from the `[Accept]`
arm when none was seen — then add pin tests for P1 (stays E2401) and P2
(stays the legacy structural-accept artifact). With that, the route only
lands programs that actually use the new COMPUTE form, which is the WO's
design.

### F2 (minor) — check-time literal-zero detection misses negated zero.

`basic_check.ml:423-427` recognizes a literal-zero divisor through `Int` and
`Parenthesized` only. `A / -(0)` (Unary Negate of a zero literal) checks
clean and defers to the runtime zero-check — still fail-closed, so no
soundness issue, but the static catch ("when detectable", WO-M-A design
constraint 3) is incomplete for an easily-detectable spelling. Look through
`Unary (Negate|Positive, …)` of a zero literal, or record as a known gap.

## Verified sound (no finding)

- **Floor-derivation correctness.** The chain `/` is derived as
  `(a − (a MOD b)) quotientInteger b`. Substrate mapping verified:
  `PDiv → QuotientInteger`, `PMod → ModInteger`, `PMul → MultiplyInteger`
  (`src/uplc/codegen_textual.ml:117-122`); the audited semantics record
  (`src/backend/eval_reference.ml:221-226`: divide/mod floor, quotient/rem
  truncate) and its `modInteger` derivation (`eval_reference.ml:649-657`)
  are identical to `Basic_eval`'s MOD (`src/adabasic/basic_eval.ml:529-533`,
  `Z.rem` + divisor-sign adjust; `/` stays `Z.fdiv`, line 516). Since
  `a − (a mod b)` is an exact multiple of `b`, the truncating quotient is
  exact there and equals the floor quotient for every sign combination —
  and the chain sign-matrix tests confirm empirically on all four sign
  combinations. The report's §6.7 correction of the WO's "divideInteger
  truncates toward zero" parenthetical is right per the repository's own
  audit.
- **Zero-divisor law.** Check-time `ABAS-E2262` located at the zero token
  (`basic_check.ml:423-435`; tests assert 5:24 and 5:26); runtime mirror
  emits `equalsInteger divisor 0` → `error` before any division-family
  builtin (`adabasic_canonical_cli.ml:857-880`), branch order and the
  `Not_equal` inversion in `lower_arith_comparison`
  (`adabasic_canonical_cli.ml:882-910`) read correct; the guarded-program
  test proves exactly one `equalsInteger` and a fail-closed verdict.
  Unrecognized shapes after recognition fail closed via `Invalid_argument →
  ABAS-E2401`, no silent fallback found.
- **Report honesty on admitted items.** §6.1 CONTEXT-route limitation is
  genuine: reviewer grep confirms no `PMod`/`PDiv`/`PMul` under `src/backend/`
  (fragment layer has no arithmetic seam); the R-P controller-amendment
  precedent is the right path. §6.3 (UPLC `error` carries no payload —
  `codegen_textual` drops the TError message) verified. No hidden limitation
  found in the diff beyond F1.
- **Surface soft-keyword design.** MOD only operates in multiplicative
  position (`syntax_expression_parser.ml:190-199`); COMPUTE falls through to
  assignment rules when not the exact shape (`syntax_parser.ml:520-537`); a
  binding named MOD keeps parsing (tested, passing). Constructor additions
  are to a variant type — no positional renumbering of any existing form.

## Checks run (commands + output tails)

1. **ACL / diff surface** — `git -C … diff --name-only ac04a625e..HEAD`:
   exactly `lanes/MA-REPORT.md`, 14 files under `src/adabasic/`, 2 under
   `test/adabasic/` — all inside the WO-M-A ACL; no ledger, corpus,
   `test/family/locked_fc01/`, or `flake.nix` paths; no ACL amendment
   claimed (none needed). Test diff is additions-only
   (`git diff --numstat`: `7 0 test/adabasic/dune`,
   `573 0 test/adabasic/test_ma_arith_operators.ml`).
2. **Commit discipline** — `git log --format='%H %an %s%n%b'` over the
   range: four commits, configured identity, plain messages, **no
   attribution trailers**. `git status -sb`: `## family/ma-gap01`, no
   upstream — **not pushed**.
3. **Fixture pin check (run myself, base vs HEAD)** — `shasum -a 256
   test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
   at base (`git worktree add --detach /tmp/ma-base-review ac04a625e`) and
   at HEAD: `diff` empty. Digests (identical to the report's table):
   `e04afa5e…0e379e3c` .cabol, `3a8ae2ce…1ba36196` .pascard,
   `964b9604…8f281f649d9` .abas, `ad279f33…d5a5d0b6153` .karda,
   `a806be07…a6f3e22ff5` .clog. Route exits at HEAD and at base, all five
   commands (`cabol parse`, `pascard parse`, `adabasic parse`, `karda
   check`, `cardalog check`): **exit 1 / 1 / 1 / 1 / 1** both sides — the
   recorded baseline holds.
4. **Corpus spot-check (dimension B)** — five adabasic units from
   `examples/corpus-idiomatic/cardano-2026-08-29/` (CU-001, CU-007, CU-013,
   CU-017, CU-021), `dune exec adabasic -- parse <artifact>` at HEAD:
   **exit 1** for each, matching each unit's `VERIFICATION.md` recorded
   baseline (`exit: 1`, `parse-rejected-route-prelock`).
5. **F1 probes (base vs HEAD)** — sources `/tmp/ma-probe/p1.abas`,
   `p2.abas`; `dune exec adabasic -- compile` at base then HEAD. Base P1:
   `ABAS-LOWER [ABAS-E2401] … no supported AdaBasic lowering`; HEAD P1:
   exit 0, 299 bytes. Base P2: exit 0, 19052 bytes (purpose-guarded
   structural accept); HEAD P2: exit 0, 77 bytes
   `(program 1.1.0 (lam adabasic_parameter_0_0 (lam ctx_1 (con unit ()))))`.
6. **Lane tests (dimension D)** — `DUNE_CACHE=enabled direnv exec . dune
   runtest test/adabasic --force -j 1` → **exit 0**; tail:
   `Ran: 12 tests in: 0.18 seconds. OK` / `Ran: 21 tests in: 0.13 seconds.
   OK` (the lane's suite) / `Ran: 10 tests in: 0.27 seconds. OK`. (A plain
   non-forced `dune test -j 1 test/adabasic` replays cached, exit 0, no
   output — same cache behavior the report describes.)
7. **Substrate mapping** — greps quoted in "Verified sound":
   `codegen_textual.ml:117-122`, `eval_reference.ml:221-226,649-657`,
   `basic_eval.ml:516,529-533`; `$`-style operand names follow the
   pre-existing `$adabasic-operand:` convention
   (`src/adabasic/basic_signer_runtime.ml:46`).
8. **Register context** — `sections/adabasic.md` carries ABA-01..ABA-24;
   the proposal's ABA-25 is the next free number; register files untouched
   by the lane (correct — controller-owned).
9. **Not run by reviewer, author-claimed**: the full-repo
   `dune test -j 1 --force` (controller runs the serialized full suite at
   merge, per the review charter) and the 154-entry parse sweep (my five
   corpus spot-checks substitute at the dimension-B scale). The report's
   full-suite failure accounting (11 matching recorded base signatures,
   two stale with branch-point evidence, driver-d2/d3 load flakes,
   reg-c07 proven-flaky) is internally consistent but was not re-derived
   here.

## Report assessment

`MA-REPORT.md` is present, complete (all seven mandated sections +
REGISTER PROPOSAL), and honest on every limitation it knows about — the
CONTEXT-route ACL blocker is admitted with substrate evidence and the right
controller-amendment precedent, and the error-payload and warning findings
are accurate. The one material defect is that its additive-only compliance
claim is falsified by the diff's actual behavior (F1): the recognizer's
zero-bind acceptance changes results for existing no-new-form programs, and
the report neither discloses nor intends it. Fix F1, add the two pin tests,
re-run the adabasic scope, and update §2/§6.2 to state the plan requires
≥1 COMPUTE — then this lane is merge-worthy.
