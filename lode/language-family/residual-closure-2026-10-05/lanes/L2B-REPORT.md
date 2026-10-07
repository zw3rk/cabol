# L2B REPORT — cardalog CLOG-E3009 mode-error residuals ×2

Lane: L2B · Work order: `work-orders/WO-L2b.md` · Laws: `work-orders/COMMON-LAWS.md`
Worktree: `/Users/angerman/Projects/zw3rk/cabol-l2b-res01` (branch `family/l2b-res01`, base = R0 baseline `c28eeb4ee`)
Worker: GLM-5.3-Flash · Date: 2026-10-07

## Summary

Both rows reached the `accepted` terminal state with artifact-side rewrites only — no
compiler surface change, no new refusal, no new surface form:

- **CU-136-plutus-apps-use-case-crowdfunding** — the deployment-parameter relations
  `campaign_deadline/1` and `campaign_collection_deadline/1` were declared `integer::in`
  but called with a fresh variable (located `CLOG-E3009` at 184:34-184:52). A deployment
  constant has no context producer, so the sanctioned fix is the producer declaration
  `::out` (CLG-21/LD-D3 — CLG-21's own DON'T names this exact class). `campaign_owner/1`
  stays `::in`: it correctly filters the `Owner` that `tx_signer/2` binds first. The
  relations remain clauseless (values fixed at deployment, no fabricated literals,
  CLG-19.3), so the recorded reject-all net relation is unchanged. Route: exit 1 → **exit 0**
  (`cardalog.locked.manifest.v1` rendered).
- **CU-212-pebble-two-party-escrow** — `escrow_seller(Seller)`/`escrow_buyer(Buyer)` were
  called with a fresh key before `tx_signer/2` bound it (located `CLOG-E3009` at
  242:19-242:25; the refund leg at :262 and the settle leg at :279/:281 carried the same
  shape behind the first error — the checker short-circuits on the first failing goal per
  `src/cardalog/locked_surface.ml:1022-1119` fold). Fix: each clause body now binds the
  key from the context (`tx_signer(TxInfo, Key)`) **before** the `::in` deployment filter
  — the class card's second sanctioned fix ("bind the variable from the context head
  before the goal"), matching the artifact header's already-documented mode story ("the
  buyer and seller facts filter a bound key (in)", .clog:176-179) and the CU-136
  `campaign_owner/1` pattern. No declared mode changed; the clauseless relations still
  carry no facts, so the unsatisfiable-until-deployment posture is unchanged. Route:
  exit 1 → **exit 0** (`cardalog.locked.manifest.v1` rendered).

## Per-class verdict (CLOG-E3009, checker (semantic) phase — 2 rows)

| row | disposition | blocking form at baseline | why the fix is the register-sanctioned one |
|---|---|---|---|
| CU-136 (.clog:184) | **accepted** | `::in` deployment relation called with a fresh variable | producer `::out` per CLG-21 ("declare the producer `::out`, LD-D3"); no context producer exists for a deployment constant, and the file's sibling `escrow_price/1`-style out-producer precedent (CU-212 .clog:207-208) was already route-accepted |
| CU-212 (.clog:242) | **accepted** | same class — `::in` filter goal placed before its key's binding goal | bind-from-context reorder per the class card ("bind the variable from the context head before the goal"); declared modes and the header's filter story were already correct — only the goal order contradicted them |

The mode checker itself is **correct** and untouched (LD-D3 Mercury-style scheduling:
a declared `::in` argument must be bound before its goal; `src/cardalog/locked_surface.ml:1104-1108`).
Both refusals were true positives: in both artifacts the clauses as written could never
have run the deployment goals in the declared modes.

## Semantics table for new forms

None — artifact-only lane. No grammar, checker, or lowering surface changed, so the
value-level-test law for new surface forms and the located-diagnostic law for new
refusals have no scope here (WO-L2b ACL: "artifact-only rows need neither"). The rows'
behavioral contract is unchanged and re-recorded: clauseless deployment relations
materialize zero rows, so every entry clause still fails — CU-136 "stronger than the
source" (header net-relation, .clog:81-86), CU-212 "unsatisfiable until deployment
instantiates the relations" (header, .clog:150-160) — exactly as before the rewrite.

## Test evidence (real commands and tails)

Baseline (before rewrite), in this worktree:

```
$ dune exec cardalog -- check examples/.../CU-136-...clog
cardalog check: CLOG-E3009: ...CU-136-...clog:184:34-184:52: In argument 1 of
  `campaign_collection_deadline` is not bound before this goal (variable `CollectionDeadline`)
CU136 exit=1
$ dune exec cardalog -- check examples/.../CU-212-...clog
cardalog check: CLOG-E3009: ...CU-212-...clog:242:19-242:25: In argument 1 of
  `escrow_seller` is not bound before this goal (variable `Seller`)
CU212 exit=1
```

(Both match the WO row table and `sweep-w3-boundary.jsonl` spans exactly.)

After rewrite (lane HEAD):

```
$ dune exec cardalog -- check ...CU-136...clog   → exit 0
  {"schema":"cardalog.locked.manifest.v1",...,"module":{"name":"cu136_plutus_apps_use_case_crowdfunding",
   "exports":["campaign_spend/1"]},...,"clauses":6,"entry_clauses":2,
   "lowering":"accepted-pending-route (A6): check accepts; compile does not lower locked modules yet"}
$ dune exec cardalog -- check ...CU-212...clog   → exit 0
  {"schema":"cardalog.locked.manifest.v1",...,"module":{"name":"cu212_pebble_two_party_escrow",
   "exports":["escrow_spend/1"]},...,"clauses":10,"entry_clauses":3,
   "lowering":"accepted-pending-route (A6): ..."}
```

All runs serialized: `DUNE_CACHE=enabled direnv exec . dune exec cardalog -- check <file>`.

**Route sweep** (`python3 scripts/test/family/route_sweep.py --langs cardalog --out /tmp/l2b-sweep-cardalog.jsonl`):

```
sweep: 154 rows  HOLD 152  IMPROVE 2  REGRESS 0
  cardalog  HOLD 152  IMPROVE   2  REGRESS   0
```

The 2 IMPROVE rows are exactly this lane's two (verified per-row in the JSONL output);
0 REGRESS — the lane gate passes.

**Full test gate** (`DUNE_CACHE=enabled direnv exec . dune test -j 1`, exit 1 as expected
at this campaign HEAD):

```
failing signatures extracted (grep -oE "^Error: [A-Za-z0-9_ -]+:[0-9]+:" | sort -u):
a4g-fc05-residual:12, adabasic-installed-api:{0,1,8}, constant provenance:{6,7},
CPS producer seams:{0,1,10,11,12,13}, flagship-envelope:5, lsp_compile_helper:5,
pascard-pc03-installed-api:0, test_blaster_theorem_keywords:2, threshold-v2:15
comm -23 vs lode/language-family/residual-closure-2026-10-05/base-test-failures.txt:
  → empty (no NEW failing signature); comm -13: empty (none missing) — IDENTICAL-SET
```

`dune build -j 1` exit 0 before starting. No lake/lean command was needed or run.

## Fixture pin check

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— identical before and after (byte-frozen, `git status` clean on the directory):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route behavior at both ends: `cabol/pascard/adabasic parse` and `karda/cardalog check`
exit 0 on all five fixtures (recorded before start and after finish) — matches the
COMMON-LAWS QR-wave record.

## Dispositions

`L2B-dispositions.json` — both rows `accepted`, with per-row provenance. Provenance
notes are also appended in each unit's `VERIFICATION.md` under `## R1 L2B provenance`;
CU-136's `LIMITATIONS.md` cardalog section gained an append-only note resolving lane
uncertainty 3 (which had flagged exactly this mode-in-with-fresh-variable shape).
CU-212's `LIMITATIONS.md` is untouched — no recorded claim is falsified by a pure
goal-order fix.

## Uncertainties / findings

1. **The first-error fold hides sibling defects.** `check_call`'s fold short-circuits,
   so one artifact can carry several E3009 sites while the route reports one. CU-136's
   `campaign_deadline(Deadline)` (:206) and all three CU-212 clause bodies carried the
   same defect behind the reported first error. Lanes taking checker-residual rows
   should expect iteration: fix → re-route → fix, until exit 0 (I did; two iterations
   were enough — no third error surfaced on either file).
2. **The two sanctioned fixes are not interchangeable per relation.** Filter relations
   (consume a context-derived key) keep `::in` and need goal order; producer relations
   (yield a deployment-only value) need `::out`. CU-212's artifact header already
   documented the filter story correctly while the code contradicted it — the reorder
   repaired code-to-comment agreement rather than changing any declaration.
3. **`::out` + clauseless is route-legal and fail-closed.** Empirically confirmed by
   this lane (CU-212's pre-existing `escrow_price/1` and the rewritten CU-136
   deadlines): the declaration passes the check route with zero facts and the goal
   simply yields no rows — no deployment literal needs to be fabricated to satisfy the
   mode checker.
4. **Register-proposal examples below are route-verified** (scratch modules under /tmp,
   outside the repo; exact commands and outputs recorded in the proposal block).
5. Not run: nothing else. Every check the WO names was run at the named scale
   (full `dune test -j 1`, full cardalog sweep — 154/154 cardalog rows).

## REGISTER PROPOSAL

Proposed as an amendment to CLG-21's final DON'T sentence (which names this class but
records only one of the two sanctioned fixes) plus a compact rule the controller may
number CLG-23 (CLG-22 is taken by X-R; numbering is controller-owned).

````markdown
### CLG-23 — Deployment-relation modes: filter `::in` vs producer `::out`, goal order decides

**DO** give each clauseless deployment relation (CLG-19.3) the mode its use needs, and
order each clause so every `::in` argument is bound before its goal (`CLOG-E3009`):

- the relation **filters a context-derived value** (a deployed key among the tx's
  signers) — declare `::in` and let the context goal bind first:
  (CU-212 accept/refund/settle, route-verified exit 0; the CU-136 `campaign_owner/1`
  shape)

  ```prolog
  tx_signer(TxInfo, Seller),
  deployed_seller(Seller).
  ```

- the relation **produces a deployment value no context goal carries** (a deadline, a
  price) — declare `::out` and consume the bound variable downstream (the CLG-21
  producer fix; CU-136 `campaign_deadline/1` / `campaign_collection_deadline/1`,
  route-verified exit 0):

  ```prolog
  deployed_price(Price),
  tx_output(Seller, Paid),
  Paid >= Price.
  ```

A clauseless `::out` producer still materializes zero rows until the deployment fact
exists — the fail-closed posture is unchanged by the mode declaration.

**DON'T** call a `::in` deployment relation with a fresh variable to fetch its value
(located `CLOG-E3009` at the call span; route-verified:
`CLOG-E3009: ...:24:21-24:27: In argument 1 of `deployed_seller` is not bound before
this goal (variable `Seller`)`), **DON'T** consume a variable before the producer goal
that binds it (`CLOG-E3009: ...:26:5-26:9: comparison operand `Paid` is not bound
before this goal`; route-verified), and **DON'T** silence the first by flipping the
mode of a relation that genuinely filters a bound key — flip only what is genuinely
produced, reorder what is genuinely consumed (CLG-12/LD-D3: the declaration states the
relation's meaning, not the schedule's convenience).
````

Minimal complete DO module (route-verified: `dune exec cardalog -- check` exit 0,
manifest rendered):

```prolog
:- module(l2b_mode_law_example, [spend/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).

:- plutus(v3).
:- export_validator(spend/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

% Filter: the deployed seller is a signer test over a context-bound key.
:- predicate(deployed_seller/1).
:- argument(deployed_seller/1, 1, payment_key_hash, in).
:- determinism(deployed_seller/1, semidet).
% Producer: the deployed price is a value no context goal carries.
:- predicate(deployed_price/1).
:- argument(deployed_price/1, 1, integer, out).
:- determinism(deployed_price/1, semidet).

spend(
    script_context(
        TxInfo,
        _Redeemer,
        spending_script(_TxOutRef,
                        just(vesting_datum(Beneficiary, _Deadline))))
) :-
    tx_signer(TxInfo, Beneficiary),
    tx_signer(TxInfo, Seller),
    deployed_seller(Seller),
    deployed_price(Price),
    tx_output(Seller, Paid),
    Paid >= Price.
```

— L2B lane worker (GLM-5.3-Flash), 2026-10-07.
