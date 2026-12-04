# LANE REPORT — M-C (cabol arithmetic operators: mul / div / mod)

Worktree `/Users/angerman/Projects/zw3rk/cabol-mc-gap01`, branch
`family/mc-gap01`. WO: `work-orders/WO-M-C.md`; laws:
`work-orders/COMMON-LAWS.md`. Branch point `ac04a625e` (the controller HEAD
at W2 dispatch, per `git log` of this worktree at lane start).

## 1. Summary

The COBOL word-form integer modulo is now part of the cabol arithmetic
expression grammar: `COMPUTE X = A MOD B` (and the same expression inside
`IF` conditions), the WO's design-constraint-1 spelling. `MOD` joins the
multiplicative precedence tier (`%left MULTIPLY DIVIDE MOD`), so
`A + B MOD 2` parses as `A + (B MOD 2)` and `A MOD 2 + B` as
`(A MOD B) + B`. The word form desugars at parse time to the canonical
`FUNCTION MOD-INTEGER(A, B)` operand tree — the two spellings share one
CPS lowering (`PMod` → UPLC `modInteger`) and compile to byte-identical
UPLC text (asserted by test).

The `*` and `/` glyph operators in COMPUTE expressions were already
shipped end-to-end at the lane base (GRAMMAR §5 `<term>`; `PMul`/`PDiv`
lowerings; the `test/contracts/arithmetic_proper.cabol` golden corpus
exercises `PRICE * TAX-RATE / 100`). This lane pins them with the
value-level evidence the DoD asks for (positive semantics incl. sign
behavior, through the real pipeline and the in-tree CEK) and pins the
zero-divisor law on both failing operators.

Division-by-zero law (WO design constraint 3), implemented halves:

- **Check time (literal zero):** `X MOD 0` / `X MOD ZERO` / `X MOD ZEROS`
  / `X MOD ZEROES` are refused at parse time with located `PARSE-040` at
  the MOD word — the word-form sibling of the validator's `STMT002`
  literal-zero lint for `/` (which lives in `src/validation/validator.ml`,
  outside this lane's ACL, unchanged, still covered by `reg_C03`).
- **Runtime (divisor = 0 from data):** both `/` and `MOD` abort the script
  — the compiled UPLC applies `quotientInteger`/`modInteger`, whose zero
  divisor fails builtin evaluation (CEK reference: `Failure` naming
  "divide by zero"). Fail-closed, never a default, never a partial
  program. Pinned by CEK tests on datum-driven zero divisors.
- **Compound operands:** `A MOD (B + 1)` / `(A + B) MOD 2` are refused with
  located `PARSE-039` naming the always-expressible temp rewrite
  (`COMPUTE WS-SUM = A + B.` then `WS-SUM MOD 2`); the desugar target
  carries operand-typed arguments, exactly like the FUNCTION spelling.

Additive-only: ocamllex longest-match keeps `MOD-INTEGER` (FUNCTION
spelling) and hyphenated identifiers (`WS-SUF-MOD`, corpus CU-228/229
style) single IDENTIFIER tokens — both guarded by tests. No existing
program's parse tree, check result, or compiled output changes: the
changed files are `src/parser/lexer.mll`, `src/parser/parser.mly`, plus
the three ACL test files. Zero `src/cps/` changes were needed (the
desugar reuses the shipped FUNCTION MOD-INTEGER lowering).

Files touched:

- `src/parser/lexer.mll` — `MOD` keyword (with a non-disturbance comment).
- `src/parser/parser.mly` — `MOD` token, multiplicative precedence tier,
  the desugar rule, the `mc_mod_operand`/`mc_desugar_mod` helpers, and
  `PARSE-039`/`PARSE-040` in the stable code registry.
- `test/test_call_statement.ml` — ten parse-level probes (below).
- `test/test_call_cps.ml` — thirteen CPS/codegen/CEK value probes.
- `test/test_features.ml` — four codegen builtin probes.
- `lode/language-family/gap-closure-2026-10-03/lanes/MC-REPORT.md` — this
  report.

Lane commits on `family/mc-gap01`:

1. `b189f9ef6` — gap-closure(M-C): COBOL word-form MOD in COMPUTE/IF
   arithmetic (lexer + parser + PARSE-040/039 + ten parse-level tests)
2. `1238909` — gap-closure(M-C): value-level arithmetic evidence through
   the full pipeline + CEK (thirteen probes in `test_call_cps.ml`)
3. `11d33178c` — gap-closure(M-C): codegen builtin probes for `*` `/` and
   word MOD (four probes in `test_features.ml`)
4. (this commit) — lane report

## 2. Semantics table

| Form | Surface spelling | Argument types | Return / effect | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|---|
| Word-form MOD (new) | `COMPUTE X = A MOD B.`; also inside `IF A MOD 2 IS EQUAL TO 0` conditions; `MOD` binds at the `*`/`/` tier | `A`, `B`: integer operands (identifier, qualified field, array element, integer literal, `ZERO`/`ZEROS`/`ZEROES`, `TRUE`/`FALSE` are all accepted by `operand` but only integer-valued operands are meaningful); no compound expressions | Integer; assignable via COMPUTE (incl. multi-target), comparable in conditions | Desugars at parse time to `FUNCTION MOD-INTEGER(A, B)`, lowering to CPS `PMod` → UPLC `modInteger` — Haskell `mod` semantics: the result takes the divisor's sign (`-7 MOD 2 = 1`, `7 MOD -2 = -1`) | Literal-zero divisor: refused at parse (`PARSE-040`, located at the MOD word); runtime zero divisor (from datum data): `modInteger` fails builtin evaluation → script rejects (fail-closed); compound operand: refused at parse (`PARSE-039` with the temp rewrite) |
| Multiply glyph (pre-existing, now evidence-pinned) | `COMPUTE X = A * B.` | integer operands; compound expressions allowed (full `arithmetic_expression`) | Integer | `AEBinary (_, Multiply, _)` → CPS `PMul` → UPLC `multiplyInteger`; constant operands fold (6*7 → 42) | No failure mode (total); datum operands unwrap with `UnIData` |
| Divide glyph (pre-existing, now evidence-pinned) | `COMPUTE X = A / B.` | integer operands; compound expressions allowed | Integer | `AEBinary (_, Divide, _)` → CPS `PDiv` → UPLC `quotientInteger` — **truncates toward zero** (Haskell `quot`): `-7 / 2 = -3`, `7 / -2 = -3` (floor `divideInteger` would give -4); constant operands fold via the optimizer's `Z.div` rule with its `min_int / -1` guard | Literal-zero divisor: validate-time `STMT002` (pre-existing, `src/validation/validator.ml`, outside ACL); runtime zero divisor: `quotientInteger` fails → script rejects (fail-closed, CEK-pinned) |
| FUNCTION spellings (pre-existing, regression-guarded) | `FUNCTION MOD-INTEGER(A, B)` / `QUOTIENT-INTEGER` / `REMAINDER-INTEGER` / `DIVIDE-INTEGER` | operands only | Integer | unchanged dispatch table (`transform_expr.ml`) | unchanged |

Sign-semantics choice, documented per WO constraint 2: cabol keeps the
shipped pairings — `/` = `quotientInteger` (truncating toward zero) and
word `MOD` = `modInteger` (Haskell mod, sign of divisor). The pair does
not satisfy `A = (A/B)*B + A MOD B` for mixed signs (quotient truncates,
mod floors); programs needing the consistent pairs use `FUNCTION
DIVIDE-INTEGER`/`MOD-INTEGER` (floor/sign-of-divisor quotient) or
`QUOTIENT-INTEGER`/`REMAINDER-INTEGER` (truncating/sign-of-dividend
remainder). The CEK sign matrix pins all four behaviors on concrete
inputs. (Note: WO constraint 2's parenthetical says "UPLC divideInteger
truncates toward zero" — the shipped code and the Plutus semantics are
the other way around (`divideInteger` floors, `quotientInteger`
truncates, per `src/backend/eval_reference.ml:632-655` and the
`src/uplc/codegen_textual.ml:112-114` comment); this report documents the
shipped behavior.)

## 3. Test evidence

All builds/tests serialized per the host-load law
(`DUNE_CACHE=enabled direnv exec . dune build -j 1` /
`... dune test -j 1`).

**(a) Parse-level (test/test_call_statement.ml, 14/14 green — 4
pre-existing CALL tests + 10 new):**

```
$ direnv exec . _build/default/test/test_call_statement.exe
..............
Ran: 14 tests in: 0.16 seconds.
OK
```

New cases: word form == FUNCTION form (AST tree equality);
desugar-target shape check (`OpFunctionCall ("MOD-INTEGER", [WS-N; 2])`);
multiplicative-tier precedence both directions; IF-condition shape
(`CondCompare` with the desugared call); `PARSE-040` located exactly at
the MOD word for `0`/`ZERO`/`ZEROS`/`ZEROES`; `PARSE-039` located at the
MOD word for compound left and right operands; `MOD-INTEGER` FUNCTION
spelling and `WS-SUF-MOD`-style hyphenated identifiers still parse
(keyword non-disturbance).

**(b) CPS / codegen-identity / CEK value level (test/test_call_cps.ml,
156/156 green — 143 pre-existing + 13 new):**

```
$ direnv exec . _build/default/test/test_call_cps.exe
Ran: 156 tests in: 0.57 seconds.
OK
```

New cases: word MOD lowers to `PMod` + `UnIData` on the datum operand;
`/` → `PDiv`, `*` → `PMul` (datum-driven operands defeat constant
folding); `COMPUTE WS-OUT = D-N MOD D-D` and the `FUNCTION MOD-INTEGER`
spelling compile to **byte-identical** `uplc_text`; sign matrix evaluated
through `Backend.Compile.compile_from_cps` +
`Eval_reference.run_applied` on a ScriptContext Data built to the
compiled V3 shape walk (TxInfo exactly 16 fields, SCRIPT-INFO tag 1
`[TxOutRef, Just datum]`, datum `Constr 0 [D-N; D-D]` — read off the
destructuring sequence of a compiled probe, documented in the test):
`6 * 7 = 42`; `7 MOD 2 = 1`; `-7 MOD 2 = 1` (sign of divisor;
`remainderInteger` would give -1); `7 MOD -2 = -1`; `-7 / 2 = -3` and
`7 / -2 = -3` (truncating; floor would give -4); `7 / 2 = 3`; runtime
zero divisor: `/` → CEK `Failure` naming "divide by zero", `MOD` → CEK
`Failure`; constant-route `7 MOD 2` really evaluates (no `ModInteger`
folding exists); IF evenness guard `D-N MOD 2 IS NOT EQUAL TO 0` accepts
D-N=8 and rejects D-N=7.

**(c) Codegen builtin level (test/test_features.ml, 22/22 green — 18
pre-existing + 4 new):**

```
$ direnv exec . _build/default/test/test_features.exe
......................
Ran: 22 tests in: 0.27 seconds.
OK
```

New cases walk the direct codegen entry
(`generate_validator_program_with_field_info`) for the expected UPLC
builtin: `*` → `multiplyInteger`, `/` → `quotientInteger`, word `MOD` →
`modInteger`, and word `MOD` inside an IF condition → `modInteger`.

**(d) Full build:** `DUNE_CACHE=enabled direnv exec . dune build -j 1` →
clean (exit 0).

**(e) Full suite:** `DUNE_CACHE=enabled direnv exec . dune test -j 1`,
run twice end-to-end (logs `/tmp/mc-probe/full-test-run.log`,
`full-test-run2.log`). `dune test` exits **1** both times, entirely due
to the six pre-existing suites recorded at the campaign base in
`lode/language-family/gap-closure-2026-10-03/base-test-failures.txt`:

```
constant provenance:6, constant provenance:7,
CPS producer seams:0, :1, :10, :11, :12, :13,
flagship-envelope:5,
test_blaster_theorem_keywords:2,
threshold-v2:15
```

The failing-signature sets of the two runs are identical
(`diff` of the extracted signatures: empty). **No NEW failing signature
vs the base record** — the merge gate the base file demands. My three ACL
suites are green inside the same capture (14 / 156 / 22 tests, OK).
`a4g-fc05-residual:12` and `pascard-pc03-installed-api:0` (the remaining
two base-recorded signatures) did not appear in either capture — those
suites did not run in this tree's `dune test`; not run here, reported as
such. Spot check of one drift-shaped failure confirms it is unrelated to
this lane: `test_blaster_theorem_keywords:2` is a Lean-source digest pin
("byte-identity pin for lean_source drifted ... update
pinned_ordinary_digests only with a reviewed reason"), on the Lean/SMT
side of the house.

## 4. Fixture pin check

Byte pins — before (`/tmp/mc-probe/pins-before.txt`, taken at lane start)
and after lane finish: **identical** (diff empty):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route exits after the lane (all five commands from COMMON-LAWS; each
exited 1 — the recorded pre-lock baseline rejection):

```
cabol    parse …cabol    → exit 1, CABOL-SYNTAX-ERROR at 10:36, "Unknown keyword '0'"
pascard  parse …pascard  → exit 1
adabasic parse …abas     → exit 1
karda    check …karda    → exit 1
cardalog check …clog      → exit 1
```

The cabol diagnostic reproduces the campaign baseline exactly
(`cabol.md` §"Surface-baseline caveat": `Error: Unknown keyword '0'` at
`10:36`). One caveat, honestly recorded: a first route-check attempt ran
while the full `dune test` held the build lock and failed with dune's
lock error (inconclusive exits); those attempts were discarded and the
checks above were re-run after the suite released the lock.

## 5. GAP-class retirement claim

Class: **GAP-ANALYSIS-2026-10-02 §5 "Arithmetic beyond +/-"** (343
cross-language hits; cabol census 77 per WO-M-C), priority row P2
"Arithmetic operators (mul/div/mod)".

This lane **narrows** the class for cabol (`.cabol` cells):

- Before the lane, cabol could spell `+ - * /` in COMPUTE expressions and
  modulo/division only through the `FUNCTION MOD-INTEGER`-family
  spellings (operands-only arguments). Corpus artifacts (CU-228/229,
  CU-023/024) used `FUNCTION MOD-INTEGER` to express parity/branch math.
- After the lane, the COBOL word form `MOD` is sanctioned surface in
  COMPUTE and IF expressions, with pinned sign semantics and the
  zero-divisor law on both failing operators. LIMITATIONS bullets of the
  shape "modulo/remainder not expressible in this language" (the
  arithmetic-beyond-+/- bullet family) can now be retired for cabol
  wherever `a MOD b` over integer operands suffices — the parity-check
  pattern `FUNCTION MOD-INTEGER(X, 2)` gains the idiomatic `X MOD 2`
  spelling (CBL register: COBOL word style).
- The residual restriction, for honest LIMITATIONS text: compound
  expressions cannot be passed to MOD inline (`(A + B) MOD 2` →
  `PARSE-039` with the always-expressible temp rewrite), and the
  `/`+`MOD` pair is a mixed truncate/floor pairing (the consistent pairs
  remain the FUNCTION spellings). Neither blocks the fee/price/bond
  census shapes (fee = price * qty, share = total / count, parity /
  bucket = n mod m over operands).

Whether the 77 cabol census hits actually retire is the controller's
re-verification sweep (the census ledgers are controller-only); this
report claims the surface + evidence, not the ledger outcome.

## 6. Uncertainties / findings

1. **ACL boundary honored by desugaring.** The direct implementation — a
   new `Mod` constructor on `arithmetic_op`
   (`src/common/ast.ml:77`) — would have touched `src/common/`, which is
   outside this lane's ACL, and would have rippled exhaustiveness edits
   into `src/cps/add_locations_enhanced.ml` and the pretty-printer. The
   parse-time desugar to the canonical `FUNCTION MOD-INTEGER` tree keeps
   every change inside `src/parser/` and gives tree-level identity with
   the FUNCTION spelling (tested). The controller may prefer the native
   constructor for a future expression-model lane; the desugar is
   strictly compatible with that refactor.
2. **Check-time asymmetry for literal zero.** `/`'s literal-zero lint is
   `STMT002` in `src/validation/validator.ml` (outside ACL — not
   extended, not touched); `MOD`'s is `PARSE-040` at parse time (inside
   this lane). Both are located and refuse the program; MOD's fires
   earlier on every route (parse), `/`'s at validate/compile. Extending
   `STMT002` to also cover a native MOD expression is moot while MOD
   desugars to a FUNCTION call, but would matter for the native-
   constructor refactor in (1).
3. **Pre-existing sourcemap naming bug (found, in-ACL, NOT fixed):**
   `src/cps/add_locations_enhanced.ml:64-72` maps the `Divide` operator
   to sourcemap builtin name `"divideInteger"`, but codegen emits
   `quotientInteger` for `PDiv` (`src/uplc/codegen_textual.ml:112-122`).
   A runtime division failure localized through the sourcemap would name
   the wrong builtin. Fixing it would drift the arithmetic sourcemap
   goldens (`test/golden/sourcemaps/arithmetic_proper/…`), which are
   outside this lane's ACL — left as a finding for a controller-owned
   golden-regen pass.
4. **`src/parser/parser.conflicts` is stale in-tree.** The committed file
   predates the current grammar (baseline had an RPAREN reduce/reduce
   signature the current grammar no longer produces). Verified by running
   `menhir --explain` on the pre-change `parser.mly` in a scratch dir:
   the base grammar already produces exactly the post-change summary
   (5 shift/reduce + 6 reduce/reduce states; 11 conflicts) — i.e. this
   lane introduces **zero new conflicts**, and the in-tree file was
   stale before the lane. Refreshing that committed artifact is
   controller housekeeping (the build regenerates it under
   `_build/`, and `git status` keeps it clean here).
5. **Full-suite exit code discipline.** The first full-suite capture was
   launched with the exit code swallowed by the harness wrapper; the
   suite was re-run end-to-end to capture `dune test` exiting 1 with
   exactly the base-recorded failure set (see §3e). Per the scheduling
   law nothing was weakened; the six failing suites are baseline/
   digest-exactness tests on the Blaster/Lean side, and one of them
   (test_blaster_theorem_keywords:2) was inspected to confirm the drift
   it reports is a Lean-source digest, not cabol surface.
6. **IF-body sentence periods.** Discovered while probing (pre-existing
   grammar behavior, not a lane regression): a statement inside
   `IF … END-IF` must not carry a sentence period (`FC03:63-67`
   exemplar shape). No existing test or fixture changed behavior.
7. **Concurrency note:** an M-K lane worktree was running its own
   serialized suite on this host during parts of this lane's runs; all
   recorded commands here were serialized (`-j 1`) and the two full-suite
   captures produced identical signature sets, so the results are
   contention-clean for determinism purposes.

## 7. REGISTER PROPOSAL

Amendment to `lode/language-family/corpus-translation-2026-09-17/sections/cabol.md` —
apply verbatim (controller-owned file; numbering continues after CBL-30):

---

**CBL-53 — COMPUTE arithmetic: glyph `*` and `/`, word `MOD`; zero-divisor
law.** Fee/price/bond arithmetic is expressed in COMPUTE expressions (and
the same expressions inside IF conditions) with the glyph operators
`COMPUTE WS-TOTAL = WS-PRICE * WS-QTY.` / `COMPUTE WS-SHARE = WS-POT /
WS-N.` and the COBOL word form `COMPUTE WS-PARITY = WS-N MOD 2.` — `MOD`
binds at the `*`/`/` tier, so `A + B MOD 2` is `A + (B MOD 2)`. Sign
semantics are fixed by the lowered builtins and must not be re-derived
per artifact: `/` truncates toward zero (`quotientInteger`), `MOD` takes
the divisor's sign (`modInteger`); for a consistent divide/mod pair on
possibly-negative operands use `FUNCTION DIVIDE-INTEGER`/`FUNCTION
MOD-INTEGER` (floor pair) or `FUNCTION QUOTIENT-INTEGER`/`FUNCTION
REMAINDER-INTEGER` (truncating pair) instead of mixing the glyph with
the word form. A literal-zero divisor never compiles: `X / 0` is the
validator's `STMT002` diagnostic, `X MOD 0` / `X MOD ZERO` is the
parser's located `PARSE-040`; a runtime zero divisor (from datum data)
fails the script on-chain — never write a guard that substitutes a
default value. `MOD` takes simple operands on both sides; compute a
compound sub-expression into a WORKING-STORAGE item first (the parser's
`PARSE-039` says so at the MOD word). DO (parity over a datum field,
CU-229 idiom):

```cobol
       COMPUTE WS-PARITY = WS-NIBBLE MOD 2.
       IF WS-PARITY IS EQUAL TO 0
          REJECT BECAUSE "even branch"
       END-IF.
```

DON'T: `COMPUTE X = ( WS-A + WS-B ) MOD 2.` (compound operand —
`PARSE-039`), `COMPUTE X = WS-N MOD 0.` (`PARSE-040`), `*` as a leading
comment asterisk after tokens on the same line (a `*` following any token
is MULTIPLY — full-line comments live in column 7, CBL-02/23), and
C-family spellings (`%`, `%%`, `**` — no exponentiation exists; CBL-25).

Also amend the CBL-25 list: strike nothing (word-form arithmetic was
never listed), but the CBL-26 gap-law citations for "modulo not
expressible" should now cite CBL-53 instead — modulo IS expressible as
`FUNCTION MOD-INTEGER` (pre-existing) and word `MOD` (this lane); what
remains a gap is only compound-operand MOD and arbitrary-precision floor
division spelled infix.

---
