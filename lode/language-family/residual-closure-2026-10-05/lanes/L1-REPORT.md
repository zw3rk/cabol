# L1 lane report — cardalog CLOG-LC2-E-PARSE ×14 (strict-`<` routing + arithmetic)

RESIDUAL-CLOSURE-2026-10-05, stage R1. Worktree
`/Users/angerman/Projects/zw3rk/cabol-l1-res01`, branch `family/l1-res01`,
branch point = R0 baseline `c28eeb4ee`. Work order
`work-orders/WO-L1.md`; common laws `work-orders/COMMON-LAWS.md`.
Implementing worker: GLM-5.3-Flash. Date: 2026-10-07.

## 1. Summary

All 14 rows reached the **`recorded-gap` terminal state with sharpened
notes; zero rows flipped, zero artifacts or compiler files changed.** The
work order's two guidance classes both turn out to be *correct refusals*
in this row set, and the honesty law ("a correct refusal is finished work
when its note names the law it enforces — never force a flip") governed:

- **Strict-`<` rows (11)** — exactly the Marlowe-class shape the work
  order predicted. Each artifact's only code-level `<` occurrences are the
  strict-upper validity fence `From < t`; the LC2 lexer refuses bare `<`
  (`src/cardalog/syntax.ml:403`), and shipping a `<` spelling is explicitly
  forbidden by the work order (the queued controller routing decision
  recorded in CLG-21: the typed route's `<`-is-invalid contract is pinned
  by `test/cardalog/test_comparison_goal.ml:96-101`).
- **Arithmetic rows (3: CU-018/023/039)** — the work order's premise
  ("decompose into helper facts … flip to accepted") does **not hold** for
  these rows: the class card's helper-fact decomposition requires
  *constant* operands, and in all three rows the sum operands are
  datum-bound variables or a clauseless deployment placeholder (per-datum
  values), so no constant fence can be precomputed. The LC2 route has no
  arithmetic at all — no infix `+` (lexer refusal,
  `src/cardalog/syntax.ml:459`), no `mul`/`div`/`mod` goals ("arithmetic
  evaluation … not accepted on the locked module surface (pending-route
  typed-route form; CLG-15)", `src/cardalog/locked_surface.ml:518`), and
  the comparison grammar takes a single variable or integer per side
  (`src/cardalog/locked_surface.ml:482-485,527,547`). Every route-legal
  rewrite therefore weakens the policy (drops a sum operand = the recorded
  CLG-16 one-tick-plus fail-open class) or deletes spelled legs
  (CLG-17(b) fail-close) pending a queued controller decision — a forced
  flip, which the goal §5 law ("the lane's job is to prove which, not to
  force flips") forbids. CU-018 additionally cannot reach exit 0 at this
  stage under any spelling because its Pay/Refund legs ride the
  `count/2`/`sum/3` aggregates that the check route refuses
  (`src/cardalog/locked_surface.ml:512`) until lane L2a's aggregate
  landing (control evidence below).

All 14 dispositions carry `provenance: "no artifact change — correct
posture"`; the sharpened per-row notes are in
`L1-dispositions.json` (the controller's scripted ledger flip replaces the
rows' current bare "(honest residual per lane census)" notes — the exact
non-terminal state this lane was dispatched to eliminate).

## 2. Per-row verdicts

### Strict-upper `<` rows — `recorded-gap` (11)

Each note names: the construct (`From < t`, with the row's exact fence
operands and occurrence count), the law (`syntax.ml:403` lexer refusal;
typed-route `<` contract pinned at `test_comparison_goal.ml:96-101`;
queued controller decision per CLG-21; CLG-16 — masking to `<=` is the
one-tick fail-open class, never a rewrite), and the unblocking stage (the
queued `<`-routing decision, or landing the CLG-20
`tx_validity_strict_before/1` mirror, which the LC2 registry
(`src/cardalog/locked_surface.ml:669-672`) does not carry).

| row | fences (`From < …`) | occurrences | baseline first error | masked control |
|---|---|---|---|---|
| CU-169-marlowe-example-zero-coupon-bond | 1929587625000, 1961123625000 | 2 | 247:10 `<` | exit 0 |
| CU-170-marlowe-example-escrow | 1929587625000, 1961123625000, 1992659625000, 2024195625000 | 7 | 443:10 `<` | exit 0 |
| CU-171-marlowe-example-contract-for-difference | 1929587625000, 1961123625000, 2024195625000, 2087267625000 | 4 | 437:10 `<` | exit 0 |
| CU-172-marlowe-example-atomic-swap | 1929587625000, 1961123625000 | 2 | 318:10 `<` | exit 0 |
| CU-174-marlowe-example-escrow-with-collateral | 1929587625000, 1961123625000, 1992659625000, 2024195625000, 2055731625000 | 7 | 509:10 `<` | exit 0 |
| CU-175-marlowe-example-guaranteed-coupon-bond | 1929587625000, 1961123625000, 1992659625000, 2024195625000, 2055731625000 | 5 | 474:10 `<` | exit 0 |
| CU-176-marlowe-example-cfd-with-oracle | 1929587625000, 1961123625000, 2024195625000, 2087267625000 | 4 | 470:10 `<` | exit 0 |
| CU-181-marlowe-example | IssueFence, FaceFence, Settles, BarIssueFence, BarFaceFence, BarSettles | 14 | 503:10 `<` | exit 0 |
| CU-182-marlowe-example-financial-swap | 1929587625000, 1961123625000 | 2 | 349:10 `<` | exit 0 |
| CU-183-marlowe-example-zero-coupon-bond-variant | LoanTimeout, RepayTimeout | 2 | 337:10 `<` | exit 0 |
| CU-204-vesting | Deadline | 1 | 114:10 `<` | exit 0 |

### Arithmetic (`A + B`) rows — `recorded-gap` (3)

| row | blocking comparison | operand provenance | control |
|---|---|---|---|
| CU-018-cardano-foundation-template-escrow-scalu | `TotalToSeller >= EscrowAmount + InitializationAmount` + mirror (lines 184–185, `===` spelling per header) | both operands `config/4` datum fields; totals ride `count/2`/`sum/3` | `+` comparisons removed → still exit 1 at the first `count` goal 179:5 (aggregate class, L2a) — exit 0 unreachable at this stage |
| CU-023-cardano-foundation-template-lottery-aike | `From > EndReveal + Delta.` (line 217; Timeout2 grace, lottery.ak:111) | both operands `lottery_datum/8` datum fields | sum reduced to `From > EndReveal` (/tmp only) → exit 0 — proves `A + B` is the sole blocker; the reduction drops the anti-grinding grace (CLG-16 fail-open class, not a sanctioned rewrite) |
| CU-039-cardano-foundation-template-vault-aiken | `From > WaitTime + LockTime.` (line 178; FINALIZE cool-down, vault.ak:78) | `WaitTime` = clauseless `vault_wait_time/1` deployment placeholder (CLG-19.3), `LockTime` = `vault_datum/1` datum field | sum reduced to `From > LockTime` (/tmp only) → exit 0 — sole blocker; the reduction drops the load-bearing cool-down (fail-open class, not sanctioned) |

Why the sanctioned decomposition cannot apply (the root-cause proof the
work order's catch-all clause demands):

1. The locked route has no arithmetic evaluation: infix `+` is a lexer
   refusal (`syntax.ml:459`); the reserved builtins `mul`/`div`/`mod` are
   refused at LC2 parse as a "pending-route typed-route form"
   (`locked_surface.ml:518`; the M-L gap-closure amendment shipped them on
   the typed route only); comparisons are the only evaluation-free goals
   and take `Variable | Integer` operands only
   (`locked_surface.ml:482-485,527,547`).
2. The class card's sanctioned decomposition — "decompose into helper
   facts" — means stating the precomputed fence as a ground helper fact
   (the only route-legal carrier of a derived integer). That requires
   constant operands. In all three rows the operands are per-datum values
   (datum fields / deployment placeholders), so a helper fact would pin
   the fence to one datum — a policy change, not a spelling.
3. The remaining route-legal moves are policy-destroying: dropping an
   operand is the recorded one-tick-plus fail-open class (CLG-16 DON'T;
   CLG-17(c) reserves documented fail-open for no-op-ish legs — the grace,
   cool-down, and exact-entitlement checks are load-bearing); failing the
   legs closed (CLG-17(b)) would delete spelled, reviewed policy pending a
   queued controller decision and shrink acceptance sets to gain a green
   route — a forced flip (goal §5; dispatch honesty law).
4. Unblocking stage named in every note: the queued controller
   arithmetic-routing decision for the locked route (the LC2 mirror of the
   M-L typed-route amendment), plus lane L2a's aggregate landing for
   CU-018's count/sum legs.

## 3. Semantics table for new surface forms

**None.** The lane ships no surface change, no checker change, no new
refusal — hence no value-level tests or located-diagnostic tests are due
under the law ("value-level tests for any NEW surface"; the work order's
ACL note: "artifact-only rows need neither"). `git status` at the report
commit shows only the two new lane files under
`lode/language-family/residual-closure-2026-10-05/lanes/`.

## 4. Test evidence (real tails)

Baseline route runs (all 14 rows, this worktree, before any touch) —
`DUNE_CACHE=enabled direnv exec . dune exec cardalog -- check <artifact>`:

```
== CU-018… exit=1  …184:35-184:35: invalid character '+'
== CU-023… exit=1  …217:22-217:22: invalid character '+'
== CU-039… exit=1  …178:21-178:21: invalid character '+'
== CU-169… exit=1  …247:10-247:10: invalid character `<`: expected the `<=` comparison operator
== CU-170… exit=1  …443:10-443:10: invalid character `<`: …
== CU-171… exit=1  …437:10-437:10: invalid character `<`: …
== CU-172… exit=1  …318:10-318:10: invalid character `<`: …
== CU-174… exit=1  …509:10-509:10: invalid character `<`: …
== CU-175… exit=1  …474:10-474:10: invalid character `<`: …
== CU-176… exit=1  …470:10-470:10: invalid character `<`: …
== CU-181… exit=1  …503:10-503:10: invalid character `<`: …
== CU-182… exit=1  …349:10-349:10: invalid character `<`: …
== CU-183… exit=1  …337:10-337:10: invalid character `<`: …
== CU-204… exit=1  …114:10-114:10: invalid character `<`: …
```

(matching the work order's row table exactly; the files are unchanged, so
these are equally the after-state route runs.)

Strict-`<` sole-blocker controls (/tmp copies only, `<` masked to `<=`):

```
== CU-169 masked exit=0 … == CU-204 masked exit=0   (11/11 exit 0)
```

Arithmetic controls (/tmp copies only):

```
== CU-023-noplus exit=0      (From > EndReveal substitute)
== CU-039-noplus exit=0      (From > LockTime substitute)
== CU-018-noplus exit=1  CLOG-LC2-E-PARSE: …179:5-179:5: aggregate `count` is
                         not accepted on the locked module surface (attested
                         only on the pre-lock typed rou…
```

Build/test gates (serialized, shared dune cache):

```
$ DUNE_CACHE=enabled direnv exec . dune build -j 1      # exit 0
$ python3 scripts/test/family/route_sweep.py --langs cardalog
sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
  cardalog  HOLD 154  IMPROVE   0  REGRESS   0
$ DUNE_CACHE=enabled direnv exec . dune test -j 1       # exit 1 — base failure set only
```

Failure-set gate vs
`lode/language-family/residual-closure-2026-10-05/base-test-failures.txt`:
the run's failing signature set is exactly the base record's 17
(`a4g-fc05-residual:12`; `adabasic-installed-api:{0,1,8}`;
`constant provenance:{6,7}`; `CPS producer seams:{0,1,10,11,12,13}`;
`flagship-envelope:5`; `lsp_compile_helper:5`;
`pascard-pc03-installed-api:0`; `test_blaster_theorem_keywords:2`;
`threshold-v2:15`) — 9 failing suites mapped 1:1
(`test_constant_provenance` 10/2, `test_cps_producer_seams` 18/6 errors,
`test_adabasic_installed_api` 34/3, `test_threshold_v2` 19/1,
`test_flagship_envelope` 16/1, `test_a4g_fc05_residual` 20/1,
`test_blaster_theorem_keywords` 7/1, `test_compile_helper` 8/1,
`test_pc03_installed_api` 3/1). **Zero NEW signatures, zero missing.**
The one additional failing target in the log,
`GENERATED-PROPERTY-FAILED property=generated-model-invalid-renderers
seed=51888 … code=generated-model-invalid-renderer-invalid`
(`test/property/test_generated_properties`), reproduces **byte-identically
(same seed, same property, same `officialIrSourceJsonCandidateCircuits
expected [], got [lookup_balance]` line) at line 4910 of the controller's
own stage-0 capture `/tmp/res-stage0-fulltest.log`** taken at the campaign
base — it is part of the base failure record, not a new signature, and no
rerun-discrimination is due (deterministic seed, identical at base).

## 5. Fixture pin check

Before and after (identical; matches `fixture-pins-stage0.txt`):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Locked-fixture route exits, recorded before and after (five runs each
time; both records all-zero-exit, matching the campaign's QR-wave record):

```
cabol parse exit=0 ; pascard parse exit=0 ; adabasic parse exit=0 ;
karda check exit=0 ; cardalog check exit=0
```

## 6. Uncertainties / findings

1. **The work order's arithmetic-row premise is falsified by the row
   set** — this is the lane's headline finding. "Decompose into helper
   facts" is route-legal exactly when the sum operands are constants;
   none of the three rows has constant operands (datum fields ×2 for
   CU-018/CU-023; deployment placeholder + datum field for CU-039). The
   terminal states above follow from the success law's recorded-gap arm,
   with the unblocking stage named.
2. **CU-018 is co-classed.** Its first error is the `A + B` form (lexer),
   but after any arithmetically-neutral touch its next refusal is the
   aggregate refusal at 179:5 (`locked_surface.ml:512`) — lane L2a's
   class. Its sharpened note names both and the stage for each.
3. **The LC2 registry carries `tx_validity_strict_after/1` but not
   `tx_validity_strict_before/1`** (`locked_surface.ml:669-672`). A
   `<`-routing decision for the lexer would close the 11 rows directly;
   landing the CLG-20 strict-before relation would close them at the
   relation level (per-row note names both unblockers).
4. **Sweep expectation, honestly stated:** the COMMON-LAWS text says a
   lane's own flips show as IMPROVE; this lane has zero flips, so the
   cardalog sweep is 154 HOLD / 0 IMPROVE / 0 REGRESS — the
   hold-or-improve law holds trivially because the lane changes nothing.
5. The residuals-report class card's per-row note "decompose into helper
   facts / separate goals" appears to have been written for the general
   `A + B` class without checking operand provenance per row; the class
   card's accepted-form block (single-variable comparisons only) already
   implies the constant-operand restriction that defeats these three rows.

## 7. REGISTER PROPOSAL

Verbatim-ready amendment for
`lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
(controller applies; this lane does not edit register files). Numbering
continues the register tail (CLG-22, X-R) as **CLG-23**, assuming
same-stage siblings may race — the controller owns the final number.

````markdown
### CLG-23 — Derived-fence comparisons and the strict-upper mirror on the locked route (recorded pending-route postures, 2026-10-07)

**DO** state a time fence over a DERIVED value (a sum of datum fields or
deployment values) only as its faithful spelled comparison — e.g.
`From > EndReveal + Delta` — and record the row pending-route, exactly
like the strict-upper `<` mirror class: the locked route refuses infix
arithmetic at the lexer and takes `mul`/`div`/`mod` only as typed-route
goal-builtins, so a helper-fact decomposition is sanctioned ONLY when
every operand is a deployment constant (then state the precomputed fence
as a ground helper fact, one fact per fence, CLG-10 pattern). DO record
the unblocking stage in the unit's LIMITATIONS: the queued controller
arithmetic/`<`-routing decision for the locked route, plus the aggregate
landing where the same leg rides `count`/`sum`.

```prolog
    % DO (recorded pending-route): faithful sum fence, operands datum-bound
    tx_validity_start(TxInfo, From),
    From > WaitTime + LockTime.
    % DO (route-legal today): constant operands only — precompute the fence
    vault_fence(9600).                       % deployment constants summed at authoring time
    tx_validity_start(TxInfo, From),
    From > Fence,
    vault_fence(Fence).
```

**DON'T** drop a sum operand to make the route pass — `From > LockTime`
for `From > WaitTime + LockTime` is the recorded one-tick-plus fail-open
class (CLG-16's law on the upper half extended to derived fences), and a
leg whose check is load-bearing may not be failed open (CLG-17(c) is only
for no-op-ish source legs). DON'T fail the leg closed (CLG-17(b)) merely
to flip a coverage row green while the queued routing decision is pending
— a spelled faithful comparison stays the artifact's honest state.
**DON'T** mask the strict-upper mirror `From < t` as `From <= t` (the
CLG-16 one-tick fail-open); the mirror waits for the same queued decision
(see the CLG-21 `<` note), or for a `tx_validity_strict_before/1` twin of
the strict-after relation on this route.
````

Minimal DO example: the CU-039 FINALIZE clause as written today
(`examples/corpus-idiomatic/cardano-2026-08-29/CU-039-…/CU-039-….clog:173-178`,
route-rejected, recorded pending-route). DON'T counter-example: the same
clause with `From > LockTime.` — route-green, policy-weaker, refused by
this rule.

— L1 lane worker (GLM-5.3-Flash), 2026-10-07.
