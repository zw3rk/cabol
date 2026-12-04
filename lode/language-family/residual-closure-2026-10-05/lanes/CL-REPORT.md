# CL lane report — cardalog locked-module `compile` (CLOG-LOCKED-ROUTE)

RESIDUAL-CLOSURE-2026-10-05, stage R2. Worktree
`/Users/angerman/Projects/zw3rk/cabol-cl-res01`, branch `family/cl-res01`,
branch point = the R1-exit HEAD `fc599bb93`. Work order
`work-orders/WO-R2-CL.md`; common laws `work-orders/COMMON-LAWS.md`.
Implementing worker: GLM-5.3-Flash. Date: 2026-10-08.

## 1. Summary

The gate closes **recorded-with-design** (terminal per goal §0.2). The lane
ships the root-cause proof, the joint L+T+S redesign proposal for the
locked-surface lowering (§4), and the unchanged-refusal posture — **zero
compiler diff, zero route widening, zero artifact touch** (only this report
is committed). The lock is not retired in this stage because two of its
load-bearing legs are unpinned by the very route that accepts them, and
both pins live outside this lane's authority:

1. **The datum wire format is unpinned by check** (§3.1): the locked
   checker pins datum field *types* by use but records no constructor
   *tag*, while every lowering primitive the substrate offers requires the
   exact tag. Hard-coding one would invent an on-chain wire semantic for
   every locked contract — the exact invention the WO's record arm exists
   to prevent.
2. **The 22-relation registry's on-chain semantics exist nowhere outside
   hand ports** (§3.2): the relations are checked as signatures only; the
   execution model behind them is host-side fixture tables whose own
   interface disclaims lowering, and their on-chain meaning lives only in
   per-shape recognizers written per contract.

The R10 question the WO poses ("is the lock structurally self-sealing?") is
answered with the precision the honesty law demands (§3.3): the lock is
**not** mechanically self-sealing — there is no hash-pinned argv chain; the
refusal is ordinary code. It is **design-self-sealing in exactly the R10
sense the WO invokes**: T (compile) cannot be closed by a one-leg patch
because the missing leg is not code in T — it is the unpinned wire
semantics that L (check) accepts and S (the A6 register posture) demands
stay refused until the joint design exists. Patching T alone — accepting
locked modules without those pins — is precisely the WO's REJECT-grade
accept-by-bypass. The lane therefore records the design (§4) and the
register proposal (§10).

## 2. Root cause — where `compile` refuses a module `check` accepts

Dispatch (all quotes this worktree at `fc599bb93`):

- `cardalog compile FILE` → `cmd_compile_native`
  (`src/cardalog/cardalog_main.ml:560`) →
  `Cardalog_tooling.compile_bounded_auth_structured`
  (`src/cardalog/cardalog_tooling.ml:1832`). The `check` command instead
  routes locked sources through the locked checker
  (`check_route_structured`, `src/cardalog/cardalog_tooling.ml:1437-1439`:
  `| Ok source when Locked_surface.has_module_skeleton source ->
  locked_check_ok ~input_file ~source (Locked_surface.check_program …)`).

The refusal is raised in the shared preparation path:

```ocaml
(* src/cardalog/cardalog_tooling.ml:1344-1345, in prepare_bounded_auth_structured *)
| Ok source when Locked_surface.has_module_skeleton source ->
    Error (locked_route_failure ~input_file source)
```

`locked_route_failure` (`cardalog_tooling.ml:1302-1319`) builds the final
located diagnostic `CLOG-LOCKED-ROUTE` at the `:- module(` skeleton line,
phase `Phase_parse`. The ownership invariant then makes it terminal —
parse-phase failures never fall through to any lowerer:

```ocaml
(* src/cardalog/cardalog_tooling.ml:1858-1865, in compile_bounded_auth_structured *)
| Error failure -> (
    (* Ownership invariant: parse and IO failures are final. … *)
    match failure.phase with
    | Phase_parse | Phase_io -> Error failure
```

so a locked module can never reach `compile_surface` (the typed-route
fallback at `:1870-1871`) or any other lowering. The same finality contract
is stated for the narrowing boundary in the `compile_artifact_of_prepared`
comment block (`cardalog_tooling.ml:1245-1258`: "[Phase_parse] is the
established 'terminal at this boundary' phase: neither the compile
fallthrough nor the plan general-route may attempt another lowerer").

Baseline behavior on the locked fixture (run this session):

```
$ DUNE_CACHE=enabled direnv exec . dune exec cardalog -- compile \
    test/family/locked_fc01/family_vesting_claim.clog
cardalog compile: CLOG-LOCKED-ROUTE: …/family_vesting_claim.clog:1:1-1:1: locked-surface
module program (its `:- module(...)` skeleton starts at line 1); the base `cardalog check`
route owns locked-surface acceptance (route landing, gap-closure Q-R 2026-10-04) and this
command is not on the locked route — `cardalog compile` does not lower locked modules yet
(accepted-pending-route, A6)
compile exit=1
```

The lock's behavior is pinned by
`test/cardalog/test_locked_route.ml:171-188`
(`test_locked_module_refused_off_check`): all seven off-check commands
(`compile`, `plan`, `format`, `eval`, `cost`, `map`, `explain`) must exit 1
with `CLOG-LOCKED-ROUTE` located at `:1:1-1:1:`; the check manifest must
record the A6 posture (`test_locked_route.ml:163-169`, substring
`accepted-pending-route`). A retirement flips these pins for lowered
modules — sanctioned by WO constraint 4 — but this lane leaves them
byte-for-byte intact.

## 3. Why retirement is not landable in this lane — the two unpinned legs

### 3.1 The datum wire format is unpinned by the route that accepts it

The locked checker's datum walk pins datum field **types** by use across
the file (`walk_datum_term`, `src/cardalog/locked_surface.ml:957-990`;
`pin_datum_field`, `:921-935`; the CLOG-E3010 law). It records **no
constructor tag anywhere**: the schema state is

```ocaml
(* src/cardalog/locked_surface.ml:846-849 *)
type schema_state = {
  datum_fields : (string * int, ltyp * Syntax.span) Hashtbl.t;   (* (constructor, position) — no tag *)
  relation_params : (string * int, ltyp * Syntax.span) Hashtbl.t;
}
```

and neither `walk_datum_term` nor any directive (`locked_surface.ml:220-248`)
carries a tag. The register records the same fact from the other side —
CLG-15's schema-module row: datum modules are "named as locked-surface
imports but not yet resolvable product libraries at the campaign base
commit … → A6 `accepted-pending-route` applies"
(`sections/cardalog.md:371`).

The lowering target, however, requires the exact tag. The substrate's datum
envelope leg is tag-exact:

```
val guard_spending_datum_constr :
  … constr_tag:int -> constr_arity:int -> …
(* src/backend/residual_sc_fragment.mli:297-308 *)
```

as is the V3 ledger decode it wraps. Every existing on-chain caller
supplies the tag from its own contract's known product schema — each FC
port lowers exactly one contract shape. For the locked surface there is no
product to take `vesting_datum`'s tag from: a lane that hard-coded, say,
tag 0 would be inventing a wire-format semantic that (a) no checker law
pins, (b) the register explicitly defers to the schema-product design
(CLG-15's A6 row), and (c) a value-level test would then encode as its own
convention — a fake green for the one decision that decides whether real
vesting datums match on chain. The fixture's first body goal
(`tx_signer(TxInfo, Beneficiary)`) rides the datum head decode, so there is
no honest fixture-anchored partial lowering that avoids this decision
either.

### 3.2 The registry's on-chain semantics exist only inside hand ports

The check route accepts 22 imported `cardano_plutus_v3` relations
(`src/cardalog/locked_surface.ml:758-795` — `tx_signer/2`,
`tx_validity_start/2`, `tx_validity_end/2`, `tx_validity_strict_after/1`,
`tx_redeemer_constr/1`, `tx_output/2`, `tx_output_value/4`,
`tx_output_lovelace/2`, `tx_input_value/4`, `tx_mint/3`,
`sum_output_asset/4`, `sum_input_asset/4`, `own_script_hash/1`, the six
at-script probes, `tx_output_datum/2`,
`tx_output_datum_integer/4`, `tx_output_datum_bytes/4`). The checker
enforces their **signatures and mode flow**; nothing pins their **on-chain
meaning**:

- The typed route's execution model, `Cardano_relations`, is host-side
  fixture tables — its interface states: "This module does not decode
  ScriptContext, lower residuals/UPLC, execute queries, or decide validator
  outcomes" (`src/cardalog/cardano_relations.mli:43-45`).
- The on-chain meaning of each relation lives only inside per-shape hand
  ports: the exact-shape recognizers of `Family_ports.try_compile_checked`
  (`src/cardalog/family_ports.ml:3795-3851`, ~20 `try_*_exact` legs) and
  the fixed-policy predicates of `Residual_sc_pred`
  (`src/backend/residual_sc_pred.mli:15-222`, e.g. `compile_vesting_claim
  ?beneficiary ?deadline` — compile-time constants, not datum-driven).
- Generalizing those into a 22-relation walk semantics is a design act with
  per-relation open decisions, each an on-chain accept/reject semantic that
  must be pinned by review rather than improvised in a lane: validity
  `NegInf`/`PosInf` rows for `tx_validity_start`/`end` (the fixture tables
  fail infinite bounds closed — `cardano_relations.mli:239-243` — but that
  is a host-table posture, not a pinned on-chain law); script-credentialed
  outputs at a `payment_key_hash` Out column (row absent vs mismatch); the
  V3 `OutputDatum` variants for the `tx_output_datum` family; the source of
  `tx_redeemer_constr`'s tag; `own_script_hash` derivation (spent output's
  address credential vs ScriptInfo); at-script keying (credential payload
  bytes); and the traversal-bound law's lowering meaning — check only pins
  the bound shape `signatories_of(k)` as an argument-position *provenance*
  (`locked_surface.ml:1941-1977`), not a max-cardinality guard, while the
  substrate's overflow pattern (`signer_present_bound_with_max`,
  `residual_sc_fragment.mli:575-601`) is max-cardinality.

### 3.3 The R10 question, answered precisely

Verified honestly against the R10 record
(`lode/language-family/locked-surface-migration-2026-09-14/INTEGER-RS-PAID-TRANSPORT-CORRECTION-ORDER-R10-2026-09-30.md`;
the lesson text in
`corpus-translation-2026-09-17/GAP-ANALYSIS-2026-10-02.md:205`):

- **Not mechanically self-sealing.** There is no hash-pinned L→T→S argv
  chain here: the refusal is ordinary, editable code
  (`cardalog_tooling.ml:1344-1345`, finality `:1865`), and no artifact
  digest pins it. A mechanical reading of arm 2's condition fails.
- **Design-self-sealing in the R10 sense the WO invokes.** L (the check
  route) pins the accepted surface — the CLG-21 register shape, its
  manifest law, and the 516 accepted rows. T (compile) accepts only the
  non-locked path (the ownership invariant). S — the A6 posture, from the
  register (CLG-21 DON'T: "never claim a locked-form artifact 'compiled'
  until the lowering route lands"; the schema-product deferral of CLG-15),
  the refusal diagnostic itself ("accepted-pending-route, A6",
  `cardalog_tooling.ml:1310-1315`), and the manifest law the suite pins
  (`test_locked_route.ml:163-169`) — **demands the refusal** until the
  lowering exists. The missing leg is not code in T;
  it is the unpinned semantics named in §3.1–§3.2, which only the joint
  redesign can supply. Patching T alone — accepting locked modules without
  those pins — is exactly the WO's REJECT-grade accept-by-bypass, and the
  R10 lesson's law ("any future correction must redesign L+T+S together,
  not patch T") applies verbatim.

**Terminal statement:** the gate cannot close inside this lane's ACL and
mandate without inventing unpinned on-chain semantics; the lane records the
design question and the joint redesign below. Outcome:
`recorded-with-design` per goal §0.2.

## 4. The joint L+T+S redesign proposal (the design record)

### 4.1 L leg — pin the semantics (schema products + relation table)

1. **Datum-module products.** Give `*_datum_v1` modules a checked product
   form: constructor tag + ordered field types (the use-pinned types the
   checker already derives become the product's declaration, with the tag
   declared alongside). This resolves CLG-15's A6 row for schema modules,
   extends `schema_state` with tags (checker + manifest record them), and
   gives the lowering its `constr_tag`. Controller/register-owned decision;
   the checker change is `src/cardalog/` work.
2. **The 22-relation semantics table.** One pinned row per relation: row
   source (which TxInfo field/list), row shape, filter law per In column,
   the open decisions of §3.2 each resolved and recorded (register row +
   `cardano_relations` doc alignment). This is a semantics-design pass with
   independent review — the substrate's real-shape decode paths
   (`residual_sc_fragment.mli:7-25`: ScriptContext 0/3, TxInfo 0/16, TxOut
   = Constr 0 [Address, Value, …], chain-shaped Value maps, real Interval
   with closure booleans) are the decode authority to mirror.
3. **Traversal-bound law.** Decide and record: `signatories_of(k)` as
   provenance only (lowering walks the arg-k list, no cap), or provenance +
   an author-declared max (mirroring the substrate's overflow-reject
   pattern). Either is implementable; the current checker pins neither.

### 4.2 T leg — the lowering (a `locked_lowering.ml` stratum in `src/cardalog/`)

Architecture: **mode-directed walk generation** over the registry,
reusing the check route's own mode law as the lowering's mode discipline.

- **Goal classification per call site** (the checker's env/bound state
  already computes it): *filter* (every In column bound) → substrate leg or
  bound-equality guard; *enumerate* (some Out column) → walk over the
  relation's row source, per-row binding Out variables, body continues as
  the walk continuation (existential CPS — first succeeding row accepts);
  *aggregate* (`count`/`sum`, L2a shapes) → fold over the enumerated rows
  with aggregate-local filters (outer bindings flow in, Out never leaks —
  the CLG-11 check law), empty enumeration → 0/0, det result; the
  single-produce exemption tightening (head Out vars exempted
  unconditionally today, `locked_surface.ml:1340-1345` + `check_aggregate`
  at `:1346ff`) is enforced at lowering here — landing the laxity L2A
  routed to this stage (CLG-11 amendment, controller commit `08c6b1907`).
- **Clause/entry machinery:** schema head walk (substrate:
  `with_decoded_context` → `with_spending_ref_field` →
  `with_spending_datum_in_context` → `with_datum_field_in_decoded`);
  clause-less entries lower to the reject-all posture (CLG-17(b): plain
  failure); multi-clause entries lower as disjunction (try clause 1's
  continuation, else clause 2 …); helper clauses inline mode-directed
  (facts = ground equalities; rules = nested walks); acyclicity is already
  checker-guaranteed (CLOG-E3016), so inlining terminates.
- **Substrate joins:** filter legs the substrate already owns (signer
  membership literal/bound + cardinality overflow, validity
  starts-at/after bound, bound int/bytes comparisons, sha256) are used
  directly; relation walks are frontend CPS on the complete prim surface
  (`PChooseData`, `PHeadList`/`PTailList`, `PEq`/`PLt`/`PLte`, `PAdd`, …
  `src/cps/cps_ast.ml:32-96`) joined through the sanctioned `leaf_term`
  seam (`src/backend/residual_sc_fragment.mli:120-146`, S-C gap01;
  precedent: the W1 lanes V-P/V-A frontend walkers). Purpose gate from the
  entry head via `with_decoded_context ~purpose` (S-02).
- **Substrate seam requests** (controller-owned `src/backend/` — outside
  this lane's ACL): (a) raw in-context TxInfo field binders — today
  `decoded_context` exposes only the fixed leg set
  (`residual_sc_fragment.mli:660-928`), so frontend walkers would re-decode
  outer shapes the substrate already checked; (b) real-shape fixture
  builders for outputs/inputs/datum envelopes — `sc_fixture`'s TxOut/TxIn
  builders are teaching/DEF-011-era (`src/kernel/sc_fixture.mli:31-56`)
  while the substrate walks decode real V3 shapes with teaching only as
  opt-in.
- **Diagnostics:** every accepted-but-unlowered form gets a located,
  form-naming refusal (`CLOG-LOCKED-E-*` family) carrying the design
  boundary and the unblocking stage — never a silent acceptance, never a
  widened route. `CLOG-LOCKED-ROUTE` itself retires for lowered modules
  and remains (re-scoped) for unlowered ones until the stratum completes.
- **Sizing honesty:** the per-shape ports this design replaces average
  244-843 lines per contract shape (5,463 lines across
  `fc0{1,3,5}_{live,fixture,cancel,claim,dispatch}_{cps,plan}.ml`, this
  tree); a general 22-relation walk stratum with the §4.1 products and
  value-level tests is a multi-stage build, not a lane slice. The plan
  above is staged so each stage lands reviewable, value-tested increments.

### 4.3 S leg — the flip, sanctioned and mirrored

1. Route locked skeletons through the lowerer at the top of
   `compile_bounded_auth_structured` (dispatch on the same
   `has_module_skeleton` gate the check route uses — per-form additive, no
   mode flags), before `prepare_bounded_auth_structured`.
2. Flip the seven off-check pins for lowered modules
   (`test_locked_route.ml:171-188`); keep them for unlowered forms.
3. The locked fixture's compile exit 1→0 is the sanctioned improvement
   (WO constraint 4), recorded in the lane report and mirrored in
   COMMON-LAWS at stage exit.
4. **Value-level law** (not structural smoke): compile the locked fixture
   and minimal modules; evaluate on concrete real-shape ScriptContext data
   through `Backend.Eval_reference.evaluate_validator_with_data` (the
   bounded-auth eval precedent, `cardalog_tooling.ml:1456-1466`): accept =
   beneficiary signed ∧ validity lower ≥ datum deadline; reject = wrong
   signer, early validity, datum shape/tag mismatch; plus one concrete
   accept/reject per landed relation and per aggregate (count/sum numbers
   on concrete fixture rows); located-diagnostic tests for each new
   refusal; goldens regenerated mechanically if/when the corpus carries
   them.

## 5. Per-class verdict

No corpus rows are assigned to this lane (WO ACL: "No corpus artifacts this
stage"). The gate's verdict is the single terminal state above:
**`recorded-with-design`** — the refusal stands, the design record + joint
redesign proposal land with this report, the register proposal (§10)
carries the posture. Nothing was accepted-by-bypass, weakened, or
forced.

## 6. Test evidence (real tails)

All runs this session, this worktree at `fc599bb93` + the report commit
(zero compiler diff — the before/after routes are the same runs).

Serialized build:

```
$ DUNE_CACHE=enabled direnv exec . dune build -j 1     # exit 0
```

Baseline lock behavior (§2 tail): `compile` on the locked fixture exits 1
with the located `CLOG-LOCKED-ROUTE` refusal at `1:1-1:1`.

Fixture route exits (before and after; five runs each time, both records
all-zero, matching the campaign's QR-wave record):

```
cabol parse exit=0 ; pascard parse exit=0 ; adabasic parse exit=0 ;
karda check exit=0 ; cardalog check exit=0
```

Full-tree failure-set gate (forced per the campaign law — cached green runs
mask breaks; L2A's R1 lesson):

```
$ DUNE_CACHE=enabled direnv exec . dune test -j 1 --force    # run 1, /tmp/cl-fulltest-run1.log
exit 1 — failing signatures = the 17 base signatures
  + driver-d2:32 (route-timeout) + reg-c07-lexer-columns:15
$ DUNE_CACHE=enabled direnv exec . dune test -j 1 --force    # run 2 (discriminator), /tmp/cl-fulltest-run2.log
exit 1 — failing signatures = the 17 base signatures
  + a driver-d2 batch (13 victims, all route-timeout class);
  reg-c07 absent; GENERATED-PROPERTY-FAILED present (base member:
  property=generated-model-invalid-renderers seed=51888, the
  deterministic base line L1 already proved byte-identical at the
  campaign base)
```

All 17 recorded base signatures reproduce in both runs; none is missing.
The extras are one flake class plus one known flake:

- `reg-c07-lexer-columns:15` — run 1 only; did not recur in run 2 (the
  L2A-recorded self-collision flake: `test/reg_C07_lexer_columns.ml:623`
  pins a fixed temp filename in the shared temp dir).
- **`driver-d2`/`driver-d3` route-timeouts — proven base-level, not
  lane-caused.** Every victim fails with a wall-clock bound
  (`route-timeout: r000: route exceeded 1.000/2.000 seconds …`), and the
  victim set moves run to run (run 1: `d2:32`; run 2: 13 different d2
  victims; standalone reruns hit `d3:22`, then `d2:2,3,4`, then
  `d2:16,17,18,21,6`, then `d2:16,21`). The lane's diff is one markdown
  report, so the law's base-commit proof applies, and it was run as an
  A/B at the **identical HEAD `fc599bb93`**: the controller checkout's own
  `test_driver_d2.exe` (read-only run, sequential runner) passed 50/50 in
  one window, then failed 4-victim and 1-victim in two back-to-back
  windows (`/tmp/cl-ab-ctrl-{1,2}.log`) while this worktree's exe failed
  5- and 2-victim in the same windows (`/tmp/cl-ab-mine-{1,2}.log`) —
  same source, same HEAD, moving victims in both trees. Conclusion: the
  `test/family_driver` subprocess-route bounds (1.000s/2.000s) are
  load-sensitive on this host today (ambient load 1.3–2.5, 58-day
  uptime); L2A's forced runs on 2026-10-07 had zero driver-d2/d3
  failures, so this is a host-condition change, not a code change.
  `test/family_driver/` is controller-owned (outside this lane's ACL) —
  recorded for the controller in the same spirit as L2A's reg-c07 note:
  under forced reruns on the current host, SOME driver victim flakes per
  run; the "one rerun discriminates" law presumes per-signature
  intermittence, which this suite's per-run randomness defeats. No lane
  signature is new or persistent: the intersection of both runs'
  non-base signatures is empty outside the flake class, and the class is
  proven at base HEAD.

Route sweep:

```
$ python3 scripts/test/family/route_sweep.py --langs cardalog
  … 100/154 (HOLD 100 IMPROVE 0 REGRESS 0)
sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
  cardalog  HOLD 154  IMPROVE   0  REGRESS   0
```

## 7. Fixture pin check

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— identical before and after, and identical to `fixture-pins-stage0.txt` /
L1's record:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Five locked-fixture route exits: unchanged (all 0, §6). Compile exit on the
locked fixture: unchanged (1 — the lock; §2). Bytes and exits unchanged.

## 8. Sweep

```
$ python3 scripts/test/family/route_sweep.py --langs cardalog
sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
  cardalog  HOLD 154  IMPROVE   0  REGRESS   0
```

Zero flips is the expected shape for a zero-diff lane (the L1 precedent:
"the hold-or-improve law holds trivially because the lane changes
nothing"): the cardalog check route is untouched, so all 154 rows hold
and the IMPROVE column stays empty. No REGRESS — the lane's sweep law is
satisfied.

## 9. Uncertainties / findings

1. **The self-sealing verdict is semantic, not mechanical** — recorded
   explicitly (§3.3) so no later reader mistakes this gate for a hash-chain
   case like R10's transport. If the controller disagrees with the
   §3.1/§3.2 capacity judgment, the honest alternative is dispatching the
   §4 redesign as its own staged effort (L leg first: schema products),
   not asking a lane to improvise the pins.
2. **The datum-tag gap is checkable today:** a locked module's datum
   constructor tag is recorded nowhere (types only), so two modules using
   the same constructor name with different intended tags both check clean.
   The §4.1 product design closes this; until then the manifest's
   `source_fingerprint` is the only per-source disambiguator.
3. **CLG-23 is double-booked** in
   `sections/cardalog.md` (the L1 R1 proposal row at :1051 and the
   deployment-relation modes row at :1096) — pre-existing at this lane's
   branch point, controller-owned; the §10 proposal therefore claims
   **CLG-24** and assumes the renumbering audit (goal §0.6).
4. **Aggregates ride the same lock:** L2A's four accepted rows remain
   accepted-pending-route; their compile behavior (folds + single-produce
   tightening) is designed in §4.2 and lands with the T leg.
5. The lane shipped zero code, so no value-level tests or new located
   diagnostics are due under the law ("value-level tests for any lowered
   form" — none lowered; the design record carries the test vehicle
   instead, §4.3(4)).

## 10. REGISTER PROPOSAL

Controller-owned file; numbering assumes same-stage siblings may race —
proposed id **CLG-24** (CLG-23 is already double-booked, finding 3).

Amendment to `sections/cardalog.md`, appended to **CLG-21** (the route
landing row):

> **Lowering posture after R2 (residual-closure 2026-10-05, lane CL):**
> `cardalog compile` still refuses locked modules (`CLOG-LOCKED-ROUTE`,
> located at the skeleton line) — the gate closes recorded-with-design.
> The refusal is honest, not incidental: the datum constructor tags are
> not pinned by check (types only, CLOG-E3010; schema modules remain
> non-resolvable per CLG-15), and the imported relation registry's
> on-chain semantics exist only inside per-shape hand ports. The recorded
> redesign is mode-directed walk generation over the registry, staged as:
> (1) datum-module products pinning constructor tags + field types;
> (2) the 22-relation semantics table pinned per relation (validity
> infinite-bound rows, script-credential rows at pkh columns, OutputDatum
> variants, redeemer-tag source, own-script-hash derivation, at-script
> keying, traversal-bound lowering law); (3) the `locked_lowering`
> stratum in `src/cardalog/` on the `Residual_sc_fragment` legs + the
> `leaf_term` seam, with aggregates as folds (empty → 0/0) and the
> single-produce tightening enforced at lowering; (4) the sanctioned flip
> — locked fixtures compile (exit 1→0), the seven off-check pins flip for
> lowered modules, COMMON-LAWS mirrored at stage exit. Until stage (4),
> any claim that a locked-form artifact compiled is false (CLG-21 DON'T
> unchanged).

Minimal DO example (the posture, unchanged — the fixture checks clean and
records A6):

```prolog
:- module(family_vesting_claim, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).
:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).
claim(script_context(TxInfo, _Redeemer,
      spending_script(_TxOutRef, just(vesting_datum(Beneficiary, Deadline))))) :-
    tx_signer(TxInfo, Beneficiary),
    tx_validity_start(TxInfo, From),
    From >= Deadline.
```

DON'T counter-examples (what this posture refuses):

```prolog
% DON'T: widen the compile route to locked modules without the schema
% products — a lowerer that hard-codes vesting_datum's on-chain tag invents
% a wire semantic no checker law or product pins (the accept-by-bypass
% class this row records).
% DON'T: read the recorded redesign as license to claim a locked module
% "compiles" before stage (4) — compile still refuses (CLOG-LOCKED-ROUTE),
% and artifacts remain accepted-pending-route (A6).
```

— CL lane worker (GLM-5.3-Flash), 2026-10-08.
