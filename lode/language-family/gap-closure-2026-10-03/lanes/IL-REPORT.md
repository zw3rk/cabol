# I-L lane report — cardalog own-script identity + credential equality

Lane: **I-L** (`family/il-gap01`, worktree `cabol-il-gap01`), work order
`lode/language-family/gap-closure-2026-10-03/work-orders/WO-I-L.md`, common
laws `work-orders/COMMON-LAWS.md`. Implementing worker: GLM-5.3-Flash.
Date: 2026-10-03. Branch point: controller HEAD `ac04a625e` at W2 dispatch.

## 1. Summary

Closed the cardalog half of the **credential/identity/equality** gap class
(gap-closure census `../census-stage0.json`, class
`credential-identity-equality`: 391 hits across the family, 74 cardalog;
GAP-ANALYSIS §2 cross-cutting gap 3 "self-identity") by extending the checked
reserved relation set of `src/cardalog/cardano_relations.ml` (the imported
`cardano_plutus_v3` registry) with seven own-script identity relations and
the `script_hash` credential nominal. **Zero grammar changes** — every new
form is an ordinary exact `pred` declaration plus ordinary atoms/goals on
the pre-lock checkable surface (the V-L precedent), so additive-only holds
trivially at the parser level.

New surface (exact registry-enforced declarations):

| Relation | Declaration | Kind |
|---|---|---|
| `own_script_hash/1` | `(script_hash::out) is semidet` | single context-derived credential row |
| `tx_output_at_script/2` | `(script_hash::in, integer::out) is nondet` | enumerated external table (script-party mirror of `tx_output/2`) |
| `tx_output_lovelace_at_script/2` | `(script_hash::in, integer::out) is nondet` | lovelace view, shares the at-script ledger fixture |
| `tx_output_value_at_script/4` | `(script_hash::in, currency_symbol::out, token_name::out, integer::out) is nondet` | script-party mirror of `tx_output_value/4` |
| `tx_input_value_at_script/4` | same shape as `tx_output_value_at_script` | input mirror |
| `sum_output_asset_at_script/4` | `(script_hash::in, currency_symbol::in, token_name::in, integer::out) is det` | **computed** det sum over `tx_output_value_at_script` |
| `sum_input_asset_at_script/4` | same shape | computed det sum over `tx_input_value_at_script` |

New nominal: `script_hash` (quoted literals exactly 56 hex = 28 bytes,
hex-decoded like the `payment_key_hash` FAM-2/LD-D4 precedent) — added to
`Checked.nominal_accepts_hex_literal`, which propagates the typed decode to
`Checked.check_term` (`CLOG-E2013`), `Fact_catalog.value_for_term`,
`Planner.validate_atom`, `Planner_aggregate`, and `Runtime.literal_value`.
Credential equality is bytewise on the decoded payload: a context-derived
credential (bound from `own_script_hash/1` or an at-script row) and a
datum-declared quoted constant join by value, never by spelling.

Files touched: `src/cardalog/{cardano_relations.ml,.mli,checked.ml,reference_runtime.ml}`,
`test/cardalog/{test_own_script_identity.ml (new), dune, test_ox_h11_installed_client.ml (digest re-pin)}`,
and this report. Lane commits (on `family/il-gap01`):

- `38fb847b6` — gap-closure(i-l): own-script identity + credential equality
  for cardalog (registry, fixtures, computed sums, `script_hash` nominal,
  24-test suite).
- `c98499d6d` — gap-closure(i-l): re-pin `cardano_relations.mli`
  installed-interface digest (OX-H11 pipeline recompute, checked.mli
  verified unchanged).

## 2. Semantics table

| Form | Surface spelling (exact declaration) | Argument types | Return | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|---|
| `own_script_hash/1` | `pred own_script_hash(script_hash::out) is semidet.` | — | the running validator's own Plutus V3 script credential payload as `script_hash` | the context fixture `~own_script_hash` materializes exactly one typed Set row whose atom is the hex-decoded 28-byte payload; goals bind it like any semidet relation (`tx_validity_lower/1` precedent) | context without an identity → empty table → every identity-derived clause fails (fail-closed); a source fact/rule defining it is `CLOG-E2508`; declared-signature violations `CLOG-E2590..E2594` (arity/type/mode/determinism/bag); fixture without the exact declaration `CLOG-E2596`; malformed fixture payload `CLOG-E2513` |
| `tx_output_at_script/2` | `pred tx_output_at_script(script_hash::in, integer::out) is nondet.` | key = `script_hash` (ground literal or the variable bound by `own_script_hash`); lovelace `integer` | one row per script-credentialed output at the key | fixture rows (`~outputs_at_script`, shared with the lovelace view) materialize with the script hash canonicalized to decoded bytes; the ground In key selects rows by bytewise payload equality | unground key blocks the planner schedule (`CLOG-E2301` at the variable); wrong-shape declarations `CLOG-E2620..E2624`, duplicate `CLOG-E2625`; malformed fixture party `CLOG-E2513`; fixture without declaration `CLOG-E2512` |
| `tx_output_lovelace_at_script/2` | `pred tx_output_lovelace_at_script(script_hash::in, integer::out) is nondet.` | as `tx_output_at_script` | the explicitly lovelace-named view of the same rows | shares the `~outputs_at_script` ledger fixture exactly as `tx_output_lovelace/2` shares `~outputs` | as above with codes `CLOG-E2626..E2630`, duplicate `CLOG-E2631` |
| `tx_output_value_at_script/4` | `pred tx_output_value_at_script(script_hash::in, currency_symbol::out, token_name::out, integer::out) is nondet.` | key `script_hash`; asset id = `currency_symbol` (56 hex); name = `token_name` (0–64 even hex); `integer` quantity | one row per token-asset entry at the key (lovelace excluded) | script-party mirror of `tx_output_value/4`: enumerated Set rows, decoded payload join | wrong-shape declarations `CLOG-E2632..E2636`, duplicate `CLOG-E2637`; malformed asset structure `CLOG-E2513`; quoted-literal width `CLOG-E2013` at the use site |
| `tx_input_value_at_script/4` | `pred tx_input_value_at_script(script_hash::in, currency_symbol::out, token_name::out, integer::out) is nondet.` | as `tx_output_value_at_script` | one row per input token-asset entry at the key | input mirror (`~input_assets_at_script`) | codes `CLOG-E2638..E2642`, duplicate `CLOG-E2643` |
| `sum_output_asset_at_script/4` | `pred sum_output_asset_at_script(script_hash::in, currency_symbol::in, token_name::in, integer::out) is det.` | ground key (credential + policy id + name) | `integer` total | computed at call time exactly like `sum_output_asset/4`: the ground In key selects rows of `tx_output_value_at_script`; one det solution, **absent assets total zero**; synthetic provenance `Computed_sum` names relation + enumeration | declaring it without the exact `tx_output_value_at_script` declaration `CLOG-E2650`; unbound In key `CLOG-E2301`; Count/Sum aggregate over it `CLOG-E2617`; signature codes `CLOG-E2644..E2648`, duplicate `CLOG-E2649` |
| `sum_input_asset_at_script/4` | `pred sum_input_asset_at_script(script_hash::in, currency_symbol::in, token_name::in, integer::out) is det.` | as `sum_output_asset_at_script` | `integer` total | computed over `tx_input_value_at_script`, otherwise as above | `CLOG-E2657` (missing enumeration) and codes `CLOG-E2651..E2655`, duplicate `CLOG-E2656` |

**Design constraint compliance.**

- *Identity from the transaction context only, never a literal, never a
  label hash (FAM-2).* `own_script_hash/1` has no literal surface: its row
  materializes only from the context fixture, and a source fact/rule
  attempting to define it (or any reserved relation) is rejected
  (`CLOG-E2508`, tested). The at-script probes likewise take the credential
  as an In *key* — the policy states the join; the value comes from the
  context.
- *Credential equality against a datum-declared credential.* The checked
  surface's join is `own_script_hash(Own), role_script(Own)` where
  `role_script("…56 hex…").` is a ground fact over a user-declared
  `(script_hash::in)` relation (the datum-declared credential constant
  spelling), or the quoted constant used directly as the ground In key of
  an at-script probe. Equality is bytewise: rows and literals canonicalize
  to the same decoded payload, so an uppercase-hex spelling joins a
  lowercase fixture (tested). A `script_hash` value never unifies with a
  `payment_key_hash` value — the variable type law rejects the
  cross-credential use (`CLOG-E2004`, tested).
- *Mode note (why the script column is `in`).* The checked surface requires
  Out arguments to be fresh variables (`CLOG-E2009`,
  `checked.ml` check_positive_outputs), so a reused variable at an Out
  column cannot express the own-join. The at-script probes therefore key
  the script column `in` — which is the "outputs at MY script" query shape
  the WO names — and the Out columns (assets/quantities) enumerate.
- *Bounds (CLG-13).* Every enumeration is bounded by the relation's finite
  bound entry (supplied per predicate, validated at
  `Planner.validate_bounds` and re-checked at materialization by
  `validate_raw_bound`); the summed relations are det computed lookups, not
  enumerations. No aggregate beyond `count/2`/`sum/3` was introduced
  (CLG-11 unchanged); the summed relations are det relations with a fixed
  computed lowering, and aggregates over them stay rejected (`CLOG-E2617`).

## 3. Test evidence

New suite `test/cardalog/test_own_script_identity.ml` — 24 cases, all green:

```
$ DUNE_CACHE=enabled direnv exec . dune exec test/cardalog/test_own_script_identity.exe
Ran: 24 tests in: 0.15 seconds.
OK
```

- Check-positive (a): all seven relations declared on minimal module files
  and admitted by `Cardano_relations.analyze_source`.
- Semantic (b) on concrete cases through `Reference_executor`:
  `own_script_hash` binds the context credential with `External_typed`
  provenance; the datum-declared join `claim(Own) :-
  own_script_hash(Own), role_script(Own)` yields exactly the own payload;
  a mismatched datum credential yields zero rows (fail-closed, no error);
  the uppercase-hex spelling joins the lowercase fixture (bytewise, not
  textual); the outputs-at-own-script probe enumerates only the own
  script's asset rows (7 and 2, excluding the other script's 9); the
  quoted-credential ground query selects only the own row; the lovelace
  view shares the at-script ledger fixture (keyed and context-keyed);
  `tx_output_at_script`/`tx_input_value_at_script` keyed enumeration and
  mirrors; `sum_output_asset_at_script` 2+5=7 with the other script's 9
  excluded, the `computed-sum-proof
  relation=sum_output_asset_at_script enumeration=tx_output_value_at_script`
  line in `E.explain`, and the absent-asset zero total;
  `sum_input_asset_at_script` mirror; declared-but-absent context identity
  fails closed; source-defined reserved identity rejected.
- Located diagnostics (c), every pinned span asserted via OUnit
  expected/actual equality: `own_script_hash` signature codes
  `CLOG-E2590`@2:6 (arity), `CLOG-E2591`@2:22 (type), `CLOG-E2592`@2:35
  (mode), `CLOG-E2593`@2:43 (determinism), `CLOG-E2594`@2:51 (bag);
  at-script codes `CLOG-E2620`@2:6 (arity), `CLOG-E2622`@2:39 (script-key
  mode), `CLOG-E2629`@2:69 (lovelace determinism), `CLOG-E2634`@2:45
  (output-value script-key mode), `CLOG-E2638`@2:6 (input arity);
  sum-without-enumeration `CLOG-E2650`@2:1 and `CLOG-E2657`@2:1; fixture
  without declaration `CLOG-E2596`@1:1 and `CLOG-E2512`@1:1; malformed
  fixture payload `CLOG-E2513` (own + at-script party); quoted-literal
  width `CLOG-E2013`@4:13; cross-credential variable `CLOG-E2004`;
  unground script key `CLOG-E2301`@4:32; reserved definition in source
  `CLOG-E2508`@2:1; Count over a computed at-script relation `CLOG-E2617`
  at execution.

Whole-directory and whole-tree runs (all serialized, shared dune cache):

```
$ DUNE_CACHE=enabled direnv exec . dune build -j 1      # exit 0
$ DUNE_CACHE=enabled direnv exec . dune runtest test/cardalog -j 1   # exit 0, zero FAILED lines
$ DUNE_CACHE=enabled direnv exec . dune test -j 1       # see below
```

`test/cardalog` is fully green at the lane HEAD (52 suite executions,
zero failures — including `test_value_relations`, `test_cardano_relations`,
`test_reference_executor`, `test_ox_h11_installed_client` with the
re-pinned digest, `test_bounded_auth`, the FC01/FC03/FC05 lives). The
full-tree result is
recorded in §6/§8 (five pre-existing out-of-ACL failures, demonstrated at
the branch base).

## 4. Fixture pin check

Before (recorded at lane start; `shasum -a 256`):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  test/family/locked_fc01/family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  test/family/locked_fc01/family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  test/family/locked_fc01/family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  test/family/locked_fc01/family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  test/family/locked_fc01/family_vesting_claim.clog
```

Route exits (before):

```
cabol parse    -> exit 1 (CABOL-SYNTAX-ERROR at 10:36, "Unknown keyword '0'")
pascard parse  -> exit 1 (PASC-E2001 at 2:5)
adabasic parse -> exit 1 (ABAS-E2101 at 2:1)
karda check    -> exit 1 (unexpected character at 1:1)
cardalog check -> exit 1 (CLOG-LC2-E-PARSE: …1:33-1:33: invalid character '[')
```

After (recomputed at the finished tree, lane HEAD; byte-identical to the
before record):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  test/family/locked_fc01/family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  test/family/locked_fc01/family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  test/family/locked_fc01/family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  test/family/locked_fc01/family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  test/family/locked_fc01/family_vesting_claim.clog
```

Route exits (after): cabol parse → 1 (CABOL-SYNTAX-ERROR at 10:36), pascard
parse → 1 (PASC-E2001 at 2:5), adabasic parse → 1 (ABAS-E2101 at 2:1),
karda check → 1 (unexpected character at 1:1), cardalog check → 1
(`CLOG-LC2-E-PARSE: …1:33-1:33: invalid character '['`) — all five
identical to the baseline. The locked fixture still rejects exactly as at
the campaign baseline (this lane is not the route-landing lane).

## 5. GAP-class retirement claim

- Census class **`credential-identity-equality`** (cardalog 74 limitation
  bullets at stage 0; family total 391): **narrowed, not retired.** The
  lane ships the vocabulary the class names: the own credential read
  (`own_script_hash/1`), bytewise credential equality (the `script_hash`
  nominal + quoted typed constants + the In-key join), and the
  script-party mirrors of every pubkey-keyed value probe (four enumerated
  probes + two computed sums — "any predicate that already exists
  pubkey-keyed"). What remains open for full retirement: (a) the *route*
  that lowers these relations to residual UPLC on the public CLI (the
  relations check and execute in the reference model today; residual
  lowering for general checked programs remains the module's recorded
  `Deferred`, the same boundary V-L recorded); (b) resolvable datum-schema
  products (the D-S lane), which turn "datum-declared credential constant
  fact" into "field of an imported datum module".
- This unblocks V-L's recorded finding 1 ("once own-identity lands,
  `script` can be added as a Party value"): the script party now exists as
  `script_hash` with its own relation family, so a corpus unit's
  LIMITATIONS.md can record own-script/credential checks as
  *pending-route* with the sanctioned spellings above instead of "no
  own-identity form exists". It also unblocks the
  role-token/multisig-auth LIMITATIONS-bullet shape for cardalog
  (census `role-token-multisig-auth`: 9 cardalog bullets) at the same
  pending-route status.
- The LIMITATIONS-bullet shape unblocked, per the report contract: "value
  reads on own-script outputs" (the outputs-at-own-script variants of the
  V-lane probes) and "credential equality against a datum-declared
  credential" (role-token / "is this output at MY script" policies).

## 6. Uncertainties / findings

1. **Full-tree `dune test -j 1` at the lane HEAD**: exit 1 from five
   suites, all demonstrated pre-existing at the clean branch base (§8).
   `test/cardalog` and the tree-wide serialized build are green at HEAD.
2. **The mode of the script party is a design decision, recorded.** The WO
   fixes semantics, spellings "to fit the register". The register's Out
   freshness law (`CLOG-E2009`) makes a script-column-Out enumeration
   unable to state the own-join; `in` is both the legal and the
   policy-shaped choice. Alternative rejected: an Out-keyed pure mirror
   (enumerates all scripts' outputs, cannot join) — weaker for the
   mission; and a pre-filtered `tx_output_*_at_own_script` with no
   credential column — hides the equality the lane exists to express.
3. **Fixture canonicalization asymmetry (pre-existing, noted).** Script
   party fixtures canonicalize to decoded bytes so quoted-literal joins
   are bytewise; the V-L `payment_key_hash` party columns keep the
   pre-existing raw-string contract (`value_for`), so a quoted pkh literal
   joins a pkh fixture row only textually. Aligning pkh would touch V-L's
   shipped tables and tests — outside this lane's minimal surface; noted
   for the controller.
4. **API-pin digests recomputed, not weakened.** The OX-H11
   installed-client test pins `cardano_relations.mli`'s installed digest;
   the lane extends that interface, so the digest was recomputed through
   the test's own pipeline (`dune build @install`, `Digest.string` of the
   installed file). `checked.mli` is verified unchanged by digest equality
   in the same run (the `script_hash` nominal only extends body-level
   dispatch in already-exported functions). `reference_runtime.ml` gained
   match arms only (no new exported values), so its inferred-interface
   digest is unchanged and passed unmodified. Assertion strength is
   identical (digest equality); no existing test assertion was modified
   anywhere.
5. **Diagnostic codes.** The lane's codes (`CLOG-E2590..E2596`,
   `CLOG-E2620..E2657` blocks) were verified unused repo-wide before
   assignment; `CLOG-E2650`/`CLOG-E2657` are the at-script
   sum-requires-enumeration guards mirroring V-L's `CLOG-E2586/E2587`.
6. **No codegen impact.** The relations are reference-model semantics with
   no public-CLI lowering change (the module's residual lowering stays
   `Deferred`), so per COMMON-LAWS the `make test-golden-uplc` /
   `make compile-examples` gates are not triggered by this lane (WO-I-L
   flags no codegen impact); the full test run includes the golden/CLI
   suites unchanged.
7. **Design alternatives rejected:** (a) exposing own identity through the
   narrowing surface (`script(Ctx, …)` paths) — that surface is the
   pre-lock exemplar line, not the checked imported-relation registry the
   WO names (CLG-06/CLG-12); (b) a `credential` compound constructor
   (`script_hash('…')` as a `pkh/1`-style wrapper) — compound term typing
   is deferred (`CLOG-E2008`) on this route; the quoted typed literal is
   the sanctioned constant spelling (the LD-D4 pattern's pre-lock-route
   form); (c) validating ScriptInfo directly from a live ScriptContext —
   the registry's fixture tables ARE the context model; live decoding is
   the module's recorded `script_context_data_decoding: Deferred`.

## 7. REGISTER PROPOSAL

Amendment to the **CLG-15** gap table in
`lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
plus a new sanctioned rule **CLG-20** (numbering continues CLG-19;
controller applies — this lane does not edit register files):

> **CLG-15 amendment (I-L, 2026-10-03) — own-script identity row closed.**
> The "self-identity" expressibility gap is closed at the checked relation
> level: the imported `cardano_plutus_v3` set now carries
> `own_script_hash/1` and the script-party at-script relations. Status:
> checked and reference-executed; **not yet lowered by a public CLI route**
> — artifacts using them are `accepted-pending-route` (A6).

> **CLG-20 — Own-script identity and credential equality (checked
> relations, pending-route).** The running validator's own Plutus V3
> script credential is a typed value, never a literal and never a label
> hash: `pred own_script_hash(script_hash::out) is semidet.` binds it from
> the transaction context. `script_hash` quoted literals are exactly 56
> hex (28 bytes) and decode to the payload, so a datum-declared credential
> (a ground fact over a user-declared `(script_hash::in)` relation, or the
> literal itself as a ground In key) joins a context-derived credential
> bytewise by value — uppercase and lowercase hex spellings are the same
> credential. "Outputs at MY script" are the script-party probes
> `tx_output_at_script(S, A)`, `tx_output_lovelace_at_script(S, A)`,
> `tx_output_value_at_script(S, Cs, Tn, Q)`, `tx_input_value_at_script/4`
> (nondet; `S` is the ground credential key), and the summed det views
> `sum_output_asset_at_script(S, Cs, Tn, Total)` /
> `sum_input_asset_at_script/4` (absent assets total zero). Declared
> signatures are exact (CLOG-E2590..E2594, E2620..E2657); an In credential
> nothing bound is a located scheduling error (CLOG-E2301); a `script_hash`
> never equals a `payment_key_hash` (CLOG-E2004).

Minimal DO example (`.clog`, pre-lock checkable module shape):

```prolog
pred tx_signatory(payment_key_hash::out) is nondet.
pred own_script_hash(script_hash::out) is semidet.
pred tx_output_value_at_script(script_hash::in, currency_symbol::out, token_name::out, integer::out) is nondet.
pred role_script(script_hash::in) is semidet.
role_script("aa11…(56 hex)").            % datum-declared credential constant
claim(Own, Q) :- own_script_hash(Own), role_script(Own),
                 tx_output_value_at_script(Own, Cs, Tn, Q), Q >= 1.
```

DON'T counter-examples:

```prolog
% DON'T: invent the identity as a literal or a label-derived hash (FAM-2).
own_script_hash("aa11…").                          % source fact over a reserved relation — CLOG-E2508
% DON'T: enumerate where you mean to join (Out columns need fresh variables).
at_mine(A) :- tx_output_at_script(Own, A).         % Own unbound In key — CLOG-E2301
% DON'T: span one variable across credential types.
bad(X) :- own_script_hash(X), tx_signatory(X).     % script_hash ≠ payment_key_hash — CLOG-E2004
% DON'T: a wrongly-widthed credential literal.
role_script("aa11").                               % 2 bytes, not 28 — CLOG-E2013
```

## 8. Full-tree run record and after-pin

Final verification runs at the committed lane HEAD (all serialized, shared
dune cache):

```
$ DUNE_CACHE=enabled direnv exec . dune build -j 1     # exit 0
$ DUNE_CACHE=enabled direnv exec . dune exec test/cardalog/test_own_script_identity.exe
Ran: 24 tests in: 0.15 seconds.
OK
$ DUNE_CACHE=enabled direnv exec . dune runtest test/cardalog -j 1   # exit 0; zero FAILED lines
$ DUNE_CACHE=enabled direnv exec . dune exec test/cardalog/test_ox_h11_installed_client.exe
Ran: 2 tests in: 5.75 seconds.
OK
$ DUNE_CACHE=enabled direnv exec . dune test -j 1      # exit 1 — five suites, all pre-existing
```

**Full-tree `dune test -j 1` is red at HEAD — and identically red at the
pristine branch base `ac04a625e`; the failures are pre-existing and outside
the lane's ACL.** The five failing suites live in `test/backend`,
`test/pascard`, and the Blaster tree. Dependency check: `test/backend`
suites link `cabol.backend cabol.cps cabol.uplc cabol.common
cabol.parser` (no `cabol.cardalog`); `test/blaster_theorem_keywords` links
`cabol_parser cabol.blaster`; the pascard suites link the pascard package.
Demonstrated on a clean detached checkout of the branch base `ac04a625e`
(serialized base build, `DUNE_CACHE=enabled … -j 1`), running the same
five executables with `OUNIT_RUNNER=sequential`:

| Suite | Lane HEAD | Base `ac04a625e` (clean) |
|---|---|---|
| `test/backend/test_constant_provenance` | FAILED (2 failures / 10) | FAILED (4 errors / 10) |
| `test/backend/test_cps_producer_seams` | FAILED (6 errors / 18) | FAILED (11 errors / 18) |
| `test/pascard/test_threshold_v2` | FAILED (1 failure / 19) | FAILED (4 failures / 19) |
| `test/pascard/test_flagship_envelope` | FAILED (1 failure / 16) | FAILED (1 failure / 16) |
| `test/blaster_theorem_keywords` | FAILED (1 failure / 7) | FAILED (1 failure / 7) |

Failure counts vary between runs of these suites without any code change
(2 vs 4, 6 vs 11, 1 vs 4 — the same variance V-L recorded at its W1 base,
where this identical failing set was first documented), so per the
scheduling law they are recorded as pre-existing and environment-sensitive,
not chased inside this lane. `test/cardalog` — the lane's ACL — is fully
green at HEAD, and the prescribed `dune build -j 1` is green tree-wide.
