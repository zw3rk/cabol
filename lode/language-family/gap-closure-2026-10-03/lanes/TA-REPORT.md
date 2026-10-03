# Lane T-A REPORT — adabasic validity upper bound + strict fences

Worktree `/Users/angerman/Projects/zw3rk/cabol-ta-gap01`, branch `family/ta-gap01`,
branch point (base) `ac04a625e` (controller HEAD at W2 dispatch). Laws:
`work-orders/COMMON-LAWS.md`; work order: `work-orders/WO-T-A.md`.

## 1. Summary

Closed the adabasic half of the **validity upper bound / strict fences /
infinite-bound** gap class. The pre-lock AdaBasic surface (the route that
today parses) gained:

- the readable validity-interval **UPPER bound** as a context projection,
  `Ctx.ValidityEnd`, typed `PosixTime` (finite case);
- two **REQUIRE fences** against a PosixTime datum field or a posix-ms
  integer literal: `REQUIRE Ctx.ValidityEnd < bound` (strict) and
  `REQUIRE Ctx.ValidityEnd <= bound` (non-strict, "valid through t");
- mixed bodies: the fences compose with `REQUIRE TRANSACTION_SIGNED_BY(…)`
  signer legs, so a signer+fence vesting policy (the campaign's FC01 shape)
  compiles as one artifact.

Zero parser changes: `Ctx.ValidityEnd`, the comparisons, and the calls all
parsed before; only the check and lowering routes changed, so the change is
additive-only by construction (spellings that were rejected stay rejected —
pinned by a test asserting `Ctx.ValidityStart` is still unknown, ABAS-E2218).

Files touched (all inside the ACL):

- `src/adabasic/basic_core.ml|.mli` — Core nodes `Context_validity_end`,
  `Validity_ends_at_or_before { bound }`, `Validity_ends_before { bound }`.
- `src/adabasic/basic_check_intrinsic.ml` — codes `ABAS-E2262` (mirrored
  spelling), `ABAS-E2263` (non-PosixTime bound); `validity_end_fence`,
  `validity_end_mirrored`.
- `src/adabasic/basic_check.ml|.mli` — `ValidityEnd` added to the
  ScriptContext projection whitelist (PosixTime result); ordering-comparison
  branch routes a checked `Context_validity_end` into the fence shapes
  (left operand only); code re-exports.
- `src/adabasic/basic_validity_end_residual.ml` — NEW lowering route (the
  lane V-A own-route pattern: owns SPENDING datum-WITH bodies whose REQUIRE
  legs are all lane legs; everything else `Not_applicable`).
- `src/adabasic/adabasic_canonical_cli.ml` — dispatch between the V-A route
  and the purpose switch; `normalize_compile_constants` cases.
- `src/adabasic/basic_core_explain.ml`, `basic_eval.ml` (honest refusal),
  `basic_eval_validation.ml`, `basic_core_residual.ml` (`map_expr`),
  `basic_function_graph.ml`, `basic_signer_runtime.ml` — exhaustive-match
  maintenance for the new nodes.
- `src/adabasic/dune` — module registration.
- `test/adabasic/test_ta_validity_end.ml` — NEW, 19 value-level cases;
  `test/adabasic/dune` — registration.

Commits (on `family/ta-gap01`, in order):

1. `f66922b84` — validity upper bound: projection + strict/non-strict fences
   (compiler half).
2. `6de29358c` — signatory walk decode-order fix + lane test suite (19 cases).
3. (this commit) — lane report.

## 2. Semantics table

| Form | Surface spelling | Argument types | Return | Lowering (one sentence) | Failure mode on missing/malformed data |
|---|---|---|---|---|---|
| Upper-bound projection | `Ctx.ValidityEnd` | — | `PosixTime` | The readable finite-case effective upper bound; it lowers only inside the fence shapes — any other route that receives it refuses it (located `ABAS-VE-CORE` inside the `ABAS-LOWER` envelope). | An unsupported bare read is a compile refusal, not a default. |
| Non-strict upper fence | `REQUIRE Ctx.ValidityEnd <= b` | `b`: PosixTime datum field read or posix-ms integer literal | Boolean `REQUIRE` leg | Decodes TxInfo.valid_range field 7 as the real Plutus V3 Interval, takes `UpperBound = Constr t [Extended, Closure]`: a `Finite t` bound reads the effective end `eff = closed ? t : t − 1`, then compares `eff <= b`. | `NegInf`/`PosInf` (or a wrong Extended tag) makes the fence **FALSE** → the validator rejects (fail closed; never wall-clock, never a sentinel); wrong Interval/UpperBound tags, wrong arity, a Closure tag outside 0/1, or an unreadable datum field all reject — no defaults. |
| Strict upper fence | `REQUIRE Ctx.ValidityEnd < b` | as above | Boolean `REQUIRE` leg | Same decode, compare `eff < b`. | As above. |
| Signer leg (supporting, pre-existing form) | `REQUIRE TRANSACTION_SIGNED_BY(s)` | `s`: PaymentKeyHash datum field read or 56-hex keyhash literal | Boolean `REQUIRE` leg | The complete signatory list (TxInfo field 8) is decoded, then bounded (every element counted, MAX 8 → overflow rejects), then first-match byte membership runs; a later matching signer is a member. | Overflow rejects even if an early element matches (ABA-15 law); malformed elements fail the `unBData` builtin. |

Closure-semantics note (deliberate tightening, documented in the module
header): the shared lower-bound decode reads a Closure tag other than 0/1 as
"open"; this lane's upper-bound decode REJECTS it instead — letting garbage
closure data shift the effective bound by one tick is exactly the corner
class this lane closes.

Helper mapping law (WO-T-A constraint 2): the surface spells both
strictnesses, so the per-helper pinning of ABA-21 is expressible — a vodka
`valid_before(t)` fence is strict (`<`), an inclusive reading is `<=`; the
opshin `contains` inclusive reading stays on the lower-bound spellings.

## 3. Test evidence

All builds/tests serialized (`-j 1`, `DUNE_CACHE=enabled`).

- Build: `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- Lane suite (19 cases: parse/check-positive; strict-vs-non-strict boundary
  ticks t−1/t/t+1 on both closure arms; literal bounds; PosInf/NegInf and
  garbage-Extended fail-closed; wrong Interval/UpperBound tags, garbage
  Closure tag, wrong arity fail-closed; lower-bound closure
  noninterference; mixed signer+fence; keyhash-literal signer; MAX 8
  complete-list bound before membership; fence-only ignores signatories;
  five located-diagnostic cases):
  `dune build test/adabasic/test_ta_validity_end.exe` +
  `./_build/default/test/adabasic/test_ta_validity_end.exe` →
  `Ran: 19 tests in: 0.36 seconds. OK`.
- Adabasic directory: `DUNE_CACHE=enabled direnv exec . dune test -j 1
  test/adabasic` → exit 0; forced rerun (`dune test --force -j 1
  test/adabasic`) → `Ran: 19/12/10 tests … OK` for all three registered
  stanzas.
- Full workspace: `DUNE_CACHE=enabled direnv exec . dune test -j 1` →
  **exit 1** with five failing suites, all pre-existing — demonstrated by
  extracting the base commit into a scratch checkout (`git archive
  ac04a625e | tar -x -C /tmp/ta-base`, no shared state with my worktree)
  and running the same suites there:

  | Suite (HEAD failing cases) | Base ac04a625e result |
  |---|---|
  | `test/backend/test_constant_provenance` — cases 6,7 | FAILED; cases 6,7,**8,9** (superset) |
  | `test/backend/test_cps_producer_seams` — cases 0,1,10,11,12,13 | FAILED; cases 0,1,**2**,10,11,12,13,**14,15,16,17** (superset) |
  | `test/blaster_theorem_keywords` — case 2 | FAILED; case 2 (identical) |
  | `test/pascard/test_threshold_v2` (v2 size/cost envelopes) — 1 failure | FAILED; **4** failures (superset) |
  | `test/pascard/test_flagship_envelope` — `FC01 pretty ceiling status changed (re-pin deliberately)` | FAILED; same failure |

  Every HEAD failure is also a base failure; my diff touches only
  `src/adabasic` and `test/adabasic`. These are the controller's substrate
  and pascard envelope gates — recorded here, not "fixed" in my lane.
- Golden gate (run as insurance — my lane adds codegen):
  `direnv exec . make test-golden-uplc` → exit 2, exactly one failure
  (`always_accept - UPLC differs from golden`); byte-identical failure at
  the base checkout → pre-existing, and no adabasic golden is affected.

## 4. Fixture pin check

Digests before and after — byte-identical:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route exits before and after — identical (the recorded baseline; the
locked surface stays rejected by the pre-lock routes):

| Route | Exit | Diagnostic (same before and after) |
|---|---|---|
| `cabol -- parse …cabol` | 1 | (columnar parse diagnostic at the SCRIPT-CONTEXT line) |
| `pascard -- parse …pascard` | 1 | `:2:5: [PASC-E2001] syntax error near unexpected token …` |
| `adabasic -- parse …abas` | 1 | `:2:1: [ABAS-E2101] TARGET requires a dotted target name` |
| `karda -- check …karda` | 1 | `karda syntax line 1, column 1 … unexpected character` |
| `cardalog -- check …clog` | 1 | `CLOG-LC2-E-PARSE :1:33: invalid character '['` |

## 5. GAP-class retirement claim

Closes the **adabasic half** of the P2 backlog row "Validity upper bound /
strict fences — 208+143 gaps; removes the one-tick corner classes"
(`GAP-ANALYSIS-2026-10-02.md` §9), i.e. the census classes
**"validity-interval upper bound" (208)** and **"strict/upper/infinite time
fences" (143)** for this language. The one-tick corner classes are killed
mechanically, not by convention: closed/open upper bounds are read from the
wire (effective end t / t−1), and the fence strictness is spelled in the
source (`<` vs `<=`), with boundary-tick tests pinning the discriminating
tick (open upper at eff = bound accepts under `<=` and rejects under `<`).

LIMITATIONS-bullet shapes this unblocks (real recorded shapes, from
`examples/corpus-idiomatic/…/CU-111-opshin-example-simple-script/LIMITATIONS.md`,
read for reference only):

- "RequireBefore arm reads the validity upper bound, which has no locked
  spelling (ABA-20); its NegInf/PosInf arms are unreachable." → now
  expressible: the fence reads closed/open Finite bounds, and the
  infinite arms are fail-closed FALSE by construction.
- "RequireBefore: closed upper bound == t rejects where the source accepts
  (one tick stronger); open upper bound == t accepts where the source
  rejects (one tick weaker)" → the one-tick corner is expressible and
  tested at t−1/t/t+1 on both closure arms.
- "RequireBefore leg inexpressible: no locked or pre-lock relation exposes
  the validity upper bound → no clause; every RequireBefore deployment
  rejects (fail-closed)" → the leg is now expressible on the pre-lock
  surface, mixed with signer legs.
- "RequireBefore dropped: needs the validity upper-bound read (closed/open,
  PosInf/NegInf arms)" → expressible, PosInf/NegInf fail closed.

## 6. Uncertainties / findings

1. **Pre-existing failures recorded, not fixed** (law: never fix unrelated
   code inside the lane): the five suites and the golden gate in §3. All
   demonstrated at the base commit with identical-or-superset failure sets.
   They are controller-substrate (`test/backend`, Blaster) and pascard
   size/cost envelope gates; the envelope messages ("pluc emitted no
   complete cost line", "re-pin deliberately") look host-state-dependent.
2. **Route-family mixing is not composible**: a body mixing lane-T-A legs
   (fences/signer) with V-A value predicates or the lower-bound
   `TRANSACTION_VALIDITY_STARTS_*` legs falls through and is refused with
   the owning routes' located diagnostics (the V-A precedent). Translation
   waves needing e.g. `STARTS_AT_OR_AFTER` + `ValidityEnd <=` in one
   validator will record a gap or use the fail-closed posture until a
   composing route lands; this is an admitted limitation, not hidden.
3. **`Ctx.ValidityStart` deliberately NOT unlocked**: the lower bound keeps
   its pinned `TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER/_AFTER` spellings;
   the locked-surface `Ctx.ValidityStart` spelling stays rejected
   (ABAS-E2218, pinned by test) — additive-only respected; unlocking it is
   a register decision, not a lane side effect.
4. **The teaching interpreter honestly refuses the new forms**
   (`basic_eval.ml`: "the validity-end fence is not evaluated by Basic_eval
   (compile and evaluate the residual artifact)"), mirroring the V-A
   treatment; its context carries no validity upper bound. All value-level
   evidence goes through compiled artifacts + `Eval_reference` over
   hand-built real-Interval ScriptContext Data.
5. **Bug found and fixed during the lane** (commit `6de29358c`): the first
   signer-leg draft walked the raw signatories Data (`nullList` on a Data
   → `nullList: non-list arg` on every evaluation, content-independent);
   the fix decodes the list before the bound walk — the same
   decode-before-walk discipline the V-A `bounded_fold` uses. Fence legs
   were unaffected because their lists arrive pre-decoded from
   `unConstrData`'s pair.
6. **Diagnostic spans calibrated to observed output**: the asserted
   1-based columns (32 for the ABAS-E2263 bound, 13 for ABAS-E2262 /
   ABAS-E2208, 17 for the unknown field) were read off the actual route
   output (`adabasic check`), not assumed.
7. Design alternatives rejected: (a) `TRANSACTION_VALIDITY_ENDS_*` builtin
   spelling — rejected in favor of the WO's `Ctx.ValidityEnd`-shaped
   projection + comparison style; (b) extending the CONTEXT residual route
   — impossible inside the ACL (its legs are backend `Residual_sc_fragment`
   values and the abstract `fragment` type has no raw-term constructor; the
   upper-bound decode walk would have required `src/backend` edits); the
   V-A own-route pattern lands the same semantics fully inside
   `src/adabasic`. (c) Treating garbage closure tags as "open" like the
   shared decode — rejected (silent tick shift); the tightening is
   documented in the module header and tested.

## 7. REGISTER PROPOSAL

Verbatim, ready to paste. Amendment to the ABA-20 table row, then a new
rule continuing the numbering (ABA-25).

---

**ABA-20 row amendment** (replaces the row "Full validity interval access |
LD-A3 names it but fixes no spelling | Gap until spelled"):

| Construct | Status | Required action |
|---|---|---|
| Full validity interval access | Upper bound sanctioned 2026-10-04 on the pre-lock surface: `Ctx.ValidityEnd` (PosixTime) + `<=`/`<` fences (ABA-25); lower bound stays `TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER/_AFTER` (ABA-14/ABA-21) | Spell fences per ABA-25 |

**ABA-25 — Validity-upper-bound fences read `Ctx.ValidityEnd`; the helper
pins the strictness.** The pre-lock surface exposes the validity interval's
UPPER bound as the readable projection `Ctx.ValidityEnd` (type PosixTime),
decidable only inside a `REQUIRE` fence against a PosixTime bound:
`REQUIRE Ctx.ValidityEnd < t` (strict) and `REQUIRE Ctx.ValidityEnd <= t`
("valid through t" — the closed-bound reading). The projection takes the
LEFT operand, always. Semantics mirror the pinned lower-bound law (ABA-14):
a finite closed upper bound `t` reads `t`, a finite open bound reads
`t − 1`; an infinite (`NegInf`/`PosInf`) or malformed upper bound makes the
fence FALSE — fail closed, never wall-clock, never a sentinel
(`0`/`-1`/`NOW` are not upper-bound spellings). Helper mapping law
(ABA-21's mirror image): a source `valid_before(t)`-family helper is STRICT
on the effective upper bound — spell `REQUIRE Ctx.ValidityEnd < …`; an
inclusive whole-range reading stays on the lower-bound spellings (opshin
`contains` keeps `REQUIRE Ctx.ValidityStart >= …`). DO (a CU-111
RequireBefore leg, now expressible):

```basic
' The vault closes at Deadline: valid through it, never after.
REQUIRE Ctx.ValidityEnd <= ClaimDatum.Deadline
```

DON'T: the mirrored spelling `REQUIRE ClaimDatum.Deadline >
Ctx.ValidityEnd` (located `ABAS-E2262` rejection naming the sanctioned
shape); a bare `Ctx.ValidityEnd` as a Boolean condition (ABAS-E2208);
`Ctx.ValidityStart` written by analogy — the lower-bound fences keep their
pinned `TRANSACTION_*` spellings until a register amendment sanctions
otherwise (`ABAS-E2218` pins the rejection); and mixing a fence leg with
value-predicate or lower-bound-validity legs in one body (different route
families — record the gap per ABA-20/ABA-22 instead).

---

Report authored 2026-10-04 by the lane T-A worker (GLM-5.3-Flash, session
model) from the work order, COMMON-LAWS, the adabasic register, the base
and HEAD test runs recorded in §3, and the fixture pin checks in §4.
