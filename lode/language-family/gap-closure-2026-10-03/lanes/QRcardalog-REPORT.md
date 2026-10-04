# QR-cardalog REPORT — route landing: the base `check` route accepts the locked FC01 surface

Lane: **QR-cardalog** · Worktree `../cabol-qr-cardalog-gap01` · Branch
`family/qr-cardalog-gap01` (base = W2-final HEAD `b85d08649`) · Work order
`work-orders/WO-QR-cardalog.md` (read from the controller repo) · Common laws
`work-orders/COMMON-LAWS.md` (the WO's SUCCESS CRITERION — route behavior
changes by design — governs scope here; the additive law held for program
bytes and corpus behavior).

## 1. Summary

`cardalog check FILE` now accepts the locked FC01 module surface. The
byte-locked fixture `test/family/locked_fc01/family_vesting_claim.clog`
checks with **exit 0** at the lane head, its bytes unchanged
(sha256 `a806be07…e22ff5`, identical before/after), producing a
`cardalog.locked.manifest.v1` manifest (module, exports, imports, entry,
traversal bounds, clause counts, A6 lowering posture). Every other command
(`compile`, `plan`, `format`, `eval`, `cost`, `map`, `explain`) refuses
locked modules with a final, located `CLOG-LOCKED-ROUTE` boundary — lowering
stays **accepted-pending-route (A6)**.

Dispatch is **per-form additive by construction**: the locked route fires
only when the file's first statement is the locked `:- module(` directive —
a spelling no pre-lock program could lex ("invalid character `'['`" at
1:33 was the HARNESS baseline). `has_module_skeleton` is the gate; every
program that checked before takes exactly its old route.

Accepted locked-surface forms (grounded in the fixture bytes, style-guide
register `sections/cardalog.md` CLG-01..CLG-20 incl. W1/W2 amendments, and
the corpus artifacts):

- module skeleton: `:- module(name, [ind/arity, …]).` (first statement,
  exactly one), `:- use_module(cardano_plutus_v3).` + optional datum/params
  modules, `:- plutus(v3).`, `:- export_validator(name/1).` (indicator must
  be in the export list), `:- traversal_bound(rel/arity, signatories_of(k)).`
  (LD-D2: unknown/duplicate/contradictory/unused bounds are located errors).
- LD-D3 declaration directives (CLG-12): `:- predicate/1`, `:- argument/4`,
  `:- determinism/2` — completeness enforced (one `argument` per position +
  exactly one `determinism`); reserved and imported names not re-declarable.
- schema-checked nested compound clause heads (CLG-04): `script_context`
  0/3, `spending_script` 1/2, `just` 0/1, `nothing`, per-contract datum
  constructors with **by-use field typing** across clauses (the datum module
  is an imported name, not yet a resolvable product — CLG-15 row), named
  `_Redeemer`-style ignores (LD-D1), and the purpose-agnostic
  `_ScriptInfo` head (CU-111 pattern).
- imported `cardano_plutus_v3` relations: the fixture's `tx_signer/2`,
  `tx_validity_start/2`, `tx_validity_end/2` (T-L locked spellings),
  `tx_validity_strict_after/1`, `tx_redeemer_constr/1` (CLG-08 tag
  dispatch), the V-L value relations, I-L own-script identity relations,
  and the D-L output-datum reads — exact signatures from the register
  amendments.
- bodies: comma conjunction, `:-` clauses, user facts (ground) and helper
  clauses with **mode-flow grounding** (In positions must be bound at the
  call; comparisons only after both operands bind — CLG-07), strict
  `From > t` (CLG-16), `pkh('…')` 56-hex constants (CLG-10/LD-D4),
  hex-length checks for `payment_key_hash`/`currency_symbol`/`script_hash`
  (56) and `token_name` (0–64 even), and the **CLG-17(b) no-clause
  reject-all entry posture** (CU-010/CU-104/CU-113 precedents). Unrestricted
  recursion among user relations is a located refusal (CLG-15).

Files touched (ACL `src/cardalog/`, `test/cardalog/`, + the report):

| File | Change |
|---|---|
| `src/cardalog/locked_surface.ml` / `.mli` | new — the locked reader (token parser, checker, manifest) |
| `src/cardalog/syntax.ml` / `.mli` | additive lexer tokens `[ ] / >` + single-quoted atoms; `lex_tokens` + `point_span` exports; token_kind exported with `Greater_equal_token`/`Less_equal_token` names (de-collided from `comparison_operator`) |
| `src/cardalog/cardalog_tooling.ml` / `.mli` | locked gate in `prepare_bounded_auth_structured`; `check_route_structured` (check command's base route) |
| `src/cardalog/cardalog_main.ml` | `check` dispatches through `check_route_structured`; all other commands unchanged (they now meet the located locked-route refusal) |
| `src/cardalog/dune` | `locked_surface` module registered |
| `test/cardalog/test_locked_route.ml` + dune stanza | new — 35 value-level tests |

Commits (this branch):

1. `d38c8ad8f` — gap-closure(qr): cardalog check route accepts the locked FC01 surface
2. `f836bd631` — gap-closure(qr): locked-route value-level tests (35 cases)
3. `4c62aa5a3` — gap-closure(qr): de-collide token_kind constructor names with comparison_operator

## 2. Semantics table

| Form (surface spelling) | Arguments / signature | Check outcome | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|
| `:- module(name, [exports]).` | lowercase snake name; indicator list | accepted when first statement, exactly once, exports distinct | none — route-landing metadata in the manifest | `CLOG-E3000`/`CLOG-E3001` located |
| `:- use_module(m).` | module atom | `cardano_plutus_v3` required exactly once; other modules distinct | none — selects the imported relation environment | `CLOG-E3002` |
| `:- plutus(v3).` | atom `v3` | required exactly once | none | `CLOG-E3003` |
| `:- export_validator(p/1).` | indicator, arity 1, ∈ exports | exactly one | resolves the entry; entry clauses schema-walked | `CLOG-E3004` |
| `:- traversal_bound(r/a, signatories_of(k)).` | relation + bound term | known relation, `1 ≤ k ≤ arity`, used somewhere, no duplicates | none — recorded in the manifest | `CLOG-E3005` |
| `:- predicate/argument/determinism` | LD-D3 signature | complete signatures; reserved/imported names refused | supplies exact modes/determinism for body checking | `CLOG-E3006` |
| `claim(script_context(T, _R, spending_script(ref, just(d(…)))))` | context 0/3, Spending 1/2, Just 0/1 | schema-checked; datum fields typed by use | none — the head binds the context path variables (lowering stays A6) | `CLOG-E3007` |
| `tx_signer(TxInfo, Key)` | `tx_info::in, payment_key_hash::out`, nondet | mode-flow checked (In ground; Out fresh→bind, bound→filter) | pending-route (A6) | `CLOG-E3009`/`E3010`/`E3017` |
| `tx_validity_start(TxInfo, From)`, `tx_validity_end/2` | `tx_info::in, integer::out`, semidet | same | pending-route (A6) | same |
| `tx_redeemer_constr(Tag)` | `integer::out`, semidet | tag dispatch binding | pending-route (A6) | same |
| `From >= Deadline`, `From > t` (CLG-16), `E <= t` | ground integers only | grounding enforced before every comparison | pending-route (A6) | `CLOG-E3009` (unbound), `E3010` (non-integer) |
| `pkh('…56 hex…')` | typed constant | 56-hex enforced (also as datum-field pin) | pending-route (A6) | `CLOG-E3011` |
| facts `r(literals…)` | ground; typed vs declaration/pinned schema | ground + literal type checks after all clauses walk | pending-route (A6) | `CLOG-E3011`/`E3010` |
| CLG-17(b) reject-all entry (`export_validator` with no clause) | — | **accepted** (the sanctioned fail-closed posture; entry never succeeds = the rejection path, LD-D1) | none | — |
| negation, `count`/`sum`, `mul`/`div`/`mod`, `<`, `+` expressions, other purposes (`minting_script`, …) | — | **still rejected, located** (pending-route classes, recorded in §6) | — | `CLOG-LC2-E-PARSE` envelopes naming the register rule |

Route behavior outside the locked gate is unchanged: narrowing programs
keep `CLOG-SC-NARROW-ROUTE` (final), bounded-auth keeps its shape checks,
typed programs keep checked/planner diagnostics, and every pre-lock
parse failure remains a rejection (new tokens were lexical refusals
before; the pre-lock readers do not consume them, so such sources still
reject — now at parse with a located message).

## 3. Test evidence

Serialized, shared dune cache, `-j 1` throughout.

- **Build**: `DUNE_CACHE=enabled direnv exec . dune build -j 1` → **exit 0**.
- **Language suite**: `DUNE_CACHE=enabled direnv exec . dune runtest test/cardalog -j 1` → **exit 0**, 55/55 suites OK (includes the new suite below and every pre-existing cardalog suite untouched).
- **New suite** (`dune exec test/cardalog/test_locked_route.exe`): `Ran: 35 tests in: 1.17 seconds. OK` — fixture exit 0 through the library API **and the real CLI**; per-form acceptance programs; 19 located-diagnostic tests with exact codes and spans; manifest field asserts; all other commands refuse `CLOG-LOCKED-ROUTE` at `1:1`; FC00–FC07 regression; bounded-auth green-route regression.
- **Full tree**: `DUNE_CACHE=enabled direnv exec . dune test -j 1` at the lane head → exit 1 with the recorded base failure set, and nothing else. The failing suites, by case-count signature (suite — this run vs `base-test-failures.txt`): `test/backend/test_constant_provenance` (2 failures / 10 — base records 2/10 and 4/10 across runs), `test/backend/test_cps_producer_seams` (6 errors / 18 — base 6/18 and 11/18), `test/pascard/test_threshold_v2` (1/19 — base 1/19 and 4/19), `test/pascard/test_flagship_envelope` (1/16 — base 1/16), `test_blaster_theorem_keywords` (1/7 — base 1/7), `test/pascard/test_pc03_installed_api` (in the base set as `pascard-pc03-installed-api:0`). The per-run count variance is the documented environment sensitivity (COMMON-LAWS scheduling law; the same variance V-L recorded at its W1 base). All six suites live in `test/backend`, `test/pascard`, and the Blaster tree — outside this lane's ACL — and none links `cabol.cardalog`.
- **Failure-set check** vs `base-test-failures.txt`: **no new failing signature** — every failing suite in this run is a member of the recorded base set, and no suite in this lane's ACL (`test/cardalog`, 55 suites incl. the new locked-route suite) fails anywhere.

## 4. Fixture pin check

`shasum -a 256` before (recorded at lane start) and after (at the lane head):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Identical before/after (byte-frozen, untouched). Route exits at the lane head:

| Command | Exit | Diagnostic |
|---|---|---|
| `cabol parse …cabol` | 1 | `CABOL-SYNTAX-ERROR …10:36` (unchanged) |
| `pascard parse …pascard` | 1 | `PASC-E2001 …2:5` (unchanged) |
| `adabasic parse …abas` | 1 | `ABAS-E2101 …2:1` (unchanged) |
| `karda check …karda` | 1 | `unexpected character …1:1` (unchanged) |
| `cardalog check …clog` | **0** | manifest (the deliberate route flip; pre-landing it was 1 with `CLOG-LC2-E-PARSE …1:33 invalid character '['`) |

Pre-lock regression (recorded at base, re-verified at head, all identical):
15 FC00–FC07 canonical files exit 1 with their recorded codes
(`CLOG-E2001` ×3, `CLOG-SC-NARROW-ROUTE` ×3, `CLOG-LC2-E-SHAPE` ×9); the
typed bounded-auth fixture keeps checking exit 0.

## 5. Corpus evidence (read-only; route sweep)

`python3 scripts/test/family/route_sweep.py --langs cardalog` → **exit 0**:

```
sweep: 154 rows  HOLD 20  IMPROVE 134  REGRESS 0
  cardalog  HOLD  20  IMPROVE 134  REGRESS   0
```

All 154 corpus `.clog` rows are recorded `parse-rejected-route-prelock`;
**134 now check clean** (IMPROVE — the expected direction once route
landing ships), **0 regress**, and the 20 HOLD rows still reject with
located first-error classes:

| First-error class | Rows | Register status |
|---|---|---|
| `CLOG-LC2-E-PARSE` at `<` | 11 (Marlowe family, CU-204) | CLG-16 sanctions the `< t` mirror reading for `valid_before` helpers; **left pending-route here** because the typed route's `<`-is-invalid contract is pinned by `test_comparison_goal.ml:101` and `<` is not in this WO's per-form list (see §7 proposal) |
| `CLOG-LC2-E-PARSE` at `+` | 4 (CU-018/023/039/040) | expression arithmetic (`a + b` in comparison operands) is beyond M-L's goal-builtin `mul`/`div`/`mod` form — CLG-15/CBL-25 |
| `CLOG-LC2-E-PARSE` at `count`/`sum` | 3 (CU-032/040/144/214 family) | CLG-11 caveat + A6: aggregates attested only on the pre-lock typed route |
| `CLOG-E3009` | 2 (CU-136/CU-212) | the artifacts declare deployment relations `…::in` and call them with a fresh variable to *produce* the value — the LD-D3 unbound-In class the typed route refuses as `CLOG-E2301` |

These 20 are honest, located, fail-closed rejections — exactly the
signal the post-merge 618-row re-verification sweep will measure.

## 6. Uncertainties / findings

1. **Token-name de-collision (commit 3)**: exporting `Syntax.token_kind`
   made `Greater_equal`/`Less_equal` ambiguous with
   `comparison_operator`, breaking unqualified constructor uses in
   existing tests (`test_comparison_goal.ml:85`, `test_fc03_live.ml:222`).
   Fixed by renaming the two token_kind members to
   `Greater_equal_token`/`Less_equal_token` inside syntax.ml/mli only.
   No existing constructor name changed value; comparison_operator is
   untouched.
2. **CLG-17(b) acceptance**: an entry with zero clauses is accepted
   (reject-all posture, CU-010 header "export_validator declares the entry
   and NO clause is given"). The initial implementation rejected it
   (`CLOG-E3018`); the corpus sweep surfaced the posture and the check was
   corrected. Non-entry exports without clauses still reject.
3. **Declared-In-called-unbound (CU-136/CU-212)**: I kept the strict LD-D3
   reading (In positions consume ground values) rather than a Prolog-style
   "fresh In enumerates deployment facts" reading. The register supports
   strict (I-L: "an In credential nothing bound is a located scheduling
   error (CLOG-E2301)"). If the controller reads those two artifacts as
   sanctioned, the fix belongs to the artifacts (re-declare the deployment
   relations `::out`), not to the checker.
4. **`<` left unparsed**: adding `>` was register-mandated (CLG-16 DO,
   CU-041) and lexically safe (previously "invalid character"). `<` was
   NOT added because `test_comparison_goal.ml` pins the typed route's
   exact `<` diagnostic; routing `<` needs a controller ruling (see §7).
5. **Undeclared helper relations are accepted and typed by use** (classic
   Prolog reading). LD-D3 declarations are optional for helpers on the
   check route; when present they are enforced exactly (modes flow, In
   grounding). A stricter reading (require declarations) would have
   rejected additional corpus rows; noted for the register (§7).
6. **Datum schemas are by-use consistent, not externally validated**: the
   datum module import is checked for presence/uniqueness, and each datum
   constructor's field types are pinned by their checked uses across the
   file (conflicting uses are `CLOG-E3010`); there is still no resolvable
   `*_datum_v1` product for cardalog (CLG-15 row unchanged — D-S landed
   the cabol product, not a cardalog one).
7. **Pre-existing full-suite failures**: the base failure set
   (`base-test-failures.txt`, 13 signatures across six suites) is
   unaffected — this lane's diff is FE-only (`src/cardalog`,
   `test/cardalog`); `dune runtest test/cardalog -j 1` is fully green
   (55 suites), and the full-tree run's failing suites are exactly the
   recorded pre-existing ones (see §3) — no new signature.

## 7. REGISTER PROPOSAL

Verbatim-ready for
`lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
(controller applies; this lane does not edit register files).

````markdown
### CLG-21 — The base `check` route accepts the locked module surface (route landing, 2026-10-04)

**DO** author locked-form artifacts against the fixture skeleton and run
`cardalog check FILE`: the base route accepts the locked module surface —
`:- module/2` first, `:- use_module(cardano_plutus_v3).` (+ optional datum
module), `:- plutus(v3).`, `:- export_validator(name/1).`,
`:- traversal_bound(rel/arity, signatories_of(k)).` (LD-D2: unknown,
duplicate, contradictory, and unused bounds are located `CLOG-E3005`
errors), LD-D3 declaration directives, schema-checked nested compound heads
(`CLOG-E3007`), the imported `cardano_plutus_v3` relation set with
mode-flow grounding (`CLOG-E3009`), strict `From > t` (CLG-16),
`pkh('…')` constants, ground facts, and the CLG-17(b) no-clause
reject-all entry posture. Acceptance renders a
`cardalog.locked.manifest.v1` manifest; `compile` still refuses locked
modules (`CLOG-LOCKED-ROUTE`) — artifacts remain `accepted-pending-route`
(A6) for lowering. DO treat a datum constructor's field types as pinned by
their checked uses across the file; a conflicting use is a located
`CLOG-E3010`.

Minimal DO example (checks clean, exit 0):

```prolog
:- module(family_vesting_claim, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).

:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

claim(
    script_context(
        TxInfo,
        _Redeemer,
        spending_script(_TxOutRef,
                        just(vesting_datum(Beneficiary, Deadline)))
    )
) :-
    tx_signer(TxInfo, Beneficiary),
    tx_validity_start(TxInfo, From),
    From >= Deadline.
```

**DON'T** read this as lowering: `cardalog compile` on a locked module is a
final `CLOG-LOCKED-ROUTE` refusal (A6), so never claim a locked-form
artifact "compiled" until the lowering route lands. DON'T call a declared
`::in` deployment relation with a fresh variable to produce its value
(the CU-136/CU-212 class — `CLOG-E3009`; declare the producer `::out`,
LD-D3), and DON'T expect `not/1`, `count`/`sum`, `mul`/`div`/`mod`,
expression arithmetic (`a + b`), `<`, or non-spending purpose constructors
to check — each is still a located refusal on this route (pending-route,
CLG-15), most notably the CLG-16 `< t` strict-upper mirror, which 11
corpus rows (Marlowe family, CU-204) currently cannot spell through the
route because the typed route's `<` contract is pinned by an existing
test — routing `<` is a queued controller decision, not a lane omission.
````

— QR-cardalog lane worker (GLM-5.3-Flash), 2026-10-04.
