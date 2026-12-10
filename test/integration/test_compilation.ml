(** Integration tests for the full CABOL to UPLC compilation pipeline *)

open OUnit2

(** Helper to compile a CABOL file and return the UPLC output *)
let compile_file filename =
  match Cabol_parser.Parse.parse_file filename with
  | Ok program ->
      let cps_prog = Cabol_cps.Transform.transform_program program in
      (* Check if the body uses field access *)
      let rec _uses_field_access = function
        | Cabol_cps.Cps_ast.TLocated (_, term) -> _uses_field_access term
        | Cabol_cps.Cps_ast.TSelect _ -> true
        | Cabol_cps.Cps_ast.TLet (_, _, body) -> _uses_field_access body
        | Cabol_cps.Cps_ast.TIf (_, t, e) -> _uses_field_access t || _uses_field_access e
        | Cabol_cps.Cps_ast.TConstr (_, fields) ->
            List.exists _uses_field_access fields
        | Cabol_cps.Cps_ast.TCase (s, branches) ->
            _uses_field_access s
            || List.exists _uses_field_access branches
        | Cabol_cps.Cps_ast.TContApp _ | Cabol_cps.Cps_ast.TApp _
        | Cabol_cps.Cps_ast.TPrimApp _ | Cabol_cps.Cps_ast.TLetCont _
        | Cabol_cps.Cps_ast.TVar _
        | Cabol_cps.Cps_ast.TValue _ | Cabol_cps.Cps_ast.THalt _ | Cabol_cps.Cps_ast.TError _ -> false
      in
      
      (* Generate the validator based on whether field access is used *)
      let field_info = Cabol_cps.Field_analysis.analyze_program program cps_prog in
      let uplc_prog = 
        Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info 
          field_info cps_prog.params cps_prog.body
      in
      Ok (Cabol_uplc.Uplc_pp.string_of_program uplc_prog)
  | Error err ->
      Error (Cabol_parser.Parse.format_error err)

(** Test that contracts compile without errors *)
let test_compile_contract name _ =
  let filename = Printf.sprintf "../contracts/%s.cabol" name in
  match compile_file filename with
  | Ok uplc ->
      assert_bool 
        (Printf.sprintf "Contract %s produced empty UPLC" name)
        (String.length uplc > 0);
      (* Basic validation that it looks like UPLC *)
      assert_bool
        (Printf.sprintf "Contract %s doesn't look like UPLC" name)
        (String.contains uplc '(' || String.contains uplc '[')
  | Error msg ->
      assert_failure (Printf.sprintf "Failed to compile %s: %s" name msg)

(** Create test suite *)
let suite =
  "CABOL Compilation Tests" >::: [
    "compile always_accept" >:: test_compile_contract "always_accept";
    "compile arithmetic_proper" >:: test_compile_contract "arithmetic_proper";
    "compile loop_test" >:: test_compile_contract "loop_test";
    "compile minimal" >:: test_compile_contract "minimal";
    "compile optimize_test" >:: test_compile_contract "optimize_test";
    "compile simple" >:: test_compile_contract "simple";
    "compile source_vars" >:: test_compile_contract "source_vars";
    "compile tiny" >:: test_compile_contract "tiny";
    (* Contracts without UPLC output yet - will generate these next *)
    "compile arithmetic_check" >:: test_compile_contract "arithmetic_check";
    "compile array_test" >:: test_compile_contract "array_test";
    "compile many_vars" >:: test_compile_contract "many_vars";
    "compile multisig" >:: test_compile_contract "multisig";
    "compile multisig_simple" >:: test_compile_contract "multisig_simple";
    "compile name_clash_test" >:: test_compile_contract "name_clash_test";
    "compile nft-mint" >:: test_compile_contract "nft-mint";
    "compile simple_array" >:: test_compile_contract "simple_array";
    "compile simple_loop" >:: test_compile_contract "simple_loop";
    "compile test_goto_def" >:: test_compile_contract "test_goto_def";
    "compile time_validation_test" >:: test_compile_contract "time_validation_test";
    "compile selected_reference_input_tag_filter_test" >::
      test_compile_contract "selected_reference_input_tag_filter_test";
    "compile selected_reference_input_compare_filter_test" >::
      test_compile_contract "selected_reference_input_compare_filter_test";
    "compile vesting" >:: test_compile_contract "vesting";
  ]

let () = run_test_tt_main suite
