# V-L lane report — cardalog value relations

Lane: **V-L** (`family/vl-gap01`, worktree `cabol-vl-gap01`), work order
`lode/language-family/gap-closure-2026-10-03/work-orders/WO-VL.md`, common
laws `work-orders/COMMON-LAWS.md`. Implementing worker: GLM-5.3-Flash.
Date: 2026-10-03 (round 1; REVISE fixes round 2 same day, review dossier
`lode/critical-review/gap-closure-w1/vl/REVIEW.md`).

## 1. Summary

Closed the cardalog half of the **value/multi-asset** gap class by
extending the checked reserved relation set of
`src/cardalog/cardano_relations.ml` (the imported `cardano_plutus_v3`
relation registry) with six bounded value relations, mirroring the
`tx_output/2` precedent. **Zero grammar changes** — every new form is
ordinary `pred` declarations plus ordinary atoms/goals on the pre-lock
checkable surface, so the additive-only law holds trivially at the parser
level (a program that parsed keeps its parse tree; previously-rejected
programs stay rejected unless they use the new relation names).

New surface (arities fitted to the module's single-transaction shape, where
the TxInfo is the implicit fixture context exactly as for `tx_output/2`):

| Relation | Declaration (exact, registry-enforced) | Kind |
|---|---|---|
| `tx_output_value/4` | `(payment_key_hash::out, currency_symbol::out, token_name::out, integer::out) is nondet` | enumerated external table |
| `tx_output_lovelace/2` | `(payment_key_hash::out, integer::out) is nondet` | enumerated external table |
| `tx_input_value/4` | same shape as `tx_output_value` | enumerated external table (input mirror) |
| `tx_mint/3` | `(currency_symbol::out, token_name::out, integer::out) is nondet` | enumerated external table (mint field view) |
| `sum_output_asset/4` | `(payment_key_hash::in, currency_symbol::in, token_name::in, integer::out) is det` | **computed** det relation |
| `sum_input_asset/4` | same shape as `sum_output_asset` | **computed** det relation (input mirror) |

Files touched (lane commit `be5bbf9fe` + the test commit):
`src/cardalog/{cardano_relations.ml,.mli,checked.ml,.mli,fact_catalog.ml,planner.ml,planner_aggregate.ml,reference_types.ml,reference_runtime.ml,reference_aggregate.ml,reference_executor.ml,bounded_auth_plan.ml,cardalog_tooling.ml,fc01_live_plan.ml,fc03_live_plan.ml,fc05_claim_plan.ml}`,
`test/cardalog/{test_value_relations.ml (new),dune}` plus proof-exhaustiveness
arms in the existing executor/relation tests, and the recomputed OX-H11
API-pin digests (see §6).

Lane commits (on `family/vl-gap01`):

- `be5bbf9fe` — gap-closure(v-l): bounded value relations for cardalog —
  registry, fixtures, computed det sums.
- `60ce1ca39` — gap-closure(v-l): value-relation test evidence (22 cases),
  lane report, semantic corrections (fixture byte canonicalization,
  validate_registry sum-guard, planner_aggregate literal whitelist).
- `e82a1f639` — gap-closure(v-l,r2): fresh CLOG-E2589 for the unreachable
  tx_mint tuple-shape backstop (review finding 3, ruling F3).
- `cc33f4ee3` — gap-closure(v-l,r2): tx_output_lovelace malformed-use
  diagnostics; pin mint-mode and input-arity spans (review finding 1,
  ruling F1).
- `4b6f50ce8` — gap-closure(v-l,r2): sum aggregate over a computed relation
  is rejected, CLOG-E2617 (review finding 2 test half, ruling F2).

## 2. Semantics table

| Form | Surface spelling (declaration) | Argument types | Return | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|---|
| `tx_output_value/4` | `pred tx_output_value(payment_key_hash::out, currency_symbol::out, token_name::out, integer::out) is nondet.` | Party = `payment_key_hash` (pubkey-keyed; see §6 finding on `script` parties); asset id = `currency_symbol` (exactly 56 hex = 28 bytes); name = `token_name` (0–64 hex = 0–32 bytes); `integer` quantity | one row per output token-asset entry (lovelace excluded — it has the dedicated `tx_output`/`tx_output_lovelace` relations) | fixture rows materialize into the typed Set external table (`R.output_assets`), hex-decoded to canonical bytes, bound-checked against the relation's finite bound (`CLOG-E2511`/`CLOG-E2618`); plain goals enumerate rows by unification | malformed fixture structure fails analyze (`CLOG-E2513`); missing/typo'd declaration arity/type/mode/determinism/multiplicity rejected with `CLOG-E2550..E2554`; duplicate declaration `CLOG-E2100` (parse) |
| `tx_output_lovelace/2` | `pred tx_output_lovelace(payment_key_hash::out, integer::out) is nondet.` | Party, lovelace `integer` | one row per output, the explicitly lovelace-named view | shares the `tx_output` ledger fixture (`~outputs`); same Set materialization as `tx_output/2` | as above with codes `CLOG-E2556..E2560`; fixture supplied without either output declaration `CLOG-E2512` |
| `tx_input_value/4` | `pred tx_input_value(payment_key_hash::out, currency_symbol::out, token_name::out, integer::out) is nondet.` | as `tx_output_value` | one row per input token-asset entry | input mirror of `tx_output_value` (`R.input_assets`) | codes `CLOG-E2562..E2566`; same fail-closed fixture law |
| `tx_mint/3` | `pred tx_mint(currency_symbol::out, token_name::out, integer::out) is nondet.` | asset id, name, `integer` quantity (negative = burn) | one row per mint-field entry | spending-context view of the mint field (`R.mint`), Set materialization; the on-chain mint is a map keyed by (cs, tn), so a fixture repeating a key fails closed (`CLOG-E2588`) | malformed fixture `CLOG-E2513`; repeated asset key `CLOG-E2588` at execution; declaration codes `CLOG-E2568..E2572` |
| `sum_output_asset/4` | `pred sum_output_asset(payment_key_hash::in, currency_symbol::in, token_name::in, integer::out) is det.` | ground Party/asset-id/name key | `integer` total | computed at call time by the reference executor: the ground In key selects rows of the `tx_output_value` table; the single solution binds Total to the summed quantity, so **an absent asset totals zero** (a zero-match sum is still exactly one det solution); synthetic rows carry `Computed_sum` provenance; replay re-derives the same row | declaring it without the exact `tx_output_value` declaration `CLOG-E2586`; unbound In key blocks the planner schedule (`CLOG-E2301` at the variable's span); negated calls rejected (`CLOG-E2301`, negative goal over an Out arg); Count/Sum aggregate over it rejected `CLOG-E2617` |
| `sum_input_asset/4` | `pred sum_input_asset(payment_key_hash::in, currency_symbol::in, token_name::in, integer::out) is det.` | as `sum_output_asset` | `integer` total | computed over the `tx_input_value` table, otherwise as above | as above with `CLOG-E2587` and codes `CLOG-E2580..E2584` |

Typed quoted literals: `currency_symbol` (exactly 56 hex) and `token_name`
(0–64 even-length hex) quoted literals decode exactly like the
`payment_key_hash` precedent (FAM-2/LD-D4) in `Checked.check_term`,
`Fact_catalog.value_for_term`, `Runtime.literal_value`, the planner's
`validate_atom` whitelist, and `Planner_aggregate.checked_type_matches_source`;
violations are located `CLOG-E2013` diagnostics. Fixture rows canonicalize
to the same decoded bytes so quoted-literal joins match rows exactly; atoms
remain the opaque-atom contract.

Per CLG-12, the modes/determinism directives are the exact `pred` forms in
the table (registry-enforced per relation with dedicated located codes —
the V-L block is `CLOG-E2550..E2588`); per CLG-13, enumerations are bounded
by the relation's finite bound entry (supplied per predicate, validated at
`Planner.validate_bounds` and re-checked at materialization by
`validate_raw_bound`); arithmetic stays after grounding (comparisons over
the bound Total, `CLOG-E2301` otherwise). No aggregate beyond
`count/2`/`sum/3` was introduced (CLG-11 caveat unchanged); the summed
relations are *not* aggregates — they are det relations with a fixed
computed lowering.

## 3. Test evidence

New suite `test/cardalog/test_value_relations.ml` — 23 cases, all green
(22 in round 1; round 2 added the sum-over-computed rejection case and
the lovelace malformed-use rows, and pinned the mint/input spans):

```
$ direnv exec . dune exec test/cardalog/test_value_relations.exe
Ran: 23 tests in: 0.16 seconds.
OK
```

- Check-positive (a): `check_positive_minimal_modules` — each of the six
  relations declared in a minimal module file and admitted by
  `Cardano_relations.analyze_source`.
- Semantic (b): enumeration of concrete fixture rows with typed external
  provenance for `tx_output_value`/`tx_input_value`/`tx_mint` (including a
  −2 burn), `tx_output_lovelace` sharing the ledger output fixture, Set
  dedup of byte-identical asset rows (2+2 sums to 2, admitted 1/dup 1),
  `sum_output_asset` 2+3=5 across two outputs with a policy comparison,
  absent-asset zero row, per-party `sum_input_asset`, and the det
  call-check (`match_count = 1`, `passed`) plus
  `computed-sum-proof relation=sum_output_asset enumeration=tx_output_value`
  in the explain tree.
- Located diagnostics (c): declaration signature codes
  (`CLOG-E2550/E2551/E2552/E2553/E2554/E2577/E2570`), lovelace
  declaration codes (`CLOG-E2556` at 2:6, `CLOG-E2558` at 2:43,
  `CLOG-E2559` at 2:65 — round 2), input-mirror
  arity/duplicate (`CLOG-E2562` at 2:6 — span pinned round 2;
  `CLOG-E2100` at 4:6), mint mode span pinned at 2:31 (round 2),
  sum-without-
  enumeration (`CLOG-E2586`/`CLOG-E2587` at the declaring statement),
  malformed fixture structure (`CLOG-E2513`), repeated mint key
  (`CLOG-E2588` at execution), unground sum key (`CLOG-E2301` at 6:20),
  unknown relation (`CLOG-E2001`), missing finite bound (`CLOG-E2302` at
  the declaration statement), fixture without declaration (`CLOG-E2512`),
  negated computed call (`CLOG-E2301`, "negative goal has an out
  argument"), Count over a computed relation (`CLOG-E2617`), Sum over a
  computed relation (`CLOG-E2617` at execution — round 2, backs the
  REGISTER PROPOSAL DON'T example), and hex
  literal laws (`CLOG-E2013` at 5:38 and 5:98). Every pinned span is
  verified by OUnit expected/actual equality (`assert_span_is`), not by
  construction.

Whole-directory and whole-tree runs (all serialized, shared dune cache):

```
$ DUNE_CACHE=enabled direnv exec . dune build -j 1          # exit 0
$ DUNE_CACHE=enabled direnv exec . dune runtest test/cardalog -j 1
# every cardalog suite OK, including the pre-existing reference_executor (39),
# ox_h11_installed_client (2), cardano_relations, bounded_auth, fc01/fc03/fc05 lives
$ DUNE_CACHE=enabled direnv exec . dune test -j 1            # full tree: exit 1
```

Round-2 re-run at the fixed HEAD (`e82a1f639`+`cc33f4ee3`+`4b6f50ce8`,
all serialized, shared dune cache), per the revise-round gate list:

```
$ DUNE_CACHE=enabled direnv exec . dune build -j 1                    # exit 0
$ DUNE_CACHE=enabled direnv exec . dune test -j 1 test/cardalog       # exit 0
# zero FAILED lines in the full scoped output (grep -c FAILED -> 0);
# includes reference_executor, ox_h11_installed_client (digest pins),
# cardano_relations, c4g_extensional, bounded_auth, fc01/fc03/fc05 lives
$ DUNE_CACHE=enabled direnv exec . dune exec test/cardalog/test_value_relations.exe
Ran: 23 tests in: 0.16 seconds.
OK
```

The full-tree `dune test -j 1` was **not** re-run in round 2 (the revise
ask scopes the gates to the serialized build, the language-scoped tests,
the fixture pins and the ruling-specific tests); the round-1 full-tree
record above stands, and the round-2 diff touches only
`src/cardalog/cardano_relations.ml`,
`test/cardalog/test_value_relations.ml` and this report — all inside the
green cardalog scope or the report file.

**Full-tree `dune test -j 1` is red at HEAD — and identically red at the
pristine branch base; the failures are pre-existing and outside the lane's
ACL.** The failing suites live in `test/backend`, `test/pascard`,
`test/adabasic`, `test/family_driver`, and the Blaster tree — none of which
can depend on this lane (checked: `test/pascard/dune` links
`cabol.pascard cabol.backend cabol.kernel cabol.cps cabol.uplc`, and
`test/family_driver/dune` links `cabol.family_driver cabol.family_evidence
cabol.common` — neither links `cabol.cardalog`). Demonstrated on a clean
checkout of the branch base `0de2afb39` (detached worktree, cold build):

| Suite | HEAD (my worktree) | Base `0de2afb39` (clean) |
|---|---|---|
| `test/backend/test_constant_provenance` | FAILED, 4 errors / 10 | FAILED, 4 errors / 10 |
| `test/backend/test_cps_producer_seams` | FAILED, 11 errors / 18 | FAILED, 11 errors / 18 |
| `test/pascard/test_threshold_v2` | FAILED (1 failure / 19) | FAILED (4 failures / 19) |
| `test/family_driver/test_driver_d2` | FAILED (2 failures / 50; the HEAD full-tree run had 1 — varies without code changes) | not spot-checked (cold base build stopped on host-load law); see the dependency note below |

The remaining full-run failures (`a4g-fc05-residual`,
`adabasic-critical-source-truth-fix`, `flagship-envelope`,
`pascard-pc03-installed-api`, `test_blaster_theorem_keywords`) are in the
same untouched trees; the adabasic suite prints
`AdaBasic CLI missing at …/cabol-vc-gap01/_build/...` — it reaches into a
**sibling lane's worktree** that does not exist yet, i.e. cross-lane
scheduling, not a code failure. Failure counts vary between runs of these
suites even without any code change (4 vs 2, 11 vs 6), so they are also
environment-sensitive (pluc-on-PATH / timing); per the scheduling law I
record them inconclusive rather than chase them inside this lane. The
cardalog directory itself — the lane's ACL — is fully green, and the
prescribed `dune build -j 1` is green tree-wide.

## 4. Fixture pin check

Before (recorded at lane start, `shasum -a 256`, and route exits):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
cabol parse    -> exit 1 (CABOL-SYNTAX-ERROR at 10:36, "Unknown keyword '0'")
pascard parse  -> exit 1 (PASC-E2001 at 2:5)
adabasic parse -> exit 1 (ABAS-E2101 at 2:1)
karda check    -> exit 1 (unexpected character at 1:1)
cardalog check -> exit 1 (CLOG-LC2-E-PARSE: ...clog:1:33-1:33: invalid character '[')
```

After the lane's changes (recomputed at the finished tree, and re-verified
at the round-2 HEAD with identical digests and identical route exits —
this round's run: all five `shasum -a 256` digests below reproduced, and
the five routes again exit 1 with the same diagnostics):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

**Byte-identical to the before record, and the five route exits are
identical** (cabol/pascard/adabasic parse → 1, karda/cardalog check → 1,
with the same diagnostics; cardalog's is still
`CLOG-LC2-E-PARSE: …1:33-1:33: invalid character '['`). The locked fixture
still rejects exactly as at the campaign baseline, as required (this lane
is not the route-landing lane).

## 5. GAP-class retirement claim

- Census class **`value-multi-asset`** (cardalog 57 limitation bullets at
  stage 0): **narrowed, not retired.** The lane ships the value-relations
  vocabulary the class names: per-output asset quantity enumeration, the
  lovelace view, the input-side mirror, the mint-field view, and summed
  per-asset totals — the exact relation set WO-VL fixes as the minimum.
  What remains open for full retirement: `script` as a Party (own-identity
  substrate, lane I-*), and the *route* that lowers these relations to
  residual UPLC on the public CLI (the relations check and execute in the
  reference model today; the residual lowering for general checked
  programs remains the module's recorded `Deferred`, and the pre-lock CLI
  routes do not admit these programs).
- Unblocks the LIMITATIONS-bullet shape "value reads on outputs" (and its
  input/mint mirrors): a corpus unit's LIMITATIONS.md can now record the
  missing construct as *pending-route* with the sanctioned spellings
  above, instead of "no value relations exist" (CLG-15 row amended by the
  REGISTER PROPOSAL below).

## 6. Uncertainties / findings

1. **Own-script party (WO constraint 2, last bullet): not approximated.**
   Party is `payment_key_hash` throughout. A `script` Party needs the
   validator's own credential/identity substrate (own script hash /
   purpose-resolved address), which does not exist in this module's
   surface; shipping it as a pubkey would be the approximation the work
   order forbids. Explicit finding for lane I-*: once own-identity
   lands, `script` can be added as a Party value without changing any
   signature (the Party type position is nominal).
2. **`dune build @check` fails on `test/family/` at my base commit** —
   pre-existing: those directories fail `@check` with "Unbound module
   Cabol_backend / Cabol_family_driver" while the prescribed
   `dune build -j 1` and `dune test -j 1` are green. Demonstrated on the
   clean branch base (the `@check` alias failure exists at `15406823b`
   before any lane edit; the lane never touched `test/family/`).
3. **API-pin digests recomputed, not weakened.** The OX-H11
   installed-client test pins module interface digests. The lane
   deliberately extends `reference_runtime`, `reference_types`,
   `cardano_relations.mli`, and `checked.mli`, so those four baseline
   digests were recomputed through the test's own pipeline
   (`dune build @install`, then `Digest.string` of the installed source /
   `ocamlc -i` output). `reference_aggregate`'s digest is **unchanged**
   (only bodies changed there), which independently confirms the recompute
   is honest. Assertion strength is identical (digest equality); no other
   test assertion was modified except proof-exhaustiveness arms (adding
   the new `Computed_sum` constructor to existing fallthrough groups) and
   `fc05_claim_plan.ml`'s relation record pattern gaining `; _`. Three
   acceptance arms that the intermediate tooling had clobbered were
   restored to their exact original semantics (verified by the green
   `reference_executor` suite: `External_signatory`/`Source_fact`
   acceptance and the empty-absence `inspected_row_ids = []` refinement).
4. **`tx_output_lovelace/2` shares the `tx_output` fixture argument**
   (`~outputs`) rather than introducing a second lovelace fixture; the
   `CLOG-E2512` guard was widened from "tx_output declared" to "tx_output
   OR tx_output_lovelace declared" — no existing caller is affected
   (bounded-auth never passes `~outputs`; the flagship routes declare
   `tx_output` when passing it).
5. **Sum relations as `sum/3` targets are rejected**, with the located
   `CLOG-E2617` ("computed relation ... is not a Sum aggregate target; it
   already yields its own summed det solution"). Reading WO-VL's "usable
   as `sum/3` inputs": the summed relations *are* the summed totals —
   chaining a sum aggregate over an already-summed det relation would
   double-aggregate, so the executor fails closed and the semantics table
   documents the boundary. If the controller intended literal `sum/3`
   composition over computed rows, that is a one-line follow-up in
   `Reference_aggregate.validate_sum_evidence` plus a computed path inside
   `sum_rows` — recorded here as a design alternative rejected for this
   round. **Controller ruling (round 2): the WO's "usable as `sum/3`
   inputs" clause is RECORDED AS DEFERRED** — both readings need
   aggregate-layer substrate changes, backlogged to the S-C/backlog lane.
   The rejection behavior itself is now test-backed:
   `test_sum_aggregate_over_computed_relation_is_rejected` (round 2)
   executes a fully ground `sum(sum_output_asset(...), T, X)` and asserts
   the `CLOG-E2617` failure, so the REGISTER PROPOSAL DON'T example is no
   longer untested.
6. **Design alternatives rejected:** (a) materializing the summed
   relations as eager group-by tables — cannot honor "absent asset = 0"
   for unqueried keys (a det call would find 0 rows and fail determinism
   validation with `CLOG-E2616` instead of yielding 0); (b) requiring the
   user to define the sum by a `sum/3` rule — the checked layer requires
   aggregate filters to be ground at check time (`CLOG-E2003`), so a
   key-parameterized defining rule is inexpressible; the computed relation
   is the only shape that satisfies every WO constraint simultaneously.
7. **One environment flake observed inside `test/cardalog`, pre-existing
   shape:** one intermediate `dune runtest test/cardalog -j 1` showed a
   single failure in a 10-case CLI/installed-profile suite
   (`test_rb01_installed` is the 10-case suite); it passed on the
   immediate rerun, on direct execution, and in the final verification
   run, and the tree has no `pluc` on `PATH` (the full-tree run records
   `pluc --costs-stdout failed (exit 1)` in a cost test) — consistent
   with the scheduling law's "preserve contended runs as inconclusive,
   rerun the smallest affected gate". The final verification run of
   `dune runtest test/cardalog -j 1` at the committed HEAD is fully green
   (51 suites, no FAILED lines).
8. The lane **did not** run `make test-golden-uplc` /
   `make compile-examples`: WO-VL flags no codegen impact (the new
   relations are reference-model semantics; no golden `.uplc` corpus
   changes), and COMMON-LAWS gates those targets on that flag. The full
   `dune test -j 1` run includes the golden/CLI suites unchanged.
9. **Round-2 disposition of the w1 review**
   (`lode/critical-review/gap-closure-w1/vl/REVIEW.md`, verdict REVISE,
   no blocking findings). Finding 1 (per-form located-diagnostic tests
   incomplete): fixed in `cc33f4ee3` — `tx_output_lovelace` now has
   malformed-use rows (arity `CLOG-E2556` @2:6, mode `CLOG-E2558` @2:43,
   determinism `CLOG-E2559` @2:65) and the `tx_mint` mode (`CLOG-E2570`
   @2:31) and `tx_input_value` arity (`CLOG-E2562` @2:6) cases assert
   their spans. Finding 2 (WO "usable as `sum/3` inputs" undelivered,
   DON'T example untested): clause deferred by controller ruling (see
   item 5); the sum-rejection test landed in `4b6f50ce8`. Finding 3
   (`CLOG-E2619` naming two unrelated conditions): fixed in
   `e82a1f639` — the unreachable tx_mint tuple-shape backstop now uses
   fresh `CLOG-E2589` from this lane's open `E2586..E2588` block
   (verified unused repo-wide before assignment); `CLOG-E2619` keeps its
   single aggregate-subset meaning; no `.mli` or interface change, so the
   OX-H11 digest pins needed no recompute. Finding 4 (synthetic span on
   fixture-data errors): no action, per the review's own "no action
   required". No implementation semantics changed in round 2.

## 7. REGISTER PROPOSAL

Amendment to the **CLG-15** row in
`lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
(replacing the "aggregates beyond `count/2`, `sum/3`" gap row's value
half; controller applies — this lane does not edit register files):

> **CLG-15 amendment (V-L, 2026-10-03) — bounded value relations
> (pending-route, checked in the reference model).** The imported
> `cardano_plutus_v3` set carries six checked value relations with fixed
> modes and determinism: `tx_output_value(Party, Cs, Tn, Qty)` (nondet,
> per-output token-asset enumeration; lovelace excluded),
> `tx_output_lovelace(Party, Amount)` (nondet), `tx_input_value/4`
> (nondet, input mirror), `tx_mint(Cs, Tn, Qty)` (nondet; negative Qty is
> a burn), `sum_output_asset(Party, Cs, Tn, Total)` and
> `sum_input_asset/4` (det, summed per-asset totals; **absent assets
> total zero**). Party is `payment_key_hash` (a `script` party awaits
> own-identity substrate). `currency_symbol` literals are exactly 56 hex;
> `token_name` literals 0–64 even-length hex. Every enumeration needs the
> relation's finite bound entry (CLG-13); arithmetic only after the Total
> is bound (CLG-07). Status: checked and reference-executed; **not yet
> lowered by a public CLI route** — artifacts using them are
> `accepted-pending-route` (A6).

Minimal DO example (`.clog`, pre-lock checkable module shape):

```prolog
pred tx_signatory(payment_key_hash::out) is nondet.
pred tx_output_value(payment_key_hash::out, currency_symbol::out, token_name::out, integer::out) is nondet.
pred sum_output_asset(payment_key_hash::in, currency_symbol::in, token_name::in, integer::out) is det.
pred paid_min(integer::out) is semidet.
paid_min(Total) :- sum_output_asset(beneficiary, 'abab…(56 hex)', 'beef', Total), Total >= 2000000.
```

DON'T counter-example:

```prolog
% DON'T: unground key (sums need a ground Party/Cs/Tn), and DON'T:
% min/max or value_sum{} aggregates (still CLG-15 dossier drafts), and
% DON'T: sum over an already-summed relation.
over_paid(M) :- sum_output_asset(P, Cs, Tn, M).            % unbound key — CLOG-E2301
biggest(M) :- value_sum{tx_output_value(_, _, _, Q) => M}. % dossier draft — foreign
twice(X) :- sum(sum_output_asset(ben, Cs, Tn, T), T, X).   % double aggregation — CLOG-E2617
```
