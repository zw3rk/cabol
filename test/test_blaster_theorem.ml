(** Blaster theorem annotation tests. *)

open OUnit2

let base_contract verification =
  Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-THEOREM-TEST.
SCRIPT-PURPOSE. SPENDING.

DATA DIVISION.
LINKAGE SECTION.
01 VESTING-DATUM.
   05 BENEFICIARY-PKH PIC X(56).
   05 DEADLINE-TIMESTAMP PIC S9(18) USAGE COMP-5.
01 VESTING-REDEEMER.
   05 FILLER PIC X(1).
01 VESTING-CONTEXT.
   05 SCR-SIGNATORIES FIELD-INDEX SIGNATORIES OCCURS 10 TIMES.
      10 SCR-SIGNATORY-PKH PIC X(56).
   05 SCR-VALID-RANGE FIELD-INDEX VALID-RANGE.
      10 SCR-RANGE-START PIC S9(18) USAGE COMP-5.

%s
PROCEDURE DIVISION.
MAIN.
    VALIDATE SIGNATURE OF BENEFICIARY-PKH.
    VALIDATE TIME-RANGE IS AFTER DEADLINE-TIMESTAMP.
    ACCEPT.

END CONTRACT BLASTER-THEOREM-TEST.
|} verification

let spending_theorem = {|
VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM VESTING-SUCCESS-IMPLIES-UNLOCK-CONDITIONS.
   FOR SPENDING.
   ASSUME VALID LEDGER CONTEXT.
   IF SCRIPT ACCEPTS
      THEN TRANSACTION SIGNED BY BENEFICIARY-PKH
       AND VALIDITY-RANGE START IS AFTER DEADLINE-TIMESTAMP.
END-THEOREM.

|}

let true_theorem = {|
VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM ACCEPT-SUCCESS-IS-TRUE.
   FOR SPENDING.
   IF SCRIPT ACCEPTS THEN TRUE.
END-THEOREM.

|}

let minting_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-MINT-THEOREM-TEST.
SCRIPT-PURPOSE. MINTING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
ON-CHAIN-IO SECTION.
REFERENCE-INPUT-CONTROL.
    SELECT MINT-AUTH-UTXO ASSIGN TO
        UTXO-REFERENCE "a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4#0".

DATA DIVISION.
LINKAGE SECTION.
01 MINT-REDEEMER.
   05 FILLER PIC X(1).
01 MINT-DATUM.
   05 FILLER PIC X(1).
01 MINT-CONTEXT.
   05 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 20 TIMES.
      10 SCR-INPUT-TX-HASH PIC X(64).
      10 SCR-INPUT-TX-IDX PIC 9(5).
   05 SCR-MINTED FIELD-INDEX MINT OCCURS 5 TIMES.
      10 SCR-MINTED-POLICY PIC X(56).
      10 SCR-MINTED-NAME PIC X(64).
      10 SCR-MINTED-QTY PIC S9(18) USAGE COMP-5.

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM NFT-MINT-SUCCESS-IMPLIES-ONE-SHOT.
   FOR MINTING.
   ASSUME VALID LEDGER CONTEXT.
   IF SCRIPT ACCEPTS
      THEN INPUTS CONTAIN MINT-AUTH-UTXO COUNT 1
       AND MINT CONTAINS CURRENT-POLICY-ID ASSET-COUNT 1
       AND MINT CONTAINS CURRENT-POLICY-ID TOTAL-QUANTITY 1.
END-THEOREM.

END CONTRACT BLASTER-MINT-THEOREM-TEST.
|}

let minting_policy_id_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-MINT-POLICY-ID-THEOREM-TEST.
SCRIPT-PURPOSE. MINTING.

DATA DIVISION.
LINKAGE SECTION.
01 POLICY-REDEEMER.
   05 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
01 POLICY-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM MINT-SUCCESS-USES-EXPECTED-POLICY.
   FOR MINTING.
   ASSUME VALID LEDGER CONTEXT.
   IF SCRIPT ACCEPTS
      THEN CURRENT-POLICY-ID IS EXPECTED-POLICY-ID OF POLICY-REDEEMER.
END-THEOREM.

END CONTRACT BLASTER-MINT-POLICY-ID-THEOREM-TEST.
|}

let input_utxo_redeemer_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-INPUT-UTXO-REDEEMER-THEOREM-TEST.
SCRIPT-PURPOSE. MINTING.

DATA DIVISION.
LINKAGE SECTION.
01 CLAIM-REDEEMER.
   05 AUTH-UTXO.
      10 AUTH-TX-HASH PIC X(64) USAGE TX-HASH.
      10 AUTH-TX-INDEX PIC S9(18) USAGE COMP-5.
   05 EXPECTED-COUNT PIC S9(18) USAGE COMP-5.
01 CLAIM-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM MINT-SUCCESS-CONSUMES-REDEEMER-UTXO.
   FOR MINTING.
   ASSUME VALID LEDGER CONTEXT.
   IF SCRIPT ACCEPTS
      THEN INPUTS CONTAIN AUTH-UTXO OF CLAIM-REDEEMER
           COUNT EXPECTED-COUNT OF CLAIM-REDEEMER.
END-THEOREM.

END CONTRACT BLASTER-INPUT-UTXO-REDEEMER-THEOREM-TEST.
|}

let input_utxo_bad_field_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-INPUT-UTXO-BAD-FIELD-THEOREM-TEST.
SCRIPT-PURPOSE. MINTING.

DATA DIVISION.
LINKAGE SECTION.
01 CLAIM-REDEEMER.
   05 AUTH-UTXO PIC X(56) USAGE POLICY-ID.
01 CLAIM-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM MINT-SUCCESS-CONSUMES-BAD-UTXO.
   FOR MINTING.
   IF SCRIPT ACCEPTS
      THEN INPUTS CONTAIN AUTH-UTXO OF CLAIM-REDEEMER COUNT 1.
END-THEOREM.

END CONTRACT BLASTER-INPUT-UTXO-BAD-FIELD-THEOREM-TEST.
|}

let minting_policy_id_literal_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-MINT-POLICY-ID-LITERAL-THEOREM-TEST.
SCRIPT-PURPOSE. MINTING.

DATA DIVISION.
LINKAGE SECTION.
01 POLICY-REDEEMER.
   05 FILLER PIC X(1).
01 POLICY-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM MINT-SUCCESS-USES-LITERAL-POLICY.
   FOR MINTING.
   IF SCRIPT ACCEPTS
      THEN CURRENT-POLICY-ID IS "abcd".
END-THEOREM.

END CONTRACT BLASTER-MINT-POLICY-ID-LITERAL-THEOREM-TEST.
|}

let minting_policy_id_integer_field_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-MINT-POLICY-ID-BAD-FIELD-THEOREM-TEST.
SCRIPT-PURPOSE. MINTING.

DATA DIVISION.
LINKAGE SECTION.
01 POLICY-REDEEMER.
   05 EXPECTED-POLICY-ID PIC S9(18) USAGE COMP-5.
01 POLICY-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM MINT-SUCCESS-USES-BAD-POLICY-FIELD.
   FOR MINTING.
   IF SCRIPT ACCEPTS
      THEN CURRENT-POLICY-ID IS EXPECTED-POLICY-ID OF POLICY-REDEEMER.
END-THEOREM.

END CONTRACT BLASTER-MINT-POLICY-ID-BAD-FIELD-THEOREM-TEST.
|}

let cert_index_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-CERT-INDEX-THEOREM-TEST.
SCRIPT-PURPOSE. CERTIFYING.

DATA DIVISION.
LINKAGE SECTION.
01 CERT-REDEEMER.
   05 EXPECTED-CERT-INDEX PIC S9(18) USAGE COMP-5.
01 CERT-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM CERT-SUCCESS-USES-EXPECTED-INDEX.
   FOR CERTIFYING.
   ASSUME VALID LEDGER CONTEXT.
   IF SCRIPT ACCEPTS
      THEN CURRENT-CERT-INDEX IS EXPECTED-CERT-INDEX OF CERT-REDEEMER.
END-THEOREM.

END CONTRACT BLASTER-CERT-INDEX-THEOREM-TEST.
|}

let cert_index_literal_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-CERT-INDEX-LITERAL-THEOREM-TEST.
SCRIPT-PURPOSE. CERTIFYING.

DATA DIVISION.
LINKAGE SECTION.
01 CERT-REDEEMER.
   05 FILLER PIC X(1).
01 CERT-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM CERT-SUCCESS-USES-LITERAL-INDEX.
   FOR CERTIFYING.
   IF SCRIPT ACCEPTS
      THEN CURRENT-CERT-INDEX IS 2.
END-THEOREM.

END CONTRACT BLASTER-CERT-INDEX-LITERAL-THEOREM-TEST.
|}

let cert_index_bytes_field_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-CERT-INDEX-BAD-FIELD-THEOREM-TEST.
SCRIPT-PURPOSE. CERTIFYING.

DATA DIVISION.
LINKAGE SECTION.
01 CERT-REDEEMER.
   05 EXPECTED-CERT-INDEX PIC X(56) USAGE POLICY-ID.
01 CERT-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM CERT-SUCCESS-USES-BAD-INDEX-FIELD.
   FOR CERTIFYING.
   IF SCRIPT ACCEPTS
      THEN CURRENT-CERT-INDEX IS EXPECTED-CERT-INDEX OF CERT-REDEEMER.
END-THEOREM.

END CONTRACT BLASTER-CERT-INDEX-BAD-FIELD-THEOREM-TEST.
|}

let cert_constr_tag_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-CERT-TAG-THEOREM-TEST.
SCRIPT-PURPOSE. CERTIFYING.

DATA DIVISION.
LINKAGE SECTION.
01 CERT-REDEEMER.
   05 EXPECTED-CERT-TAG PIC S9(18) USAGE COMP-5.
01 CERT-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM CERT-SUCCESS-USES-EXPECTED-TAG.
   FOR CERTIFYING.
   ASSUME VALID LEDGER CONTEXT.
   IF SCRIPT ACCEPTS
      THEN CURRENT-CERTIFICATE CONSTR-TAG IS EXPECTED-CERT-TAG OF CERT-REDEEMER.
END-THEOREM.

END CONTRACT BLASTER-CERT-TAG-THEOREM-TEST.
|}

let cert_constr_tag_literal_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-CERT-TAG-LITERAL-THEOREM-TEST.
SCRIPT-PURPOSE. CERTIFYING.

DATA DIVISION.
LINKAGE SECTION.
01 CERT-REDEEMER.
   05 FILLER PIC X(1).
01 CERT-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM CERT-SUCCESS-USES-LITERAL-TAG.
   FOR CERTIFYING.
   IF SCRIPT ACCEPTS
      THEN CURRENT-CERTIFICATE CONSTR-TAG IS 4.
END-THEOREM.

END CONTRACT BLASTER-CERT-TAG-LITERAL-THEOREM-TEST.
|}

let cert_constr_tag_bytes_field_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-CERT-TAG-BAD-FIELD-THEOREM-TEST.
SCRIPT-PURPOSE. CERTIFYING.

DATA DIVISION.
LINKAGE SECTION.
01 CERT-REDEEMER.
   05 EXPECTED-CERT-TAG PIC X(56) USAGE POLICY-ID.
01 CERT-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM CERT-SUCCESS-USES-BAD-TAG-FIELD.
   FOR CERTIFYING.
   IF SCRIPT ACCEPTS
      THEN CURRENT-CERTIFICATE CONSTR-TAG IS EXPECTED-CERT-TAG OF CERT-REDEEMER.
END-THEOREM.

END CONTRACT BLASTER-CERT-TAG-BAD-FIELD-THEOREM-TEST.
|}

let proposal_index_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-PROPOSAL-INDEX-THEOREM-TEST.
SCRIPT-PURPOSE. PROPOSING.

DATA DIVISION.
LINKAGE SECTION.
01 PROPOSAL-REDEEMER.
   05 EXPECTED-PROPOSAL-INDEX PIC S9(18) USAGE COMP-5.
01 PROPOSAL-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM PROPOSAL-SUCCESS-USES-EXPECTED-INDEX.
   FOR PROPOSING.
   ASSUME VALID LEDGER CONTEXT.
   IF SCRIPT ACCEPTS
      THEN CURRENT-PROPOSAL-INDEX IS EXPECTED-PROPOSAL-INDEX OF PROPOSAL-REDEEMER.
END-THEOREM.

END CONTRACT BLASTER-PROPOSAL-INDEX-THEOREM-TEST.
|}

let proposal_index_literal_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-PROPOSAL-INDEX-LITERAL-THEOREM-TEST.
SCRIPT-PURPOSE. PROPOSING.

DATA DIVISION.
LINKAGE SECTION.
01 PROPOSAL-REDEEMER.
   05 FILLER PIC X(1).
01 PROPOSAL-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM PROPOSAL-SUCCESS-USES-LITERAL-INDEX.
   FOR PROPOSING.
   IF SCRIPT ACCEPTS
      THEN CURRENT-PROPOSAL-INDEX IS 3.
END-THEOREM.

END CONTRACT BLASTER-PROPOSAL-INDEX-LITERAL-THEOREM-TEST.
|}

let proposal_index_bytes_field_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-PROPOSAL-INDEX-BAD-FIELD-THEOREM-TEST.
SCRIPT-PURPOSE. PROPOSING.

DATA DIVISION.
LINKAGE SECTION.
01 PROPOSAL-REDEEMER.
   05 EXPECTED-PROPOSAL-INDEX PIC X(56) USAGE POLICY-ID.
01 PROPOSAL-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM PROPOSAL-SUCCESS-USES-BAD-INDEX-FIELD.
   FOR PROPOSING.
   IF SCRIPT ACCEPTS
      THEN CURRENT-PROPOSAL-INDEX IS EXPECTED-PROPOSAL-INDEX OF PROPOSAL-REDEEMER.
END-THEOREM.

END CONTRACT BLASTER-PROPOSAL-INDEX-BAD-FIELD-THEOREM-TEST.
|}

let proposal_action_tag_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-PROPOSAL-ACTION-TAG-THEOREM-TEST.
SCRIPT-PURPOSE. PROPOSING.

DATA DIVISION.
LINKAGE SECTION.
01 PROPOSAL-REDEEMER.
   05 EXPECTED-ACTION-TAG PIC S9(18) USAGE COMP-5.
01 PROPOSAL-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM PROPOSAL-SUCCESS-USES-EXPECTED-ACTION.
   FOR PROPOSING.
   ASSUME VALID LEDGER CONTEXT.
   IF SCRIPT ACCEPTS
      THEN CURRENT-PROPOSAL ACTION CONSTR-TAG IS EXPECTED-ACTION-TAG OF PROPOSAL-REDEEMER.
END-THEOREM.

END CONTRACT BLASTER-PROPOSAL-ACTION-TAG-THEOREM-TEST.
|}

let proposal_action_tag_literal_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-PROPOSAL-ACTION-TAG-LITERAL-THEOREM-TEST.
SCRIPT-PURPOSE. PROPOSING.

DATA DIVISION.
LINKAGE SECTION.
01 PROPOSAL-REDEEMER.
   05 FILLER PIC X(1).
01 PROPOSAL-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM PROPOSAL-SUCCESS-USES-LITERAL-ACTION.
   FOR PROPOSING.
   IF SCRIPT ACCEPTS
      THEN CURRENT-PROPOSAL ACTION CONSTR-TAG IS 2.
END-THEOREM.

END CONTRACT BLASTER-PROPOSAL-ACTION-TAG-LITERAL-THEOREM-TEST.
|}

let proposal_action_tag_bytes_field_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-PROPOSAL-ACTION-TAG-BAD-FIELD-THEOREM-TEST.
SCRIPT-PURPOSE. PROPOSING.

DATA DIVISION.
LINKAGE SECTION.
01 PROPOSAL-REDEEMER.
   05 EXPECTED-ACTION-TAG PIC X(56) USAGE POLICY-ID.
01 PROPOSAL-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM PROPOSAL-SUCCESS-USES-BAD-ACTION-FIELD.
   FOR PROPOSING.
   IF SCRIPT ACCEPTS
      THEN CURRENT-PROPOSAL ACTION CONSTR-TAG IS EXPECTED-ACTION-TAG OF PROPOSAL-REDEEMER.
END-THEOREM.

END CONTRACT BLASTER-PROPOSAL-ACTION-TAG-BAD-FIELD-THEOREM-TEST.
|}

let rewarding_stake_credential_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-STAKE-CRED-THEOREM-TEST.
SCRIPT-PURPOSE. REWARDING.

DATA DIVISION.
LINKAGE SECTION.
01 REWARD-REDEEMER.
   05 EXPECTED-STAKE-SCRIPT-HASH PIC X(56).
01 REWARD-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM REWARD-SUCCESS-USES-EXPECTED-STAKE-SCRIPT.
   FOR REWARDING.
   ASSUME VALID LEDGER CONTEXT.
   IF SCRIPT ACCEPTS
      THEN CURRENT-STAKE-CRED SCRIPT-HASH IS EXPECTED-STAKE-SCRIPT-HASH OF REWARD-REDEEMER.
END-THEOREM.

END CONTRACT BLASTER-STAKE-CRED-THEOREM-TEST.
|}

let rewarding_stake_credential_literal_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-STAKE-CRED-LITERAL-THEOREM-TEST.
SCRIPT-PURPOSE. REWARDING.

DATA DIVISION.
LINKAGE SECTION.
01 REWARD-REDEEMER.
   05 FILLER PIC X(1).
01 REWARD-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM REWARD-SUCCESS-USES-LITERAL-STAKE-SCRIPT.
   FOR REWARDING.
   IF SCRIPT ACCEPTS
      THEN CURRENT-STAKE-CRED SCRIPT-HASH IS "abcd".
END-THEOREM.

END CONTRACT BLASTER-STAKE-CRED-LITERAL-THEOREM-TEST.
|}

let rewarding_stake_credential_integer_field_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-STAKE-CRED-BAD-FIELD-THEOREM-TEST.
SCRIPT-PURPOSE. REWARDING.

DATA DIVISION.
LINKAGE SECTION.
01 REWARD-REDEEMER.
   05 EXPECTED-STAKE-SCRIPT-HASH PIC S9(18) USAGE COMP-5.
01 REWARD-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM REWARD-SUCCESS-USES-BAD-STAKE-SCRIPT.
   FOR REWARDING.
   IF SCRIPT ACCEPTS
      THEN CURRENT-STAKE-CRED SCRIPT-HASH IS EXPECTED-STAKE-SCRIPT-HASH OF REWARD-REDEEMER.
END-THEOREM.

END CONTRACT BLASTER-STAKE-CRED-BAD-FIELD-THEOREM-TEST.
|}

let voting_drep_script_hash_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-VOTER-DREP-THEOREM-TEST.
SCRIPT-PURPOSE. VOTING.

DATA DIVISION.
LINKAGE SECTION.
01 VOTE-REDEEMER.
   05 EXPECTED-DREP-SCRIPT-HASH PIC X(56).
01 VOTE-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM VOTE-SUCCESS-USES-EXPECTED-DREP-SCRIPT.
   FOR VOTING.
   ASSUME VALID LEDGER CONTEXT.
   IF SCRIPT ACCEPTS
      THEN CURRENT-VOTER DREP SCRIPT-HASH IS EXPECTED-DREP-SCRIPT-HASH OF VOTE-REDEEMER.
END-THEOREM.

END CONTRACT BLASTER-VOTER-DREP-THEOREM-TEST.
|}

let voting_drep_script_hash_literal_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-VOTER-DREP-LITERAL-THEOREM-TEST.
SCRIPT-PURPOSE. VOTING.

DATA DIVISION.
LINKAGE SECTION.
01 VOTE-REDEEMER.
   05 FILLER PIC X(1).
01 VOTE-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM VOTE-SUCCESS-USES-LITERAL-DREP-SCRIPT.
   FOR VOTING.
   IF SCRIPT ACCEPTS
      THEN CURRENT-VOTER DREP SCRIPT-HASH IS "abcd".
END-THEOREM.

END CONTRACT BLASTER-VOTER-DREP-LITERAL-THEOREM-TEST.
|}

let voting_drep_script_hash_integer_field_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-VOTER-DREP-BAD-FIELD-THEOREM-TEST.
SCRIPT-PURPOSE. VOTING.

DATA DIVISION.
LINKAGE SECTION.
01 VOTE-REDEEMER.
   05 EXPECTED-DREP-SCRIPT-HASH PIC S9(18) USAGE COMP-5.
01 VOTE-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM VOTE-SUCCESS-USES-BAD-DREP-SCRIPT.
   FOR VOTING.
   IF SCRIPT ACCEPTS
      THEN CURRENT-VOTER DREP SCRIPT-HASH IS EXPECTED-DREP-SCRIPT-HASH OF VOTE-REDEEMER.
END-THEOREM.

END CONTRACT BLASTER-VOTER-DREP-BAD-FIELD-THEOREM-TEST.
|}

let voting_committee_script_hash_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-VOTER-COMMITTEE-THEOREM-TEST.
SCRIPT-PURPOSE. VOTING.

DATA DIVISION.
LINKAGE SECTION.
01 VOTE-REDEEMER.
   05 EXPECTED-COMMITTEE-SCRIPT-HASH PIC X(56).
01 VOTE-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM VOTE-SUCCESS-USES-EXPECTED-COMMITTEE-SCRIPT.
   FOR VOTING.
   ASSUME VALID LEDGER CONTEXT.
   IF SCRIPT ACCEPTS
      THEN CURRENT-VOTER COMMITTEE SCRIPT-HASH IS EXPECTED-COMMITTEE-SCRIPT-HASH OF VOTE-REDEEMER.
END-THEOREM.

END CONTRACT BLASTER-VOTER-COMMITTEE-THEOREM-TEST.
|}

let voting_committee_script_hash_literal_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-VOTER-COMMITTEE-LITERAL-THEOREM-TEST.
SCRIPT-PURPOSE. VOTING.

DATA DIVISION.
LINKAGE SECTION.
01 VOTE-REDEEMER.
   05 FILLER PIC X(1).
01 VOTE-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM VOTE-SUCCESS-USES-LITERAL-COMMITTEE-SCRIPT.
   FOR VOTING.
   IF SCRIPT ACCEPTS
      THEN CURRENT-VOTER COMMITTEE SCRIPT-HASH IS "abcd".
END-THEOREM.

END CONTRACT BLASTER-VOTER-COMMITTEE-LITERAL-THEOREM-TEST.
|}

let voting_committee_script_hash_integer_field_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-VOTER-COMMITTEE-BAD-FIELD-THEOREM-TEST.
SCRIPT-PURPOSE. VOTING.

DATA DIVISION.
LINKAGE SECTION.
01 VOTE-REDEEMER.
   05 EXPECTED-COMMITTEE-SCRIPT-HASH PIC S9(18) USAGE COMP-5.
01 VOTE-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM VOTE-SUCCESS-USES-BAD-COMMITTEE-SCRIPT.
   FOR VOTING.
   IF SCRIPT ACCEPTS
      THEN CURRENT-VOTER COMMITTEE SCRIPT-HASH IS EXPECTED-COMMITTEE-SCRIPT-HASH OF VOTE-REDEEMER.
END-THEOREM.

END CONTRACT BLASTER-VOTER-COMMITTEE-BAD-FIELD-THEOREM-TEST.
|}

let voting_stake_pool_key_hash_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-VOTER-STAKE-POOL-THEOREM-TEST.
SCRIPT-PURPOSE. VOTING.

DATA DIVISION.
LINKAGE SECTION.
01 VOTE-REDEEMER.
   05 EXPECTED-STAKE-POOL-KEY-HASH PIC X(56).
01 VOTE-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM VOTE-SUCCESS-USES-EXPECTED-STAKE-POOL.
   FOR VOTING.
   ASSUME VALID LEDGER CONTEXT.
   IF SCRIPT ACCEPTS
      THEN CURRENT-VOTER STAKE-POOL KEY-HASH IS EXPECTED-STAKE-POOL-KEY-HASH OF VOTE-REDEEMER.
END-THEOREM.

END CONTRACT BLASTER-VOTER-STAKE-POOL-THEOREM-TEST.
|}

let voting_stake_pool_key_hash_literal_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-VOTER-STAKE-POOL-LITERAL-THEOREM-TEST.
SCRIPT-PURPOSE. VOTING.

DATA DIVISION.
LINKAGE SECTION.
01 VOTE-REDEEMER.
   05 FILLER PIC X(1).
01 VOTE-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM VOTE-SUCCESS-USES-LITERAL-STAKE-POOL.
   FOR VOTING.
   IF SCRIPT ACCEPTS
      THEN CURRENT-VOTER STAKE-POOL KEY-HASH IS "abcd".
END-THEOREM.

END CONTRACT BLASTER-VOTER-STAKE-POOL-LITERAL-THEOREM-TEST.
|}

let voting_stake_pool_key_hash_integer_field_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-VOTER-STAKE-POOL-BAD-FIELD-THEOREM-TEST.
SCRIPT-PURPOSE. VOTING.

DATA DIVISION.
LINKAGE SECTION.
01 VOTE-REDEEMER.
   05 EXPECTED-STAKE-POOL-KEY-HASH PIC S9(18) USAGE COMP-5.
01 VOTE-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM VOTE-SUCCESS-USES-BAD-STAKE-POOL.
   FOR VOTING.
   IF SCRIPT ACCEPTS
      THEN CURRENT-VOTER STAKE-POOL KEY-HASH IS EXPECTED-STAKE-POOL-KEY-HASH OF VOTE-REDEEMER.
END-THEOREM.

END CONTRACT BLASTER-VOTER-STAKE-POOL-BAD-FIELD-THEOREM-TEST.
|}

let nested_datum_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-NESTED-DATUM-THEOREM-TEST.
SCRIPT-PURPOSE. SPENDING.

DATA DIVISION.
LINKAGE SECTION.
01 NESTED-DATUM.
   05 OWNER.
      10 BENEFICIARY-PKH PIC X(56).
   05 TERMS.
      10 DEADLINE-TIMESTAMP PIC S9(18) USAGE COMP-5.
01 NESTED-REDEEMER.
   05 FILLER PIC X(1).
01 NESTED-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM NESTED-SUCCESS-IMPLIES-DATUM-FACTS.
   FOR SPENDING.
   ASSUME VALID LEDGER CONTEXT.
   IF SCRIPT ACCEPTS
      THEN TRANSACTION SIGNED BY BENEFICIARY-PKH
       AND VALIDITY-RANGE START IS AFTER DEADLINE-TIMESTAMP.
END-THEOREM.

END CONTRACT BLASTER-NESTED-DATUM-THEOREM-TEST.
|}

let ambiguous_datum_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-AMBIGUOUS-DATUM-THEOREM-TEST.
SCRIPT-PURPOSE. SPENDING.

DATA DIVISION.
LINKAGE SECTION.
01 AMBIG-DATUM.
   05 PRIMARY.
      10 AMOUNT PIC S9(18) USAGE COMP-5.
   05 BACKUP.
      10 AMOUNT PIC S9(18) USAGE COMP-5.
01 AMBIG-REDEEMER.
   05 FILLER PIC X(1).
01 AMBIG-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM AMBIGUOUS-FIELD.
   FOR SPENDING.
   IF SCRIPT ACCEPTS
      THEN VALIDITY-RANGE START IS AFTER AMOUNT.
END-THEOREM.

END CONTRACT BLASTER-AMBIGUOUS-DATUM-THEOREM-TEST.
|}

let redeemer_field_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-REDEEMER-FIELD-THEOREM-TEST.
SCRIPT-PURPOSE. SPENDING.

DATA DIVISION.
LINKAGE SECTION.
01 CLAIM-DATUM.
   05 BENEFICIARY-PKH PIC X(56).
01 CLAIM-REDEEMER.
   05 CLAIM.
      10 CLAIM-AFTER-TIMESTAMP PIC S9(18) USAGE COMP-5.
01 CLAIM-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM REDEEMER-SUCCESS-IMPLIES-CLAIM-WINDOW.
   FOR SPENDING.
   ASSUME VALID LEDGER CONTEXT.
   IF SCRIPT ACCEPTS
      THEN TRANSACTION SIGNED BY BENEFICIARY-PKH
       AND VALIDITY-RANGE START IS AFTER CLAIM-AFTER-TIMESTAMP.
END-THEOREM.

END CONTRACT BLASTER-REDEEMER-FIELD-THEOREM-TEST.
|}

let ambiguous_datum_redeemer_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-AMBIGUOUS-DATUM-REDEEMER-THEOREM-TEST.
SCRIPT-PURPOSE. SPENDING.

DATA DIVISION.
LINKAGE SECTION.
01 AMBIG-DR-DATUM.
   05 DEADLINE-TIMESTAMP PIC S9(18) USAGE COMP-5.
01 AMBIG-DR-REDEEMER.
   05 DEADLINE-TIMESTAMP PIC S9(18) USAGE COMP-5.
01 AMBIG-DR-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM AMBIGUOUS-DATUM-REDEEMER-FIELD.
   FOR SPENDING.
   IF SCRIPT ACCEPTS
      THEN VALIDITY-RANGE START IS AFTER DEADLINE-TIMESTAMP.
END-THEOREM.

END CONTRACT BLASTER-AMBIGUOUS-DATUM-REDEEMER-THEOREM-TEST.
|}

let qualified_datum_redeemer_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-QUALIFIED-DATUM-REDEEMER-THEOREM-TEST.
SCRIPT-PURPOSE. SPENDING.

DATA DIVISION.
LINKAGE SECTION.
01 QUAL-DR-DATUM.
   05 BENEFICIARY-PKH PIC X(56).
   05 DEADLINE-TIMESTAMP PIC S9(18) USAGE COMP-5.
01 QUAL-DR-REDEEMER.
   05 BENEFICIARY-PKH PIC X(56).
   05 CLAIM.
      10 DEADLINE-TIMESTAMP PIC S9(18) USAGE COMP-5.
01 QUAL-DR-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM QUALIFIED-DATUM-REDEEMER-FIELDS.
   FOR SPENDING.
   IF SCRIPT ACCEPTS
      THEN TRANSACTION SIGNED BY BENEFICIARY-PKH OF QUAL-DR-DATUM
       AND VALIDITY-RANGE START IS AFTER DEADLINE-TIMESTAMP OF CLAIM OF QUAL-DR-REDEEMER.
END-THEOREM.

END CONTRACT BLASTER-QUALIFIED-DATUM-REDEEMER-THEOREM-TEST.
|}

let validity_end_before_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-VALIDITY-END-BEFORE-THEOREM-TEST.
SCRIPT-PURPOSE. SPENDING.

DATA DIVISION.
LINKAGE SECTION.
01 WINDOW-DATUM.
   05 OPEN-AFTER-TIMESTAMP PIC S9(18) USAGE COMP-5.
   05 CLOSE-BEFORE-TIMESTAMP PIC S9(18) USAGE COMP-5.
01 WINDOW-REDEEMER.
   05 FILLER PIC X(1).
01 WINDOW-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM VALIDITY-RANGE-IS-INSIDE-WINDOW.
   FOR SPENDING.
   IF SCRIPT ACCEPTS
      THEN VALIDITY-RANGE START IS AFTER OPEN-AFTER-TIMESTAMP
       AND VALIDITY-RANGE END IS BEFORE CLOSE-BEFORE-TIMESTAMP.
END-THEOREM.

END CONTRACT BLASTER-VALIDITY-END-BEFORE-THEOREM-TEST.
|}

let validity_end_before_literal_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-VALIDITY-END-BEFORE-LITERAL-THEOREM-TEST.
SCRIPT-PURPOSE. SPENDING.

DATA DIVISION.
LINKAGE SECTION.
01 LIT-DATUM.
   05 FILLER PIC X(1).
01 LIT-REDEEMER.
   05 FILLER PIC X(1).
01 LIT-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM VALIDITY-RANGE-ENDS-BEFORE-LITERAL.
   FOR SPENDING.
   IF SCRIPT ACCEPTS
      THEN VALIDITY-RANGE END IS BEFORE 1700000000.
END-THEOREM.

END CONTRACT BLASTER-VALIDITY-END-BEFORE-LITERAL-THEOREM-TEST.
|}

let missing_qualified_field_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-MISSING-QUALIFIED-FIELD-THEOREM-TEST.
SCRIPT-PURPOSE. SPENDING.

DATA DIVISION.
LINKAGE SECTION.
01 MISSING-QUAL-DATUM.
   05 DEADLINE-TIMESTAMP PIC S9(18) USAGE COMP-5.
01 MISSING-QUAL-REDEEMER.
   05 FILLER PIC X(1).
01 MISSING-QUAL-CONTEXT.
   05 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM MISSING-QUALIFIED-FIELD.
   FOR SPENDING.
   IF SCRIPT ACCEPTS
      THEN VALIDITY-RANGE START IS AFTER DEADLINE-TIMESTAMP OF MISSING-QUAL-REDEEMER.
END-THEOREM.

END CONTRACT BLASTER-MISSING-QUALIFIED-FIELD-THEOREM-TEST.
|}

let parse code =
  match Cabol_parser.Parse.parse_string ~filename:"blaster_test.cabol" code with
  | Ok program -> program
  | Error err ->
      assert_failure
        (Printf.sprintf "unexpected parse error: %s"
           (Cabol_parser.Parse.format_error err))

let assert_parse_fails code =
  match Cabol_parser.Parse.parse_string ~filename:"blaster_bad.cabol" code with
  | Ok _ -> assert_failure "expected parse failure"
  | Error _ -> ()

let string_contains haystack needle =
  let haystack_len = String.length haystack in
  let needle_len = String.length needle in
  let rec loop i =
    i + needle_len <= haystack_len
    && (String.sub haystack i needle_len = needle || loop (i + 1))
  in
  needle_len = 0 || loop 0

let assert_contains haystack needle =
  assert_bool
    (Printf.sprintf "expected generated text to contain: %s" needle)
    (string_contains haystack needle)

let assert_not_contains haystack needle =
  assert_bool
    (Printf.sprintf "expected generated text not to contain: %s" needle)
    (not (string_contains haystack needle))

let compile_to_uplc program =
  Cabol_cps.Transform_utils.reset_var_counter ();
  Cabol_uplc.Codegen_textual.reset_codegen_counter ();
  Cabol_uplc.Span_tree_enhanced.reset_span_counter ();
  Cabol_uplc.Uplc_ast.reset_names ();
  let cps = Cabol_cps.Transform.transform_program program in
  let cps = Cabol_cps.Optimize.optimize_at_level
    Cabol_common.Optimization_level.O1 cps in
  let field_info = Cabol_cps.Field_analysis.analyze_program program cps in
  let uplc =
    Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info
      field_info cps.params cps.body
  in
  Cabol_uplc.Uplc_pp.string_of_program uplc

let test_parse_spending_theorem _ =
  let program = parse (base_contract spending_theorem) in
  match program.Cabol_common.Ast.verification.node.blaster_theorems with
  | [ theorem ] ->
      assert_equal "VESTING-SUCCESS-IMPLIES-UNLOCK-CONDITIONS"
        theorem.node.theorem_name;
      assert_bool "valid ledger assumption captured"
        theorem.node.assume_valid_context
  | xs ->
      assert_failure
        (Printf.sprintf "expected one theorem, got %d" (List.length xs))

let test_parse_minting_theorem_after_procedure _ =
  let program = parse minting_contract in
  match program.Cabol_common.Ast.verification.node.blaster_theorems with
  | [ theorem ] ->
      assert_equal "NFT-MINT-SUCCESS-IMPLIES-ONE-SHOT"
        theorem.node.theorem_name
  | xs ->
      assert_failure
        (Printf.sprintf "expected one theorem, got %d" (List.length xs))

let test_parse_true_theorem _ =
  let program = parse (base_contract true_theorem) in
  match program.Cabol_common.Ast.verification.node.blaster_theorems with
  | [ theorem ] ->
      assert_equal "ACCEPT-SUCCESS-IS-TRUE" theorem.node.theorem_name;
      assert_equal (Some Cabol_common.Ast.Spending)
        theorem.node.theorem_purpose;
      assert_bool "true theorem does not need a ledger assumption"
        (not theorem.node.assume_valid_context);
      assert_equal
        (Cabol_common.Ast.BlasterAcceptsImplies [])
        theorem.node.conclusion
  | xs ->
      assert_failure
        (Printf.sprintf "expected one theorem, got %d" (List.length xs))

let test_bad_assumption_rejected _ =
  let bad =
    String.map
      (fun c -> c)
      (base_contract
         (String.concat "\n" [
           "VERIFICATION DIVISION.";
           "BLASTER SECTION.";
           "THEOREM BAD-THEOREM.";
           "   ASSUME VALID CHAIN CONTEXT.";
           "   IF SCRIPT ACCEPTS THEN TRANSACTION SIGNED BY BENEFICIARY-PKH.";
           "END-THEOREM.";
           "";
         ]))
  in
  assert_parse_fails bad

let test_false_conclusion_rejected _ =
  let bad =
    base_contract
      (String.concat "\n" [
        "VERIFICATION DIVISION.";
        "BLASTER SECTION.";
        "THEOREM BAD-THEOREM.";
        "   IF SCRIPT ACCEPTS THEN FALSE.";
        "END-THEOREM.";
        "";
      ])
  in
  assert_parse_fails bad

let test_literal_signer_rejected _ =
  let bad =
    base_contract
      (String.concat "\n" [
        "VERIFICATION DIVISION.";
        "BLASTER SECTION.";
        "THEOREM BAD-SIGNER.";
        "   IF SCRIPT ACCEPTS THEN TRANSACTION SIGNED BY 1.";
        "END-THEOREM.";
        "";
      ])
  in
  assert_parse_fails bad

let test_theorem_does_not_change_uplc _ =
  let without = parse (base_contract "") |> compile_to_uplc in
  let with_theorem = parse (base_contract spending_theorem) |> compile_to_uplc in
  assert_equal without with_theorem

let test_generated_spending_theorem_uses_v3_context _ =
  let program = parse (base_contract spending_theorem) in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_theorem_test.single-cbor.hex"
  in
  assert_contains spec
    "def cabolPubKeyHash_beneficiary_pkh (ctx : ScriptContext) : PubKeyHash :=";
  assert_contains spec "match cabolDatumBytesPathField [0] ctx with";
  assert_contains spec
    "def cabolInteger_deadline_timestamp (ctx : ScriptContext) : Integer :=";
  assert_contains spec "match cabolDatumIntegerPathField [1] ctx with";
  assert_contains lean "import CabolBlaster.Spec";
  assert_contains lean "forall (ctx : ScriptContext),";
  assert_contains lean "validScriptContext ctx ->";
  assert_contains lean
    "isSuccessful (applied_blaster_theorem_test.prop ctx) ->";
  assert_contains lean
    "txSignedBy (cabolPubKeyHash_beneficiary_pkh ctx) ctx.scriptContextTxInfo = true";
  assert_contains lean
    "cabolValidityRangeStartAfter (cabolInteger_deadline_timestamp ctx) ctx";
  assert_contains lean "by\n  blaster (timeout: 10)"

let test_generated_true_theorem _ =
  let program = parse (base_contract true_theorem) in
  let rendered = Cabol_common.Ast_pp.show_contract program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_true_theorem_test.single-cbor.hex"
  in
  assert_contains rendered "IF SCRIPT ACCEPTS";
  assert_contains rendered "THEN TRUE.";
  assert_contains lean "Source-level statement:\n  SCRIPT ACCEPTS THEN TRUE";
  assert_contains lean "theorem accept_success_is_true :";
  assert_contains lean "isSuccessful (applied_blaster_theorem_test.prop ctx) ->";
  assert_contains lean "True := by";
  assert_contains lean "by\n  blaster (timeout: 10)"

let test_generated_spec_decodes_nested_datum_fields _ =
  let program = parse nested_datum_contract in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  assert_contains spec "def cabolDataPathField : List Nat -> Data -> Option Data";
  assert_contains spec
    "match cabolDatumBytesPathField [0, 0] ctx with";
  assert_contains spec
    "match cabolDatumIntegerPathField [1, 0] ctx with";
  assert_not_contains spec "opaque cabolPubKeyHash_beneficiary_pkh";
  assert_not_contains spec "opaque cabolInteger_deadline_timestamp"

let test_generator_rejects_ambiguous_datum_field _ =
  let program = parse ambiguous_datum_contract in
  assert_raises
    (Failure
       "Blaster theorem field AMOUNT is ambiguous across datum/redeemer fields; rename duplicate fields or use a unique theorem field name")
    (fun () -> ignore (Cabol_blaster.Blaster_gen.spec_source ~program))

let test_generated_spec_decodes_redeemer_fields _ =
  let program = parse redeemer_field_contract in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  assert_contains spec "def cabolRedeemerPathField";
  assert_contains spec "cabolDataPathField path ctx.scriptContextRedeemer";
  assert_contains spec
    "match cabolDatumBytesPathField [0] ctx with";
  assert_contains spec
    "match cabolRedeemerIntegerPathField [0, 0] ctx with";
  assert_not_contains spec "opaque cabolInteger_claim_after_timestamp"

let test_generator_rejects_ambiguous_datum_redeemer_field _ =
  let program = parse ambiguous_datum_redeemer_contract in
  assert_raises
    (Failure
       "Blaster theorem field DEADLINE-TIMESTAMP is ambiguous across datum/redeemer fields; rename duplicate fields or use a unique theorem field name")
    (fun () -> ignore (Cabol_blaster.Blaster_gen.spec_source ~program))

let test_generated_spec_decodes_qualified_fields _ =
  let program = parse qualified_datum_redeemer_contract in
  let rendered = Cabol_common.Ast_pp.show_contract program in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  assert_contains rendered
    "TRANSACTION SIGNED BY BENEFICIARY-PKH OF QUAL-DR-DATUM";
  assert_contains rendered
    "VALIDITY-RANGE START IS AFTER DEADLINE-TIMESTAMP OF CLAIM OF QUAL-DR-REDEEMER";
  assert_contains spec
    "def cabolPubKeyHash_beneficiary_pkh_of_qual_dr_datum";
  assert_contains spec
    "match cabolDatumBytesPathField [0] ctx with";
  assert_contains spec
    "def cabolInteger_deadline_timestamp_of_claim_of_qual_dr_redeemer";
  assert_contains spec
    "match cabolRedeemerIntegerPathField [1, 0] ctx with";
  assert_not_contains spec "opaque cabolPubKeyHash_beneficiary_pkh_of_qual_dr_datum";
  assert_not_contains spec
    "opaque cabolInteger_deadline_timestamp_of_claim_of_qual_dr_redeemer"

let test_generated_spec_lowers_validity_range_end_before _ =
  let program = parse validity_end_before_contract in
  let rendered = Cabol_common.Ast_pp.show_contract program in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_validity_end_before.single-cbor.hex"
  in
  assert_contains rendered
    "VALIDITY-RANGE END IS BEFORE CLOSE-BEFORE-TIMESTAMP";
  assert_contains spec
    "def cabolValidityRangeEndBefore (deadline : Integer) (ctx : ScriptContext) : Prop :=";
  assert_contains spec
    "| some range => isEntirelyBefore deadline range = true";
  assert_contains spec
    "match cabolDatumIntegerPathField [1] ctx with";
  assert_contains lean
    "cabolValidityRangeEndBefore (cabolInteger_close_before_timestamp ctx) ctx"

let test_generated_validity_range_end_before_literal _ =
  let program = parse validity_end_before_literal_contract in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_validity_end_before_literal.single-cbor.hex"
  in
  assert_not_contains spec "opaque cabolInteger_1700000000";
  assert_contains lean
    "cabolValidityRangeEndBefore (1700000000) ctx"

let test_generator_rejects_missing_qualified_field _ =
  let program = parse missing_qualified_field_contract in
  assert_raises
    (Failure
       "Blaster theorem field DEADLINE-TIMESTAMP OF MISSING-QUAL-REDEEMER was not found in the declared datum/redeemer linkage records")
    (fun () -> ignore (Cabol_blaster.Blaster_gen.spec_source ~program))

let test_generated_root_module _ =
  assert_contains Cabol_blaster.Blaster_gen.root_source
    "import CabolBlaster.Spec";
  assert_contains Cabol_blaster.Blaster_gen.root_source
    "import CabolBlaster.Theorems"

let test_generated_lakefile_pins_blaster_dependencies _ =
  let lakefile = Cabol_blaster.Blaster_gen.lakefile in
  assert_contains lakefile
    {|require PlutusCore from git
  "https://github.com/input-output-hk/PlutusCoreBlaster" @ "0cc9b4604afc33eb3df9c1d44faeeadf63044869"|};
  assert_contains lakefile
    {|require «CardanoLedgerApi» from git
  "https://github.com/input-output-hk/CardanoLedgerApiBlaster" @ "577e3eb03b5be09354cfdb1c0d0c12e9e16541a0"|};
  assert_contains lakefile
    {|require Blaster from git
  "https://github.com/input-output-hk/Lean-blaster" @ "402f6d22c1fc42e6e26255faac77e15b2450e4ab"|}

let test_generated_manifest_records_blaster_pins _ =
  let program = parse (base_contract true_theorem) in
  let manifest =
    Cabol_blaster.Blaster_gen.manifest_json
      ~program
      ~uplc_file:"artifacts/blaster_theorem_test.uplc"
      ~flat_file:"artifacts/blaster_theorem_test.flat"
      ~cbor_file:"artifacts/blaster_theorem_test.single-cbor.hex"
  in
  assert_contains manifest {|"toolchain": "leanprover/lean4:v4.24.0"|};
  assert_contains manifest {|"PlutusCoreBlaster": {|};
  assert_contains manifest
    {|"rev": "0cc9b4604afc33eb3df9c1d44faeeadf63044869"|};
  assert_contains manifest {|"CardanoLedgerApiBlaster": {|};
  assert_contains manifest
    {|"rev": "577e3eb03b5be09354cfdb1c0d0c12e9e16541a0"|};
  assert_contains manifest {|"Lean-blaster": {|};
  assert_contains manifest
    {|"rev": "402f6d22c1fc42e6e26255faac77e15b2450e4ab"|}

let test_generated_spec_lowers_selected_utxo_and_placeholders _ =
  let program = parse minting_contract in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_mint_theorem_test.single-cbor.hex"
  in
  assert_contains spec
    "def cabolUtxoRef_mint_auth_utxo : TxOutRef := { txOutRefId := \"a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4\", txOutRefIdx := 0 }";
  assert_contains spec
    "def cabolMintCurrentPolicyAssetCount (ctx : ScriptContext) : Integer :=";
  assert_contains spec
    "def cabolMintCurrentPolicyTotalQuantity (ctx : ScriptContext) : Integer :=";
  assert_contains lean
    "cabolConsumedUtxoCount cabolUtxoRef_mint_auth_utxo ctx = 1";
  assert_contains lean "cabolMintCurrentPolicyAssetCount ctx = 1";
  assert_contains lean "cabolMintCurrentPolicyTotalQuantity ctx = 1"

let test_generated_spec_lowers_redeemer_utxo_ref_field _ =
  let program = parse input_utxo_redeemer_contract in
  let rendered = Cabol_common.Ast_pp.show_contract program in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_input_utxo_redeemer.single-cbor.hex"
  in
  assert_contains rendered
    "INPUTS CONTAIN AUTH-UTXO OF CLAIM-REDEEMER COUNT EXPECTED-COUNT OF CLAIM-REDEEMER";
  assert_contains spec
    "def cabolTxOutRefFromData : Data -> Option TxOutRef";
  assert_contains spec
    "def cabolRedeemerTxOutRefPathField (path : List Nat) (ctx : ScriptContext) : Option TxOutRef :=";
  assert_contains spec
    "def cabolUtxoRef_auth_utxo_of_claim_redeemer (ctx : ScriptContext) : TxOutRef :=";
  assert_contains spec
    "match cabolRedeemerTxOutRefPathField [0] ctx with";
  assert_contains spec
    "def cabolInteger_expected_count_of_claim_redeemer (ctx : ScriptContext) : Integer :=";
  assert_contains lean
    "cabolConsumedUtxoCount (cabolUtxoRef_auth_utxo_of_claim_redeemer ctx) ctx = cabolInteger_expected_count_of_claim_redeemer ctx";
  assert_not_contains spec
    "opaque cabolUtxoRef_auth_utxo_of_claim_redeemer";
  assert_not_contains spec
    "opaque cabolInteger_expected_count_of_claim_redeemer"

let test_generator_rejects_input_utxo_ref_bytes_field _ =
  let program = parse input_utxo_bad_field_contract in
  assert_raises
    (Failure
       "Blaster theorem field AUTH-UTXO OF CLAIM-REDEEMER is used as TxOutRef, but field is bytes")
    (fun () -> ignore (Cabol_blaster.Blaster_gen.spec_source ~program))

let test_generated_spec_lowers_current_policy_id_field _ =
  let program = parse minting_policy_id_contract in
  let rendered = Cabol_common.Ast_pp.show_contract program in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_mint_policy_id.single-cbor.hex"
  in
  assert_contains rendered
    "CURRENT-POLICY-ID IS EXPECTED-POLICY-ID OF POLICY-REDEEMER";
  assert_contains spec
    "def cabolBytes_expected_policy_id_of_policy_redeemer (ctx : ScriptContext) : CurrencySymbol :=";
  assert_contains spec
    "match cabolRedeemerBytesPathField [0] ctx with";
  assert_contains spec
    "def cabolCurrentPolicyIdIs (expected : CurrencySymbol) (ctx : ScriptContext) : Prop :=";
  assert_contains spec
    "ownCurrencySymbol ctx = some expected";
  assert_contains lean
    "cabolCurrentPolicyIdIs (cabolBytes_expected_policy_id_of_policy_redeemer ctx) ctx";
  assert_not_contains spec
    "opaque cabolBytes_expected_policy_id_of_policy_redeemer"

let test_generated_current_policy_id_literal_has_no_placeholder _ =
  let program = parse minting_policy_id_literal_contract in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_mint_policy_id_literal.single-cbor.hex"
  in
  assert_not_contains spec "opaque cabolBytes";
  assert_contains lean "cabolCurrentPolicyIdIs (\"abcd\") ctx"

let test_generator_rejects_current_policy_id_integer_field _ =
  let program = parse minting_policy_id_integer_field_contract in
  assert_raises
    (Failure
       "Blaster theorem field EXPECTED-POLICY-ID OF POLICY-REDEEMER is used as bytes, but field is integer")
    (fun () -> ignore (Cabol_blaster.Blaster_gen.spec_source ~program))

let test_generated_spec_lowers_current_cert_index_field _ =
  let program = parse cert_index_contract in
  let rendered = Cabol_common.Ast_pp.show_contract program in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_cert_index.single-cbor.hex"
  in
  assert_contains rendered
    "CURRENT-CERT-INDEX IS EXPECTED-CERT-INDEX OF CERT-REDEEMER";
  assert_contains spec
    "def cabolInteger_expected_cert_index_of_cert_redeemer (ctx : ScriptContext) : Integer :=";
  assert_contains spec
    "match cabolRedeemerIntegerPathField [0] ctx with";
  assert_contains spec
    "def cabolCurrentCertIndexIs (expected : Integer) (ctx : ScriptContext) : Prop :=";
  assert_contains spec
    "| .CertifyingScript idx _ => idx = expected";
  assert_contains lean
    "cabolCurrentCertIndexIs (cabolInteger_expected_cert_index_of_cert_redeemer ctx) ctx";
  assert_not_contains spec
    "opaque cabolInteger_expected_cert_index_of_cert_redeemer"

let test_generated_current_cert_index_literal_has_no_placeholder _ =
  let program = parse cert_index_literal_contract in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_cert_index_literal.single-cbor.hex"
  in
  assert_not_contains spec "opaque cabolInteger_2";
  assert_contains lean "cabolCurrentCertIndexIs (2) ctx"

let test_generator_rejects_current_cert_index_bytes_field _ =
  let program = parse cert_index_bytes_field_contract in
  assert_raises
    (Failure
       "Blaster theorem field EXPECTED-CERT-INDEX OF CERT-REDEEMER is used as Integer, but field is bytes")
    (fun () -> ignore (Cabol_blaster.Blaster_gen.spec_source ~program))

let test_generated_spec_lowers_current_certificate_constr_tag _ =
  let program = parse cert_constr_tag_contract in
  let rendered = Cabol_common.Ast_pp.show_contract program in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_cert_tag.single-cbor.hex"
  in
  assert_contains rendered
    "CURRENT-CERTIFICATE CONSTR-TAG IS EXPECTED-CERT-TAG OF CERT-REDEEMER";
  assert_contains spec
    "def cabolInteger_expected_cert_tag_of_cert_redeemer (ctx : ScriptContext) : Integer :=";
  assert_contains spec
    "match cabolRedeemerIntegerPathField [0] ctx with";
  assert_contains spec
    "def cabolDataConstrTagIs (expected : Integer) (data : Data) : Prop :=";
  assert_contains spec
    "| Data.Constr tag _ => tag = expected";
  assert_contains spec
    "def cabolCurrentCertificateConstrTagIs (expected : Integer) (ctx : ScriptContext) : Prop :=";
  assert_contains spec
    "| .CertifyingScript _ cert => cabolDataConstrTagIs expected (IsData.toData cert)";
  assert_contains lean
    "cabolCurrentCertificateConstrTagIs (cabolInteger_expected_cert_tag_of_cert_redeemer ctx) ctx";
  assert_not_contains spec
    "opaque cabolInteger_expected_cert_tag_of_cert_redeemer"

let test_generated_current_certificate_constr_tag_literal_has_no_placeholder _ =
  let program = parse cert_constr_tag_literal_contract in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_cert_tag_literal.single-cbor.hex"
  in
  assert_not_contains spec "opaque cabolInteger_4";
  assert_contains lean "cabolCurrentCertificateConstrTagIs (4) ctx"

let test_generator_rejects_current_certificate_constr_tag_bytes_field _ =
  let program = parse cert_constr_tag_bytes_field_contract in
  assert_raises
    (Failure
       "Blaster theorem field EXPECTED-CERT-TAG OF CERT-REDEEMER is used as Integer, but field is bytes")
    (fun () -> ignore (Cabol_blaster.Blaster_gen.spec_source ~program))

let test_generated_spec_lowers_current_proposal_index_field _ =
  let program = parse proposal_index_contract in
  let rendered = Cabol_common.Ast_pp.show_contract program in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_proposal_index.single-cbor.hex"
  in
  assert_contains rendered
    "CURRENT-PROPOSAL-INDEX IS EXPECTED-PROPOSAL-INDEX OF PROPOSAL-REDEEMER";
  assert_contains spec
    "def cabolInteger_expected_proposal_index_of_proposal_redeemer (ctx : ScriptContext) : Integer :=";
  assert_contains spec
    "match cabolRedeemerIntegerPathField [0] ctx with";
  assert_contains spec
    "def cabolCurrentProposalIndexIs (expected : Integer) (ctx : ScriptContext) : Prop :=";
  assert_contains spec
    "| .ProposingScript idx _ => idx = expected";
  assert_contains lean
    "cabolCurrentProposalIndexIs (cabolInteger_expected_proposal_index_of_proposal_redeemer ctx) ctx";
  assert_not_contains spec
    "opaque cabolInteger_expected_proposal_index_of_proposal_redeemer"

let test_generated_current_proposal_index_literal_has_no_placeholder _ =
  let program = parse proposal_index_literal_contract in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_proposal_index_literal.single-cbor.hex"
  in
  assert_not_contains spec "opaque cabolInteger_3";
  assert_contains lean "cabolCurrentProposalIndexIs (3) ctx"

let test_generator_rejects_current_proposal_index_bytes_field _ =
  let program = parse proposal_index_bytes_field_contract in
  assert_raises
    (Failure
       "Blaster theorem field EXPECTED-PROPOSAL-INDEX OF PROPOSAL-REDEEMER is used as Integer, but field is bytes")
    (fun () -> ignore (Cabol_blaster.Blaster_gen.spec_source ~program))

let test_generated_spec_lowers_current_proposal_action_constr_tag _ =
  let program = parse proposal_action_tag_contract in
  let rendered = Cabol_common.Ast_pp.show_contract program in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_proposal_action_tag.single-cbor.hex"
  in
  assert_contains rendered
    "CURRENT-PROPOSAL ACTION CONSTR-TAG IS EXPECTED-ACTION-TAG OF PROPOSAL-REDEEMER";
  assert_contains spec
    "def cabolInteger_expected_action_tag_of_proposal_redeemer (ctx : ScriptContext) : Integer :=";
  assert_contains spec
    "match cabolRedeemerIntegerPathField [0] ctx with";
  assert_contains spec
    "def cabolCurrentProposalActionConstrTagIs (expected : Integer) (ctx : ScriptContext) : Prop :=";
  assert_contains spec
    "| .ProposingScript _ proposal => cabolDataConstrTagIs expected proposal.ppGovernanceAction";
  assert_contains lean
    "cabolCurrentProposalActionConstrTagIs (cabolInteger_expected_action_tag_of_proposal_redeemer ctx) ctx";
  assert_not_contains spec
    "opaque cabolInteger_expected_action_tag_of_proposal_redeemer"

let test_generated_current_proposal_action_constr_tag_literal_has_no_placeholder _ =
  let program = parse proposal_action_tag_literal_contract in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_proposal_action_tag_literal.single-cbor.hex"
  in
  assert_not_contains spec "opaque cabolInteger_2";
  assert_contains lean "cabolCurrentProposalActionConstrTagIs (2) ctx"

let test_generator_rejects_current_proposal_action_constr_tag_bytes_field _ =
  let program = parse proposal_action_tag_bytes_field_contract in
  assert_raises
    (Failure
       "Blaster theorem field EXPECTED-ACTION-TAG OF PROPOSAL-REDEEMER is used as Integer, but field is bytes")
    (fun () -> ignore (Cabol_blaster.Blaster_gen.spec_source ~program))

let test_generated_spec_lowers_current_stake_credential_script_hash _ =
  let program = parse rewarding_stake_credential_contract in
  let rendered = Cabol_common.Ast_pp.show_contract program in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_stake_cred.single-cbor.hex"
  in
  assert_contains rendered
    "CURRENT-STAKE-CRED SCRIPT-HASH IS EXPECTED-STAKE-SCRIPT-HASH OF REWARD-REDEEMER";
  assert_contains spec
    "def cabolBytes_expected_stake_script_hash_of_reward_redeemer (ctx : ScriptContext) : CurrencySymbol :=";
  assert_contains spec
    "match cabolRedeemerBytesPathField [0] ctx with";
  assert_contains spec
    "def cabolCurrentStakeCredentialScriptHashIs (expected : ScriptHash) (ctx : ScriptContext) : Prop :=";
  assert_contains spec
    "| .RewardingScript (.ScriptCredential sh) => sh = expected";
  assert_contains lean
    "cabolCurrentStakeCredentialScriptHashIs (cabolBytes_expected_stake_script_hash_of_reward_redeemer ctx) ctx";
  assert_not_contains spec
    "opaque cabolBytes_expected_stake_script_hash_of_reward_redeemer"

let test_generated_current_stake_credential_literal_has_no_placeholder _ =
  let program = parse rewarding_stake_credential_literal_contract in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_stake_cred_literal.single-cbor.hex"
  in
  assert_not_contains spec "opaque cabolBytes";
  assert_contains lean
    "cabolCurrentStakeCredentialScriptHashIs (\"abcd\") ctx"

let test_generator_rejects_current_stake_credential_integer_field _ =
  let program = parse rewarding_stake_credential_integer_field_contract in
  assert_raises
    (Failure
       "Blaster theorem field EXPECTED-STAKE-SCRIPT-HASH OF REWARD-REDEEMER is used as bytes, but field is integer")
    (fun () -> ignore (Cabol_blaster.Blaster_gen.spec_source ~program))

let test_generated_spec_lowers_current_voter_drep_script_hash _ =
  let program = parse voting_drep_script_hash_contract in
  let rendered = Cabol_common.Ast_pp.show_contract program in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_voter_drep.single-cbor.hex"
  in
  assert_contains rendered
    "CURRENT-VOTER DREP SCRIPT-HASH IS EXPECTED-DREP-SCRIPT-HASH OF VOTE-REDEEMER";
  assert_contains spec
    "def cabolBytes_expected_drep_script_hash_of_vote_redeemer (ctx : ScriptContext) : CurrencySymbol :=";
  assert_contains spec
    "match cabolRedeemerBytesPathField [0] ctx with";
  assert_contains spec
    "def cabolCurrentVoterDRepScriptHashIs (expected : ScriptHash) (ctx : ScriptContext) : Prop :=";
  assert_contains spec
    "| .VotingScript (.DRepVoter (.ScriptCredential sh)) => sh = expected";
  assert_contains lean
    "cabolCurrentVoterDRepScriptHashIs (cabolBytes_expected_drep_script_hash_of_vote_redeemer ctx) ctx";
  assert_not_contains spec
    "opaque cabolBytes_expected_drep_script_hash_of_vote_redeemer"

let test_generated_current_voter_drep_script_hash_literal_has_no_placeholder _ =
  let program = parse voting_drep_script_hash_literal_contract in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_voter_drep_literal.single-cbor.hex"
  in
  assert_not_contains spec "opaque cabolBytes";
  assert_contains lean
    "cabolCurrentVoterDRepScriptHashIs (\"abcd\") ctx"

let test_generator_rejects_current_voter_drep_script_hash_integer_field _ =
  let program = parse voting_drep_script_hash_integer_field_contract in
  assert_raises
    (Failure
       "Blaster theorem field EXPECTED-DREP-SCRIPT-HASH OF VOTE-REDEEMER is used as bytes, but field is integer")
    (fun () -> ignore (Cabol_blaster.Blaster_gen.spec_source ~program))

let test_generated_spec_lowers_current_voter_committee_script_hash _ =
  let program = parse voting_committee_script_hash_contract in
  let rendered = Cabol_common.Ast_pp.show_contract program in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_voter_committee.single-cbor.hex"
  in
  assert_contains rendered
    "CURRENT-VOTER COMMITTEE SCRIPT-HASH IS EXPECTED-COMMITTEE-SCRIPT-HASH OF VOTE-REDEEMER";
  assert_contains spec
    "def cabolBytes_expected_committee_script_hash_of_vote_redeemer (ctx : ScriptContext) : CurrencySymbol :=";
  assert_contains spec
    "match cabolRedeemerBytesPathField [0] ctx with";
  assert_contains spec
    "def cabolCurrentVoterCommitteeScriptHashIs (expected : ScriptHash) (ctx : ScriptContext) : Prop :=";
  assert_contains spec
    "| .VotingScript (.CommitteeVoter (.ScriptCredential sh)) => sh = expected";
  assert_contains lean
    "cabolCurrentVoterCommitteeScriptHashIs (cabolBytes_expected_committee_script_hash_of_vote_redeemer ctx) ctx";
  assert_not_contains spec
    "opaque cabolBytes_expected_committee_script_hash_of_vote_redeemer"

let test_generated_current_voter_committee_script_hash_literal_has_no_placeholder _ =
  let program = parse voting_committee_script_hash_literal_contract in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_voter_committee_literal.single-cbor.hex"
  in
  assert_not_contains spec "opaque cabolBytes";
  assert_contains lean
    "cabolCurrentVoterCommitteeScriptHashIs (\"abcd\") ctx"

let test_generator_rejects_current_voter_committee_script_hash_integer_field _ =
  let program = parse voting_committee_script_hash_integer_field_contract in
  assert_raises
    (Failure
       "Blaster theorem field EXPECTED-COMMITTEE-SCRIPT-HASH OF VOTE-REDEEMER is used as bytes, but field is integer")
    (fun () -> ignore (Cabol_blaster.Blaster_gen.spec_source ~program))

let test_generated_spec_lowers_current_voter_stake_pool_key_hash _ =
  let program = parse voting_stake_pool_key_hash_contract in
  let rendered = Cabol_common.Ast_pp.show_contract program in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_voter_stake_pool.single-cbor.hex"
  in
  assert_contains rendered
    "CURRENT-VOTER STAKE-POOL KEY-HASH IS EXPECTED-STAKE-POOL-KEY-HASH OF VOTE-REDEEMER";
  assert_contains spec
    "def cabolBytes_expected_stake_pool_key_hash_of_vote_redeemer (ctx : ScriptContext) : CurrencySymbol :=";
  assert_contains spec
    "match cabolRedeemerBytesPathField [0] ctx with";
  assert_contains spec
    "def cabolCurrentVoterStakePoolKeyHashIs (expected : PubKeyHash) (ctx : ScriptContext) : Prop :=";
  assert_contains spec
    "| .VotingScript (.StakePoolVoter pkh) => pkh = expected";
  assert_contains lean
    "cabolCurrentVoterStakePoolKeyHashIs (cabolBytes_expected_stake_pool_key_hash_of_vote_redeemer ctx) ctx";
  assert_not_contains spec
    "opaque cabolBytes_expected_stake_pool_key_hash_of_vote_redeemer"

let test_generated_current_voter_stake_pool_key_hash_literal_has_no_placeholder _ =
  let program = parse voting_stake_pool_key_hash_literal_contract in
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_voter_stake_pool_literal.single-cbor.hex"
  in
  assert_not_contains spec "opaque cabolBytes";
  assert_contains lean
    "cabolCurrentVoterStakePoolKeyHashIs (\"abcd\") ctx"

let test_generator_rejects_current_voter_stake_pool_key_hash_integer_field _ =
  let program = parse voting_stake_pool_key_hash_integer_field_contract in
  assert_raises
    (Failure
       "Blaster theorem field EXPECTED-STAKE-POOL-KEY-HASH OF VOTE-REDEEMER is used as bytes, but field is integer")
    (fun () -> ignore (Cabol_blaster.Blaster_gen.spec_source ~program))

let test_generator_rejects_purpose_mismatch _ =
  let mismatched_theorem =
    String.concat "\n" [
      "VERIFICATION DIVISION.";
      "BLASTER SECTION.";
      "THEOREM WRONG-PURPOSE.";
      "   FOR MINTING.";
      "   ASSUME VALID LEDGER CONTEXT.";
      "   IF SCRIPT ACCEPTS THEN TRANSACTION SIGNED BY BENEFICIARY-PKH.";
      "END-THEOREM.";
      "";
    ]
  in
  let program = parse (base_contract mismatched_theorem) in
  assert_raises
    (Failure
       "Blaster theorem WRONG-PURPOSE targets MINTING, but contract purpose is SPENDING")
    (fun () ->
       ignore
         (Cabol_blaster.Blaster_gen.lean_source
            ~program
            ~artifact_hex:"artifacts/wrong.single-cbor.hex"))

let suite =
  "Blaster theorem annotations" >::: [
    "parse_spending_theorem" >:: test_parse_spending_theorem;
    "parse_minting_theorem_after_procedure" >::
      test_parse_minting_theorem_after_procedure;
    "parse_true_theorem" >:: test_parse_true_theorem;
    "bad_assumption_rejected" >:: test_bad_assumption_rejected;
    "false_conclusion_rejected" >:: test_false_conclusion_rejected;
    "literal_signer_rejected" >:: test_literal_signer_rejected;
    "theorem_does_not_change_uplc" >:: test_theorem_does_not_change_uplc;
    "generated_spending_theorem_uses_v3_context" >::
      test_generated_spending_theorem_uses_v3_context;
    "generated_true_theorem" >:: test_generated_true_theorem;
    "generated_spec_decodes_nested_datum_fields" >::
      test_generated_spec_decodes_nested_datum_fields;
    "generator_rejects_ambiguous_datum_field" >::
      test_generator_rejects_ambiguous_datum_field;
    "generated_spec_decodes_redeemer_fields" >::
      test_generated_spec_decodes_redeemer_fields;
    "generator_rejects_ambiguous_datum_redeemer_field" >::
      test_generator_rejects_ambiguous_datum_redeemer_field;
    "generated_spec_decodes_qualified_fields" >::
      test_generated_spec_decodes_qualified_fields;
    "generated_spec_lowers_validity_range_end_before" >::
      test_generated_spec_lowers_validity_range_end_before;
    "generated_validity_range_end_before_literal" >::
      test_generated_validity_range_end_before_literal;
    "generator_rejects_missing_qualified_field" >::
      test_generator_rejects_missing_qualified_field;
    "generated_root_module" >:: test_generated_root_module;
    "generated_lakefile_pins_blaster_dependencies" >::
      test_generated_lakefile_pins_blaster_dependencies;
    "generated_manifest_records_blaster_pins" >::
      test_generated_manifest_records_blaster_pins;
    "generated_spec_lowers_selected_utxo_and_placeholders" >::
      test_generated_spec_lowers_selected_utxo_and_placeholders;
    "generated_spec_lowers_redeemer_utxo_ref_field" >::
      test_generated_spec_lowers_redeemer_utxo_ref_field;
    "generator_rejects_input_utxo_ref_bytes_field" >::
      test_generator_rejects_input_utxo_ref_bytes_field;
    "generated_spec_lowers_current_policy_id_field" >::
      test_generated_spec_lowers_current_policy_id_field;
    "generated_current_policy_id_literal_has_no_placeholder" >::
      test_generated_current_policy_id_literal_has_no_placeholder;
    "generator_rejects_current_policy_id_integer_field" >::
      test_generator_rejects_current_policy_id_integer_field;
    "generated_spec_lowers_current_cert_index_field" >::
      test_generated_spec_lowers_current_cert_index_field;
    "generated_current_cert_index_literal_has_no_placeholder" >::
      test_generated_current_cert_index_literal_has_no_placeholder;
    "generator_rejects_current_cert_index_bytes_field" >::
      test_generator_rejects_current_cert_index_bytes_field;
    "generated_spec_lowers_current_certificate_constr_tag" >::
      test_generated_spec_lowers_current_certificate_constr_tag;
    "generated_current_certificate_constr_tag_literal_has_no_placeholder" >::
      test_generated_current_certificate_constr_tag_literal_has_no_placeholder;
    "generator_rejects_current_certificate_constr_tag_bytes_field" >::
      test_generator_rejects_current_certificate_constr_tag_bytes_field;
    "generated_spec_lowers_current_proposal_index_field" >::
      test_generated_spec_lowers_current_proposal_index_field;
    "generated_current_proposal_index_literal_has_no_placeholder" >::
      test_generated_current_proposal_index_literal_has_no_placeholder;
    "generator_rejects_current_proposal_index_bytes_field" >::
      test_generator_rejects_current_proposal_index_bytes_field;
    "generated_spec_lowers_current_proposal_action_constr_tag" >::
      test_generated_spec_lowers_current_proposal_action_constr_tag;
    "generated_current_proposal_action_constr_tag_literal_has_no_placeholder" >::
      test_generated_current_proposal_action_constr_tag_literal_has_no_placeholder;
    "generator_rejects_current_proposal_action_constr_tag_bytes_field" >::
      test_generator_rejects_current_proposal_action_constr_tag_bytes_field;
    "generated_spec_lowers_current_stake_credential_script_hash" >::
      test_generated_spec_lowers_current_stake_credential_script_hash;
    "generated_current_stake_credential_literal_has_no_placeholder" >::
      test_generated_current_stake_credential_literal_has_no_placeholder;
    "generator_rejects_current_stake_credential_integer_field" >::
      test_generator_rejects_current_stake_credential_integer_field;
    "generated_spec_lowers_current_voter_drep_script_hash" >::
      test_generated_spec_lowers_current_voter_drep_script_hash;
    "generated_current_voter_drep_script_hash_literal_has_no_placeholder" >::
      test_generated_current_voter_drep_script_hash_literal_has_no_placeholder;
    "generator_rejects_current_voter_drep_script_hash_integer_field" >::
      test_generator_rejects_current_voter_drep_script_hash_integer_field;
    "generated_spec_lowers_current_voter_committee_script_hash" >::
      test_generated_spec_lowers_current_voter_committee_script_hash;
    "generated_current_voter_committee_script_hash_literal_has_no_placeholder" >::
      test_generated_current_voter_committee_script_hash_literal_has_no_placeholder;
    "generator_rejects_current_voter_committee_script_hash_integer_field" >::
      test_generator_rejects_current_voter_committee_script_hash_integer_field;
    "generated_spec_lowers_current_voter_stake_pool_key_hash" >::
      test_generated_spec_lowers_current_voter_stake_pool_key_hash;
    "generated_current_voter_stake_pool_key_hash_literal_has_no_placeholder" >::
      test_generated_current_voter_stake_pool_key_hash_literal_has_no_placeholder;
    "generator_rejects_current_voter_stake_pool_key_hash_integer_field" >::
      test_generator_rejects_current_voter_stake_pool_key_hash_integer_field;
    "generator_rejects_purpose_mismatch" >::
      test_generator_rejects_purpose_mismatch;
  ]

let () = run_test_tt_main suite
