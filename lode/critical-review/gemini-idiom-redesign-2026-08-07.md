# Gemini — language-family idiom redesign (source)

**Date:** 2026-08-07  
**Origin:** User-forwarded Gemini design review  
**Controller response:** [`../language-family/GEMINI-IDIOM-REDESIGN-2026-08-07.md`](../language-family/GEMINI-IDIOM-REDESIGN-2026-08-07.md)  
**Implementation goal:** [`../language-family/GOAL-WAVE6-IDIOM-SURFACES.md`](../language-family/GOAL-WAVE6-IDIOM-SURFACES.md)

This file preserves Gemini’s analysis **verbatim** (edited only for markdown headings) for later reference.

---

### PasCard: Return to Wirthian Pascal

**Why it currently falls short:** PasCard looks like a hybrid Lisp/COBOL shell (`require-lt 500 1000`, `case redeemer_tag when 0`). It lacks Pascal’s defining identifiers: explicit block delimiters (`begin`...`end`), assignment operators (`:=`), semicolons, and typed `case...of` constructs.

#### Idiomatic Redesign

```pascard
program C01CaseRedeemer;
{ Purpose: Spending }

type
  TRedeemerTag = (Spend, Refund);

var
  redeemerTag: TRedeemerTag;
  nowMs, deadlineMs, lovelaceNeed, lovelaceHave: LongInt;

begin
  case redeemerTag of
    Spend:
      begin
        if (nowMs < deadlineMs) and (lovelaceHave >= lovelaceNeed) then
          Accept
        else
          Reject('conditions-failed');
      end;
    Refund:
      Reject('refund-requested');
  else
    Reject('bad-redeemer');
  end;
end.
```

#### Key Design Changes

* **Strict Block Structure:** Require `program Name;`, `var` declarations, and `begin ... end.` program termination.
* **Standard Pascal Control Flow:** Use `case <var> of ... else ... end;` and explicit `if ... then ... else`.
* **Pascal Comments & Types:** Support `{ comment }` or `(* comment *)` syntax alongside explicit Pascal types (`LongInt`, `Boolean`, `ScriptContext`).

---

### AdaBasic: Lean into QBasic / Visual Basic Aesthetics

**Why it currently falls short:** `FOR EACH RESIDUAL o IN SC.OUTPUTS >= 9` reads like pseudo-SQL. BASIC is defined by uppercase verb control structures, `DIM` variable declarations, explicit `THEN` branches, and `FOR ... NEXT` loops.

#### Idiomatic Redesign

```abas
10 REM -- Def006 Output Scanner Residual --
20 SCRIPT PURPOSE "SPENDING"

SUB Main()
    DIM TotalLovelace AS LONG
    LET TotalLovelace = 0

    FOR EACH Out IN SC.Outputs
        IF Out.Lovelace >= 9 THEN
            LET TotalLovelace = TotalLovelace + Out.Lovelace
        END IF
    NEXT Out

    IF TotalLovelace >= 25 THEN
        ACCEPT
    ELSE
        REJECT "Threshold not met"
    END IF
END SUB
```

#### Key Design Changes

* **BASIC Variable & Assignment Keywords:** Require explicit `DIM` and `LET` statement handling.
* **Block Pairs:** Match `FOR EACH ... IN` with explicit `NEXT <var>`, and `IF ... THEN` with `END IF`.
* **Subroutine Scoping:** Wrap execution logic inside `SUB Main()` or optional Dartmouth-style line numbers (`10 REM`, `20 LET`).

---

### CardaLog: Pure Horn Clauses (Drop the Metadata Keywords)

**Why it currently falls short:** Explicitly writing `FACT` and `RULE` as keywords breaks Datalog/Prolog mechanics. Horn clause syntax is self-describing based on context: facts end with a period, rules use `:-`, and queries/constraints start with `:-` or `?-`.

#### Idiomatic Redesign

```cardalog
% CardaLog Residual Policy
% Facts (unconditional assertions)
payment(5).
payment(15).

% Horn Rules (Head :- Body)
valid_payment(X) :- payment(X), X >= 5.

% Accumulation & Threshold Constraints
total_valid(Total) :- sumall(X, valid_payment(X), Total).

% Script Goal Directive (Must evaluate to true)
:- total_valid(Total), Total >= 10.
```

#### Key Design Changes

* **Eliminate `FACT` / `RULE` Keywords:** Let parser matching dictate term classification (`A.` is a fact; `A :- B.` is a rule).
* **Prolog Syntax Conventions:** Use `%` for single-line comments and `:-` for logic engine directives/goals.
* **Goal Directives:** Use goal syntax (`:- constraint.`) instead of a standalone `THRESHOLD 10` statement.

---

### Karda: Tabular Schema DSL (KDB+/q or SQL-Style)

**Why it currently falls short:** The current syntax (`TABLE t \n ROW a 10 \n THRESHOLD 25`) looks like an unparsed text dump. Tabular languages express structure through column schema definitions, explicit row initializers, and table assertions.

#### Idiomatic Redesign

```karda
-- Karda Residual Table Policy
TABLE ResidualOutputs (
    id   : STRING,
    val  : INT
) = {
    {"a", 10},
    {"b", 20}
};

CONSTRAINT threshold_check IS
    SUM(ResidualOutputs.val) >= 25;
```

#### Key Design Changes

* **Explicit Schema Headers:** Define columns with explicit type signatures before listing row tuples.
* **Structured Data Blocks:** Use array/tuple literal braces `{ ... }` to scope tabular input data cleanly.
* **Named Invariants:** Replace unstructured scalar thresholds with named `CONSTRAINT` or `ASSERT` relational queries.

---

## Vested Vault Escrow — four FE sketches

### The Contract Requirements

1. **Datum:** Holds `beneficiary_pkh`, `custodian_pkh`, `deadline_ms`, and `min_payout`.
2. **Redeemer Action `Claim`:** Allowed if signed by `beneficiary_pkh`, `txInfo.validRange.from >= deadline_ms`, and the output paid to `beneficiary_pkh` satisfies `min_payout`.
3. **Redeemer Action `Cancel`:** Allowed at any time if signed by `custodian_pkh`.

### 1. PasCard (Pascal Frontend)

```pascard
program VestedVaultValidator;
{ Purpose: Spending }

type
  TRedeemerAction = (ActionClaim, ActionCancel);

  TVaultDatum = record
    beneficiaryPKH: TPubKeyHash;
    custodianPKH:   TPubKeyHash;
    deadlineMs:     TTimestamp;
    minPayout:      TLovelace;
  end;

  TRedeemer = record
    action: TRedeemerAction;
  end;

var
  datum: TVaultDatum;
  redeemer: TRedeemer;
  ctx: TScriptContext;

begin
  datum := GetDatum(ctx);
  redeemer := GetRedeemer(ctx);

  case redeemer.action of
    ActionClaim:
      begin
        if not ctx.txInfo.hasSignedBy(datum.beneficiaryPKH) then
          Reject('missing-beneficiary-signature');

        if ctx.txInfo.validRange.from < datum.deadlineMs then
          Reject('lock-deadline-not-reached');

        if ctx.txInfo.valuePaidTo(datum.beneficiaryPKH) < datum.minPayout then
          Reject('insufficient-payout-to-beneficiary');

        Accept;
      end;

    ActionCancel:
      begin
        if not ctx.txInfo.hasSignedBy(datum.custodianPKH) then
          Reject('missing-custodian-signature');

        Accept;
      end;
  else
    Reject('unrecognized-redeemer-action');
  end;
end.
```

### 2. AdaBasic (BASIC/QBasic Frontend)

```abas
' =======================================================
' AdaBasic: Vested Vault Validator Script
' =======================================================
SCRIPT PURPOSE "SPENDING"

TYPE VaultDatum
    BeneficiaryPKH AS STRING
    CustodianPKH   AS STRING
    DeadlineMS     AS LONG
    MinPayout      AS LONG
END TYPE

SUB Main()
    DIM Datum AS VaultDatum
    DIM Action AS STRING
    DIM ValidRangeStart AS LONG
    
    LET Datum = GET_DATUM()
    LET Action = GET_REDEEMER_STRING("action")
    LET ValidRangeStart = TXINFO.VALID_RANGE_LOWER

    SELECT CASE Action
        CASE "CLAIM"
            IF NOT TXINFO.HAS_SIGNATURE(Datum.BeneficiaryPKH) THEN
                REJECT "Error: Beneficiary signature required"
            END IF

            IF ValidRangeStart < Datum.DeadlineMS THEN
                REJECT "Error: Lock period active"
            END IF

            IF TXINFO.PAYOUT_TO(Datum.BeneficiaryPKH) < Datum.MinPayout THEN
                REJECT "Error: Payout output threshold not met"
            END IF

            ACCEPT

        CASE "CANCEL"
            IF NOT TXINFO.HAS_SIGNATURE(Datum.CustodianPKH) THEN
                REJECT "Error: Custodian signature required for refund"
            END IF

            ACCEPT

        CASE ELSE
            REJECT "Error: Unknown redeemer action"
    END SELECT
END SUB
```

### 3. CardaLog (Datalog / Horn Clause Frontend)

```cardalog
% CardaLog Vested Vault Policy
% Host environment provides runtime context facts:
% datum(Beneficiary, Custodian, DeadlineMs, MinPayout).
% redeemer(Action).
% tx_signed_by(PubKeyHash).
% tx_lower_bound(POSIXTime).
% tx_paid_to(PubKeyHash, Lovelace).

% Rule 1: Valid Beneficiary Claim
can_claim :-
    redeemer("CLAIM"),
    datum(Beneficiary, _, Deadline, MinPayout),
    tx_signed_by(Beneficiary),
    tx_lower_bound(TxTime),
    TxTime >= Deadline,
    tx_paid_to(Beneficiary, Payout),
    Payout >= MinPayout.

% Rule 2: Valid Custodian Cancel
can_cancel :-
    redeemer("CANCEL"),
    datum(_, Custodian, _, _),
    tx_signed_by(Custodian).

% Disjunctive Goal Specification
authorized :- can_claim.
authorized :- can_cancel.

% Execution Goal Directive
:- authorized.
```

### 4. Karda (Tabular / Relational Frontend)

```karda
-- Karda Relational Vesting Policy

SCHEMA VaultDatum = {
    beneficiary : STRING,
    custodian   : STRING,
    deadline    : INT,
    min_payout  : INT
}

SCHEMA TxMeta = {
    lower_bound : INT,
    action      : STRING
}

-- Relational aggregation query over UTXO outputs
TABLE BeneficiaryPayouts = 
    SELECT address AS pkh, SUM(lovelace) AS total_val
    FROM TX_OUTPUTS
    GROUP BY address;

-- Contract Invariant Checks
CONSTRAINT ValidClaim IS
    TxMeta.action == "CLAIM" AND
    VaultDatum.beneficiary IN TX_SIGNERS AND
    TxMeta.lower_bound >= VaultDatum.deadline AND
    ANY(BeneficiaryPayouts.pkh == VaultDatum.beneficiary AND 
        BeneficiaryPayouts.total_val >= VaultDatum.min_payout);

CONSTRAINT ValidCancel IS
    TxMeta.action == "CANCEL" AND
    VaultDatum.custodian IN TX_SIGNERS;

-- Master Validation Assertion
ASSERT ValidClaim OR ValidCancel;
```

### Comparison of Strengths

| Frontend | Ideal Use Case | UTXO Abstraction Style |
| --- | --- | --- |
| **PasCard** | Algorithmic scripts with complex procedural branching. | Record-based structures with strict static types. |
| **AdaBasic** | Straightforward state checks & financial logic. | Imperative block structures with readable keyword scopes. |
| **CardaLog** | Access control lists, dynamic permissions, DAO governance policies. | Pure Horn clause pattern matching (fact/rule evaluation). |
| **Karda** | Accounting scripts, dynamic multi-output splitters, batch processing. | SQL/KDB-style vector queries and dynamic relational assertions. |

---

### 1. Karda: K / APL Array Transformations

```karda
/ Karda: K/APL Array-Vector Vesting Policy
/ Context inputs supplied as columnar tables & vectors

d: datum`vault                                / Unpack datum record dictionary
pkhs: tx`signers                              / Vector of signer PKHs

/ APL/K Vector Masking: Multiply output values by matching address mask (1/0), then sum fold (+/)
payout: +/ tx`outputs`val * (tx`outputs`addr = d`ben)

/ Tacit condition checks
claim_ok  : (d`ben in pkhs) & (tx`lower >= d`deadline) & (payout >= d`min)
cancel_ok : (d`cust in pkhs)

/ Action dispatch
ASSERT (tx`action = "CLAIM" & claim_ok) | (tx`action = "CANCEL" & cancel_ok)
```

#### Why this feels true to K/APL:

* **`+/` (Sum Fold):** Folds addition across an array without writing an explicit `for` loop.
* **Vector Masking `(tx'outputs'addr = d'ben)`:** Returns a binary vector (e.g., `[1, 0, 1]`) which elementwise multiplies the output values `[10, 5, 20]` to yield `[10, 0, 20]`.
* **Dense Expressions:** Computes total payout to the beneficiary in a single TACIT expression.

---

### 2. CardaLog: Real Prolog Semantics

```cardalog
% CardaLog: Prolog-Engine Validator

% Helper: Recursive list pattern matching [H|T] to aggregate UTXO outputs
sum_outputs([], _, 0).
sum_outputs([out(Addr, Val)|Rest], Target, Total) :-
    Addr == Target, !,
    sum_outputs(Rest, Target, SubTotal),
    Total is Val + SubTotal.
sum_outputs([out(_, _)|Rest], Target, Total) :-
    sum_outputs(Rest, Target, Total).

% Core Domain Predicates
valid_action(vault(Ben, _, Deadline, Min), claim) :-
    signed_by(Ben),
    tx_lower_bound(Time), Time >= Deadline,
    tx_outputs(Outputs),
    sum_outputs(Outputs, Ben, Paid),
    Paid >= Min.

valid_action(vault(_, Cust, _, _), cancel) :-
    signed_by(Cust).

% Script Validation Entrypoint (Goal Directive)
:- datum(D), redeemer(R), valid_action(D, R).
```

#### Why this feels like Prolog:

* **List Deconstruction `[out(Addr, Val)|Rest]`:** Uses unification to destructure output tuples directly in clause headers.
* **The Cut (`!`):** Prevents unnecessary backtracking once an output address matches the beneficiary.
* **Relational Multi-Clause Dispatch:** `valid_action/2` defines rules for `claim` and `cancel` as separate logical facts.

---

### 3. PasCard: Wirthian Pascal Elegance

```pascard
program VestedVaultValidator;

type
  TPubKeyHash = string[28];
  
  TVaultDatum = record
    beneficiary : TPubKeyHash;
    custodian   : TPubKeyHash;
    deadline    : LongInt;
    minPayout   : LongInt;
  end;

function ValidateSpend(var ctx: TScriptContext; var d: TVaultDatum): Boolean;
var
  redeemerAction : string;
  payoutTotal    : LongInt;
begin
  redeemerAction := GetRedeemerString(ctx);
  
  if redeemerAction = 'CLAIM' then
  begin
    if not HasSigned(ctx, d.beneficiary) then
      Exit(False);
      
    if GetTxLowerBound(ctx) < d.deadline then
      Exit(False);
      
    payoutTotal := SumOutputsTo(ctx, d.beneficiary);
    ValidateSpend := (payoutTotal >= d.minPayout);
  end
  else if redeemerAction = 'CANCEL' then
  begin
    ValidateSpend := HasSigned(ctx, d.custodian);
  end
  else
    ValidateSpend := False;
end;

begin
  if not ValidateSpend(ScriptCtx, LoadedDatum) then
    Reject('validation-failed')
  else
    Accept;
end.
```

#### Why this feels true to Pascal:

* **Pascal Identifiers:** Semicolons on statements, standard operator names (`not`, `and`, `or`), and string bounds (`string[28]`).
* **Procedure Scope:** Separate declaration sections (`type`, `var`) before `begin ... end.` logic blocks.
* **Function Assignment:** Uses function name assignment (`ValidateSpend := ...`) for returns.

---

### 4. AdaBasic: QBasic Warmth & Structure

```abas
' =======================================================
' AdaBasic: Vested Vault Spend Validator
' =======================================================

TYPE VaultDatum
    Beneficiary AS STRING
    Custodian   AS STRING
    Deadline    AS LONG
    MinPayout   AS LONG
END TYPE

FUNCTION Main() AS BOOLEAN
    DIM Datum AS VaultDatum
    DIM Action AS STRING
    DIM PaidAmount AS LONG
    
    LET Datum = READ_DATUM()
    LET Action = READ_REDEEMER_ACTION()

    SELECT CASE Action
        CASE "CLAIM"
            IF NOT TX_HAS_SIGNER(Datum.Beneficiary) THEN RETURN FALSE
            IF TX_LOWER_BOUND() < Datum.Deadline THEN RETURN FALSE
            
            LET PaidAmount = TX_SUM_PAYOUT(Datum.Beneficiary)
            IF PaidAmount < Datum.MinPayout THEN RETURN FALSE
            
            RETURN TRUE

        CASE "CANCEL"
            IF TX_HAS_SIGNER(Datum.Custodian) THEN
                RETURN TRUE
            ELSE
                RETURN FALSE
            END IF

        CASE ELSE
            RETURN FALSE
    END SELECT
END FUNCTION

' Engine execution entry
IF Main() THEN ACCEPT ELSE REJECT "Transaction unauthorized"
```

#### Why this feels true to BASIC:

* **Uppercase Control Structure:** Explicit `TYPE ... END TYPE`, `SELECT CASE`, and `IF ... THEN ... ELSE`.
* **Explicit Storage Operators:** Standard variable declarations using `DIM ... AS <TYPE>` and `LET`.
* **Clear Subroutine Scoping:** Subroutines structured inside `FUNCTION ... END FUNCTION` blocks.
