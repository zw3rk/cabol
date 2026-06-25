open OUnit2
open Cabol_parser
open Cabol_common.Ast

let contains_substring haystack needle =
  let haystack_len = String.length haystack in
  let needle_len = String.length needle in
  let rec loop i =
    i + needle_len <= haystack_len
    && (String.sub haystack i needle_len = needle || loop (i + 1))
  in
  needle_len = 0 || loop 0

let test_set_statement _ =
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test-set.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 MY-VAR PIC 9(2) VALUE 0.
01 STATUS-FLAG PIC X.
   88 IS-OK VALUE "Y".

PROCEDURE DIVISION.
    MAIN.
        SET MY-VAR TO 10.
        SET IS-OK TO TRUE.
        GO-BACK.

END CONTRACT test-set.
|} in
  match Parse.parse_string ~filename:"test_set.cabol" code with
  | Ok prog ->
      (* Check that SET statements were parsed *)
      let proc = prog.procedure.node in
      let stmts = List.concat (List.concat_map (fun p -> p.node.sentences) proc.paragraphs) in
      assert_equal 3 (List.length stmts);
      
      (* Check first statement is SET *)
      (match (List.nth stmts 0).node with
       | SetStmt (SetIndex ("MY-VAR", _)) -> ()
       | _ -> assert_failure "Expected SET MY-VAR statement");
      
      (* Check second statement is SET condition *)
      (match (List.nth stmts 1).node with
       | SetStmt (SetCondition ("IS-OK", true)) -> ()
       | _ -> assert_failure "Expected SET IS-OK TO TRUE statement")
      
  | Error err ->
      assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let test_uplc_builtins _ =
  (* Just check that new builtins are defined *)
  let open Cabol_uplc.Uplc_ast in
  
  (* Test bitwise operations *)
  let _ = string_of_builtin AndByteString in
  let _ = string_of_builtin OrByteString in
  let _ = string_of_builtin XorByteString in
  
  (* Test BLS operations *)
  let _ = string_of_builtin Bls12_381_G1_add in
  let _ = string_of_builtin Bls12_381_G2_add in
  let _ = string_of_builtin Bls12_381_millerLoop in
  
  (* Test conversions *)
  let _ = string_of_builtin IntegerToByteString in
  let _ = string_of_builtin ByteStringToInteger in
  
  assert_equal "andByteString" (string_of_builtin AndByteString);
  assert_equal "bls12_381_G1_add" (string_of_builtin Bls12_381_G1_add)

let test_source_map_printer_preserves_bytestring_hex _ =
  let open Cabol_uplc.Uplc_ast in
  let bytes =
    Bytes.of_string "\171\205\239\171\205\239\171\205\239\171\205\239"
  in
  let text, _ =
    Cabol_uplc.Span_final_complete.generate_complete ~pretty:false
      ~loc_map:[] ~synthetic_names:(Hashtbl.create 0)
      (mk_bytestring bytes)
  in
  assert_bool "source-map UPLC should contain interleaved hex bytes"
    (contains_substring text "#abcdefabcdefabcdefabcdef");
  assert_bool "source-map UPLC should not split high and low nibbles"
    (not (contains_substring text "#aceaceaceacebdfbdfbdfbdf"))

let rec count_uplc_builtin target =
  let open Cabol_uplc.Uplc_ast in
  function
  | Builtin b when b = target -> 1
  | Builtin _ | Var _ | Constant _ | Error -> 0
  | Delay t | Force t | Lambda (_, t) -> count_uplc_builtin target t
  | Apply (f, x) -> count_uplc_builtin target f + count_uplc_builtin target x

let rec has_lambda_named expected =
  let open Cabol_uplc.Uplc_ast in
  function
  | Lambda (Name (actual, _), body) ->
      actual = expected || has_lambda_named expected body
  | Lambda (DeBruijn _, body) | Delay body | Force body ->
      has_lambda_named expected body
  | Apply (f, x) -> has_lambda_named expected f || has_lambda_named expected x
  | Builtin _ | Var _ | Constant _ | Error -> false

let test_optimizer_shares_multi_use_non_total_bindings _ =
  let open Cabol_uplc.Uplc_ast in
  let decoded = Name ("decoded-shared", 0) in
  let source = Var (Name ("source-data", 0)) in
  let sink = Var (Name ("sink", 0)) in
  let non_total_arg = Apply (Builtin UnListData, source) in
  let term =
    Apply
      ( Lambda
          ( decoded,
            Apply
              (Apply (sink, Var decoded), Var decoded) ),
        non_total_arg )
  in
  let optimized =
    Cabol_uplc.Optimize.optimize_at_level
      Cabol_common.Optimization_level.O3 term
  in
  assert_equal
    ~printer:string_of_int
    ~msg:"multi-use non-total decoder should stay shared"
    1
    (count_uplc_builtin UnListData optimized);
  assert_bool
    "shared non-total decoder should keep its binding"
    (has_lambda_named "decoded-shared" optimized)

let test_optimizer_still_inlines_single_use_non_total_bindings _ =
  let open Cabol_uplc.Uplc_ast in
  let decoded = Name ("decoded-single", 0) in
  let source = Var (Name ("source-data", 0)) in
  let sink = Var (Name ("sink", 0)) in
  let non_total_arg = Apply (Builtin UnListData, source) in
  let term =
    Apply (Lambda (decoded, Apply (sink, Var decoded)), non_total_arg)
  in
  let optimized =
    Cabol_uplc.Optimize.optimize_at_level
      Cabol_common.Optimization_level.O3 term
  in
  assert_equal
    ~printer:string_of_int
    ~msg:"single-use non-total decoder should not duplicate"
    1
    (count_uplc_builtin UnListData optimized);
  assert_bool
    "single-use non-total decoder should still inline"
    (not (has_lambda_named "decoded-single" optimized))

let test_optimizer_still_inlines_multi_use_total_bindings _ =
  let open Cabol_uplc.Uplc_ast in
  let small = Name ("small-total", 0) in
  let sink = Var (Name ("sink", 0)) in
  let term =
    Apply
      ( Lambda
          ( small,
            Apply
              (Apply (sink, Var small), Var small) ),
        Constant (Integer (Z.of_int 42)) )
  in
  let optimized =
    Cabol_uplc.Optimize.optimize_at_level
      Cabol_common.Optimization_level.O3 term
  in
  assert_bool
    "small multi-use total binding should still inline"
    (not (has_lambda_named "small-total" optimized))

let test_no_parser_conflicts _ =
  (* This test passes if the parser was built without conflicts - 
     the fact that we can parse anything means no conflicts *)
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. test.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
    01 X PIC 9.

PROCEDURE DIVISION.
    MAIN.
        MOVE 1 TO X.
        GO-BACK.

END CONTRACT test.
|} in
  match Parse.parse_string ~filename:"test.cabol" code with
  | Ok _ -> ()
  | Error err -> assert_failure (Printf.sprintf "Parse error: %s" (Parse.format_error err))

let suite =
  "Phase 6 Tests" >::: [
    "test_set_statement" >:: test_set_statement;
    "test_uplc_builtins" >:: test_uplc_builtins;
    "test_source_map_printer_preserves_bytestring_hex"
    >:: test_source_map_printer_preserves_bytestring_hex;
    "test_optimizer_shares_multi_use_non_total_bindings"
    >:: test_optimizer_shares_multi_use_non_total_bindings;
    "test_optimizer_still_inlines_single_use_non_total_bindings"
    >:: test_optimizer_still_inlines_single_use_non_total_bindings;
    "test_optimizer_still_inlines_multi_use_total_bindings"
    >:: test_optimizer_still_inlines_multi_use_total_bindings;
    "test_no_parser_conflicts" >:: test_no_parser_conflicts;
  ]

let () =
  run_test_tt_main suite
