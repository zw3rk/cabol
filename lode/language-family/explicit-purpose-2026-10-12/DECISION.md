# Explicit script purpose — decision record

Date: 2026-10-12. Decided by the user in session. Origin: contract review
comment CR-0001 (`lode/contract-review/comments.jsonl`), which asked why the
AdaBasic always-accept sample names a purpose.

Status: decided; implementation is running in five lanes (see "Status").
Work orders: `work-orders/WO-EP-*.md`, with shared rules in
`work-orders/LANE-RULES.md`. The first measurements were taken at HEAD
`d7605a38f`; the reviews of 2026-10-12 at `9a1a4a52c`.

## Status

On 2026-10-12 the user asked to hand the work to the `muse` CLI: one lane per
language, each in its own worktree, each to implement its work order in full.
The controller session reviews each branch; a Sonnet 5.5 subagent fixes what
the review finds. Nothing is merged without the user's word.

| Lane | Work order | Branch | State on 2026-10-12 |
|---|---|---|---|
| CardaLog | `WO-EP-F1-CARDALOG-LIBRARY.md` | `family/ep-cardalog-lib` | lane ended 17:46 with status DONE (22 commits, signed by the controller). Reviewed by Claude Opus 5.5: all four milestones hold, no defect found; the library text drives the compiler. Corpus `compile` went from 0 to 60 of 154 (33 are reject-all skeletons; the 27 policies have no value-level check yet). A Claude Sonnet 5.5 subagent turned the review probes into tests (head `243e68083`). Merged; on the integration branch since 2026-10-13 (`295f9c27e`). |
| Karda | `WO-EP-KARDA.md` | `family/ep-karda` | lane ended 17:15 with status DONE (15 commits). Reviewed by Claude Opus 5.5: milestones 1 to 3 held; in milestone 4 the library lambdas did not run, and `mintingValidator` took its purpose from the user's record. A Claude Sonnet 5.5 subagent fixed all five findings by 18:42; the controller verified them by probe (head `e2be3685a`, all commits signed): the lambdas run for all eight combinators, `mintingValidator` accepts only a minting context, suite green (1,394 tests), baseline identical, `locked_*.ml` 5,460 to 4,947 lines, fixture UPLC 50,583 to 63,184 bytes. Merged; on the integration branch since 2026-10-13 (`295f9c27e`). |
| CABOL | `WO-EP-CABOL.md` | `family/ep-cabol` | the lane reported all five milestones done on 2026-10-13 at 00:58 (35 commits, signed by the controller). Reviewed by Claude Opus 5.5 at `13b348f85`: milestones 1, 2, 3 and 5 held; milestone 4 held for its listed checks; five defects (C-1 to C-5 in the lane report). A Claude Sonnet 5.5 subagent fixed all five by 02:42; the controller verified them by probe (head `47b808f44`, 43 commits, all signed): qualified reads of script-info items work, a malformed Nothing rejects, child i of a purpose-tagged group is field i (new code `PURP006` for a wrong child count), a no-purpose program cannot read the raw argument, and the 116 older-text non-spending programs have the base bytes again. Corpus `compile` 7 to 137 of 154 (CU-229 not confirmed; the new files have no value-level check yet). Suite green except one failure that predates the lane (2,337 tests). The fix for qualified reads also corrects two older test contracts that rejected every datum at base. Merged; on the integration branch since 2026-10-13 (`295f9c27e`). |
| AdaBasic | `WO-EP-ADABASIC.md` | `family/ep-adabasic` | two muse runs (13:50 to 17:50, 18:01 to 19:47), each reviewed by Claude Opus 5.5. The second run fixed the two findings of the first review (five named purposes missing from the general lowering; two malformed contexts accepted) and delivered milestones 4 and 5. A Claude Sonnet 5.5 subagent fixed the five findings of the second review by 21:10; the controller verified them by probe (head `0cd4442ec`, all commits signed): `format` gives the locked fixture back byte for byte and loses no comment, the library file `PlutusV3.abas` drives the compiler, suite green except one failure that predates the lane (1,083 tests), corpus `check` 36 to 47 and `compile` 0 to 47 (36 reject-all skeletons), UPLC of older programs unchanged. Merged; on the integration branch since 2026-10-13 (`295f9c27e`). |
| PasCard | `WO-EP-PASCARD.md` | `family/ep-pascard` | the loop ran from about 15:20 to 21:17 and ended with status BLOCKED on one clause of milestone 4. Reviewed by Claude Opus 5.5: milestones 1 to 3 hold; in milestone 4 the text of `PlutusV3.pasunit` drives the compiler. A Claude Sonnet 5.5 subagent fixed the four findings by 21:52 (`StartsAfter` removed from the locked surface; `pascard parse` uses the new parser; the unit text is generated from the files; one dispatch gap closed); the controller verified them by probe (head `287036620`, all commits signed). Purpose matrix verified by evaluation; 155 programs give identical UPLC before and after the fix-up; the 14 corpus files with a written purpose now check it; suite green except two size pins that fail the same way in the integration build (1,203 tests). On 2026-10-13 the user approved the deletion of the old state machine: the one-line in-file spelling `type X record f:T g:T` of the locked shape is retired (a Pascal-style in-file record and the unit stay). Reason: on that route the cast was not fully checked (7 of 13 malformed datum and reference shapes were accepted). A Claude Sonnet 5.5 subagent did the deletion (`parser.mly` 3,846 to 3,331 lines); the controller verified it (head `eedb83eb8`, 30 commits, all signed): all 277 PasCard sources give the same check result, compile result, first diagnostic and UPLC as before the deletion; the retired spelling is refused with `PASC-EP-E002` at the `type` keyword; the lane suite is green except the two size pins (1,208 tests). One regression was found by probe and fixed (an older-surface program with a `uses` line). All four milestones are complete. Merged; on the integration branch since 2026-10-13 (`295f9c27e`). |

**Landed on 2026-10-13.** The controller merged the five lanes on the staging
branch `integration/explicit-purpose-staging-20261013` (one merge commit per
lane; PasCard in two, with the port of the PAS-26 parameters between them),
brought in the integration branch, and ran the full gate there: 434 suites,
8,304 tests, no failing signature outside
`residual-closure-2026-10-05/base-test-failures.txt`. With the user's word the
integration branch moved to `295f9c27e` by fast-forward. The full gate also
found three breaks that the lane suites could not see (the CABOL lane changed
a default in `src/cps` that the older Karda value views use); they are fixed
in `7e748197e`. The locked CABOL fixture was regenerated from the authority in
`612f1c1e0`.

Worktrees are `/Users/angerman/Projects/zw3rk/cabol-ep-<name>`. Each lane
reports to `lanes/EP-<NAME>-REPORT.md`, with a `Status:` line at the top.

## What the review of 2026-10-12 changed

Before dispatch, one read-only review per language and one of the shared
code checked the first work orders against the source. The full findings are
in `reviews/`. They changed the plan in three ways.

**1. The lanes cover the locked surface: purpose, a general compiler, and
the library in source.** The first work orders only added purpose forms. The
review showed larger gaps underneath:

| Language | Lowering of the locked surface | Locked fixture | Corpus (154 files) | Plutus V3 library |
|---|---|---|---|---|
| CABOL | general | does not compile (`TARGET007` on `USAGE BYTE-STRING`) | 154 parse, 7 compile, 6 of those with the wrong purpose | the tagged LINKAGE record is the schema, and the compiler ignores it |
| AdaBasic | none: a cascade of whole-program shapes | fails `check` (`ABAS-E2218`) | 36 check, 0 compile | OCaml tables; `USES` reads an OCaml datum table |
| Karda | general inside a small grammar | checks and compiles | 117 check and compile | a parser keyword; the library source exists only in the design text |
| CardaLog | none: `compile` refuses every locked module | checks; does not compile | 140 check, 0 compile | hard-coded tables (EP-F1) |
| PasCard | none: two shape-matched routes; the locked surface is a parse-time state machine for one program shape | does not check or compile | 152 parse, 116 check and compile; none uses the locked surface | none: `uses` names are parsed and dropped |

The route sweep records `parse` for CABOL, AdaBasic and PasCard, and `check`
for Karda and CardaLog. Its "154 of 154" for CABOL and AdaBasic means that
the files parse.

**2. The older surfaces are not in the lanes.** Removing their spending
default by inference needs two things that no single-language lane may
touch:

- `Residual_sc_fragment` in `src/backend` always adds a purpose check and
  raises `A4G-E-UNGATED-CONTEXT` without one. The older Karda and CardaLog
  routes, and parts of PasCard and AdaBasic, build through it.
- The family ports FC00, FC02 and FC03 read no datum, so they would become
  any-role. `test/family/test_portfolio.ml:679-748` requires every family
  source to reject a rewarding context, and the frozen vectors pin the same
  (`src/family_evidence/cabol_family_evidence.ml`,
  `test/family/frozen_semantic_cases.json`).

The user approved the behaviour change (see "Behaviour changes"). It stays
approved and waits for one later batch across all languages. That batch has
an open choice: teach the older surfaces inference, or retire them. The
locked design asks for retirement on Karda (`KARD-SURFACE-RETIRED`,
authority lines 884-889); that code exists nowhere.

**3. Each language gets the form of "library, not compiler" that it can
express.**

- **Karda:** the design already contains the library source (`PlutusV3` and
  `VestingDatumV1` modules, authority lines 905-955). The lane makes it real.
- **CABOL:** the schema is already in the source as the tagged LINKAGE
  record. The lane makes the compiler follow it. CABOL has nothing callable
  in source (no subprograms, no user functions), so a procedure library needs
  a language decision first. It is out of scope.
- **AdaBasic:** modules become files, and a shipped `PlutusV3` module
  declares the context fields and intrinsics, each bound to a compiler
  primitive. AdaBasic cannot express the bodies (no sum type, option, raw
  data or map). That is also a language decision.
- **PasCard:** the cast becomes a checked expression in a small compiler for
  the locked surface; `uses` resolves to unit files; `PlutusV3` becomes a
  PasCard unit last. The design gives no library text for PasCard.
- **CardaLog:** EP-F1, below.

**Other findings, recorded here so that they are not lost:**

- **Karda, older value-view route:** the `purpose:` header has no on-chain
  effect. `purpose: spending`, `purpose: minting` and no header compile to
  byte-identical UPLC, so a value-view program that declares minting has no
  purpose check (`src/karda/value_view.ml:1452-1473`, `:1742-1745`). Open.
- **PasCard erases the cast.** `ctx.ScriptInfo as PlutusV3.MintingScript;
  accept` compiles to a script that ignores its argument. The first PasCard
  work order assumed that the cast already gates; it does not. In the PasCard
  work order as milestone 1.
- **PasCard ignores a written purpose on one branch.** 14 corpus files write
  `purpose spending` or `purpose minting` and compile to a script that
  ignores its argument (`src/pascard/product_compile.ml:367-378`). In the
  PasCard work order, milestone 2.
- **AdaBasic `format`** drops comments and rewrites a locked file into the
  older spelling. In the AdaBasic work order as its last milestone.
- **CABOL `COPY`** searches the working directory first, against the design
  (LD-C7). In the CABOL work order as its last milestone.
- **More pins than this record listed.** The authority digest is also pinned
  in `lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json`
  (checked by `make test-phase8-action-ledger`).
  `test/karda/test_karda_locked_route.ml` hard-codes the Karda fixture digest.
  `src/common/plutus_v3.ml` is byte-pinned. The family census pins
  `examples/adabasic/always_accept.abas`
  (`test/family/family_contract_coverage.json`). No script reads
  `campaign.lock.json` or `fixture-pins-stage0.txt`.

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

**A written cast is always checked (decided 2026-10-12).** In PasCard the
cast `ctx.ScriptInfo as PlutusV3.SpendingScript` rejects every other
script-info shape at that expression, also when the program never reads its
result. The user: "I believe the eager reading is right, if the user
specificed a cast, they expect that." This confirms the September design
(authority lines 321-327). The lazy reading, in which an unused cast checks
nothing, is rejected: a validator that reads only the transaction could then
not restrict itself to one role.

Today the PasCard compiler ignores the cast. A cast followed only by `accept`
compiles to a script that ignores its argument. In the fixture shape the
spending check is hard-wired by the program shape, and the type name in the
cast is never read: with `MintingScript` written in place of
`SpendingScript`, the output is byte-identical (probed 2026-10-12 with the
binary of 2026-10-08). No existing program is harmed, because no other shape
compiles on the locked surface and no corpus file uses it. Milestone 1 of
`WO-EP-PASCARD.md` makes the cast a checked expression.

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
(* R1: this compiles today. New: a context read without params is refused. *)
program AlwaysAccept;
plutus v3;
begin
  accept
end.
```

```
(* R2, new. Today the literal operand does not parse (PASC-E2001). *)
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
(* Named purpose: the cast states it. Today the cast is erased; it becomes
   a checked expression. *)
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
```

#### PasCard rulings of 2026-10-13

The user deleted the parse-time state machine (the cast was not fully
checked on that route) and ruled on the script parameters (register entry
PAS-26), which now run on the new compiler:

1. **Purpose.** A program with parameters follows the rule above: no cast
   means any purpose; a cast states the purpose. A parameter program that
   means spending writes `ctx.ScriptInfo as PlutusV3.SpendingScript`.
2. **Import.** A program that names `PlutusV3.ScriptContext` imports the unit:
   `uses PlutusV3;` (`PASC-EP-E003` without it).
3. **Header order.** After `uses`, the `plutus vN;` line and the `params` line
   may stand in either order. The locked fixture keeps `plutus` first.
4. **Sidecar values.** A value that does not fit the declared type of its
   parameter is a compile error (`BE-PARAM-TYPE`) and no artifact is written:
   `PaymentKeyHash` is a byte string of 28 bytes, `Integer` is an integer,
   `Data` is any value. Before this ruling such a value compiled to a script
   that rejects every transaction.

The one-line record `type X record f:T g:U` on the locked shape is retired; a
Pascal record in the program (`type X = record … end;`) or a unit replaces it.

#### Sidecar value rule in the other languages (2026-10-13)

The user ruled the same rule for the other languages: a sidecar value that does
not fit its parameter is a compile error (`BE-PARAM-TYPE`), the message names
the parameter, and no artifact is written. One backend function,
`Apply_params.check_types`, holds the rule, the wording and the sidecar
location. Name, arity and sidecar-format errors still come first.

- **AdaBasic** (`PARAMETER Name AS Type`). `PaymentKeyHash` is a byte string of
  28 bytes. `TxId` is a byte string of 32 bytes. `PosixTime`, `Lovelace` and
  `Integer` are integers. `ByteString` is a byte string of any length. Other types are refused by the
  lowering and are not checked here.
- **Karda** and **CardaLog.** Every parameter is read as an integer, so the
  value must be an integer. Karda checks it where the sidecar is bound. CardaLog
  checks it where the library route binds the values; the CLI still refuses
  every `PARAM` source, and locked modules still refuse `:- param`.
- **CABOL** has `USAGE DATA` only and needs no check.
- **PasCard messages.** A locked-shape program with no `plutus` line reports
  `PASC-EP-E002 expected 'plutus vN;'` where the line is missing. A second
  `plutus` line, a second `params` line and `plutus` before `uses` report
  `PASC-EP-E002` with a message that says which header line is out of place.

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
- **Shared AST.** The CABOL purpose type lives in `src/common/ast.ml(i)`.
  Only CABOL code and five `src/blaster_*_internal.ml` files match on it, so
  the CABOL lane owns the change (reviewed 2026-10-12).
- **After the lanes.** Update the digest pin of
  `examples/adabasic/always_accept.abas`; amend the registers for the rules
  the lanes change on purpose (for example KRD-22, helper calls in Karda);
  rule on each spelling a lane marks *provisional*.
- **Sequencing.** The residual-closure wave-2 lanes (`family/x?-res01`) work
  on the same purpose boundaries, and that goal freezes the five fixtures.
  The user decided: dispatch only after wave 2. Four of its five lanes merged
  on 2026-10-12 (CABOL, Karda, CardaLog, PasCard). The AdaBasic lane starts
  when XA has merged.
- **Blaster.** The 24 defect fixtures already carry the paragraph, so their
  text does not change. A parser or transform change still starts a new proof
  revision.

## Rules for every lane

The binding rules are in `work-orders/LANE-RULES.md`: decide and do not ask,
baseline first, tests on concrete script contexts, the six-purpose matrix,
write lists, builds, git, and the report with its `Status:` line.

## Open points

- **Role branching under R2.** AdaBasic and Karda have no locked construct to
  narrow a raw `ScriptInfo`. The work orders ship R2 without it and ask for a
  proposal. CABOL (`EVALUATE MATCHING`), PasCard (the cast) and CardaLog (head
  patterns) have one.
- **EP-F1, CardaLog library.** Move the schema terms and purpose relations
  into a real `cardano_plutus_v3` module (see "Standard library, not
  compiler"). Needs a module system first.
- **Cost of the new PasCard compiler (user, 2026-10-13).** The locked
  fixture costs 177,547 bytes, 55.8 M CPU and 222 k memory on the new
  compiler; the retired state machine gave 34,757 bytes, 22.9 M CPU and 63 k
  memory. The user wants the size and the cost back at the old values
  eventually. Tracked as `DEBT-EP-PASCARD-COST` in `lode/DEBT.md`.
