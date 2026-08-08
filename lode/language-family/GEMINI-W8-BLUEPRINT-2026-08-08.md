# Wave 8 Engineering Blueprint (Gemini) — verbatim authority paste

**Date received:** 2026-08-08  
**Source:** User-forwarded Gemini Wave 8 engineering blueprint  
**Engineering goal (with dual-parse corrections):** [`GOAL-WAVE8-AUTHENTIC-S3.md`](./GOAL-WAVE8-AUTHENTIC-S3.md)  
**Status living:** [`WAVE8-STATUS.md`](./WAVE8-STATUS.md)  
**AdaBasic LINQ (deferred design):** [`ADABASIC-LINQ-W8.md`](./ADABASIC-LINQ-W8.md) — **not W8 impl**  
**CardaSQL (deferred backlog):** [`BACKLOG-CARDASQL.md`](./BACKLOG-CARDASQL.md) — **not W8 impl**

> The following is the blueprint text as provided for design authority.
> **Binding engineering law** (dual-parse, residual honesty, no silent legacy delete)
> lives in `GOAL-WAVE8-AUTHENTIC-S3.md` §1 and overrides any sketch that would
> break W7 green surfaces or claim residual without substrate lower.

---

# Wave 8 Engineering Blueprint: Authentic Frontend Identities & Residual SC Vault (S3)

---

## Executive Summary & Core W8 Philosophy

The goal for **Wave 8 (W8)** is to expose the kernel’s underlying residual Smart Contract (SC) predicates (`Residual_sc_pred` / `Sc_predicates`) across all four frontend surfaces to deliver **Vault Stage S3 (Residual SC)**.

In Wave 7, we achieved dual-parse syntaxes and delivered Vault S1 (host-fold) / S2 (fixture-residual) across the family. However, in our push to generate linear table folds, **Karda drifted into an SQL dialect**. SQL syntax implies relational joins, dynamic tables, and `GROUP BY` operations that are unsuited for Plutus V3 UPLC cost bounds. UTXO validation operates on **1D vectors** (lists of inputs, outputs, signers, and asset pairs). Wave 8 will pivot Karda back to its true **K/APL array processing roots** while deepening the authentic historical origins of the other three languages.

---

## 1. Frontend Engineering Priorities for Wave 8

```
           +-------------------------------------------------------+
           |                 Shared OCaml Kernel                   |
           |   Sc_predicates / Residual_sc_pred / CPS Compiler     |
           +-------------------------------------------------------+
                                       |
    +------------------+---------------+------------------+------------------+
    |                  |                                  |                  |
    v                  v                                  v                  v
 PasCard            AdaBasic                           CardaLog            Karda
(Wirthian Pascal)  (QBasic / VB)                     (Pure Datalog)     (K/APL Vector)

```

### 1.1 Karda: Reclaiming K/APL Array Roots

* **The Pivot:** Remove SQL-style `SCHEMA`, `TABLE`, and `GROUP BY` syntax from Karda’s primary compiler path.
* **Core Paradigm:** Operate directly on Cardano `ScriptContext` lists as 1D parallel vectors using tacit composition and K/APL array transformations.
* **Key Surface Operators:**
  * `+/` — Vector sum fold (reduction across an array)
  * `*` — Elementwise vector mask / multiplication
  * `=` — Elementwise comparison returning a bitmask (e.g., `[1, 0, 1]`)
  * `in` / `?` — Vector membership check
  * `'` or `@` — Record/dictionary field projection
* **W8 Deliverable:** A linear `+/ (outputs'val) * (outputs'addr = target)` vector expression that compiles directly to an efficient, single-pass UPLC list fold.

### 1.2 PasCard: Deepening Wirthian Pascal Elegance

* **Core Paradigm:** Strict Niklaus Wirth Pascal structure with explicit declarations and static scoping.
* **Key Surface Features:**
  * Mandatory `program Name;`, `var` declaration blocks, and `begin ... end.` boundaries.
  * Pascal assignment (`:=`) and typed equality (`=`).
  * Record field projections (`datum.beneficiary`) compiled directly to UPLC `Data.proj_field` calls.
  * Typed `case ... of` control structures for redeemer action dispatching.
* **W8 Deliverable:** Clean Pascal procedure and record syntax wrapping `TxSignedBy`, `TxLowerBound`, and `TxValuePaidTo`.

### 1.3 AdaBasic: Imperative QBasic / Visual Basic Warmth

* **Core Paradigm:** Early-90s QBasic/Visual Basic ergonomics with clear keyword scoping.
* **Key Surface Features:**
  * Uppercase control verbs: `DIM`, `LET`, `IF ... THEN ... ELSE ... END IF`, `SELECT CASE ... END SELECT`.
  * Array iteration via `FOR EACH ... IN ... NEXT`.
  * Explicit subroutine boundaries (`FUNCTION ... END FUNCTION`).
* **W8 Deliverable:** Subroutine-wrapped SC checks that inline at compile-time to maintain zero UPLC allocation overhead.

### 1.4 CardaLog: Pure Horn Clauses & Unification

* **Core Paradigm:** Prolog/Datalog declarative logic without procedural control flow or artificial keywords.
* **Key Surface Features:**
  * Eliminate `FACT` and `RULE` keyword requirements completely (relying on bare Horn clause syntax: `H :- B.`).
  * List pattern matching and head/tail destructuring (`[Head|Tail]`) for output traversal.
  * Unification-driven predicate evaluation and directive goal triggers (`:- goal.`).
* **W8 Deliverable:** Horn clauses evaluating spend permissions via rule unification against substrate facts (`tx_signed_by/1`, `tx_lower_bound/1`, `tx_paid_to/2`).

### 1.5 CABOL Host Substrate

* **Core Paradigm:** COBOL business structure serving as the primary Cardano substrate parent.
* **W8 Focus:** Maintain kernel and backend stability. Backport validated SC wrapper patterns from the frontends into the `Residual_c01` host product path.

---

## 2. Vault Stage S3 (Residual SC) Implementation Matrix

Each language must implement the **Vested Vault Escrow** logic using its native, authentic syntax while targeting the exact same UPLC `Residual_sc_pred` substrate nodes.

```
Contract Requirements (Vault S3):
1. Claim: beneficiary_signed AND valid_range_lower >= deadline AND value_paid_to(beneficiary) >= min_payout
2. Cancel: custodian_signed
```

### PasCard (Wirthian Pascal)

```pascard
program VestedVaultS3;

type
  TVaultDatum = record
    beneficiary : TPubKeyHash;
    custodian   : TPubKeyHash;
    deadline    : LongInt;
    minPayout   : LongInt;
  end;

var
  d: TVaultDatum;
  action: string;

begin
  d := GetVaultDatum(ScriptCtx);
  action := GetRedeemerAction(ScriptCtx);

  case action of
    'CLAIM':
      begin
        if TxSignedBy(d.beneficiary) and 
           (TxLowerBound(ScriptCtx) >= d.deadline) and 
           (TxValuePaidTo(ScriptCtx, d.beneficiary) >= d.minPayout) then
          Accept
        else
          Reject('claim-conditions-failed');
      end;
    'CANCEL':
      begin
        if TxSignedBy(d.custodian) then
          Accept
        else
          Reject('custodian-signature-required');
      end;
  else
    Reject('invalid-action');
  end;
end.
```

### AdaBasic (QBasic / Visual Basic)

```abas
' AdaBasic: Vault Stage S3
SCRIPT PURPOSE "SPENDING"

TYPE VaultDatum
    Beneficiary AS STRING
    Custodian   AS STRING
    Deadline    AS LONG
    MinPayout   AS LONG
END TYPE

FUNCTION Main() AS BOOLEAN
    DIM Datum AS VaultDatum
    DIM Action AS STRING
    
    LET Datum = READ_VAULT_DATUM()
    LET Action = READ_REDEEMER_ACTION()

    SELECT CASE Action
        CASE "CLAIM"
            IF NOT HAS_SIGNER(Datum.Beneficiary) THEN RETURN FALSE
            IF TX_LOWER_BOUND() < Datum.Deadline THEN RETURN FALSE
            IF VALUE_PAID_TO(Datum.Beneficiary) < Datum.MinPayout THEN RETURN FALSE
            RETURN TRUE

        CASE "CANCEL"
            RETURN HAS_SIGNER(Datum.Custodian)

        CASE ELSE
            RETURN FALSE
    END SELECT
END FUNCTION

IF Main() THEN ACCEPT ELSE REJECT "vault-validation-failed"
```

### CardaLog (Pure Horn Clauses / Datalog)

```cardalog
% CardaLog: Vault Stage S3 (Relational Horn Clauses)

% Rule 1: Beneficiary Claim Path
can_claim :-
    redeemer("CLAIM"),
    datum(Ben, _, Deadline, MinPayout),
    tx_signed_by(Ben),
    tx_lower_bound(Time), Time >= Deadline,
    tx_paid_to(Ben, Paid), Paid >= MinPayout.

% Rule 2: Custodian Cancel Path
can_cancel :-
    redeemer("CANCEL"),
    datum(_, Cust, _, _),
    tx_signed_by(Cust).

% Logic Disjunction Directive
:- can_claim ; can_cancel.
```

### Karda (Pure K/APL Array Language)

```karda
/ Karda: Vault Stage S3 (Vector Array Logic)

d : tx'datum                             / Vault datum record dict
p : tx'signers                           / Signers PKH vector
o : tx'outputs                           / UTXO outputs array

/ Vector boolean mask * values -> sum fold
paid : +/ (o'val) * (o'addr = d'ben)

/ Tacit condition masks
claim_ok  : (d'ben in p) & (tx'lower >= d'deadline) & (paid >= d'minPayout)
cancel_ok : (d'cust in p)

/ Action dispatch assertion
ASSERT (tx'action = "CLAIM" & claim_ok) | (tx'action = "CANCEL" & cancel_ok)
```

---

## 3. Honesty Standards & Compiler Enforcement

To preserve transparency, Wave 8 compilers must strictly enforce honesty labels across CLI binaries, test artifacts, and build outputs.

### 3.1 Standardized CLI Mode Labels

Every build or execution artifact must output one of three explicit compilation modes:

1. **`[HOST-FOLD]`**: The logic was constant-folded at compile time by the host compiler (emitting static Accept/Reject UPLC of ~10–50 bytes).
2. **`[FIXTURE-RESIDUAL]`**: The code was evaluated against flat context fixtures; the compiler must stamp a warning indicating non-production context binding.
3. **`[RESIDUAL-SC]`**: The UPLC code performs full runtime `Data` walks over actual on-chain `ScriptContext` arguments.

### 3.2 Explicit Language Refusal List

To prevent identity drift and UPLC budget exhaustion, compilers must explicitly reject the following constructs:

* **Refuse in Karda:** Multi-table `JOIN`, SQL `GROUP BY`, or non-vector `SELECT` statements.
* **Refuse in CardaLog:** Unbounded Prolog clause recursion, dynamic cuts (`!`) during on-chain evaluation, or runtime `asserta/assertz`.
* **Refuse in PasCard:** Lisp S-expressions (`require-lt`), COBOL verbs, or un-scoped global variables.
* **Refuse in AdaBasic:** Raw C-style braces, anonymous untyped closures, or direct pointers.

---

## 4. Backlog Note: Future SQL DSL ("CardaSQL")

The SQL language idea is explicitly documented as a **backlog item for future exploration** to keep Karda focused on its K/APL identity.

> ### Backlog Idea: CardaSQL / RelCarda (Post-W8 Research)
>
> * **Concept:** A dedicated relational database DSL for querying Cardano UTXO states.
> * **Target Use Case:** Off-chain indexing, complex multi-UTXO indexer queries, and batch transaction building (CIP-57 / CIP-112).
> * **Reason for Separation:** True SQL syntax requires relational algebra and dynamic heap allocations that exceed single-script UPLC execution limits on-chain. Keeping it as a separate off-chain tool prevents diluting Karda's K/APL array processing design.

---

## 5. Wave 8 Deliverables Summary & Gating Checklist

| Goal ID | Target Area | Description / Deliverable | Status |
| --- | --- | --- | --- |
| **W8-001** | Frontend Wrappers | Expose `Residual_sc_pred` through PasCard, AdaBasic, CardaLog, and Karda. | Gating |
| **W8-002** | Vault S3 Demos | Multi-blob BE-009 observational test suite for Vault Stage S3 across all 4 FEs. | Gating |
| **W8-003** | Karda K/APL Pivot | Implement vector operators (`+/`, `*`, `?`) and deprecate SQL table syntax in Karda. | Gating |
| **W8-004** | CLI Honesty Modes | Standardize `[HOST-FOLD]`, `[FIXTURE-RESIDUAL]`, and `[RESIDUAL-SC]` execution stamps. | Gating |
| **W8-005** | CardaSQL Specification | Document the off-chain SQL DSL proposal as an isolated backlog document. | Secondary |
