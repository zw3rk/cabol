# Four-language support audit

## 1. Executive verdict

**REJECT any claim that PasCard, AdaBasic, Karda, or CardaLog has full language support on controller `master`.**

The authoritative shipped baseline is `4c769021dbfa2df3b83f9513af6e2894288028b8`. All broad language and family gates pass. Those gates prove many frozen policies and semantic islands. They do not prove general source-language lowering.

The main findings are:

- AdaBasic has a shipped P0 semantic miscompile. A contract name can select policy semantics while the checked validator body is ignored.
- CardaLog can discard an owned checker/planner failure, fall through, and compile a weaker recognized policy.
- PasCard has a small, contract-specific v2 compiler. It does not implement the richer PasCard language described in its dossier.
- Karda implements a useful typed array subset, but many accepted or represented operations stop before Array IR or UPLC.
- The shared backend’s script-purpose field is metadata only. It does not enforce purpose semantics ([backend_input.mli:41](/Users/angerman/Projects/zw3rk/cabol/src/backend/backend_input.mli:41)).
- Bounds, canonical V3 ABI coverage, public API shape, source maps, and tooling differ materially among the languages.
- All four libraries still expose prototype or historical modules as public APIs. Three Dune files explicitly say “Not product-complete”: [AdaBasic](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/dune:1), [Karda](/Users/angerman/Projects/zw3rk/cabol/src/karda/dune:1), [CardaLog](/Users/angerman/Projects/zw3rk/cabol/src/cardalog/dune:1).

### Operational definition of full support

A language has full support within its approved on-chain boundary only when:

1. Its canonical public parser and checker own the documented language.
2. Every accepted checked construct either:
   - lowers compositionally to equivalent executable UPLC, or
   - fails with one stable, located “unsupported lowering” diagnostic and no artifacts.
3. Names, filenames, comments, and recognizer order cannot substitute unrelated semantics.
4. Every advertised script purpose is enforced at runtime against canonical Plutus V3 data.
5. All transaction walks and materialized collections have declared, protocol-derived, or guarded bounds.
6. Datum, redeemer, context, schema, and constructor encodings are locked and tested.
7. Formatter, diagnostics, maps, evaluation, cost reporting, examples, and installed APIs describe the same language.
8. Adversarial source mutations prove source authority and semantic composition.

This does not require ISO Pascal, unrestricted BASIC, arbitrary K, or a Prolog runtime. It does require the ordinary safe ergonomics promised by each language dossier.

## 2. Capability matrices

Legend:

- **Supported** — general within the recommended language boundary.
- **Partial** — useful frontend behavior exists, but important composition or semantics are absent.
- **Stub/Dispatch-only** — exact shapes, names, fixtures, or policy families only.
- **Missing** — no meaningful public support.

### PasCard

| Capability | Surface/checking | Public UPLC | Evidence |
|---|---|---|---|
| Program structure, units, imports, multiple validators | Partial | Stub/Dispatch-only | Active v2 has one `program`, parameters, declarations, and body ([surface_ast.mli:163](/Users/angerman/Projects/zw3rk/cabol/src/pascard/surface_ast.mli:163)). `unit`/interface/import design remains dossier-only. The richer P3 AST says it is not consumed by parser, formatter, lowerer, or CLI ([surface_ast.mli:1](/Users/angerman/Projects/zw3rk/cabol/src/pascard/surface_ast.mli:1)). |
| Functions, return values, procedures, recursion, higher order | Missing | Missing | Active v2 statement forms are only accept, require, and case ([surface_ast.mli:260](/Users/angerman/Projects/zw3rk/cabol/src/pascard/surface_ast.mli:260)). The dossier recommends pure functions and no general v1 procedures ([07 plan:432](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/dossier/07-PASCARD-LANGUAGE-PLAN.md:432)). |
| Variables, constants, scope, rebinding | Partial | Stub/Dispatch-only | Parameters, set declarations, constants, and actions exist. There are no general locals or local rebinding. Bare identifiers are still interpreted as teaching PKH atoms on shipped `master`. |
| Scalars, literals, arithmetic, conversions | Partial | Stub/Dispatch-only | Integers use `Z.t`, but only known policy operands are lowered. Shipped scalar `PaymentKeyHash` constants fail because every initializer must be `set(...)` ([surface_bridge.ml:356](/Users/angerman/Projects/zw3rk/cabol/src/pascard/surface_bridge.ml:356)). An authority index reports overflow and then still executes `Z.to_int` ([surface_resolve.ml:998](/Users/angerman/Projects/zw3rk/cabol/src/pascard/surface_resolve.ml:998)). No decimal, fixed point, runtime Text library, or general conversions. |
| Records, variants, options, tuples, collections | Partial | Stub/Dispatch-only | Bounded PKH sets and one action enum-like declaration exist. Records, payload variants, subranges, options, tuples, lists, maps, and general constructors are absent from active v2. |
| Control flow and pattern matching | Partial | Stub/Dispatch-only | Exact redeemer `case` shapes exist. No general `if`, local assignment, bounded `for`, or general exhaustive ADT matching. |
| Assertions and failure | Partial | Partial | `require` and `accept` exist. No general source `reject(code,message)` in active v2. |
| Cardano, purposes, Data, crypto | Partial | Stub/Dispatch-only | Exact signer, validity, paid-value, authority, mint-one, redeemer-message, and SHA shapes exist. The canonical residual explicitly supports only Spending ([canonical_v2.ml:922](/Users/angerman/Projects/zw3rk/cabol/src/pascard/canonical_v2.ml:922)). No general six-purpose or cryptographic catalog. |
| Composition and source authority | Stub/Dispatch-only | Stub/Dispatch-only | The compiler describes itself as an exact FC01/FC03/FC05 recognizer, not a general compiler ([canonical_v2.ml:1](/Users/angerman/Projects/zw3rk/cabol/src/pascard/canonical_v2.ml:1)). The public v2 route still chains script-argument, canonical, Menhir, and residual-scanner routes ([smoke.ml:813](/Users/angerman/Projects/zw3rk/cabol/src/pascard/smoke.ml:813)). |
| Tooling and API | Partial | Partial | Parse/check/compile/eval/cost exist, but `check` requires compilation artifacts and `eval` supplies a fixed teaching Spending context with default signer `ben` ([pascard_main.ml:170](/Users/angerman/Projects/zw3rk/cabol/src/pascard/pascard_main.ml:170)). No formatter or explain command. Many historical modules are installed publicly ([dune:9](/Users/angerman/Projects/zw3rk/cabol/src/pascard/dune:9)). |

PasCard remains Pascal-shaped syntax around a few policies. It is not yet the nominal, modular, typed Pascal-like language in the dossier.

### AdaBasic

| Capability | Surface/checking | Public UPLC | Evidence |
|---|---|---|---|
| Contract/module structure | Partial | Stub/Dispatch-only | Canonical `CONTRACT`, target, type declarations, functions, and validators are represented ([syntax_ast.mli:179](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/syntax_ast.mli:179)). Imports and locked semantic modules are absent. |
| Functions, parameters, returns, recursion | Supported | Stub/Dispatch-only | First-order pure functions with typed parameters and one return expression exist ([syntax_ast.mli:155](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/syntax_ast.mli:155)). Recursive call graphs are rejected ([basic_check.ml:1260](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/basic_check.ml:1260)). There is no general `Basic_core` → UPLC lowerer. |
| Variables, constants, scope, shadowing, mutation | Partial | Stub/Dispatch-only | DIM/LET/CONST, lexical environments, immutable checks, and definite assignment exist. The checker permits repeated DIM assignment ([basic_check.ml:866](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/basic_check.ml:866)); the reference evaluator rejects the second write ([basic_eval.ml:647](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/basic_eval.ml:647)). The authoritative direction is source rebinding lowered to SSA, not source single-assignment ([preflight correction:9](/Users/angerman/Projects/zw3rk/cabol/lode/critical-review/adabasic-next-slices-preflight-2026-08-29.md:9)). |
| Scalars, arithmetic, conversions | Partial | Stub/Dispatch-only | Arbitrary integers, Boolean, ByteString, PosixTime, Lovelace, PKH, Credential, TxOutput, and ScriptContext are in BasicCore ([basic_core.mli:8](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/basic_core.mli:8)). Operators are broad, but runtime lowering is narrow. A PosixTime teaching route performs unchecked `Z.to_int` ([adabasic_canonical_cli.ml:301](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/adabasic_canonical_cli.ml:301)). No float or fixed decimal. |
| User types and collections | Partial | Stub/Dispatch-only | Enum, record, Constr and bounded List declarations are checked ([basic_core.mli:28](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/basic_core.mli:28)). General construction, equality and lowering are incomplete. No general Set, Map, Option or tuple surface. |
| Control and pattern matching | Partial | Stub/Dispatch-only | IF, SELECT, FOR EACH, WITH and MATCH exist ([syntax_ast.mli:88](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/syntax_ast.mli:88)). Inline IF incorrectly omits mandatory `END IF` ([syntax_parser.ml:562](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/syntax_parser.ml:562)). |
| Assertions and failure | Supported at check/reference level | Unsound/Dispatch-only | REQUIRE, ACCEPT and REJECT are checked. The public compiler can ignore REJECT because contract names select frozen policies. |
| Cardano, six purposes, ABI, crypto | Partial | Stub/Dispatch-only | All six purpose tags appear in AST and BasicCore ([syntax_ast.mli:140](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/syntax_ast.mli:140)). Context residual lowering supports a narrow nested Spending shape. Purpose metadata is not a runtime gate. SHA exists in known routes; no general ed25519/secp/BLS surface. |
| Composition and source authority | Partial checker | **Unsound** | `try_fc_dispatch` selects by `contract.name` and injects constants ([adabasic_canonical_cli.ml:435](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/adabasic_canonical_cli.ml:435)). The route can discard an error and try another compiler ([adabasic_canonical_cli.ml:515](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/adabasic_canonical_cli.ml:515)). |
| Tooling and API | Partial | Partial | AdaBasic has the best static `check`, formatter, parser, and explain commands. Compile/eval/cost remain route-specific. The README documents retired examples, optional END IF, and files that no longer exist ([README:1](/Users/angerman/Projects/zw3rk/cabol/examples/adabasic/README.md:1)). |

AdaBasic has the richest checked frontend. Its compiler is nevertheless unsafe to describe as general until the name/body miscompile is removed.

### Karda

| Capability | Surface/checking | Public UPLC | Evidence |
|---|---|---|---|
| Program, module, imports, purpose declaration | Missing | Missing | Canonical source is only a list of immutable bindings and requirements ([syntax.mli:59](/Users/angerman/Projects/zw3rk/cabol/src/karda/syntax.mli:59)). Module, imports, validator, datum/redeemer schema, purpose, and source bounds are absent. |
| Functions, generic features, recursion | Missing | Missing | Generic each syntax is parsed but explicitly rejected by typing ([typed.ml:361](/Users/angerman/Projects/zw3rk/cabol/src/karda/typed.ml:361)). No user functions or recursion. This is acceptable only if the intended endpoint is a closed array combinator language. |
| Variables and mutation | Partial | Partial | Immutable named expression bindings fit K/q and on-chain semantics. There is no nested lexical scope, parameters, or reusable definitions. |
| Scalars and operators | Partial | Partial | Integer, Boolean, String, Address, Value, Lovelace, PosixTime and PKH types exist ([typed.mli:10](/Users/angerman/Projects/zw3rk/cabol/src/karda/typed.mli:10)). Strict `>` is rejected on the main typed route ([typed.ml:408](/Users/angerman/Projects/zw3rk/cabol/src/karda/typed.ml:408)). No decimal/fixed point. |
| Arrays, keyed arrays, options, records | Partial | Stub/Dispatch-only | Array, shaped array, keyed array, Option and Option-array types exist ([typed.mli:37](/Users/angerman/Projects/zw3rk/cabol/src/karda/typed.mli:37)). Lookup is checked and reference-evaluated ([test_reference.ml:887](/Users/angerman/Projects/zw3rk/cabol/test/karda/test_reference.ml:887)) but the canonical Array IR refuses it ([array_ir.ml:110](/Users/angerman/Projects/zw3rk/cabol/src/karda/array_ir.ml:110)). Group, join, rekey, general align, sparse Value algebra and records are missing. |
| Dataflow/control | Partial | Stub/Dispatch-only | Map-like builtins, masks, reductions, membership and requirements exist. Scan and alignment are rejected by typing; Boolean reductions typecheck but Array IR rejects them ([array_ir.ml:89](/Users/angerman/Projects/zw3rk/cabol/src/karda/array_ir.ml:89)). No branch or pattern surface. |
| Failure semantics | Partial | Partial | Located `require` exists. No first-class reject codes or validator result structure. |
| Cardano, ABI, purposes, crypto | Partial | Stub/Dispatch-only | Typed projections are supplied by route schemas. FC01/03/04/05/06 islands lower selected idioms. SHA typechecks but generic Array IR rejects it ([array_ir.ml:64](/Users/angerman/Projects/zw3rk/cabol/src/karda/array_ir.ml:64)). No source-owned six-purpose contract. |
| Bounds and cost | Partial | Partial | Bounds exist in the internal type model, but source syntax does not declare them. `Array_live.lower_source` omits a bound if the source has none, producing an unbounded walk ([array_live.ml:357](/Users/angerman/Projects/zw3rk/cabol/src/karda/array_live.ml:357)). |
| Composition and source authority | Stub/Dispatch-only | Stub/Dispatch-only | `canonical_route` selects exact FC01/03/05/Array-live idioms. FC01/05 need external specializations and warn that beneficiary, minimum and signer values are baked ([surface.ml:1527](/Users/angerman/Projects/zw3rk/cabol/src/karda/surface.ml:1527)). |
| Tooling and API | Partial | Partial | Compile/check/eval/cost/plan exist. No formatter command, although `Syntax.format_source` exists. The public `compile_auto` API raises `Invalid_argument`; another layer reconstructs diagnostics by parsing exception text ([surface.ml:1747](/Users/angerman/Projects/zw3rk/cabol/src/karda/surface.ml:1747)). Spans lack filenames ([syntax.mli:7](/Users/angerman/Projects/zw3rk/cabol/src/karda/syntax.mli:7)). |

Karda currently supports a small immutable array calculus plus specialized Cardano idioms. It does not yet deliver the axis-aware group/join/reconciliation language that makes Karda distinct.

### CardaLog

| Capability | Surface/checking | Public UPLC | Evidence |
|---|---|---|---|
| Program, modules, imports, validator/purpose | Missing | Missing | A program is only predicate declarations, facts, rules and queries ([syntax.mli:87](/Users/angerman/Projects/zw3rk/cabol/src/cardalog/syntax.mli:87)). There is no live module, import, validator, purpose, datum/redeemer or source-bound header. |
| Predicates, parameters, return relations | Supported | Stub/Dispatch-only | Typed modes, determinism, set/bag multiplicity, facts and rules are real frontend concepts ([checked.mli:9](/Users/angerman/Projects/zw3rk/cabol/src/cardalog/checked.mli:9)). On-chain lowering is not general Horn lowering. Higher-order/meta-call is correctly excluded. |
| Variables, scope and binding | Supported/Partial | Stub/Dispatch-only | Logic variables, in/out modes, groundness and scheduled bindings exist. Declarative checking and source-order query checking differ by design ([checked.mli:130](/Users/angerman/Projects/zw3rk/cabol/src/cardalog/checked.mli:130)). |
| Types, terms and conversions | Partial | Stub/Dispatch-only | Only Integer, String and Named scalars exist. Compound terms parse but reference execution marks them deferred ([reference_executor.ml:452](/Users/angerman/Projects/zw3rk/cabol/src/cardalog/reference_executor.ml:452)). No user ADT declarations or ledger constructors. |
| Relations, sets, bags, NAF, aggregates | Partial | Stub/Dispatch-only | Set/bag, Count/Sum, comparisons and finite ground NAF are checked/planned/reference-executed. Positive recursion is explicitly deferred ([planner.mli:22](/Users/angerman/Projects/zw3rk/cabol/src/cardalog/planner.mli:22)). The reference executor explicitly marks ScriptContext decoding and residual UPLC lowering deferred ([reference_executor.ml:443](/Users/angerman/Projects/zw3rk/cabol/src/cardalog/reference_executor.ml:443)). |
| Failure and validator decisions | Missing/Partial | Stub/Dispatch-only | There is no general validator entry declaration or rule-to-accept/fail contract. A few recognized rule heads select policies. |
| Cardano, purpose, ABI and crypto | Partial | Stub/Dispatch-only | Known relations and family ports map selected rule inventories to shared residual builders. `bounded_auth` explicitly supports only one nonrecursive allow-minus-deny signer family ([bounded_auth_plan.mli:1](/Users/angerman/Projects/zw3rk/cabol/src/cardalog/bounded_auth_plan.mli:1)). |
| Bounds and recursion | Partial | Partial | Planner bounds are external arguments, not source declarations ([planner.mli:134](/Users/angerman/Projects/zw3rk/cabol/src/cardalog/planner.mli:134)). Bounded-auth source declares no signatory bound, so lowering passes `None` ([bounded_auth_cps.ml:63](/Users/angerman/Projects/zw3rk/cabol/src/cardalog/bounded_auth_cps.ml:63)). |
| Composition and source authority | Partial checker | **Unsound/Dispatch-only** | Default compile discards the bounded-auth error and falls through to `compile_surface` ([cardalog_tooling.ml:1336](/Users/angerman/Projects/zw3rk/cabol/src/cardalog/cardalog_tooling.ml:1336)). Family ports are a list of exact rule recognizers and include hard-coded `ben` for paid-to ([family_ports.ml:303](/Users/angerman/Projects/zw3rk/cabol/src/cardalog/family_ports.ml:303)). |
| Tooling and API | Partial | Partial | Check/format/plan/explain/eval/cost/map/compile exist, but default commands all prepare the same bounded-auth family. Compile APIs return formatted strings, and machine-diagnostic recovery can catch everything and emit an empty list ([cardalog_main.ml:15](/Users/angerman/Projects/zw3rk/cabol/src/cardalog/cardalog_main.ml:15)). |

CardaLog has substantial frontend analysis and a valuable reference executor. It does not have a general relational source-to-UPLC compiler.

## 3. Exact semantic holes and misleading surfaces

### Confirmed public-route failures

1. **AdaBasic body/name miscompile**

   This source:

   ```basic
   CONTRACT SharedPaidTo
   TARGET Cardano.PlutusV3
   VALIDATOR Main SPENDING
   REJECT "always reject"
   END VALIDATOR
   END CONTRACT
   ```

   compiled successfully with:

   ```sh
   printf '%s\n' ... |
     _build/default/src/adabasic/adabasic_main.exe \
       compile /dev/stdin -o /dev/null
   ```

   Result: exit `0`, `uplc_text length: 99171 mode=residual stamp=[RESIDUAL-SC] ok`.

   The shipped examples make the problem less visible: `SharedPaidTo` and `SharedSigner` contain only `ACCEPT` ([shared_paid_to.abas:1](/Users/angerman/Projects/zw3rk/cabol/examples/adabasic/shared_paid_to.abas:1)), while their names select paid-to or signer semantics.

2. **AdaBasic checker/evaluator rebinding contradiction**

   Two sequential writes to one `DIM` pass public static check:

   ```text
   ok: /dev/stdin
   exit=0
   ```

   The evaluator rejects the second assignment. The repair must implement source rebinding through SSA. It must not impose single-assignment unless the user approves a breaking language change.

3. **AdaBasic mandatory END IF is not enforced**

   `IF TRUE THEN REQUIRE TRUE`, followed immediately by `ACCEPT`, passes public check with no `END IF`. This contradicts the approved canonical surface.

4. **PasCard scalar PKH constant missing on shipped master**

   A canonical scalar constant followed by `SignedBy(ben)` fails:

   ```text
   fail: /dev/stdin
   /dev/stdin:3:29: error: [PASC-P5-E010] expected set
   exit=1
   ```

5. **Karda parsed/checked does not mean lowerable**

   Lookup has parser, type, shape, formatter and reference-evaluator coverage, but `Array_ir.lower_expr` returns “lookup is not supported in the canonical FC03 plan.” Similar gaps exist for SHA, Boolean reductions, scan and alignment.

6. **CardaLog owned failures can lose to fallback**

   The controller route discards bounded-auth errors and tries exact family recognizers. A recursive or unsafe-negation source can therefore fail `check` yet compile through a weaker signer route. The route mechanism is visible directly at [cardalog_tooling.ml:1345](/Users/angerman/Projects/zw3rk/cabol/src/cardalog/cardalog_tooling.ml:1345) and [family_ports.ml:350](/Users/angerman/Projects/zw3rk/cabol/src/cardalog/family_ports.ml:350).

7. **Six-purpose claims are not general runtime guarantees**

   The shared backend states that purpose is pass-through metadata. The common fixture decoder itself covers only Spending and Minting ([sc_fixture.mli:29](/Users/angerman/Projects/zw3rk/cabol/src/kernel/sc_fixture.mli:29)). The other four purposes therefore lack a shared end-to-end host conformance seam.

8. **Bounds are not language-wide**

   Shared signer and ledger walks can be unbounded when the optional maximum is absent ([residual_sc_fragment.mli:84](/Users/angerman/Projects/zw3rk/cabol/src/backend/residual_sc_fragment.mli:84)). Karda and CardaLog often omit it because their source cannot state it.

9. **Schema/ABI support is provisional**

   The shared schema layer calls itself a declaration stub and stores types as strings ([schema.mli:1](/Users/angerman/Projects/zw3rk/cabol/src/kernel/schema.mli:1)). There is no full lockfile-backed boundary-type implementation across the four frontends.

10. **String and bytes semantics remain inconsistent**

    CPS distinguishes `VString` and `VByteString`, but string concatenation/length primops map to ByteString builtins ([codegen_textual.ml:117](/Users/angerman/Projects/zw3rk/cabol/src/uplc/codegen_textual.ml:117)). Frontends must not advertise general Text/String operations until this split is designed and tested.

### Why the green suites do not close these gaps

The suites test:

- checked frontend layers;
- reference evaluators;
- exact FC routes;
- frozen fixture behavior;
- backend residual fragments;
- route identity.

They do not establish that arbitrary checked programs compose through one truthful compiler. Exact recognizers, external specialization parameters, frozen values, and route fallthrough can all pass those suites.

## 4. Candidate worktrees

No candidate work is credited as shipped.

### PasCard scalar candidate

Observed branch: `family/pascard-ox-scalar-const`, HEAD `07ef3fe0f`.

Focused results:

- `dune exec test/pascard/test_scalar_pkh_const.exe -- -runner sequential`: **29/29 passed**.
- `dune exec test/pascard/test_set_members_source_compat.exe`: **1/1 passed**.

The candidate adds exact 28-byte scalar PKH values and tests distinct first bytes `0x41` and `0x61`. It also repairs aggregate `set(...)` mapping through a private span sidecar.

However, it is still source-breaking relative to controller `master`: public `v2_const_decl.elements : expr list` becomes `init : v2_const_init` ([candidate surface_ast.mli:173](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-scalar-const/src/pascard/surface_ast.mli:173)). The new “source compatibility” test protects `Set_members of expr list` relative to an earlier candidate commit; it does not preserve the controller’s record field API.

A non-breaking design exists:

- leave the existing public `v2_const_decl` and `v2_program` types unchanged;
- carry scalar/set initializer classification in the private bridge result, as is already done for aggregate spans; or
- add a versioned `v2_program_v2` plus new parser/resolver entry points while retaining the old API.

Changing the installed AST requires explicit user approval.

### CardaLog H11 candidate

Observed branch: `family/cardalog-ox-h11`, current HEAD `dec911751`.

The last green commit `c9cacc625` repaired earlier ownership, overflow, cancel and diagnostic defects. During this audit the branch advanced to a new RED commit. Current focused result:

```sh
timeout 600 nix develop -c \
  dune build @test/cardalog/ox-h11-prolog-nongoals --force
```

Result: exit `1`; **49 tried, 2 failures**:

- `shipped FC05 cancel map coherent with UPLC`
- `two-rule signer-count map coherent with UPLC`

Both report generated column coordinates outside the emitted UPLC line. The current candidate is intentionally red and not mergeable. Even after those map defects are repaired, H11 remains a finite collection of exact recognized rule families, not a general CardaLog compiler.

## 5. Cross-language problems and reusable substrate

1. **One checked-program ownership law**

   Every frontend needs a single route result:

   ```text
   Parsed → Checked → Planned → Lowered
   ```

   Once a phase owns the source, its failure must be final. Remove fallback after an owned error.

2. **Typed canonical ledger layer**

   Share purpose-specific V3 context decoders, field projections, nominal ledger types and Data codecs. Do not duplicate fragile indices and teaching encodings in each frontend.

3. **Bound/cardinality contract**

   Carry a typed bound from source or protocol fact through checker, planner, IR, residual fragment, source map and cost report. An absent bound must be either an explicit approved protocol walk or a compile error.

4. **Lowering-coverage contract**

   Each checked AST/IR constructor should declare one of:

   - lowered;
   - reference-only;
   - off-chain-only;
   - rejected at a stable source span.

   CI should fail if a checked constructor silently reaches a recognizer or generic fallback.

5. **Shared diagnostics and atomic output**

   Use one structured phase/code/span/message type. Never reconstruct spans from exception strings. All compile failures must preserve pre-existing output files and leave no new UPLC/map/Flat/CBOR artifacts.

6. **Source-map coherence gate**

   Validate every generated coordinate against the actual emitted UPLC document. Candidate CardaLog’s new RED tests demonstrate the missing common gate.

7. **Exact numeric boundary helpers**

   Replace direct `Z.to_int` with checked helpers returning located diagnostics. UPLC Integer remains arbitrary precision.

8. **Shared crypto catalog**

   Expose only typed, exact-width frontend operations backed by the common UPLC builtins. SHA, ed25519, secp256k1 and BLS should not remain isolated policy recognizers.

9. **Versioned installed API**

   Stop installing private historical route modules. Provide one stable compiler/checker/tooling facade per language and version public AST changes.

10. **Shared source-authority property tests**

    For each supported program:

    - rename metadata: behavior unchanged;
    - mutate every semantic operand: artifact or behavior changes, or lowering rejects;
    - mutate comments/unused bindings: behavior unchanged;
    - replace a terminal with rejection: it cannot compile as success.

## 6. Completeness scores

These are estimates, not test pass percentages.

### Method

I scored 12 semantic domains:

1. file/module model;
2. callable abstractions;
3. bindings/scope;
4. scalar types/operators;
5. user/aggregate types;
6. collections;
7. control/patterns;
8. failure;
9. Cardano context/purposes;
10. ABI/crypto;
11. bounds/termination;
12. compositional source authority.

Scores were `Supported=1`, `Partial=0.5`, `Stub/Dispatch-only=0.25`, `Missing=0`.

The product/tooling score uses eight equal domains: phase-separated CLI, diagnostics, formatter/explain, maps, caller-data eval/cost, truthful examples/docs, adversarial tests, and stable installed API. Figures are rounded and should be read with about ±5 percentage points.

| Language | Language-surface completeness | Truthful source→UPLC completeness | Product/tooling completeness |
|---|---:|---:|---:|
| PasCard | **35%** | **27%** | **41%** |
| AdaBasic | **67%** | **27%** | **63%** |
| Karda | **35%** | **31%** | **44%** |
| CardaLog | **48%** | **25%** | **53%** |

AdaBasic’s frontend score is highest, but its P0 source-authority defect prevents that richness from becoming safe compiler support. Karda’s source is small, but a relatively large fraction of its enrolled exact idioms reaches real residual UPLC.

## 7. Recommended end-state boundary

| Topic | Recommended boundary |
|---|---|
| Modules/imports | One acyclic, content-locked semantic module system. No textual includes. One or more validators may compile from one unit with separate artifacts. |
| PasCard functions/procedures | Pure first-order functions in v1. Local rebinding lowers to SSA. No general procedures yet. No hidden validator termination inside functions. |
| AdaBasic functions/subroutines | Pure first-order `FUNCTION`. Source-level local DIM rebinding lowers to SSA. No `GOTO`, by-reference parameters, globals, I/O, or hidden mutable state. |
| Karda functions | A closed, typed array combinator catalog with named local definitions. Add higher-order syntax only for compiler-known pure map/fold forms. No arbitrary runtime closures. |
| CardaLog predicates | Typed finite predicates with modes, determinism, explicit set/bag semantics, planned joins, ground stratified NAF and bounded aggregates. No cut, assert/retract, meta-call, dynamic database or general Prolog search. |
| Recursion | Reject unrestricted user recursion. Permit trusted bounded folds. Later permit structurally decreasing bounded ADTs and an explicit finite CardaLog closure form. |
| Integers/naturals | Arbitrary-precision Integer. Natural and domain types validate bounds on decode and construction. No OCaml-int semantic ceiling. |
| Float/decimal | Do not add binary floating point. Consider explicit `Decimal<scale>`/fixed-point backed by Integer only after rounding and overflow policy approval. |
| Text/bytes | Distinguish raw ByteString from restricted UTF-8 Text. Keep hashes and credentials exact-width bytes. Do not overload string operations across both. |
| Collections | Bounded List/Set/Map/Option plus records/variants where natural. Karda additionally needs named axes, keyed/sparse arrays, group/join/align. CardaLog uses finite relations rather than imperative collection APIs. |
| Mutation | Only lexical source rebinding lowered to SSA in PasCard/AdaBasic. Karda remains immutable. CardaLog uses logical bindings. Datum, redeemer, context, imports and parameters remain immutable. |
| Six purposes | Advertise a purpose only after runtime purpose gating, canonical Data decode, wrong-purpose negatives and caller-data evaluation exist. Per-language subsets are acceptable if stated explicitly. |
| Future Midnight | Keep checked language semantics target-neutral. Add target-specific state/privacy/circuit capabilities through explicit backend capability types. Midnight is not a reason to leave current UPLC semantics vague. |

## 8. Remediation programme

### P0 — semantic safety and route truth

1. Remove AdaBasic contract-name semantics and make owned errors final.
2. Make CardaLog checked/planner/H11 errors dominate every residual fallback.
3. Give PasCard unknown names and unsupported checked forms a final located lowering error. Integrate scalar PKH support only with public API compatibility or approval.
4. Separate static `check` from compilation in PasCard, Karda and CardaLog.
5. Enforce runtime script purpose. Remove metadata-only purpose claims.
6. Remove unsafe `Z.to_int` conversions.
7. Require source/protocol bounds for every ledger walk.
8. Enforce atomic no-artifact failure.
9. Add malformed Data, wrong-purpose, hostile-name, semantic-mutation and fallback-dominance tests.

Acceptance requires exact diagnostics and no artifacts for unsupported programs. Renaming a contract/module must not change behavior. Replacing ACCEPT with REJECT must never preserve a successful artifact.

### P1 — general bounded lowerers

Dependencies: P0 route ownership, canonical V3 codecs, bounds, and diagnostic result types.

- **AdaBasic:** general `Basic_core` → typed lowering → CPS/UPLC, including functions, rebinding→SSA, records/Constr/List, IF/SELECT/FOR/MATCH and all terminals.
- **PasCard:** lexical binding, scalar/domain types, records/variants/options, pure functions, locals/rebinding, general IF/case and bounded loops.
- **Karda:** align parser/checker/Array IR/lowerer for Boolean reductions, SHA, lookup/Option, scan, align, group, join and sparse Value.
- **CardaLog:** compile a generic finite acyclic planned rule schedule, including joins, ground NAF, Count/Sum/comparisons, determinism and set/bag behavior.
- Add schema locks, datum/redeemer codecs and purpose-specific validator entry declarations.
- Add source-map and behavior tests for composition, not only individual operators.

### P2 — product ergonomics

- Static package/module resolver and lockfiles.
- Stable versioned library facade; retire historical installed modules.
- Formatter round-trip and explain for every language.
- Caller-supplied canonical Data for eval and cost.
- Complete blueprint/schema/cost/map output for every supported construct.
- FE language-server support or a shared diagnostic/formatting protocol.
- Capability manifests and truthful example/docs generation.
- Optional fixed decimal after policy approval.
- CardaLog bounded closure and richer Karda group/join planners after cost evidence.

## 9. Decisions requiring user approval

User approval is required for:

- any installed public AST/API break, including the current PasCard `elements` → `init` change;
- PasCard v1 procedure support versus pure-functions-only;
- exact module/package syntax and lock identity;
- Karda v1 breadth: whether group/join/sparse Value are required before “full”;
- CardaLog’s first recursion boundary: none, witness recursion, or explicit finite closure;
- whether all four languages promise all six purposes or publish explicit per-language subsets;
- fixed-decimal scale/rounding policy;
- retirement or versioning of installed legacy OCaml modules;
- any move from AdaBasic rebinding→SSA to source single-assignment.

No further design approval is needed to:

- remove name/filename/body-ignoring compilation;
- make owned errors final;
- enforce the already approved mandatory `END IF`;
- implement AdaBasic rebinding→SSA as already documented;
- fix overflow crashes, exact spans, source-map coordinates and atomic artifact behavior;
- add adversarial tests;
- make examples and readiness documents truthful;
- implement additive, compatible scalar PKH support.

## 10. Verification performed

Controller commands, all bounded:

```sh
timeout 600 nix develop -c dune build \
  src/pascard/pascard_main.exe \
  src/adabasic/adabasic_main.exe \
  src/karda/karda_main.exe \
  src/cardalog/cardalog_main.exe
```

Exit `0`.

```sh
timeout 1200 nix develop -c make test-pascard
timeout 1200 nix develop -c make test-adabasic
timeout 1200 nix develop -c make test-karda
timeout 1200 nix develop -c make test-cardalog
```

All exit `0`. Prominent core suites reported 407 PasCard, 270 AdaBasic, 209 Karda and 224 CardaLog tests, plus their focused suites.

```sh
timeout 600 nix develop -c make test-family-portfolio
timeout 600 nix develop -c make test-family-native-identity
```

Results: **27/27** and **4/4**, exit `0`.

`git diff --check` produced no output in controller and both candidate worktrees. Both candidate worktrees were clean. Controller status retained only the pre-existing untracked `_build_final/`, `_build_iso/`, `_build_iso2/`, and `_build_iso3/` directories. No source or documentation files were edited.

---

## Post-audit status note — current controller `c33ce2d1`

This note records later repository state. It does not alter the audit findings, evidence, verdict, or scores above, which remain pinned to audited baseline `4c769021d`.

- PasCard scalar PaymentKeyHash semantics were integrated through `2c7c50816`. The audit’s newly identified pre-lane public API break, `v2_const_decl.elements` → `init`, has been verified and the slice is reopened.
- The shared Source Map v3 writer ordering defect was repaired by controller RED/GREEN commits `d59b6505` and `5c02e676`.
- CardaLog H11 remains unmerged and red.

---

## Fresh implementation re-audit — controller `521846a4`

A fresh GPT-5.6-sol xhigh review re-read the current parsers, checked IRs,
reference evaluators, lowerers, public routes, tests, and examples. It did not
credit a construct merely because a parser or checker accepts it. The verdict
remains **REJECT full language support**.

| Language | Honest current boundary |
|----------|-------------------------|
| PasCard | A bounded exact-policy DSL. Active v2 has no general locals, functions, bounded loops, records, or general variants. |
| AdaBasic | The richest checked and reference-executed core, but most functions, bindings, records, lists, and control flow still have no compositional UPLC lowerer. |
| Karda | A useful immutable array subset plus a real six-purpose narrowing route. Generic checker/Array-IR/lowering coverage is still incomplete. |
| CardaLog | Strong typed-Datalog checking, planning, and finite reference execution. UPLC remains a set of exact family recognizers, not generic finite-plan lowering. |

### Newly verified P0 defects

1. PasCard source can declare `purpose minting`, then compile through
   `V2_teaching` as a Spending script. The route ignores
   `program.purpose`; the shared builder inserts and stamps a Spending guard
   (`canonical_v2.ml:950-965`, `v2_teaching.ml:77-137`,
   `residual_sc_pred.ml:30-58,1136-1151`).
2. AdaBasic can likewise compile an accepted teaching validator declared
   `MINTING` as Spending. `compile_teaching_validator` does not check the
   declared purpose and `compile_from_fragment` hardcodes Spending
   (`adabasic_canonical_cli.ml:209-231,269-329`).
3. PasCard teaching lowering uses `List.find_map` for policy legs. Repeated
   validity, paid, message, hash, or authority legs can be silently discarded
   instead of composed or rejected (`v2_teaching.ml:77-124`).
4. CardaLog's paid-to family port ignores the relation's beneficiary operand
   and substitutes the literal `"ben"`; changing `ben` to `alice` produced
   byte-identical UPLC (`family_ports.ml:303-311`).
5. Public probes reproduced uncaught `Z.Overflow` in PasCard authority-index,
   AdaBasic teaching-validity, and CardaLog family-port paths. Checked source
   integers must remain arbitrary precision; any host-width conversion must
   fail with one located diagnostic and no artifacts.

The existing AdaBasic contract-name/body miscompile and CardaLog owned-error
fallthrough remain P0. These correctness defects take priority over adding
more surface syntax.

### Corrections to the earlier audit

- The shared backend now validates every backend-produced map against the
  exact emitted `uplc_text` through
  `Source_map_v3_reader.validate_generated_text`
  (`source_map_v3_reader.mli:55-65`, `compile.ml:415-434`). OX-I05 remains open
  because Karda's current main suite reports nine `SMAP-E016` failures,
  PasCard teaching and Karda narrowing do not publish complete maps, and
  CardaLog H11 still needs lowering-owned mappings.
- Karda narrowing has real source-driven runtime guards and projection schemas
  for all six Plutus V3 purposes (`narrowing.ml:1545-1566,1592-1867`). This is
  genuine support for that route. It does not make the canonical array
  language generally lowerable.
- PasCard scalar `PaymentKeyHash` support has landed. The installed
  `v2_const_decl.elements` to `init` record-field break remains unresolved;
  restoring the `Set_members` constructor did not preserve the original
  public record API.

### Accepted design boundary

- Keep arbitrary-precision `Integer`; do not add binary floating point.
- Add `Decimal<scale>` or `Fixed<scale>` only for a demonstrated contract
  need, using scaled integers, explicit rounding, and checked conversions.
- Separate `Text` from `ByteString`; represent hashes, keys, policy IDs, and
  transaction IDs as nominal byte-backed types.
- Permit pure first-order nonrecursive functions. Lower source rebinding to
  SSA. Permit only bounded loops, folds, and collections.
- Keep Karda immutable and array/combinator based. Do not add runtime closures,
  tacit trains, implicit alignment, or implicit null semantics.
- Compile CardaLog's finite checked plan to specialized bounded code. Do not
  add cut, meta-call, a dynamic database, cyclic terms, or unbounded search.
- Add only static, acyclic, deterministic modules. Keep the checked core
  target-neutral and reject target-unavailable features explicitly. Midnight
  remains a later target, not a reason to weaken UPLC semantics.

### Remediation order

1. Repair purpose coherence, body/name/operand authority, repeated-leg loss,
   owned-error fallthrough, all host-width conversions, and the PasCard public
   API decision.
2. Make each language expose one parser/checker/lowerer route; keep static
   `check` separate from compilation; use structured diagnostics and atomic
   artifact publication; finish semantic source maps.
3. Lock target-neutral Data schemas/codecs, mandatory bounds, Text/ByteString
   laws, nominal ledger types, crypto intrinsics, static modules, and an
   executable capability ledger.
4. Build general bounded lowerers in this order: AdaBasic checked core,
   PasCard bounded Pascal core, Karda checker/Array-IR parity then group/join,
   and CardaLog generic finite acyclic plans.

For every construct, acceptance requires parse, check, language IR, lowering,
retained positive and negative execution, exact source maps, malformed-input
negatives, bound evidence, and cost provenance through the public route.
