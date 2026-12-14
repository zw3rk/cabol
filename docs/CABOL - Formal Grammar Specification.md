> **Historical / Superseded:** this document predates the v0.2.0 open-world Cardano IR compiler and may describe retired syntax or routes.
> Current references: [USAGE.md](../USAGE.md), [lode/ARCHITECTURE.md](../lode/ARCHITECTURE.md) and [lode/STATE.md](../lode/STATE.md).

# **CABOL Formal Grammar Specification**

This document provides the formal grammar for the CABOL language, based on the cabol_spec_v1 specification with extended features. The notation is a simplified Backus-Naur Form (BNF).

* ::= means "is defined as".  
* | separates alternative choices.  
* [ ... ] indicates an optional element.  
* { ... } indicates one or more repetitions of the element.  
* < ... > denotes a non-terminal symbol.  
* Keywords are in UPPERCASE.  
* Terminal symbols like user-defined names and literals are in lowercase.

## **1. Top-Level Structure**

<cabol-program> ::= <identification-division>  
                    <environment-division>  
                    <data-division>  
                    <procedure-division>  
                    <end-program-statement>

## **2. IDENTIFICATION DIVISION**

<identification-division> ::= IDENTIFICATION DIVISION.  
                              <contract-id-paragraph>  
                              [ <author-paragraph> ]  
                              [ <version-paragraph> ]  
                              [ <date-written-paragraph> ]  
                              [ <contract-hash-paragraph> ]  
                              [ <minting-policy-paragraph> ]

<contract-id-paragraph>      ::= CONTRACT-ID. <contract-name>.  
<author-paragraph>           ::= AUTHOR. <author-name>.  
<version-paragraph>          ::= VERSION. <literal>.  
<date-written-paragraph>     ::= DATE-WRITTEN. <date>.  
<contract-hash-paragraph>    ::= CONTRACT-HASH IS <literal>.  
<minting-policy-paragraph>   ::= MINTING-POLICY-OF <literal>.

<contract-name> ::= <identifier>  
<author-name>   ::= <identifier> | <literal>  
<date>          ::= <literal>

## **3. ENVIRONMENT DIVISION**

<environment-division> ::= ENVIRONMENT DIVISION.  
                           [ <configuration-section> ]  
                           [ <on-chain-io-section> ]

<configuration-section> ::= CONFIGURATION SECTION.  
                            [ <special-names-paragraph> ]

<special-names-paragraph> ::= SPECIAL-NAMES. [ DECIMAL-POINT IS COMMA. ]

<on-chain-io-section> ::= ON-CHAIN-IO SECTION.  
                          [ <reference-script-control> ]  
                          [ <reference-input-control> ]

<reference-script-control> ::= REFERENCE-SCRIPT-CONTROL.  
                               { <select-script-statement> | <select-key-hash-statement> | <select-byte-constant-statement> }

<reference-input-control> ::= REFERENCE-INPUT-CONTROL.  
                              { <select-utxo-statement> }

<select-script-statement> ::= SELECT <identifier> ASSIGN TO SCRIPT-HASH <literal>.  
<select-key-hash-statement> ::= SELECT <identifier> ASSIGN TO KEY-HASH <literal>.
<select-byte-constant-statement> ::= SELECT <identifier> ASSIGN TO <select-byte-kind> <literal>.
<select-byte-kind> ::= POLICY-ID | ASSET-NAME | DATUM-HASH
<select-utxo-statement>   ::= SELECT <identifier> ASSIGN TO UTXO-REFERENCE <literal>.

## **4. DATA DIVISION**

<data-division> ::= DATA DIVISION.  
                    [ <working-storage-section> ]  
                    [ <linkage-section> ]

<working-storage-section> ::= WORKING-STORAGE SECTION.  
                              { <data-description-entry> }

<linkage-section> ::= LINKAGE SECTION.  
                      { <linkage-record> }

<linkage-record> ::= 01 <identifier>. { <data-description-entry> }

<data-description-entry> ::= <level-number> <identifier>  
                                [ <pic-clause> ]  
                                [ <usage-clause> ]  
                                [ <occurs-clause> ]  
                                [ <value-clause> ]  
                                .  
                           | <condition-name-entry>

<condition-name-entry> ::= 88 <identifier> VALUE IS <literal>.

<level-number> ::= "77" | "01" | "05" | "10" | "15" | "20" | "25"

<pic-clause>     ::= { PICTURE | PIC } [ IS ] <pic-string>  
<usage-clause>   ::= [ USAGE [ IS ] ] ( DISPLAY | COMPUTATIONAL-5 | COMP-5 | BINARY )  
<occurs-clause>  ::= OCCURS <integer> TIMES [ INDEXED BY <identifier> ]  
<value-clause>   ::= [ VALUE [ IS ] ] ( <literal> | <integer> | ZERO | ZEROS | ZEROES )

<pic-string> ::= <string-of-S-9-V-X-A-U-characters>

## **5. PROCEDURE DIVISION**

<procedure-division> ::= PROCEDURE DIVISION.  
                         { <paragraph> }

<paragraph> ::= <paragraph-name>. { <sentence> }

<sentence> ::= { <statement> } .

<statement> ::= <if-statement>  
              | <evaluate-statement>  
              | <perform-statement>  
              | <move-statement>  
              | <compute-statement>  
              | <add-statement>  
              | <subtract-statement>  
              | <inspect-statement>  
              | <validate-statement>  
              | <assert-statement>  
              | <reject-statement>

<if-statement> ::= IF <condition>  
                       <statement> { <statement> }  
                   [ ELSE  
                       <statement> { <statement> } ]  
                   END-IF

<evaluate-statement> ::= EVALUATE ( <identifier> | TRUE )  
                           { WHEN <value-or-condition> <statement> { <statement> } }  
                         [ WHEN OTHER <statement> { <statement> } ]  
                         END-EVALUATE

<perform-statement> ::= PERFORM VARYING <identifier> FROM <operand> BY <operand>  
                          UNTIL <condition>  
                          { <statement> }  
                        END-PERFORM
                      | PERFORM <paragraph-name>

<move-statement>      ::= MOVE <operand> TO <identifier>  
<add-statement>       ::= ADD <operand> TO <identifier>  
<subtract-statement>  ::= SUBTRACT <operand> FROM <identifier>  
<compute-statement>   ::= COMPUTE <identifier> = <arithmetic-expression>

<inspect-statement> ::= INSPECT <identifier>  
                        TALLYING <identifier>  
                        FOR ( <identifier> | ANY ASSET OF <identifier> | ALL <identifier> )

<validate-statement> ::= VALIDATE SIGNATURE OF <identifier>  
                       | VALIDATE TIME-RANGE IS ( AFTER | BEFORE ) <identifier>

<assert-statement> ::= ASSERT OUTPUT <integer> ( HAS-VALUE <identifier> | HAS-DATUM <identifier> | MATCHES <identifier> )  
                     | ASSERT MINTED-VALUE IS <identifier>

<reject-statement> ::= REJECT [ BECAUSE <literal> ]

<end-program-statement> ::= END CONTRACT <contract-name>.

## **6. Primitives and Expressions**

<condition> ::= <arithmetic-expression> <relational-operator> <arithmetic-expression>  
              | <identifier> [ <qualified-reference> ]
              | <identifier> [ <qualified-reference> ] <condition-name>  
              | <identifier> CONTAINS <identifier>
              | <identifier> [ <qualified-reference> ] CONTAINS <operand>
              | <operand> IN <identifier> [ <qualified-reference> ]
              | NOT <condition>
              | <condition> ( AND | OR ) <condition>
              | FUNCTION <function-name> ( <function-arguments> )

<relational-operator> ::= ( IS [ NOT ] { EQUAL TO | = } )
                        | ( IS [ NOT ] { LESS THAN | < } )
                        | ( IS [ NOT ] { GREATER THAN | > } )
                        | ( IS [ NOT ] { LESS THAN OR EQUAL TO | <= } )
                        | ( IS [ NOT ] { GREATER THAN OR EQUAL TO | >= } )
                        | =
                        | NOT =
                        | <
                        | >
                        | <=
                        | >=

<operand> ::= <identifier> [ <qualified-reference> ] [ <array-reference> ]
            | <literal> 
            | <integer>
            | <function-call>

<array-reference> ::= ( <integer> { , <integer> } )
                    | ( <identifier> { , <identifier> } )

<qualified-reference> ::= { OF <identifier> }
                        | { IN <identifier> }

<arithmetic-expression> ::= <term> { ( + | - ) <term> }

<term> ::= <factor> { ( * | / ) <factor> }

<factor> ::= <operand>
           | ( <arithmetic-expression> )
           | <function-call>

<function-call> ::= FUNCTION <function-name> ( <function-arguments> )

<function-name> ::= SHA2-256 | SHA3-256 | BLAKE2B-256
                  | VERIFY-ED25519-SIGNATURE 
                  | VERIFY-ECDSA-SECP256K1-SIGNATURE
                  | VERIFY-SCHNORR-SECP256K1-SIGNATURE
                  | ENCODE-UTF8 | DECODE-UTF8
                  | APPEND-BYTES | LENGTH-BYTES | SLICE-BYTES
                  | EQUALS-BYTES | BYTES-TO-HEX | HEX-TO-BYTES
                  | MOD-INTEGER | QUOTIENT-INTEGER | REMAINDER-INTEGER
                  | I-DATA | UN-I-DATA | B-DATA | UN-B-DATA
                  | LIST-DATA | HEAD-LIST | TAIL-LIST | NULL-LIST
                  | CONSTR-DATA | UN-CONSTR-DATA
                  | MAP-DATA | UN-MAP-DATA
                  | SERIALISE-DATA

<function-arguments> ::= <operand> { , <operand> }

<value-or-condition> ::= <literal> | <integer> | <identifier> | <condition>

<identifier> ::= <a-cobol-like-variable-name>  
<literal>    ::= "..." | '...'  
<integer>    ::= <digits>
