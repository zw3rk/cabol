# M-P lane report — pascard infix `*` / `div` / `mod`

Lane: M-P (gap-closure 2026-10-03, stage W2 P2). Worktree
`/Users/angerman/Projects/zw3rk/cabol-mp-gap01`, branch `family/mp-gap01`,
branch point `ac04a625e`. Reviewer: queued (independent GLM-5.3 review
expected; this lane's author is GLM-5.3-Flash).

## 1. Summary

The multiplicative arithmetic level is now sanctioned on the pascard v2
route register: infix `*`, `div`, `mod` parse at the **Integer operand
slots** of the `>=`-comparison family (the exact positions where `>=`
operands already appear, per the work order): validity deadlines
(`StartsAtOrAfter` / `StartsAfter`), `ValuePaidToAtLeast` amount, and the
five value-predicate slots (`OutputPaysAssetAtLeast` quantity,
`AssetPaidToAtLeast` / `MintsAssetAtLeast` / `SpendsAssetAtLeast` bounds,
`OutputPaysLovelaceAtLeast` lovelace). Left-associative chains, one
precedence level; `div`/`mod` are recognized **only in operator position**
(no new reserved words — they stay ordinary identifiers elsewhere); `*` is
a new additive token (a bare `*` was previously an "unexpected character"
lex error, so rejected stays rejected).

Semantics are fixed as the work order requires, with one documented
correction to the work order's parenthetical (see §6): `div` is
**truncate-toward-zero** (UPLC `quotientInteger`) and `mod` is the
**remainder with the sign of the dividend** (UPLC `remainderInteger`) —
the truncating pair, so `(a div b) * b + (a mod b) = a` on all four sign
combinations. This is the backend's own DEF-A-01 house law
(`src/cps/optimize.ml:340-346`). Division and modulo by a **literal zero
divisor refuse at check time**, located (`PASC-P5-E026`); a **computed
zero divisor rejects at run time** (fail-closed, message located at the
CPS layer); dynamic arithmetic on a **legacy predicate leg refuses,
located** (`PASC-P5-E027`) because the legacy lowering is the closed
backend fragment seam (see §6). Literal-only trees fold at resolve with
exact Z arithmetic.

Files touched:

- `src/pascard/surface_ast.ml`, `surface_ast.mli` — `arith_op` type +
  `Arith` expr constructor + `span_of_expr` case.
- `src/pascard/lexer.mll` — additive `'*' → STAR` rule (and, in the second
  commit, restoration of the `| '+' { PLUS }` rule the first edit had
  accidentally dropped — caught by the full suite, see §6).
- `src/pascard/parser.mly` — `%token STAR` declaration (no grammar rule —
  the Menhir route is unchanged; menhir warns "token STAR is unused",
  matching the pre-existing unused `V2_INT`).
- `src/pascard/surface_bridge.ml` — `v2_arith_op_of` / `v2_int_expr` /
  `v2_int_expr_more` (multiplicative level over `v2_atom`), wired at the
  seven Integer slots.
- `src/pascard/pascore.ml`, `pascore.mli` — `arith_op` (`AMul | ADiv |
  AMod`) + recursive `Int_arith` operand + equality case.
- `src/pascard/surface_resolve.ml` — recursive `expect_int_operand`
  (folding, PASC-P5-E026 literal-zero check), `validate_int_operand`
  Int_arith case (finite-range leaf checks), script-record `resolve_expr`
  totality case.
- `src/pascard/canonical_v2.ml` — recursive `expr_text` Arith case; the
  legacy-route pre-pass (`first_legacy_arithmetic`,
  `arith_legacy_refusal`, PASC-P5-E027) hooked into `check_typed` and
  `compile_typed`'s `No_value_predicates` branch.
- `src/pascard/value_predicates.ml` — `int_operand_value` (CPS
  materialization: PMul; zero-guarded PDiv/PRemainder with located
  runtime reject), leg threading in all four walks, `datum_needs` /
  `check_datum_operands` recursion, `int_operand_term` totality case, the
  pure `operand_int` lookup removed (its callers are CPS-threaded now).
- `src/pascard/v2_teaching.ml`, `v2_teaching_core.ml` — totality arms
  (located refusals; unreachable in practice because the pre-pass fires
  first).
- `test/pascard/test_mp_arith.ml`, `test/pascard/dune` — the 12-test
  value-level suite (below).

Commits (on `family/mp-gap01`):

1. `43c207fdd` — gap-closure(m-p): pascard infix */div/mod — surface,
   resolve, lowering.
2. `727a30c0e` — gap-closure(m-p): value-level arith tests; restore the
   PLUS lexer rule.
3. (this commit) — lane report.

## 2. Semantics table

| Form (surface) | Argument types | Result type | Lowering (one sentence) | Failure mode on missing/malformed data |
|---|---|---|---|---|
| `lhs * rhs` | Integer × Integer (leaves: integer literals, typed consts, `Datum.<field>` of Integer/PosixTime/Lovelace, `Ctx.Redeemer.IntField(n)`, `Ctx.Redeemer.Tag`) | Integer | Literal-only trees fold at resolve (`Z.mul`); dynamic trees lower as CPS `multiplyInteger` over the materialized leaves. | Wrong-typed leaf → located `PASC-P5-E005`; unknown const leaf → located `PASC-P5-E005`; dynamic tree on a legacy predicate leg → located `PASC-P5-E027` (never lowered); wrong ledger shape around a datum leaf → the leg's fail-closed reject. |
| `lhs div rhs` | Integer × Integer | Integer | Fold `Z.div` (toward zero) or CPS: materialize lhs, rhs, then `equalsInteger rhs 0` → zero runs the located reject, else `divide` (`quotientInteger` — truncates toward zero). | Literal zero divisor → check-time `PASC-P5-E026` at the divisor; computed zero divisor → runtime reject (fail-closed; message "pascard-arith: division by zero at file:line:col" carried at the CPS layer); negative computed bounds → the legs' runtime non-negative guard rejects. |
| `lhs mod rhs` | Integer × Integer | Integer | Fold `Z.rem` (sign of the dividend) or CPS: same zero-guard, then `remainderInteger`. | Same as `div` ("modulo by zero" message); `7 mod -2 = 1` and `-7 mod 2 = -1` pinned by evaluation. |

Slots that accept the level: the seven Integer operand positions listed in
§1. Slots that intentionally do NOT (additive-only law): bytes slots
(signers, parties, symbols, tokens, digests, tx ids — `*` there is a
located parse error), the `CountUnique(...) >= N` threshold and the
`AuthoritySpent` index (their Pascore fields are `Z.t`/`int` literals;
widening them would reshape installed-client types, see §6), and `const`
values / set members (atom-only, unchanged).

## 3. Test evidence

New suite `test/pascard/test_mp_arith.ml` (12 tests, dedicated sequential
stanza). Every value case goes through the shipped public route
(`Canonical_v2.compile_source`) and evaluates on concrete Plutus V3
ScriptContext fixtures (`Sc_fixture` + `Eval_reference`) — no structural
smoke.

Commands run (all serialized, `DUNE_CACHE=enabled`, `-j 1`):

- `dune build -j 1` — green (final state).
- Focused suite: `OUNIT_RUNNER=sequential ./_build/default/test/pascard/test_mp_arith.exe`
  → tail: `Ran: 12 tests in: 0.49 seconds.` / `OK`.
- Full gate: `dune test -j 1` (complete capture, `/tmp/mp_fulltest2.log`)
  → my suite appears as `Ran: 12 tests ... OK`; the legacy pascard
  executable `Ran: 414 tests ... OK`; the only failing signatures
  community-wide are the campaign's recorded base set minus one (§4/§6):
  `constant provenance:{6,7}`, `CPS producer seams:{0,1,10,11,12,13}`,
  `flagship-envelope:5`, `pascard-pc03-installed-api:0`,
  `test_blaster_theorem_keywords:2`, `threshold-v2:15` — all 12 in
  `base-test-failures.txt`'s 13 (`a4g-fc05-residual:12` now passes).
  **Zero new failing signatures.**
- Parse-gate smoke through the CLI:
  `dune exec -- pascard parse /tmp/mp_smoke.pascard` → exit 0
  (`OutputPaysLovelaceAtLeast(Datum.beneficiary, Datum.minimum * 2)`);
  `pascard check` → `ok`; `pascard compile -o …` → artifact contains
  `multiplyInteger` (grep count 1).
- Located-diagnostic spot checks via the CLI: literal zero divisor
  (`5 div 0`) and legacy dynamic arithmetic both produce their codes with
  `file:line:col` primaries (asserted in the suite at
  `test-mp.pascard:9:<col>` for the parse-position cases: `*` in a bytes
  slot refuses at 9:49, a dangling operator at 9:63).

What the sign tests pin, concretely (all by evaluation, not structure):
`7 div 2 = 3` (accept 3 / reject 2); `-7 div -2 = 3` (accept 3 — floor
division would give −4 and the negative-bound guard would reject);
`(-7 div 2) * -2 = 6` (accept 6 / reject 5 — floor would give 8 and
reject both, so the boundary pins truncation); `7 mod 2 = 1` (accept 1 /
reject 0); `7 mod -2 = 1` (accept 1 — `modInteger` would give −1);
`-7 mod 2` and `-7 mod -2` fold to −1 and are refused at check time by
the non-negative literal-bound law (`PASC-P5-E009`, located) — the
refusal itself proves the fold landed on the truncating value, since the
`modInteger` pairing (+1) would compile. Runtime zero divisor/modulus:
reject even against a large output, with non-zero controls accepting
(`7 div 2 = 3`, `7 mod 2 = 1`) — the guard's fail-closed behavior against
the "returns a default" failure mode. Dynamic vs folded `*`: the dynamic
residual contains `multiplyInteger`, the folded residual does not.

## 4. Fixture pin check

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— before (at branch point) and after (at HEAD): **byte-identical**:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route exits (before → after, all identical, diagnostics text diffed and
byte-identical too):

```
dune exec -- cabol    parse …cabol    → 1 → 1
dune exec -- pascard  parse …pascard  → 1 → 1
dune exec -- adabasic parse …abas     → 1 → 1
dune exec -- karda    check …karda    → 1 → 1
dune exec -- cardalog check …clog     → 1 → 1
```

The locked surface rejects exactly as before (this lane is not the
route-landing lane); the new forms are additional accepted surface.

## 5. GAP-class retirement claim

Retires the **pascard half of gap class 5 "Arithmetic beyond +/-"**
(GAP-ANALYSIS-2026-10-02 §1: "mul/div/mod/floor are absent (pascard: only
`>=` is evidenced), collapsing fee/price/bond math"; priority backlog §9
P2 row "Arithmetic operators (mul/div/mod), 343 gaps" — the pascard-side
hits). The LIMITATIONS-bullet shape it unblocks: fee/price/bond arithmetic
on value **reads and bounds** — e.g. `OutputPaysLovelaceAtLeast(party,
Datum.fee / 2)`-class split bounds and `OutputPaysAssetAtLeast(party, cs,
tn, Datum.price * Datum.quantity)`-class price×quantity bounds — the
"value reads on outputs" bullets the census records as inexpressible for
want of mul/div/mod, plus datum-deadline arithmetic for validity fences
(`StartsAtOrAfter(Datum.start * 1000)`-class) at the parse/type level on
the canonical route (lowering there refuses dynamic trees, §6).

Register row: **PAS-15(11)** flips from "infix arithmetic … appears in no
fixture/example" to sanctioned `* div mod` at Integer operand slots
(proposal below). The row's remaining forms (`+ - and or xor not in`,
other comparison operators) stay closed.

## 6. Uncertainties / findings

1. **The work order's parenthetical misstates UPLC semantics.** WO-M-P
   says "UPLC `divideInteger` truncates toward zero". Per the backend's
   own DEF-A-01 note (`src/cps/optimize.ml:340-346`), `divideInteger`
   **floors**; it is `quotientInteger` that truncates. I picked the
   truncating pair — `div` → `quotientInteger`, `mod` → `remainderInteger`
   (sign of the dividend) — because it is (a) the house COBOL-DIVIDE law
   already pinned in the CPS optimizer, and (b) the only self-consistent
   pair: mixing truncated quotients with `modInteger` (floor remainder)
   would break `(a div b) * b + (a mod b) = a` for negative dividends.
   All four sign quadrants are pinned by evaluation (§3).
2. **Legacy-route dynamic arithmetic refuses rather than lowers
   (PASC-P5-E027)** — a lane-ACL finding, not a semantics decision. The
   canonical lowering composes closed backend fragments
   (`Residual_sc_fragment.type fragment` is abstract; no raw-term
   constructor is exposed, and `src/backend` is outside this lane's ACL),
   so an `Int_arith` cannot be materialized into a `*_bound` fragment
   variable from inside `src/pascard`. The refusal is located and
   fail-closed, names the value-predicate route as the sanctioned
   alternative, and mirrors the VP lane's own composition posture
   (`Value_predicates.scan_program`'s "composition needs the backend
   fragment seam — a lane-ACL finding" message). Literal-only trees fold
   at resolve, so static fee math on legacy slots lands (`ValuePaidToAtLeast(out_addr0, 2 * 3)` compiles and evaluates; test 8).
3. **Runtime reject messages are CPS-layer, not artifact-layer.** The
   zero-divisor guard emits `TLocated(<arith span>, TError
   "pascard-arith: division by zero at file:line:col")`, but the UPLC
   codegen maps every `TError` to the payload-less `error` builtin
   (`src/uplc/codegen_textual.ml:489-492`) — pre-existing behavior for
   **every** pascard runtime reject (the VP lane's rejects included), not
   something this lane changed. The eval-level tests therefore assert the
   fail-closed outcome (reject on zero divisor, accept on non-zero
   control); the fully located static twin is the check-time
   `PASC-P5-E026` refusal. If the family wants payload-bearing runtime
   errors, that is a substrate change (UPLC `error` has no message
   argument) — recorded here for the controller.
4. **CountUnique threshold and AuthoritySpent index stay literal-only.**
   Their Pascore fields are `Z.t`/`int`; widening them to operand trees
   would reshape installed-client types and force edits to existing tests
   (forbidden by COMMON-LAWS). Arithmetic thresholds would also hit
   finding 2 (the FC03 threshold lowering is a closed fragment walk).
   Recorded as a limitation, not silently absent.
5. **No parentheses in the v2 grammar** — grouping is left-associative
   chain order only (`Datum.x div 2 * -2` = `(Datum.x div 2) * -2`). The
   tests exercise exactly this; parenthesized grouping would be a grammar
   extension outside this lane's minimum surface.
6. **`const` values and set members stay atom-only** — `const x: Integer
   = 2 * 3;` does not parse; use the folded form at the use site
   (`x`-free literals fold anyway). Minimum-surface choice; recorded.
7. **Self-caught regression, fixed in-lane.** The first lexer edit
   accidentally dropped the `| '+' { PLUS }` rule. My lane suite was
   green but the full `dune test -j 1` caught it as a wave of
   `PASC-E1001: unexpected character '+'` failures across the legacy
   PC-ID-05 tests (`test_pascard`, `ox_e11`). Restored in `727a30c0e`;
   after the fix the legacy executable is `Ran: 414 tests ... OK` inside
   the full run. This is why the evidence cites the post-fix full run
   (`/tmp/mp_fulltest2.log`), not the earlier one.
8. **Pre-existing failures.** The full-suite failure set at HEAD is the
   campaign's recorded base set (`base-test-failures.txt`, 13 signatures
   at the base tree) minus `a4g-fc05-residual:12`, which no longer fails
   — 12 signatures, all recorded, **zero new**. One artifact of running a
   test executable directly outside the dev shell
   (`pascard:44:menhir … exit 127`) is environmental (menhir not on the
   bare PATH), not a suite failure; inside `dune test` that executable
   passes.
9. **`make test-golden-uplc` / `make compile-examples` were not run.**
   The work order does not flag codegen impact, and both targets cover
   the CABOL-language pipeline (`examples/**/*.cabol`,
   `test/golden/*.uplc`), which this lane does not touch (the changed
   lexer/parser are pascard-scoped). The full `dune test -j 1` gate is
   green to the recorded base set.

## 7. REGISTER PROPOSAL

Verbatim-ready amendment for
`lode/language-family/corpus-translation-2026-09-17/sections/pascard.md`.

**Amend PAS-15(11)** (the capability-gap list item) to read:

> 11. ~~infix arithmetic/boolean operators `+ - * div mod and or xor not
>     in` (dossier §9.1) — only comparison `>=` is evidenced (FC03:6)~~ —
>     **narrowed by gap-closure M-P (2026-10-03):** infix `*`, `div`,
>     `mod` are now sanctioned at the Integer operand slots of the
>     `>=`-comparison family (PAS-34). Still closed and still recorded as
>     a capability gap when hit: `+`, `-`, `and`, `or`, `xor`, `not`,
>     `in`, any comparison other than `>=`, parenthesized grouping, and
>     arithmetic in bytes slots, `CountUnique` thresholds,
>     `AuthoritySpent` indices, or `const`/set-member initializers.

**Add PAS-34 — Integer arithmetic in `>=` operand slots** (new sanctioned
rule):

**DO** — write fee/price/bond math inline in an Integer operand slot of
the `>=` family: the `AtLeast` bounds (`ValuePaidToAtLeast` amount,
`OutputPaysLovelaceAtLeast` lovelace, `OutputPaysAssetAtLeast` quantity,
`AssetPaidToAtLeast`/`MintsAssetAtLeast`/`SpendsAssetAtLeast` bounds) and
the validity deadlines. Operators are `*`, `div`, `mod` (case-insensitive
words in operator position only), left-associative, integers only:

```pascard
program FeeSplit;
params Context
type D record
  beneficiary: PaymentKeyHash;
  price: Integer;
  quantity: Integer;
  fee: Integer;
end;
begin
  require Context.Tx.OutputPaysLovelaceAtLeast(Datum.beneficiary, Datum.fee div 2);
  require Context.Tx.OutputPaysAssetAtLeast(Datum.beneficiary, "706f6c69637941", "746f6b656e41", Datum.price * Datum.quantity);
  accept
end.
```

`div` truncates toward zero and `mod` takes the sign of the dividend
(`7 div -2 = -3`, `7 mod -2 = 1`, `-7 mod 2 = -1`) — the pair satisfies
`(a div b) * b + (a mod b) = a`. A literal zero divisor (`x div 0`,
`x mod 0`) refuses at check time with a located `PASC-P5-E026`; a
computed zero divisor rejects the script at run time. Dynamic arithmetic
lowers on the value-predicate route; on a legacy predicate leg
(`StartsAtOrAfter`, `ValuePaidToAtLeast`, …) it refuses, located
(`PASC-P5-E027`), unless the whole tree is literal (then it folds).

**DON'T** — do not write `+`/`-`/`and`/`or`/comparisons other than `>=`
(still PAS-15(11) gaps — record, never invent); do not parenthesize
(no parens in this grammar — reorder the left-associative chain instead);
do not put arithmetic in a bytes slot (`SignedBy(Datum.a * Datum.b)` is a
parse error at the `*`), in a `CountUnique(...) >= N` threshold, or in a
`const` initializer; do not divide by a literal zero, and do not write
`x mod 2 = 1`-style comparisons (no `=`; restate as an `AtLeast` bound or
record the gap).
