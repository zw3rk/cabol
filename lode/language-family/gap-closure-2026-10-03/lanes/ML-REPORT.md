# M-L lane report — cardalog arithmetic operators (mul/div/mod)

Lane: **M-L** (`family/ml-gap01`, worktree `cabol-ml-gap01`), work order
`lode/language-family/gap-closure-2026-10-03/work-orders/WO-M-L.md`, common
laws `work-orders/COMMON-LAWS.md`. Implementing worker: GLM-5.3-Flash.
Date: 2026-10-04.

## 1. Summary

Closed the cardalog half of the **arithmetic-beyond-addsub** gap class
(census: 77 hits; cardalog 21) with three reserved integer **evaluation
builtins** in rule bodies, on the exact `count`/`sum` builtin precedent
(reserved names, checked goal marker, planner-certified evidence,
reference-executed semantics):

```
mul(Left, Right, Product)
div(Left, Right, Quotient)
mod(Left, Right, Remainder)
```

Both operands must be ground **before** the goal (bound variables or
integer literals — CLG-07 "arithmetic after grounding"); the third
position is a **fresh, unbound Integer variable the goal binds**, so the
derived value feeds a later `>=`/`<=` comparison exactly like the `sum/3`
result does (`sum(tx_output(Ben, Amount), Amount, Paid), Paid >= Minimum`
is the registered precedent this extends). No Prolog `is/2` import — the
form is a checked evaluation goal, not an expression evaluator. Integers
only (CBL-25 family law: no floats); no exponentiation; no new
comparisons.

Files touched:
`src/cardalog/{syntax.ml,.mli,checked.ml,.mli,planner_types.ml,planner.mli,planner.ml,planner_schedule.ml,reference_types.ml,reference_runtime.ml,reference_aggregate.ml,reference_executor.ml,.mli,cardalog_tooling.ml,fc03_live_plan.ml,fc05_cancel_plan.ml,fc05_dispatch_plan.ml}`,
`test/cardalog/{test_arithmetic.ml (new),test_checked.ml,test_reference_executor.ml,test_ox_h11_installed_client.ml,dune}`.

Lane commits (on `family/ml-gap01`):

- `aa261eb68` — gap-closure(m-l): cardalog integer mul/div/mod evaluation
  builtins (syntax, checked, planner, runtime/executor, tooling views).
- `ca65a7d8c` — gap-closure(m-l): arithmetic test evidence — 22 cases.
- `3dae2c9f4` — gap-closure(m-l): OX-H11 interface digest re-pin.
- (report commit follows this list)

## 2. Semantics table

| Form | Argument types | Return | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|
| `mul(L, R, P)` | `L`, `R` Integer, ground before the goal (bound variable or literal) | binds fresh Integer `P := L × R` (exact Z arithmetic) | checked goal marker → planner `arithmetic_evidence` (scheduled when operands bound, result fresh; extends the binding state by `P`) → reference executor evaluates and binds, recording an `arithmetic_check` | unground operand → located `CLOG-E2911` at the operand (checked); non-fresh/non-variable result → `CLOG-E2912`; negated → `CLOG-E2910`; declaration/fact under the name → `CLOG-E2915` |
| `div(L, R, Q)` | as above | binds `Q := L ÷ R`, **truncating toward zero** | same pipeline; division is exact Z (`Z.div`), the semantics UPLC `quotientInteger` produces | **literal** `R = 0` refused at check time `CLOG-E2913` (located at the literal); `R = 0` at runtime fails the whole execution closed with located `CLOG-E2918` — never a default value, never a silent clause failure (midnight DIVIDE precedent, `ce87ef3ea`) |
| `mod(L, R, M)` | as above | binds `M := L rem R` — the remainder of the truncating division, **sign follows the dividend** | same pipeline; exact Z (`Z.rem`), the semantics UPLC `remainderInteger` produces; the identity `(L div R)·R + (L mod R) = L` always holds | as `div` with `CLOG-E2914` (literal zero) / `CLOG-E2918` (runtime zero) |

**Sign behavior (picked, documented, tested).** CardaLog `div`/`mod` are
the **truncation pair**: `div` truncates toward zero, `mod` returns the
remainder with the sign of the dividend. On UPLC this is the
`quotientInteger`/`remainderInteger` pair (one primop each); the floor
pair (`divideInteger`/`modInteger`, Haskell `div`/`mod`) differs on
negative operands and was rejected for this lane — a future residual
lowering of cardalog `div`/`mod` is then a single builtin each, with no
sign-correction glue. Test-pinned values (WO-M-L constraint 2): `7 div 2
= 3`, `-7 div 2 = -3` (not the floor `-4`), `7 div -2 = -3`, `-7 div -2 =
3`; `7 mod 2 = 1`, `-7 mod 2 = -1`, `7 mod -2 = 1`, `-7 mod -2 = -1`.
(Note: the work order's parenthetical calls `divideInteger`
truncating; per the Plutus builtin set the truncating pair is
`quotientInteger`/`remainderInteger` — the operative law "pick, document,
test the sign behavior" is satisfied by the table above.)

Shared goal-level laws: an arithmetic goal cannot be negated
(`CLOG-E2910`, mirroring comparisons' `CLOG-E2026`); cannot carry an
aggregate or comparison marker (`CLOG-E2917`, parser + checker + planner
defense); arithmetic in source **Queries** is deferred like aggregates
(`CLOG-E2916`); `mul`/`div`/`mod` are **reserved** names — a user
declaration or fact under one of them is `CLOG-E2915`, on the exact
`count`/`sum` reservation precedent (`CLOG-E2012`). Wrong arity is a
located parse error naming the exact form (`mul(Left, Right, Result)`).

**Route status (honest boundary).** The forms are checked, planned,
and reference-executed (the same posture as the accepted V-L value
relations): semantics run end-to-end through `Syntax.parse → Checked →
Planner → Reference_executor`, and the derived relations read back through
`lookup_by_inputs`/rows. The **residual UPLC lowering of general checked
cardalog programs remains the module's recorded `Deferred`**
(`Cardano_relations.limitations.residual_uplc_lowering`), so a `.clog`
using the new builtins is `accepted-pending-route` (A6) on the public CLI
today — exactly like every other general typed cardalog program (the
pre-lock CLI routes admit only the bounded-auth shape, family ports, and
the narrowing surface). No route behavior changed: the locked fixture
still rejects, and programs that compiled before compile identically.

## 3. Test evidence

New suite `test/cardalog/test_arithmetic.ml` — 22 cases, all green:

```
$ direnv exec . dune exec test/cardalog/test_arithmetic.exe
......................
Ran: 22 tests in: 0.12 seconds.
OK
```

- **Positive semantics (a)**, each executed through the real pipeline with
  concrete derived rows and observed `arithmetic_check` evidence:
  `mul` derives a variable a later `>=` consumes (price 500 × qty 3 =
  1500 ≥ 1000 → relation `fee` holds `[1500]`; the same program with `>=
  2000` derives nothing — ordinary clause failure, the rejection path);
  `mul(6,7,P)=42` and `mul(-6,7,P)=-42`; the full `div` sign table
  (truncation: `-7 div 2 = -3`, NOT `-4`) and `mod` sign table (sign of
  the dividend) as four concrete relations each; `mul` composed **inside
  a sum-aggregate rule** (`sum(...)=12`, `mul(12,2,Fee)=24`, executed on
  the aggregate-partition path); chained `mul`→`div` reading back through
  two derived relations (`41 → ×2 → ÷2 → 41`). The planner explain output
  gains its certify line only when arithmetic is scheduled
  (`mul/div/mod evaluation scheduling: Supported …`), and the executor
  explain renders `arithmetic-check`/`arithmetic-observation` lines —
  both asserted.
- **Division-by-zero law (b), both halves:** runtime zero divisor bound
  from a fact → `E.execute` returns located `CLOG-E2918` (message names
  "division by zero"/"modulo by zero"; span at the divisor term) for both
  `div` and `mod` — never a default, never a silently dropped goal;
  **literal** zero divisor refused at check time `CLOG-E2913`/`CLOG-E2914`
  with the span pinned to the literal (line 4, columns 24/25 asserted by
  exact equality).
- **Located diagnostics (c):** negated arithmetic `CLOG-E2910` at the
  goal span (4:16); unground operand `CLOG-E2911` naming the variable
  (`` `Q` ``) at 6:32; non-fresh result `CLOG-E2912` at the second
  result position (4:37) and literal result `CLOG-E2912`; reserved-name
  declaration and fact `CLOG-E2915`; source-query deferral `CLOG-E2916`;
  arity-2 `mul(2, 3)` a located parse error naming the exact form; pretty
  round-trip of all three builtins (`S.pretty` reparses identically).
  Every pinned span is verified by OUnit expected/actual equality, not by
  construction.

Whole-directory, install, and whole-tree runs (all serialized, shared
dune cache):

```
$ DUNE_CACHE=enabled direnv exec . dune build -j 1                  # exit 0
$ DUNE_CACHE=enabled direnv exec . dune runtest test/cardalog -j 1  # exit 0 (51 suites, zero FAILED)
$ DUNE_CACHE=enabled direnv exec . dune build -j 1 @install         # exit 0
$ DUNE_CACHE=enabled direnv exec . dune exec test/cardalog/test_ox_h11_installed_client.exe
..
Ran: 2 tests in: 2.38 seconds.
OK
$ DUNE_CACHE=enabled direnv exec . dune test -j 1                   # full tree — see below
```

**Full-tree `dune test -j 1` status at the lane HEAD:** exit 1, with
exactly five failing suites — all outside the lane's ACL, all
demonstrated failing at the pristine branch base `ac04a625e` (detached
worktree, serialized build, same commands):

| Suite | HEAD | Base `ac04a625e` (clean) |
|---|---|---|
| `test/backend` — constant provenance | FAILED | FAILED (exit 1; failing-case sets vary between runs without code changes — env-sensitive) |
| `test/backend` — CPS producer seams | FAILED (6 errors / 18) | FAILED (exit 1) |
| `test/pascard` — threshold-v2 | FAILED (1 / 19) | FAILED (exit 1) |
| `test/pascard` — flagship-envelope | FAILED (1 / 16) | FAILED (exit 1) |
| Blaster — test_blaster_theorem_keywords | FAILED (1 / 7) | same untouched CABOL/Lean tree, zero cardalog references (grep = 0) |

`test/backend`, `test/pascard`, and the Blaster tree do not link
`cabol.cardalog`; the failures are the pre-existing classes V-L recorded
at the W1 base. Everything under the lane's ACL (`test/cardalog`) is
green (51 suites, zero FAILED lines, including the new 22-case suite and
the re-pinned OX-H11 installed-client digests).

## 4. Fixture pin check

Before (recorded at lane start, `shasum -a 256`, and route exits — the
route form is the COMMON-LAWS command with `dune exec`'s program
separator dropped, which is what actually invokes the binary; with the
verbatim `--` form `dune` itself fails with "Program … not found", also
exit 1 — both forms recorded):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
cabol parse    -> exit 1 ([CABOL-SYNTAX-ERROR] at 10:36)
pascard parse  -> exit 1 ([PASC-E2001] at 2:5)
adabasic parse -> exit 1 ([ABAS-E2101] at 2:1)
karda check    -> exit 1 (unexpected character at 1:1)
cardalog check -> exit 1 (CLOG-LC2-E-PARSE: …clog:1:33-1:33: invalid character '[')
```

After the lane's changes (recomputed at the finished tree — digests
byte-identical to the before record, and the five route exits are
identical with the same diagnostics):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
cabol parse    -> exit 1 ([CABOL-SYNTAX-ERROR] at 10:36 — same diagnostic)
pascard parse  -> exit 1 ([PASC-E2001] at 2:5 — same diagnostic)
adabasic parse -> exit 1 ([ABAS-E2101] at 2:1 — same diagnostic)
karda check    -> exit 1 (unexpected character at 1:1 — same diagnostic)
cardalog check -> exit 1 (CLOG-LC2-E-PARSE: …clog:1:33-1:33: invalid character '[' — same diagnostic)
```

The locked fixture still rejects exactly as at the campaign baseline, as
required (this lane is not the route-landing lane).

## 5. GAP-class retirement claim

- Census class **`arithmetic-beyond-addsub`** (cardalog: 21 limitation
  bullets at stage 0): **narrowed, not retired.** The lane ships the
  vocabulary the class names for cardalog — integer multiplication,
  division, and modulo as checked, planner-certified, reference-executed
  evaluation forms usable in the registered derive-then-compare shape
  (fee/price/bond math). What remains open for full retirement: the
  residual UPLC lowering of general checked programs (the recorded
  module `Deferred`; also blocks the V-L relations from public routes),
  which is the shared route-landing work this campaign tracks, and any
  aggregate-arithmetic composition beyond the tested `sum`→`mul` chain
  (count/sum results already feed the builtins — that direction is
  tested).
- Unblocks the LIMITATIONS-bullet shape "arithmetic beyond +/− (fee ×
  qty, proportional splits, per-unit pricing)": a corpus unit's
  LIMITATIONS.md can now record the missing construct as
  *pending-route* with the sanctioned spellings above instead of "no
  multiplication/division/modulo exists" (CLG-15 row amended by the
  REGISTER PROPOSAL below).

## 6. Uncertainties / findings

1. **Additive-only verification.** `grep -rn "\bmul(\|\bdiv(\|\bmod("`
   over `src/cardalog/`, `test/cardalog/`, `examples/family/`,
   `test/family/` finds **zero** pre-existing predicate uses of the three
   names, so the reservation (like `count`/`sum` before) flips no
   existing program from accepted to rejected; a program that parsed
   keeps its parse tree (arity-2 or non-goal `mul` uses still parse as
   ordinary atoms; only goal-position 3-argument forms gain the new
   marker reading). A previously-rejected program stays rejected (same
   or new located code).
2. **Interface digest pins recomputed, not weakened** (the V-L
   precedent): nine pinned digests re-pinned — `syntax.mli`,
   `checked.mli`, `planner.mli`, `reference_executor.mli` (file digests)
   and `planner_types.ml`, `planner_schedule.ml`, `reference_runtime.ml`,
   `reference_types.ml`, `reference_aggregate.ml` (`ocamlc -i`
   digests) — every one a file the lane deliberately extended. All other
   pins re-verified against their pre-M-L values **through the test's own
   approved-strip logic** (facade wrapper lines, family_ports unfold
   seam, relcore `?max_outputs` labels, surface `unescape_line_string`,
   cardalog.mli / cardalog_tooling.mli approved additions): byte-identical.
   CMI inventories unchanged (no new modules); assertion strength
   unchanged (digest equality).
3. **Pre-existing full-tree failures outside the ACL** (V-L recorded the
   same classes; re-demonstrated at this lane's base): suites in
   `test/backend`, `test/pascard`, `test/adabasic`, `test/family_driver`,
   and the Blaster tree fail identically on a clean checkout of the
   branch base — none of those trees link `cabol.cardalog`. The
   adabasic suite reaches into a sibling lane's worktree path
   (`cabol-vc-gap01`), i.e. cross-lane scheduling, not code. Recorded
   inconclusive per the scheduling law; the lane's ACL
   (`test/cardalog`) is fully green and `dune build -j 1` is green
   tree-wide.
4. **Design alternatives rejected.** (a) Recognizing arithmetic at check
   time on ordinary atoms — would silently redefine a user-declared
   `mul/3` relation's goals; the parse-time marker + reserved-name law
   is the honest form. (b) Floor semantics (`divideInteger`/
   `modInteger` pair) — differs on negatives; the truncation pair maps
   one primop each and is the documented pick (§2). (c) An `is/2`-style
   expression evaluator — forbidden by the work order ("no Prolog
   `is/2` import").
5. **Not triggerable from source (defensive codes):** `CLOG-E2917`
   (marker exclusivity/agreement) and `CLOG-E2919` (runtime evidence
   integrity) are planner/executor-internal refusals the parser cannot
   produce through any source text; they guard hand-built `Checked.program`
   values. They carry no source-level test; the source-level behaviors
   are fully covered by the codes above.
6. **WO-M-L flags no codegen impact** (no golden `.uplc` corpus changes —
   the builtins are reference-model semantics on the pending-route
   boundary), so per COMMON-LAWS the `make test-golden-uplc` /
   `make compile-examples` targets were not run; the full-tree test run
   includes the golden/CLI suites unchanged.
7. **Probe scaffold disclosure:** the digest re-pin was computed with a
   temporary `test/cardalog/digest_probe.ml` executable replicating the
   test's exact pipeline (added, run, then removed — not committed); the
   committed evidence is the updated pin table plus the green
   `test_ox_h11_installed_client` run above.

## 7. REGISTER PROPOSAL

Amendment to the **CLG-15** table in
`lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
(amending the arithmetic half of the expressibility-gap list; controller
applies — this lane does not edit register files):

> **CLG-15 amendment (M-L, 2026-10-04) — integer arithmetic evaluation
> builtins (pending-route, checked in the reference model).** Rule bodies
> may evaluate integer arithmetic with the reserved builtins
> `mul(Left, Right, Product)`, `div(Left, Right, Quotient)`, and
> `mod(Left, Right, Remainder)`. Both operands are ground before the goal
> (CLG-07: bound variables or integer literals); the result is a fresh,
> unbound Integer variable the goal binds, which a later `>=`/`<=`
> comparison consumes. `div` truncates toward zero and `mod` is the
> remainder of that truncating division — the sign of the remainder
> follows the dividend, and `(A div B)·B + (A mod B) = A` always holds
> (the `quotientInteger`/`remainderInteger` pair; the floor pair is not
> cardalog's `div`/`mod`). A literal zero divisor is refused at check
> time; a zero divisor that only appears at runtime rejects fail-closed
> with a located diagnostic — never a default value. The names
> `mul`/`div`/`mod` are reserved (no user declarations or facts under
> them). Arithmetic is integers only (CBL-25). Status: checked, planned,
> and reference-executed; **not yet lowered to residual UPLC by a public
> CLI route** — artifacts using them are `accepted-pending-route` (A6).

Minimal DO example (`.clog`, pre-lock checkable module shape):

```prolog
pred tx_signatory(payment_key_hash::out) is nondet.
pred price(integer::out) is nondet.
pred qty(integer::out) is nondet.
pred fee_paid(integer::out) is semidet.
price(500).
qty(3).
fee_paid(Fee) :- price(P), qty(Q), mul(P, Q, Fee), Fee >= 1000.
```

DON'T counter-examples:

```prolog
% DON'T: arithmetic before grounding (CLG-07), negated arithmetic,
% reused results, literal-zero divisors, or reserved-name declarations.
bad(Qty, F) :- mul(P, Qty, F).            % P unbound — CLOG-E2911
no(Q) :- not div(10, 2, Q).               % negated — CLOG-E2910
twice(P) :- mul(2, 3, P), mul(4, 5, P).   % P not fresh — CLOG-E2912
blowup(Q) :- div(10, 0, Q).               % literal zero — CLOG-E2913
pred mul(integer::in, integer::in, integer::out) is det.  % reserved — CLOG-E2915
ratio(X) :- ?- div(X, 2, Y).              % queries defer — CLOG-E2916
% DON'T: floats or exponentiation (CBL-25; no pow builtin exists), and
% DON'T: import Prolog is/2 (X is P * Q is not cardalog).
```
