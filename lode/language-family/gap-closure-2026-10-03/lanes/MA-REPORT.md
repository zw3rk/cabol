# Lane M-A report — adabasic arithmetic operators (mul/div/mod)

Branch `family/ma-gap01`, worktree `cabol-ma-gap01`, branch point
`ac04a625e` (controller HEAD at W2 dispatch). Reviewer: independent GLM-5.3
per campaign law (not the author).

**Round-2 revision (2026-10-04).** Round-1 review verdict: REVISE
(`lode/critical-review/gap-closure-w2/ma/REVIEW.md`), two findings, both
fixed in this round:

- **F1 (blocking, additive-only breach) — fixed** (`c19f2c796`): the
  parameterized-arithmetic recognizer accepted bodies with ZERO COMPUTE
  binds, so pre-existing no-new-form programs changed compile behavior —
  worst case an accept-only parameterized validator lost the legacy route's
  purpose guard (19052-byte guarded accept → 77-byte unconditional unit),
  and a comparison-only REQUIRE body stopped being the ABAS-E2401 it always
  was. The plan walk now requires **≥1 COMPUTE bind** (the terminal-ACCEPT
  arm only succeeds when a bind was seen), and both reviewer probe shapes
  are pinned as tests. Post-fix, probe P2's artifact is **byte-identical**
  to the pre-lane base artifact (sha256 `4665940e…c7bd09`, verified with
  `cmp` against the reviewer's preserved `/tmp/ma-probe/p2-base.uplc`), and
  probe P1 is again exit 1 with
  `[ABAS-E2401] checked validator body has no supported AdaBasic lowering`.
- **F2 (minor) — fixed** (`1474078eb`): check-time literal-zero detection
  now looks through `Unary (Negate | Positive)`, so `A / -(0)` (nested
  spellings included) is a located `ABAS-E2262` at the `-` position; a
  negated non-literal divisor stays dynamic (runtime rejects, unchanged).
  The reviewer offered "extend or disclose"; extending was cheap, so it is
  extended, not disclosed.

**Round-3 revision (2026-10-04).** Round-2 review verdict: REVISE
(`lode/critical-review/gap-closure-w2/ma/REVIEW-R2.md`), one blocking
finding, fixed in this round:

- **N1 (blocking, additive-only) — fixed** (`024bc29cc`): the round-2
  "≥1 COMPUTE bind" floor was implemented as "≥1 `Core.Bind` with kind
  `Let`" — but the pre-lane `LET name = expr` statement elaborates to
  exactly that same node, so the pure-legacy program P3 (`PARAMETER A AS
  INT / LET X = A + 1 / REQUIRE X >= A / ACCEPT`) — `ABAS-E2401`-rejected
  at base — compiled through the plan at the round-2 fix HEAD (verified
  here: exit 0, 415-byte artifact with `addInteger` +
  `lessThanEqualsInteger`, binder `adabasic_computed_1_9`). Fix: COMPUTE
  now elaborates to a distinct `Core.Compute` binding kind (set only by
  the COMPUTE arm of `basic_check.ml`), and the plan walk requires that
  kind instead of the generic `Let`. P3 is again exit 1 with
  `[ABAS-E2401] checked validator body has no supported AdaBasic
  lowering` (5:1, no artifacts) and is pinned as a test. P1 (E2401) and
  P2 (base artifact byte-identical, sha `4665940e…c7bd09`) re-verified
  unchanged at the fix HEAD.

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
  Binds an immutable local of COMPUTE's own Core binding kind (round-3
  N1: distinct from `Let`, which the legacy `LET` statement elaborates
  to, so lowering plans can require the new form specifically); the
  Bind preflight accepts it alongside LET/CONST. Initializer type must
  equal the declared type.
- **Check-time division law** — `/` or `MOD` by the *literal* 0 (plain,
  parenthesized, or — round 2 — negated/positive unary spellings like
  `-(0)`, nested included) is a located check error, new code `ABAS-E2262`;
  a *dynamic* zero divisor still checks and rejects at runtime.
- **Reference semantics** (`Basic_eval`) — `MOD` = Haskell `mod`
  (remainder with the sign of the divisor; the same derivation
  `eval_reference.ml` uses for UPLC `modInteger`); `/` keeps the audited
  floor (`Z.fdiv` / `divideInteger`) semantics; division and modulo by
  zero stay fail-closed located evaluator errors.
- **On-chain lowering** — new parameterized arithmetic structural plan
  (ahead of the legacy shapes; unrecognized shapes fall through
  unchanged): a Spending validator with ≥1 `PARAMETER x AS INT`, body =
  **at least one COMPUTE bind** (the ≥1-bind floor added in round 2 is the
  additive-only guard: without it the plan captured pre-existing
  no-new-form programs — see the round-2 note above) plus comparison
  REQUIRE legs in any order, terminal ACCEPT, lowers to raw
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
4. `a49a5aef2` — the round-1 review dossier (reviewer's commit)
5. `c19f2c796` — round 2, F1: arithmetic plan requires ≥1 COMPUTE bind +
   P1/P2 pin tests
6. `1474078eb` — round 2, F2: negated literal zeros are check-time literal
   zeros + located test
7. `024bc29cc` — round 3, N1: COMPUTE gets its own Core binding kind; the
   plan requires it (legacy LET no longer satisfies the floor) + P3 pin test

## 2. Semantics table

| Form | Spelling | Operand types | Result | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|---|
| Multiply | `a * b` | Integer × Integer | Integer | `multiplyInteger` at UPLC runtime (eval: `Z.mul`) | n/a (total) |
| Divide | `a / b` | Integer × Integer | Integer | explicit `b=0` check then `(a − (a MOD b)) quotientInteger b` — exact floor quotient (`divideInteger`, Haskell `div`); eval: `Z.fdiv` | `b = 0` (literal): check-time `ABAS-E2262` at the `0` token; dynamic `b = 0`: runtime reject via located error term / evaluator `divide_by_zero` |
| Modulo | `a MOD b` | Integer × Integer | Integer | explicit `b=0` check then `modInteger` (Haskell `mod`, remainder with the sign of the divisor); eval: `Z.rem` adjusted to divisor sign | as Divide (`MOD by the literal 0` / `integer modulo by zero`) |
| COMPUTE | `COMPUTE x AS T = expr` | expr type must equal T | binds `x : T` (immutable, COMPUTE's own Core binding kind) | computed value bound with a fresh continuation, then in scope as a variable for later legs | initializer type ≠ declared type: `ABAS-E2206` at the initializer; duplicate name: `ABAS-E2202`; literal-zero divisor inside expr: `ABAS-E2262` |
| Comparison REQUIRE | `REQUIRE expr op expr`, op ∈ `< <= > >= = <>` | Integer × Integer | Boolean guard | direct or mirrored `lessThanInteger`/`lessThanEqualsInteger`; `=` `equalsInteger`; `<>` inverted branch; false → located `TError` "AdaBasic arithmetic REQUIRE failed" | guard false → script rejects (on Cardano an evaluation error is a rejection) |

Sign semantics (fixed and tested on BOTH routes): `7/2=3`, `−7/2=−4`,
`7/−2=−4`, `−7/−2=3` (floor, toward −∞); `7 MOD 2=1`, `−7 MOD 2=1`,
`7 MOD −2=−1`, `−7 MOD −2=−1` (sign of the divisor); invariant
`a = b·(a/b) + (a MOD b)` holds for every `b ≠ 0`.

Scope guards honored: integers only (no floats, no exponentiation);
comparisons not widened beyond the existing check surface; additive-only —
the plan lands only bodies that use the new COMPUTE form (round 3: the
walk requires ≥1 bind of COMPUTE's own elaboration-level `Core.Compute`
kind, which the legacy `LET` statement does not produce — pinned by the
P1/P2/P3 tests), and the 154-artifact route sweep HOLDs (§4/§6;
parse-level sweep plus the round-2/3 compile-level pins).

## 3. Test evidence

New suite `test/adabasic/test_ma_arith_operators.ml` — 25 cases after
round 3 (21 round-1 + 3 round-2 pins: P1, P2, negated-zero + 1 round-3
pin: P3), both routes:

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
- check-time: `ABAS-E2262` at the zero token's exact line:column (plain,
  parenthesized, and — round 2 — negated `-(0)` / `+(0)` / nested, with the
  negated *dynamic* divisor `-(B)` still checking), dynamic zero divisors
  still check, COMPUTE type mismatch / operand-type / duplicate-name
  located diagnostics, malformed trailing `MOD` located (`ABAS-E2101`,
  5:25), `MOD` as a binding name still parses+checks, format round-trip
  re-checks;
- round-2 additive-only pins: P1 (comparison-only, no COMPUTE) compiles to
  nothing with the `[ABAS-E2401]` refusal; P2 (accept-only) keeps the
  legacy structural-accept route — asserted via the route's encoded version
  marker, the purpose-guard branch, a >1000-byte artifact, and runtime
  proof that a Spending context accepts while a Minting context rejects;
- round-3 additive-only pin: P3 (arithmetic through the pre-lane legacy
  `LET` statement, no COMPUTE anywhere) compiles to nothing with the
  `[ABAS-E2401]` refusal — the round-2 kind-generic floor would have
  admitted it (finding N1).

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

### Round-2 gates (run of record at fix HEAD `1474078eb`)

Controller ruling for this round scopes the gates to: serialized build
`-j 1`, language-scoped tests green, fixture pin check, plus the
ruling-specific tests. All run in this worktree:

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → **exit 0**.
- `DUNE_CACHE=enabled direnv exec . dune runtest test/adabasic --force -j
  1` → **exit 0**; tails: `Ran: 12 tests … OK` / **`Ran: 24 tests … OK`**
  (21 round-1 + P1, P2, negated-zero pins) / `Ran: 10 tests … OK`.
- Intermediate-commit check: the F1-only commit `c19f2c796` was
  independently green — detached worktree at that commit, same command →
  exit 0, `Ran: 23 tests … OK` (21 + the two F1 pins, before the F2 test
  existed).
- `DUNE_CACHE=enabled direnv exec . dune runtest test/family --force -j 1`
  → **exit 0** (`Ran: 18/16/31 tests … OK`) — extra coverage beyond the
  ruling's list: `test/family` is the only dune dir outside
  `test/adabasic` that links `cabol.adabasic` (grepped all `test/` dune
  stanzas).
- **Full-repo force suite NOT re-run this round** (disclosed, deliberate):
  round 1 ran `dune test -j 1 --force` over all 231 suites with the full
  failure accounting above; the round-2 diff restores pre-lane behavior
  for zero-bind shapes and only newly rejects `-(0)`-style divisor
  programs at check time, so no suite outside the adabasic-scoped runs
  above can observe it — and every suite that links adabasic was run green
  (test/adabasic, test/family). The round-1 accounting (pre-existing
  driver-d2/d3 load flakes, reg-c07 proven flaky, two stale base
  signatures) stands unchanged.
- **Reviewer probes re-run at the fixed HEAD** (sources preserved by the
  reviewer at `/tmp/ma-probe/p1.abas`, `p2.abas`;
  `dune exec adabasic -- compile <probe> -o <out>`):
  - P1 (params + `REQUIRE A >= B` + ACCEPT, no COMPUTE): **exit 1**,
    `[ABAS-E2401] checked validator body has no supported AdaBasic
    lowering` — stays rejected, as before the lane.
  - P2 (`PARAMETER A AS INT` + ACCEPT): **exit 0**, artifact 19052 bytes,
    `cmp` vs the reviewer's preserved base artifact: **byte-identical**
    (sha256 `4665940ea40a0452520f117425068f29277af2d766f481beca171cd784c7bd09`
    both) — the purpose-guarded legacy artifact, exactly as before.
- **154-entry parse sweep re-run** at the fixed HEAD (script over
  `sweep-stage0-baseline.jsonl`, `dune exec adabasic -- parse` per entry,
  exit vs recorded): **HOLD=154, REGRESS=0**.

### Round-3 gates (run of record at fix HEAD `024bc29cc`)

Round-2 review N1 demands the same serialized scope. All run in this
worktree:

- **N1 reproduced before the fix** (round-2 HEAD `a166cd5ee`):
  `dune exec adabasic -- compile p3.abas` (P3 = `PARAMETER A AS INT /
  LET X = A + 1 / REQUIRE X >= A / ACCEPT`) → **exit 0**, 415-byte
  artifact with `addInteger` + `lessThanEqualsInteger`, binder
  `adabasic_computed_1_9` — the breach, as the reviewer recorded.
- After the fix, the same probe → **exit 1**,
  `p3.abas:5:1: error: [ABAS-LOWER] [ABAS-E2401] checked validator body
  has no supported AdaBasic lowering`, no artifact written.
- Round-2 probes re-run at the fix HEAD, behavior unchanged: P1 →
  **exit 1**, `ABAS-E2401`, no artifact; P2 → **exit 0**, 19052 bytes,
  sha256 `4665940ea40a0452520f117425068f29277af2d766f481beca171cd784c7bd09`,
  `cmp` vs the round-1 preserved base artifact `/tmp/ma-probe/p2-base.uplc`
  → **byte-identical**. A COMPUTE-positive program (`COMPUTE X AS INT =
  A * 2 + 1` + `REQUIRE X >= A`) still routes through the plan (exit 0,
  `multiplyInteger` in the artifact).
- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → **exit 0**.
- `DUNE_CACHE=enabled direnv exec . dune runtest test/adabasic --force
  -j 1` → **exit 0**; tails: `Ran: 12 tests … OK` / **`Ran: 25 tests …
  OK`** (24 + the P3 pin) / `Ran: 10 tests … OK`.
- `DUNE_CACHE=enabled direnv exec . dune runtest test/family --force -j
  1` → **exit 0** (`Ran: 18/16/31 tests … OK`).
- Fixture pins: no fixture path touched by the round-3 diff (`git diff
  --name-only a166cd5ee..024bc29cc` = the 8 src/adabasic + test/adabasic
  files only); the §4 digests therefore stand as measured at round 2.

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

Round-2 re-run at fix HEAD `1474078eb`: digests byte-identical to the
table above (all five), route exits again 1 / 1 / 1 / 1 / 1.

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
   additive-only law. **Round-2 correction of this item:** the round-1
   text claimed this while the recognizer actually accepted zero-bind
   bodies (review finding F1), so the claim was true only at parse level.
   **Round-3 correction of the round-2 correction:** the ≥1-COMPUTE-bind
   floor (`c19f2c796`) was still not enough — the floor keyed on the
   generic `Let` bind kind, which the legacy `LET` statement also
   elaborates to, so a pure-LET arithmetic body flipped
   rejected→accepted (review finding N1, probe P3). The plan now
   requires COMPUTE's own elaboration-level `Core.Compute` binding kind
   (`024bc29cc`), the claim holds at compile level, and P1/P2/P3 pin it.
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

**ABA-47 — Integer arithmetic is a typed `COMPUTE` statement, never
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
| Integer arithmetic (`COMPUTE x AS INT = …`, `*`, `/` floor, `MOD`, comparison REQUIRE legs over parameters/literals/COMPUTEd locals) | Sanctioned as of lane M-A (2026-10-03) on the parameterized structural route; datum-field operands not yet lowerable | Spell per ABA-47; record datum-field arithmetic as a gap (ABA-20) until a route sanctions it |

---

Report authored 2026-10-04 by the M-A implementation lane (GLM-5.3-Flash
session-model worker, per the campaign's provider directives). All gates
in §3–§4 were executed in this worktree during this lane. Round-2 revision
authored 2026-10-04 by the same lane's fix worker: the §3 round-2 gate
block, §4 re-run line, and the §6.2 correction were executed and verified
against fix HEAD `1474078eb` in this worktree. Round-3 revision authored
2026-10-04 by the round-2 finding's fix worker: the §2/§6.2 corrections
and the §3 round-3 gate block (N1 reproduction, P3 rejection, P1/P2
re-verification, serialized gates) were executed and verified against fix
HEAD `024bc29cc` in this worktree.
