(** Integration tests for the full CABOL to UPLC compilation pipeline *)

(* Tests disabled temporarily - uncomment when ounit2 is available *)
(*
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
        | Cabol_cps.Cps_ast.TConst _ -> false
      in
      
      (* Generate the validator based on whether field access is used *)
      let uplc_prog = 
        if uses_field_access cps_prog.body then
          Cabol_uplc.Codegen.generate_validator_program cps_prog.params cps_prog.body
        else
          Cabol_uplc.Codegen.generate_simple_program cps_prog.params cps_prog.body
      in
      Ok (Cabol_uplc.Uplc_pp.string_of_program uplc_prog)
  | Error err ->
      Error (Cabol_parser.Parse.format_error err)

(** Test that contracts compile without errors *)
let test_compile_contract name () =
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
    "compile hello_world" >:: test_compile_contract "hello_world";
    "compile simple_validator" >:: test_compile_contract "simple_validator";
    (* Add more contract tests here as they are created *)
  ]

let () = run_test_tt_main suite
*)