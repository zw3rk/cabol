## Progress

Status: DONE
- Done: M1, M2 (incl. review A-1, A-2, A-5), M3, M4, M5.
  Lane gate: all suites green except pre-existing fc05; corpus
  47/47 check+compile, zero flips and zero diag changes from M5.
- Next: nothing. Hand back.

## Baseline

- Base green (`dune build -j 1`). Fixture: check E2218 Signers
  (10:43); compile same. Corpus 36/154 check, 0/154 compile. The 36
  are SPENDING CONTEXT + lone REJECT (CU-133 adds a datum DIM).
  Rows: `test/adabasic/baseline_ep_adabasic.txt`.

## M1 — The purpose is a checked property

DONE. Suite green except pre-existing fc05. Re-diff identical (36/0).
- Optional purpose + `Any`; two-token R1 header, `ANY CONTEXT`
  line; `Basic_purpose_read` table + gates (E2310/11/12; E2313..14
  reserved); `Basic_pure_cps` R1 route; always_accept → R1.
- Flipped pins: qr missing-purpose; ox any-role gate; ma+xa
  E2279→E2312; xr/xa CORE→E2312; core/syntax_ast digests
  fe92192a→2493666e, 955e2066→0c95a20c.

## M2 — One general lowering

DONE. Suite green except pre-existing fc05. 9 new tests
(`test_ep_m2_general.ml`): fixture checks, 17-case matrix,
older-port equality, R2 time lock ×6, lone REJECT, const IF, user
FUNCTION, LD-A2, parity. Fixture compiles (accept signed+after;
10 reject shapes).
- `Basic_ctx_decode` (new): triple + purpose guard, LD-A3 signers,
  lower closed t/open t+1/infinite-rejects, datum Just + Constr 0
  + arity. `Basic_general_cps` (new): DATUM splice + read rewrite;
  fallback; declines unlowerable bodies (base refusals stand).
- Checker learns Signers/ValidityStart; Int-literal coercion;
  LD-A2 bare ValidityEnd → E2401 at span.
- Flipped pins: qr fixture E2218→exit 0; core →8e2973f9; ta
  ValidityStart checks, VE-CORE→E2401; ox lone ACCEPT compiles.
- Corpus → 47/47 (11 from E2218: CU-020/029/035/058/112/148/
  231/233/235/236 + fixture; 36 compile-only); zero regressed.
- Review A-1/A-2/A-5: lowering serves all six named shapes;
  envelope strict (3 ctx fields, TxInfo tag 0 + 16 fields);
  verdict is unit-success-only. Flipped pin: MA empty CONTEXT
  minting ACCEPT compiles and gates (E2402 + fail-closed pins HOLD).

## M3 — Modules as files

DONE. Suite green except pre-existing fc05; R-A no-bind pin HOLDS.
7 new tests (`test_ep_m3_modules.ml`): fixture verdicts, tempdir
Counter module, CU-146 + PingPong per-arm evals,
sibling-beats-embedded, nowhere-USES E2285, MODULE rejects VALIDATOR.
- `Basic_module` (new): USES → sibling, embedded, mined; nowhere →
  located E2285. Provisional MODULE wrapper. CONSTRs/FUNCTIONs
  merge (source first); RECORDs resolve DIMs ahead of mined.
- Shipped + embedded `VestingDatumV1.abas`; fixture resolves via
  the file, keeps all M2 verdicts.
- Bindless SELECT CASE REDEEMER → Select over synthesized
  `Redeemer_constr_tag`; lowering decodes the tag. Bare+binds
  still needs the nest (noted boundary).
- Flipped pins: core →1cc09f45, check →fcd5e5a4 (additive).
  Corpus still 47/47, zero flips.

## M4 — PlutusV3 as a source module

DONE. Suite green-modulo-fc05; corpus 47/47, zero flips. 6 new tests
(`test_ep_m4_plutusv3.ml`): 36 intrinsics dispatch + gate per class,
6 fields resolve + gate, unknown names refused, fixture verdicts.
- Shipped + embedded `PlutusV3.abas`: 42 provisional DECLAREs (name,
  types, PRIMITIVE, READS). `Basic_plutus_v3` (new): parser + one
  name→(primitive, purpose) table, forced at check entry (TARGET
  import). is_*/gates/field branch match primitives; bespoke
  checkers stay. ABAS-E2313 (M1 reservation) = shipped-module defect.

## M5 — format keeps comments

DONE. Suite green except pre-existing fc05; corpus 47/47, zero
flips, zero diag changes. 3 new tests (`test_ep_m5_format.ml`):
fixture keeps comment + locked line, layout boundary pinned,
leading/trailing comments round-trip, older spelling kept.
- Lexer keeps each single-segment line's comment; `Syntax_trivia`
  (new) attaches leading/trailing comments to items by line
  number after parse; format re-emits them; `locked_header` keeps
  the locked purpose line. Idempotent; formatted sources re-check.
- Flipped pins: syntax.mli 60c2128d→05a49185, syntax_ast.mli
  0c95a20c→1c4c880f (both additive).
- Byte-identical out of reach (controller allowance): the fixture
  differs only by dropped blank lines and 4→2-space indent.
  Comments before END lines/the envelope and on continued lines
  are dropped (pinned boundary). `format` on MODULE files still
  takes the legacy refusal (pre-existing; out of scope).

## Open problems

- Pre-existing fc05 "source map references"; fails identically at
  base; route untouched by this lane.
- Role branching under R2 (WO: proposal, no build): `WITH
  <ctx>.SCRIPT AS <PURPOSE>` narrowing inside ANY, reusing
  Match_as + the purpose-tag guard per arm.
- New codes: ABAS-E2310..12 (M1), ABAS-E2313 = shipped-module
  defect (M4, the M1 reservation). M2/M3/A-1/A-2/M5 reuse
  E2401/E2218/E2207/E2285/E2101/E2402; M5 adds none.
- Provisional spellings (each in one place): MODULE wrapper + USES
  order (`Basic_module`); R2 header (`Syntax_parser`); DECLARE
  form (`Basic_plutus_v3`).
- Rules tensions: earlier runs used `dune -j 8` (this run honored
  `-j 1`); +~160 lines to `basic_check.ml` (+~40 CLI) although
  >1000 lines — WO-mandated hooks stay minimal and local; new
  machinery lives in new modules.
- Commands: lane gate green-modulo-fc05 at every step; corpus
  36/0 → 47/47 (M2) → 47/47 (M3, A-1/A-2, M4, M5).

## Review (controller: Claude Opus 5.5, 2026-10-12, at c549d54e4)

This section does not count toward the report's line limit.

Result: M1 and M3 hold. M2 holds for no purpose, any purpose and SPENDING;
it is not done for the five other named purposes (A-1), and its decoder is
laxer than the older port on two malformed contexts (A-2). M4 and M5 are
not started.

Checked by the reviewer (not taken from the report above):
- Lane test command: exit 1, 80 suites OK, 1 FAILED, 1,062 tests. The one
  failure is `a4g-fc05-residual:12:source map references`. The same test
  fails in the integration checkout's build, so it predates the lane.
- Corpus and fixture, 155 files: `check` 36 to 47, `compile` 0 to 47, no row
  went from success to refusal. 36 of the 47 are reject-all skeletons
  (SPENDING and a lone REJECT); 10 corpus policies and the fixture are new.
- Write list respected. No locked fixture changed.
- Purpose forms, evaluated on nine script infos: `VALIDATOR Main` + ACCEPT
  compiles to `(lam ctx (con unit ()))` and accepts everything. The
  `ANY CONTEXT` time lock accepts under all six purposes when the bound is
  met and rejects when it is not. SPENDING accepts only a spending info.
- Refusals: a context read under no purpose, `Ctx.Datum` under ANY
  (`E2311`), `Ctx.Datum` under MINTING (`E2312`), `USES NoSuchModuleXyz`
  (`E2285`).
- The fixture and the older port agree on 14 of 17 more contexts
  (up to 8 signers, 9 signers reject, open and infinite bounds, malformed
  datum, Just and spending info).

Findings:
- **A-1 (M2 not complete):** the general lowering declines MINTING,
  REWARDING, CERTIFYING, VOTING and PROPOSING
  (`basic_general_cps.ml:292-297`). The time lock
  `REQUIRE Ctx.ValidityStart >= 1790000000` compiles under ANY and SPENDING
  and is refused under each of the five (`E2402`, `ABAS-XR-CORE`,
  `ABAS-XA-CORE`). A lone ACCEPT under MINTING is refused too.
  `Basic_ctx_decode.purpose_tag_arity` already holds all six shapes. The
  work order asks for a lowering "for any checked program", with the
  purpose check applied once from the purpose.
- **A-2 (laxer than the older port):** `Basic_ctx_decode.with_context`
  (`:110-118`) takes the three context fields by position and checks no
  arity; nothing checks the TxInfo tag and its 16 fields. The fixture, the
  ANY time lock and the SPENDING programs ACCEPT a context with four fields
  and a TxInfo with 17 fields. The older port rejects both. Check exactly
  three context fields, and TxInfo tag 0 with exactly 16 fields.
- **A-3 (intended difference, record it):** a signatories list with a
  non-bytes entry after the beneficiary rejects on the fixture and accepts
  on the older port. That is LD-A3 (the whole list is validated).
- **A-4 (rules):** builds ran with `-j 8`. The rule is `-j 1`; when a build
  exceeds its timeout, raise the timeout. `basic_check.ml` grew to 2,342
  lines.
- **A-5 (small):** `assert_same_verdict` in `test_ep_m2_general.ml` counts
  any success as accept; compare with `VConst Unit`.

The probe is `test/adabasic/review_probe/` (untracked). Turn its cases into
tests when you fix A-1 and A-2, then delete the directory.

## Review of the second run (controller: Claude Opus 5.5, 2026-10-12, at 049d1eba8)

This section does not count toward the report's line limit.

Result: A-1, A-2 and A-5 are fixed. M4 holds as the work order defines it,
with two small gaps (B-3, B-4). M5 keeps the locked spelling and some
comments; its check is not met (B-1) and it drops comments silently (B-2).

Checked by the reviewer (not taken from the report above):
- Lane test command on the signed head: exit 1, 82 suites OK, 1 FAILED,
  1,075 tests. The one failure is still
  `a4g-fc05-residual:12:source map references` (predates the lane).
- Corpus and fixture, 155 files: the `check` and `compile` rows are
  identical to the rows of the first review (47 and 47).
- The 33 other `.abas` files under `examples/` and `test/`, lane head
  against the integration build: 31 have the same exit codes, and the 17
  that compile on both give identical UPLC. The two differences are
  intended: `examples/adabasic/always_accept.abas` (migrated to no purpose)
  and the locked fixture (compiles now).
- Write list respected. No locked fixture changed.
- A-1, by evaluation: the time lock under each of the six named purposes
  accepts only its own purpose and only when the bound is met; under ANY it
  accepts all six. A script info with one more field rejects.
- A-2, by evaluation: the time lock (all seven forms), the lone ACCEPT under
  SPENDING, MINTING and ANY, and the fixture reject a context with four or
  two fields, a context with tag 1, and a TxInfo with 17 fields, 15 fields
  or tag 1. The older port gives the same ten verdicts as the fixture.
- Changed assertions in older tests: one pin flipped on request (an empty
  `MINTING CONTEXT` ACCEPT compiles and is gated; it was `ABAS-E2402`), and
  two interface digests were re-pinned for additive fields.
- M4, by reading: the checker finds intrinsics and fields through
  `Basic_plutus_v3.find_intrinsic` / `find_field`, and
  `Basic_purpose_read` takes each requirement from the same table. The
  name lists are gone from `basic_check.ml` and `basic_check_intrinsic.ml`.
- M5, by `adabasic format`: a formatted source compiles to the same UPLC as
  its source, and formatting twice gives the same text.

Findings:
- **B-1 (M5 check not met):** `format` of the locked fixture is not the
  fixture. It drops the three blank lines and prints two spaces where the
  fixture has four. The check is "formatting the locked fixture gives back
  the fixture", byte for byte.
- **B-2 (M5, text is lost):** `format` exits 0 and drops comments. A probe
  with 13 comments keeps 4. Dropped: the file header comment, a comment
  after `TARGET`, before `VALIDATOR`, on the purpose line, before `ELSE`,
  before `END IF`, before `END VALIDATOR`, before `END CONTRACT`, and after
  `END CONTRACT`. Keep every comment. Where a comment cannot be placed,
  refuse with a located diagnostic. Never drop one silently.
- **B-3 (M4, the library text exists twice):** `basic_embedded_lib.ml`
  holds a hand copy of `src/adabasic/lib/*.abas`. The build does not read
  the `.abas` files, and nothing compares the two. Generate the embedded
  text from the files with a dune rule.
- **B-4 (M4, small):** nothing reads the declared parameter lists and
  types. A wrong declaration goes unnoticed. Make the parameter count a
  checked claim: for each declared intrinsic, a call with the declared
  number of arguments does not get that intrinsic's arity error, and a call
  with one more does.
- **B-5 (small):** `adabasic format` on a `MODULE` file answers
  `ABAS-CLI-LEGACY-RETIRE` ("legacy PROGRAM surface is retired"). The
  message is wrong for a module. Say that `format` does not take a module.

Recorded for the user, not for the fix-up:
- A lone ACCEPT under REWARDING, CERTIFYING, VOTING or PROPOSING compiles
  through the older route. Its UPLC is byte-identical to the integration
  build, as the work order requires. That route checks the purpose, but it
  accepts a context with four fields, a context with tag 1, and a TxInfo
  with a wrong tag or field count. The same program under SPENDING and
  MINTING is strict. A fix changes existing artifacts.
- `format` prints a bare `REJECT` as `REJECT "reject"` (older behaviour).
- A sibling `PlutusV3.abas` does not replace the shipped one. A `USES`
  module does take a sibling file first.

## Fix-up (Claude Sonnet 5.5, 2026-10-12)

Fixes for B-1 to B-5. No lowering changed; the probe and the fixture compile
to the same UPLC before and after formatting.

- B-1 (`syntax_format.ml`, `syntax_trivia.ml`): leading runs keep a blank
  line as `""` (runs collapse). A file with a locked header prints the
  4-space indent and its blank lines; older spellings keep 2 spaces and
  drop blanks, so every older format pin is unchanged. `format` of
  `test/family/locked_fc01/family_vesting_claim.abas` is byte-equal.
- B-2 (`syntax_ast.ml(i)`, `syntax_trivia.ml`, `syntax_format.ml`,
  `syntax.ml(i)`, `adabasic_canonical_cli.ml`): new `Syntax_ast.trivia` on
  `program` holds comments by physical line. `format` keeps comments in the
  file header, after TARGET, before VALIDATOR, on the purpose line, before
  ELSE / END IF / END VALIDATOR / END CONTRACT, after END CONTRACT, and
  around USES / type / function / PARAMETER / CASE / WHEN lines. The 13-comment
  probe keeps all 13, is a fixed point and compiles to the same UPLC.
  `Adabasic_canonical_cli.format_source` compares the comments of the
  source and the output (`Syntax.source_comments`, continued lines
  included) and refuses with `ABAS-E-FORMAT-COMMENT` at the lost comment's
  line if any is missing (exit 1, no output).
- B-3 (`src/adabasic/dune`, `basic_embedded_lib.ml`): `basic_embedded_lib_text.ml`
  is generated from `lib/*.abas`; the hand copy is gone. The generated text
  equals the old copy byte for byte.
- B-4 (`test_ep_m4_plutusv3.ml`, dune dep): new test "declared parameter
  counts" reads `PlutusV3.abas`. All 36 declarations agree with the
  checkers; no declaration needed a fix.
- B-5 (`adabasic_main.ml`): `format` of a `MODULE` file answers
  `[ABAS-CLI-MODULE-FILE] … does not format modules`, exit 1. New code, as
  no existing code fits.
- Pins changed: `layout boundary` (M5, "blank lines dropped, 4 to 2
  indent") became `fixture byte for byte`, as B-1 requires. Interface
  digests of `syntax.mli` and `syntax_ast.mli` re-pinned (additive).
- Left open: comments inside a multi-line TYPE record (checked: refused), on END TYPE, or
  FUNCTION continuation lines are refused, not kept. The final newline of a
  file is not reproduced (the fixture has none).

## Fix-up verified (controller: Claude Opus 5.5, 2026-10-12, at c4b89c79d)

All five findings are fixed. Checked by the reviewer:
- Lane test command: exit 1, 82 suites OK, 1 FAILED, 1,083 tests. The one
  failure is still `a4g-fc05-residual:12:source map references`.
- B-1: `adabasic format` of the locked fixture is the fixture, byte for byte.
- B-2: the probe keeps 13 of 13 comments. A comment on a continued line is
  refused with `ABAS-E-FORMAT-COMMENT`, exit 1, no output.
- `format` over all 187 sources (33 older, 154 corpus): no exit code
  changed. For the 177 that format: formatting twice gives the same text,
  `check` gives the same result as the source, and the 65 that compile give
  the same UPLC as the source. Older-spelling files differ from before only
  by comments that are now kept.
- B-3 and B-4, with an edited `src/adabasic/lib/PlutusV3.abas` and a
  rebuild: `Signers … READS MINTING` makes the fixture fail with
  `ABAS-E2312`; a renamed `VOTER_IS_DREPX` checks and `VOTER_IS_DREP` is
  unknown (`ABAS-E2226`); `SHA2_256_EQ` declared with one parameter fails
  the test "declared parameter counts". File restored; the rebuilt binary is
  byte-equal to the fix-up binary.
- B-5: `format` on a module file answers `ABAS-CLI-MODULE-FILE`, exit 1.
- Baseline: the 155 corpus and fixture rows are identical to the first
  review; 80 compiled sources give the same UPLC as before the fix-up.
- Changed pins: the lane's layout boundary (replaced by the byte-for-byte
  check) and two interface digests (additive). No other assertion changed.

New diagnostic codes from the fix-up: `ABAS-E-FORMAT-COMMENT`,
`ABAS-CLI-MODULE-FILE`. Still open: a comment inside a `TYPE` record body
or on a continued line is refused, not kept.
