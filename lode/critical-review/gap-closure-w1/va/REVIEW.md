# LANE REVIEW — V-A (adabasic value/payment predicates), gap-closure W1

reviewer: GLM-5.3 (gap-closure w1 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-va-gap01`, branch
`family/va-gap01`, diff range `0de2afb39..HEAD` (5 commits, 17 files,
+2348/−6). Reviewed against `work-orders/COMMON-LAWS.md`,
`work-orders/WO-VA.md`, and the lane report
`lode/language-family/gap-closure-2026-10-03/lanes/VA-REPORT.md`.

## Verdict

**ACCEPT** — no blocking findings. Four minor findings below, all either
documented honestly in the lane report or fail-closed edges the controller
should simply be aware of at merge.

## Dimension A — law compliance (all checks run by this reviewer)

- **ACL**: `git diff --name-status 0de2afb39..HEAD` lists exactly
  `src/adabasic/*` (13 files), `test/adabasic/*` (4 files), and the report
  file `lode/language-family/gap-closure-2026-10-03/lanes/VA-REPORT.md`.
  That is exactly the WO-VA ACL (`src/adabasic/`, `test/adabasic/`, report
  path). No out-of-ACL path exists, so no ACL-amendments entry is required;
  the report correctly carries none. Locked-surface migration ledger,
  `corpus-idiomatic/`, `examples/corpus-idiomatic/`,
  `test/family/locked_fc01/`, `flake.nix` all untouched (nothing in the diff
  touches them).
- **Fixture pins**: `shasum -a 256
  test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  → `e04afa5e…`, `3a8ae2ce…`, `964b9604…`, `ad279f33…`, `a806be07…` — all
  five byte-equal to `lode/language-family/gap-closure-2026-10-03/fixture-pins-stage0.txt`
  and to the report's §4 table.
- **Route rejections (run myself)**: `dune exec cabol -- parse …cabol` exit 1;
  `dune exec pascard -- parse …pascard` exit 1; `dune exec adabasic -- parse
  …abas` exit 1 (`31:1: [ABAS-E2101] TARGET requires a dotted target name`);
  `dune exec karda -- check …karda` exit 1; `dune exec cardalog -- check
  …clog` exit 1. Pre-lock rejection baseline unchanged.
- **Commits**: `git log --format=full` over the range shows five plain
  messages, no attribution trailers of any kind.
- **No push**: `git branch -vv` shows `family/va-gap01` with no upstream;
  `git remote -v` is empty.

## Dimension B — additive-only

- **No grammar/parser change at all**: no `syntax_*` file is touched. The
  parse route already produced `Require(Call(name, args))` for any callee;
  the surface extension lives entirely in `basic_check_intrinsic.ml`, whose
  previous fall-through was `error_at … "unknown AdaBasic intrinsic …"`
  (basic_check_intrinsic.ml, final `check_call` branch). A program accepted
  today that was rejected before must therefore use one of the four new
  callee names — exactly the additive window. Existing names
  (`VALUE_PAID_TO_AT_LEAST`, `SHA2_256_EQ`, …) keep their recognition and
  lowering untouched.
- **No positional renumbering**: the four new `Basic_core.expr_node`
  constructors are appended after `Sha2_256_equals`
  (src/adabasic/basic_core.ml:166–179); all existing constructors and field
  orders are unchanged. Every other module change is an exhaustive-match
  arm for the new constructors (explain, function graph, signer runtime,
  eval refusal, eval validation, constant normalization, `map_expr`, CLI
  dispatch, A3a test walk) — each verified in the diff to be a new case, not
  a changed one.
- **Route order cannot steal existing bodies**: the value route runs only
  inside `Basic_core_residual.Not_applicable` and only claims SPENDING
  validators whose `WITH DATUM AS <record>` body consists solely of
  lane-V-A REQUIRE legs (`try_compile`,
  src/adabasic/basic_value_residual.ml:1060–1084). `Basic_core_residual`'s
  `requirement_body` declines the *whole* body on any unrecognized REQUIRE
  (src/adabasic/basic_core_residual.ml:241–242 `match requirement expression
  with | None -> None`), so mixed bodies are declined, never partially
  compiled with dropped legs. The CONTEXT residual then refuses the new leg
  with its located "unsupported REQUIRE in CONTEXT validator" error
  (src/adabasic/basic_context_residual.ml:232–235).
- **Corpus spot-check (5 adabasic units, run myself)**: CU-001 (exit 1,
  `:31:1: [ABAS-E2101]`), CU-005 (exit 1, `:14:1`), CU-011 (exit 1,
  `:47:1`), CU-021 (exit 1, `:43:1`), CU-035 (exit 1, `:15:1`) — each exit
  and diagnostic byte-identical to that unit's recorded `VERIFICATION.md`
  baseline. Route behavior on the campaign corpus is unchanged.

## Dimension C — implementation correctness

Read the full diff plus the new 1084-line lowering module. The lowering does
what the report's semantics table claims:

- **OUTPUTS_PAY_ASSET_AT_LEAST** — bounded fix-self fold over `TxInfo.outputs`
  (max 8), per output `TxOut = Constr 0 [Address, Value, OutputDatum, Maybe
  Script]` with wrong-tag/field-count errors (txout_parts,
  basic_value_residual.ml:444–455), Address → Credential tag 0 PubKey compare
  / tag 1 skip / other error (address_parts, :462–508), Value =
  `Map CS (Map TN Integer)` lookup with absent = 0 (value_lookup, :229–379),
  sum via `PAdd`, threshold `PLte [bound; total]` (:205–211). Script-credential
  outputs skipped, never counted; every listed output summed (no Set-dedup —
  deliberate, documented, and correct for distinct change outputs).
- **INPUTS_PAY_ASSET_AT_LEAST** — same fold over `TxInfo.inputs` (max 64),
  `TxInInfo = Constr 0 [TxOutRef, TxOut]` taking field 1's resolved TxOut
  (:554–590); every input counts regardless of credential.
- **MINTS_ASSET_AT_LEAST** — `TxInfo.mint` read directly, policy walk bounded
  at 64, token walk unbounded, `PLte [bound; qty]` (:594–603). Burn
  (negative) quantities arithmetically fail `>=` bounds; empty mint
  satisfies only bound 0.
- **OUTPUT_PAID_ANY_ASSET** — first beneficiary output with qty ≥ 1 succeeds;
  exhausted list errors, zero quantity is not "any" (:607–642).
- **Fail-closed everywhere I probed**: malformed TxOut/Address/ScriptInfo/
  datum tags, wrong field counts (`exact_list`), non-Map Values
  (`PUnMapData` failure), credential tags outside {0,1}, missing datum — all
  route to `Builder.error`/diagnostics, never to a default accept.
  `Basic_eval` refuses the new forms with the existing CONTEXT-residual
  refusal (basic_eval.ml:394–398). Datum fields decode fully in declaration
  order before any leg runs (bind_datum_fields, :788–818).
- **Negative-bound discipline**: negative *literal* bounds rejected at check
  (ABAS-E2261, basic_check_intrinsic.ml:725–733); datum-field bounds carry
  a runtime `0 <= bound` guard (nonnegative_guard, :216–222) — the
  enrolled paid leg's precedent. No fail-open path found.
- **Located diagnostics**: arity errors at the call span, operand-type
  errors at the operand's own span (`error_at source.span …` throughout
  basic_check_intrinsic.ml:393–570); codes ABAS-E2253..E2261 verified
  unused anywhere else in the repo (grep over src/ and test/), and correctly
  numbered — the pre-existing maximum in this file was E2251 with E2252
  living in basic_check.ml:36.
- **No weakened tests**: the git diff on test files shows only additions —
  the new suite + dune stanza, a two-line exhaustive-match arm in
  `test_adabasic.ml:7089–7090`, and the installed-API digest-pin update for
  `basic_core.mli` (`5aa61a9f…` → `1c3f80a6…`). The digest pin is the
  designed mechanism for sanctioned interface changes; its teeth are intact
  (the suite compares the real installed `.mli` digests and passed 34/34).

## Dimension D — test quality (run by this reviewer, serialized)

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- New lane suite `dune exec test/adabasic/test_va_value_predicates.exe`
  (OUNIT_RUNNER=sequential) → `Ran: 10 tests in: 0.37 seconds. OK`. These
  are value-level tests: compile through the canonical CLI and evaluate the
  artifact with the reference CEK over chain-shaped ScriptContext Data —
  per-predicate accept/reject sides, absent-asset = 0, script-credential
  exclusion, wrong-token exclusion, burn quantities, literal operands,
  two-leg composition, mixed-body fail-closed, and located diagnostics
  asserting exact code + 1-based line:col.
- Installed-API suite `dune exec test/adabasic/test_adabasic_installed_api.exe`
  → `Ran: 34 tests in: 20.94 seconds. OK`.
- Lane scope `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/adabasic/`
  → exit 1, with exactly one failing suite: `test_a4g_fc05_residual` test 12
  "source map references" (`FAILED: Cases: 20 Tried: 20 Errors: 0 Failures:
  1`). **Proven pre-existing by this reviewer**: in a throwaway worktree at
  the diff base `0de2afb39`, the same suite exits 1 with the identical
  signature (same test 12, 1/20 failures). The lane did not cause it.
- The report's other six claimed pre-existing failures (backend/pascard/
  blaster) were **not** re-verified by this reviewer — outside this lane's
  language scope; the controller's full serialized suite covers them.

## Report honesty

The report is present and complete per the COMMON-LAWS return contract
(all seven sections, in order). Its claims check out against the code and
my runs: the semantics table matches the lowering; the fixture table matches
the pin file; the test evidence matches my reproduced exits; the two
significant limitations (own-script outputs not addressable without lane
I-* substrate — the WO's own sanctioned fallback — and no mixing with older
CONTEXT legs in one body) are real, scoped, and match what the code does.
No hidden limitation found in the diff that the report fails to mention.

## Findings

1. **(minor)** Oversized walks fail closed even after a satisfying element:
   >8 outputs / >64 inputs / >64 policies reject the transaction outright
   (src/adabasic/basic_value_residual.ml:69–71, overflow branches :320–322,
   :423–425), so e.g. `OUTPUT_PAID_ANY_ASSET` over a 9-output transaction
   rejects even if output 1 already satisfies it. Documented in the module
   header (:33–39) and report §2 as the enrolled-profile bound, errors
   rather than truncates — sound security posture, but the controller should
   know real transactions above the bounds fail closed.
2. **(minor)** A non-negative Integer literal bound that does not fit a host
   int passes check but is refused at lowering
   (src/adabasic/basic_value_residual.ml:722, `Z.fits_int` guard) — a
   located compile-time refusal, fail-closed, but surfaced at the lowering
   stage rather than check.
3. **(minor)** WO-VA's definition of done names a
   `CONTRACT`/`TARGET`/`USES`/`VALIDATOR` skeleton for parse-positive
   tests; the canonical route has no `USES` line, and the tests use the
   canonical skeleton instead (test_va_value_predicates.ml:41–61). The
   report discloses and justifies this (§6.7) — the canonical route is the
   surface the lane owns — but it is a deviation from the WO letter that
   the controller should accept explicitly when applying the register.
4. **(minor, informational)** `test_adabasic_installed_api.ml` updates the
   pinned digest of `basic_core.mli` for the four additive constructors.
   This is the intended mechanism (dated comment citing the additive
   change), not a weakening; recorded here because any digest-pin movement
   deserves an explicit reviewer eye.

## Checks run (commands and outcomes)

| # | command | outcome |
|---|---|---|
| 1 | `git diff --name-status 0de2afb39..HEAD` | only ACL paths + report |
| 2 | `git log --format=full <range>` | 5 commits, no trailers |
| 3 | `git branch -vv` / `git remote -v` | local branch, no upstream, no remotes |
| 4 | `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{…}` | 5/5 equal to fixture-pins-stage0.txt |
| 5 | five COMMON-LAWS route commands | exits 1/1/1/1/1; adabasic `ABAS-E2101` |
| 6 | `dune exec adabasic -- parse` on CU-001/005/011/021/035 `.abas` | exit 1 ×5, diagnostics identical to VERIFICATION.md baselines |
| 7 | `DUNE_CACHE=enabled direnv exec . dune build -j 1` | exit 0 |
| 8 | `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/adabasic/` | exit 1; sole failure a4g-fc05-residual:12 |
| 9 | `dune exec test/adabasic/test_va_value_predicates.exe` | `Ran: 10 tests … OK` |
| 10 | `dune exec test/adabasic/test_adabasic_installed_api.exe` | `Ran: 34 tests … OK` |
| 11 | base worktree @0de2afb39: `dune exec test/adabasic/test_a4g_fc05_residual.exe` | exit 1, same test 12, 1/20 failures → pre-existing |
| 12 | repo-wide grep ABAS-E2253..E2261 | only new module + new tests |
| 13 | register check (`sections/adabasic.md`) | ABA-20 row exists as quoted; ABA-24 highest; ABA-25 next free |

Not run: the full-repo serialized suite (controller's job at merge); the
report's six non-adabasic pre-existing-failure claims (out of lane scope).
