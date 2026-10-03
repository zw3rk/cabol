# M-P lane review — pascard infix `*` / `div` / `mod` (gap-closure W2)

reviewer: GLM-5.3 (gap-closure w2 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-mp-gap01`, branch
`family/mp-gap01`, range `ac04a625e..HEAD` (3 commits: `43c207fdd`,
`727a30c0e`, `fc0abd174`). Reviewed against
`work-orders/COMMON-LAWS.md` and `work-orders/WO-M-P.md`.

## Verdict: ACCEPT

Three minor findings, none blocking; the controller may correct the two
report-prose items at merge or leave them noted here. No code defect
found; no law violation found; no hidden limitation found (every
admitted limitation in MP-REPORT.md §6 was independently verified true).

## Findings

1. **[minor — report accuracy]** The semantics table (MP-REPORT.md §2)
   overstates the accepted leaf set: it lists `Ctx.Redeemer.IntField(n)`
   and `Ctx.Redeemer.Tag` as arithmetic leaves, but a redeemer leaf
   inside an arithmetic tree refuses at check time on **both** routes —
   value route: `PASC-P5-E025` "the redeemer tag is unsupported in this
   position" (probe below, exit 1, located at 9:59;
   `src/pascard/value_predicates.ml:1291-1294` `check_int` recursion for
   `Int_arith` reaches the redeemer refusal); legacy route: the whole
   dynamic tree refuses `PASC-P5-E027` (`src/pascard/canonical_v2.ml:1910-1978`).
   The behavior is fail-closed and located (not a miscompile), and the
   REGISTER PROPOSAL text does not repeat the claim (its DO example uses
   datum leaves only), so the register paste is unaffected — but the §2
   argument-types cell should not promise redeemer-leaf arithmetic.
2. **[minor — report prose]** Slot-count inconsistency: the bridge wires
   **eight** Integer slots (`surface_bridge.ml` — `startsatorafter`,
   `startsafter`, `valuepaidtoatleast` amount, `outputpaysassetatleast`
   quantity, `assetpaidtoatleast`, `outputpayslovelaceatleast`,
   `mintsassetatleast`, `spendsassetatleast` bounds), while the report
   commit message and §2 say "the seven Integer operand positions listed
   in §1" even though §1 itself enumerates 2+1+5 = 8. Cosmetic.
3. **[minor — diagnostic precision]** A literal leaf inside a dynamic
   tree that violates the finite-range law reports the predicate's
   use-site span, not the leaf's own span
   (`src/pascard/surface_resolve.ml:1609-1618` — the `Int_arith` `leaf`
   recursion passes the outer `span` to `validate_finite`). The
   WO-demanded located diagnostics (literal-zero divisor, malformed
   uses) are exact; this is an inherited-precision footnote only.

## Checks run (all in the lane worktree, this session)

### A. Law compliance — PASS

- **ACL**: `git diff --stat ac04a625e..HEAD` — 15 files, all inside
  `src/pascard/`, `test/pascard/` (incl. `test/pascard/dune`), and
  `lanes/MP-REPORT.md`. No out-of-WO path, so no ACL-amendments entry is
  required (the report carries none). No ledger/corpus/`flake.nix`/
  `test/family/locked_fc01` path touched.
- **Fixture pins (run myself)**: `shasum -a 256` of the five locked
  fixtures at HEAD vs `git show ac04a625e:<path> | shasum -a 256` —
  byte-identical, and identical to the report §4 values, e.g.
  `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196
  family_vesting_claim.pascard`.
- **Route rejections (run myself)**: all five COMMON-LAWS commands exit
  1 — `cabol parse` 1, `pascard parse` 1, `adabasic parse` 1,
  `karda check` 1, `cardalog check` 1. The pascard rejection is the
  recorded pre-lock baseline `family_vesting_claim.pascard:2:5: error:
  [PASC-E2001] syntax error near unexpected token…`; the fixture
  contains no `*` bytes (`grep -n '\*'` on it: no matches), so the new
  STAR token cannot interact with it.
- **Commits**: `git log --format='%H%n%B'` over the range greps clean
  for `co-authored|generated-by|assisted-by|signed-off|tracer` (no
  matches). Plain author identity only.
- **No push**: `refs/heads/family/mp-gap01` has empty upstream;
  `origin/family/mp-gap01` does not exist.
- **Register**: `sections/pascard.md:365` still carries the un-amended
  PAS-15(11) row (lane did not edit register files); the REGISTER
  PROPOSAL quotes it accurately.

### B. Additive-only — PASS

- **Lexer**: base `lexer.mll` (at `ac04a625e`) has `| '+' { PLUS }` and
  no `*` rule — STAR is a genuinely new token; the `"(*"` block-comment
  rule precedes it and wins by longest match (`lexer.mll:157-159` vs
  `:194`). The first lane commit temporarily dropped PLUS and the second
  restored it (verified via `git show 43c207fdd:src/pascard/lexer.mll`
  — the report's §6.7 self-report is true); HEAD has both rules.
- **Rejected-stays-rejected probes (run myself, CLI)**:
  `OutputPaysLovelaceAtLeast(out_addr0, 2 + 3)` → exit 1,
  `PASC-P5-E010 expected ')'` at 9:61 (`+` is still not an operator);
  `CountUnique(… ) >= 2 * 1` → exit 1, `expected ';'` at 6:77
  (threshold stays literal-only).
- **Corpus spot-check (run myself)**: parsed five pre-existing pascard
  corpus artifacts from
  `examples/corpus-idiomatic/cardano-2026-08-29/` (note: the corpus root
  is `/Users/angerman/Projects/zw3rk/cabol/examples/…`, not the bare
  `zw3rk/examples/…` path) — CU-111, CU-108, CU-146, CU-116, CU-026 all
  exit 0 with the same `name:` mechanical diagnostic recorded in each
  unit's VERIFICATION.md (e.g. CU-111 records `exit: 0 /
  parsed-clean / name: OpshinExampleSimpleScript`).
- **No renumbering**: new constructors (`Arith`, `Int_arith`) are
  appended; `equal_int_operand` extended recursively; no positional
  field changed anywhere in the diff.

### C. Implementation correctness — PASS

- **Semantics-table claims vs substrate (verified by reading)**:
  `src/uplc/codegen_textual.ml:117-121` maps `PMul → MultiplyInteger`,
  `PDiv → QuotientInteger`, `PRemainder → RemainderInteger`; the
  resolve fold uses `Z.div`/`Z.rem` (`surface_resolve.ml:1427-1436`),
  the same truncating pair the reference evaluator implements
  (`src/backend/eval_reference.ml:643,647`; its header note at :221-223
  states divideInteger/modInteger floor, quotient/remainder truncate).
  The report's correction of the WO parenthetical is therefore right and
  matches the substrate's own DEF-A-01 note (`src/cps/optimize.ml:340-346`).
- **Division-by-zero law**: literal zero divisor → `PASC-P5-E026` via
  `add` (`surface_resolve.ml:1373-1381,1419-1436`), and any `add`
  diagnostic makes `resolve_v2…` return `Error` (`surface_resolve.ml:1961-1963`)
  — a check-time refusal, with an `Int_lit Z.zero` placeholder that
  avoids a resolve-time `Division_by_zero` exception. Computed zero
  divisor → CPS guard `PEq r 0 → TIf(reject, compute)`
  (`value_predicates.ml:830-900`), `reject_t` = `TLocated(span, TError msg)`
  with `file:line:col` in the message (`src/backend/cps_builder.ml:52-54`)
  — never a default. The UPLC `error` builtin is payload-less
  (`src/uplc/codegen_textual.ml:489-492`), exactly as report §6.3 admits.
- **Legacy-route refusal**: `first_legacy_arithmetic` + `PASC-P5-E027`
  pre-pass hooked in both `check_typed` and `compile_typed`'s
  `No_value_predicates` branch (`canonical_v2.ml:1910-1990,2028-2041`);
  mixed value+legacy programs are refused by `scan_program` (value route
  demands a flat value-guards-only body, `value_predicates.ml:603+`), so
  every placement of a dynamic tree is either lowered correctly or
  refused located — no silent path. Teaching-route totality arms are
  located backstops (`v2_teaching_core.ml:198-201`).
- **No swallowed errors**: the pure-term lookup now errors loudly on
  `Int_arith` ("lowering bug…", `value_predicates.ml:453-460`) instead
  of guessing; atom `Error` paths in `int_operand_value` reject at run
  time (pre-checked at check time).
- **Test files**: `git diff` on `test/pascard/` shows only additions
  (new `test_mp_arith.ml`, new dune stanza) — no reductions anywhere.

### D. Test quality — PASS (suite run myself)

- Command: `DUNE_CACHE=enabled direnv exec . dune test -j 1
  test/pascard` (language-scoped; the controller runs the full
  serialized suite at merge). Build first:
  `DUNE_CACHE=enabled direnv exec . dune build -j 1` — green.
- Scope result: exit 1 with **exactly the recorded base failure
  signatures in scope** (`lode/language-family/gap-closure-2026-10-03/
  base-test-failures.txt`): `flagship-envelope:5`,
  `threshold-v2:15`, `pascard-pc03-installed-api:0` — the last still
  the same single case (`Ran: 3 … Failures: 1`, case 0 "Lower and
  Pascard CMI digests match approved PC-03", raised at
  `test_pc03_installed_api.ml:199-203`). **Zero new failing
  signatures.**
- New suite explicitly:
  `DUNE_CACHE=enabled direnv exec . dune exec test/pascard/test_mp_arith.exe`
  → tail: `Ran: 12 tests in: 0.48 seconds.` / `OK`.
- Legacy pascard suite explicitly:
  `… dune exec test/pascard/test_pascard.exe` → `Ran: 414 tests in:
  3.33 seconds.` / `OK` (confirms the PLUS restoration).
- Test content is genuinely value-level: compile through
  `Canonical_v2.compile_source` + evaluate on concrete
  `Sc_fixture` ScriptContexts with accept/reject boundaries at the
  exact computed value (e.g. `(-7 div 2) * -2 = 6`: accept at 6, reject
  at 5 — a floor-semantics bound of 8 would reject both), sign quadrants
  for div and mod, runtime zero-divisor rejects with non-zero controls,
  located check-time diagnostics (`PASC-P5-E026/E009/E027` line-asserted;
  parse positions col-asserted), fold-vs-dynamic residual distinction
  (`multiplyInteger` present/absent), and additive controls (plain
  operands, FC05 vault). This satisfies the WO's definition of done
  (a)–(c).

### Report honesty — PASS

All §6 admissions verified true: the PLUS lexer regression and
in-lane fix (commit inspection), the seam-backed E027 refusal (abstract
`Residual_sc_fragment`, no raw-term constructor — consistent with the
module's own header comment), the payload-less runtime error
(`codegen_textual.ml:489-492`), the literal-only slots (probed), the
no-parens grammar (tests exercise chain order), and the skipped
`make test-golden-uplc`/`compile-examples` (both cover the CABOL
pipeline; no pascard golden corpus exists — `find test -name "*.uplc"
-path "*pascard*"` is empty). Census citations check out
(`GAP-ANALYSIS-2026-10-02.md:43,229`). The only report inaccuracy found
is finding 1 above (redeemer leaves in §2's argument-types cell), which
is a prose overstatement of a fail-closed refusal, not a hidden
miscompile.
