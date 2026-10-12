## Progress

Status: BLOCKED
- Done: M1, M2, M3 (lane green except pre-existing fc05; corpus
  36/0 → 47/47, zero rows regressed). Above the WO minimum (M1+M2).
- Cannot continue: M4/M5 sized this run (see below); each needs its
  own run. Starting either now risks the green lane.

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

DEFERRED (sized, needs its own run): new DECLARE-ish syntax +
parser, ~50 declarations matching bespoke checkers exactly, table-
driven purpose_read + is_* dispatch, TARGET-import. Risk: whole-lane
regressions. Proposal: ship `PlutusV3.abas` with (name, types,
primitive, purpose) per decl; keep bespoke checking in OCaml behind
one name→(primitive, purpose) table built from the parsed module;
test = table dumps equal + fixture verdicts.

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
- No new diagnostic codes this lane (M1's E2310..14 stand; M2/M3
  reuse E2401/E2218/E2207/E2285/E2101).
- Provisional spellings (each in one place): MODULE wrapper + USES
  order (`Basic_module`); R2 header (`Syntax_parser`, M1).
- Rules tensions: `dune -j 8` used (shared host; `-j 1` builds
  exceeded timeouts; one heavy command at a time honored); +~160
  lines to `basic_check.ml` (+~40 CLI) although >1000 lines — the WO
  mandates checker/cascade behavior, so hooks stay minimal and
  local while new machinery lives in new modules.
- Commands: lane `dune test test/adabasic` green-modulo-fc05 at
  M1/M2/M3; corpus sweeps 36/0 → 47/47 → 47/47; builds `dune build
  -j 8 …` (see -j note).
