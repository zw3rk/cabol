# TP-REPORT — lane T-P (pascard validity upper bound + strict fences)

Worktree `cabol-tp-gap01`, branch `family/tp-gap01` (base
`ac04a625e` — the controller HEAD at W2 dispatch: W1 merge + PC-03
re-pin). Work order: `work-orders/WO-T-P.md`; laws:
`work-orders/COMMON-LAWS.md`. Implementing worker: GLM-5.3-Flash.
Date: 2026-10-04.

## 1. Summary

Closed the pascard half of the **validity upper bound / strict fences /
infinite-bound** gap class with two sanctioned upper-bound fence
predicates in the evidenced `Starts*` family (WO design constraint 1,
the PAS-16 helper-mapping law), spelled
`require Context.Validity.EndsBefore(bound);` and
`require Context.Validity.EndsAtOrBefore(bound);` on the canonical
PAS-17 shells 1/2, lowered by a new pascard-side CPS route module
(`src/pascard/validity_upper.ml`, sealed `private_modules`) through
`Canonical_v2.check_typed` / `compile_typed` route dispatch — the exact
architecture the reviewed V-P lane shipped for the value predicates
(the backend fragment module is closed and `src/backend` is outside the
lane ACL; `validity_upper` shares V-P's small CPS walk builders and
diagnostic helpers, which are library-private to this tree).

- `EndsBefore(bound)` — strict: accepts iff the interval's **effective
  upper endpoint** `< bound` (vodka `valid_before(t)`'s pinned reading).
- `EndsAtOrBefore(bound)` — non-strict: accepts iff effective upper
  `<= bound`.
- Both decode the REAL Plutus V3 interval (TxInfo field 7 →
  `Interval = Constr 0 [LowerBound, UpperBound]`, `Bound = Constr 0
  [Extended, Closure]`, `Extended = NegInf 0 | Finite 1 [t] | PosInf 2`,
  `Closure` tag 1 = closed) and **fail closed on an infinite upper
  bound**: `PosInf` — the default open-ended transaction interval — and
  the degenerate `NegInf` both leave the fence FALSE (the ordinary
  reject; never wall-clock, never a sentinel). The closure flag is
  honored with the kernel `interval.ml` effective-endpoint semantics the
  backend's own validity walks use: a closed upper bound `t` means
  "valid through t" (effective endpoint `t`); an open bound ends the
  interval at `t-1`.

**On the WO's "upper bound as a readable value" bullet:** for pascard
the controller-set style (constraint 1) is the predicate family — the
surface has no value expressions and only the `>=` comparison inside
`CountUnique(…) >= n` (PAS-15(11)), so there is no comparison operator a
raw projected value could feed. The two fences ARE the sanctioned
readable-value surface: they read the finite upper bound and compare it
against a datum/literal bound, with the infinite case pinned FALSE.
This mapping is recorded here rather than silently narrowing the WO.

Files touched (all inside the ACL):

- `src/pascard/surface_ast.{ml,mli}` — two `v2_requirement`
  constructors.
- `src/pascard/surface_bridge.ml` — canonical token-walk parse of the
  two spellings in `v2_context_requirement` (fixed one-operand order;
  malformed arity falls through to the expected-`<token>` diagnostics
  naming the exact position).
- `src/pascard/surface_resolve.ml` — bound resolution via the family's
  `expect_int_operand` (integer literal / integer const /
  `Datum.<field>` typed `Integer`/`PosixTime`/`Lovelace`) + the family's
  negative-literal law (PASC-P5-E009 "must be non-negative").
- `src/pascard/pascore.{ml,mli}` — two typed `v2_predicate`
  constructors + equality arms.
- `src/pascard/datum_bound_core.ml` — context-occurrence extractor arms
  (source-map origin tracking).
- `src/pascard/validity_upper.{ml,mli}` (new, `private_modules`) — the
  fence route: scan (claim/refuse/route), check, and CPS compile; the
  upper-bound mirror of the backend's `validity_starts_core`.
- `src/pascard/canonical_v2.ml` — route dispatch in `check_typed` /
  `compile_typed` (fence scan runs before the V-P scan so fence programs
  get fence-route diagnostics); requirement pretty-printer and
  predicate-span arms.
- `src/pascard/value_predicates.ml`, `src/pascard/v2_teaching.ml`,
  `src/pascard/v2_teaching_core.ml` — total-match arms only (pretty
  names; located refusals for the routes the fences never reach — the
  fences are routed to `Validity_upper` before either).
- `src/pascard/dune` — module registration; `validity_upper` in
  `private_modules` (installed CMI inventory unchanged apart from the
  extended `pascore`/`surface_ast` interfaces — see §6.2).
- `test/pascard/test_tp_validity_upper.ml` (new) + `test/pascard/dune`
  stanza — the value-level test suite.

Commits on `family/tp-gap01`:

- `a64129cbf` gap-closure(t-p): pascard validity upper-bound fences
  (EndsBefore/EndsAtOrBefore)
- `dcebcaffd` gap-closure(t-p): fence route value tests — ticks,
  infinite fail-closed, located diagnostics

## 2. Semantics table

ScriptContext decode mirrors the backend's documented V3 ABI:
ScriptContext = Constr 0 [TxInfo; Redeemer; ScriptInfo]; TxInfo field 7
is the validity range; the walk checks the ScriptContext and TxInfo
constructor tags and the Interval's exact two-field arity (tails + null
check) before projecting, so malformed encodings fail closed without
traversing attacker-supplied excess fields. The route is Spending-gated
under the source-wins effective-purpose convention (declared purpose
wins; a program declaring none defaults to Spending; a non-Spending
effective purpose refuses located PASC-P5-E013) — the same gate the
`Starts*` legs carry on the canonical route, and the same S-02
`Purpose_gate` emission.

| Form | Surface spelling | Argument types | Return | Lowering (one sentence) | Failure mode on missing/malformed data |
|---|---|---|---|---|---|
| Strict upper fence | `require Context.Validity.EndsBefore(b);` | `b`: integer literal, integer const, or `Datum.<field>` typed `Integer`/`PosixTime`/`Lovelace` | require guard (Bool) | UnConstrData the TxInfo valid-range Interval (tag-checked, arity-checked), project `UpperBound`, decode `Bound = Constr 0 [Extended, Closure]`, demand `Extended = Finite(1)` and UnIData its POSIXTime, read the Closure bool (tag 1 = closed), compute the effective endpoint (`closed ? t : t-1`), accept iff `PLt [eff; b]` | a non-finite Extended (`PosInf` = the open-ended default, or the degenerate `NegInf`) runs the fence's ordinary reject — the fence is FALSE there, fail-closed; a wrong Interval/Bound tag rejects; a non-integer POSIXTime errors the UPLC builtin (fail closed); a missing datum field (for `Datum.b` bounds) errors the builtin; a Nothing spending datum rejects at the decode prologue |
| Non-strict upper fence | `require Context.Validity.EndsAtOrBefore(b);` | as above | require guard (Bool) | same walk; accept iff `PLte [eff; b]` | as above |

Operand policy (family law, policy-visible):

- **Negative literal bounds refuse at check time** (PASC-P5-E009, the
  `Starts*` deadline law, mirrored). A negative live (datum) bound is a
  well-defined comparison (the interval's effective endpoint is
  `>= −1` on these fixtures, so it simply never fences before a negative
  bound) — no special guard, exactly like the `Starts*` mirror.
- **Redeemer operand reads refuse located** (PASC-P5-E025 posture
  message at the read's span) — the recorded V-P posture for
  pascard-side residuals; the `Starts*` legs' redeemer-operand support
  (R-P) lowers through backend fragments this lane cannot reach.
- **Datum bounds** must index the single declared record carrying the
  field; unknown fields refuse at resolve time (PASC-P5-E023, located at
  the field), wrong-typed fields at resolve time (PASC-P5-E005),
  ambiguous/undeclared at check time (PASC-P5-E025).
- **No `Datum.deadline` special case**: unlike `StartsAtOrAfter` (whose
  `Datum.deadline` spelling is a legacy lower-bound alias,
  `V2_validity_datum_deadline`), an upper fence on `Datum.deadline` is a
  genuine upper fence on that field.

Composition posture (the recorded V-P law): both fences lower as ONE
pascard-side residual for the whole program, so a program carries
fences only — a fence mixed with a legacy fragment leg or a value
predicate refuses located (PASC-P5-E025, naming the offending leg
kind), a fence under `case` dispatch refuses located, and fence-free
programs never enter the fence route (byte-for-byte pre-lane routing).
Composition needs the backend fragment seam (lane S-C's leaf-fragment
constructor); that is the W1-recorded lane-ACL finding, not a semantics
decision. The menhir route (PAS-17 shells 3/4) is NOT extended — the
controller's round-2 VP ruling puts shell-3/4 support in
route-landing (Q-R) scope; corpus artifacts on those shells keep
rejecting the new spellings (additive: previously-rejected stays
rejected).

## 3. Test evidence

All commands serialized (`-j 1`, `DUNE_CACHE=enabled`, `direnv exec .`),
run in this worktree during this lane.

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0 (full
  project) after each implementation commit.
- New suite `test/pascard/test_tp_validity_upper` (11 cases, OUnit,
  sequential stanza): **Ran: 11 tests in: 0.43 seconds. OK** —
  `dune exec -j 1 test/pascard/test_tp_validity_upper.exe`. Coverage:
  parse positivity (both spellings, PAS-17 shells 1 and 2, literal and
  `Datum.<field>` operands, composite two-fence program); concrete-case
  evaluation through `Canonical_v2.compile_source` +
  `Eval_reference.evaluate_validator_with_data` on REAL interval
  fixtures (the test builds `Interval`/`Bound`/`Extended`/`Closure`
  Data directly and swaps TxInfo field 7);
  **boundary-tick discrimination** on a CLOSED upper at 5000
  (`EndsAtOrBefore`: 4999 reject / 5000 accept / 5001 accept;
  `EndsBefore`: 4999 reject / 5000 reject / 5001 accept — the exact
  tick discriminates the spellings) and on the chain-default OPEN upper
  at 5000 (effective endpoint 4999: `EndsAtOrBefore` 4998 reject /
  4999 accept; `EndsBefore` 4999 reject / 5000 accept — the one-tick
  shift the closure flag causes); **the infinite-upper-bound corner**
  (`PosInf` rejects under both spellings at bound 5000 and at 10^12;
  the degenerate `NegInf` rejects too); datum-bound expiry fences
  (positive at the exact tick, t-1 reject, t+1 accept, strict variant
  discriminated, `PosInf` still fail-closed); composite fence ordering;
  residual structure markers (`unConstrData`, `unIData` — the real
  interval walk) + `residual_mode = Residual` + source map v3 present;
  located diagnostics: PASC-P5-E009 negative literal bound at
  `file:8`, PASC-P5-E023 unknown datum field at `file:8`, PASC-P5-E005
  wrong-typed datum field at `file:8`, PASC-P5-E025 mixed-legacy at
  `file:8`, mixed-value at `file:8`, case placement at `file:11`,
  redeemer operand at `file:8`, and PASC-P5-E013 declared `purpose
  minting` at line 1 (compiling no artifacts); and additivity (legacy
  `StartsAtOrAfter` route compiles unchanged; the FC05 vault family
  program still compiles).
- Non-vacuity: in the working runs the suite caught two real walk bugs
  before they were fixed — a double `PHeadList` in the walk (evaluator
  failure `headList: non-list arg` surfaced as 7 suite failures) and a
  bridge dispatch pattern typo (`endsatobefore` vs the correct
  lowercase `endsatorbefore`, surfaced as 10 parse failures). The
  boundary-tick assertions distinguish accept / reject / walk-crash
  outcomes, so a broken walk cannot pass them vacuously.
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 ./test/pascard
  --force` → exit 1 with **58 suites, 55 OK, 3 FAILED**:
  `flagship-envelope:5` (native artifact and sizes),
  `threshold-v2:15` (v2 size and cost envelopes),
  `pascard-pc03-installed-api:0` (Lower/Pascard CMI digests match
  approved PC-03). The TP suite runs 11/11 OK inside it.
- Base-commit verification (COMMON-LAWS pre-existing-failure law): a
  detached scratch worktree at the branch base `ac04a625e` (cold,
  serialized, removed afterwards) runs the same pascard scope →
  exit 1 with `flagship-envelope:5`, `threshold-v2:15`, and
  `pascard-installed-elements-client:4` failed (58 → this run's counts
  otherwise identical); `pascard-pc03-installed-api` **passed at
  base**. So: `flagship-envelope:5` and `threshold-v2:15` fail
  byte-identically at base (pre-existing, untouched trees);
  `pascard-pc03-installed-api` is the expected consequence of this
  lane's installed-interface extensions (`pascore.mli`, `surface_ast.mli`
  gained constructors — the approved PC-03 CMI digests no longer match),
  exactly the recorded V-P round-2 posture: the lane does NOT re-pin;
  re-pinning is the controller's job at merge (as done for W1 in
  `e09c16cdf`). The `installed-elements-client` inversion (fails at
  base, passes on my branch) is environment-sensitive (scratch-worktree
  install state), preserved as inconclusive per the scheduling law.
- Full tree: `DUNE_CACHE=enabled direnv exec . dune test -j 1` → exit 1
  with every failing suite either verified at my base or in trees this
  lane cannot affect: backend `constant provenance` (2) and `CPS
  producer seams` (6) — both recorded failing at base by the V-P round-1
  and V-L clean-checkout verifications, and `test/backend/` links no
  `cabol.pascard` (grep-verified: no reverse dependency); Blaster
  `test_blaster_theorem_keywords:2` — recorded failing at base by V-P;
  plus the three pascard suites above. The adabasic/family-driver
  suites that flaked in the W1 records passed in this run. **No
  failure is attributable to this lane** apart from the disclosed PC-03
  pin. (The Blaster segment ran inside the harness's own bound; no
  unbounded lake was started.)

## 4. Fixture pin check

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,
pascard,abas,karda,clog}` — before and after **identical**
(`diff` of the two records: empty):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  …cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  …pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  …abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  …karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  …clog
```

Route exits (before → after, all unchanged; the exit-1 diagnostics are
the recorded pre-lock baseline):

| Route | Before | After |
|---|---|---|
| `cabol parse …cabol` | 1 (`CABOL-SYNTAX-ERROR at 10:36`, "Unknown keyword '0'") | 1 (same) |
| `pascard parse …pascard` | 1 (`:2:5 [PASC-E2001]`) | 1 (`:2:5 [PASC-E2001]`, same message) |
| `adabasic parse …abas` | 1 (`:2:1 [ABAS-E2101]`) | 1 (same) |
| `karda check …karda` | 1 (`syntax line 1, column 1-line 1, column 1: unexpected character`) | 1 (same) |
| `cardalog check …clog` | 1 (`CLOG-LC2-E-PARSE: …1:33-1:33: invalid character '['`) | 1 (same) |

The locked fixture still rejects exactly as at the campaign baseline
(this lane is not the route-landing lane).

## 5. GAP-class retirement claim

Census `census-stage0.json` (stage 0):

- **`validity-upper-bound`** (pascard 28 bullets; TOTAL 122) — retired
  for the finite-case upper bound on the canonical surface: a
  translation can now state "the transaction's validity interval ends
  at or before / strictly before a datum or literal bound", so the
  LIMITATIONS-bullet shape "no upper-bound validity view / the expiry
  side of the interval is unreadable" becomes expressible. Remaining
  for full class retirement: shell-3/4 (menhir) spellings (route-
  landing Q-R scope, the recorded VP ruling) and fence composition with
  legacy legs (S-C substrate scope).
- **`strict-upper-infinite-fences`** (pascard 15; TOTAL 108) — narrowed
  to retirement for the strict/non-strict discrimination (the one-tick
  corner classes, CU-112 et al.: the exact tick now discriminates
  `EndsBefore` vs `EndsAtOrBefore`, and the closure flag's one-tick
  effective-endpoint shift is honored on open bounds) and closed for
  the infinite corner (an upper fence under `PosInf` is FALSE —
  fail-closed — so an open-ended transaction can never satisfy an
  expiry policy compiled from these forms).
- Not claimed: reference-input or positional surface (none added);
  wall-clock reads (none exist; the infinite corner is decided
  structurally, per the WO's "never wall-clock, never a sentinel").

Net acceptance relation per fence: strictly stronger than the previous
surface (which could not express upper-bound policies at all) and
exactly the WO-fixed semantics (§2); every malformed-data path fails
closed, so the new surface never accepts a transaction the old
artifact class would have rejected on shape grounds.

## 6. Uncertainties / findings

1. **Composition refusal is posture, not an oversight.** A program
   cannot carry an upper fence alongside `SignedBy` /
   `StartsAtOrAfter` / value predicates: it refuses located
   (PASC-P5-E025) rather than lowering a partial conjunction — the
   recorded V-P law, because the backend fragment module is closed and
   `src/backend` is outside this lane's ACL. Real expiry policies
   (signer + fence) therefore still record a capability gap until S-C's
   leaf-fragment constructor lands and a consumer lane wires it. The
   refusal names the offending leg kind so the diagnostic is
   actionable.
2. **PC-03 CMI digest pin.** This lane extends two installed interfaces
   (`Pascore.v2_predicate`, `Surface_ast.v2_requirement`), so
   `pascard-pc03-installed-api:0` fails with the expected
   "Cabol_pascard__Lower CMI digest must match PC-03" mismatch. Per the
   V-P round-2 precedent the pin was NOT touched: re-pinning is the
   controller's merge-time job (as done in `e09c16cdf` for W1).
3. **WO §REGISTER says "amends the PAS-15 register rows you close"** —
   no PAS-15 row names validity bounds (PAS-15 is the never-write gap
   list); the rows this lane actually closes are **PAS-10** (deadlines
   and validity intervals — gains the upper-bound family) and **PAS-16**
   (pinned helper mappings — gains the `valid_before` spelling). The
   REGISTER PROPOSAL below amends those two rows.
4. **Negative literal bounds refuse** (family law mirrored). If the
   register wants negative expiry literals allowed later, that is a
   one-line resolve-layer change plus tests — recorded as a design
   alternative rejected for family consistency this round.
5. **`make test-golden-uplc` / `make compile-examples` not run
   separately:** no existing example or golden uses the new forms
   (nothing to regenerate), and the full-tree `dune test -j 1` includes
   the golden/CLI suites, which passed unchanged (none appear in the
   failure list).
6. **Menhir route (shells 3/4) not extended** — controller VP round-2
   ruling (route-landing Q-R scope); disclosed limitation, no code
   change. Route-register shells 1/2 are what the corpus campaign
   translates to (PAS-17).
7. **Environment-sensitive inversion recorded** per the scheduling law:
   `pascard-installed-elements-client:4` fails at the pristine base
   scratch worktree and passes on my branch (install-state dependent);
   preserved as inconclusive, both runs' outputs quoted in §3.

## 7. REGISTER PROPOSAL

Verbatim-ready amendments for
`lode/language-family/corpus-translation-2026-09-17/sections/pascard.md`.
Controller applies; this lane does not edit register files.

---

### PAS-10 (amended) — Deadlines and validity intervals

**DO** — deadlines are `Integer` datum fields (PAS-04) compared against
validity-interval endpoints. Lower-bound fences (unchanged):
`StartsAtOrAfter` for the inclusive claim (`family_vesting_claim.pascard:18`),
`StartsAfter` for the strict refund (`FC06-htlc-hashlock/pascard/port.pascard:23`).
Upper-bound fences (T-P, 2026-10-03) — the mirror spellings, one bound
each:

```pascard
  require Context.Validity.EndsAtOrBefore(Datum.expiry);
  require Context.Validity.EndsBefore(1735689600000);
```

`EndsAtOrBefore(b)` accepts iff the interval's effective upper endpoint
is at or before `b`; `EndsBefore(b)` iff strictly before `b`. The
effective endpoint honors the on-chain closure flag: a closed bound `t`
means "valid through `t`"; an open (strict) bound `t` ends the interval
at `t-1` — the same tick the `Starts*` family shifts on the lower side.
**The infinite corner is fixed:** an interval whose upper bound is
infinite (the default open-ended transaction range) satisfies NEITHER
fence, at any `b` — the fence is false, fail-closed; there is no
clock read and no sentinel. Preserve the source's strictness exactly
(`EndsBefore` vs `EndsAtOrBefore`), one tick apart at the boundary.

**DON'T** — a fictitious current clock (`now()`, `currentTime`,
invented `Context.Time`; intervals, never a clock), `PosixTime` fields
(PAS-15(10)), or interval arithmetic (`expiry + grace` — no arithmetic
operator appears in any fixture/example). Do not drop the upper fence
because a transaction "usually" carries a finite range: an open-ended
tx silently satisfies nothing here — if the source policy demands an
expiry, the fence must stand. Do not place the fences inside `case`
arms (flat-body guards, PAS-07; the fence route refuses otherwise),
and do not mix them with legacy predicate legs in one program until
the fragment-seam composition lands (record the gap per PAS-15).

### PAS-16 (amendment, third bullet) — pinned `valid_before` mapping

- vodka/cocktail `valid_before(t)` (sidan-lab/vodka **0.1.23**) is
  **STRICT** on the effective upper bound: closed arm `t_eff < t`, open
  arm `t_eff - 1 < t` (equivalently `t_eff <= t - 1`), non-finite
  upper → False. Spell it **`EndsBefore`**. DON'T:
  `EndsAtOrBefore` for this helper — one tick fail-open on the
  open-bound class wallets emit (the mirror of the `valid_after`
  closed-bound case). The opshin `contains` upper side stays
  inclusive (`t_eff <= t`): spell **`EndsAtOrBefore`**. Grounding:
  the pinned corpus's own off-chain drivers state the strict
  requirement symmetric to the lower side (e.g.
  `vesting/offchain/meshjs/vesting.ts:217,219` "invalidBefore strictly
  after …", `+ 1`), and the T-P lane's boundary-tick evidence
  (`test/pascard/test_tp_validity_upper.ml`: closed-5000 vs open-5000
  disagree at exactly one bound per spelling) pins the semantics the
  mapping assumes.

---
