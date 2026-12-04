# CABOL Language Role and Evolution Plan

## 1. Status

CABOL is the existing language and compiler from which the family grows. This document does not propose replacing CABOL with a new common syntax. It defines CABOL’s role in the family, the compatibility boundaries that must be preserved, and the changes required to make its backend a reliable substrate for sibling frontends.

## 2. Product identity

**CABOL — Cardano Business Oriented Language** is a COBOL-inspired, record-oriented smart-contract DSL. Its distinctive strengths are:

- explicit divisions and contract structure;
- hierarchical data declarations and PIC-like forms;
- familiar procedural vocabulary such as `MOVE`, `COMPUTE`, `IF`, `EVALUATE`, `PERFORM`, `SEARCH`, `VALIDATE`, `ASSERT`, `ACCEPT`, and `REJECT`;
- copybooks for reusable data and policy fragments;
- source-level target declarations;
- a verification division that can generate Blaster/Lean scaffolding;
- a substantial Cardano corpus and mature CPS→UPLC path;
- an experimental separate Midnight path.

CABOL’s family role is captured by:

> **CABOL narrates.**

It should remain the language for organisations and reviewers who want the source to read like a controlled business procedure or institutional rulebook.

## 3. Why CABOL should remain distinct

CABOL is not merely a verbose PasCard. Its design centre differs:

- hierarchical business records rather than algebraic data types as the primary presentation;
- divisions and copybooks rather than units and generic modules;
- procedural verbs and validation clauses rather than expression-oriented functions;
- institutional readability and traceable operational controls rather than compact programmer notation;
- embedded verification statements as a visible source section.

Attempting to unify CABOL and PasCard at the source-AST level would likely weaken both. Sharing should occur below their semantic checks.

## 4. Current implementation facts relevant to the family

From the attached handoff:

- CABOL is implemented in OCaml 5 using Dune and Menhir.
- The Cardano path is product-usable and targets textual UPLC 1.1.0 for Plutus V3.
- Validators are compiled as one-argument functions over `ScriptContext` Data.
- CABOL’s source AST, hierarchy, validator, and transform are language-specific.
- The CPS AST/optimizer/validator and UPLC path are the reusable substrate.
- the type checker is currently warning-only;
- `TSelect` is tied to CABOL-shaped field analysis;
- source maps are mostly reusable but receive CABOL locations;
- Blaster consumes CABOL AST plus UPLC and is not yet a generic family service;
- Midnight lowers from CABOL AST and is not a shared CPS backend.

## 5. Compatibility doctrine

### 5.1 No accidental language redesign

The family programme must not use “backend cleanup” to change:

- accepted COBOL vocabulary;
- level-number hierarchy rules;
- copybook expansion semantics;
- linkage name conventions;
- target declarations;
- warning-vs-error behaviour;
- default optimization level;
- existing generated schema conventions;
- verification-division meaning.

Any such change requires an explicit CABOL language version proposal.

### 5.2 Existing scripts are migration-sensitive

Even semantics-preserving backend changes can alter textual UPLC, binary form, or script hash. The extraction phase should aim for byte-identical existing golden outputs. Where impossible, migration impact must be named and measured.

### 5.3 CABOL owns its source model

The common Cardano kernel may supply new tested operations, but CABOL remains free to expose them in COBOL-shaped syntax. It should not import PasCard or AdaBasic surface concepts merely to demonstrate sharing.

## 6. Schematic CABOL contract shape

The following is illustrative of the intended CABOL reading experience, not a claim that every token exactly matches the current grammar. The implementation team should replace it with an exact corpus-derived fixture before publication.

```cobol
IDENTIFICATION DIVISION.
PROGRAM-ID. VESTING-CONTROL.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
SCRIPT-PURPOSE. SPENDING.

DATA DIVISION.
LINKAGE SECTION.
01 VESTING-DATUM.
   05 BENEFICIARY      USAGE PAYMENT-KEY-HASH.
   05 REFUNDER         USAGE PAYMENT-KEY-HASH.
   05 DEADLINE         USAGE POSIX-TIME.
01 VESTING-REDEEMER.
   05 ACTION-CODE      PIC 9.
01 SCRIPT-TRANSACTION      USAGE PLUTUS-V3-CONTEXT.

PROCEDURE DIVISION USING VESTING-DATUM
                         VESTING-REDEEMER
                         SCRIPT-TRANSACTION.

    EVALUATE ACTION-CODE
      WHEN 1
        VALIDATE VALIDITY-STARTS-AT-OR-AFTER(DEADLINE)
          ON FAILURE REJECT 1001
        VALIDATE TRANSACTION-SIGNED-BY(BENEFICIARY)
          ON FAILURE REJECT 1002
      WHEN 2
        VALIDATE VALIDITY-ENDS-BEFORE(DEADLINE)
          ON FAILURE REJECT 1003
        VALIDATE TRANSACTION-SIGNED-BY(REFUNDER)
          ON FAILURE REJECT 1004
      WHEN OTHER
        REJECT 1099
    END-EVALUATE.

    ACCEPT.
```

The point is not syntax nostalgia. The source groups data and procedure in a form that an institutional control reviewer can trace.

## 7. Shared-kernel adoption plan

CABOL should adopt common services in controlled stages.

### 7.1 Stage A — backend orchestration only

- keep CABOL AST and transform unchanged;
- route resulting CPS through `cabol.backend.compile_from_cps`;
- centralise validation, optimization, printing, maps, and artifacts;
- prove existing outputs remain stable.

### 7.2 Stage B — extracted locations and diagnostics

- make CABOL locations implement the shared `Loc` interface;
- preserve existing messages while also emitting structured diagnostic JSON;
- ensure LSP parity with command-line compilation.

### 7.3 Stage C — shared Cardano primitives

Replace duplicated transform helpers only where equivalence is demonstrated:

- V3 context decoding;
- purpose extraction;
- interval predicates;
- Value normalization and covers;
- signature checks;
- output and continuing-output queries;
- schema and blueprint generation.

This is semantic deduplication, not source-language convergence.

### 7.4 Stage D — optional hardening

Potential later CABOL language-version work:

- promote selected type warnings to errors;
- require explicit bounds for risky searches;
- add schema locks;
- standardise diagnostic codes;
- allow common contract modules alongside copybooks;
- make verification obligations use a generic property IR.

None of these belongs in the extraction-only release.

## 8. Copybooks in the family

CABOL copybooks remain CABOL source facilities. The family may share semantic packages and ABI schemas, but PasCard, AdaBasic, CardaLog, and Karda should not consume raw `.cpy` files.

A possible later interoperability layer is a language-neutral schema/module description from which:

- CABOL copybook declarations;
- PasCard type units;
- AdaBasic type modules;
- CardaLog data declarations;
- Karda table schemas;
- CIP-57 definitions

can be generated. Generation must preserve source ownership and not conceal ABI decisions.

## 9. Verification role

CABOL currently has the strongest source-visible verification story in the family because its verification division feeds the existing Blaster generator. The handoff distinguishes product-closed and pattern-closed proof status and warns that formal status evolves independently of deploy UPLC.

Family policy:

- preserve CABOL’s existing proof path;
- do not block backend extraction on generic Blaster work;
- do not claim equivalent source-level proof support for sibling languages;
- design a generic property IR only after source semantics and ABI are stable;
- keep active Blaster residual work in its own worktree.

## 10. CABOL-specific tests during family work

Required regression groups:

1. preprocessor COPY/REPLACE/SUPPRESSING fixtures;
2. parser and hierarchy golden ASTs;
3. semantic validation errors;
4. warning-only type-check behaviour;
5. all six Cardano purposes;
6. context preamble and linkage name mapping;
7. O0–O3 differential tests;
8. pre/post structural validation;
9. source maps and VS Code side-view sync;
10. CIP-57/CIP-171 artifacts;
11. Blaster generation smoke tests, without changing proof status expectations;
12. Midnight target dispatch remains on its separate path.

## 11. CABOL work package

### Deliverables

- CABOL routed through the extracted backend service;
- no duplicated compile orchestration in CLI, batch, and LSP;
- documented public CPS/UPLC interfaces;
- baseline artifact and script-hash report;
- structured diagnostics adapter;
- language-neutral location dependency split;
- explicit statement of what remains CABOL-only.

### Acceptance criteria

- all baseline tests pass;
- existing examples compile at O1;
- selected golden UPLC remains byte-identical;
- any non-identical output has an approved migration report;
- LSP compilation and CLI compilation produce equivalent diagnostics/artifacts;
- no new frontend imports CABOL source AST;
- Midnight and Blaster work are not merged opportunistically into the family branch.

## 12. Risks

- refactoring a mature path may cause silent script-hash changes;
- global counter behaviour may have hidden determinism dependencies;
- extracting `cabol.common` may create broad churn;
- tempting shared abstractions may accidentally encode CABOL assumptions;
- warning-only typing can undermine confidence if CABOL is presented as equally strict as PasCard;
- active branches are far ahead of stale master and may be difficult to reconcile later.

## 13. CABOL review questions

1. Which existing outputs are contractual and which are implementation details?
2. Are current Data encodings formally documented and locked?
3. Which type warnings correspond to potential miscompilations or malformed on-chain data?
4. Can the V3 preamble be extracted without changing generated names or source maps?
5. Does `TSelect` need to survive as a shared CPS term, or can it remain CABOL-private?
6. Which artifacts depend on the full CABOL AST after CPS generation?
7. What licence should the combined repository use?
8. Which active branch is authorised as the family base?
