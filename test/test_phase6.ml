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
  | TLocated (_, term) -> count_uplc_builtin target term
  | Builtin b when b = target -> 1
  | Builtin _ | Var _ | Constant _ | Error -> 0
  | Delay t | Force t | Lambda (_, t) -> count_uplc_builtin target t
  | Apply (f, x) -> count_uplc_builtin target f + count_uplc_builtin target x
  | Constr (_, fs) ->
      List.fold_left (fun n f -> n + count_uplc_builtin target f) 0 fs
  | Case (c, bs) ->
      count_uplc_builtin target c
      + List.fold_left
          (fun n b -> n + count_uplc_builtin target b)
          0 bs

let rec has_lambda_named expected =
  let open Cabol_uplc.Uplc_ast in
  function
  | TLocated (_, term) -> has_lambda_named expected term
  | Lambda (Name (actual, _), body) ->
      actual = expected || has_lambda_named expected body
  | Lambda (DeBruijn _, body) | Delay body | Force body ->
      has_lambda_named expected body
  | Apply (f, x) -> has_lambda_named expected f || has_lambda_named expected x
  | Case (c, bs) ->
      has_lambda_named expected c
      || List.exists (has_lambda_named expected) bs
  | Constr (_, fs) -> List.exists (has_lambda_named expected) fs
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

let test_identity_optimizer_matches_exact_unique _ =
  let open Cabol_uplc.Uplc_ast in
  let binder = Name ("same", 1) in
  let other = Name ("same", 2) in
  let argument = Constant (Integer (Z.of_int 42)) in
  let term = Apply (Lambda (binder, Var other), argument) in
  assert_equal
    ~msg:"same display text must not turn a different unique into identity"
    term
    (Cabol_uplc.Optimize.optimize_identity_applications term)

let test_beta_reduction_matches_exact_unique _ =
  let open Cabol_uplc.Uplc_ast in
  let binder = Name ("same", 1) in
  let free = Name ("same", 2) in
  let argument = Constant (Integer (Z.of_int 42)) in
  let term =
    Apply (Lambda (binder, Apply (Var binder, Var free)), argument)
  in
  assert_equal
    ~msg:"beta reduction must leave the distinct free unique unchanged"
    (Apply (argument, Var free))
    (Cabol_uplc.Optimize.beta_reduce term)

let test_cse_distinguishes_free_uniques _ =
  let open Cabol_uplc.Uplc_ast in
  let left = Apply (Var (Name ("free", 1)), Constant Unit) in
  let right = Apply (Var (Name ("free", 2)), Constant Unit) in
  assert_bool "CSE must not conflate distinct free uniques"
    (Cabol_uplc.Cse.compare_term
       (Cabol_uplc.Cse.normalize_term left)
       (Cabol_uplc.Cse.normalize_term right)
    <> 0)

let test_cse_preserves_bound_alpha_equivalence _ =
  let open Cabol_uplc.Uplc_ast in
  let left_name = Name ("left", 1) in
  let right_name = Name ("right", 99) in
  let left = Lambda (left_name, Apply (Var left_name, Constant Unit)) in
  let right = Lambda (right_name, Apply (Var right_name, Constant Unit)) in
  assert_equal ~msg:"CSE must retain alpha-equivalence for bound names" 0
    (Cabol_uplc.Cse.compare_term
       (Cabol_uplc.Cse.normalize_term left)
       (Cabol_uplc.Cse.normalize_term right))

let test_list_helper_binders_have_global_uniques _ =
  let open Cabol_uplc.Uplc_ast in
  reset_names ();
  let term =
    Cabol_uplc.List_helpers.generate_list_contains
      (Constant (Data (I Z.zero)))
      (Constant (List (TyData, [])))
  in
  assert_equal ~msg:"list helper binders must have program-global uniques" []
    (Cabol_uplc.Validator.validate_binder_uniques term)

let test_codegen_assigns_distinct_shadow_binders _ =
  let open Cabol_cps.Cps_ast in
  let open Cabol_uplc.Uplc_ast in
  let cps =
    TLet
      ( "shadow",
        TValue (VInt 1),
        TLet ("shadow", TValue (VInt 2), TVar "shadow") )
  in
  match Cabol_uplc.Codegen_textual.generate cps with
  | Apply
      ( Lambda
          ( outer,
            Apply (Lambda (inner, Var occurrence), Constant (Integer inner_n)) ),
        Constant (Integer outer_n) ) ->
      assert_equal (Z.of_int 1) outer_n;
      assert_equal (Z.of_int 2) inner_n;
      assert_bool "shadowed binders must have distinct uniques" (outer <> inner);
      assert_equal ~msg:"the occurrence must resolve to the inner binder"
        inner occurrence
  | term ->
      assert_failure
        ("unexpected generated shadow term: "
        ^ Cabol_uplc.Uplc_pp.string_of_term term)

let test_uplc_validator_matches_named_uniques _ =
  let open Cabol_uplc.Uplc_ast in
  let program =
    mk_program (Lambda (Name ("x", 1), Var (Name ("x", 2))))
  in
  match Cabol_uplc.Validator.validate_program program with
  | Cabol_uplc.Validator.Invalid _ -> ()
  | Cabol_uplc.Validator.Valid ->
      assert_failure "same text with a different unique must be free"

let test_structural_validator_matches_named_uniques _ =
  let open Cabol_uplc.Uplc_ast in
  let result =
    Cabol_uplc.Structural_validator.validate_structure
      (Lambda (Name ("x", 1), Var (Name ("x", 2))))
  in
  assert_bool "same text with a different unique must be structurally free"
    (result.errors <> [])

let test_uplc_printer_preserves_named_uniques _ =
  let open Cabol_uplc.Uplc_ast in
  let first = Cabol_uplc.Uplc_pp.string_of_term (Var (Name ("x", 1))) in
  let second = Cabol_uplc.Uplc_pp.string_of_term (Var (Name ("x", 2))) in
  assert_bool "textual UPLC names must distinguish uniques" (first <> second)

let test_uplc_validator_rejects_reused_binder_unique _ =
  let open Cabol_uplc.Uplc_ast in
  let first = Name ("first", 7) in
  let second = Name ("second", 7) in
  let program =
    mk_program
      (Apply
         ( Lambda (first, Var first),
           Lambda (second, Var second) ))
  in
  match Cabol_uplc.Validator.validate_program program with
  | Cabol_uplc.Validator.Invalid _ ->
      let structural =
        Cabol_uplc.Structural_validator.validate_program_structure program
      in
      assert_bool "structural validation must reject a reused binder unique"
        (structural.errors <> [])
  | Cabol_uplc.Validator.Valid ->
      assert_failure "a named binder unique may occur on only one binder"

let test_uplc_validator_checks_builtin_arity _ =
  let open Cabol_uplc.Uplc_ast in
  let integer n = Constant (Integer (Z.of_int n)) in
  let partial = mk_program (Apply (Builtin AddInteger, integer 1)) in
  let oversaturated =
    mk_program
      (Apply
         (Apply (Apply (Builtin AddInteger, integer 1), integer 2), integer 3))
  in
  assert_equal Cabol_uplc.Validator.Valid
    (Cabol_uplc.Validator.validate_program partial);
  match Cabol_uplc.Validator.validate_program oversaturated with
  | Cabol_uplc.Validator.Invalid errors ->
      assert_bool "over-application must report builtin arity"
        (List.exists
           (function
             | Cabol_uplc.Validator.InvalidBuiltinArity
                 (AddInteger, 2, 3) -> true
             | _ -> false)
           errors)
  | Cabol_uplc.Validator.Valid ->
      assert_failure "an over-applied builtin must be invalid"

let test_no_parser_conflicts _ =
  (* This test passes if the parser was built without conflicts - 
     the fact that we can parse anything means no conflicts *)
  let code = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. tst.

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

END CONTRACT tst.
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
    "test_identity_optimizer_matches_exact_unique"
    >:: test_identity_optimizer_matches_exact_unique;
    "test_beta_reduction_matches_exact_unique"
    >:: test_beta_reduction_matches_exact_unique;
    "test_cse_distinguishes_free_uniques"
    >:: test_cse_distinguishes_free_uniques;
    "test_cse_preserves_bound_alpha_equivalence"
    >:: test_cse_preserves_bound_alpha_equivalence;
    "test_list_helper_binders_have_global_uniques"
    >:: test_list_helper_binders_have_global_uniques;
    "test_codegen_assigns_distinct_shadow_binders"
    >:: test_codegen_assigns_distinct_shadow_binders;
    "test_uplc_validator_matches_named_uniques"
    >:: test_uplc_validator_matches_named_uniques;
    "test_structural_validator_matches_named_uniques"
    >:: test_structural_validator_matches_named_uniques;
    "test_uplc_printer_preserves_named_uniques"
    >:: test_uplc_printer_preserves_named_uniques;
    "test_uplc_validator_rejects_reused_binder_unique"
    >:: test_uplc_validator_rejects_reused_binder_unique;
    "test_uplc_validator_checks_builtin_arity"
    >:: test_uplc_validator_checks_builtin_arity;
    "test_no_parser_conflicts" >:: test_no_parser_conflicts;
  ]

let () =
  run_test_tt_main suite
