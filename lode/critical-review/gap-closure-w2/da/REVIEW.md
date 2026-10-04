# Lane D-A review — gap-closure W2 (adabasic output-datum / continuation reads)

reviewer: GLM-5.3 (gap-closure w2 lane review, fresh context)

## Verdict: ACCEPT

Three minor, non-blocking findings (below). No law violations, the surface is
genuinely additive-only, the lowering is fail-closed on every malformed-data
path the WO names, and the value-level tests assert real semantics through
the reference CEK with exact-position diagnostics. The author's report is
honest: every material claim I spot-checked reproduced exactly (digests,
route exits, advisory numbers, collision note, dependency notes, register
numbering).

Scope reviewed: `ac04a625ecd12eba89f9ddd314b8e6dce8824bee..HEAD` on
`family/da-gap01` (commits `9708eb4c4`, `93008cb3b`, `8740c1f5b`), worktree
`/Users/angerman/Projects/zw3rk/cabol-da-gap01`.

## A. Law compliance — PASS

- **ACL**: `git diff --name-only` over the range lists exactly 15 files:
  12 under `src/adabasic/`, 2 under `test/adabasic/`, and the report file
  `lode/language-family/gap-closure-2026-10-03/lanes/DA-REPORT.md` — the
  WO-D-A ACL verbatim. No out-of-WO path exists, so no ACL-amendment entry
  is needed and none is claimed. Campaign ledgers, `corpus-idiomatic/`,
  `examples/corpus-idiomatic/`, `test/family/locked_fc01/`, `flake.nix`:
  untouched (not in the diff).
- **Fixture pins** (ran myself, COMMON-LAWS commands): digests
  `e04afa5e…379e3c` (.cabol), `3a8ae2ce…36196` (.pascard),
  `964b9604…649d9` (.abas), `ad279f33…6153` (.karda), `a806be07…2ff5`
  (.clog) — byte-identical to the report's table; no fixture file appears
  in the diff. Route rejections, all exit 1 with the recorded diagnostics:
  `cabol parse` → `CABOL-SYNTAX-ERROR` 10:36; `pascard parse` →
  `PASC-E2001` at 2:5; `adabasic parse` → `[ABAS-E2101] TARGET requires a
  dotted target name` at 2:1; `karda check` → syntax error 1:1;
  `cardalog check` → `CLOG-LC2-E-PARSE` 1:33.
- **Commits**: full `git log --format=full` bodies grepped for
  `co-authored|generated-by|assisted-by` — no match (grep exit 1). Plain
  author identity only.
- **No push**: `refs/heads/family/da-gap01` has empty upstream;
  `branch.family/da-gap01.remote` unconfigured.

## B. Additive-only — PASS

- **No parser/syntax file is touched** (diff names); the two new forms parse
  as ordinary function calls and resolve only at
  `Basic_check_intrinsic.check_call` (`src/adabasic/basic_check_intrinsic.ml:986-989`
  region), appended after `output_paid_any_asset` and before the
  unknown-intrinsic fallback. Before this lane both callee names hit that
  fallback ("unknown AdaBasic intrinsic"), so the dispatch-slot insertion in
  `adabasic_canonical_cli.ml` (between the V-A route and the purpose split,
  `src/adabasic/adabasic_canonical_cli.ml:1144-1156`) cannot capture any
  previously-compiling body.
- **Corpus spot-checks** (ran myself, read-only against
  `examples/corpus-idiomatic/cardano-2026-08-29/`): five adabasic units,
  each reproducing its VERIFICATION.md recorded baseline exactly (exit 1,
  `[ABAS-E2101]`, same line:col): CU-001 31:1, CU-017 28:1, CU-021 43:1,
  CU-025 42:1, CU-033 35:1.
- **Existing accepted surface**: the pre-existing route-neighbor suites pass
  (V-A 10/10, R-A 12/12 — see D), and `dune runtest -j 1 test/adabasic`
  exits 0 across the whole directory.
- **No test weakening**: `git diff --numstat` over `test/` shows
  `8 0 test/adabasic/dune` and `561 0 test/adabasic/test_da_continuation_datum.ml`
  — additions only, zero deleted lines repo-wide.

## C. Implementation correctness — PASS (3 minor findings)

Full diff read. The lowering (`src/adabasic/basic_datum_residual.ml`) walks
ScriptContext→TxInfo→outputs through the shared kernel layout constants
(`Cabol_kernel.Script_context.Layout`, delegating to
`src/common/plutus_v3.ml`: OutputDatum 0/1/2, TxOut Constr 0 fields
0..3, ScriptInfo Spending tag 1, Maybe just/nothing) — the same constants
the shared fixture builder uses, and the CEK tests exercise the walk
end-to-end. Every malformed-data path errors (fail-closed reject): NoDatum /
DatumHash on a matching-party output (`basic_datum_residual.ml:607-609`),
wrong inner tag (:615-621), wrong arity via `exact_list` (:622-623), field
decode via `PUnIData`/`PUnBData` (:585-600). The `>=` is inclusive
(`PLte(bound, field)`, :588); a well-shaped unsatisfied field continues the
scan (`continue_:(advance acc)`, :665); exhausting outputs rejects
(`on_nil → error`, :649); the 8-output walk bound overflows rather than
truncates (`bounded_fold`, :224-274 — exactly-8 lists do not overflow; the
9th element does). Bounds read from datum fields carry the runtime
non-negative guard (:206-213, wired :722-730). `Z.to_int tag` at :616 is
safe because `check_continuation_shape` rejects non-`fits_int` tags at
check. Check-side located diagnostics ABAS-E2262..E2271 are free codes
(`git grep` at the base commit: no match, exit 1) and the report's admitted
E2253-55 collision between lane V-A and the redeemer-SELECT checker is real
at base (`basic_check.ml:40-42` vs `basic_check_intrinsic.ml:63`).

### Findings

1. **minor — diagnostic message with an embedded newline.**
   `src/adabasic/basic_datum_residual.ml:427-428`: `resolve_bound`'s
   final refusal message is a multi-line OCaml string literal, so the
   rendered diagnostic contains a raw newline plus twelve spaces
   mid-sentence ("…literal or an\n            Integer/PosixTime…").
   Cosmetic; the path still fails closed with a located error (reachable
   only via an Integer/PosixTime-typed operand that is neither literal nor
   datum-field Name — e.g. a parenthesized binary expression surviving
   check).
2. **minor — runtime non-negative bound guard has no CEK-level test.**
   The guard (`basic_datum_residual.ml:206-213`, applied at :726 for
   `Int_var` bounds) is code-verified but unexercised: every CEK test bound
   is non-negative (`test/adabasic/test_da_continuation_datum.ml:255-297`).
   The compile-time negative-literal refusal (ABAS-E2269) is tested
   (:525-528). A one-case addition (own-datum `LockUntil` negative →
   reject) would close the gap; not a WO definition-of-done item (missing
   datum / wrong tag are the demanded fail-closed tests, and both are
   present and pass).
3. **minor/observation — FUNCTION-name reservation edge.**
   `src/adabasic/basic_check_intrinsic.ml:262-274` reserves the two callee
   names as FUNCTION collisions, so a *never-called* user FUNCTION declared
   with exactly one of these names (previously a dead declaration that
   compiled) now errors. This is the identical reservation pattern every
   prior intrinsic — including merged lane V-A's four — already
   established, and such a name was never callable as a user function
   (calls resolve through the intrinsic checker). Not a regression in
   practice; recorded for completeness.

### Honesty of DA-REPORT.md

Every spot-checked claim reproduced: files/commits lists match the diff;
"8 tests OK" matches my rerun; fixture digests and route exits match mine;
`src/family_datums/` is indeed absent (`ls` exit 2) so the D-S dependency
note is genuine; the I-* note matches the code (the scan keys on the
datum's party; a script-credential output is skipped, never read —
`basic_datum_residual.ml:334-339`); finding 5's advisory numbers are exact
— my probe compile of a D-A body emits `BE-UPLC-STRUCT-W` "Deep nesting
detected: 114 levels" and "Excessive builtin applications: 137", the two
numbers the report quotes. GAP-ANALYSIS §1 class 4 and the P1 backlog row
exist as cited
(`corpus-translation-2026-09-17/GAP-ANALYSIS-2026-10-02.md:40,227`);
`base-test-failures.txt` holds the 13 recorded signatures including the two
the report says now pass; the register currently ends at ABA-24, so the
ABA-25 proposal numbering is correct, and the register files were not
edited by the lane. No hidden limitation found in the diff.

## D. Test quality — PASS (commands I ran)

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- `DUNE_CACHE=enabled direnv exec . dune runtest -j 1 test/adabasic` →
  exit 0 (whole adabasic scope, dune-cached where inputs unchanged).
- Direct fresh runs of the three OUnit suites in the scope
  (`DUNE_CACHE=enabled direnv exec . dune exec ./test/adabasic/<name>.exe`):

  ```
  test_da_continuation_datum exit: 0
  Ran: 8 tests in: 0.17 seconds.
  OK
  test_va_value_predicates exit: 0
  Ran: 10 tests in: 0.26 seconds.
  OK
  test_ra_select_case_binds exit: 0
  Ran: 12 tests in: 0.18 seconds.
  OK
  ```

- Probe compile through the installed CLI
  (`dune exec adabasic -- compile /tmp/da-rev-probe.abas`): exit 0, real
  UPLC artifact with the `adabasic_datum_*` binders, plus the two
  pre-existing `BE-UPLC-STRUCT-W` advisories quoted above.
- **Not run by me**: the whole-repo `dune test -j 1` (the controller's
  serialized merge gate per my instructions); the author's full-suite
  capture and its base-checkout cross-check were not re-executed, only
  reconciled against `base-test-failures.txt` (consistent).

Test quality assessment: the suite is value-level, not structural smoke —
concrete chain-shaped ScriptContext Data through the reference CEK with
accept/reject sides (inclusive-`>=`, scan-continues, other-party
non-count, literal operands, party continuity, partial-bytes reject);
a fail-closed family (NoDatum, DatumHash, wrong tag, wrong arity, wrong
field type both variants, 9th-output overflow unreachable,
script-credential skip); a mixed D-A/CONTEXT body failing closed with the
CONTEXT route's located diagnostic; and 11 exact code+line+column
diagnostic assertions. Goldens: adabasic has no existing golden `.uplc`
corpus (`find` in `test/adabasic` and `examples/adabasic`: zero `.uplc`
files), so the conditional golden requirement does not apply.

## Checks not run / limits

- Full-repo suite and the author's base-commit scratch rerun: not re-run
  (see D); reconciled against the campaign record only.
- The Maybe/OutputDatum tag *values* are taken from the shared substrate
  (`src/common/plutus_v3.ml`) as all merged lanes do; their faithfulness to
  the live chain is a substrate-level question outside this lane's diff —
  the tests are self-consistent with the shared fixture builder and layout.
