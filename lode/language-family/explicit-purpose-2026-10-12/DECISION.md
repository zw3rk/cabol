# Explicit script purpose — decision record

Date: 2026-10-12. Decided by the user in session. Origin: contract review
comment CR-0001 (`lode/contract-review/comments.jsonl`), which asked why the
AdaBasic always-accept sample names a purpose.

Status: decided, not implemented. Work orders: `work-orders/WO-EP-*.md`.
Goal for the implementing session: `../EXPLICIT-PURPOSE-2026-10-12.goal`.
Dispatch only after residual-closure R3 wave 2 is merged or closed (user
decision). Measured at HEAD `d7605a38f`. No build or test was run for this
record.

## The model

A Plutus V3 script receives one argument,
`ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo]`. Only `ScriptInfo`
differs by purpose (Minting 0, Spending 1, Rewarding 2, Certifying 3,
Voting 4, Proposing 5; `src/kernel/script_context.mli`).

**The purpose of a validator is the shape of `ScriptInfo` that it requires.**
The shape check is also the role restriction: a validator that requires the
spending shape rejects every other shape, so its hash cannot serve as a
minting policy. That check is the S-02 purpose gate
(`src/backend/purpose_gate.mli`).

## Rules

- **R1. No purpose stated: no context.** The validator cannot read `TxInfo`,
  the redeemer, or `ScriptInfo`. It accepts or rejects in any role. The
  compiled script has no purpose gate and decodes nothing.
- **R2. Purpose "any": the raw context.** The validator may read `TxInfo` and
  the redeemer. `ScriptInfo` is an unnarrowed value. Purpose-specific data
  (datum, own input, policy id, credential, certificate, voter, proposal) is
  readable only after the program narrows `ScriptInfo`. The compiled script
  has no purpose gate and runs in any role.
- **R3. No implicit purpose.** No compiler assumes spending. A
  purpose-specific read without a stated or inferable purpose is a located
  compile error.
- **R4. One statement per language.** The purpose is stated in the form the
  language already uses (table below). Where a language has two statements of
  the purpose, they must agree; a mismatch is a located compile error.

| Language | How the purpose is stated |
|---|---|
| CABOL | `SCRIPT-PURPOSE.` paragraph, and a named tag on the script-info group |
| AdaBasic | the purpose line, `SPENDING CONTEXT Ctx` |
| Karda | the combinator, `PlutusV3.spendingValidator[…]` |
| PasCard | inferred: the cast `as PlutusV3.SpendingScript`, or a datum read |
| CardaLog | inferred by unification: the head pattern, or a reserved relation |

**Inference** (PasCard, CardaLog, the older Karda surface): the purpose is the
one that the program's casts, patterns and purpose-specific reads require. A
program that requires none runs in any role (R2), or has no context (R1).

The user rejected two more verbose forms: a mandatory `purpose` line in
PasCard, and a mandatory `minting_script(Policy)` head in CardaLog.

## Layout

Each language shows always-accept (R1), a time lock for any role (R2), and
the vesting claim for spending. "exists" is a locked spelling of today; "new"
exists in no compiler yet.

### CABOL

```
      * R1, new: no paragraph, no LINKAGE context, no USING.
       PROCEDURE DIVISION.
       MAIN.
           ACCEPT.
       END CONTRACT ALWAYS-ACCEPT.
```

```
      * R2, new: SCRIPT-PURPOSE. ANY. and an untagged script-info item.
       IDENTIFICATION DIVISION.
       CONTRACT-ID. TIME-LOCK.
       SCRIPT-PURPOSE. ANY.
      * ...
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
          02 TX-INFO           USAGE DATA TAG 0.
      *      ... the TxInfo fields, as in the locked fixture
             03 TIME-RANGE     USAGE POSIX-TIME-RANGE.
          02 REDEEMER          USAGE DATA.
          02 SCRIPT-INFO       USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN.
           VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT
               IS AT OR AFTER UNLOCK-TIME
           ACCEPT.
```

```
      * Named purpose: the paragraph, and the tag by name (both new here).
       IDENTIFICATION DIVISION.
       CONTRACT-ID. FAMILY-VESTING-CLAIM.
       SCRIPT-PURPOSE. SPENDING.
      * ...
          02 SPENDING-INFO     USAGE DATA TAG SPENDING.
             03 SPENDING-REF   USAGE DATA TAG 0.
             03 VESTING-DATUM  USAGE DATA TAG 0 OPTIONAL.
```

### AdaBasic

```
' R1, new
VALIDATOR Main
    ACCEPT
END VALIDATOR
```

```
' R2, new: ANY CONTEXT
VALIDATOR Main
    ANY CONTEXT Ctx
    REQUIRE Ctx.ValidityStart >= 1790000000
    ACCEPT
END VALIDATOR
```

```
' Named purpose, exists
VALIDATOR Claim
    SPENDING CONTEXT Ctx
    DIM ClaimDatum AS VestingDatum = Ctx.Datum
    REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers
    REQUIRE Ctx.ValidityStart >= ClaimDatum.Deadline
    ACCEPT
END VALIDATOR
```

### PasCard

```
(* R1, new: no params *)
program AlwaysAccept;
plutus v3;
begin
  accept
end.
```

```
(* R2: the spelling exists; the any-role meaning is new *)
program TimeLock;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(StartsAtOrAfter(ctx.TxInfo.Validity, 1790000000));
  accept
end.
```

```
(* Named purpose, exists: the cast states it *)
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
```

### Karda

```
/ R1, new: validator, a lambda with no parameters
alwaysAccept:{[] 1b};
compiledValidator:PlutusV3.validator[alwaysAccept];
```

```
/ R2, new: anyValidator, a lambda over the raw context
timeLock:{[ctx]
  require["too early";ctx[`tx;`validity;`from]>=1790000000];
  1b
 };
compiledValidator:PlutusV3.anyValidator[timeLock];
```

```
/ Named purpose, exists
compiledValidator:PlutusV3.spendingValidator[
  VestingDatumV1.VestingDatum;
  claimLogic
 ];
```

### CardaLog

```
% R1, new
main(_).
```

```
% R2: the checker accepts an unmatched script info today
main(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-
    tx_validity_start(TxInfo, From),
    From >= 1790000000.
```

```
% Named purpose, exists: the head pattern destructures the script info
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

```
% Named purpose, new: the same destructuring for minting. The head binds
% the policy id. The mint relation's exact signature is the lane's to settle.
mint(
    script_context(
        TxInfo,
        _Redeemer,
        minting_script(Policy)
    )
) :-
    tx_mint_asset(TxInfo, Policy, _Token, Quantity),
    Quantity >= 1.
```

## Standard library, not compiler (decided 2026-10-12)

The Plutus V3 schema and the purpose relations belong in the CardaLog
standard library module `cardano_plutus_v3`. They must not be hard-coded in
the checker or the compiler.

Today they are hard-coded: the locked checker holds a fixed list of schema
terms and relations, and `cardano_plutus_v3` is a module name, not a file.

### Terms and relations

- **A term is data.** `minting_script(Policy)` inside an argument is a shape,
  like a named tuple. Clauses cannot define it. It is declared as data, and
  writing it as a pattern destructures: "this argument must have that shape;
  call its field `Policy`".
- **A relation is what clauses define.** `tx_signer(TxInfo, Key)` is a
  relation. Clauses can use terms; they cannot create them.

### What the library holds

**1. A data declaration for the schema.** It lists the shapes of the script
info and states how each is encoded on chain (the Plutus Data constructor
index and the field types). This is the part the library must have.

**2. Optional helper relations.** Each is a fact whose head contains a
pattern. That is how a logic language writes a function by pattern matching.
`_` means "any value, not used".

```
mint_policy_id(script_context(_, _, minting_script(Policy)), Policy).
```

Read: `mint_policy_id(Context, Policy)` holds when the third field of
`Context` is `minting_script(Policy)`. For a minting context it gives the
policy id. For any other context it has no solution, so the validator
rejects.

```
purpose(script_context(_, _, minting_script(_)), minting).
```

Read: the purpose of a context whose third field is a `minting_script` is
`minting`.

Once the term is declared, these two validators are the same check:

```
% destructure in the head
mint(script_context(TxInfo, _, minting_script(Policy))) :- ...

% or call the helper relation
mint(Context) :- mint_policy_id(Context, Policy), ...
```

### What EP-F1 needs

This is follow-up work (EP-F1) with its own work order,
`work-orders/WO-EP-F1-CARDALOG-LIBRARY.md`. It is not part of the five
explicit-purpose work orders. Until it lands, new schema knowledge goes into
the one existing table, not into scattered special cases, so that it can move
into the module later.

**Dispatch (user-directed, 2026-10-12).** The user asked, verbatim: "Could we
prepare this as a full work order, and hand this off to `muse` cli in a
separate worktree to fully implement, and then have use review the work, and
fixup the remaining issues with a sonnet-5.5 subagent?" So, for this lane
only:

- **Implementation:** the `muse` CLI (provider `meta`, model
  `muse-spark-1.3-contributor`, effort `max`, from the user's muse settings),
  in the worktree `/Users/angerman/Projects/zw3rk/cabol-ep-cardalog-lib` on
  branch `family/ep-cardalog-lib`.
- **Review:** the controller session (Claude Opus 5.5), which is not the
  author.
- **Fix-up:** a Claude Sonnet 5.5 subagent in the same worktree.

The base includes the CardaLog wave-2 lane (XL, merged at `61f4c951f`). This
does not change the provider rules of any other campaign.

**Language pieces the library needs** (the first is decided, the rest are
open):

- **Data declarations in source:** the `:- constructor` form below.
- **Named types with no on-chain wrapper.** A key hash is plain bytes on
  chain, so `:- constructor`, which always states a constructor index, cannot
  declare it. The checker special-cases this today: `pkh/1` is a "typed
  constant" in its schema list (`src/cardalog/locked_surface.ml:804-808`).
  The library needs a second directive, for example
  `:- scalar(payment_key_hash, bytes).` (a sketch, not decided).
- **Lists and maps with bounded traversal.** The signatories are a list and
  a value is a map of maps. `tx_signer(TxInfo, Key)` means "Key is a member
  of the signatory list". To write it as a library clause, the language needs
  a list type and a bounded membership primitive. The original plan drafted
  this as `set<T, max N>` and `bag<T, max N>`.
- **Patterns in the heads of helper clauses.** The checker allows the schema
  patterns in the exported validator's head. Helper clauses were not checked
  in detail for this record.
- **A declaration for primitives.** The bottom layer cannot be written in
  CardaLog: comparisons, arithmetic, hashes, signature checks and Plutus Data
  decoding are UPLC builtins. The library needs a way to declare a relation
  as one builtin, with its modes and determinism, so that the compiler holds
  one small primitive table and nothing else.

Without the second and third pieces, only the script-info shapes can move
into the library. The key-hash types and the transaction relations would
stay in the compiler.

**Compiler pieces** (analysis of 2026-10-12, not decided):

- **General lowering.** Today `cardalog compile` matches a list of program
  shapes (`src/cardalog/family_ports.ml`) and refuses every locked module
  (`CLOG-LOCKED-ROUTE`). A library needs clauses compiled in general: a head
  pattern becomes decode-and-check, a `semidet` goal a test, a `nondet` goal
  over a bounded collection a bounded search, an aggregate a fold, and a
  helper relation is inlined (there is no recursion).
- **Modules that resolve to files,** with the library shipped beside the
  compiler.
- **One checker for user and library code,** with no reserved-name special
  cases.
- **The library version in the artifact.** The script hash depends on the
  library text.

**What exists to build on:** the planner (modes, strata, a mode-safe
schedule), helper-rule unfolding, and the shared backend fragments.

**There is no oracle for locked modules.** No executor reads a locked module.
The reference executor runs the older typed surface on fact tables, not on a
script context. Expected verdicts come from hand-written cases on concrete
contexts and from the artifacts of today's shape matchers for the same
policy.

**Datum schemas do not exist either.** The checker infers datum field types
from use and pins no constructor index. The corpus imports 79 datum modules
that exist nowhere (measured 2026-10-12: 154 files, 80 distinct imports, one
of them `cardano_plutus_v3`). EP-F1 writes one, for the locked fixture. A
program whose datum module is missing checks as today and does not compile.

**One recorded design changes.** Register rule CLG-25 stages the lowering of
locked modules in four steps. Its step 2 pins the semantics of the 22
imported relations in a compiler table. Under this decision those semantics
move into library clauses over the primitives, so CLG-25 needs a revision
before it is built.

### The declaration syntax (decided 2026-10-12)

Data is declared with one Prolog-shaped directive per shape:

```
:- constructor(script_info, 0, minting_script(currency_symbol)).
:- constructor(script_info, 1, spending_script(tx_out_ref, maybe(datum))).
:- constructor(script_info, 2, rewarding_script(credential)).

:- constructor(maybe(T), 0, just(T)).
:- constructor(maybe(T), 1, nothing).
```

`:- constructor(Type, Index, Term).` reads: `Term` is a shape of `Type`, and
on chain it is the Plutus Data constructor `Index` with these field types in
this order.

Rules of the form:

- **The index is written, never derived from order.** The ledger fixes it,
  and order would get it wrong: Plutus encodes `just` as 0 and `nothing` as 1
  (`src/common/plutus_v3.ml:134-138`), the reverse of the usual declaration
  order.
- **A type is closed in its module.** All constructors of a type are declared
  in one module. The compiler treats the set as complete there, so it can
  report a validator that misses a shape. Two constructors of one type cannot
  share an index.
- **Fields are positional,** as the head patterns already are
  (`vesting_datum(Beneficiary, Deadline)`). The form has no field names.
- **Every declared type is on-chain data.** The index makes it encodable, so
  the form needs no `deriving` clause.

This syntax is not built. It is the form to use when EP-F1 is built.

Two alternatives were considered and not chosen:

```
% A. The original plan (dossier 09, section 6.2). Never built.
data script_info =
    minting_script(policy_id)
  | spending_script(output_ref, option<datum>)
  | rewarding_script(credential)
  deriving plutus_data.
```

A shows the whole type in one statement, in the notation Cardano developers
know from Haskell and Aiken, has braces for named fields, and makes the
on-chain encoding an opt-in. Against it: it is not Prolog syntax, so the
parser needs a second grammar, and it takes the index from the order.

```
% B. Mercury style.
:- type script_info
    --->  minting_script(currency_symbol)
    ;     spending_script(tx_out_ref, maybe(datum))
    ;     rewarding_script(credential).
```

B also shows the whole type in one statement and is a valid Prolog term.
Against it: the locked design forbids Mercury declaration grammar (LD-D3,
register CLG-12), it takes the index from the order, and it does not state
the encoding.

The same question exists for the `PlutusV3` modules of the other languages
(`uses PlutusV3`, ``imports:`PlutusV3``, `USES`). That is not decided here.

## What this replaces

- The CABOL default: a missing `SCRIPT-PURPOSE.` paragraph means spending
  (`src/parser/parser.mly:432-437`).
- The PasCard default: no purpose means spending
  (`src/pascard/canonical_v2.ml:1722-1729`).
- Spending defaults in older strata, to be checked by each lane for reach
  from a public route: `src/adabasic/basic_ir.ml:1298`,
  `src/karda/array_core.ml:2511`.
- The September rule for locked CABOL that the paragraph "cannot accompany
  this linkage description" (register `sections/cabol.md:67-79`, Phase 8
  LD-C3). It is reversed: the paragraph is required.
- The AdaBasic rule that a validator must name a purpose (`ABAS-E2101`).

Unchanged: the S-02 gate for every named purpose; `ABAS-E2402` (a named
MINTING validator with no mint requirement stays refused); FAM-2 (identity
comes from the context, never from a literal).

## Measured impact

| Language | Finding |
|---|---|
| CABOL | 187 files have no paragraph: 154 corpus, 26 `test/contracts`, 7 `test/family` (the locked fixture is one). 25 corpus files state a non-spending purpose by tag (21 minting, 2 rewarding, 1 voting, 1 proposing) and are compiled as spending today. `CU-201-nft-mint.cabol` is refused for that reason. |
| PasCard | 52 files have no purpose line. By what the body reads: 25 the datum (spending), 19 only the transaction or redeemer (any role; spending-only today), 8 nothing. |
| Karda | Outside the corpus, 18 older-surface files have no `purpose:` header: about 7 read the datum or script info, about 10 read only the transaction or redeemer, 1 reads nothing. |
| CardaLog | Outside the corpus, 21 older-surface files: 3 state a purpose, about 3 read the datum or mint, about 13 read only the transaction or redeemer, 2 read nothing. |
| AdaBasic | No file changes meaning: a purpose is mandatory today. |

The Karda and CardaLog rows are regular-expression estimates. Each lane
produces the exact list.

## Behaviour changes

Approved by the user on 2026-10-12:

1. The locked CABOL fixture changes (paragraph and named tag). Its digest
   pins and the Phase 8 authority text follow.
2. The 19 PasCard files that read only the transaction or redeemer become
   any-role.

3. The same consequence for the older Karda surface (about 10 files) and
   the older CardaLog surfaces (about 13 files).

## Controller-owned steps

- **Locked CABOL fixture.** The five fixtures are generated from
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (`scripts/test/family/check_locked_fc01_sources.py`). Change the authority
  text, regenerate, and update the pins:
  `test/family/locked_fc01/manifest.json`,
  `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json`
  (`locked_fixture_digests`),
  `lode/language-family/residual-closure-2026-10-05/fixture-pins-stage0.txt`.
- **Corpus ledger.** `coverage.jsonl` holds an artifact digest per row. The
  154 CABOL rows change; re-baseline them and the route sweep.
- **Registers.** Amend the purpose rules in
  `lode/language-family/corpus-translation-2026-09-17/sections/*.md`.
- **Shared AST.** The CABOL purpose type lives in `src/common/ast.ml(i)`,
  outside a frontend lane's write list.
- **Sequencing.** The residual-closure wave-2 lanes (`family/x?-res01`) work
  on the same purpose boundaries, and that goal freezes the five fixtures.
  The user decided: dispatch these work orders only after wave 2.
- **Blaster.** The 24 defect fixtures already carry the paragraph, so their
  text does not change. A parser or transform change still starts a new proof
  revision.

## Rules for every lane

- Work in an isolated worktree on a `family/ep-<language>` branch. Write only
  inside the listed paths.
- For each new form add a failing case and a passing case. Evaluate compiled
  scripts on concrete V3 contexts: R1 and R2 scripts accept under all six
  purposes; a named purpose accepts under its own and rejects each other and
  a malformed `ScriptInfo`.
- Diagnostics are located and carry stable codes.
- Change a pinned test only where this record changes behaviour. List each
  change in the lane report.
- Do not edit the shared substrate (`src/kernel`, `src/backend`,
  `src/common`). If the work needs it, stop and report.
- Report to `lanes/EP-<LANGUAGE>-REPORT.md` in this folder: what shipped, what
  was refused, exact file lists, and the commands run with their results.

## Open points

- **Role branching under R2.** AdaBasic and Karda have no locked construct to
  narrow a raw `ScriptInfo`. The work orders ship R2 without it and ask for a
  proposal. CABOL (`EVALUATE MATCHING`), PasCard (the cast) and CardaLog (head
  patterns) have one.
- **EP-F1, CardaLog library.** Move the schema terms and purpose relations
  into a real `cardano_plutus_v3` module (see "Standard library, not
  compiler"). Needs a module system first.
