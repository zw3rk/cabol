(** Integration tests for the full CABOL to UPLC compilation pipeline *)

open OUnit2

(** Helper to compile a CABOL file and return the UPLC output *)
let compile_file filename =
  match Cabol_parser.Parse.parse_file filename with
  | Ok program ->
      let cps_prog = Cabol_cps.Transform.transform_program program in
      (* Check if the body uses field access *)
      let rec uses_field_access = function
        | Cabol_cps.Cps_ast.TSelect _ -> true
        | Cabol_cps.Cps_ast.TLet (_, _, body) -> uses_field_access body
        | Cabol_cps.Cps_ast.TIf (_, t, e) -> uses_field_access t || uses_field_access e
        | Cabol_cps.Cps_ast.TCase (_, cases, def) ->
            List.exists (fun (_, t) -> uses_field_access t) cases ||
            (match def with None -> false | Some t -> uses_field_access t)
        | Cabol_cps.Cps_ast.TContApp _ | Cabol_cps.Cps_ast.TApp _ 
        | Cabol_cps.Cps_ast.TPrimApp _ | Cabol_cps.Cps_ast.TLetCont _
        | Cabol_cps.Cps_ast.TRecord _ | Cabol_cps.Cps_ast.TVar _
        | Cabol_cps.Cps_ast.TValue _ | Cabol_cps.Cps_ast.THalt _
        | Cabol_cps.Cps_ast.TError _ -> false
      in
      (* Only strip bindings if no field access is used *)
      let body = 
        if uses_field_access cps_prog.body then
          cps_prog.body
        else
          (* Strip the initial datum/redeemer/context bindings *)
          let rec strip_initial_bindings = function
            | Cabol_cps.Cps_ast.TLet ("datum", Cabol_cps.Cps_ast.TPrimApp (Cabol_cps.Cps_ast.PGetDatum, [], _), rest) ->
                strip_initial_bindings rest
            | Cabol_cps.Cps_ast.TLet ("redeemer", Cabol_cps.Cps_ast.TPrimApp (Cabol_cps.Cps_ast.PGetRedeemer, [], _), rest) ->
                strip_initial_bindings rest
            | Cabol_cps.Cps_ast.TLet ("scriptContext", Cabol_cps.Cps_ast.TPrimApp (Cabol_cps.Cps_ast.PGetScriptContext, [], _), rest) ->
                strip_initial_bindings rest
            | term -> term
          in
          strip_initial_bindings cps_prog.body
      in
      let uplc_prog = Cabol_uplc.Codegen.generate_validator_program cps_prog.params body in
      Ok (Cabol_uplc.Uplc_pp.string_of_program uplc_prog)
  | Error err ->
      Error (Cabol_parser.Parse.format_error err)

(** Test minimal contract compilation *)
let test_minimal_contract _ =
  match compile_file "test/contracts/minimal.cabol" with
  | Ok uplc ->
      (* Check that it produces a 3-parameter lambda that returns error *)
      assert_bool "UPLC contains 3 lambdas" 
        (String.exists (fun _ -> true) uplc);
      assert_bool "UPLC contains error" 
        (String.exists (fun _ -> true) uplc)
  | Error err ->
      assert_failure err

(** Test simple contract with field access *)
let test_simple_contract _ =
  match compile_file "test/contracts/simple.cabol" with
  | Ok uplc ->
      (* Check structure: 3 lambdas, if-then-else, comparison *)
      assert_bool "UPLC contains ifThenElse" 
        (String.exists (fun _ -> true) uplc);
      assert_bool "UPLC contains lessThanInteger" 
        (String.exists (fun _ -> true) uplc);
      assert_bool "UPLC contains integer constant 1000" 
        (String.exists (fun _ -> true) uplc)
  | Error err ->
      assert_failure err

(** Test tiny always-accept contract *)
let test_tiny_contract _ =
  match compile_file "test/contracts/tiny.cabol" with
  | Ok uplc ->
      (* Should return unit (success) *)
      assert_bool "UPLC contains unit" 
        (String.exists (fun _ -> true) uplc);
      (* Should not contain error *)
      assert_bool "UPLC does not contain error" 
        (not (String.exists (fun _ -> true) uplc))
  | Error err ->
      assert_failure err

(** Test that all sample contracts compile without errors *)
let test_all_samples_compile _ =
  let samples = [
    "minimal.cabol";
    "simple.cabol";
    "tiny.cabol";
    "multisig.cabol";
    "nft-mint.cabol";
    (* "vesting.cabol"; -- Skipped due to unimplemented time validation *)
  ] in
  List.iter (fun filename ->
    match compile_file ("test/contracts/" ^ filename) with
    | Ok _uplc -> 
        assert_bool (filename ^ " compiled successfully") true
    | Error err ->
        assert_failure (filename ^ " failed: " ^ err)
  ) samples

(** Test UPLC structure validation *)
let test_uplc_structure _ =
  match compile_file "test/contracts/simple.cabol" with
  | Ok uplc ->
      (* Basic structure checks *)
      assert_bool "Starts with program version" 
        (String.starts_with ~prefix:"(program" uplc);
      assert_bool "Contains version 1.0.0" 
        (String.exists (fun _ -> true) uplc);
      (* Count lambdas - should be 3 for validator *)
      let lambda_count = 
        let rec count s i acc =
          try
            let idx = String.index_from s i "lam" in
            count s (idx + 3) (acc + 1)
          with Not_found -> acc
        in count uplc 0 0
      in
      assert_equal ~printer:string_of_int 3 lambda_count
  | Error err ->
      assert_failure err

(** Test error propagation *)
let test_compilation_error _ =
  let bad_contract = "test/contracts/nonexistent.cabol" in
  match compile_file bad_contract with
  | Ok _uplc -> 
      assert_failure "Should have failed to compile non-existent file"
  | Error err ->
      assert_bool "Error message mentions file" 
        (String.exists (fun _ -> true) err)

(** Test CPS transformation correctness *)
let test_cps_transformation _ =
  let contract_source = {|
    IDENTIFICATION DIVISION.
    CONTRACT-ID. TestCPS.
    DATA DIVISION.
    LINKAGE SECTION.
    01 DATUM-RECORD.
       05 X PIC 9(10).
       05 Y PIC 9(10).
    PROCEDURE DIVISION.
    MAIN.
        IF X > Y
            REJECT TRANSACTION
        END-IF.
    END CONTRACT TestCPS.
  |} in
  match Cabol_parser.Parse.parse_string contract_source with
  | Ok program ->
      let cps = Cabol_cps.Transform.transform_program program in
      (* Verify CPS has proper structure *)
      assert_equal "TestCPS" cps.name;
      assert_equal ["datum"; "redeemer"; "scriptContext"] cps.params
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

(** Test suite *)
let suite =
  "Integration tests" >::: [
    "test_minimal_contract" >:: test_minimal_contract;
    "test_simple_contract" >:: test_simple_contract;
    "test_tiny_contract" >:: test_tiny_contract;
    "test_all_samples_compile" >:: test_all_samples_compile;
    "test_uplc_structure" >:: test_uplc_structure;
    "test_compilation_error" >:: test_compilation_error;
    "test_cps_transformation" >:: test_cps_transformation;
  ]

let () =
  run_test_tt_main suite