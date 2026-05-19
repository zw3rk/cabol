let () = ignore Lsp_test_helper.ready
(** Regression test: [Compile_helper.compile_to_uplc] returns Ok
    with non-empty UPLC + sourcemap for valid contracts, and the
    correct Error variant for known failure modes. *)

open OUnit2

let compile path =
  let content = In_channel.with_open_text path In_channel.input_all in
  Cabol_lsp.Compile_helper.compile_to_uplc ~filename:path content

let well_formed_compiles _ =
  match compile "test/contracts/arithmetic_proper.cabol" with
  | Ok { uplc; sourcemap } ->
    assert_bool "uplc non-empty" (String.length uplc > 0);
    assert_bool "sourcemap non-empty" (String.length sourcemap > 0);
    (* Pretty output should be multi-line. *)
    let lines = String.split_on_char '\n' uplc |> List.length in
    assert_bool
      (Printf.sprintf "pretty UPLC expected multi-line; got %d lines" lines)
      (lines > 1)
  | Error _ -> assert_failure "expected Ok"

let fortuna_compiles _ =
  match compile "examples/aiken/fortuna.cabol" with
  | Ok _ -> ()
  | Error _ -> assert_failure "fortuna should compile"

let inspect_all_occurs_leaf_cps_error _ =
  (* This fixture deliberately uses INSPECT TALLYING ... FOR ALL on
     a non-FIELD-INDEX'd OCCURS-leaf (INPUT-REF), which the CPS
     transform guards against. The error mentions the offending
     identifier so the LSP surface stays actionable. *)
  match compile "test/lsp/fixtures/inspect_all_occurs_leaf.cabol" with
  | Ok _ -> assert_failure "occurs-leaf INSPECT should fail with CPS error"
  | Error (Cabol_lsp.Compile_helper.Cps_error msg) ->
    assert_bool ("expected INPUT-REF mention, got: " ^ msg)
      (try
         let _ = Str.search_forward (Str.regexp_string "INPUT-REF") msg 0 in
         true
       with Not_found -> false)
  | Error _ -> assert_failure "expected Cps_error variant"

let suite =
  "lsp_compile_helper" >::: [
    "well-formed contract compiles to non-empty UPLC+sourcemap"
    >:: well_formed_compiles;
    "fortuna compiles cleanly" >:: fortuna_compiles;
    "INSPECT FOR ALL on OCCURS-leaf surfaces a CPS error"
    >:: inspect_all_occurs_leaf_cps_error;
  ]

let () = run_test_tt_main suite