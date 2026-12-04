# Four-language support and ergonomics audit

**Audit date:** 2026-08-29
**Baseline:** `9efc606a5` (`master`)
**Scope:** PasCard, AdaBasic, Karda, and CardaLog at the current controller-tree
state
**Method:** read-only inspection of public interfaces, parsers, located and
checked ASTs, type checking, lowering, CLIs, tests, examples, family evidence,
and current language-family policy
**Verification boundary:** no build or test command was run for this audit.
The conclusions below are source- and evidence-document findings, not a fresh
green-suite claim.

## Relationship to Wave 5 and the post-L4 gate

This report expands
`lode/language-family/GOAL-WAVE5-SPIRIT-ERGONOMICS.md` with a current,
code-derived capability matrix and ancestor comparison. Wave 5 identified
spirit, diagnostic, residual-honesty, surface-depth, and tooling themes
(`GOAL-WAVE5-SPIRIT-ERGONOMICS.md:56-158`). This audit tests those themes
against the implemented public routes after the 2026-08-27 surface-retirement
decision.

The confirmed findings are now tracked as current route/source/ABI blockers in
`CHECKLIST.md` FL-W-1-12…15 and as the follow-on ancestor-ergonomics programme
in Wave 6. This report does **not by itself**:

- change evidence roots, implementation levels, or the accepted L4 claim;
- make the frozen family census current;
- update `WAVE5-STATUS.md` or close a Wave 5 work item;
- authorize a source, installed-library, CLI, artifact, or ABI breaking change.

The live completion ledger and current post-L4 checklist remain authoritative.
In particular, CardaLog L-C3, Karda L-K1/L-K2, and substrate S-02 remain open or
rejected (`lode/FULL-COMPLETION-STATUS.md:31-39`), and
`LANGUAGE-READINESS.md` identifies combined FC05/FC06 action semantics as the
next frontend blocker
(`lode/language-family/LANGUAGE-READINESS.md:48-55`).

## Fresh independent re-review — 2026-08-29

A fresh read-only GPT-5.6-sol xhigh audit tested this report against the
current public routes and all four green language suites. Its complete
response is preserved verbatim in
`FRESH-FULL-LANGUAGE-SUPPORT-REVIEW-2026-08-29.md`.

The re-review confirms the ranking and every major language-completeness
conclusion below. It also reproduced two P0 semantic miscompiles that make the
route/source-truth work immediately blocking:

- AdaBasic compiles an unconditional `REJECT` body to the frozen paid-to
  residual when the contract is named `SharedPaidTo`.
- CardaLog `check` rejects recursive/negated typed programs, while public
  `compile` can fall through to a loose family recognizer and emit UPLC plus a
  map that discards the rejected semantics.

The first re-review proposed that `DIM` be single-assignment. A second, deeper
GPT-5.6-sol xhigh audit found that this was not an approved decision and
conflicts with the authoritative AdaBasic dossier: source-level local
rebinding is lowered to SSA, while parameters and constants remain immutable.
The complete second audit is preserved in
`GPT56-SOL-XHIGH-DEEP-LANGUAGE-SUPPORT-REVIEW-2026-08-29.md`. The SSA design is
the active requirement. A breaking source single-assignment rule is not
approved.

The second audit also found that `Backend_input.purpose` is explicitly
pass-through metadata and `Compile.compile_from_cps` does not enforce it.
Purpose support must therefore be proved per emitted route by an inserted
gate and wrong-purpose runtime tests. Metadata, enum parsing, and route labels
are not enforcement. The remaining decisions stand: every AdaBasic `IF`
requires `END IF`; no language gets binary floating point; optional
fixed/decimal arithmetic uses scaled integers with explicit scale and
rounding; functions are pure and deterministic; every recursive or collection
traversal has an explicit finite bound; and Midnight is a later target-specific
backend, not a current completion claim.

## Scored full-language audit — 2026-08-30

A third fresh GPT-5.6-sol xhigh review audited functions, predicate/rule
abstractions, parameters, bindings, scope, rebinding, scalar and aggregate
types, control flow, target operations, lowering, diagnostics, maps, bounds,
ABI, examples, tooling, and installed APIs. It also ran all four language
gates, portfolio 27/27, and native identity 4/4. Its complete response is
preserved in
`GPT56-SOL-XHIGH-FULL-LANGUAGE-SUPPORT-REVIEW-2026-08-30.md`.

The review scores 12 semantic domains and eight product/tooling domains with
`Supported=1`, `Partial=0.5`, `special/dispatch-only=0.25`, and `Missing=0`.
The figures are engineering estimates with about a five-point uncertainty,
not test-pass percentages:

| Language | Surface | Truthful source→UPLC | Product/tooling |
|---|---:|---:|---:|
| PasCard | 35% | 27% | 41% |
| AdaBasic | 67% | 27% | 63% |
| Karda | 35% | 31% | 44% |
| CardaLog | 48% | 25% | 53% |

The ranking does not change the blocking order. AdaBasic has the richest
checked frontend but a P0 body/name miscompile. CardaLog has meaningful typed
Datalog checking and planning but no general rule-to-UPLC compiler, and its
public fallback can still weaken an owned failure on controller `master`.
Karda is a useful immutable array subset, but lookup, Boolean reductions, SHA,
scan, alignment, group, and join do not consistently pass from checker through
Array IR to UPLC. PasCard is a small exact-policy compiler rather than the
nominal modular bounded Pascal in its dossier.

### Controller adjudication after the audit baseline

The audit read controller `4c769021d`; later controller work is not
retroactively credited to that baseline.

- PasCard scalar PKH semantics were integrated through `2c7c50816` after a
  focused approval. The broad audit then found a distinct, verified public
  record break: `v2_const_decl.elements` became `init`. The slice is reopened;
  restoring the exact dispatch-base record API is mandatory and needs no new
  product decision because a private/additive representation is available.
- The audit and the fifth CardaLog review exposed a shared Source Map v3
  segment-order defect. Controller RED `d59b6505` killed it and GREEN
  `5c02e676` fixed the common writer. CardaLog must still emit the exact text
  for which it generates mappings; its H11 branch remains unmerged.
- AdaBasic source rebinding→SSA, mandatory `END IF`, removal of body/name
  dispatch, exact structured errors, and source-map/artifact repairs are
  already-approved requirements, not new design questions.

### Decisions versus implementation work

No further approval is needed to remove name/body/fallback miscompiles, make
owned errors final, restore the PasCard base API, fix checked integer
conversion, enforce mandatory `END IF`, implement AdaBasic rebinding→SSA, add
source-map/artifact coherence gates, make examples truthful, or implement
additive bounded source features already required by the dossiers.

User approval remains necessary for installed API removals or other breaks,
PasCard procedure semantics beyond pure functions, exact module/package and
lock syntax, whether Karda group/join/sparse Value is required before a
versioned “full” claim, CardaLog's first finite-recursion/closure boundary,
all-six-purpose promises versus explicit per-language subsets, and any
fixed-decimal scale/rounding policy. Binary floating point, unrestricted
recursion/search, ambient I/O, dynamic loading, and hidden global mutation
remain target-inappropriate non-goals.

## Executive result

None of the four frontends is a general ancestor-shaped language compiler from
source to UPLC.

The second audit's qualitative completion estimates are approximately:
AdaBasic one-third, CardaLog one-quarter, Karda one-quarter, and PasCard
one-sixth. These are engineering assessments, not passing-test percentages.

- **AdaBasic** has the strongest parser, checker, lexical-scope model, and
  conventional source ergonomics. Its checked core is much larger than its
  lowering surface.
- **CardaLog** has the strongest domain semantic model. The public compiler
  handles one bounded authorization family and several structural family
  recognizers, not general Datalog.
- **Karda** has a real canonical array path, but only a few recognized idioms
  reach UPLC. Many parsed or checked array operations do not lower.
- **PasCard** active v2 is a small policy DSL in Pascal-shaped syntax. The
  older public library route contains functions, blocks, enums, and cases, but
  those are retired product surfaces and remain reachable through fallbacks.

The main shared ergonomics defect is route truth. The approved policy says that
each frontend must use one current parser/lowering pipeline with no silent
legacy fallback
(`lode/language-family/SURFACE-RETIREMENT-POLICY.md:10-14,29-40`). The
implementation still has fallback or special dispatch in PasCard, Karda, and
CardaLog. AdaBasic compiles some contracts by contract name with frozen
operands. Therefore `parse`, `check`, and `compile` often recognize different
languages.

The older residual/full-WP record is explicitly frozen evidence, not general
language completion
(`lode/language-family/FOUR-COMPLETE-STATUS.md:156-191`). The live ledger
states that an earlier bounded gate does not close a row
(`lode/FULL-COMPLETION-STATUS.md:1-8`).

## Support legend

- **E — end to end:** the current public source route parses, checks, lowers,
  compiles, and has an observable artifact/evaluation seam for the feature.
- **P — partial:** public parse/check/reference evaluation or a retired
  installed-library path exists, but the current product route does not
  generally lower the feature.
- **S — special:** an exact structural recognizer, contract-name dispatch,
  scanner, baked fixture, or teaching-only route compiles it.
- **Ø — absent:** no implemented source-language support was found.
- **D — documentation drift:** documentation or a public-interface claim
  conflicts with current source or policy.

An **E** claim is intentionally strict. A syntax node does not become end-to-end
support merely because a checker accepts it or an unrelated fixed residual can
be selected from the file name.

The generated Wave 6 capability ledger must retain the full support path rather
than collapse it to one status. Record each construct independently as:

- **D — documented**;
- **P — parsed**;
- **C — checked**;
- **H — host/reference semantics only**;
- **L — lowered from the checked construct to CPS/UPLC**;
- **E — executable as a retained artifact**;
- **T — exercised through the current public route**.

This distinction is load-bearing. The frozen corpus contains 76 semantic cases
and 54 ABI cases, but the corpus is an authority for expected behavior, not
proof that every current frontend public route reaches a retained artifact for
every case.

## Public-route matrix

| Route | PasCard | AdaBasic | Karda | CardaLog |
|---|---|---|---|---|
| Parse | **E** canonical v2 CLI | **E** canonical `CONTRACT` | **P** public `Syntax.parse`, no CLI parse | **E/P** typed parser public; most CLI commands first require bounded-auth |
| Static type/check | **P** narrow PasCore resolution; CLI `check` compiles | **E** broad scoped checker | **E** library; CLI `check` compiles | **E** library checker/planner; CLI `check` is bounded-auth only |
| General compile | **Ø** | **Ø** | **Ø** | **Ø** |
| Supported compile | **S** FC/teaching shapes plus legacy fallbacks | **S** exact context nest, one-require teaching, named family dispatch | **S** FC01/03/05 and two array-live idioms plus older routes | **S** bounded-auth, exact flagship sources, family recognizers |
| Eval | **S** compiled artifact under a teaching Spending context | **S** compiled artifact under a fixed teaching context; separate reference evaluator exists | **S** route-classified teaching fixtures | **S** bounded-auth retained artifact with supplied signers |
| Format/explain/plan | Legacy formatter/library; no canonical CLI format | Parse, format, and explain are strong | Formatter library; CLI plan/audit require selected flagships | Good bounded-auth format/plan/explain; general reference explanation is library-only |
| Artifacts | UPLC/map/blueprint/cost on supported routes | UPLC/map/blueprint/cost on supported routes | UPLC/map/cost on supported fixture routes | UPLC/map and retained manifest; cost can be explicitly `Uncosted` |
| Route honesty | **D** | **D/S** | **D** | **D** |

### Route evidence

- PasCard CLI `parse` calls only `Canonical_v2.parse`, but `compile` and
  `check` call the fallback-enabled `Pascard.compile_file`
  (`src/pascard/pascard_main.ml:74-91,100-172`). The v2 compile path tries the
  script-argument parser, canonical v2, structured Menhir, and residual
  scanners (`src/pascard/smoke.ml:813-889`).
- AdaBasic canonical parse/check is real
  (`src/adabasic/adabasic_canonical_cli.ml:503-513`;
  `src/adabasic/adabasic_main.ml:307-355`), but lowering dispatches through
  narrowing, a restricted context compiler, contract-name specializations,
  shared-name specializations, and a two-statement teaching compiler
  (`src/adabasic/adabasic_canonical_cli.ml:245-329,337-549`).
- Karda exposes a structured parser and checker
  (`src/karda/syntax.mli:78-95`; `src/karda/typed.mli:149-170`), but
  `compile_auto` routes through migration, narrowing, script-argument,
  canonical, and vector forms (`src/karda/surface.ml:1712-1745`). CLI `check`
  is parse-and-compile rather than static check
  (`src/karda/karda_main.ml:265-302`).
- CardaLog typed parse/check/plan is real
  (`src/cardalog/syntax.mli:99-120`; `src/cardalog/checked.mli:118-143`;
  `src/cardalog/planner.mli:134-152`). Default non-compile commands prepare
  bounded-auth only (`src/cardalog/cardalog_main.ml:180-217,229-264`).
  Default compile first tries bounded-auth, then `Surface.compile`, which can
  invoke special family ports
  (`src/cardalog/cardalog_tooling.ml:1307-1350`;
  `src/cardalog/surface.ml:1598-1635`).

## Capability matrix

| Capability | PasCard | AdaBasic | Karda | CardaLog |
|---|---|---|---|---|
| Program structure | **E** one named v2 program and one `ScriptContext` parameter | **E** contract, functions, validators | **E** statement list | **E** predicate/fact/rule/query file |
| Modules/imports | **Ø** | **Ø** | **Ø** | **Ø** |
| Functions | **P** retired public parse/eval/compile route | **P** typed check and reference eval; no general compile | **Ø**; bindings provide named expressions | Rules are the abstraction; **P/S** lowering |
| Procedures/subroutines | **P** retired block-function calls | **Ø** | Not suitable; **Ø** | Not suitable; **Ø** |
| Parameters/returns | Active v2 only Context; retired untyped function formals | Typed validator and function parameters/returns | No callable parameters | Typed predicate arguments, modes, determinism |
| Lexical scope | **P** good retired DA; active v2 has little usable binding | **E** duplicate/shadow/use-before-assign checks | Immutable top-level dependency names | Per-rule variables and mode-safe scheduling |
| Mutable variables | **Ø** active; retired `Let`/Wirth sugar | Dossier specifies local rebinding lowered to SSA; current checker/evaluator disagree; decision open | Intentionally immutable | Declarative |
| Constants | **P** bounded sets; scalar constants broken | **E** check/reference, **P** lowering | Immutable bindings, no explicit typed constants | Facts are finite constants; chain nominal literals are inconsistent |
| Records/ADTs/enums | **P** retired records/enums/variants; active v2 action enum only | **P** enum/record/Constr/list parse/check/reference | Typed arrays/keyed arrays/options; no user ADT | Compound terms parse but execution is deferred |
| Pattern/control | Active case/requires only; retired if/case | If/select/for/with/match parse/check/reference | Array data flow; no statement control | Rules, NAF, aggregates/reference scheduling |
| Loops/recursion | No active loop; public unbounded recursive-list helper exists | Bounded `FOR EACH` check/reference; special lowering | Array walks; several default unbounded; scan rejected | Positive recursion deferred; bounded-auth nonrecursive |
| Error semantics | `require`/`reject`/`accept` | `REQUIRE`/`REJECT`/`ACCEPT` | `require` failure | Predicate failure/NAF |
| Integer/Boolean | Z in v2; retired host `int`; Boolean type-token bug | Z and Boolean | Z and Boolean | Z; relational truth rather than Boolean values |
| Bytes/string/text | PKH-like strings and messages, not a coherent byte/text model | ByteString core; source strings contextually typed | String plus selected digest/credential operations | String and nominal atoms |
| Decimal/fixed/Float | **Ø** | **Ø**; Float intentionally excluded | **Ø** | **Ø** |
| Lists/arrays | Bounded set active; list retired/special | Bounded List parse/check/reference | Arrays are central | Relations are the collection model |
| Maps/sets/tuples/options/Data | Set only active; no general map/tuple/option/Data | No current map/set/option/tuple; Constr check only | Keyed arrays and Option checked; lookup does not lower | Set/bag relations checked; no general source Data/tuple/option |
| Operators | Active Cardano predicates/count only; retired arithmetic/comparison | Broad arithmetic/comparison/Boolean checking | Broad parser, narrower checker/lowering | Predicate calls, NAF, `Count`/`Sum`, `>=`/`<=` |
| Cardano builtins | Selected signer, validity, paid, mint/hash operations | Selected readable intrinsics | Selected projections, reductions, mint/hash idioms | Selected transaction relations |
| Six purposes | **P** retired six; v2 parses Spending/Minting and main canonical residual is Spending | **P** all six parse/check; general context lowering is Spending | **P** all six in narrowing route, not general array route | **P** native bounded-auth is Spending; selected family routes |
| Serialization/Data conversion | Special/fixture codecs only | Special ScriptContext/record paths | Special projection and literal decoders | Exact PKH codec plus special transaction relations |
| Source locations | Good canonical spans; weaker retired line strings | Good filename spans and stable codes | Internal spans omit filename; public compiler raises strings | Good typed spans; CLI wrappers often reduce errors to strings |
| Determinism | Strong artifact evidence on special routes | Strong retained-artifact evidence | Strong retained-artifact evidence on qualified routes | Strong retained prepared-object evidence |
| Static resource bounds | **No**; some live walks omit a maximum | Mixed | **No**; array-live defaults unbounded | **No**; signatory walk omits the declared plan bound |

### Core-language evidence

- PasCard active scalar and statement surfaces are small
  (`src/pascard/surface_ast.mli:24-34,65-151,163-279`). Its retired public AST
  contains functions, selected Cardano predicates, `if`, `case`, `let`,
  records, enums, and variants (`src/pascard/pascard.mli:43-180`). Tests
  exercise public parse → host-eval → compile functions and block calls
  (`test/pascard/test_pascard.ml:4840-4984`) and Wirth enums/functions
  (`test/pascard/test_pascard.ml:7298-7461`). Recursion is explicitly rejected
  (`test/pascard/test_ox_e11_nongoal_negatives.ml:400-408`).
- AdaBasic syntax has Z literals, functions, records, enums, Constr, bounded
  lists, `DIM`/`LET`/`CONST`, `IF`, `SELECT`, `FOR EACH`, `WITH`, and `MATCH`
  (`src/adabasic/syntax_ast.mli:15-129,140-193`). Its checked core preserves
  those types and statements
  (`src/adabasic/basic_core.mli:8-78,82-173,175-233`). The checker has explicit
  scope, flow, mutability, function, recursion, and bound diagnostics
  (`src/adabasic/basic_check.mli:5-58`). The reference evaluator is explicitly
  not the compiler route (`src/adabasic/basic_eval.mli:1-5,14-35,92-105`).
- Karda parser syntax contains arrays, projections, each, mask/where,
  membership, reductions, scans, alignment, lookup, and Boolean composition
  (`src/karda/syntax.mli:24-76`). Checked types include shaped/keyed arrays and
  Option (`src/karda/typed.mli:10-47,104-149`). Generic each, scan, alignment,
  and strict `>` are rejected by the checker
  (`src/karda/typed.ml:361-370,408-414`); Boolean reductions and lookup pass
  checking but are rejected by Array IR (`src/karda/array_ir.ml:85-111`).
- CardaLog typed syntax has modes, determinism, set/bag multiplicity, typed
  terms, rules, queries, Count/Sum, and comparisons
  (`src/cardalog/syntax.mli:23-105`; `src/cardalog/checked.mli:9-116`). The
  reference executor supports positive rules, finite NAF, selected aggregates,
  and observed-call determinism, but defers queries, recursion, compounds,
  ScriptContext decoding, and UPLC lowering
  (`src/cardalog/reference_executor.ml:443-471,703-716`).

## PasCard scalar-constant parser defect at the audit baseline

The desired form

```pascal
const ben: PaymentKeyHash =
  "00112233445566778899aabbccddeeff00112233445566778899aabb";
```

does not parse on the active v2 path.

There are two independent defects:

1. The v2 scalar table lists `Integer` and `Boolean`, but `v2_type_ref` first
   calls `v2_take_ident`, which accepts only `IDENT` or `REDEEMER`
   (`src/pascard/surface_bridge.ml:98-139`). The lexer emits `INTEGER_KW` and
   `BOOLEAN_KW` for those spellings (`src/pascard/lexer.mll:80-82`). Thus a
   declaration using either type fails with `PASC-P5-E010` before the scalar
   mapping is reached.
2. `v2_parse_const` requires every initializer to be the identifier `set`
   followed by parentheses (`src/pascard/surface_bridge.ml:356-378`). A
   string, integer, Boolean, or ordinary scalar expression cannot initialize a
   constant.

There is also a semantic name defect. A bare atom becomes
`Payment_key_hash_literal`, not an identifier reference
(`src/pascard/surface_bridge.ml:163-194`). Names such as `ben`, `a1`, and `a2`
are implicit byte values. A typo silently changes a policy value.

No analogous immediate keyword-token dead path was found in the other three
current parsers. AdaBasic built-in type names remain identifiers by design
(`src/adabasic/syntax.mli:21-70`;
`src/adabasic/syntax_type_parser.ml:39-43`). CardaLog converts lower-case
type-name strings explicitly (`src/cardalog/syntax.ml:432-437,702-727`).
Karda has no comparable source type-annotation production.

## Frozen-vector versus target-ABI split

The current family coverage checker contains two incompatible Spending ABIs:

- The older `context` builder constructs Spending as
  `Constr 1 [TxOutRef; TxOut]` and obtains the datum from the resolved output
  (`scripts/test/family/check_family_contract_coverage.py:547-573`).
- The canonical `v3_context` builder constructs
  `Constr 1 [TxOutRef; Maybe Datum]` and uses canonical OutputDatum, Maybe
  treasury, and interval-Bool constructors
  (`scripts/test/family/check_family_contract_coverage.py:576-616`).
- FC00, FC01, FC02, FC03, FC04, and FC07 use the older builder. Only FC05 and
  FC06 use `v3_context`
  (`scripts/test/family/check_family_contract_coverage.py:651-668`).
- The old `bound` encodes the closure field as `Constr 0 []`, while
  `v3_bound` uses `Constr 1 []` for closed=True and `Constr 0 []` for open
  (`scripts/test/family/check_family_contract_coverage.py:553-554,592-597`).
- The checker and normalized evaluator deliberately accept both layouts
  (`scripts/test/family/check_family_contract_coverage.py:826-889`), and the
  exported vector schema explicitly records the old layout as generic and
  scopes canonical V3 to FC05/FC06
  (`scripts/test/family/check_family_contract_coverage.py:1069-1083`).

This is a **correctness and ergonomics blocker**, not harmless fixture variety.
The matrix can report cross-language agreement while every implementation
agrees on a legacy teaching ABI that is not the target ledger model. The
dual-accepting evaluator can also hide frontend/backend decoders that still
expect a resolved `TxOut` or inverted interval closure flag. A source author
then sees one `ScriptContext` model while tests qualify another.

The target is unambiguous. The m8 design defines V3 Spending as
`Constr 1 [TxOutRef; Maybe Datum]`
(`lode/language-family/m8/SCRIPT-ARGUMENT-DESIGN.md:20-47`), and the narrowing
work orders require the six-way `ScriptInfo` and two-way `Maybe Datum` model
(`lode/language-family/m8/WO-PASCARD-NARROWING.md:40-72`; the AdaBasic,
Karda, and CardaLog work orders carry the same requirement). Canonical
Spending validation is already an authorized substrate direction
(`lode/language-family/GOAL-FOUR-LANGUAGE-FINAL-CLOSE.md:39-43`), although
the last implementation failed its fixed size and review gates
(`lode/language-family/m6/DECISION-FOUR-LANGUAGE-FINAL-CLOSE-2026-08-11.md:11-27`).

### Recommendation

Migrate the active FC00/01/02/03/07 Spending vectors to `v3_context` and
canonical datum/interval paths. Do **not** add legacy `TxOut`-shaped lowering
to new frontends.

The migration must be an evidence work item, not an unreviewed test rewrite:

1. keep the old vectors only in an explicit historical/legacy evidence packet;
2. make the active checker accept only canonical V3 constructors;
3. regenerate semantic and ABI case roots, source digests, and receipts;
4. rerun all four public routes, malformed/wrong-purpose cases, the native
   identity harness, PluC checks, and independent review;
5. rebind post-L4 evidence only after S-02 and the full gate pass.

This audit does not itself authorize changing the current census or its roots.
Adding compatibility lowering would deepen the wrong ABI, increase compiler
complexity, and make the future removal a public behavior break. Migrating the
vectors aligns evidence with the already selected target and keeps legacy
compatibility outside the product language.

## Language-by-language ancestor comparison

### PasCard versus Pascal

The active v2 route is readable for a few policy families, but it is not yet a
credible small Pascal. It has a program envelope, bounded sets, an action case,
and explicit Cardano requirements. It lacks active functions, procedures,
local variables, ordinary constants, records, general variants, loops, units,
and imports. Its sole parameter is synthesized as `ScriptContext`, and its
purpose parser accepts only Spending or Minting
(`src/pascard/surface_bridge.ml:473-540`).

The retired public library proves that functions, cases, and enums can work,
but product retirement makes that evidence partial rather than active language
support. The dossier expects units, records, variants, functions, pure
procedures, and bounded loops
(`lode/language-family/dossier/01-CONTEXT-DECISIONS-AND-PROVENANCE.md:92-99`;
`lode/language-family/dossier/07-PASCARD-LANGUAGE-PLAN.md:82-100,148-193`).

The current compiler is structural. FC01/FC03/FC05 and family fragments are
selected inside `compile_typed`, and non-Spending main canonical residuals are
refused (`src/pascard/canonical_v2.ml:922-1058`). The FC01 paid-output walk
passes `max_outputs:None` (`src/pascard/canonical_v2.ml:985-995`).

### AdaBasic versus its Ada/BASIC lineage

AdaBasic is closest to its intended source-language identity. `CONTRACT`,
`DIM`, `CONST`, typed functions, records, enums, structured conditionals,
selection, loops, and readable Cardano intrinsics match the stated lineage
(`lode/language-family/dossier/08-ADABASIC-LANGUAGE-PLAN.md:36-51`). It
correctly rejects weak typing, jumps, global state, implicit conversions,
floating point, and unbounded loops
(`lode/language-family/dossier/08-ADABASIC-LANGUAGE-PLAN.md:53-66`).

The gap is lowering. The context compiler accepts one exact
`WITH SCRIPT` → `WITH DATUM` → `MATCH REDEEMER` nest, selected requirements,
and Spending
(`src/adabasic/basic_context_residual.ml:71-91,146-181,308-342`). The teaching
route accepts exactly one recognized `REQUIRE` followed by `ACCEPT`
(`src/adabasic/adabasic_canonical_cli.ml:245-329`).

There is also a checked/reference semantic mismatch for `DIM`. The checker
tracks whether a binding has been assigned but does not reject a second
assignment. The reference evaluator rejects the second write with
`ABAS-EVAL-SECOND-ASSIGNMENT`. The dossier specifies pure functions with local
rebinding converted to SSA
(`lode/language-family/dossier/08-ADABASIC-LANGUAGE-PLAN.md:249-263,370-391`).
That design is not ledger mutation: each source assignment creates a fresh
internal value. Implementing it is the documented direction. Replacing it
with source-level single assignment is a breaking design change that still
needs explicit approval. Do not let the evaluator silently decide the source
language.

The worst source-sensitivity defect is `try_family_shared`. It dispatches by
contract name and inserts frozen `ben`, `1000`, `40`, and `a1`–`a3` values
(`src/adabasic/adabasic_canonical_cli.ml:337-433`).
`examples/adabasic/shared_paid_to.abas:1-6` contains only `ACCEPT`, but its
name selects paid-to lowering. This is a blocker, not an ergonomic nicety.

### Karda versus K/Q-style array languages

Karda has an attractive immutable array syntax. Projections, element
conversion, equality masks, selection, sum, membership, and Boolean
composition describe simple transaction policies concisely.
`examples/karda/shared_paid_to.karda:8-14` is the clearest successful example.

It remains far short of the repository's K/Q niche. Checked keyed arrays and
Option do not yield usable lookup lowering. Scan and alignment are rejected.
Group, join, keyed-table operations, sparse `Value` algebra, and general
higher-rank operations are absent. The generic array-live compiler recognizes
only authority-once and mint-exactly-one idioms plus conjunctions
(`src/karda/array_live.ml:153-313,339-355`). FC01 and FC05 require external
specializations and warn that source-looking datum operands are replaced by
baked values (`src/karda/surface.ml:1527-1627`).

Retiring the SQL-like tabular dialect is a reasonable product choice. It does
not remove the need for keyed axes, lookup, grouping, alignment, and bounds if
Karda is to keep its K/Q identity. Those are part of the stated design
(`lode/language-family/dossier/10-KARDA-LANGUAGE-PLAN.md:67-78,84-98,170-218`).

### CardaLog versus Prolog/Datalog

The source/check/planner/reference layers form a credible typed
Datalog/Mercury design. They model finite relations, declared modes and
determinism, set/bag multiplicity, stratified ground negation, aggregates, and
deterministic scheduling. The repository correctly excludes cut, dynamic
databases, cyclic-term unification, unbounded search, and unrestricted
recursion (`lode/language-family/dossier/09-CARDALOG-LANGUAGE-PLAN.md:45-73`).

The compiler is not general Datalog lowering. Native bounded-auth accepts
exactly one nonrecursive allow-minus-deny rule, four declarations, no queries,
no aggregate/comparison markers, and ground facts only for two inferred
relations (`src/cardalog/bounded_auth_plan.mli:1-9`;
`src/cardalog/bounded_auth_plan.ml:228-299,301-382`). Flagship routes accept
byte-identical retained canonical sources
(`src/cardalog/cardalog_tooling.ml:1153-1165,1185-1224`). Family ports
recognize a fixed list of rule shapes
(`src/cardalog/family_ports.ml:182-321,350-374`). The implementation says that
no general typed Datalog compile route exists
(`src/cardalog/surface.ml:772-782`).

Bounded recursion/closure is a legitimate future feature, not unrestricted
Prolog. The dossier proposes explicit maximum depth and finite-domain
iteration (`lode/language-family/dossier/09-CARDALOG-LANGUAGE-PLAN.md:302-327`).

## Shared holes and severity

### Blocker

1. **Multiple public language pipelines.** PasCard, Karda, and CardaLog still
   fall through between current, compatibility, scanner, and fixture grammars.
   This violates the approved one-pipeline rule.
2. **Source does not always determine semantics.** AdaBasic shared contracts
   compile by name even when the body is only `ACCEPT`. Karda FC01/FC05
   replace source-looking operands with CLI specialization values. CardaLog
   paid-sum hardcodes `"ben"` instead of extracting the source operand
   (`src/cardalog/family_ports.ml:303-311`). PasCard treats an unbound bare name
   as a PKH literal.
3. **The active evidence corpus has two Spending ABIs.** FC00/01/02/03/07
   qualify the old resolved-`TxOut` model, while FC05/06 use canonical
   `Maybe Datum`. Current agreement can therefore be agreement on the wrong
   target model.
4. **The ScriptContext/action boundary is not closed.** S-02 remains rejected,
   and combined FC05/FC06 action semantics remain the next frontend blocker.

### High

1. **No general checked-to-CPS lowering.** Each frontend owns a richer AST or
   checked core than it can compile.
2. **Resource bounds conflict with family law.** Every collection operation
   must have a static bound, protocol worst case, or explicit runtime guard
   (`lode/language-family/dossier/01-CONTEXT-DECISIONS-AND-PROVENANCE.md:75-84`).
   Counterexamples include:

   - PasCard FC01 `max_outputs:None`
     (`src/pascard/canonical_v2.ml:985-995`).
   - AdaBasic signer count `max_signatories:None`
     (`src/adabasic/adabasic_canonical_cli.ml:403-415`).
   - Karda array-live explicitly defaults to unbounded walks
     (`src/karda/array_live.mli:6-13`; `src/karda/array_live.ml:357-359`).
   - CardaLog omits the signatory maximum although its plan records one
     (`src/cardalog/bounded_auth_cps.ml:63-74`).
   - PasCard publicly exposes a recursive sum compiler with no maximum guard
     (`src/pascard/pascard.mli:440-461`).
3. **No coherent name/literal/constant model.** Chain identities, source
   variables, symbolic atoms, and teaching strings are conflated.
4. **Purpose coverage is declarative more often than usable.**
   `Backend_input.purpose` is metadata-only
   (`src/backend/backend_input.mli:41-49`) and is not read by
   `Compile.compile_from_cps`. Substrate enums and metadata for six V3
   purposes do not imply enforcement. Each emitted route must insert a real
   purpose gate and reject the other five ScriptInfo constructors in runtime
   tests.
5. **No uniform structured diagnostic API.** Karda's established public
   compiler raises `Invalid_argument`, and its additive wrapper recovers codes
   and locations by parsing strings
   (`src/karda/surface.ml:1747-1767,1810-1888`). PasCard and Karda CLI `check`
   compile instead of reporting a distinct static-check boundary.
6. **General Data/Constr serialization is absent.** Existing codecs are
   fixture or special-route codecs. PasCard documents `Host_codec` as
   fixture/reference only (`src/pascard/pascard.mli:294-318`).

### Medium

- Active typed pure functions for PasCard and general function lowering for
  AdaBasic.
- Bounded collections and exhaustive Option/variant handling.
- Karda lookup, Boolean reductions, scan, alignment, grouping, and keyed-array
  lowering.
- CardaLog finite acyclic rule lowering, aggregates, bags, then explicit
  bounded closure.
- Formatter/parse/check/compile command parity.
- A small LSP/editor diagnostic seam. Its existing `done` state is a documented
  multi-year deferral
  (`lode/language-family/NEXT-BACKLOG-STATUS.md:22,35-36`).
- Deterministic fixed-point numeric support where a contract needs it.

### Low

- Tuples where named records are not clearer.
- Pascal/Ada procedure sugar after pure functions are complete.
- Reversible Karda glyph rendering.
- Convenience syntax that does not add semantic power.

## Recommended semantics

### Names, bindings, and constants

Use one family-wide semantic rule: an identifier denotes a declared binding; a
quoted literal denotes a value. An unknown identifier is an error. Do not
silently reinterpret it as PKH bytes.

For PasCard, make scalar constants first-class:

```pascal
const ben: PaymentKeyHash =
  "00112233445566778899aabbccddeeff00112233445566778899aabb";
const deadline: PosixTime = 1000;
const minimum: Lovelace = 40;
```

Implement separate scalar and set initializers. Resolve `Identifier` through
lexical scope. Decode `PaymentKeyHash` from exactly 56 hexadecimal characters
to 28 bytes. Fix `INTEGER_KW`/`BOOLEAN_KW` in `v2_type_ref`.

For AdaBasic, add an optional explicit type without losing approachable syntax:

```basic
CONST Ben AS PaymentKeyHash = "..."
CONST Minimum AS Lovelace = 40
```

Lower resolved constants from checked core. Never select semantics from the
contract name.

For Karda, retain immutable bindings and add explicit nominal construction or
annotation, for example a checked `payment_key_hash' "56hex"` scalar
constructor. Avoid context-sensitive conversion of every string to a
credential.

For CardaLog, keep atoms as symbolic nominal values for relational modelling.
Require quoted exact-width values for chain-facing `payment_key_hash` facts,
or add an explicit compile-time parameter relation. Do not encode the atom
spelling `alice` as ledger bytes in a product artifact.

Changing current bare-name semantics is source-breaking. Introduce strict
semantics in a new language version or migration phase, warn on old meanings,
migrate examples, and remove only after explicit approval.

### Numeric design

- Standardize source and checked-core `Integer` on arbitrary-precision `Z`.
- Treat `Lovelace`, `PosixTime`, `Quantity`, and similar types as nominal
  integer types, not widths.
- Do not add `Float`. It is unsuitable for deterministic UPLC contracts, and
  AdaBasic already excludes it
  (`lode/language-family/dossier/08-ADABASIC-LANGUAGE-PLAN.md:152-165`).
- If business contracts require decimals, add `Decimal<scale>` or
  `Fixed<scale>` represented as a scaled Integer. Put scale in the type.
  Require explicit cross-scale conversion, division mode, and rounding. Do not
  permit locale-dependent literals or implicit Integer/Decimal conversion.
- Delay conversion to OCaml `int` until a backend field truly requires a
  bounded host integer, and issue a located range error first.

### Shared scalar and chain types

Share semantic laws, not spellings. Each frontend should expose
arbitrary-precision `Integer`, `Boolean`, `Unit`, distinct `Bytes` and UTF-8
`Text`, and nominal `Lovelace`, `Quantity`, and `PosixTime`. Chain-facing values
need explicit checked types such as `PaymentKeyHash`, `ScriptHash`, `TxId`,
`TxOutRef`, `PolicyId`, `TokenName`, `Credential`, and `Address`. Conversions
must be explicit and exact-width failures must have source locations.

### Cryptography

Expose actual UPLC V3 primitives through typed, fail-closed interfaces rather
than policy-name recognizers or host precomputation. The shared catalogue
should cover SHA2-256, SHA3-256, Blake2b-224/256, Ed25519 verification,
ECDSA/Schnorr secp256k1 verification, safe BLS12-381 wrappers, and
`serialiseData` where appropriate. Wrong key, signature, digest, or point
lengths need located compile diagnostics when statically known and fail-closed
runtime behavior otherwise. Do not hand-roll cryptography.

### Functions and subroutines

Ship pure, typed, nonrecursive functions first. Check lexical scope and
call-graph cycles, then statically inline or lower them to CPS. AdaBasic already
has most checker/reference work. PasCard's retired route supplies useful
implementation evidence.

PasCard and AdaBasic can later add statement procedures with typed `in`/`out`
modes, no aliasing, no hidden state, and static inlining. Karda should use named
array expressions, not imperative procedures. CardaLog already has rules and
should not add procedure syntax.

Do not add unrestricted recursion. Use bounded folds, bounded closure, or
statically rejected call cycles.

### Collections

Use shared semantic laws, not identical syntax:

- bounds are part of a declared type, decoder, or explicit runtime guard;
- overflow fails closed and is visible in validator semantics;
- `Option<T>` replaces ambient null;
- user `Data`/`Constr` layouts have a locked schema and exact decoder
  diagnostics.

Priority by language:

- PasCard: bounded List/Set/Map, Option, variants, exhaustive case, and bounded
  `for`.
- AdaBasic: finish bounded List lowering, then Map/Set/Option and record/Constr
  lowering.
- Karda: lower the operations already checked—lookup/Option and Boolean
  reductions—then scan, alignment, grouping, and keyed arrays with explicit
  axis bounds.
- CardaLog: relations remain the collection abstraction; implement generic
  finite acyclic rules and bounded aggregates before closure.
- Prefer named records over positional tuples for audit-facing contract data.

### Diagnostics

Adopt one structured result for parser, checker, lowerer, and backend:

- stable code and severity;
- filename and exact span;
- phase/origin;
- related spans;
- optional fix-it;
- no grammar fallback after ownership is established.

`parse`, `check`, and `compile` must remain distinct. A program may check
successfully while lowering reports that construct X has no compiler
implementation. It must not be rejected by `check` merely because no artifact
exists.

Likewise, `eval` must accept a retained artifact plus the exact serialized
`ScriptContext`/arguments under test. The current fixed teaching fixtures (and
CardaLog's signer-only bounded-auth input) are useful test seams, not a general
user evaluation route.

For Karda, make `compile_located` the additive supported API, add filename to
`Syntax.span`, and deprecate `compile_auto`. Do not change its return type in
place.

## Documentation drift

- PasCard README says only three files are compiled and v2 is the only path
  (`examples/pascard/README.md:3-12,31-58`), but four top-level
  `shared_*.pascard` files also exist and the Make target compiles every
  top-level file (`Makefile:225-232`). Public compile still has fallback
  routes. `Surface_ast` also says it is not consumed by parser/lowerer/CLI,
  which is false (`src/pascard/surface_ast.mli:1-5`).
- AdaBasic README is primarily the retired `PROGRAM`, host-fold, MAP, and
  optional-`END IF` story and names files now under `legacy/`
  (`examples/adabasic/README.md:1-17,78-154`). The CLI rejects `PROGRAM` and
  uses canonical `CONTRACT` (`src/adabasic/adabasic_main.ml:20-28,153-173`).
- Karda's facade advertises vector-leg sugar as a public fallback
  (`src/karda/karda.mli:1-22`), contrary to the canonical-array-only policy.
  The examples README documents dispatch through vector legs
  (`examples/karda/README.md:19-25`).
- CardaLog's facade header says `No surface syntax, no product semantics`
  (`src/cardalog/cardalog.mli:1-5`) despite exported typed syntax/planning and
  a CLI. Its README says every no-flag command uses bounded-auth and lists only
  two examples (`examples/cardalog/README.md:6-23`), but default compile falls
  back to family ports and Make compiles every top-level `.clog`
  (`Makefile:287-294`).
- `GOAL-FOUR-LANGUAGES-COMPLETE.md` says `OPEN` (`:1-12`), while
  `LANGUAGE-READINESS.md:14` describes it as a closed historical goal. The live
  ledger, not either summary phrase, must drive current claims.
- The family coverage report presents one generic Spending shape in prose
  while the checker internally owns dual legacy/canonical layouts
  (`scripts/test/family/check_family_contract_coverage.py:1069-1083`).

## Staged programme

1. **Route truth — blocker.** Remove silent fallback from each current CLI.
   Generate a support manifest from the actual parser/check/lowering route.
   Label examples and tests as end-to-end, check-only, fixture, or historical.
2. **Target ABI and binding truth — blocker/high.** Close S-02. Migrate active
   frozen vectors to canonical V3 rather than add legacy lowering. Fix PasCard
   scalar constants and type-token handling. Remove compile-by-name and
   body-ignoring behavior. Enforce exact typed chain literals. Add mutation and
   source-sensitivity tests: changing a relevant source literal must change
   artifact behavior.
3. **General checked-core lowering — high.**

   - PasCard: scalar bindings, if/case, pure functions, bounded lists.
   - AdaBasic: existing statements/types/functions/lists.
   - Karda: all currently checked operations, starting with lookup/Option and
     Boolean reductions.
   - CardaLog: finite acyclic rules, ground NAF, and bounded Count/Sum.

4. **ABI, purposes, and bounds — high.** Provide one shared typed
   `ScriptContext` projection catalogue, require explicit maximums for every
   list walk, and add user-visible Data/Constr schema conversion. Claim a
   purpose only when its full source → decoder → artifact → accept/reject route
   exists.
5. **Ergonomics — medium.** Pure functions, bounded collection syntax,
   optional fixed-point, command parity, formatter/editor support.
6. **Evidence — continuous high.** Every supported construct needs positive
   and negative tests through the exact public route, source-sensitivity
   mutants, accept/reject evaluation of the same artifact, deterministic
   artifact/map checks, and cost/bound evidence.

## Approval-gated breaks

Do not infer approval for these changes from this report:

1. Removing `Pascard.surface_version`, V1 parse modules, AdaBasic `Surface`,
   Karda vector routes, or CardaLog legacy `Surface` breaks installed OCaml
   callers. Source/CLI retirement is approved, but installed-library removal
   still needs a versioned deprecation or explicit API review.
2. Changing bare identifiers from implicit PKH/nominal literals to binding
   lookup breaks current PasCard, Karda, and CardaLog teaching examples.
3. Changing Karda `compile_auto` from exception to `result` is explicitly a
   public breaking change (`src/karda/surface.ml:1747-1759`). Add a new
   result-returning entry point and deprecate the old one first.
4. Making collection bounds mandatory breaks sources that rely on unbounded
   fragment walks.
5. General AdaBasic lowering changes artifact bytes and costs even when the
   source/API remains compatible. Treat fingerprints and deployment artifacts
   as a reviewed release change.
6. Broadening CardaLog's default from bounded-auth/special recognizers to
   general finite Datalog changes which programs compile and can change command
   output. Add an explicit route first unless the product owner approves a
   default change.
7. Typed constant syntax is additive. Making annotations mandatory or removing
   legacy literal inference is breaking.
8. Replacing current frozen vectors changes semantic/ABI roots and invalidates
   evidence bound to them. Canonical V3 is the authorized target, but evidence
   migration and requalification still require the current gate and review
   process.

## Sensible exclusions

These are not ergonomic holes for deterministic, total, resource-bounded UPLC
contracts:

- unrestricted I/O and files;
- pointers and unsafe reflection;
- dynamic loading or runtime `eval`;
- global mutable ledger state;
- exceptions as non-local control flow;
- floating point;
- unrestricted recursion;
- Prolog cut, dynamic databases, and unbounded search;
- Karda ambient null, implicit alignment, and unbounded rank growth;
- complete ISO Pascal, Ada, BASIC, Prolog, K, or q compatibility.

The dossier explicitly rejects these features
(`lode/language-family/dossier/01-CONTEXT-DECISIONS-AND-PROVENANCE.md:75-88`).

Midnight is not a current four-frontend requirement. The repository keeps it
as a later target-neutral programme while these frontends target Cardano UPLC
V3 first
(`lode/language-family/dossier/01-CONTEXT-DECISIONS-AND-PROVENANCE.md:86-88,131-140`).
