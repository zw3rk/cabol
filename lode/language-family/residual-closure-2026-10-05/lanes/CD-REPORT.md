# Lane CD report — residual-closure 2026-10-05, stage R1

Lane: CD — cabol defect: uncaught `int_of_string` on 2^63-1 literal (CU-130).
Worktree `/Users/angerman/Projects/zw3rk/cabol-cd-res01`, branch
`family/cd-res01`, branch point c28eeb4ee (R0 baseline). Row input:
class card `CABOL-CRASH-INT-OF-STRING` +
`CU-130-spectrum-finance-cardano-dex` row detail in
`lode/language-family/gap-closure-2026-10-03/residuals-report.html`.

## Summary

One row (CU-130), one defect-class residual. Chose the **located
refusal** fix (the work order's sanctioned alternative to Z-parse) and
drove the row to `accepted`: the artifact's literal is rewritten into
the sanctioned in-range range and the route exits 0. The compiler no
longer crashes on ANY source-text integer — the two lexer crash sites
are range-guarded, and the one same-class site found in the CPS layer
(PIC repetition count) is guarded too.

## Chosen fix and justification

The work order offers: (preferred) Z-parse integer literals so 2^63-1
parses with its exact value, or (alternative) a located refusal naming
the range boundary. **I implemented the located refusal.** Justification:

- The frontend operand carrier is `OpInteger of integer` with
  `type integer = int` (`src/common/ast.ml:33,98`) — `src/common/` is
  outside this lane's ACL (`WO-CD.md` ACL: `src/parser/`, `src/cps/`,
  listed test files, own-row artifacts). Carrying 2^63-1 with exact
  value requires a new big-int operand constructor there, plus a
  lowering path; the CPS/backend side is already bignum-ready
  (`Cps_ast.VInteger of Z.t`, `src/cps/cps_ast.ml:22`;
  `codegen_textual.ml:214` `VInteger z -> Constant (Integer z)`), so a
  future lane with common-AST access can land Z-parse without touching
  the backend.
- The class card's sanctioned interim form for the artifact is
  literally "a literal within ±(2^62-1)", which the refusal fix
  enforces mechanically.

Range decision: the bound is **symmetric ±(2^62-1)**
(-4611686018427387903 .. 4611686018427387903), matching the campaign's
interim sanctioned range exactly. Note the 63-bit OCaml carrier's true
floor is -2^62; the symmetric language rule refuses that one extra
representable value with a located diagnostic (before the fix it
crashed). Recorded here so a future Z-parse lane has the full picture.

## Changes

- `src/parser/lexer.mll` — new `integer_literal_of_digits`
  (~line 115-180): strips `_` separators/leading zeros, bounds the
  magnitude by exact decimal string comparison against
  `"4611686018427387903"` (no bignum dependency added to the parser
  library), and on overflow raises `LexError` AT THE LITERAL's start
  position with the digit run, both bounds, and the sanctioned
  alternates in the message. Wired into both former crash sites:
  the digit-run rule and the `'-' digit` negative-literal rule.
  In-range programs keep byte-identical lexing (same lexeme, same
  token, same positions).
- `src/cps/transform.ml` — `check_pic_value_mismatch`/`pic_width`
  (~line 4735): the picture repetition count is an integer spelled in
  the source and `PIC X(<20+ digits>)` crashed the same way
  (unguarded `int_of_string` on the count). Now `int_of_string_opt`
  with a located `Transform_error.Located` refusal on the same
  ±(2^62-1) bound. Same defect class, found during the fix; within
  this lane's ACL.
- `test/test_features.ml` — 6 new tests (below). No existing test
  modified.
- Artifact + unit docs (own row): `CU-130-….cabol` literal rewrite +
  banner deviation note; `VERIFICATION.md` `## R1 CD provenance`;
  `LIMITATIONS.md` cabol arithmetic-width entry updated.

## Semantics table (range law)

| Input (source text) | Before | After |
|---|---|---|
| digit run, \|v\| ≤ 2^62-1 | parses, exact int | unchanged (same token, same positions) |
| `-` + digit run in literal position, \|v\| ≤ 2^62-1 | parses, exact negative int | unchanged |
| `9223372036854775807` (2^63-1, the CU-130 literal) | uncaught `Failure "int_of_string"` rendered as bare `path:362:35: int_of_string` | located `[CABOL-LEXICAL-ERROR]` at the literal, message names the literal, -4611686018427387903..4611686018427387903, and the datum/redeemer alternate |
| any magnitude > 2^62-1, either sign (incl. `-2^62`, which the carrier could hold) | uncaught crash | same located refusal (symmetric bound) |
| underscore-separated overflow (`9_223_…`) | uncaught crash | same located refusal (separators stripped before the bound check) |
| `PIC X(<count>)` with count > 2^62-1 (compile path) | uncaught crash | located `Transform_error` "picture repetition count is out of range …" |

No new accepted surface: every behavior that parsed before parses
identically; every crash became a refusal. Values beyond the range
must ride as data (datum/redeemer operand — UPLC integers are unbounded
at runtime) or be composed arithmetically from in-range literals:
`COMPUTE WS-X = 4611686018427387903 * 2 + 1` compiles to
`(con integer 4611686018427387903)` + `multiplyInteger` + `addInteger`
(verified live via `dune exec cabol -- compile` — no compile-time
folding; `AEBinary` lowers to runtime primops,
`src/cps/transform_expr.ml:2051`), i.e. exact 2^63-1 at runtime.

## Test evidence

Six new OUnit2 tests in `test/test_features.ml` (names as registered,
`-list-test` output):

- `CU-130 exact 2^63-1 literal is a located range refusal` — the
  regression literal through `Parse.parse_string`: Error result (never
  raises), `diagnostic_code = Some "CABOL-LEXICAL-ERROR"`, line 13 /
  column 9 (the literal), message contains the digit run, the bound
  4611686018427387903, and "datum/redeemer operand".
- `CU-130 negative overflow is a located range refusal` — the `'-'`
  digits rule.
- `CU-130 first out-of-range values on both sides are located refusals`
  — ±4611686018427387904.
- `CU-130 underscore separators cannot dodge the literal bound`.
- `CU-130 in-range boundary literals compile to exact UPLC constants`
  — value-level: ±4611686018427387903 through parse → CPS →
  `generate_validator_program_with_field_info`, asserting
  `(con integer 4611686018427387903)` / `(con integer
  -4611686018427387903)` in the rendered UPLC term.
- `CU-130 PIC repetition overflow is a located transform refusal` —
  asserts the typed `Transform_error.Located`, and explicitly fails if
  a bare `Failure` (the old crash) escapes.

Run (this worktree, serialized):

```
$ dune exec test/test_features.exe -- -verbose true
… Test CABOL Tests:28:CU-130 exact 2^63-1 literal is a located range refusal is successful.
… Test CABOL Tests:29:CU-130 negative overflow is a located range refusal is successful.
… (30–33 likewise successful)
Ran: 34 tests in: 0.20 seconds. Errors: 0.
```

Route boundary probes through the real CLI (`dune exec cabol -- parse`,
one minimal contract per value): +4611686018427387903 → exit 0;
-4611686018427387903 → exit 0; `9_2_2` → exit 0;
+4611686018427387904 / -4611686018427387904 / 9223372036854775807 /
-9223372036854775807 → exit 1 with the located
`[CABOL-LEXICAL-ERROR] … out of range` diagnostic naming the exact
literal and both bounds.

## CU-130 row: before / after

Before (worktree base, confirmed live this session):

```
$ dune exec cabol -- parse examples/…/CU-130-spectrum-finance-cardano-dex.cabol
…:362:35: int_of_string
 362 |            MOVE 9223372036854775807 TO WS-MAX-LQ-CAP
     |                                   ^
exit 1
```

Compiler fix landed (same artifact, pre-rewrite) — the crash became the
located refusal (exit 1, `[CABOL-LEXICAL-ERROR] …:362:16`, message
names 9223372036854775807 and both bounds). After the sanctioned
rewrite (`MOVE 4611686018427387903 TO WS-MAX-LQ-CAP` + banner
deviation note):

```
$ dune exec cabol -- parse examples/…/CU-130-spectrum-finance-cardano-dex.cabol
Successfully parsed: examples/…/CU-130-spectrum-finance-cardano-dex.cabol
Contract: CU-130-SPECTRUM-POOL
exit 0
```

Disposition: **accepted** (see `CD-dispositions.json`).

## Gates

- **Fixture pins** — before and after, identical to
  `fixture-pins-stage0.txt` and to each other; route exits before =
  after = 0 on all five:
  ```
  e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  …cabol
  3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  …pascard
  964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  …abas
  ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  …karda
  a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  …clog
  ```
- **Full `dune build -j 1`** exit 0. **Full `dune test -j 1`** run
  twice; failure signatures extracted and diffed against
  `base-test-failures.txt`:
  - Run 1: 18 signatures, 17 = base ledger exactly; 1 new:
    `reg-c07-lexer-columns:16`.
  - Run 2: 18 signatures, 17 = base ledger exactly; 1 new:
    `reg-c07-lexer-columns:15`.
  - The `reg-c07` signature is a **pre-existing flake, proven at my
    base commit** per the lane law: the two FIX3 tests
    (`test/reg_C07_lexer_columns.ml:689-698`) write the SAME temp file
    (`reg-c07-fix3.cabol`) and race under OUnit's default parallel
    runner — the failing case flips between :15/:16 across runs
    (nondeterminism). At base c28eeb4ee (detached checkout in this
    worktree, rebuilt, 6 parallel runs) the IDENTICAL signature fired
    twice (`reg-c07-lexer-columns:16:FIX3: preprocessed PARSE-004
    points at typo token`); with `-runner sequential` the suite passes
    3/3 on my HEAD (17/17 OK each). My change is not in the causal
    path: PARSE-004/PARSE-038 are grammar-action diagnostics unrelated
    to integer literals. No NEW failure signature attributable to this
    lane.
- **Route sweep** — `python3 scripts/test/family/route_sweep.py
  --langs cabol --out …`:
  ```
  sweep: 154 rows  HOLD 153  IMPROVE 1  REGRESS 0
  ```
  The single IMPROVE is CU-130 (recorded parse-rejected-route-prelock
  1 → current 0) — the expected flip. 0 REGRESS; exit 0.
- **int_of_string audit** — remaining raw `int_of_string` in the cabol
  frontend after the fix: the lexer helper's own post-verification call
  (cannot fail: magnitude pre-checked ≤ 2^62-1) and
  `src/cps/transform.ml:2488` (inside `try … with Failure _`). All
  other sites are `int_of_string_opt` or guarded. The frontend cannot
  crash with uncaught `int_of_string` on source text.

## Uncertainties / findings

1. The symmetric bound refuses -4611686018427387904 (-2^62) although
   the 63-bit carrier could hold it. Deliberate: one stated rule
   (|literal| ≤ 2^62-1) matching the campaign's sanctioned-range note;
   the refusal is located, not a crash. If the controller prefers the
   carrier-exact floor (-2^62), it is a one-line bound change in
   `integer_literal_of_digits` plus the negative-bound branch in the
   message.
2. The preprocessed-path column for the refusal reports the literal's
   0-based start column via the standard `LexError` arm
   (`parse.ml:177` position remap) — same rendering path as every
   other lexer diagnostic (hex literal, unterminated string). The
   pre-rewrite CU-130 diagnostic read `362:16` (0-based col of the
   literal's first digit); the old crash read `362:35` only because
   the `Failure` escaped mid-lexeme at the run's END.
3. The full `dune test` gate fires the `reg-c07` FIX3 temp-file race
   stochastically (~1/3–2/3 of runs under the default parallel runner)
   on base AND on this branch. Recorded as a pre-existing flake with
   the base-commit proof above; fixing the race (unique temp names or
   a shared mutex) belongs to the substrate owner, not this lane — I
   did not touch `test/reg_C07_lexer_columns.ml` (outside my ACL).
4. The CU-130 pascard/abas/karda/clog siblings were not touched (other
   lanes' files; karda emits `VInteger` bignums natively, so the
   19-digit constant is a cabol-frontend-only gap).

## REGISTER PROPOSAL

Verbatim-ready for
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`
(controller-owned; numbering continues after CBL-35 — CBL-31/32/33 are
taken by W1/W2/QR rows, CBL-34/35 by GB-cabol/XR-cabol — renumber as
needed).

---

**CBL-36 — Integer literal range: ±(2^62-1); overflow is a located
refusal, never a crash.** CABOL integer literals (decimal digit runs,
optional `_` separators, optional `-` in literal position) must denote
a value between -4611686018427387903 and 4611686018427387903
(±(2^62-1), the 63-bit integer path's bound). A literal beyond the
bound is refused at the literal with a located
`[CABOL-LEXICAL-ERROR]` diagnostic that names the digit run and the
boundary (before 2026-10-07 the compiler crashed with a bare
`int_of_string` — the CU-130 defect). The picture repetition count in
`PIC X(9(…))`-style clauses is bounded by the same rule (located
transform refusal). Values beyond the range are carried as data — read
from a datum/redeemer operand (runtime UPLC integers are unbounded) —
or composed arithmetically from in-range literals: runtime
`addInteger`/`multiplyInteger` are exact bignums, so
`COMPUTE WS-BIG = 4611686018427387903 * 2 + 1` holds 2^63-1 exactly.
The declared PIC width does not clamp or wrap an over-wide literal
(`S9(18)` stores what it is given; width honesty is the program's
duty, cf. the CBL-22 arithmetic-width note).

DO (Spectrum Finance maxLqCap, source value 0x7fffffffffffffff):

```cobol
      * exact 2^63-1 at runtime from in-range literals:
       COMPUTE WS-MAX-LQ-CAP = 4611686018427387903 * 2 + 1.
```

DON'T: `MOVE 9223372036854775807 TO WS-MAX-LQ-CAP` (located refusal —
and a compiler crash before the CU-130 fix); `PIC X(99999999999999999999)`
(located refusal — repetition counts obey the same bound); expecting a
narrow `PIC` to truncate a wide literal into range.

---

Commits on `family/cd-res01` (this worktree):

1. `b2e1261f7` — compiler fix: lexer range guard (both literal rules) +
   PIC-count same-class guard + 6 CU-130 tests (suite 34/34 green).
2. `8bbc534ac` — CU-130 artifact literal rewrite into the sanctioned
   range + banner deviation note + VERIFICATION.md provenance +
   LIMITATIONS.md arithmetic-width update.
3. (this commit) — lane report + dispositions.
