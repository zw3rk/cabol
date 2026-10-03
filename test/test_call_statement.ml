open OUnit2
open Cabol_parser
open Cabol_common.Ast

let test_call_basic _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-call.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 INPUT-DATA PIC X(32).
01 HASH-RESULT PIC X(64).

PROCEDURE DIVISION.
    MAIN.
        CALL "sha256" USING INPUT-DATA RETURNING HASH-RESULT.
        GO-BACK.

END CONTRACT test-call.
|} in
  match Parse.parse_string ~filename:"test_call.cabol" code with
  | Ok prog ->
      (* Check that CALL statement was parsed *)
      let proc = prog.procedure.node in
      let stmts = List.concat (List.concat_map (fun p -> p.node.sentences) proc.paragraphs) in
      assert_equal 2 (List.length stmts); (* CALL and GO-BACK *)
      
      (* Check first statement is CALL *)
      (match (List.nth stmts 0).node with
       | CallStmt { call_target = CallLiteral "sha256"; using_params; returning } ->
           assert_equal 1 (List.length using_params);
           assert_equal (Some "HASH-RESULT") returning
       | _ -> assert_failure "Expected CALL statement")
      
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_call_identifier _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-call-id.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 FUNCTION-NAME PIC X(20) VALUE "compute-hash".
01 PARAM1 PIC 9(5).
01 PARAM2 PIC 9(5).

PROCEDURE DIVISION.
    MAIN.
        CALL FUNCTION-NAME USING PARAM1 PARAM2.
        GO-BACK.

END CONTRACT test-call-id.
|} in
  match Parse.parse_string ~filename:"test_call_id.cabol" code with
  | Ok prog ->
      let proc = prog.procedure.node in
      let stmts = List.concat (List.concat_map (fun p -> p.node.sentences) proc.paragraphs) in
      
      (* Check CALL with identifier *)
      (match (List.nth stmts 0).node with
       | CallStmt { call_target = CallIdentifier "FUNCTION-NAME"; using_params; returning } ->
           assert_equal 2 (List.length using_params);
           assert_equal None returning
       | _ -> assert_failure "Expected CALL statement with identifier")
      
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_call_no_params _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-call-noparam.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.

PROCEDURE DIVISION.
    MAIN.
        CALL "get-current-time".
        GO-BACK.

END CONTRACT test-call-noparam.
|} in
  match Parse.parse_string ~filename:"test_call_noparam.cabol" code with
  | Ok prog ->
      let proc = prog.procedure.node in
      let stmts = List.concat (List.concat_map (fun p -> p.node.sentences) proc.paragraphs) in
      
      (* Check CALL without parameters *)
      (match (List.nth stmts 0).node with
       | CallStmt { call_target = CallLiteral "get-current-time"; using_params; returning } ->
           assert_equal 0 (List.length using_params);
           assert_equal None returning
       | _ -> assert_failure "Expected CALL statement without parameters")
      
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

(** V-C gap-closure value probes (WO-VC): the new CALL spellings
    parse with their expected targets, USING arities, and RETURNING
    targets. Lowering shape is asserted in test_call_cps.ml. *)
let test_call_vc_value_probe_spellings _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-call-vc-probes.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-A PIC S9(18) USAGE COMP-5.
01 WS-B PIC S9(18) USAGE COMP-5.
01 WS-C PIC S9(18) USAGE COMP-5.
01 WS-D PIC S9(18) USAGE COMP-5.

PROCEDURE DIVISION.
    MAIN.
        CALL "sum-output-value-of-asset" USING WS-A WS-B RETURNING WS-D.
        CALL "sum-reference-input-value-of-asset" USING WS-A WS-B RETURNING WS-D.
        CALL "sum-input-lovelace" RETURNING WS-D.
        CALL "sum-output-lovelace" RETURNING WS-D.
        CALL "count-tx-outputs-at-script-with-asset" USING WS-A WS-B WS-C RETURNING WS-D.
        CALL "count-tx-inputs-at-script-with-asset" USING WS-A WS-B WS-C RETURNING WS-D.
        CALL "count-output-assets" USING 0 RETURNING WS-D.
        CALL "count-input-assets" USING 1 RETURNING WS-D.
        CALL "count-mint-assets" RETURNING WS-D.
        CALL "value-of-nth-input-asset" USING WS-C WS-A WS-B RETURNING WS-D.
        CALL "value-of-nth-output-asset" USING WS-C WS-A WS-B RETURNING WS-D.
        GO-BACK.

END CONTRACT test-call-vc-probes.
|} in
  match Parse.parse_string ~filename:"test_call_vc_probes.cabol" code with
  | Ok prog ->
      let proc = prog.procedure.node in
      let stmts = List.concat (List.concat_map (fun p -> p.node.sentences) proc.paragraphs) in
      let expected =
        [ "sum-output-value-of-asset", 2;
          "sum-reference-input-value-of-asset", 2;
          "sum-input-lovelace", 0;
          "sum-output-lovelace", 0;
          "count-tx-outputs-at-script-with-asset", 3;
          "count-tx-inputs-at-script-with-asset", 3;
          "count-output-assets", 1;
          "count-input-assets", 1;
          "count-mint-assets", 0;
          "value-of-nth-input-asset", 3;
          "value-of-nth-output-asset", 3 ]
      in
      let calls =
        List.filter_map
          (fun stmt ->
             match stmt.node with
             | CallStmt { call_target = CallLiteral name;
                          using_params; returning } ->
                 Some (name, List.length using_params, returning)
             | _ -> None)
          stmts
      in
      assert_equal
        ~printer:(string_of_int)
        ~msg:"all eleven V-C probe CALLs should parse"
        11 (List.length calls);
      List.iter2
        (fun (name, arity) (actual_name, actual_arity, returning) ->
           assert_equal ~printer:(fun s -> s) name actual_name;
           assert_equal ~printer:string_of_int arity actual_arity;
           assert_equal ~printer:(fun o -> Option.value o ~default:"none")
             (Some "WS-D") returning)
        expected calls
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

(* I-C gap-closure own-script identity (WO-I-C, gap-closure-2026-10-03):
   the new CALL spellings parse with their expected targets, USING
   arities, and RETURNING targets. Lowering shape is asserted in
   test_call_cps.ml. *)
let test_call_ic_identity_spellings _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-call-ic-identity.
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

PROCEDURE DIVISION.
    MAIN.
        CALL "own-script-credential" RETURNING WS-OWN-CRED.
        CALL "own-script-hash" RETURNING WS-OWN-HASH.
        CALL "script-credential-equals" USING WS-OWN-CRED WS-OWN-CRED RETURNING WS-IS-MINE.
        CALL "count-tx-outputs-at-own-script" RETURNING WS-CONTINUE-COUNT.
        CALL "value-paid-to-own-script" USING "aa" "bb" RETURNING WS-PAID.
        GO-BACK.

END CONTRACT test-call-ic-identity.
|} in
  match Parse.parse_string ~filename:"test_call_ic_identity.cabol" code with
  | Ok prog ->
      let proc = prog.procedure.node in
      let stmts = List.concat (List.concat_map (fun p -> p.node.sentences) proc.paragraphs) in
      let expected =
        [ ("own-script-credential", 0, "WS-OWN-CRED");
          ("own-script-hash", 0, "WS-OWN-HASH");
          ("script-credential-equals", 2, "WS-IS-MINE");
          ("count-tx-outputs-at-own-script", 0, "WS-CONTINUE-COUNT");
          ("value-paid-to-own-script", 2, "WS-PAID") ]
      in
      let calls =
        List.filter_map
          (fun stmt ->
             match stmt.node with
             | CallStmt { call_target = CallLiteral name;
                          using_params; returning } ->
                 Some (name, List.length using_params, returning)
             | _ -> None)
          stmts
      in
      assert_equal
        ~printer:string_of_int
        ~msg:"all five I-C identity CALLs should parse"
        5 (List.length calls);
      List.iter2
        (fun (name, arity, result_name) (actual_name, actual_arity, returning) ->
           assert_equal ~printer:(fun s -> s) name actual_name;
           assert_equal ~printer:string_of_int arity actual_arity;
           assert_equal ~printer:(fun o -> Option.value o ~default:"none")
             (Some result_name) returning)
        expected calls
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

(* T-C gap-closure (WO-T-C): the inclusive upper-bound validity fence
   primitive parses on the plain CALL surface (the VALIDATE TIME-RANGE
   IS AT OR BEFORE spelling desugars to exactly this shape in
   src/parser/parser.mly; the semantic fence tests live in
   test_call_cps.ml, which links the backend). *)
let test_call_tc_fence_primitive_parses _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-call-tc-fence.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-EXPIRY PIC S9(18) USAGE COMP-5 VALUE 1000.

PROCEDURE DIVISION.
    MAIN.
        CALL "validate-time-at-or-before" USING WS-EXPIRY.
        GO-BACK.

END CONTRACT test-call-tc-fence.
|} in
  match Parse.parse_string ~filename:"test_call_tc_fence.cabol" code with
  | Ok prog ->
      let proc = prog.procedure.node in
      let stmts = List.concat (List.concat_map (fun p -> p.node.sentences) proc.paragraphs) in
      let calls = List.filter_map
          (fun s -> match s.node with
             | CallStmt { call_target = CallLiteral name; using_params; returning } ->
                 Some (name, List.length using_params, returning)
             | _ -> None)
          stmts
      in
      assert_equal ~printer:string_of_int
        ~msg:"the fence primitive CALL should parse" 1 (List.length calls);
      (match calls with
       | [ (name, arity, returning) ] ->
           assert_equal ~printer:(fun s -> s) "validate-time-at-or-before" name;
           assert_equal ~printer:string_of_int 1 arity;
           assert_equal ~printer:(function None -> "none" | Some _ -> "some")
             None returning
       | _ -> assert_failure "unexpected call list")
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))


let suite =
  "CALL Statement Tests" >::: [
    "test_call_basic" >:: test_call_basic;
    "test_call_identifier" >:: test_call_identifier;
    "test_call_no_params" >:: test_call_no_params;
    "test_call_vc_value_probe_spellings" >:: test_call_vc_value_probe_spellings;
    "test_call_ic_identity_spellings" >:: test_call_ic_identity_spellings;
    "test_call_tc_fence_primitive_parses" >:: test_call_tc_fence_primitive_parses;
  ]

let () =
  run_test_tt_main suite