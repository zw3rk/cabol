## Progress

Status: IN PROGRESS
- Done: M1, M2 (incl. review A-1, A-2, A-5), M3, M4. Lane gate:
  all suites green except pre-existing fc05; corpus 47/47, zero
  flips from A-1/A-2 and M4.
- Order (controller): A-1/A-2 first, then M4 (as sized below), then
  M5 (comments + locked spelling; list what still differs if the
  byte-identical check is out of reach).
- Next: M5.

## Baseline

- Base green (`dune build -j 1`). Fixture: check E2218 Signers
  (10:43); compile same. Corpus 36/154 check, 0/154 compile. The 36
  are SPENDING CONTEXT + lone REJECT (CU-133 adds a datum DIM).
  Rows: `test/adabasic/baseline_ep_adabasic.txt`.

## M1 — The purpose is a checked property

DONE. Suite green except pre-existing fc05 (fails identically at
base; untouched). Re-diff identical (36/0).
- Optional purpose + `Any` in Syntax/Core; two-token R1 header,
  `ANY CONTEXT` line; `Basic_purpose_read` table + R1/R2/named
  gates (E2310/11/12; E2313..14 reserved); `Basic_pure_cps` R1
  route; always_accept migrated to R1; R2 compile honestly E2401.
- Flipped pins: qr missing-purpose (R1-valid); ox any-role gate; ma
  +xa E2279→E2312; xr XR-CORE→E2312 (8:10); xa XA-CORE→E2312 (11:17);
  core/syntax_ast digests fe92192a→2493666e, 955e2066→0c95a20c.

## M2 — One general lowering

DONE. Suite green except pre-existing fc05. 9 new tests
(`test_ep_m2_general.ml`): fixture checks, 17-case matrix, older-port
equality, R2 time lock ×6 purposes ×early/late, lone REJECT, const
IF, user FUNCTION, LD-A2, parity. Fixture compiles (accept
signed+after incl. boundary/open-1; 10 reject shapes).
- `Basic_ctx_decode` (new): triple + purpose guard, LD-A3 signers
  (unListData + MAX 8), lower closed t/open t+1/infinite-rejects,
  upper (value, flag), datum Just + Constr 0 + arity + unIData/
  unBData. `Basic_general_cps` (new): DATUM splice + read rewrite,
  reuses the pure driver; fallback for R2 + SPENDING CONTEXT;
  declines unlowerable bodies (base refusals stand).
- Checker learns Ctx.Signers/Ctx.ValidityStart; Int-literal coercion
  vs ValidityStart; LD-A2 bare ValidityEnd → E2401 at span.
- Flipped pins: qr fixture E2218→exit 0; core digest →8e2973f9; ta
  ValidityStart now checks; ta VE-CORE→LD-A2 E2401 (11:32); ox lone
  ACCEPT compiles (spending-only).
- Corpus → 47/47: 47 rows refusal→success (11 from E2218: CU-020/
  029/035/058/112/148/231/233/235/236 + fixture; 36 compile-only);
  zero regressed.
- Review A-1/A-2/A-5: general lowering serves all six named shapes
  (cascade fallback after enrolled routes; structural keeps E2402);
  envelope strict (exactly 3 ctx fields, TxInfo tag 0 + 16 fields);
  older-port verdict is unit-success-only. Flipped pin: MA empty
  CONTEXT minting ACCEPT now compiles and gates (structural E2402
  and all XR/XA/MA-CORE fail-closed pins HOLD).

## M3 — Modules as files

DONE. Suite green except pre-existing fc05; R-A no-bind pin HOLDS.
7 new tests (`test_ep_m3_modules.ml`): fixture verdicts + order/type
proofs, tempdir Counter module, CU-146 + PingPong per-arm evals,
sibling-beats-embedded, nowhere-USES E2285, MODULE rejects
VALIDATOR.
- `Basic_module` (new): USES → sibling, embedded, mined; nowhere →
  located E2285. Provisional MODULE wrapper (existing sub-parsers).
  CONSTRs/FUNCTIONs merge (source first); RECORDs resolve DIMs
  ahead of mined. `check_with_filename` threads the directory.
- Shipped + embedded `src/adabasic/lib/VestingDatumV1.abas`; fixture
  resolves via the file, keeps all M2 verdicts.
- Bindless SELECT CASE REDEEMER with resolving labels → Select over
  synthesized `Redeemer_constr_tag` (R1 refuses, R2/named allow);
  general lowering decodes the tag. Bare+binds still needs the nest
  (noted boundary).
- Flipped pins: core digest →1cc09f45, check digest →fcd5e5a4
  (both additive). Corpus still 47/47, zero flips.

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

DEFERRED (sized, undersized as "(small)"): byte-identical fixture
reprint needs trivia (comments, blanks, layout) threaded lex→AST→
format + AST changes + format-suite re-pins. Proposal: attach
leading comments to statements in the parser, re-emit indented;
blank-line/layout fidelity explicitly out (formatter normalizes).
Check would then be comments-kept, not byte-identical — needs WO
clarification.

## Open problems

- Pre-existing fc05 "source map references" (extra signer_redeemer_0
  name); fails identically at base; route untouched by this lane.
- Role branching under R2 (WO asks for a proposal, no build):
  `WITH <ctx>.SCRIPT AS <PURPOSE>` narrowing inside ANY, reusing
  Match_as + the purpose-tag guard per arm; un-narrowed purpose-
  specific reads stay errors.
- New code ABAS-E2313 (M4; the M1 reservation): the shipped-module
  defect. Otherwise M1's E2310..12 stand; M2/M3/A-1/A-2 reuse
  E2401/E2218/E2207/E2285/E2101/E2402.
- Provisional spellings (each in one place): MODULE wrapper + USES
  order (`Basic_module`); R2 header (`Syntax_parser`, M1); DECLARE
  form (`Basic_plutus_v3`, M4).
- Rules tensions: earlier runs used `dune -j 8` (shared host; this
  run honored `-j 1` throughout); +~160 lines to `basic_check.ml`
  (+~40 CLI) although >1000 lines — the WO mandates checker/cascade
  behavior, so hooks stay minimal and local while new machinery
  lives in new modules.
- Commands: lane gate green-modulo-fc05 at M1/M2/M3/A-1/A-2/M4;
  corpus sweeps 36/0 → 47/47 (M2) → 47/47 (M3, A-1/A-2, M4);
  builds `dune build -j 1 …` (this run; earlier `-j 8`, see note).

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
