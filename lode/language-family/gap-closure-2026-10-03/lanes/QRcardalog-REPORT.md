# QR-cardalog REPORT — route landing: the base `check` route accepts the locked FC01 surface

Lane: **QR-cardalog** · Worktree `../cabol-qr-cardalog-gap01` · Branch
`family/qr-cardalog-gap01` (base = W2-final HEAD `b85d08649`) · Work order
`work-orders/WO-QR-cardalog.md` (read from the controller repo) · Common laws
`work-orders/COMMON-LAWS.md` (the WO's SUCCESS CRITERION — route behavior
changes by design — governs scope here; the additive law held for program
bytes and corpus behavior).

> **Round-2 revision (2026-10-04, review fixes).** The original report
> claimed "no new failing signature". That claim was **false under
> forced/cold execution**: at the round-1 head the forced cardalog suite
> fails `ox-h11-installed-client:1:exact public API delta` (review F1,
> BLOCKING — masked by the warm dune cache in this worktree). Round 2 pins
> the approved `Locked_surface` public API (F1), refuses bare-Atom script
> purposes located (F2/MINOR-1), records the recursion-sentinel note
> (MINOR-2), and re-runs every gate against the fixed tree. The wrong
> claims in §2/§3/§6 are corrected in place; §3 now carries the forced-run
> evidence.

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
| `test/cardalog/test_locked_route.ml` + dune stanza | new — 35 value-level tests (36 from round 2: bare-atom purpose refusal) |
| `test/cardalog/test_ox_h11_installed_client.ml` | round-2 (F1) — pins the approved `Locked_surface` public API (CMI inventory, `locked_surface.mli` digest, facade alias, tooling/syntax Q-R addition strips) |

Commits (this branch):

1. `d38c8ad8f` — gap-closure(qr): cardalog check route accepts the locked FC01 surface
2. `f836bd631` — gap-closure(qr): locked-route value-level tests (35 cases)
3. `4c62aa5a3` — gap-closure(qr): de-collide token_kind constructor names with comparison_operator
4. `76f6bab12` — gap-closure(qr): pin the approved Locked_surface public API in the ox-h11 installed client (review F1, round 2)
5. `7853be72f` — gap-closure(qr): refuse bare-Atom script purposes, located (review F2/MINOR-1, round 2)
6. (this commit) — report corrections against the fixed tree (review F1/F2/MINOR-2, round 2)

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
| negation, `count`/`sum`, `mul`/`div`/`mod`, `<`, `+` expressions, non-spending purpose constructors (`minting_script`, …) **and bare-atom purposes (`minting`; round-2 fix)** | — | **still rejected, located** (pending-route classes, recorded in §6) | — | `CLOG-LC2-E-PARSE` envelopes naming the register rule; bare-atom purposes are located `CLOG-E3007` at the atom |

Route behavior outside the locked gate is unchanged: narrowing programs
keep `CLOG-SC-NARROW-ROUTE` (final), bounded-auth keeps its shape checks,
typed programs keep checked/planner diagnostics, and every pre-lock
parse failure remains a rejection (new tokens were lexical refusals
before; the pre-lock readers do not consume them, so such sources still
reject — now at parse with a located message).

## 3. Test evidence

Serialized, shared dune cache, `-j 1` throughout.

**Round-1 claim, corrected.** The original §3 asserted "**no new failing
signature**" from a warm incremental run. That claim does not survive
forced/cold execution — which is what the merge gate must assume (COMMON-LAWS
scheduling law): at the round-1 head (reproduced by the round-2 worker before
touching anything),

```
DUNE_CACHE=enabled direnv exec . dune test -j 1 --force test/cardalog/
  → exit 1, sole failure:
  ox-h11-installed-client:1:exact public API delta …
  "complete public CardaLog CMI inventory not equal"
```

(review F1, BLOCKING — a genuinely new failing signature this lane
introduced: `src/cardalog/dune` registers `locked_surface` as a public
module, so `cabol_cardalog__Locked_surface.cmi` joins the installed
inventory, which the pinned `baseline_public_cmis` did not list; the
reviewer's base control at `b85d08649` had the same suite exit 0). Two
further deltas were masked behind that raising assertion and are pinned by
the same fix commit: `locked_surface.mli` joins the installed interface
inventory, and the lane's approved Q-R additions to `cardalog_tooling.mli` /
`syntax.mli` are now stripped exactly before comparing the unchanged pre-Q-R
baseline digests (commit `76f6bab12`, R-L precedent for
`Constr_redeemer_head`).

Round-2 evidence (every command run at the fixed head in this round):

- **Build**: `DUNE_CACHE=enabled direnv exec . dune build -j 1` → **exit 0**.
- **Install tree**: `DUNE_CACHE=enabled direnv exec . dune build @install -j 1` →
  **exit 0**; the rebuilt `test_ox_h11_installed_client.exe` run directly
  against it: `Ran: 2 tests in: 3.75 seconds. OK`, exit 0.
- **Language suite, forced (the ruling's gate)**:
  `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force test/cardalog/` →
  **exit 0**, zero `FAILED`/`Error` lines; 57 per-runner blocks, all `OK` —
  including `ox-h11-installed-client` (`Ran: 2 tests in: 86.89 seconds. OK`)
  and the locked-route suite (`Ran: 36 tests in: 0.87 seconds. OK`).
- **New suite** (`dune exec test/cardalog/test_locked_route.exe`):
  `Ran: 36 tests … OK` — fixture exit 0 through the library API **and the
  real CLI**; per-form acceptance programs; 20 located-diagnostic tests with
  exact codes and spans (new in round 2: `CLOG-E3007` at 8:41 for
  `claim(script_context(TxInfo, _Redeemer, minting))`); manifest field
  asserts; all other commands refuse `CLOG-LOCKED-ROUTE` at `1:1`;
  FC00–FC07 regression; bounded-auth green-route regression.
- **Ruling probe (real CLI)**: `cardalog check` on a minimal module whose
  head is `claim(script_context(T, R, minting))` (the ruling's exact
  example) → exit **1** with
  `CLOG-E3007: /tmp/qr2_probe.clog:7:28-7:35: bare atom `minting` is not an
  attested script purpose: the locked purpose is
  `spending_script(_TxOutRef, just(datum))` or a named ignore (CLG-15 …)`.
- **Full tree (failure-set check)**:
  `DUNE_CACHE=enabled direnv exec . dune test -j 1` → exit 1 with 12 failing
  signatures — `constant provenance:6`, `constant provenance:7`,
  `CPS producer seams:0/1/10/11/12/13`, `flagship-envelope:5`,
  `pascard-pc03-installed-api:0`, `test_blaster_theorem_keywords:2`,
  `threshold-v2:15` — every one a member of the recorded 13-signature base
  set (`base-test-failures.txt`); the variable base member
  `a4g-fc05-residual:12` did not fail in this particular run (the documented
  per-run variance). **No new failing signature** now holds under this run,
  and no suite in this lane's ACL (`test/cardalog`) fails anywhere — green
  under `--force` above.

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

Round-2 re-check at the fixed head (direct CLI runs, serialized): digests
byte-identical to the table above; route exits unchanged — cabol 1 at
`10:36`, pascard 1 `PASC-E2001 …2:5`, adabasic 1 `ABAS-E2101 …2:1`, karda 1
`unexpected character …1:1`, cardalog check **0** with the
`cardalog.locked.manifest.v1` manifest.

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

Round-2 re-run at the fixed head (after the bare-atom purpose refusal):
`sweep: 154 rows  HOLD 20  IMPROVE 134  REGRESS 0` — **unchanged** (the
corpus contains zero bare-atom purposes; the reviewer's scan found none
across the 223 `script_context(` occurrences, and no row flips).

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
7. **Full-suite failures and the F1 cache mask (round-2 correction)**:
   this item originally claimed "no new signature" from a warm full-tree
   run. Under forced/cold execution the ox-h11 installed-API inventory
   suite failed (review F1, BLOCKING) — a genuinely new failing signature
   introduced by registering `locked_surface` public with the author's
   warm run masking it (the reviewer reproduced the warm pass twice, so
   this reads as an honest measurement of a warm run, not concealment —
   but the claim was false as written and is hereby corrected). Fixed in
   `76f6bab12`; §3 records the forced green run and the failure-set check.
   The pre-existing base set (`base-test-failures.txt`, 13 signatures
   across six suites) remains the only full-tree failure set.
8. **Bare-Atom script purposes (round-2 fix, review F2/MINOR-1)**:
   `purpose_walk` originally accepted any bare atom as `script_context`'s
   third field — `claim(script_context(T, R, minting))` checked clean —
   beyond the WO's per-form mandate and contradicting §2. Fixed: a bare
   atom in the purpose position is now a located `CLOG-E3007` (the purpose
   is `spending_script(_TxOutRef, just(datum))`, `_`, or a named ignore);
   tested at 8:41 and probed through the real CLI (§3). The reviewer's
   corpus scan found zero bare-atom purposes in the 223 `script_context(`
   occurrences, and the sweep is unchanged (§5).
9. **Bare/quoted atoms as relation and fact arguments (kept, disclosed —
   review F2, second bullet)**: `check_arguments` (`locked_surface.ml`,
   the `| Atom _ -> Ok ()` branch) and `check_facts` (`| (Atom _, Some _)
   -> Ok ()`) accept a bare or quoted atom argument without type pinning —
   the 56-hex check runs only on `String_literal`s and `pkh('…')`, so
   `tx_signer(TxInfo, someatom)` still checks clean (re-probed at the fixed
   head, exit 0) where the register's constant spellings are integers,
   strings, and `pkh('…')`. The round-2 ruling scopes MINOR-1 to the
   purpose position (fixed); per the reviewer's stated alternative this
   behavior is kept and disclosed here rather than type-pinned — a
   corpus-wide pin would be a semantic change beyond this round, and a
   register row pinning argument constants is proposed in §7.
10. **Recursion diagnostic sentinel (review F3 — recorded, no code change,
    per the round-2 ruling)**: `check_no_recursion` creates `CLOG-E3016` at
    a synthetic `point_span … 1 1` sentinel and re-attributes it while
    unwinding by keying on `error.span.start_pos.line = 1`; a genuine
    user-relation call site on line 1 of a compact module could be
    re-attributed (wrong span/relation). The located behavior is correct
    and tested for realistic layouts (`test_locked_route.ml` "recursion
    refused" pins `CLOG-E3016`); replacing the line-1 heuristic with an
    explicit sentinel marker is the robustness follow-up if the route is
    revisited.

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
expression arithmetic (`a + b`), `<`, or non-spending purposes — compound
constructors (`minting_script(…)`) or bare atoms (`minting`, `certifying`,
…; both are located `CLOG-E3007` on the purpose position) — to check; each
is still a located refusal on this route (pending-route, CLG-15), most
notably the CLG-16 `< t` strict-upper mirror, which 11 corpus rows
(Marlowe family, CU-204) currently cannot spell through the route because
the typed route's `<` contract is pinned by an existing test — routing `<`
is a queued controller decision, not a lane omission. DON'T (yet) rely on
bare or quoted atoms as relation arguments: they are currently accepted
unpinned on the check route (round-2 disclosure, report §6.9); a follow-up
register row should pin argument constants (integers, strings,
`pkh('…')`).
````

— QR-cardalog lane worker (GLM-5.3-Flash), 2026-10-04.
