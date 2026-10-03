# Lane M-A report — adabasic arithmetic operators (mul/div/mod)

Branch `family/ma-gap01`, worktree `cabol-ma-gap01`, branch point
`ac04a625e` (controller HEAD at W2 dispatch). Reviewer: independent GLM-5.3
per campaign law (not the author).

## 1. Summary

Closed the lowering gap behind adabasic's `arithmetic-beyond-addsub` census
class (adabasic: 16 hits). Before this lane, `*` and `/` parsed and checked
on the canonical surface but **no route lowered them**: any validator whose
body reached them died with `ABAS-LOWER [ABAS-E2401] checked validator body
has no supported AdaBasic lowering` (demonstrated at probe: `REQUIRE Fee * 2
>= 0` checked ok, compile failed E2401). `MOD` did not exist anywhere; the
evaluator's own audit comment said so (`basic_eval.ml`, pre-lane: "The
AdaBasic surface exposes no quotient/rem/mod operators").

What shipped:

- **`MOD` operator** — soft keyword, additive-only: `MOD` is an operator
  only in multiplicative-operator position; a binding named `MOD`
  keeps parsing (tested).
- **`COMPUTE <name> AS <Type> = <expr>`** — the typed linear arithmetic
  statement (WO design constraint 1). Soft keyword at statement head; any
  other line starting with `COMPUTE` keeps following assignment rules.
  Binds an immutable LET-kind local (Core's Bind↔Let/Const discipline);
  initializer type must equal the declared type.
- **Check-time division law** — `/` or `MOD` by the *literal* 0 (plain or
  parenthesized) is a located check error, new code `ABAS-E2262`; a
  *dynamic* zero divisor still checks and rejects at runtime.
- **Reference semantics** (`Basic_eval`) — `MOD` = Haskell `mod`
  (remainder with the sign of the divisor; the same derivation
  `eval_reference.ml` uses for UPLC `modInteger`); `/` keeps the audited
  floor (`Z.fdiv` / `divideInteger`) semantics; division and modulo by
  zero stay fail-closed located evaluator errors.
- **On-chain lowering** — new parameterized arithmetic structural plan
  (ahead of the legacy shapes; unrecognized shapes fall through
  unchanged): a Spending validator with ≥1 `PARAMETER x AS INT`, body =
  COMPUTE binds + comparison REQUIRE legs + terminal ACCEPT, lowers to raw
  CPS that computes at UPLC runtime: `multiplyInteger`; floor division
  derived exactly as `(a − (a MOD b)) quotientInteger b` (the substrate's
  `/` is truncating — DEF-A-01 D-1(a) — and `a − (a MOD b)` is an exact
  multiple of `b` for every sign combination); `modInteger` directly;
  explicit `divisor = 0` check before any division-family builtin,
  rejecting through a located error term — never a default value.
  Comparisons map `</<=` directly, mirror `>/>=` onto them, `=` is
  `equalsInteger`, `<>` the inverted branch. Parameters stay the leading
  UPLC lambdas (established parameterized convention); operand uses carry
  source-located operand entries and binders carry `loc_map` entries, so
  the artifact ships a real source map.

Files touched (all inside the ACL): `src/adabasic/{syntax_ast.ml,.mli,
syntax_expression_parser.ml,syntax_parser.ml,syntax_format.ml,
syntax_validation.ml,basic_core.ml,.mli,basic_check.ml,basic_eval.ml,.mli,
basic_core_explain.ml,basic_eval_validation.ml,adabasic_canonical_cli.ml}`,
`test/adabasic/{test_ma_arith_operators.ml,dune}`.

Commits (on `family/ma-gap01` only, no trailers):

1. `9b57c8314` — gap-closure(ma): adabasic MOD operator + COMPUTE typed
   statement — surface, check, reference semantics
2. `0eaf355ae` — gap-closure(ma): parameterized arithmetic lowering —
   mul/div/mod compute at UPLC runtime
3. `49a67a51d` — gap-closure(ma): value-level tests for mul/div/mod — both
   routes, signs, fail-closed zeros, located diagnostics

## 2. Semantics table

| Form | Spelling | Operand types | Result | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|---|
| Multiply | `a * b` | Integer × Integer | Integer | `multiplyInteger` at UPLC runtime (eval: `Z.mul`) | n/a (total) |
| Divide | `a / b` | Integer × Integer | Integer | explicit `b=0` check then `(a − (a MOD b)) quotientInteger b` — exact floor quotient (`divideInteger`, Haskell `div`); eval: `Z.fdiv` | `b = 0` (literal): check-time `ABAS-E2262` at the `0` token; dynamic `b = 0`: runtime reject via located error term / evaluator `divide_by_zero` |
| Modulo | `a MOD b` | Integer × Integer | Integer | explicit `b=0` check then `modInteger` (Haskell `mod`, remainder with the sign of the divisor); eval: `Z.rem` adjusted to divisor sign | as Divide (`MOD by the literal 0` / `integer modulo by zero`) |
| COMPUTE | `COMPUTE x AS T = expr` | expr type must equal T | binds `x : T` (immutable Let-kind) | computed value bound with a fresh continuation, then in scope as a variable for later legs | initializer type ≠ declared type: `ABAS-E2206` at the initializer; duplicate name: `ABAS-E2202`; literal-zero divisor inside expr: `ABAS-E2262` |
| Comparison REQUIRE | `REQUIRE expr op expr`, op ∈ `< <= > >= = <>` | Integer × Integer | Boolean guard | direct or mirrored `lessThanInteger`/`lessThanEqualsInteger`; `=` `equalsInteger`; `<>` inverted branch; false → located `TError` "AdaBasic arithmetic REQUIRE failed" | guard false → script rejects (on Cardano an evaluation error is a rejection) |

Sign semantics (fixed and tested on BOTH routes): `7/2=3`, `−7/2=−4`,
`7/−2=−4`, `−7/−2=3` (floor, toward −∞); `7 MOD 2=1`, `−7 MOD 2=1`,
`7 MOD −2=−1`, `−7 MOD −2=−1` (sign of the divisor); invariant
`a = b·(a/b) + (a MOD b)` holds for every `b ≠ 0`.

Scope guards honored: integers only (no floats, no exponentiation);
comparisons not widened beyond the existing check surface; additive-only
(154-artifact route sweep HOLD, §4/§6).

## 3. Test evidence

New suite `test/adabasic/test_ma_arith_operators.ml` — 21 cases, both
routes:

- reference (`Basic_check` + `Basic_eval`): full sign matrices for `/` and
  `MOD`, `*` cases, the `a = b·(a/b) + (a MOD b)` invariant, division and
  modulo by zero as located `divide_by_zero` errors (span asserted at the
  operator's line/column);
- on-chain (`Adabasic_canonical_cli.compile_source` +
  `Eval_reference.run_applied`): the same floor/MOD sign matrices over
  concrete parameter applications — the derived quotient must equal the
  reference on every sign combination; runtime zero divisors fail closed
  with the explicit `equalsInteger` zero-check proven present (exactly one
  in a `>=`-comparison program) and the source map carrying the source
  file; UPLC text contains `multiplyInteger`/`quotientInteger`/`modInteger`;
- check-time: `ABAS-E2262` at the zero token's exact line:column (plain
  and parenthesized), dynamic zero divisors still check, COMPUTE type
  mismatch / operand-type / duplicate-name located diagnostics, malformed
  trailing `MOD` located (`ABAS-E2101`, 5:25), `MOD` as a binding name
  still parses+checks, format round-trip re-checks.

Commands run (serialized, `DUNE_CACHE=enabled`, host-load law):

- `direnv exec . dune build -j 1` → exit 0 (green).
- `direnv exec . dune test -j 1` (adabasic scope first, then full):
  `dune runtest test/adabasic --force` → two blocks, all OK including
  `Ran: 21 tests ... OK`.
- Full gate, all actions re-executed: `direnv exec . dune test -j 1
  --force` → exit 1 with the failing-signature analysis below. NOTE: a
  plain `dune test -j 1` immediately after local runs replayed passing
  suites from the shared dune cache without printing them (16 `Ran:`
  blocks); `--force` executes every suite (231 `Ran:` blocks) and is the
  run of record. My first (non-force) run's 11 printed signatures are a
  subset of the force run's — nothing failed only under `--force` except
  the two flaky classes characterized below.

Full-suite failure accounting (gate law: no NEW signature vs
`base-test-failures.txt`, 13 recorded):

- 11 signatures match the recorded base set exactly: `constant
  provenance:6,7`; `CPS producer seams:0,1,10,11,12,13`;
  `flagship-envelope:5`; `test_blaster_theorem_keywords:2`;
  `threshold-v2:15`.
- 2 recorded base signatures do NOT reproduce at this branch point, both
  with branch-point evidence, neither touched by this lane:
  `a4g-fc05-residual:12` — `test/adabasic/test_a4g_fc05_residual.ml` has
  no dune stanza anywhere (orphaned since at least the M33 split,
  `6c6ed9515`), so `dune test` never executes it;
  `pascard-pc03-installed-api:0` — the W1 merge deliberately re-pinned
  PC-03 (`e09c16cdf` "deliberate PC-03 re-pin … (R-P directive)"); the
  suite passes 3/3 in the nix env at this branch point (run directly).
- 15 additional signatures appear only when every suite is force-rerun;
  both are pre-existing, demonstrated, and adabasic-unlinked:
  - `driver-d2:*` (13) and `driver-d3:22` — process-driver suites whose
    assertions carry 1.000-second route-time budgets; they fail under
    full-suite contention ("route exceeded 1.000 seconds") and pass in
    isolation: `test_driver_d2.exe` alone → `Ran: 50 tests … OK` (19.47s)
    in this same worktree. This is exactly the "contended timing run is
    inconclusive" class of the campaign scheduling law; the suites link
    `cabol.family_driver cabol.family_evidence cabol.common unix ounit2`
    — no `cabol.adabasic`.
  - `reg-c07-lexer-columns:16` (CABOL preprocessor PARSE-004 location;
    links `cabol_preprocessor cabol_parser cabol_common` — no adabasic)
    — proven FLAKY, not diff-caused: the exe is byte-identical in my tree
    and in a clean `git archive` checkout of the base `ac04a625e` (md5
    `d2661f0780886b4968d1e4dd8014468f` both), yet interleaved runs of the
    two identical binaries from the same cwd flip
    `FAILED/FAILED/OK/OK/FAILED/OK/OK/FAILED/OK/OK` (10 runs). The base
    tree reproduces both outcomes. The base record does not contain it
    because a non-force run replays it from cache (as my first full run
    shows).
- My lane's suite: 21/21 OK in the force run.

Route sweep (additive-only): the 154 recorded adabasic entries of
`sweep-stage0-baseline.jsonl` replayed (`dune exec adabasic -- parse`,
exit codes vs recorded): **HOLD=154, REGRESS=0**.

## 4. Fixture pin check

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,
pascard,abas,karda,clog}` — before (at base) and after (at HEAD):
byte-identical, diff empty.

| fixture | sha256 (before = after) |
|---|---|
| `.cabol` | `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` |
| `.pascard` | `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` |
| `.abas` | `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` |
| `.karda` | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` |
| `.clog` | `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` |

Route exits, before and after, all five commands: exit 1 / 1 / 1 / 1 / 1
(`cabol parse`, `pascard parse`, `adabasic parse`, `karda check`,
`cardalog check`) — identical lists; the locked surface still rejects on
the pre-lock routes exactly as recorded.

## 5. GAP-class retirement claim

Census `census-stage0.json`, class `arithmetic-beyond-addsub`
(adabasic: 16 of 77 TOTAL). This lane **narrows to the parameterized
expressible subset and retires the operator half** of the adabasic
bullets: integer `*`, `/` (floor), `MOD` (sign-of-divisor) now exist on
the canonical surface with fixed semantics, fail-closed zero divisors,
and real UPLC lowering — fee/price/bond LIMITATIONS bullets of the shape
"fee math collapses without mul/div/mod" can be discharged where the
values arrive as validator parameters (`COMPUTE Gross AS INT = Price *
Quantity`, basis-point style `Gross / 100`, even-lot checks
`Quantity MOD 1000`, with comparison REQUIREs).

Still open inside the class (recorded, not hidden): arithmetic over
**decoded datum fields** (`SPENDING CONTEXT` / `WITH DATUM` bodies) and
inside the fixed CONTEXT leg family does not lower — see §6 blocker.
Those census bullets remain gap until the substrate seam exists.

## 6. Uncertainties / findings

1. **ACL blocker (admitted limitation): the CONTEXT route cannot lower
   arithmetic inside this lane's ACL.** The backend fragment layer
   (`Residual_sc_fragment` / `Enrolled_sc_fragment`) exposes only
   fixed-shape legs (signer / validity / paid / hashlock / mint …); the
   `fragment` type is abstract with no raw-term seam, and no arithmetic
   combinator exists (grep: no `PMul`/`PDiv`/`PMod` anywhere under
   `src/backend/`). Generalizing arithmetic to datum-field operands needs
   one substrate combinator (e.g. a
   `with_integer_binding_in_decoded`-shaped seam binding a computed
   integer over decoded-datum variables, plus an integer-comparison leg).
   Precedent: lane R-P's substrate combinator landed via explicit
   controller ACL amendment (`56ca3bacd`). Per COMMON-LAWS I did not
   touch `src/backend/`; the lane instead lowered the parameterized
   route, which needs no substrate change. The lane is therefore
   **partial on the census class**: parameterized fee/price/bond math
   lands; datum-field arithmetic does not.
2. Where arithmetic appears outside the plan (e.g. CONTEXT bodies,
   non-parameterized structural shapes), the compile route still refuses
   with the pre-existing `ABAS-E2401` — unchanged behavior, matching the
   additive-only law.
3. UPLC `error` carries no payload (`codegen_textual.ml` drops the TError
   message), so the runtime zero-divisor rejection is fail-closed but its
   message/location are not observable in the executed artifact; the
   location evidence for the runtime site is the source map (asserted in
   tests), and the located diagnostic for literal zeros is the check-time
   `ABAS-E2262` twin. House law ("refuse loudly") is met by the explicit
   in-program zero check; the evaluator route reports the located error.
4. Two `Unused binding: ctx` warnings are emitted for arithmetic programs
   that read no context field (parameters only). They are warnings, not
   errors; suppressing them would mean fabricating a context read.
5. Compile constants (`CONST`) are host-normalized before lowering as
   before; arithmetic over CONST-folded literals inside a plan therefore
   host-folds where the backend optimizer folds constants (documented
   behavior, unchanged by this lane).
6. Pre-existing breakage demonstrations are in §3 (driver-d2/d3 load
   flakes; reg-c07 flake with the byte-identical-binary experiment; two
   stale base signatures with branch-point causes). None was "fixed"
   inside this lane.
7. The WO's parenthetical "UPLC `divideInteger` truncates toward zero" is
   factually wrong per this repository's own audited record
   (`basic_eval.ml` UPLC DivideInteger audit 2026-08-22; `eval_reference.ml`
   "divide/mod are FLOOR … quotient/rem are truncate-toward-zero"). The
   lane followed the audited record: `/` is floor (`divideInteger`
   semantics), as AdaBasic's evaluator already was; the WO's operative
   requirement ("pick, document, and test the sign behavior explicitly")
   is satisfied.

## 7. REGISTER PROPOSAL

Verbatim-ready for `sections/adabasic.md` (controller applies; next free
number after ABA-24):

---

**ABA-25 — Integer arithmetic is a typed `COMPUTE` statement, never
inline policy math; `MOD` pairs with floor `/`.** Fee/price/bond
arithmetic is spelled as linear typed statements whose operands are
parameters, integer literals, previously COMPUTEd locals, or `+ - * /
MOD` over them (gap-closure 2026-10-03 lane M-A). `/` is **floor**
division (UPLC `divideInteger`, rounds toward −∞: `−7 / 2 = −4`); `MOD`
is the paired remainder with the **sign of the divisor** (UPLC
`modInteger`: `−7 MOD 2 = 1`, `7 MOD −2 = −1`); `a = b·(a/b) + (a MOD b)`
holds for every `b ≠ 0`. A literal-zero divisor (`/ 0`, `MOD 0`) is a
check-time error (`ABAS-E2262`); a dynamic zero divisor rejects the
script at evaluation (fail-closed, never a default). Arithmetic
operands must be `INT`; a datum-field operand is still a gap (ABA-20)
until a route sanctions it. DO:

```basic
CONTRACT FeeBasis
TARGET Cardano.PlutusV3
VALIDATOR Claim SPENDING
PARAMETER Price AS INT
PARAMETER Quantity AS INT
PARAMETER Floor AS INT
COMPUTE Gross AS INT = Price * Quantity
COMPUTE BasisPoints AS INT = Gross / 100
COMPUTE OddLot AS INT = Quantity MOD 1000
REQUIRE BasisPoints >= Floor
REQUIRE OddLot = 0
ACCEPT
END VALIDATOR
END CONTRACT
```

DON'T: inline arithmetic chains inside a REQUIRE where a named COMPUTE
keeps the policy linear (`REQUIRE Price * Quantity / 100 >= Floor` is
unreadable policy math); `COMPUTE X AS INT = A / 0` (never runs —
`ABAS-E2262`); any float spelling or `^` exponentiation (CBL-25 family
law: integers only).

Amendment to the **ABA-20** table (new row, replacing the implicit "no
arithmetic" posture):

| Construct | Status | Required action |
|---|---|---|
| Integer arithmetic (`COMPUTE x AS INT = …`, `*`, `/` floor, `MOD`, comparison REQUIRE legs over parameters/literals/COMPUTEd locals) | Sanctioned as of lane M-A (2026-10-03) on the parameterized structural route; datum-field operands not yet lowerable | Spell per ABA-25; record datum-field arithmetic as a gap (ABA-20) until a route sanctions it |

---

Report authored 2026-10-04 by the M-A implementation lane (GLM-5.3-Flash
session-model worker, per the campaign's provider directives). All gates
in §3–§4 were executed in this worktree during this lane.
