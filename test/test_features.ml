(** Feature tests for CABOL *)

open OUnit2
open Cabol_cps.Cps_ast
module Ast = Cabol_common.Ast
module Uplc_ast = Cabol_uplc.Uplc_ast

let rec count_primop target = function
  | TLocated (_, term) -> count_primop target term
  | Cabol_cps.Cps_ast.TPrimApp (op, args, _) ->
      (if op = target then 1 else 0)
      + List.fold_left (fun acc term -> acc + count_primop target term) 0 args
  | TLet (_, bound, body) -> count_primop target bound + count_primop target body
  | TLetCont (_, _, handler, body) ->
      count_primop target handler + count_primop target body
  | TApp (fn, args) ->
      count_primop target fn
      + List.fold_left (fun acc term -> acc + count_primop target term) 0 args
  | TContApp (_, args) ->
      List.fold_left (fun acc term -> acc + count_primop target term) 0 args
  | TIf (cond, then_term, else_term) ->
      count_primop target cond
      + count_primop target then_term
      + count_primop target else_term
  | TSelect (term, _) -> count_primop target term
  | THalt term -> count_primop target term
  | TValue _ | TVar _ | TError _ -> 0

let assert_compiles source =
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      let cps = Cabol_cps.Transform.transform_program ast in
      let field_info = Cabol_cps.Field_analysis.collect_field_info ast in
      let _ = Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info
        field_info cps.params cps.body in
      ()
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let assert_contains ~msg haystack needle =
  assert_bool msg
    (try
       ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
       true
     with Not_found -> false)

let test_basic_parse _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TestBasic.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 CONTRACT-DATUM.
   15 AMOUNT PIC 9(10).

PROCEDURE DIVISION.
MAIN-LOGIC.
    IF AMOUNT > 100
        REJECT
    END-IF.
    GO-BACK.

END CONTRACT TestBasic.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      assert_equal "TestBasic" ast.identification.node.contract_id
  | Error err ->
      assert_failure ("Parse failed: " ^ Cabol_parser.Parse.format_error err)

let test_cps_transform _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TestCPS.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 CONTRACT-DATUM.
   15 DATUM-VALUE PIC 9(10).

PROCEDURE DIVISION.
MAIN-LOGIC.
    GO-BACK.

END CONTRACT TestCPS.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      let _cps_prog = Cabol_cps.Transform.transform_program ast in
      assert_bool "CPS transform succeeded" true
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let test_compiler_target_cardano_parse _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TargetCardano.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

END CONTRACT TargetCardano.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      assert_equal Cabol_common.Ast.CardanoUplcV3
        ast.environment.node.compiler_target
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let test_compiler_target_midnight_parse _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TargetMidnight.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

END CONTRACT TargetMidnight.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      assert_equal Cabol_common.Ast.MidnightZkirV1
        ast.environment.node.compiler_target
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let test_compiler_target_required _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MissingTarget.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

END CONTRACT MissingTarget.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok _ -> assert_failure "parse unexpectedly accepted missing COMPILER-TARGET"
  | Error err ->
      assert_equal ~msg:"missing target diagnostic code"
        (Some "CABOL-TARGET-MISSING") err.diagnostic_code;
      assert_contains ~msg:"diagnostic should mention COMPILER-TARGET"
        err.message "COMPILER-TARGET"

let test_compiler_target_rejects_plutus_uplc_alias _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PlutusAlias.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. PLUTUS-UPLC-V3.

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

END CONTRACT PlutusAlias.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok _ -> assert_failure "parse unexpectedly accepted PLUTUS-UPLC-V3 alias"
  | Error err ->
      assert_equal ~msg:"PLUTUS alias diagnostic code"
        (Some "CABOL-TARGET-UNSUPPORTED") err.diagnostic_code;
      assert_contains ~msg:"diagnostic should name rejected alias"
        err.message "Unknown COMPILER-TARGET PLUTUS-UPLC-V3";
      assert_contains ~msg:"diagnostic should say PLUTUS-UPLC-V3 is not alias"
        err.message "PLUTUS-UPLC-V3 is not an alias";
      assert_contains ~msg:"diagnostic should mention CARDANO-UPLC-V3"
        err.message "CARDANO-UPLC-V3";
      assert_contains ~msg:"diagnostic should mention MIDNIGHT-ZKIR-V1"
        err.message "MIDNIGHT-ZKIR-V1"

let test_midnight_disclose_alias_parse _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. DisclosureAlias.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BOARD-STATE.
   05 CURRENT-MESSAGE PIC X(64).
LINKAGE SECTION.
01 POST-INPUTS.
   05 PASSING-MESSAGE PIC X(64).

PROCEDURE DIVISION.
ENTRY-POINT POST-MESSAGE USING PASSING-MESSAGE.
    DISCLOSE PASSING-MESSAGE TO CURRENT-MESSAGE.
    EXIT-CIRCUIT.

END CONTRACT DisclosureAlias.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast -> (
      match ast.procedure.node.entry_points with
      | [ entry ] -> (
          match entry.node.entry_sentences with
          | [ [ stmt ]; _ ] -> (
              match stmt.node with
              | Cabol_common.Ast.MoveDisclosureStmt (src, dest) ->
                  assert_equal
                    (Cabol_common.Ast.OpIdentifier "PASSING-MESSAGE")
                    src.node;
                  assert_equal
                    (Cabol_common.Ast.OpIdentifier "CURRENT-MESSAGE")
                    dest
              | _ ->
                  assert_failure
                    "DISCLOSE source TO target should parse as MoveDisclosureStmt")
          | _ -> assert_failure "unexpected entry-point sentence shape")
      | _ -> assert_failure "expected one entry point")
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let test_midnight_disclose_from_rejected _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. DisclosureFrom.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.

PROCEDURE DIVISION.
ENTRY-POINT POST-MESSAGE.
    DISCLOSE CURRENT-MESSAGE FROM PASSING-MESSAGE.
    EXIT-CIRCUIT.

END CONTRACT DisclosureFrom.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok _ ->
      assert_failure "parse unexpectedly accepted DISCLOSE target FROM source"
  | Error err ->
      assert_equal ~msg:"reversed DISCLOSE diagnostic code"
        (Some "CABOL-DISCLOSURE-DIRECTION") err.diagnostic_code;
      assert_contains ~msg:"diagnostic should explain reversed DISCLOSE"
        err.message "DISCLOSE target FROM source is invalid";
      assert_contains ~msg:"diagnostic should suggest DISCLOSE source TO target"
        err.message "DISCLOSE source TO target";
      assert_contains ~msg:"diagnostic should suggest MOVE WITH DISCLOSURE"
        err.message "MOVE source TO target WITH DISCLOSURE"

let test_midnight_arithmetic_disclosure_parse _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. ArithmeticDisclosure.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BOARD-STATE.
   05 COUNTER PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    ADD 1 TO COUNTER WITH DISCLOSURE.
    SUBTRACT 1 FROM COUNTER WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT ArithmeticDisclosure.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast -> (
      match ast.procedure.node.entry_points with
      | [ entry ] -> (
          match entry.node.entry_sentences with
          | [ [ add_stmt ]; [ subtract_stmt ]; _ ] -> (
              match (add_stmt.node, subtract_stmt.node) with
              | ( Cabol_common.Ast.AddStmt { disclosure = true; _ },
                  Cabol_common.Ast.SubtractStmt { disclosure = true; _ } ) ->
                  ()
              | _ ->
                  assert_failure
                    "arithmetic WITH DISCLOSURE should set the AST disclosure bit")
          | _ -> assert_failure "unexpected entry-point sentence shape")
      | _ -> assert_failure "expected one entry point")
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let test_midnight_reject_transaction_requires_code _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. RejectWithoutCode.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    REJECT-TRANSACTION BECAUSE "NO STRUCTURED CODE".

END CONTRACT RejectWithoutCode.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok _ ->
      assert_failure "parse unexpectedly accepted REJECT-TRANSACTION without CODE"
  | Error _ -> ()

let test_cardano_low_values_initializer_compiles _ =
  assert_compiles {|
IDENTIFICATION DIVISION.
CONTRACT-ID. CARDANO-LOW-VALUES.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 ZERO-BYTES PIC X(4) VALUE LOW-VALUES.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 CONTRACT-TRANSACTION.
   10 FILLER PIC X(1).
05 CONTRACT-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 CONTRACT-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

END CONTRACT CARDANO-LOW-VALUES.
|}

let test_reference_input_script_hash_binding _ =
  assert_compiles {|
IDENTIFICATION DIVISION.
CONTRACT-ID. REF-INPUT-BINDING.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT ORACLE-SCRIPT ASSIGN TO
        SCRIPT-HASH
        "abababababababababababababababababababababababababababab".
REFERENCE-INPUT-CONTROL.
    SELECT PRICE-FEED ASSIGN TO REFERENCE-INPUT
        AT SCRIPT-HASH ORACLE-SCRIPT
        CONTAINING ASSET REF-POLICY REF-NAME
        WITH DATUM-FIELD 0 EQUAL TO ROUND-ID.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-FILTERS.
   05 REF-POLICY PIC X(1) VALUE "".
   05 REF-NAME   PIC X(1) VALUE "".
   05 ROUND-ID   PIC S9(18) USAGE COMP-5 VALUE 7.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 STATE-TRANSACTION.
   10 FILLER PIC X(1).
05 STATE-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 STATE-DATUM.
   15 FILLER PIC X(1).
01 PRICE-FEED.
   05 FEED-ROUND PIC S9(18) USAGE COMP-5.
   05 FEED-PRICE PIC S9(18) USAGE COMP-5.
PROCEDURE DIVISION.
MAIN.
    ACCEPT.
END CONTRACT REF-INPUT-BINDING.
|}

let test_reference_input_script_hash_literal_regression _ =
  assert_compiles {|
IDENTIFICATION DIVISION.
CONTRACT-ID. REF-INPUT-LITERAL.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-INPUT-CONTROL.
    SELECT PRICE-FEED ASSIGN TO REFERENCE-INPUT
        AT SCRIPT-HASH
        "abababababababababababababababababababababababababababab"
        WITH DATUM-FIELD 0 EQUAL TO ROUND-ID.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-FILTERS.
   05 ROUND-ID PIC S9(18) USAGE COMP-5 VALUE 7.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 STATE-TRANSACTION.
   10 FILLER PIC X(1).
05 STATE-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 STATE-DATUM.
   15 FILLER PIC X(1).
01 PRICE-FEED.
   05 FEED-ROUND PIC S9(18) USAGE COMP-5.
   05 FEED-PRICE PIC S9(18) USAGE COMP-5.
PROCEDURE DIVISION.
MAIN.
    ACCEPT.
END CONTRACT REF-INPUT-LITERAL.
|}

let test_current_policy_id_byte_compare_unwraps_both_operands _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. POLICY-ID-BYTE-COMPARE.
SCRIPT-PURPOSE. MINTING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 POLICY-TRANSACTION.
   10 FILLER PIC X(1).
05 POLICY-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.

PROCEDURE DIVISION.
MAIN.
    IF CURRENT-POLICY-ID IS EQUAL TO EXPECTED-POLICY-ID OF POLICY-REDEEMER
       ACCEPT
    ELSE
       REJECT BECAUSE "policy mismatch"
    END-IF.

END CONTRACT POLICY-ID-BYTE-COMPARE.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      let cps = Cabol_cps.Transform.transform_program ast in
      let unbdata_count =
        count_primop Cabol_cps.Cps_ast.PUnBData cps.body
      in
      let equals_bs_count =
        count_primop Cabol_cps.Cps_ast.PEqualsByteString cps.body
      in
      assert_bool
        "CURRENT-POLICY-ID byte comparison should unwrap both Data operands"
        (unbdata_count >= 2);
      assert_bool
        "CURRENT-POLICY-ID byte comparison should use equalsByteString"
        (equals_bs_count >= 1)
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let test_current_spending_utxo_compare_uses_equals_data _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SPENDING-UTXO-DATA-COMPARE.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-INPUT-CONTROL.
    SELECT EXPECTED-UTXO ASSIGN TO
        UTXO-REFERENCE
        "111122223333444455556666777788889999aaaabbbbccccddddeeeeffff0000#1".

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    IF CURRENT-SPENDING-UTXO IS EQUAL TO EXPECTED-UTXO
       ACCEPT
    ELSE
       REJECT BECAUSE "wrong spending utxo"
    END-IF.

END CONTRACT SPENDING-UTXO-DATA-COMPARE.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      let cps = Cabol_cps.Transform.transform_program ast in
      let equals_data_count =
        count_primop Cabol_cps.Cps_ast.PEqualsData cps.body
      in
      assert_bool
        "CURRENT-SPENDING-UTXO comparison should use equalsData"
        (equals_data_count >= 1)
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let test_cps_optimizer_preserves_select_binding _ =
  let body =
    TLet ("selected",
      TSelect (TVar "record", "FIELD"),
      TIf (TValue (VBool false), TVar "selected", TValue VUnit))
  in
  let program =
    {
      Cabol_cps.Cps_ast.name = "select-binding";
      params = [];
      body;
      var_encodings = [];
    }
  in
  let optimized =
    Cabol_cps.Optimize.optimize_at_level
      Cabol_common.Optimization_level.O1 program
  in
  match optimized.body with
  | TLet ("selected", TSelect (TVar "record", "FIELD"), _) -> ()
  | _ ->
      assert_failure
        "CPS optimizer must not substitute TSelect across branches"

let test_midnight_boolean_value_initializer_parse _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BoolValueInit.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 TRUE-FLAG PIC BOOLEAN VALUE TRUE.
01 FALSE-FLAG PIC BOOLEAN VALUE FALSE.

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

END CONTRACT BoolValueInit.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      let find_value name =
        match
          ast.Ast.data.node.working_storage
          |> List.find_opt (fun entry ->
               match entry.Ast.node with
               | Ast.DataDescription dd -> String.equal dd.name name
               | _ -> false)
        with
        | Some { Ast.node = Ast.DataDescription dd; _ } -> dd.value
        | _ -> assert_failure ("missing parsed declaration " ^ name)
      in
      assert_equal ~msg:"TRUE initializer should parse as OpBool true"
        (Some (Ast.OpBool true)) (find_value "TRUE-FLAG");
      assert_equal ~msg:"FALSE initializer should parse as OpBool false"
        (Some (Ast.OpBool false)) (find_value "FALSE-FLAG")
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

(** FILLER occupies the TxInfo 05 slot; VALIDATE TIME-RANGE must still
    see the preamble's default txInfo binder (not a free v3txInfo). *)
let test_filler_txinfo_time_range_compiles _ =
  assert_compiles {|
IDENTIFICATION DIVISION.
CONTRACT-ID. FILLER-TXINFO-TIME.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 TIME-DATUM.
   15 DEADLINE PIC S9(18).

PROCEDURE DIVISION.
MAIN.
    VALIDATE TIME-RANGE IS AFTER DEADLINE.
    ACCEPT.

END CONTRACT FILLER-TXINFO-TIME.
|}

(* I-C gap-closure own-script identity (WO-I-C, gap-closure-2026-10-03):
   the whole identity surface must survive parse → CPS → UPLC codegen,
   and unsupported purposes must be rejected with a located
   (file:line:col) diagnostic, not a silent mislowering. *)
let test_ic_own_script_identity_surface_compiles _ =
  assert_compiles {|
IDENTIFICATION DIVISION.
CONTRACT-ID. IC-IDENTITY-SURFACE.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OWN-CRED PIC X(200).
77 WS-OWN-HASH PIC X(56).
77 WS-IS-MINE PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-CONTINUE-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-PAID PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 3 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 ROLE-CREDENTIAL USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        CALL "own-script-credential" RETURNING WS-OWN-CRED.
        CALL "own-script-hash" RETURNING WS-OWN-HASH.
        IF WS-IS-MINE IS NOT EQUAL TO 1
           REJECT BECAUSE "output not at this script"
        END-IF.
        CALL "script-credential-equals"
             USING ROLE-CREDENTIAL OF SPEND-DATUM WS-OWN-CRED
             RETURNING WS-IS-MINE.
        CALL "count-tx-outputs-at-own-script" RETURNING WS-CONTINUE-COUNT.
        IF WS-CONTINUE-COUNT IS LESS THAN 1
           REJECT BECAUSE "no continuing output at own script"
        END-IF.
        CALL "value-paid-to-own-script"
             USING EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-PAID.
        ACCEPT.

END CONTRACT IC-IDENTITY-SURFACE.
|}

let test_ic_own_script_identity_purpose_reject_located _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. IC-IDENTITY-WRONG-PURPOSE.
SCRIPT-PURPOSE. CERTIFYING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OWN-CRED PIC X(200).

PROCEDURE DIVISION.
    MAIN.
        CALL "own-script-credential" RETURNING WS-OWN-CRED.
        ACCEPT.

END CONTRACT IC-IDENTITY-WRONG-PURPOSE.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      (try
         ignore (Cabol_cps.Transform.transform_program ast);
         assert_failure
           "own-script-credential under CERTIFYING must be a compile-time reject"
       with
       | Cabol_cps.Transform_error.Error
           (Cabol_cps.Transform_error.Located (Some loc, msg)) ->
           assert_bool
             "the purpose reject must point at the CALL statement line"
             (loc.Ast.line_start = 16);
           assert_bool
             "the purpose reject must point at the CALL statement column"
             (loc.Ast.col_start = 8);
           assert_bool
             "the purpose reject must name the purpose"
             (try
                ignore (Str.search_forward
                          (Str.regexp_string "CERTIFYING ScriptInfo carries no own credential")
                          msg 0);
                true
              with Not_found -> false)
       | Cabol_cps.Transform_error.Error other ->
           assert_failure
             ("expected a Located error, got: "
              ^ Cabol_cps.Transform_error.to_string other))
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

(* XR gap-closure (WO-XR-cabol): the rewarding boundary compiles
   end-to-end through codegen (the CEK value-level accept/reject on
   concrete V3 fixtures lives in test_call_cps.ml, which links the
   backend evaluator), and reward-credential is a compile-time located
   reject under any non-REWARDING declared purpose. *)
let test_xr_rewarding_boundary_surface_compiles _ =
  assert_compiles {|
IDENTIFICATION DIVISION.
CONTRACT-ID. XR-REWARD-BOUNDARY.
SCRIPT-PURPOSE. REWARDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-STAKE-CRED PIC X(200).
77 WS-CLAIM-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-CLAIM-AMOUNT PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-TOTAL PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-IS-EXPECTED PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-ENTRY-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 REWARD-TRANSACTION.
   10 FILLER PIC X(1).
05 REWARD-REDEEMER.
   10 EXPECTED-CRED USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        CALL "reward-credential" RETURNING WS-STAKE-CRED.
        CALL "script-credential-equals"
             USING EXPECTED-CRED OF REWARD-REDEEMER WS-STAKE-CRED
             RETURNING WS-IS-EXPECTED.
        IF WS-IS-EXPECTED IS NOT EQUAL TO 1
           REJECT BECAUSE "reward paid to unexpected stake credential"
        END-IF.
        CALL "count-tx-withdrawals" RETURNING WS-ENTRY-COUNT.
        IF WS-ENTRY-COUNT IS LESS THAN 1
           REJECT BECAUSE "no reward claimed by this transaction"
        END-IF.
        CALL "count-tx-withdrawals-at-credential"
             USING WS-STAKE-CRED
             RETURNING WS-CLAIM-COUNT.
        IF WS-CLAIM-COUNT IS LESS THAN 1
           REJECT BECAUSE "reward not claimed at the stake credential"
        END-IF.
        CALL "withdrawal-lovelace-at-credential"
             USING WS-STAKE-CRED
             RETURNING WS-CLAIM-AMOUNT.
        IF WS-CLAIM-AMOUNT IS LESS THAN 1000000
           REJECT BECAUSE "reward amount below policy floor"
        END-IF.
        CALL "sum-withdrawal-lovelace" RETURNING WS-TOTAL.
        ACCEPT.

END CONTRACT XR-REWARD-BOUNDARY.
|}

let test_xr_reward_credential_wrong_purpose_reject_located _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. XR-REWARD-WRONG-PURPOSE.
SCRIPT-PURPOSE. CERTIFYING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-STAKE-CRED PIC X(200).

PROCEDURE DIVISION.
    MAIN.
        CALL "reward-credential" RETURNING WS-STAKE-CRED.
        ACCEPT.

END CONTRACT XR-REWARD-WRONG-PURPOSE.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      (try
         ignore (Cabol_cps.Transform.transform_program ast);
         assert_failure
           "reward-credential under CERTIFYING must be a compile-time reject"
       with
       | Cabol_cps.Transform_error.Error
           (Cabol_cps.Transform_error.Located (Some loc, msg)) ->
           assert_bool
             "the purpose reject must point at the CALL statement line"
             (loc.Ast.line_start = 16);
           assert_bool
             "the purpose reject must point at the CALL statement column"
             (loc.Ast.col_start = 8);
           assert_bool
             "the purpose reject must name the purpose"
             (try
                ignore (Str.search_forward
                          (Str.regexp_string "CERTIFYING ScriptInfo carries no reward credential")
                          msg 0);
                true
              with Not_found -> false)
       | Cabol_cps.Transform_error.Error other ->
           assert_failure
             ("expected a Located error, got: "
              ^ Cabol_cps.Transform_error.to_string other))
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

(* T-C gap-closure (WO-T-C): parse-shape guards for the validity
   upper-bound surface. The new inclusive fence spelling desugars in
   the parser to the validate-time-at-or-before CALL primitive (the
   shared validate_type ADT is outside the lane ACL); the pre-existing
   strict spelling must keep its ValidateStmt shape (additive-only). *)
let test_tc_at_or_before_desugars_to_fence_call _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TCDesugar.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-EXPIRY PIC S9(18) USAGE COMP-5 VALUE 1000.

PROCEDURE DIVISION.
MAIN.
    VALIDATE TIME-RANGE IS AT OR BEFORE WS-EXPIRY.
    ACCEPT.

END CONTRACT TCDesugar.
|} in
  match Cabol_parser.Parse.parse_string
          ~filename:"tc_desugar.cabol" source with
  | Ok ast ->
      let proc = ast.procedure.node in
      let stmts =
        let open Ast in
        List.concat
          (List.concat_map (fun p -> p.node.sentences) proc.paragraphs)
      in
      let fences =
        List.filter_map
          (fun s ->
             match s.Ast.node with
             | Ast.CallStmt { call_target = Ast.CallLiteral name;
                              using_params; returning } ->
                 Some (name, using_params, returning, s.Ast.loc)
             | _ -> None)
          stmts
      in
      assert_equal ~printer:string_of_int
        ~msg:"the inclusive fence spelling desugars to one CALL primitive"
        1 (List.length fences);
      (match fences with
       | [ (name, using_params, returning, loc) ] ->
           assert_equal ~printer:(fun s -> s)
             "validate-time-at-or-before" name;
           assert_equal ~printer:string_of_int 1 (List.length using_params);
           assert_bool "no RETURNING on a fence"
             (Option.is_none returning);
           assert_bool "fence node located at its statement line"
             (loc.Ast.line_start > 0)
       | _ -> assert_failure "unexpected fence list")
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let test_tc_strict_before_keeps_validate_stmt_shape _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TCStrictShape.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-EXPIRY PIC S9(18) USAGE COMP-5 VALUE 1000.

PROCEDURE DIVISION.
MAIN.
    VALIDATE TIME-RANGE IS BEFORE WS-EXPIRY.
    ACCEPT.

END CONTRACT TCStrictShape.
|} in
  match Cabol_parser.Parse.parse_string
          ~filename:"tc_strict_shape.cabol" source with
  | Ok ast ->
      let proc = ast.procedure.node in
      let stmts =
        let open Ast in
        List.concat
          (List.concat_map (fun p -> p.node.sentences) proc.paragraphs)
      in
      let stricts =
        List.filter_map
          (fun s ->
             match s.Ast.node with
             | Ast.ValidateStmt (Ast.ValidateTimeBefore id) -> Some id
             | _ -> None)
          stmts
      in
      assert_equal ~printer:(fun s -> s)
        ~msg:"IS BEFORE keeps its ValidateTimeBefore AST shape (additive-only)"
        "WS-EXPIRY"
        (match stricts with [ id ] -> id | _ -> "<missing>")
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)


(* ------------------------------------------------------------------ *)
(* M-C gap-closure codegen probes (WO-M-C): the arithmetic operators   *)
(* reach the UPLC builtin layer.                                       *)
(*                                                                     *)
(* Each probe compiles a minimal contract through parse -> CPS ->      *)
(* generate_validator_program_with_field_info (the direct codegen      *)
(* entry) and walks the term for the expected builtin:                 *)
(*   *  -> multiplyInteger   /  -> quotientInteger   MOD -> modInteger *)
(* (Sign semantics and the zero-divisor fail-closed law are pinned on  *)
(* the CEK in test_call_cps.ml; the parse-level checks are in          *)
(* test_call_statement.ml.)                                            *)
(* ------------------------------------------------------------------ *)

let contains_builtin target term =
  let rec walk = function
    | Uplc_ast.TLocated (_, t) -> walk t
    | Uplc_ast.Builtin b -> b = target
    | Uplc_ast.Var _ | Uplc_ast.Constant _ | Uplc_ast.Error -> false
    | Uplc_ast.Delay t | Uplc_ast.Force t -> walk t
    | Uplc_ast.Lambda (_, t) -> walk t
    | Uplc_ast.Apply (f, x) -> walk f || walk x
  in
  walk term

let mc_codegen_builtin target computation =
  let source =
    Printf.sprintf
      {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MC-ARITH-CODEGEN.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OUT PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 D-N PIC S9(18) USAGE COMP-5.
   15 D-D PIC S9(18) USAGE COMP-5.

PROCEDURE DIVISION.
MAIN.
    COMPUTE WS-OUT = %s.
    ACCEPT.

END CONTRACT MC-ARITH-CODEGEN.
|}
      computation
  in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      let cps = Cabol_cps.Transform.transform_program ast in
      let field_info = Cabol_cps.Field_analysis.collect_field_info ast in
      let program =
        Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info
          field_info cps.params cps.body
      in
      assert_bool
        (Printf.sprintf "COMPUTE WS-OUT = %s should emit the expected builtin"
           computation)
        (contains_builtin target program.term)
  | Error err -> assert_failure (Cabol_parser.Parse.format_error err)

let test_mc_multiply_glyph_codegen _ =
  mc_codegen_builtin Uplc_ast.MultiplyInteger "D-N * D-D"

let test_mc_divide_glyph_codegen _ =
  mc_codegen_builtin Uplc_ast.QuotientInteger "D-N / D-D"

let test_mc_word_mod_codegen _ =
  mc_codegen_builtin Uplc_ast.ModInteger "D-N MOD D-D"

(* The word form must reach codegen from inside an IF condition too. *)
let test_mc_word_mod_in_condition_codegen _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MC-MOD-COND.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 D-N PIC S9(18) USAGE COMP-5.

PROCEDURE DIVISION.
MAIN.
    IF D-N MOD 2 IS NOT EQUAL TO 0
       REJECT BECAUSE "odd"
    END-IF.
    ACCEPT.

END CONTRACT MC-MOD-COND.
|}
  in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      let cps = Cabol_cps.Transform.transform_program ast in
      let field_info = Cabol_cps.Field_analysis.collect_field_info ast in
      let program =
        Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info
          field_info cps.params cps.body
      in
      assert_bool "IF D-N MOD 2 condition should emit modInteger"
        (contains_builtin Uplc_ast.ModInteger program.term)
  | Error err -> assert_failure (Cabol_parser.Parse.format_error err)

let suite =
  "CABOL Tests" >::: [
    "basic parse" >:: test_basic_parse;
    "CPS transform" >:: test_cps_transform;
    "compiler target cardano parse" >:: test_compiler_target_cardano_parse;
    "compiler target midnight parse" >:: test_compiler_target_midnight_parse;
    "compiler target required" >:: test_compiler_target_required;
    "compiler target rejects plutus uplc alias"
    >:: test_compiler_target_rejects_plutus_uplc_alias;
    "midnight disclose alias parse" >:: test_midnight_disclose_alias_parse;
    "midnight disclose from rejected" >:: test_midnight_disclose_from_rejected;
    "midnight arithmetic disclosure parse"
    >:: test_midnight_arithmetic_disclosure_parse;
    "midnight boolean value initializer parse"
    >:: test_midnight_boolean_value_initializer_parse;
    "midnight reject transaction requires code"
    >:: test_midnight_reject_transaction_requires_code;
    "cardano low-values initializer compiles"
    >:: test_cardano_low_values_initializer_compiles;
    "reference input script hash binding" >:: test_reference_input_script_hash_binding;
    "reference input script hash literal regression" >:: test_reference_input_script_hash_literal_regression;
    "current policy id byte compare unwraps both operands"
    >:: test_current_policy_id_byte_compare_unwraps_both_operands;
    "current spending utxo compare uses equalsData"
    >:: test_current_spending_utxo_compare_uses_equals_data;
    "CPS optimizer preserves select binding"
    >:: test_cps_optimizer_preserves_select_binding;
    "FILLER TxInfo still binds VALIDATE TIME-RANGE"
    >:: test_filler_txinfo_time_range_compiles;
    "I-C own-script identity surface compiles"
    >:: test_ic_own_script_identity_surface_compiles;
    "I-C own-script identity rejects unsupported purpose, located"
    >:: test_ic_own_script_identity_purpose_reject_located;
    "T-C inclusive fence desugars to the fence CALL primitive"
    >:: test_tc_at_or_before_desugars_to_fence_call;
    "T-C strict IS BEFORE keeps its ValidateStmt shape"
    >:: test_tc_strict_before_keeps_validate_stmt_shape;
    "M-C multiply glyph emits multiplyInteger" >:: test_mc_multiply_glyph_codegen;
    "M-C divide glyph emits quotientInteger" >:: test_mc_divide_glyph_codegen;
    "M-C word MOD emits modInteger" >:: test_mc_word_mod_codegen;
    "M-C word MOD in IF condition emits modInteger"
    >:: test_mc_word_mod_in_condition_codegen;
    "XR rewarding boundary surface compiles"
    >:: test_xr_rewarding_boundary_surface_compiles;
    "XR reward-credential wrong purpose is a located reject"
    >:: test_xr_reward_credential_wrong_purpose_reject_located;
  ]

let () = run_test_tt_main suite
