let () = ignore Lsp_test_helper.ready
(** Regression test: [Compile_helper.compile_to_uplc] returns Ok
    with non-empty UPLC + sourcemap for valid contracts, and the
    correct Error variant for known failure modes. *)

open OUnit2

let compile path =
  let content = In_channel.with_open_text path In_channel.input_all in
  Cabol_lsp.Compile_helper.compile_to_uplc ~filename:path content

let compile_midnight_source ~filename source =
  Cabol_lsp.Compile_helper.compile_to_midnight ~filename source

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

let midnight_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. LSP-MIDNIGHT-PREVIEW.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 COUNTER PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE 1 TO COUNTER WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT LSP-MIDNIGHT-PREVIEW.
|}

let midnight_rejected_by_uplc_preview _ =
  match
    Cabol_lsp.Compile_helper.compile_to_uplc
      ~filename:"lsp_midnight_preview.cabol" midnight_source
  with
  | Error (Cabol_lsp.Compile_helper.Target_error msg) ->
    assert_bool ("expected compileToMidnight hint, got: " ^ msg)
      (try
         ignore
           (Str.search_forward (Str.regexp_string "compileToMidnight") msg 0);
         true
       with Not_found -> false)
  | Ok _ -> assert_failure "MIDNIGHT-ZKIR-V1 should not compile via UPLC preview"
  | Error _ -> assert_failure "expected Target_error variant"

let midnight_preview_compiles _ =
  match
    compile_midnight_source ~filename:"lsp_midnight_preview.cabol"
      midnight_source
  with
  | Ok { compact; midnight_ir; diagnostics; diagnostics_json } ->
    assert_equal [] diagnostics;
    assert_bool "compact non-empty" (String.length compact > 0);
    assert_bool "midnight IR non-empty" (String.length midnight_ir > 0);
    assert_bool "diagnostics JSON non-empty" (String.length diagnostics_json > 0);
    assert_bool "compact contains disclosed ledger write"
      (try
         ignore
           (Str.search_forward
              (Str.regexp_string "counter = disclose(1);")
              compact 0);
         true
       with Not_found -> false);
    assert_bool "IR names contract"
      (try
         ignore
           (Str.search_forward
              (Str.regexp_string "LSP-MIDNIGHT-PREVIEW")
              midnight_ir 0);
         true
       with Not_found -> false)
  | Error _ -> assert_failure "expected Midnight preview Ok"

let cardano_rejected_by_midnight_preview _ =
  let source =
    In_channel.with_open_text "test/contracts/arithmetic_proper.cabol"
      In_channel.input_all
  in
  match
    compile_midnight_source ~filename:"arithmetic_proper.cabol" source
  with
  | Error (Cabol_lsp.Compile_helper.Target_error msg) ->
    assert_bool ("expected compileToUplc hint, got: " ^ msg)
      (try
         ignore (Str.search_forward (Str.regexp_string "compileToUplc") msg 0);
         true
       with Not_found -> false)
  | Ok _ -> assert_failure "CARDANO-UPLC-V3 should not compile via Midnight preview"
  | Error _ -> assert_failure "expected Target_error variant"

let suite =
  "lsp_compile_helper" >::: [
    "well-formed contract compiles to non-empty UPLC+sourcemap"
    >:: well_formed_compiles;
    "fortuna compiles cleanly" >:: fortuna_compiles;
    "INSPECT FOR ALL on OCCURS-leaf surfaces a CPS error"
    >:: inspect_all_occurs_leaf_cps_error;
    "Midnight target is rejected by UPLC preview"
    >:: midnight_rejected_by_uplc_preview;
    "Midnight preview returns Compact and IR"
    >:: midnight_preview_compiles;
    "Cardano target is rejected by Midnight preview"
    >:: cardano_rejected_by_midnight_preview;
  ]

let () = run_test_tt_main suite
