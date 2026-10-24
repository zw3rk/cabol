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
           assert_equal (Some "HASH-RESULT")
             (Option.map (fun (r : Cabol_common.Ast.identifier Cabol_common.Ast.node) -> r.node) returning)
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
                 Some (name, List.length using_params,
                 Option.map (fun r -> r.Cabol_common.Ast.node) returning)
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
                 Some (name, List.length using_params,
                 Option.map (fun r -> r.Cabol_common.Ast.node) returning)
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
                 Some (name, List.length using_params,
                 Option.map (fun r -> r.Cabol_common.Ast.node) returning)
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


(* ------------------------------------------------------------------ *)
(* M-C gap-closure probes (WO-M-C): the COBOL word-form MOD operator.  *)
(*                                                                     *)
(* Parse-level contract:                                               *)
(* - `A MOD B` desugars to exactly the `FUNCTION MOD-INTEGER(A, B)`    *)
(*   operand tree (one lowering, one sign story);                      *)
(* - MOD sits on the multiplicative precedence tier;                   *)
(* - a literal-zero divisor is refused at parse time (PARSE-040), the  *)
(*   word-form sibling of the validator's STMT002 lint for `/`;        *)
(* - a compound operand is refused with the temp-variable rewrite      *)
(*   (PARSE-039); both diagnostics are located at the MOD operator;    *)
(* - the lexer keyword does not disturb MOD-INTEGER (FUNCTION          *)
(*   spelling) or hyphenated identifiers like WS-SUF-MOD.              *)
(* Lowering/value evidence lives in test_call_cps.ml, codegen evidence *)
(* in test_features.ml.                                                *)
(* ------------------------------------------------------------------ *)

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

(* 1-based line / 0-based column of the first occurrence of [needle]
   (same convention as reg_C07's PARSE-038 checks). *)
let location_of source needle =
  let n = String.length needle in
  let rec find i =
    if i + n > String.length source then invalid_arg ("not found: " ^ needle)
    else if String.sub source i n = needle then i
    else find (i + 1)
  in
  let idx = find 0 in
  let before = String.sub source 0 idx in
  let line = 1 + (List.length (String.split_on_char '\n' before) - 1) in
  let bol =
    match String.rindex_opt before '\n' with Some i -> i + 1 | None -> 0
  in
  (line, idx - bol)

let parse_result code =
  Parse.parse_string ~filename:"test_mc_mod.cabol" code

(* Runs [body] over the single COMPUTE statement of a minimal contract. *)
let with_compute_expr code ~body =
  match parse_result code with
  | Ok prog ->
      let proc = prog.procedure.node in
      let stmts = List.concat (List.concat_map (fun p -> p.node.sentences) proc.paragraphs) in
      (match (List.nth stmts 0).node with
       | ComputeStmt { expr; extra_dests; _ } ->
           body expr extra_dests
       | _ -> assert_failure "expected ComputeStmt as first statement")
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let mod_program computation =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. test-mc-mod.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-A PIC S9(18) USAGE COMP-5.
77 WS-B PIC S9(18) USAGE COMP-5.
77 WS-N PIC S9(18) USAGE COMP-5.
77 WS-OUT PIC S9(18) USAGE COMP-5 VALUE 0.

PROCEDURE DIVISION.
    MAIN.
        %s
        GO-BACK.

END CONTRACT test-mc-mod.
|}
    computation

(* 1. Word form == FUNCTION form, structurally. *)
let test_mod_word_form_desugars_to_function _ =
  let word = mod_program "COMPUTE WS-OUT = WS-A MOD WS-B." in
  let fn = mod_program "COMPUTE WS-OUT = FUNCTION MOD-INTEGER(WS-A, WS-B)." in
  match (parse_result word, parse_result fn) with
  | Ok prog_word, Ok prog_fn ->
      let expr_of prog =
        let proc = prog.procedure.node in
        let stmts =
          List.concat (List.concat_map (fun p -> p.node.sentences) proc.paragraphs)
        in
        match (List.nth stmts 0).node with
        | ComputeStmt { expr; _ } -> expr
        | _ -> assert_failure "expected ComputeStmt"
      in
      let ew = expr_of prog_word and ef = expr_of prog_fn in
      (* Compare the syntax trees, not the located wrappers: the two
         spellings occupy different columns by construction. *)
      assert_equal ~printer:(fun _ -> "<expr>") ~msg:"A MOD B desugars to the FUNCTION MOD-INTEGER tree"
        ef.node ew.node
  | _, Error err | Error err, _ ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

(* 2. The desugar target names the canonical builtin spelling. *)
let test_mod_desugar_targets_mod_integer_call _ =
  with_compute_expr
    (mod_program "COMPUTE WS-OUT = WS-N MOD 2.")
    ~body:(fun expr _extra ->
      match expr.node with
      | AEOperand (OpFunctionCall ("MOD-INTEGER", [OpIdentifier "WS-N"; OpInteger 2])) -> ()
      | _ ->
          assert_failure
            "expected AEOperand (OpFunctionCall (\"MOD-INTEGER\", [WS-N; 2]))")

(* 3. Precedence: MOD binds at the multiplicative tier.
   A + B MOD 2 === A + (B MOD 2);  A MOD 2 + B === (A MOD 2) + B. *)
let test_mod_precedence_multiplicative_tier _ =
  with_compute_expr
    (mod_program "COMPUTE WS-OUT = WS-A + WS-B MOD 2.")
    ~body:(fun expr _extra ->
      match expr.node with
      | AEBinary
          (left, Add, right) -> (
          (match left.node with
          | AEOperand (OpIdentifier "WS-A") -> ()
          | _ -> assert_failure "left of + should be WS-A");
          (match right.node with
          | AEOperand (OpFunctionCall ("MOD-INTEGER", [OpIdentifier "WS-B"; OpInteger 2])) -> ()
          | _ -> assert_failure "right of + should be (WS-B MOD 2) desugared"))
      | _ -> assert_failure "expected WS-A + (WS-B MOD 2)");
  with_compute_expr
    (mod_program "COMPUTE WS-OUT = WS-A MOD 2 + WS-B.")
    ~body:(fun expr _extra ->
      match expr.node with
      | AEBinary (left, Add, _right) -> (
          match left.node with
          | AEOperand (OpFunctionCall ("MOD-INTEGER", [OpIdentifier "WS-A"; OpInteger 2])) -> ()
          | _ -> assert_failure "left of + should be (WS-A MOD 2) desugared")
      | _ -> assert_failure "expected (WS-A MOD 2) + WS-B")

(* 4. MOD works in IF conditions (condition_term is arithmetic both sides):
   the condition carries the desugared MOD-INTEGER call on its left side.
   (The IF body statement carries no sentence period — FC03:64-67 shape.) *)
let test_mod_inside_if_condition _ =
  match parse_result
          (mod_program
             "IF WS-N MOD 2 IS EQUAL TO 0\n           REJECT BECAUSE \"even\"\n        END-IF.")
  with
  | Ok prog ->
      let proc = prog.procedure.node in
      let stmts = List.concat (List.concat_map (fun p -> p.node.sentences) proc.paragraphs) in
      (match (List.nth stmts 0).node with
       | IfStmt { condition; _ } -> (
           match condition.node with
           | CondCompare (left, Equal, right) -> (
               (match left.node with
                | AEOperand (OpFunctionCall ("MOD-INTEGER", [OpIdentifier "WS-N"; OpInteger 2])) -> ()
                | _ -> assert_failure "condition left should be desugared (WS-N MOD 2)");
               match right.node with
               | AEOperand (OpInteger 0) -> ()
               | _ -> assert_failure "condition right should be literal 0")
           | _ -> assert_failure "expected CondCompare condition")
       | _ -> assert_failure "expected IfStmt as first statement")
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

(* 5. PARSE-040: literal-zero divisor refused, located at the MOD word. *)
let assert_mod_zero_error source =
  let expected_line, expected_col = location_of source "MOD" in
  match parse_result source with
  | Error err ->
      assert_equal ~printer:string_of_int expected_line err.line
        ~msg:"PARSE-040: error line must point at the MOD word";
      assert_equal ~printer:string_of_int expected_col err.column
        ~msg:"PARSE-040: error column must point at the MOD word";
      assert_equal
        ~printer:(function Some c -> c | None -> "<none>")
        (Some "PARSE-040") err.diagnostic_code ~msg:"PARSE-040: code";
      assert_bool "PARSE-040: message must name MOD and the zero divisor"
        (contains err.message "MOD" && contains err.message "zero")
  | Ok _ -> assert_failure "MOD by literal zero must be rejected at parse time"

let test_mod_literal_zero_rejected_located _ =
  assert_mod_zero_error (mod_program "COMPUTE WS-OUT = WS-N MOD 0.")

let test_mod_zero_word_forms_rejected _ =
  (* ZERO / ZEROS / ZEROES all desugar to the integer literal 0. *)
  List.iter
    (fun z -> assert_mod_zero_error (mod_program (Printf.sprintf "COMPUTE WS-OUT = WS-N MOD %s." z)))
    [ "ZERO"; "ZEROS"; "ZEROES" ]

(* 6. PARSE-039: compound operands refused with the temp rewrite. *)
let assert_mod_compound_error source =
  let expected_line, expected_col = location_of source "MOD" in
  match parse_result source with
  | Error err ->
      assert_equal ~printer:string_of_int expected_line err.line
        ~msg:"PARSE-039: error line must point at the MOD word";
      assert_equal ~printer:string_of_int expected_col err.column
        ~msg:"PARSE-039: error column must point at the MOD word";
      assert_equal
        ~printer:(function Some c -> c | None -> "<none>")
        (Some "PARSE-039") err.diagnostic_code ~msg:"PARSE-039: code";
      assert_bool "PARSE-039: message must give the WORKING-STORAGE rewrite"
        (contains err.message "WORKING-STORAGE")
  | Ok _ -> assert_failure "compound MOD operand must be rejected at parse time"

let test_mod_compound_left_operand_rejected _ =
  assert_mod_compound_error
    (mod_program "COMPUTE WS-OUT = ( WS-A + WS-B ) MOD 2.")

let test_mod_compound_right_operand_rejected _ =
  assert_mod_compound_error
    (mod_program "COMPUTE WS-OUT = WS-N MOD ( WS-A + 1 ).")

(* 7. Additive-only guards: the keyword must not disturb neighbours. *)
let test_mod_integer_function_spelling_still_parses _ =
  match parse_result
          (mod_program "COMPUTE WS-OUT = FUNCTION MOD-INTEGER(WS-N, 2).")
  with
  | Ok _ -> ()
  | Error err ->
      assert_failure
        (Printf.sprintf "FUNCTION MOD-INTEGER must still parse: %s"
           (Parse.format_error err))

let test_mod_hyphenated_identifier_still_parses _ =
  (* WS-SUF-MOD-style names (corpus CU-228/229) are single IDENTIFIER
     tokens; the bare-MOD keyword must not split them. *)
  let code =
    Printf.sprintf
      {|IDENTIFICATION DIVISION.
CONTRACT-ID. test-mc-hyphen.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-SUF-MOD PIC S9(18) USAGE COMP-5 VALUE 0.

PROCEDURE DIVISION.
    MAIN.
        MOVE 1 TO WS-SUF-MOD.
        GO-BACK.

END CONTRACT test-mc-hyphen.
|}
  in
  match parse_result code with
  | Ok _ -> ()
  | Error err ->
      assert_failure
        (Printf.sprintf "hyphenated identifier ending in MOD must still parse: %s"
           (Parse.format_error err))


(* XR gap-closure (WO-XR-cabol): the rewarding boundary CALL spellings
   parse with their exact USING arities and RETURNING targets. *)
let test_call_xr_rewarding_spellings _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-call-xr-rewarding.
SCRIPT-PURPOSE. REWARDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-STAKE-CRED PIC X(200).
77 WS-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-AMOUNT PIC S9(18) USAGE COMP-5 VALUE 0.

PROCEDURE DIVISION.
    MAIN.
        CALL "reward-credential" RETURNING WS-STAKE-CRED.
        CALL "count-tx-withdrawals" RETURNING WS-COUNT.
        CALL "count-tx-withdrawals-at-credential" USING WS-STAKE-CRED RETURNING WS-COUNT.
        CALL "sum-withdrawal-lovelace" RETURNING WS-AMOUNT.
        CALL "withdrawal-lovelace-at-credential" USING WS-STAKE-CRED RETURNING WS-AMOUNT.
        GO-BACK.

END CONTRACT test-call-xr-rewarding.
|} in
  match Parse.parse_string ~filename:"test_call_xr_rewarding.cabol" code with
  | Ok prog ->
      let proc = prog.procedure.node in
      let stmts = List.concat (List.concat_map (fun p -> p.node.sentences) proc.paragraphs) in
      let expected =
        [ ("reward-credential", 0, "WS-STAKE-CRED");
          ("count-tx-withdrawals", 0, "WS-COUNT");
          ("count-tx-withdrawals-at-credential", 1, "WS-COUNT");
          ("sum-withdrawal-lovelace", 0, "WS-AMOUNT");
          ("withdrawal-lovelace-at-credential", 1, "WS-AMOUNT") ]
      in
      let calls =
        List.filter_map
          (fun s ->
             match s.node with
             | CallStmt { call_target = CallLiteral name;
                          using_params; returning } ->
                 Some (name, List.length using_params,
                 Option.map (fun r -> r.Cabol_common.Ast.node) returning)
             | _ -> None)
          stmts
      in
      assert_equal
        ~printer:string_of_int
        ~msg:"all five XR rewarding CALLs should parse"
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


let suite =
  "CALL Statement Tests" >::: [
    "test_call_basic" >:: test_call_basic;
    "test_call_identifier" >:: test_call_identifier;
    "test_call_no_params" >:: test_call_no_params;
    "test_call_vc_value_probe_spellings" >:: test_call_vc_value_probe_spellings;
    "test_call_ic_identity_spellings" >:: test_call_ic_identity_spellings;
    "test_call_tc_fence_primitive_parses" >:: test_call_tc_fence_primitive_parses;
    "test_mod_word_form_desugars_to_function" >:: test_mod_word_form_desugars_to_function;
    "test_mod_desugar_targets_mod_integer_call" >:: test_mod_desugar_targets_mod_integer_call;
    "test_mod_precedence_multiplicative_tier" >:: test_mod_precedence_multiplicative_tier;
    "test_mod_inside_if_condition" >:: test_mod_inside_if_condition;
    "test_mod_literal_zero_rejected_located" >:: test_mod_literal_zero_rejected_located;
    "test_mod_zero_word_forms_rejected" >:: test_mod_zero_word_forms_rejected;
    "test_mod_compound_left_operand_rejected" >:: test_mod_compound_left_operand_rejected;
    "test_mod_compound_right_operand_rejected" >:: test_mod_compound_right_operand_rejected;
    "test_mod_integer_function_spelling_still_parses" >:: test_mod_integer_function_spelling_still_parses;
    "test_mod_hyphenated_identifier_still_parses" >:: test_mod_hyphenated_identifier_still_parses;
    "test_call_xr_rewarding_spellings" >:: test_call_xr_rewarding_spellings;
  ]

let () =
  run_test_tt_main suite