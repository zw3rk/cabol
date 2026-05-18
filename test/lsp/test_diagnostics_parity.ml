let () = ignore Lsp_test_helper.ready
(** Regression test: [analyze_document] runs the full validator
    chain and surfaces the same diagnostic classes that
    [cabol compile] would. *)

open OUnit2

let diags path =
  let content = In_channel.with_open_text path In_channel.input_all in
  let _, diagnostics =
    Cabol_lsp.Diagnostics.analyze_document ~filename:path content
  in
  diagnostics

let assert_count ~msg expected diagnostics =
  assert_equal ~printer:string_of_int ~msg expected (List.length diagnostics)

let well_formed_clean _ =
  (* arithmetic_proper has no errors and no warnings the validator chain
     surfaces. *)
  assert_count ~msg:"arithmetic_proper" 0
    (diags "test/contracts/arithmetic_proper.cabol");
  assert_count ~msg:"fortuna" 0
    (diags "examples/aiken/fortuna.cabol")

let cps_error_surfaced _ =
  (* stake_validator trips the INSPECT TALLYING guard with a clear
     CPS diagnostic — the validator chain must produce at least one
     diagnostic mentioning the failing identifier. *)
  let ds = diags "examples/plutarch/stake_validator.cabol" in
  assert_bool "stake_validator should produce diagnostics"
    (List.length ds > 0);
  let messages = List.map (fun (d : Lsp.Types.Diagnostic.t) -> d.message) ds in
  let joined = String.concat " | " messages in
  assert_bool ("expected INPUT-REF mention in messages, got: " ^ joined)
    (try
       let _ = Str.search_forward (Str.regexp_string "INPUT-REF") joined 0 in
       true
     with Not_found -> false)

let suite =
  "lsp_diagnostics_parity" >::: [
    "well-formed contracts produce zero diagnostics" >:: well_formed_clean;
    "INSPECT TALLYING guard surfaces a CPS diagnostic" >:: cps_error_surfaced;
  ]

let () = run_test_tt_main suite