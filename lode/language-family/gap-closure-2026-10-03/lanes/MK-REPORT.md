# LANE REPORT — M-K (karda arithmetic operators: mul / div / mod)

Worktree `/Users/angerman/Projects/zw3rk/cabol-mk-gap01`, branch
`family/mk-gap01`; base `ac04a625e` (controller W2 dispatch point).
Work order: `work-orders/WO-M-K.md`; laws: `work-orders/COMMON-LAWS.md`.

## 1. Summary

The karda canonical surface had no arithmetic at all: the attested set is
reductions (`+/` `&/` `|/`), comparisons (`>=`, `=`, and strict `>` over
checked views), membership, and `where` masks. Fee/price/bond math could
not be stated. This lane adds **integer-width arithmetic** to the
expression grammar and lands it end-to-end through the value-view route
(the route that lowers general require predicates to residual UPLC):

- `` a * b `` — multiplication (UPLC `multiplyInteger`).
- `` a / b `` — division **truncating toward zero** (UPLC
  `quotientInteger`; host folds use zarith `Z.div`).
- `` a mod b `` — remainder **with the dividend's sign** (UPLC
  `remainderInteger`; host folds use zarith `Z.rem`).

The pair is coherent: ``(a / b) * b + a mod b = a`` for every sign
combination (tested below). `%` is **not** a spelling: the canonical lexer
treats a percent sign as a line comment everywhere
(`src/karda/syntax.ml`, the `'%' -> Ok (List.rev acc)` arm), so re-spelling
it would change existing parses; modulo spells the q-kin keyword `mod`
(the surface already has keyword operators `in` and `where`). Division's
`/` tokenizes **only in infix position** — a `/` that opens a line keeps
the pre-arithmetic lex error, which is what preserves the locked fixture's
byte-identical baseline rejection (finding F2 below).

Files touched (all inside the ACL):

- `src/karda/syntax.ml` / `.mli` — `Mul`/`Div`/`Mod` expressions, `Star`/
  `Slash` tokens, a multiplicative parse level between equality (`=`) and
  the prefix reductions, serializer arms, the infix-position slash rule.
- `src/karda/typed.ml` / `.mli` — `Typed.arith`, `Checked_arith`, the unit
  table, `const_value` constant folding, check-time zero-divisor refusal,
  comparison-compat extension to constant arithmetic bounds,
  `is_view_operand` seeing through arithmetic, `references` /
  `expr_mentions_view` walks.
- `src/karda/array_ir.ml` / `.mli` — `Arith` IR node, `lower_expr` arm,
  `audit_expr` arm, host `evaluate` arm (same truncating pair, fail-closed
  `KARD-E2108` on zero divisors), display arms.
- `src/karda/value_view.ml` — fusion accepts arithmetic over integer
  literals / names bound to literals / integer views; folds constants;
  emits `PMul` / `PQuotient` / `PRemainder` behind an explicit zero-divisor
  guard whose failure is a located `TError`.
- tree-scan consumers taught the new constructors without behavior change:
  `family_policy_impl.ml`, `narrowing_impl.ml`, `script_argument_impl.ml`,
  `semantic_specialization.ml`, `compatibility.ml`, `audit_plan.ml`,
  `surface.ml`; test harnesses `test_k1a_serializer_core.ml`,
  `test_karda.ml`, `test_fc03_residual.ml`.
- `test/karda/test_kar_arith_mk.ml` (new, 12 suites, value-level);
  `test/karda/dune`; `test/karda/installed_api_baseline.json` (digests for
  the three changed `.mli` files, per the W1 fl-w2 merge-gate law).

Commits (on `family/mk-gap01`, no attribution trailers):

1. `07fee622f` — karda arithmetic: grammar, typing, Array-IR, value-view
   lowering.
2. `ae8a9f578` — karda arithmetic: value-level tests + installed-API
   manifest digests.
3. `f2424b600` — karda arithmetic: a line-opening slash keeps the locked
   baseline lex error (regression caught by the fixture pin check; see F2).

## 2. Semantics table

| Surface spelling | Argument types | Return | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|
| `` a * b `` | both `Scalar Integer`, or one `Scalar Lovelace` and one `Scalar Integer` | `Integer` (I×I) / `Lovelace` (width × integer) | value-view fusion emits `multiplyInteger` under `TLetCont` (constants fold at fusion) | unit misuse (two Lovelace widths) refuses at check time `KARD-E2030`; never a runtime failure |
| `` a / b `` | `Integer / Integer` or `Lovelace / Integer` | `Integer` / `Lovelace` | emits `quotientInteger` (truncation toward zero) behind an explicit zero guard: `equalsInteger divisor 0 → TError` | divisor constant 0 → check-time `KARD-E2031`; divisor 0 at runtime → located `TError`, transaction rejects (fail-closed) |
| `` a mod b `` | `Integer mod Integer` or `Lovelace mod Integer` | `Integer` / `Lovelace` | emits `remainderInteger` (dividend's sign) behind the same zero guard | as `/` |

Sign behavior (pinned by tests, not just documented): `-7 / 2 = -3`
(truncation toward zero — floor division would give -4 and the boundary
test would flip), `-7 mod 2 = -1` (the remainder keeps the dividend's
sign — a floor-mod reading would give +1 and the boundary test would
flip). The identity `(a / b) * b + a mod b = a` holds for all signs by the
quotient/remainder pairing. Floor semantics (`divideInteger`/`modInteger`)
was considered and rejected: the substrate's `PDiv` already lowers to
`quotientInteger` (`src/uplc/codegen_textual.ml:112-122`), the reference
CEK matches (`Z.div`/`Z.rem`, verified empirically: `Z.div (-7) 2 = -3`,
`Z.rem (-7) 2 = -1`), and the truncating pair is the coherent one.

Scope guard honored: integers and the Lovelace width only — no floats, no
exponentiation, no PosixTime arithmetic, no new comparisons. Two Lovelace
operands never combine (`*`/`/` refuse `KARD-E2030`: a lovelace-squared is
not a width, a lovelace ratio would widen the attested comparison set);
`Integer / Lovelace` and `Integer mod Lovelace` refuse `KARD-E2030`.
PosixTime is not an arithmetic operand at all.

Comparison compatibility: a **constant arithmetic bound** (literals, names
bound to literals, `*`//`mod` over those — folded by `const_value`) may
take the unit of the other comparison operand (GEN-3's "a literal carries
no unit", extended to constant trees, which only exist through the new
forms, so strictly additive). A computed NON-constant Integer (`+/ …`
sums) still refuses `KARD-E2013` against a Lovelace projection — KRD-09's
unit law unchanged.

Where arithmetic lands: the **value-view route** (a require whose
comparison's read side carries a tx[...] view). Arithmetic with no view
anywhere takes the pre-existing `Unsupported` class exactly as an
arithmetic-free non-view program does today (`KARD-E2213`, "canonical
lowering … not yet supported") — no behavior change for existing
programs. The minting-array route refuses arithmetic in its predicates
with its own idiom diagnostic (`KARD-E2620`), and `Array_ir.audit_expr`
admits arithmetic so a view hidden inside arithmetic still dispatches to
the view route by mention.

## 3. Test evidence

All commands run serialized in the lane worktree. Because the shared dune
cache served a stale `test_wo_j_remediation.cmx` after the interface
change ("inconsistent assumptions over interface
Cabol_karda__Script_argument_impl", reproducible across `rm -rf _build`),
builds after that point ran with `DUNE_CACHE=disabled`; the final build
was re-verified cache-enabled green once the stale cache entries had been
flushed (F1).

- `DUNE_CACHE=disabled direnv exec . dune build -j 1` — exit 0 (full clean
  rebuild after the interface change; only pre-existing warnings in
  unrelated `scripts/host_evidence` / pascard parser files).
- `DUNE_CACHE=disabled direnv exec . dune exec test/karda/test_kar_arith_mk.exe`
  — `Ran: 12 tests in: 0.19 seconds. OK`. The 12 suites: constant bound
  folds (`price * qty`, accept at 2000 incl. split outputs, reject 1999,
  and `multiplyInteger` absent from the folded residual), Lovelace width
  division (`paid / 2 >= 500`: accept 1000/1001, reject 999,
  `quotientInteger` present), runtime multiply (`minted * 2 >= 10`,
  `multiplyInteger` present), sign law division (burn `-7`: `/ -3`
  accepts, `/ -2` rejects — truncation toward zero), sign law modulo
  (`mod 0` rejects at -7, `mod -1` accepts — dividend's sign;
  `remainderInteger` present), `*`/`mod` precedence (folded `(5*5) mod
  10`), runtime division-by-zero fail-closed (`paid / mine >= 500` with
  `count_at = 0` rejects; nonzero accepts; `equalsInteger` guard present),
  runtime modulo-by-zero fail-closed (`paid mod mine >= 0` with
  `mine = 0` rejects — true for every real remainder, so the rejection
  proves the guard), check-time zero refusals (literal `0`, alias `zero`,
  folded `2 mod 2`, `mod 0` — exact spans pinned, e.g. `line 3, column
  32-line 3, column 33`), unit refusals (`KARD-E2030` Lovelace-squared
  with exact span, Lovelace ratio, Integer-over-Lovelace, string operand),
  route/parse diagnostics (a reduction inside arithmetic refuses
  `KARD-E2704`; dangling `/` and leading `*` refuse at their own spans;
  the line-opening-slash baseline pin), serializer roundtrip (left
  associativity `x: (a * b) * c`, mixed `((price * 3) / 2) mod 2`,
  reduction interaction `x: +/ amounts * 2`, `%` and `//` comment
  preservation `x: 6 % 2` → `x: 6`, and an arithmetic-free program
  round-tripping byte-identically).
- `DUNE_CACHE=disabled direnv exec . dune test -j 1 test/karda/` — exit 0,
  every karda suite OK, including `fl-w2-installed-client` (10 cases OK;
  8 pre-existing skips) after the manifest re-digest.
- `DUNE_CACHE=enabled direnv exec . dune test -j 1` (full tree, at HEAD
  `f2424b600`) — exit 1 with **exactly the pre-existing failure set**
  documented by the W1 VK lane: `constant provenance:6` and `:7`,
  `CPS producer seams:0/1/10/11/12/13` (6), `flagship-envelope:5`,
  `test_blaster_theorem_keywords:2`, `threshold-v2:15` — 11 cases, 9
  suites, none karda. (Two suites in VK's list — `a4g-fc05-residual:12`
  and `pascard-pc03-installed-api:0` — pass at both my base and my HEAD;
  they were evidently fixed by merged W1 work before my dispatch.) The
  same 11-case set was demonstrated at the base `ac04a625e` in a clean
  scratch checkout (`/tmp/mk-base-check`, full `dune test -j 1`):
  its failure list contains exactly these 11 plus environmental
  scratch-checkout noise (install-client suites and "module alias …
  missing" build-context errors that need the real worktree's install
  tree; none appear at HEAD in the real worktree). Diff of the failure
  sets: HEAD ⊆ base, and modulo that noise, identical — this lane
  contributes zero new failures. My first full run additionally showed
  `driver-d2` (10 cases) failing; see F3 — it passes in isolation at my
  HEAD and at my base, and did not fail in the final full run: a
  load-sensitive flake, not related to this lane.
- `DUNE_CACHE=enabled direnv exec . dune build -j 1` (final state, after
  the cache had been flushed by the disabled-cache rebuilds) — exit 0.
- CLI probes: `dune exec karda -- check` exits 0 (`ok:`) on arithmetic
  programs; `compile -o … --map-output …` prints `stamp=[RESIDUAL-SC] ok`
  and emits both artifacts (fee.karda → 15,006-byte `.uplc` + 5,822-byte
  `.uplc.map`); `dune exec karda -- eval` on an arithmetic view program
  exits 3 via the honesty machinery ("the residual hit `error` under the
  teaching fixture … eval refuses (exit 3)") — the pre-existing view-route
  class (VK report §6.6: the CLI eval fixture wiring is a recorded
  follow-up, unchanged by this lane).
- Semantic tests evaluate compiled residuals with
  `Eval_reference.evaluate_validator_with_data` on concrete V3 Data
  fixtures (accept = unit success, reject = failure), the gen-5 house
  pattern.

## 4. Fixture pin check

`shasum -a 256` before (at `ac04a625e`, pre-change) and after (at HEAD
`f2424b600`) — all five byte-identical (diff of the two `shasum` runs is
empty):

| fixture | sha256 (identical before/after) |
|---|---|
| `family_vesting_claim.cabol` | `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` |
| `family_vesting_claim.pascard` | `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` |
| `family_vesting_claim.abas` | `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` |
| `family_vesting_claim.karda` | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` |
| `family_vesting_claim.clog` | `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` |

Route exits — all five exit 1 before and after (the recorded baseline):

- `cabol -- parse` → 1, `[CABOL-SYNTAX-ERROR] …:10:36`;
- `pascard -- parse` → 1, `[PASC-E2001] …:2:5`;
- `adabasic -- parse` → 1, `[ABAS-E2101] …:2:1`;
- `cardalog -- check` → 1, `CLOG-LC2-E-PARSE …:1:33-1:33: invalid character '['`;
- `karda -- check` → 1 with the byte-identical baseline diagnostic
  `karda syntax line 1, column 1-line 1, column 1: unexpected character`.

**The karda line is pinned precisely because the first cut broke it** (F2):
tokenizing every `/` changed the rejection to `expected a binding name`;
commit `f2424b600` restores the recorded diagnostic byte-identically and
adds a regression test (`mk-line-opening-slash`) asserting that exact
string. Additive-only is verified by tests for the two comment spellings
(`x: 6 % 2` and `x: 6 // halves` parse to the same trees as before) and by
the serializer pin that an arithmetic-free program round-trips
byte-identically.

## 5. GAP-class retirement claim

Census (`census-stage0.json`): class **arithmetic-beyond-addsub**, karda
column **8 limitation-bullet hits** (class TOTAL 77 across five
languages). Register rows: the KRD-15 preamble's attested-operator set
(no arithmetic of any kind is sanctioned), and GAP-ANALYSIS-2026-10-02 §2
"KRD-15 … (8) arithmetic beyond the attested operator set" /
"collapsing fee/price/bond math".

- **Retired (the karda 8)**: integer multiplication, truncating division,
  and modulo are now sanctioned, checked surface forms with unit
  propagation, constant folding, and located refusals — the bullet shapes
  "fee = amount * rate", "price * quantity", "half of X", "X mod N" are
  expressible in require comparisons against views. A corpus translation
  that recorded the karda arithmetic gap can now translate instead.
- **Narrowed, not closed (family-wide)**: the other languages' columns of
  the class (pascard 23, cardalog 21, adabasic 16, cabol 9) are their own
  lanes. Within karda, arithmetic still only lands through the value-view
  route (a read-carrying comparison); a pure constant program with no
  ledger read has no lowering route (pre-existing `Unsupported` class,
  recorded in F5). The `+`/`-` operators themselves are NOT part of this
  lane's surface (the gap class is "beyond +/-" precisely because karda
  never had even those); a translation needing subtraction still records
  a gap.

## 6. Uncertainties / findings

1. **Shared dune cache served a stale object after the interface change.**
   After adding the new constructors, `DUNE_CACHE=enabled dune build`
   failed with "Files …test_wo_j_remediation.cmx and …cabol_karda.cmxa
   make inconsistent assumptions over interface
   Cabol_karda__Script_argument_impl", reproducibly, including after
   `rm -rf _build`. `DUNE_CACHE=disabled dune build -j 1` produced a full
   clean rebuild (exit 0). After the flush, the final
   `DUNE_CACHE=enabled dune build -j 1` is green (exit 0). The controller
   may want to know the shared cache can pin pre-change `.cmx` files
   across an interface change until one cache-disabled build flushes
   them; one earlier cache-enabled attempt also failed with a dune build
   lock while the background full-test run held `_build` — serialized
   scheduling law, resolved by sequencing.
2. **The first cut of `/` broke the locked fixture pin — caught by the
   before/after check, fixed, and pinned.** Tokenizing every single `/`
   as division made the locked fixture's line 1 (`/ Pure business logic
   …`, the q-slash comment header) lex as tokens, changing the recorded
   baseline diagnostic from `unexpected character` to `expected a binding
   name` (COMMON-LAWS: the locked fixtures' route behavior must be
   unchanged). The fix — `/` only in infix position — restores the pinned
   string byte-identically; the regression now has a named test. This is
   the one substantive spelling constraint the pin imposed: a `/` that
   opens a line can never be an operator on this surface.
3. **`driver-d2` flake in the first full run.** The first full
   `dune test -j 1` showed 10 `driver-d2` failures (process/FIFO/caps
   timing tests in `test/family_driver/`, which never touches karda).
   Evidence it is not this lane: (a) `dune test -j 1 test/family_driver/`
   in isolation at my HEAD — exit 0; (b) same at my base `ac04a625e` in a
   clean checkout — exit 0; (c) the final full run at HEAD did not fail
   it. Recorded as a load-sensitive flake under a long serialized run,
   per the campaign scheduling law (rerun of the smallest affected gate).
4. **Why `/` truncates and `mod` keeps the dividend's sign** (the WO asks
   this be picked and documented): WO-M-K says "UPLC `divideInteger`
   truncates toward zero" — per the Plutus builtin set, floor semantics
   actually live on `divideInteger`/`modInteger` and truncation on
   `quotientInteger`/`remainderInteger`; but THIS substrate lowers both
   `PDiv` and `PQuotient` to `quotientInteger`
   (`src/uplc/codegen_textual.ml:112-122`), and the reference CEK implements
   the same truncating pair (`eval_reference.ml:631-657`). So on this
   substrate the surface spellings land on the truncating pair, and I
   picked `PQuotient`/`PRemainder` (rather than `PDiv`/`PMod`) so the AST
   names what the surface means. The WO's builtin attribution is off; the
   SEMANTICS it states (division truncates toward zero) are exactly what
   ships. Floor semantics were rejected because on this substrate they
   would require new backend primops (outside this lane's ACL) and would
   break the quotient/remainder coherence identity.
5. **Arithmetic needs a ledger read to land.** The lowering lives in the
   value-view route, whose ownership law is "the comparison's read side
   carries a tx[...] view". A program that only folds constants
   (`x: 6 * 7; require[...] x >= 42`) has no route — exactly the
   pre-existing class for `x: 6; require[...] x >= 42` (no arithmetic
   involved), refused with `KARD-E2213` "canonical lowering … not yet
   supported". Fee/price/bond math in the corpus is about ledger
   quantities, so this covers the mission; the general-constant-program
   route remains a recorded substrate gap, not silently claimed.
6. **`karda eval` is not wired for view-route programs** (pre-existing,
   VK §6.6): arithmetic view programs eval through the library-level CEK
   in tests; the CLI still exits 3 with the honesty stamp. Unchanged by
   this lane.
7. **Diagnostic-layer consumers extended mechanically.** The new
   `Syntax.expr` / `Typed.checked_form` / `Array_ir.node` constructors
   required exhaustiveness arms in seven karda scan/serialize modules and
   three test harnesses; each arm is behavior-neutral for arithmetic-free
   programs (the legacy semantic test `test_karda.ml` refuses arithmetic
   with an explicit `assert_failure`, mirroring its existing treatment of
   views and Boolean reductions).
8. **No golden `.uplc` corpus exists for karda** (the `test/karda/*.golden`
   files are audit JSON rows), so none was extended; structural
   assertions (primops present/absent in the residual, guard equality,
   stamps) stand in per COMMON-LAWS. WO-M-K does not flag codegen impact
   outside karda, so `make test-golden-uplc` / `make compile-examples`
   were not run; the karda-only change cannot touch cabol goldens.

## 7. REGISTER PROPOSAL

Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/karda.md`
(controller applies; numbering continues at the controller's discretion —
the W1 lanes' proposals landed as KRD-20 on the integration branch, so
this is written as KRD-21 there; renumber freely, the ID is cited
nowhere else):

---

**KRD-21 — Integer arithmetic `` * `` / `` / `` / `` mod ``.** DO: state
fee/price/bond math as integer-width arithmetic in `require` comparisons
over checked views (KRD-20), with the bound a literal, a name bound to
one, an integer view, or arithmetic over those:

```
purpose: spending
paid: tx[`outputs;`lovelace_at("<56-hex payment credential>")]
price: 1000
qty: 2
require["fee short"] paid >= price * qty
require["half escrow"] paid / 2 >= 1000000
```

`/` truncates toward zero and `mod` keeps the dividend's sign
(`quotientInteger`/`remainderInteger`), so ``(a / b) * b + a mod b = a``
for every sign combination — `-7 / 2` is `-3` and `-7 mod 2` is `-1`.
A Lovelace width scales or divides by an integer and stays Lovelace;
`%` is NOT a modulo spelling (it is the canonical line comment, KRD-02's
comment law on the canonical lexer) — modulo spells the keyword `mod`, and
a `/` that opens a line is the q-slash comment header, not an operator.
Constant zero divisors are refused at check time (`KARD-E2031`, located
at the divisor); a divisor known only at execution is guarded at runtime
and rejects the transaction — never a default, never a partial program.
DON'T: multiply or divide two Lovelace amounts (no unit — `KARD-E2030`),
do PosixTime arithmetic, exponentiate, widen the comparison set, expect
`%` to divide (it comments out the rest of the line), or fold a
non-constant bound (`+/ …` sums are another route's fold and refuse
`KARD-E2704` in view arithmetic).

**Amendment to the KRD-15 preamble** (attested-operator set): the locked
surface's sanctioned expression set now additionally includes the KRD-21
arithmetic operators `` * `` / `` / `` / `` mod `` over integer widths in
require comparisons; the expressibility-gap rows KRD-15(5)/(6) as amended
by KRD-20 are unchanged, and subtraction/addition remain unsanctioned on
this surface (the class is "arithmetic beyond +/-" because neither ever
existed here — a translation needing them still records the gap).

---
