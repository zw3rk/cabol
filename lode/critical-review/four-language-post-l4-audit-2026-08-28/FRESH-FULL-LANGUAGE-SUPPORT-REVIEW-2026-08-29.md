# Fresh full language support review

**Date:** 2026-08-29
**Reviewer:** fresh read-only GPT-5.6-sol xhigh subagent
**Baseline:** `c9b22c4bb` (`master`)

## Fresh audit verdict

At `c9b22c4bb`, none of the four languages has general checked-source → UPLC support. The 2026-08-28 audit is directionally correct and unusually candid. Its main conclusion still holds.

The current ranking is:

1. AdaBasic has the strongest conventional language and checker.
2. CardaLog has the strongest semantic planner and reference model.
3. Karda has the strongest collection-oriented type model.
4. PasCard active v2 has the smallest current language surface.

All four full test targets passed:

- `timeout 1200 nix develop -c make test-pascard`
- `timeout 1200 nix develop -c make test-adabasic`
- `timeout 1200 nix develop -c make test-karda`
- `timeout 1200 nix develop -c make test-cardalog`

These green suites qualify many useful islands. They do not prove general language support.

No repository files were changed.

## Important additions to the previous audit

The older audit should remain the baseline, with these additions and corrections.

### 1. AdaBasic has a reproducible semantic miscompile

This source says unconditional reject:

```basic
CONTRACT SharedPaidTo
TARGET Cardano.PlutusV3
VALIDATOR Main SPENDING
REJECT "always reject"
END VALIDATOR
END CONTRACT
```

Public `adabasic compile` exits 0 and emits a 99,171-character paid-to residual.

The cause is contract-name dispatch with frozen policy operands:

- `src/adabasic/adabasic_canonical_cli.ml:337-433`
- `src/adabasic/adabasic_canonical_cli.ml:435-501`
- `src/adabasic/adabasic_canonical_cli.ml:515-549`

`examples/adabasic/shared_paid_to.abas:1-6` contains only `ACCEPT`, yet its name selects paid-to semantics. This is P0 correctness, not only documentation drift.

### 2. CardaLog can compile a program that its checker/planner rejects

The default compile route discards any bounded-auth error and tries the looser surface route:

- `src/cardalog/cardalog_tooling.ml:1336-1350`

The family route then ignores most typed-check errors:

- `src/cardalog/family_ports.ml:350-371`

Its custodian recognizer only requires one `custodian` fact, one rule, and a `tx_signatory` goal:

- `src/cardalog/family_ports.ml:277-280`

Retained exact probes show both failures:

- a positive recursive plus negated rule: `check` exits 1 with `CLOG-LC2-E-SHAPE`; `compile` exits 0 and writes UPLC/map;
- a negative self-cycle: `check` exits 1 with `CLOG-E2201`; `compile` exits 0 and writes UPLC/map.

Evidence: `lode/critical-review/ox-h11-cardalog-prolog-nongoals-review-2026-08-29.md:17-71`.

This is a P0 semantic miscompile. A checked/planner error must dominate every later route.

### 3. AdaBasic `DIM` has two meanings

This passes public static check:

```basic
DIM X AS Integer
X = 1
X = 2
ACCEPT
```

The checker verifies that the target is `DIM`, but does not reject a second assignment:

- `src/adabasic/basic_check.ml:866-897`

The reference evaluator rejects it with `ABAS-EVAL-SECOND-ASSIGNMENT`:

- `src/adabasic/basic_eval.ml:647-668`
- `src/adabasic/basic_eval.mli:72-83`

Decision: `DIM` remains single-assignment. Reject the second assignment during checking. Do not introduce general mutation.

### 4. Mandatory AdaBasic `END IF` is still not implemented

This parses successfully:

```basic
IF TRUE THEN ACCEPT
```

The inline branch accepts the trailing statement without `END IF`:

- `src/adabasic/syntax_parser.ml:562-586`

Only the block branch requires `END IF`:

- `src/adabasic/syntax_parser.ml:587-610`

The README still teaches optional termination:

- `examples/adabasic/README.md:138-143`

The approved decision should apply consistently: every `IF` ends with `END IF`.

### 5. PasCard scalar bindings remain absent at current main

This approved readable form still fails:

```pascal
const ben: PaymentKeyHash =
  "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
```

Probe result:

```text
PASC-P5-E010: /dev/stdin:3:29: expected set
```

The causes remain:

- type parsing first accepts only identifiers: `src/pascard/surface_bridge.ml:98-139`;
- every `const` initializer must be `set(...)`: `src/pascard/surface_bridge.ml:356-378`;
- a bare identifier becomes a `Payment_key_hash_literal`, not a binding reference: `src/pascard/surface_bridge.ml:163-194`.

The reviewed scalar work orders and rejection reports are not implementation evidence.

### 6. One PasCard residual now decodes real `Value`

Since the previous audit baseline, OX-E05 added real nested `Map CurrencySymbol (Map TokenName Integer)` decoding:

- `src/pascard/smoke.ml:2090-2275`

This is a real improvement over the former teaching `Constr 0 [I lovelace]` shape. It remains a hand-built residual island. Its inner and outer walks use `fix` without a source or runtime maximum:

- `src/pascard/smoke.ml:2163`
- `src/pascard/smoke.ml:2244-2261`

It therefore improves ABI correctness but adds another bound obligation.

## Support scale

- **0 — absent**
- **1 — syntax/parser only**
- **2 — checked or host/reference semantics**
- **3 — narrow structural/specialized UPLC route**
- **4 — general end-to-end support**
- **H — historical or retired installed route**

No matrix cell reaches 4.

## Cross-language capability matrix

| Capability | PasCard | AdaBasic | Karda | CardaLog |
|---|---:|---:|---:|---:|
| Current program structure | 3: one v2 program/context | 2: contract, functions, validators | 2: immutable statement file | 2: declarations, facts, rules, queries |
| Static modules/imports | 0 | 0 | 0 | 0 |
| Functions and calls | 0 current; H2/H3 retired | 2 | Named expressions only, 2 | Predicates/rules, 2; bounded-auth 3 |
| Procedures/subroutines | 0 current; H historical | 0 | Not appropriate | Not appropriate |
| Parameters/results | Context only, 3 | Typed function/validator parameters and expression return, 2 | No callable parameters | Typed predicate arguments, modes, solution relations, 2 |
| Bindings and scope | Context/set bindings only; bare-name defect | Strong lexical checking, 2; second-assignment inconsistency | Immutable dependency names, 2 | Per-rule variables and mode scheduling, 2 |
| General expressions | 0 current; policy operands only | Broad checked arithmetic/Boolean/calls, 2 | Broad syntax, narrower checking/IR | Goals, NAF, aggregates, comparisons, 2 |
| Structured control | Action `case`, 3; retired `if` | `IF`, `SELECT`, `FOR EACH`, `WITH`, `MATCH`, 2 | Declarative array flow | Declarative rules and scheduling, 2 |
| Records/enums/variants | Action enum 3; richer retired forms | Records/enums/Constr checked, 2 | No user ADTs; keyed arrays/options, 2 | Compound terms parse, 1; no data declarations |
| Lists/sets/maps/arrays | Bounded set 3 | Bounded List 2; legacy map islands | Central array model 2; two fusion idioms 3 | Set/bag relations 2; bounded-auth set route 3 |
| Lookup/options | 0 | 0 | Checked 2; not lowered | Relational absence/NAF, 2 |
| Iteration/recursion | No active source loop; unbounded residual `fix` | Bounded loops 2; recursive functions rejected | Array walks; several unbounded | Positive recursion detected but deferred |
| Integer | Z on active operands, 3 | Z, 2 | Z, 2 | Z, 2 |
| Boolean | Declared but active keyword path broken | Checked, 2 | Checked, 2 | Relational truth; no Boolean value type |
| Bytes/Text/String | Conflated strings/PKH/messages | ByteString checked; strings contextual | String checked; no clear Bytes/Text split | String/atoms/nominal values |
| Fixed/Decimal | 0 | 0 | 0 | 0 |
| Binary Float | Correctly absent | Correctly absent | Correctly absent | Correctly absent |
| Ledger-native types | Small special subset | Useful checked subset | Useful schema subset | Named relation types plus exact PKH decoder |
| Six V3 purposes | Spending 3; other current routes partial | All six check, 2; general lowering absent | Selected narrowing routes 3 | Default bounded-auth Spending 3 |
| Data/schema conversion | Fixture/special route | Checked Constr plus special decoders | Special projections | Special transaction relations |
| Structured diagnostics | Good canonical spans; route split | Best current checker | Span lacks filename; exception-string bridge | Good typed errors, weak CLI/fallback boundary |
| General source maps/eval | 3 on islands | 3 on islands | 3 on islands | 3 on islands |
| Midnight backend | 0 | 0 | 0 | 0 |

## Per-language assessment

### PasCard

Strongest capabilities:

- The current v2 route has exact located spans, arbitrary-precision integer operands, bounded sets, signer thresholds, selected Cardano predicates, and action cases.
- PasCore retains source-resolved set/action information: `src/pascard/pascore.mli:116-227`.
- FC01, FC03, FC05, and selected family ports emit retained UPLC/maps.
- OX-E05 now decodes real nested-map `Value`.

Largest holes:

- Active v2 is a policy DSL, not a small Pascal.
- It has no current functions, procedures, local scalar bindings, general assignments, `if`, records, general variants, loops, modules, or imports.
- The richer AST at `src/pascard/surface_ast.mli:24-161` is not the active v2 program; active v2 is limited to sets, set constants, actions, requirements, case, and accept at `:163-279`.
- Active typed v2 confirms that narrow boundary at `src/pascard/pascore.mli:116-227`.
- Compile still falls through canonical v2 → Menhir → residual scanner: `src/pascard/smoke.ml:813-884`.
- CLI `check` is compile, not static checking: `src/pascard/pascard_main.ml:170-192`.
- CLI eval supplies a fixed Spending fixture and defaults signer `ben`: `src/pascard/pascard_main.ml:195-210`.
- FC01 output traversal has no maximum: `src/pascard/canonical_v2.ml:985-995`.
- `examples/pascard/shared_signer.pascard:1-7` uses undeclared `ben`.
- `examples/pascard/canonical_recovery_vault.pascard:7-14` uses undeclared beneficiary/custodian names.
- The README says v2 is the only CLI path, which conflicts with the fallback compiler: `examples/pascard/README.md:3-12,54-58`.

Ancestor judgment: active PasCard is readable Pascal-shaped syntax, but it lacks Pascal’s defining abstraction tools. The dossier explicitly requires units, records, variants/enums, functions, pure procedures, `case`, `if`, and bounded loops: `lode/language-family/dossier/01-CONTEXT-DECISIONS-AND-PROVENANCE.md:92-99`.

### AdaBasic

Strongest capabilities:

- The AST and checked core are broad and coherent:
  - operators and expressions: `src/adabasic/syntax_ast.mli:15-50`;
  - records/enums/Constr/bounded List: `:53-75`;
  - `DIM`/`LET`/`CONST` and control: `:78-129`;
  - functions, validators, all six purposes: `:140-193`.
- Checked types include Integer, Boolean, ByteString, time, lovelace, PKH, credential, TxOutput, ScriptContext, records, enums, Constr, and bounded List: `src/adabasic/basic_core.mli:8-78`.
- Typed calls and function results are present: `src/adabasic/basic_core.mli:106-173`.
- Its static checker has explicit scope, shadowing, use-before-assignment, function, recursion, and flow diagnostics: `src/adabasic/basic_check.mli:5-58`.
- Public canonical `check` now performs parse plus `Basic_check`: `src/adabasic/adabasic_main.ml:307-357`.

Largest holes:

- Most accepted BasicCore does not lower.
- A checked pure function/constant/`IF` program passes `check` but compile reports that the validator must end in the narrow supported shape.
- General compile consists of:
  - exactly one recognized requirement plus accept: `src/adabasic/adabasic_canonical_cli.ml:245-329`;
  - contract-name family dispatch with frozen operands: `:337-493`;
  - a narrow context compiler or fallback dispatch: `:515-549`.
- `DIM` second assignment differs between checker and evaluator.
- Inline `IF` contradicts the approved mandatory `END IF` rule.
- Current BasicCore lacks coherent Text, Data, Value, map, set, option, tuple, module, and import support.
- All six purposes parse/check, but general purpose-specific lowering does not exist.
- The reference evaluator explicitly is not the compiler: `src/adabasic/basic_eval.mli:1-5`.
- The README primarily documents retired `PROGRAM`, host-fold, map, stand-in, and optional-`END IF` behavior: `examples/adabasic/README.md:1-17,19-76,115-154`.

Ancestor judgment: AdaBasic already looks like its intended Ada/BASIC hybrid. Its problem is not missing surface breadth first; it is that the compiler does not implement the language its checker accepts. The intended retained subset is explicit at `lode/language-family/dossier/08-ADABASIC-LANGUAGE-PLAN.md:36-66`.

### Karda

Strongest capabilities:

- The parser has arrays, projection, mapping, masks, membership, reductions, scan, alignment, comparison, Boolean composition, and lookup: `src/karda/syntax.mli:24-76`.
- Typed shapes include static, dynamic, and unbounded bounds, keyed arrays, Option, and Option arrays: `src/karda/typed.mli:10-47`.
- Immutable named bindings have useful duplicate, unknown-name, cycle, and dependency checks.
- The reference semantics cover substantially more array behavior than the compiler.
- Its terse array spelling is the clearest language-specific identity of the four.

Largest holes:

- Generic each, scan, and alignment are parser-only and rejected by the checker: `src/karda/typed.ml:361-370`.
- Strict `>` is rejected on the general typed route: `src/karda/typed.ml:408-414`.
- Boolean reductions and lookup pass the checker but fail Array IR lowering: `src/karda/array_ir.ml:85-111`.
- `sha256'` is checked but deliberately rejected by generic Array IR: `src/karda/array_ir.ml:63-72`.
- Array-live fuses only:
  - authority input appears once;
  - exactly one asset under the current policy is minted;
  - conjunctions of those forms.

  Evidence: `src/karda/array_live.ml:153-313,339-355`.
- Array-live explicitly defaults to unbounded walks: `src/karda/array_live.mli:6-13`; `src/karda/array_live.ml:357-385`.
- FC01/FC05 routes substitute external specialization values for source-looking operands: `src/karda/surface.ml:1527-1627`.
- `compile_auto` still chains migration, narrowing, script-argument, canonical, and vector routes: `src/karda/surface.ml:1712-1745`.
- CLI `check` performs compile: `src/karda/karda_main.ml:265-302`.
- `Syntax.span` has no filename: `src/karda/syntax.mli:7-17`.
- Public compiler diagnostics are still recovered from exceptions/strings.
- Grouping, joins, keyed-table algebra, sparse `Value` operations, and audit-normal output remain absent.

Ancestor judgment: removing the retired SQL/table dialect was correct. However, keyed axes, explicit alignment, grouping, joins, sparse `Value`, and audit-normal form are the documented Karda identity, not optional decoration: `lode/language-family/dossier/10-KARDA-LANGUAGE-PLAN.md:67-115,117-218`.

### CardaLog

Strongest capabilities:

- The typed syntax models modes, determinism, set/bag multiplicity, facts, rules, queries, Count, Sum, comparison, and NAF: `src/cardalog/syntax.mli:23-105`.
- The checked layer retains typed terms and rule binding state: `src/cardalog/checked.mli:9-116`.
- The planner has dependencies, SCCs, strata, scheduled modes, finite bounds, aggregates, and comparisons: `src/cardalog/planner.mli:11-158`.
- The reference executor supports finite positive rules, ground stratified NAF, Count/Sum, exact integer comparisons, determinism checks, and provenance.
- The language correctly follows Datalog/Mercury rather than unrestricted Prolog.

Largest holes:

- The reference executor explicitly defers queries, recursion, compound terms, ScriptContext decoding, validator decisions, and UPLC lowering:
  - `src/cardalog/reference_executor.ml:443-471`
  - `src/cardalog/reference_executor.ml:703-716`
- Native compilation supports exactly one nonrecursive allow-minus-deny family: `src/cardalog/bounded_auth_plan.mli:1-9`.
- Its coarse admission requires one rule and exact declarations/facts: `src/cardalog/bounded_auth_plan.ml:228-420`.
- The declared signatory bound is lost during lowering: `src/cardalog/bounded_auth_cps.ml:55-74`.
- Flagship compilers retain exact canonical source bytes rather than lower general rules.
- Family recognizers are weak:
  - broad FC05 recognition: `src/cardalog/family_ports.ml:205-215`;
  - custodian recognition: `:277-280`;
  - paid-sum hardcodes `"ben"`: `:303-311`;
  - most typed errors are ignored: `:350-371`.
- Default non-compile commands prepare bounded-auth only: `src/cardalog/cardalog_main.ml:180-217`.
- Machine diagnostics can become empty because the CLI reruns another compiler and catches all errors: `src/cardalog/cardalog_main.ml:15-20`.

Ancestor judgment: CardaLog has the beginnings of a credible finite typed Datalog. It should not add Prolog cut, dynamic facts, term-generating recursion, or unbounded search. It does need generic finite acyclic rule lowering, scheduled ground NAF, aggregates, multiplicity, and explicit bounded closure. These are its documented language, not stretch goals: `lode/language-family/dossier/09-CARDALOG-LANGUAGE-PLAN.md:45-73,122-161`.

## Shared substrate holes versus frontend holes

### Shared substrate responsibilities

- One canonical Plutus V3 `ScriptInfo`/`ScriptContext` ABI. The active corpus still mixes legacy resolved-`TxOut` Spending and canonical `Maybe Datum` Spending layouts. Evidence remains at `scripts/test/family/check_family_contract_coverage.py:547-668,826-889,1069-1083`.
- A checked Cardano intrinsic catalogue with target/version capability checks.
- Locked Data encodings for records, variants, Option, lists, maps/sets, and ledger types.
- Bound-carrying collection fragments. A missing maximum must not silently mean unbounded runtime traversal.
- Purpose-specific context views for all six V3 purposes.
- A structured diagnostic result through parser, checker, lowerer, and backend.
- General retained-artifact evaluation against caller-supplied serialized arguments.
- Target-neutral source types separated from target-specific Plutus Data encodings.
- Stable source-map and blueprint schema provenance.

### Frontend-owned responsibilities

- PasCard: grammar, lexical binding, scalar constants, Pascal functions/control/types/modules, and one route.
- AdaBasic: general BasicCore lowering, single-assignment consistency, mandatory `END IF`, and removal of name dispatch.
- Karda: align checker/Array IR/lowerer capability sets; implement keyed operations, bounds, grouping, alignment, and audit-normal form.
- CardaLog: turn checked/planned finite rules into RelCore/CPS; make typed errors authoritative; remove loose recognizer semantics.

## Recommended source experience

These are design targets, not current syntax claims.

### PasCard

```pascal
unit FamilyGift;
target Cardano.PlutusV3;

uses Cardano.Contexts, Cardano.Value;

const
  Ben: PaymentKeyHash =
    PaymentKeyHash("82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b");
  Minimum: Lovelace = 40;

function Eligible(
  const Context: SpendingContext;
  const Who: PaymentKeyHash
): Boolean;
begin
  Eligible :=
    Context.Tx.SignedBy(Who) and
    Context.Tx.ValuePaidToAtLeast(Who, Minimum)
end;

validator Claim on spending(Context: SpendingContext);
begin
  if Eligible(Context, Ben) then
    accept
  else
    reject "beneficiary signature or payment is missing"
end;

end.
```

Decision: pure typed nonrecursive functions first. Add procedures only later, with `in`/`out`, no aliasing, no hidden state, and static lowering.

### AdaBasic

```basic
CONTRACT FamilyGift
TARGET Cardano.PlutusV3

IMPORT Cardano.Contexts

CONST Ben AS PaymentKeyHash =
  PAYMENT_KEY_HASH("82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b")
CONST Minimum AS Lovelace = 40

FUNCTION Eligible(Context AS SpendingContext, Who AS PaymentKeyHash) AS Boolean
  RETURN TRANSACTION_SIGNED_BY(Context, Who) AND
         VALUE_PAID_TO_AT_LEAST(Context, Who, Minimum)
END FUNCTION

VALIDATOR Main SPENDING(Context AS SpendingContext)
  DIM Approved AS Boolean
  Approved = Eligible(Context, Ben)

  IF Approved THEN
    ACCEPT
  ELSE
    REJECT "beneficiary signature or payment is missing"
  END IF
END VALIDATOR

END CONTRACT
```

Decision: `DIM` is one assignment, then immutable. No global variables or general mutable state. Every `IF` has `END IF`.

### Karda

```text
bound tx`outputs <= 64

ben: payment_key_hash' "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"
credentials: credential' tx`outputs`address
amounts: lovelace' tx`outputs`value

paid_by_credential: group +/ amounts by credentials
paid_to_ben: paid_by_credential lookup [ben] default 0
enough: paid_to_ben >= 40

require["beneficiary payment is missing"] &/ enough
```

Decision: Karda uses immutable named array expressions, not functions or procedures. Axis identity, alignment, default handling, and bounds must be explicit.

### CardaLog

```prolog
bound tx_output max 64.

pred beneficiary(payment_key_hash::out) is det.
pred minimum(lovelace::out) is det.
pred tx_output(payment_key_hash::out, lovelace::out) is nondet.
pred paid_enough(payment_key_hash::in) is semidet.
pred valid is semidet.

beneficiary(payment_key_hash("82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b")).
minimum(40).

paid_enough(Ben) :-
  sum(tx_output(Ben, Amount), Amount, Paid),
  minimum(Minimum),
  Paid >= Minimum.

valid :-
  beneficiary(Ben),
  paid_enough(Ben).
```

Decision: predicates and relations are the abstraction. Do not add imperative functions, mutable variables, or Prolog control operators.

## Numeric, text, recursion, and target decisions

These decisions should be treated as settled.

- Use arbitrary-precision `Integer` throughout checked lowering.
- Keep `Lovelace`, `Quantity`, `PosixTime`, and similar concepts as nominal integer types.
- Do not add binary `Float`.
- Add `Fixed<scale>` or `Decimal<scale>` only for a demonstrated contract use case. Implement it over scaled integers with explicit rounding and conversion.
- Separate `Bytes` from restricted UTF-8 `Text`. Do not imply full host-language Unicode/string libraries on-chain.
- Use exact-width nominal constructors for hashes, keys, IDs, and signatures.
- Keep functions pure and deterministic.
- Reject recursive call cycles unless a construct has an explicit finite bound and fail-closed runtime guard.
- Every collection traversal needs a static bound, protocol maximum, or runtime maximum.
- Use Option instead of ambient null.
- Keep modules static, acyclic, content-locked, and linked at compile time.

## Midnight boundary

There is no current Midnight support in any of the four languages.

The repository explicitly says:

- Cardano UPLC V3 is the first target.
- CABOL’s existing Midnight route is CABOL-AST-native and bypasses CPS.
- A target-neutral family IR must not be invented only to claim backend support.

Evidence: `lode/language-family/dossier/01-CONTEXT-DECISIONS-AND-PROVENANCE.md:55-60,86-88,131-140`.

The sensible future seam is:

- target-neutral nominal source and checked types;
- a target capability catalogue;
- target-owned context, state, privacy, and proof types;
- target-specific serialization and builtin lowering;
- explicit diagnostics when a target lacks a feature.

Do not model Midnight as a renamed Plutus `ScriptContext`, and do not make it a current acceptance gate.

## Ranked remediation plan

### P0 — correctness and honesty

1. Stop semantic laundering.

   - AdaBasic: remove contract-name/body-ignoring compilation.
   - CardaLog: once typed parsing owns a source, every parse/check/planner error is final.
   - Karda: stop replacing source operands with CLI specialization values.
   - PasCard: stop reinterpreting unknown identifiers as values.

2. Make public routes truthful.

   - One current parser/check/lower route per language.
   - `check` performs static checking only.
   - Unsupported lowering returns a located lowerer diagnostic.
   - No legacy or scanner fallback after current syntax owns a source.

3. Implement the approved binding and control decisions.

   - PasCard scalar constants and lexical lookup.
   - AdaBasic mandatory `END IF`.
   - AdaBasic second assignment rejected by the checker.

4. Enforce bounds now.

   - PasCard FC01 and OX-E05 walks.
   - AdaBasic signer-count walk.
   - Karda array-live.
   - CardaLog signatory walk.

5. Complete the canonical V3 ABI migration and requalify evidence.

6. Add hostile source-sensitivity tests.

   - Changing a source key, amount, deadline, rule, or terminal must change behavior or cause a checked error.
   - A `REJECT` body must never compile to an unrelated success policy.

### P1 — core language ergonomics

1. AdaBasic: lower the existing BasicCore rather than adding more syntax.
2. PasCard: add scalar locals/constants, `if`, exhaustive `case`, pure typed functions, and bounded `for`.
3. Karda: lower every operation already accepted by the checker, starting with lookup/Option and Boolean reductions.
4. CardaLog: lower generic finite acyclic rules, scheduled ground NAF, Count/Sum, and comparisons.
5. Give each language structured parse/check/compile/eval APIs and honest caller-supplied artifact evaluation.

### P2 — collections, domain types, modules

1. Locked record/variant/Option/List/Map/Set/Data schemas.
2. Full nominal ledger catalogue and explicit conversions.
3. Static modules/imports with qualified names and cycle checking.
4. Purpose-specific context views and all six purposes where advertised.
5. Karda grouping, keyed axes, explicit alignment, joins, sparse `Value`, and audit-normal form.
6. CardaLog set/bag semantics and explicit bounded closure.
7. Shared version-gated cryptographic intrinsic catalogue.

### P3 — optional polish

- PasCard/AdaBasic pure procedure sugar.
- Fixed-point decimal after a real use case.
- Karda reversible glyph view.
- Editor protocol/LSP after structured diagnostics are stable.
- Convenience syntax that adds no new semantic route.

## Explicit breaking changes

These need migration/release handling, even when they fix wrong behavior.

- Bare identifiers become binding references; unknown names become errors.
- Retired/scanner/vector/family fallbacks leave the default route.
- AdaBasic inline `IF` now requires `END IF`.
- AdaBasic second `DIM` assignment becomes a static error.
- Mandatory collection bounds reject formerly accepted sources.
- General lowering changes artifact bytes, fingerprints, and costs.
- Canonical V3 ABI migration invalidates legacy vector/evidence roots.
- CardaLog’s default behavior changes when general finite Datalog replaces bounded-auth/special fallback.
- Karda must add a result-returning compiler API and deprecate `compile_auto`; do not change its installed return type in place.
- Removing installed legacy modules requires a deprecation/version plan.

The user has already approved strict readable binding work and mandatory AdaBasic `END IF`; other public/API removals still need normal migration care.

## Definition of full language support

For this project, “full language support” must mean:

> A coherent, documented, ancestor-shaped, deterministic smart-contract language subset in which every advertised checked construct follows one current route from located source through checking and language-owned IR into CPS/UPLC, artifacts, maps, and observable evaluation. Unsupported constructs fail at a named phase. Source semantics are never replaced by file names, CLI constants, scanners, or recognizer guesses. Every runtime traversal is bounded.

It does not mean ISO Pascal, full Ada/BASIC, general Prolog, or full K/q.

## Common objective acceptance gates

Every advertised construct needs a generated capability record with separate:

- documented;
- parsed;
- checked;
- host/reference-only;
- lowered;
- executable artifact;
- public-route tested.

A construct is supported only if it also has:

1. positive and negative public-route tests;
2. exact source spans for parse/check/lower errors;
3. source-sensitivity mutants;
4. same-artifact accept/reject evaluation against serialized target arguments;
5. deterministic UPLC/map/blueprint output;
6. bound and cost provenance;
7. malformed Data and wrong-purpose negatives;
8. no fallback after current-route ownership;
9. checker/reference/UPLC agreement where a reference model exists.

## Per-language acceptance gates

### PasCard

- One current Pascal route; no active legacy/scanner fallback.
- Scalar constants and identifiers obey strict lexical binding.
- Pure typed nonrecursive functions and calls lower generally.
- Locals, `if`, exhaustive `case`, records, variants, Option, bounded List/Set/Map, and bounded `for` lower.
- Purpose-specific validators compile for every claimed purpose.
- Every retained example states all policy operands in source.
- Maps, blueprint/schema locks, malformed-data tests, and bound/cost evidence pass.

### AdaBasic

- Every supported `Basic_core.expr_node` and `statement_node` has general lowering, or the checker rejects it as an explicit non-goal.
- No contract-name or filename semantic dispatch.
- `DIM` is checked and evaluated as single-assignment.
- Every `IF` requires `END IF`.
- Functions, records, enums, Constr, bounded List, `SELECT`, `FOR EACH`, `WITH`, and `MATCH` agree between reference evaluation and retained UPLC.
- All claimed validator purposes use purpose-correct contexts.
- The current misleading legacy README/examples are removed, migrated, or labelled historical.

### Karda

- Parser, checker, Array IR, and lowerer publish matching capability sets.
- Lookup/Option, Boolean reductions, grouping, keyed axes, explicit alignment, joins, and sparse `Value` have checked and retained semantics.
- Every axis has a static or guarded bound.
- Source values are never replaced by route-specific CLI constants.
- Compiler errors are structured and contain filenames.
- Audit-normal expansion is deterministic and source-linked.
- Public `check` does not compile.

### CardaLog

- Typed errors and planner errors dominate all compile routes.
- Generic finite acyclic rules lower from the planner schedule.
- Ground stratified NAF, Count/Sum, comparisons, set/bag multiplicity, and source constants agree across planner, reference executor, and retained UPLC.
- Bounded closure has explicit finite domain, depth, cardinality, and overflow behavior.
- Transaction relations are decoded from the real purpose-specific context.
- No recognizer may ignore unmatched goals, rule heads, recursion, or negation.
- `check`, `plan`, `explain`, `compile`, and `eval` operate on the same typed programme, with truthful phase boundaries.

The immediate finish condition is therefore not “all four test targets are green.” It is: eliminate the P0 miscompiles and route laundering, then close the checked-to-lowering gap with the objective gates above.
