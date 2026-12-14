> **Historical / Superseded:** this document predates the v0.2.0 open-world Cardano IR compiler and may describe retired syntax or routes.
> Current references: [USAGE.md](../USAGE.md), [lode/ARCHITECTURE.md](../lode/ARCHITECTURE.md) and [lode/STATE.md](../lode/STATE.md).

> **⚠ SPEC-DOC CORRECTION (LD-C6, 2026-09).** This document is a historical
> design specification and contradicts the implemented language in places:
> the implemented keyword is **CONTRACT-ID** (not `PROGRAM-ID`), and the
> **FILE SECTION / FD "repurposed for UTxOs" design below was NEVER BUILT** —
> the implemented grammar has no FILE SECTION; transaction context comes
> through the LINKAGE SECTION and the built-in V3 ledger vocabulary. The
> implemented grammar is `docs/CABOL - Formal Grammar Specification.md`;
> `lode/STATE.md` is the authoritative feature record.

# **CABOL: Cardano Business-Oriented Language Specification v1.0**

## **1\. Introduction & Philosophy**

**CABOL (Cardano Business-Oriented Language)** is a domain-specific language for writing smart contracts on the Cardano blockchain. It is designed to be syntactically and structurally reminiscent of COBOL, bringing a paradigm of readability, rigorous structure, and business-logic orientation to the world of decentralized applications.

The core philosophy of CABOL is to abstract the functional, minimalist nature of UPLC into a familiar, imperative, and highly structured format. This allows developers and business analysts accustomed to legacy enterprise systems to participate in the creation of smart contracts, leveraging decades of best practices in clear and maintainable code.

A CABOL program defines the validation logic for a single transaction. It acts as a validator script that receives the Datum, Redeemer, and Script Context, and deterministically evaluates to either **ACCEPT** (transaction is valid) or **REJECT** (transaction is invalid).

## **2\. Core Cardano Concepts in CABOL**

CABOL maps core Cardano concepts to its structured divisions:

* **Transaction:** The entire operational context. A CABOL program validates a single, atomic transaction.  
* **Datum:** Data attached to a UTxO at the script address. It represents the contract's "state" and is made available in the LINKAGE SECTION.  
* **Redeemer:** Data provided with the transaction to "spend" the UTxO. It represents the user's *intent* or *action* and is made available in the LINKAGE SECTION.  
* **Script Context:** Comprehensive information about the transaction being validated (inputs, outputs, signatories, validity interval, etc.). It is exposed through special record structures in the LINKAGE SECTION.  
* **UTxO (Unspent Transaction Output):** Represented as records in the FILE SECTION, which is repurposed to define the structure of transaction inputs and outputs.

## **3\. Program Structure: The Four Divisions**

Every CABOL program is composed of four distinct divisions, ensuring a clean separation of concerns.

### **3.1. IDENTIFICATION DIVISION**

Contains metadata about the contract. It is primarily for documentation and has no impact on UPLC compilation, but is mandatory for code clarity.

IDENTIFICATION DIVISION.  
CONTRACT-ID. VESTING-CONTRACT.  
AUTHOR. A. TURING.  
DATE-WRITTEN. 2025-06-19.  
REMARKS. A simple time-locked vesting contract.

### **3.2. ENVIRONMENT DIVISION**

Defines the blockchain environment and the contract's interface with the transaction.

* **CONFIGURATION SECTION**: Specifies the target network and any compiler directives.  
* **INPUT-OUTPUT SECTION**: Contains the FILE-CONTROL paragraph, which maps logical file names to on-chain data streams (Transaction Inputs and Outputs).

ENVIRONMENT DIVISION.  
CONFIGURATION SECTION.  
  SOURCE-COMPUTER. CABOL-COMPILER.  
  OBJECT-COMPUTER. CARDANO-VM.  
  SPECIAL-NAMES.  
    NETWORK IS MAINNET.

INPUT-OUTPUT SECTION.  
  FILE-CONTROL.  
    SELECT TX-INPUTS ASSIGN TO "TRANSACTION-INPUTS".  
    SELECT TX-OUTPUTS ASSIGN TO "TRANSACTION-OUTPUTS".

### **3.3. DATA DIVISION**

Describes all data structures used by the program. This is the most critical division for mapping to UPLC types.

#### **FILE SECTION (Repurposed for UTxOs)** — *NOT IMPLEMENTED (never built; see correction banner)*

Defines the record structure for UTxOs in the transaction's inputs and outputs.

* **FD (File Description):** Describes a collection of UTxOs (TX-INPUTS or TX-OUTPUTS).  
* **Record (01 Level):** Defines the structure of a single UTxO, including its address, value, and potential datum hash.

DATA DIVISION.  
FILE SECTION.  
FD  TX-INPUTS.  
01  INPUT-UTXO.  
    05 IN-ADDRESS         PIC X(118).  
    05 IN-VALUE.  
       10 IN-LOVELACE      PIC 9(18)V.  
       10 IN-ASSETS        OCCURS 0 TO 100 TIMES  
                           INDEXED BY ASSET-IDX.  
          15 IN-POLICY-ID  PIC X(56).  
          15 IN-ASSET-NAME PIC X(64).  
          15 IN-QUANTITY   PIC 9(18)V.

FD  TX-OUTPUTS.  
01  OUTPUT-UTXO.  
    ...\> etc.

#### **WORKING-STORAGE SECTION**

Declares temporary variables and constants needed for the contract's logic. These are private to the contract's execution.

WORKING-STORAGE SECTION.  
77  TOTAL-INPUT-LOVELACE      PIC 9(18)V VALUE 0\.  
77  REQUIRED-SIGNER-HASH      PIC X(56) VALUE "a1b2c3...".

#### **LINKAGE SECTION**

Defines the data structures for the **Datum**, **Redeemer**, and **Script Context**. These are the primary inputs to the validator. The names are fixed by the CABOL specification.

LINKAGE SECTION.  
01  DATUM-RECORD.  
    05 VESTING-OWNER          PIC X(56).  
    05 BENEFICIARY-PKH        PIC X(56).  
    05 VESTING-DATE           PIC 9(18)V.

01  REDEEMER-RECORD.  
    05 ACTION-CHOICE          PIC X(8).

01  SCRIPT-TRANSACTION.  
    05 TX-INFO.  
       10 TX-VALID-RANGE.  
          15 VALID-FROM        PIC 9(18)V.  
       10 TX-SIGNATORIES       OCCURS 0 TO 20 TIMES.  
          15 SIGNER-PKH        PIC X(56).  
    05 SCRIPT-PURPOSE         PIC X(8).

### **3.4. PROCEDURE DIVISION**

Contains the executable logic of the smart contract. It uses the data defined in the DATA DIVISION to perform validation checks.

## **4\. UPLC Mapping and CEK Machine Semantics**

This section provides the formal specification for compiling CABOL into Untyped Plutus Core (UPLC) and how the resulting code evaluates on the CEK machine, as defined in the Plutus Core specification.

### **4.1. Data Type Mapping**

The mapping from CABOL data descriptions to UPLC types is fundamental.

| CABOL Type | UPLC Representation | Notes |
| :---- | :---- | :---- |
| PIC 9(n)V (Numeric) | (con integer \<value\>) | Mapped to the UPLC integer builtin type. |
| PIC X(n) (Alphanumeric) | (con bytestring \<value\>) | Mapped to the UPLC bytestring builtin type. |
| **Group Item** (e.g., 01 RECORD.) | (constr \<tag\> \[field1 field2 ...\]) or nested (con (pair a b)) | A CABOL record is mapped to a UPLC Data object, typically using the Constr constructor. The compiler maintains the mapping from field names to list indices. |
| **Table** (OCCURS n TIMES) | (con (list T) \[item1 item2 ...\]) | Mapped to the UPLC list builtin type. |
| **88-level Item** (Condition Name) | (lam p (builtin equalsByteString) p (con bytestring "VALUE")) | An 88-level item compiles into a lambda that performs the specified comparison, returning a boolean. |

### **4.2. CABOL to UPLC Compilation Strategy**

A CABOL program is compiled into a single, complete UPLC program. The strategy transforms the imperative, stateful paradigm of CABOL into a pure, functional UPLC expression that can be evaluated by the CEK machine.

#### **4.2.1. Program Entry Point**

Every CABOL validator script currently targets Plutus V3. At the on-chain UPLC
boundary it is a lambda term that accepts one `ScriptContext` data argument.
The familiar datum, redeemer, and context records remain source-level LINKAGE
SECTION views; the compiler extracts the corresponding pieces from the V3
`ScriptContext`.

(program 1.1.0  
  (lam script\_context\_data  
    \-- Compiled body of the PROCEDURE DIVISION begins here  
    ...  
  )  
)

The source-level names for datum, redeemer, and context records are bound after
the compiler deserializes the raw `script_context_data`.

#### **4.2.2. State Management via CEK Environment**

The CEK machine's environment (ρ) is the key to emulating CABOL's imperative state. WORKING-STORAGE variables are not memory locations but are instead UPLC variables bound within the environment.

A statement like MOVE A TO B does not modify a value in place. Instead, it creates a new UPLC term where B is rebound to the value of A for all subsequent computations. This is achieved through nested lambda applications, which simulate let-bindings:

* **CABOL:**  
  MOVE 100 TO VAR-A.  
  ADD 5 TO VAR-A.

* **UPLC Equivalent:**  
  \[ (lam VAR-A \-- Start of scope for VAR-A  
      \[ (lam VAR-A \-- Start of new scope for VAR-A, shadowing the old one  
          \-- Rest of the program uses the new VAR-A  
          ...  
        )  
        \-- Compute the new value for VAR-A  
        \[ (builtin addInteger) VAR-A (con integer 5\) \]  
      \]  
    )  
    \-- The initial value for VAR-A  
    (con integer 100\)  
  \]

In the CEK machine, this translates to:

1. The term (con integer 100\) is evaluated to a value \<con integer 100\>.  
2. The machine returns (◁) to the frame \[ \_ (lam VAR-A ...)\], binding VAR-A to \<con integer 100\> in its environment ρ.  
3. The inner expression is then evaluated in this new environment. This process efficiently manages state by extending the environment rather than mutating memory.

#### **4.2.3. Deserializing Linkage Section Data**

The first task of the compiled UPLC code is to deserialize the raw
`script_context_data`, extract the source-level datum/redeemer/context views,
and bind them to the structured forms defined in the LINKAGE SECTION. This is
done using a sequence of unConstrData, unListData, unIData, etc., built-in
functions. The result is a set of bound variables corresponding to the named
fields in the CABOL source.

### **4.3. Verb-to-UPLC Mapping**

The core of the compilation is the translation of PROCEDURE DIVISION verbs into UPLC terms.

| CABOL Verb/Statement | UPLC Term Structure (M\_rest is the compiled remainder of the program) |
| :---- | :---- |
| **ACCEPT TRANSACTION** | (con unit ()) |
| **REJECT TRANSACTION** | (error) |
| **IF condition ... ELSE ... END-IF** | \[ \[ \[ (builtin ifThenElse) (force condition\_bool) \] (delay M\_then) \] (delay M\_else) \] |
| **VALIDATE condition** | \[ \[ \[ (builtin ifThenElse) (force condition\_bool) \] (delay M\_rest) \] (delay (error)) \] |
| **PERFORM VARYING I FROM ...** | \[ (lam loop (lam list (lam acc ...))) initial\_list initial\_acc \] |
| **MOVE A TO B** | \[ (lam B M\_rest) A\_val \] |
| **ADD A TO B** | \[ (lam B M\_rest) \[ (builtin addInteger) A\_val B\_val \] \] |
| **COMPUTE C \= A \+ B** | \[ (lam C M\_rest) \[ (builtin addInteger) A\_val B\_val \] \] |

### **4.4. The CEK Machine Evaluation Walkthrough**

Consider a simple CABOL statement: VALIDATE SIGNATURE OF BENEFICIARY-PKH.

1. **Compilation:** This compiles to UPLC similar to:  
   \-- Assume check\_sig is a lambda that evaluates to a boolean  
   \-- (force \[ (builtin equalsInteger) ... \])  
   (lam BENEFICIARY-PKH  
     (lam SCRIPT-TRANSACTION  
       \[ \[ \[ (builtin ifThenElse) (force (check\_sig BENEFICIARY-PKH SCRIPT-TRANSACTION)) \]  
           (delay (con unit ())) \] \-- M\_rest is just success  
           (delay (error))  
       \]  
     )  
   )

2. **Initial CEK State:** To start evaluation, the machine is in the state: s; ρ ▷ M, where s is the initial empty stack \[\], ρ contains the bindings for BENEFICIARY-PKH and SCRIPT-TRANSACTION, and M is the (builtin ifThenElse) application.  
3. **Compute Phase (▷):**  
   * The machine sees the application \[ \[ \[ (builtin ifThenElse) ... \] ... \] ... \]. It pushes frames onto the stack s to remember the arguments it needs to evaluate later.  
   * The stack might look like: \[(delay (error))\] · \[\_(delay (con unit ()))\] · \[\_(builtin ifThenElse)\] · s  
   * The machine now computes the condition: ▷ (force (check\_sig ...)).  
   * It pushes a (force\_) frame and evaluates (check\_sig ...). This involves further built-in calls (unListData, elem, etc.) on the SCRIPT-TRANSACTION.  
   * Eventually, (check\_sig ...) reduces to a value, for instance, \<con bool True\>.  
4. **Return Phase (◁):**  
   * The machine is in state s' ◁ \<con bool True\>. The top of the stack is the (force\_) frame.  
   * Applying force to a value has no effect. The machine returns again: s'' ◁ \<con bool True\>.  
   * The top of the stack is now the frame for the ifThenElse builtin. The machine has all its arguments: the condition (\<con bool True\>), the then branch (\<delay (con unit ())\>), and the else branch (\<delay (error)\>).  
   * The ifThenElse builtin logic is executed. Since the condition is True, it returns the *first* argument, \<delay (con unit ())\>.  
5. **Final Steps:**  
   * The machine must now evaluate the result: s\_final ▷ (force \<delay (con unit ())\>).  
   * This reduces to s\_final ▷ (con unit ()).  
   * This evaluates to the value \<con unit ()\>.  
   * The stack is now empty. The machine halts in the success state: \[\] ◁ \<con unit ()\>.

If the signature was missing, check\_sig would have returned \<con bool False\>. The ifThenElse builtin would have returned \<delay (error)\>. The machine would then evaluate (force \<delay (error)\>), which reduces to (error), immediately halting the machine in a failed state.

## **5\. Example Smart Contracts**

... (Examples remain the same) ...
