# LANE REPORT — V-A (adabasic value/payment predicates)

Gap-closure 2026-10-03, Stage W1 (P0). Worktree
`/Users/angerman/Projects/zw3rk/cabol-va-gap01`, branch `family/va-gap01`,
branch point `15406823b`. Work order:
`lode/language-family/gap-closure-2026-10-03/work-orders/WO-VA.md`; common
laws: `work-orders/COMMON-LAWS.md` (binding).

## 1. Summary

Four typed multi-asset value predicates are now sanctioned builtins in
REQUIRE position on the canonical adabasic route (the `dune exec adabasic --
parse|check|compile|eval` pipeline). The parse layer already produced
`Require(Call(name,args))` for any callee, so the extension is additive at
check and lowering:

- `OUTPUTS_PAY_ASSET_AT_LEAST(Beneficiary, Policy, Name, Bound)` — total
  quantity of asset (Policy, Name) across transaction outputs paid to the
  pubkey beneficiary `>= Bound`.
- `INPUTS_PAY_ASSET_AT_LEAST(Policy, Name, Bound)` — total quantity across
  transaction inputs `>= Bound`.
- `MINTS_ASSET_AT_LEAST(Policy, Name, Bound)` — quantity in `TxInfo.mint`
  (spending-context view) `>= Bound`.
- `OUTPUT_PAID_ANY_ASSET(Beneficiary, Policy, Name)` — presence: at least
  one output to the beneficiary carrying a nonzero quantity.

New spellings extend the pre-lock family per WO-VA constraint 1
(`VALUE_PAID_TO_AT_LEAST` was the pre-lock lovelace twin; its spelling and
lowering are unchanged and untouched). The pre-lock `OUTPUT_PAID_TO(output,
beneficiary)` does not match any minimum-set semantics (it is a single-output
membership, not a total/presence over the transaction), so the presence
predicate took the new family spelling `OUTPUT_PAID_ANY_ASSET` rather than
reusing the name with different semantics.

Files touched (all inside the ACL):

- `src/adabasic/basic_core.ml` / `.mli` — four new checked-Core expr nodes.
- `src/adabasic/basic_check_intrinsic.ml` — intrinsic recognition, typed
  operand checking, located diagnostics (codes ABAS-E2253..E2261, verified
  unused before assignment), FUNCTION-name reservation.
- Exhaustive-match sites for the new nodes: `basic_function_graph.ml`,
  `basic_core_explain.ml`, `basic_signer_runtime.ml`, `basic_eval.ml`
  (test-support library), `basic_eval_validation.ml` (test-support library),
  `adabasic_canonical_cli.ml` (constant-normalization walk),
  `basic_core_residual.ml` (`map_expr`), `test/adabasic/test_adabasic.ml`
  (A3a shape walk).
- `src/adabasic/basic_value_residual.ml` (new) — the residual lowering route.
- `src/adabasic/adabasic_canonical_cli.ml` — dispatch: the value route runs
  after `Basic_core_residual.try_compile` and before the CONTEXT/structural
  routes; bodies it does not own fall through unchanged.
- `src/adabasic/dune` — module registration.
- `test/adabasic/test_va_value_predicates.ml` (new) + `test/adabasic/dune`
  stanza (sequential OUnit runner).

Commits on `family/va-gap01`:

1. `797932684` — gap-closure(va): check layer for four typed value predicates
2. `045f94df8` — gap-closure(va): residual lowering route for the value predicates
3. `26ce8e532` — gap-closure(va): value-level test suite for the typed value predicates
4. `a6cec343d` — gap-closure(va): installed-API digest pin follows the additive Core change
5. (this commit) — lane report.

## 2. Semantics table

Operands (WO-VA constraint 3): datum-field reads through the decoded datum
local's field name (the `WITH DATUM AS <record>` bindings), or — at the
beneficiary position only — a 56-hex PaymentKeyHash string literal
(SIGNER_PRESENT precedent), and — at bound positions only — a non-negative
Integer literal. Policy/name carry no literal spelling (ABA-16/FAM-2:
constant-literal spellings are open decisions; none is invented here). No
`Ctx` projections are accepted: today's sanctioned context surface exposes
no value projections (ABA-08), and inventing them is a recorded DON'T.

Every predicate requires its operands to resolve to exact live datum field
bindings at lowering (mirroring the CONTEXT residual's discipline); a
`CONST`-mediated name is a located refusal, except that checked `Const`
literals of Integer/PaymentKeyHash type are substituted into the expression
by the pre-existing `normalize_compile_constants` pass before the route sees
it.

| Surface form | Operand types | Return | Lowering (one sentence) | Missing/malformed data |
|---|---|---|---|---|
| `OUTPUTS_PAY_ASSET_AT_LEAST(b, p, n, q)` | `b` PaymentKeyHash datum field or 56-hex literal; `p`,`n` ByteString fields; `q` Integer field or non-negative Integer literal | Boolean (REQUIRE position) | Bounded fix-self fold over `TxInfo.outputs` (max 8, enrolled profile): per output decode `TxOut` Constr 0 → Address Constr 0 → Credential tag 0 (PubKey) hash `= b`; find `(p,n)` in the chain-shaped `Map CurrencySymbol (Map TokenName Integer)` Value; sum; then `PLte [q; total]`. | Absent asset = 0 (so `>= 0` holds, `>= 1` fails). Wrong TxOut/Address tags, Credential tag ∉ {0,1}, non-Map Value, >8 outputs: fail closed (reject). Script-credential outputs (tag 1) are skipped, never counted. |
| `INPUTS_PAY_ASSET_AT_LEAST(p, n, q)` | as above, no beneficiary | Boolean | Same fold over `TxInfo.inputs` (max 64): per `TxInInfo` Constr 0 [ref, TxOut] take the resolved TxOut's Value quantity of `(p,n)`; sum; `PLte [q; total]`. Every input counts regardless of credential. | Absent asset = 0; malformed shapes fail closed (reject); >64 inputs: reject. |
| `MINTS_ASSET_AT_LEAST(p, n, q)` | as above | Boolean | Read `TxInfo.mint` (spending-context view) directly; find `(p,n)` quantity (outer policy walk bounded at 64, inner token walk unbounded, mirroring the enrolled Value walk); `PLte [q; qty]`. | Absent asset = 0 (empty mint satisfies only bound 0); negative (burning) quantities fail positive bounds; non-Map mint fails closed. |
| `OUTPUT_PAID_ANY_ASSET(b, p, n)` | as OUTPUTS, no bound | Boolean | Same bounded outputs walk, but the first output to `b` whose `(p,n)` quantity `>= 1` succeeds immediately; exhausted list fails. | As OUTPUTS; an output with quantity 0 of the asset is not "any". |

Cross-cutting: a Bound read from a datum field carries the enrolled paid
leg's runtime non-negative guard (a negative bound makes `>=` trivially true
→ reject); a negative Integer *literal* bound is rejected at check
(ABAS-E2261). The datum is decoded once, in declaration order, under the
shared purpose gate plus ScriptInfo re-checks; no partly decoded datum
reaches the legs. Unlike the enrolled lovelace leg's Set-semantics dedup,
these walks sum every listed element — two distinct-but-identical change
outputs are two payments on chain, and collapsing them would undercount
(the divergence is deliberate and documented in the module header).

## 3. Test evidence

All runs serialized per the host-load law (`DUNE_CACHE=enabled`, `-j 1`,
`OUNIT_RUNNER=sequential`).

- Build: `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- Lane suite:
  `DUNE_CACHE=enabled OUNIT_RUNNER=sequential direnv exec . dune exec
  test/adabasic/test_va_value_predicates.exe` →
  `Ran: 10 tests in: 0.45 seconds. OK`
  (parse-positive ×4 spellings, check-positive/route ×4, OUTPUTS semantics
  incl. literal operands, INPUTS semantics, MINTS semantics, presence
  semantics, two-leg composition, located diagnostics ×10 assertions,
  mixed-body fail-closed).
- Installed-API suite after the digest-pin update:
  `DUNE_CACHE=enabled OUNIT_RUNNER=sequential direnv exec . dune exec
  test/adabasic/test_adabasic_installed_api.exe` →
  `Ran: 34 tests in: 20.60 seconds. OK`.
- Full workspace suite: `DUNE_CACHE=enabled direnv exec . dune test -j 1`
  (complete log captured; run three times, final run `/tmp` log preserved
  during the session). The invocation **exits 1**; the failing set is
  exactly seven suites, every one of them proven failing at the branch base
  `15406823b` by direct execution in a base export (`git archive 15406823b`
  to a scratch directory, built there, suites executed there):

  | failing suite | HEAD | base `15406823b` | verdict |
  |---|---|---|---|
  | `test/adabasic/test_a4g_fc05_residual` ("source map references") | 1 failure | 1 failure | pre-existing |
  | `test/backend/test_constant_provenance` | 4 errors | 4 errors | pre-existing |
  | `test/backend/test_cps_producer_seams` | 11 errors | 11 errors | pre-existing |
  | `test/pascard/test_threshold_v2` | 1 failure | 4 failures | pre-existing (base strictly worse) |
  | `test/pascard/test_flagship_envelope` | 1 failure | 1 failure | pre-existing |
  | `test/pascard/test_pc03_installed_api` (CMI digests) | 1 failure | 1 failure | pre-existing (needs `@install` at base to run at all) |
  | `test/blaster_theorem_keywords` | 1 failure | 1 failure | pre-existing |

  The first full run additionally failed
  `test/karda/test_enrolled_bounds_purpose` with a pluc process-spawn error
  ("confirm_spawned_session … No such process") while four sibling lanes
  ran their full suites concurrently; rerun in isolation it passes
  (`Ran: 13 tests … OK`). No adabasic suite other than the two documented
  above fails at HEAD.

- Lane-visible gate summary: every `test/adabasic` suite is green at HEAD
  except the pre-existing `a4g-fc05-residual` source-map pin (proven at
  base; fixing it is unrelated code change, refused under the lane laws).

## 4. Fixture pin check

Five locked fixtures, sha256 before and after — byte-identical to each other
and to `fixture-pins-stage0.txt`:

| fixture | before = after |
|---|---|
| `family_vesting_claim.cabol` | `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` |
| `family_vesting_claim.pascard` | `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` |
| `family_vesting_claim.abas` | `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` |
| `family_vesting_claim.karda` | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` |
| `family_vesting_claim.clog` | `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` |

Route exits, before and after (identical; the pre-lock rejection baseline is
unchanged):

| route | exit before | exit after |
|---|---|---|
| `cabol -- parse …cabol` | 1 | 1 |
| `pascard -- parse …pascard` | 1 | 1 |
| `adabasic -- parse …abas` | 1 | 1 |
| `karda -- check …karda` | 1 | 1 |
| `cardalog -- check …clog` | 1 | 1 |

## 5. GAP-class retirement claim

Census class **`value-multi-asset`** (`census-stage0.json`: adabasic 85 of
364 hits) — this lane retires the adabasic half of the value-read-on-assets
gap for the three statement shapes the census bullets repeat:

- "value reads on outputs" — total-to-a-party and presence are expressible
  (`OUTPUTS_PAY_ASSET_AT_LEAST`, `OUTPUT_PAID_ANY_ASSET`);
- "value reads on inputs" — totals are expressible
  (`INPUTS_PAY_ASSET_AT_LEAST`);
- "mint quantity checks" — expressible in the spending-context view
  (`MINTS_ASSET_AT_LEAST`).

Correspondingly, the style-guide register row ABA-20 "Value/payment
predicates (`OUTPUT_PAID_TO`, `VALUE_PAID_TO_AT_LEAST`, `Covers`) — Gap;
translate the expressible subset" is now flippable to the sanctioned list
(REGISTER PROPOSAL, §7 — the controller applies it; register files were not
edited). Remaining unretired adabasic value-class needs: own-script
(credential-side) value legs, per-output datum/continuation access
(`output-datum-continuation` class — a different lane), and outputs *from*
the spending script (see §6).

## 6. Uncertainties / findings

1. **Own-script outputs are not addressable (WO-VA constraint 2 finding).**
   The script-side predicate (total paid to the running script's own
   outputs) needs the running script's own credential. Under the current
   substrate that requires resolving `ScriptInfo`'s Spending `TxOutRef`
   against `TxInfo.inputs` (find-own-input) and reading the spent output's
   script credential — the reference-input-access (lane I-*) substrate. Per
   the work order, the pubkey variants shipped and this is the explicit
   finding; no approximation was written.
2. **New legs do not mix with the older CONTEXT legs in one body.** A
   validator body combining a lane-V-A leg with
   `TRANSACTION_SIGNED_BY`/validity/`VALUE_PAID_TO_AT_LEAST` legs is owned
   by neither route; the CONTEXT residual refuses it with its located
   "unsupported REQUIRE in CONTEXT validator" diagnostic at the lane-V-A leg
   (test `mixed body fails closed with a located diagnostic`). Composing
   *within* the new family (any number of lane-V-A legs, in policy order per
   ABA-10) is supported and tested. Lifting this restriction means giving
   the CONTEXT route a lane-V-A leaf fragment constructor in
   `Residual_sc_fragment` (backend — outside this lane's ACL).
3. **No golden-`.uplc` corpus change.** adabasic has no committed golden
   `.uplc` corpus to extend (the Makefile golden targets cover cabol), and
   the lane adds surface without changing any existing program's lowering —
   the route only captures bodies containing at least one new predicate, so
   every previously accepted program keeps its exact route and bytes. The
   fixture pin check (§4) and the full suite verify this.
4. **CPS codegen constraints discovered (documented in-module).** A
   continuation's parameters scope over its body only (the value-map lookup
   splits `PSndPair`/`PUnMapData` into chained continuations), and a
   continuation body is generated before the continuation itself is bound
   (`codegen_textual`), so bounded folds recurse through the loop's own fix
   binder (the `bounded_signatories` pattern) instead of jumping back into
   the continuation being defined. Both constraints are invisible in the
   backend's own builders because they already use those shapes.
5. **Pre-existing breakage (demonstrated, not fixed).** The full workspace
   `dune test -j 1` is red at the branch point itself: seven suites fail at
   base `15406823b` exactly as at HEAD (table in §3; base evidence produced
   in a `git archive` export built and executed there). One of them,
   `test/adabasic/test_a4g_fc05_residual` "source map references", is an
   adabasic test — its exact-list source-map comparison differs at base and
   at HEAD alike, so it is not a lane-V-A regression; repairing it would
   change unrelated FC05 lowering/evidence code, which the lane laws
   refuse. No test was weakened, skipped, or edited to pass; the only test
   file edits are the new lane suite, the A3a shape walk's exhaustive-match
   arm, and the installed-API digest pin that the DEF-I-04 precedent
   explicitly updates for additive interface changes.
6. **Design alternatives rejected:** (a) reusing `OUTPUT_PAID_TO` for the
   presence predicate — rejected: its pre-lock semantics (single-output
   membership) differ from the minimum-set presence semantics, and reuse
   with changed semantics would break additive-only; (b) accepting quoted
   string literals as policy/name bytes — rejected: `CONST … AS ByteString`
   decodes raw ASCII, which would silently mint wrong policy bytes (FAM-2's
   exact concern); (c) a datum-field *beneficiary of type Credential* —
   rejected at W1 scope: script-credential payments to "the same credential"
   need the own-script finding above, not a type widening.
7. **Skeleton shape vs the locked fixture shape (route reality).** WO-VA's
   definition of done names a "`CONTRACT`/`TARGET`/`USES`/`VALIDATOR`
   skeleton". The canonical parse route has no `USES` line — that line is
   locked-surface and is one of the reasons the locked fixture still rejects
   (fixture pin unchanged, §4). The parse-positive tests therefore use the
   canonical route's fixture-shaped skeleton `CONTRACT`/`TARGET`/`VALIDATOR`
   (+ `CONTEXT`, `WITH … SCRIPT`, `WITH DATUM`, `TYPE … AS RECORD`), which
   is the surface this lane's route actually owns. Adding `USES` to the
   canonical parser is locked-route work, not value-predicate work, and was
   not attempted (outside the mission; flagged for the route-landing lane).

## 7. REGISTER PROPOSAL

Verbatim, ready to paste. Amendment to the ABA-20 table row:

> | Value/payment predicates (`OUTPUT_PAID_TO`, `VALUE_PAID_TO_AT_LEAST`, `Covers`) | Pre-lock only (`FC05 claim.abas:9`, `FC05 port.abas:19`) | **Sanctioned in the lane-V-A family spelling (ABA-25) as of gap-closure 2026-10-03: `OUTPUTS_PAY_ASSET_AT_LEAST`, `INPUTS_PAY_ASSET_AT_LEAST`, `MINTS_ASSET_AT_LEAST`, `OUTPUT_PAID_ANY_ASSET`; `VALUE_PAID_TO_AT_LEAST` remains the lovelace twin. Do not write the pre-lock spellings.** |

New rule (next number after ABA-24):

**ABA-25 — Typed value predicates in REQUIRE position; operands are datum
reads, never literals or invented context fields.** Multi-asset value
demands are stated one per `REQUIRE` (ABA-10) with the four sanctioned
builtins: `OUTPUTS_PAY_ASSET_AT_LEAST(Beneficiary, Policy, TokenName, Bound)`
(total asset quantity across outputs paid to the pubkey beneficiary
`>= Bound`), `INPUTS_PAY_ASSET_AT_LEAST(Policy, TokenName, Bound)` (total
across inputs), `MINTS_ASSET_AT_LEAST(Policy, TokenName, Bound)` (quantity
minted, spending-context view), and `OUTPUT_PAID_ANY_ASSET(Beneficiary,
Policy, TokenName)` (at least one output to the beneficiary carrying any
nonzero quantity). Beneficiary is a `PaymentKeyHash` datum field (or the
56-hex string literal spelling); Policy/TokenName are `ByteString` datum
fields; Bound is an `Integer` datum field or a non-negative integer literal
(negative bounds are rejected — a negative `>=` bound is trivially true).
Absent asset counts as quantity 0; malformed value structures fail closed.
DO (`WITH DATUM AS D` opening a record with fields `Beneficiary :
PaymentKeyHash`, `Policy : ByteString`, `TokenName : ByteString`, `Min :
Integer`):

```basic
    ' The beneficiary must receive at least Min of (Policy, TokenName).
    REQUIRE OUTPUTS_PAY_ASSET_AT_LEAST(Beneficiary, Policy, TokenName, Min)
```

DON'T: the pre-lock spellings `VALUE_PAID_TO_AT_LEAST(beneficiary, minimum)`
as an *asset* predicate (it is the lovelace twin), `Covers`, or
`OUTPUT_PAID_TO` with new semantics; literal policy/token spellings
(`MINTS_ASSET_AT_LEAST("policy-id", TokenName, 1)` — policy IDs are bytes
and no constant-literal spelling is sanctioned, ABA-16/FAM-2); invented
context projections (`Ctx.Outputs`, `Ctx.Mint` — ABA-08); or folding the
condition into an `IF` to smuggle it out of REQUIRE position.
