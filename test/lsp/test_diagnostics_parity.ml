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
  (* Fixture under test/lsp/fixtures/ deliberately trips the INSPECT
     TALLYING guard (INSPECT FOR ALL on a non-FIELD-INDEX'd OCCURS-
     leaf). The validator chain must produce at least one diagnostic
     mentioning the failing identifier. *)
  let ds = diags "test/lsp/fixtures/inspect_all_occurs_leaf.cabol" in
  assert_bool "occurs-leaf fixture should produce diagnostics"
    (List.length ds > 0);
  let messages = List.map (fun (d : Lsp.Types.Diagnostic.t) -> d.message) ds in
  let joined = String.concat " | " messages in
  assert_bool ("expected INPUT-REF mention in messages, got: " ^ joined)
    (try
       let _ = Str.search_forward (Str.regexp_string "INPUT-REF") joined 0 in
       true
     with Not_found -> false)

let cbl62_table_refusal_ranged _ =
  (* CBL-62: the unsubscripted table-field reference refuses with the
     same text as the CLI and a range covering the reference itself
     (1-based line 21, `X` at column 10 in the fixture → 0-based
     line 20, character 10). This is a correction of a wrong pin, not
     a weakening (the user decision says "located"). *)
  let ds = diags "test/lsp/fixtures/cbl62_unindexed_table.cabol" in
  assert_count ~msg:"cbl62 fixture diagnostics" 1 ds;
  let d = List.hd ds in
  let diag = (d : Lsp.Types.Diagnostic.t) in
  assert_equal ~msg:"cbl62 diagnostic code" (Some (`String "CBL-62")) diag.code;
  (* Wave P0: the code lives in the structured [code] field (above);
     the message no longer double-prefixes "[CBL-62] ". *)
  let needle = "X is a table field (G OCCURS 3)" in
  assert_bool ("expected CBL-62 text in message, got: " ^ diag.message)
    (try
       let _ = Str.search_forward (Str.regexp_string needle) diag.message 0 in
       true
     with Not_found -> false);
  assert_equal ~msg:"cbl62 range start line" 20 diag.range.start.line;
  assert_equal ~msg:"cbl62 range start character" 10
    diag.range.start.character

let suite =
  "lsp_diagnostics_parity" >::: [
    "well-formed contracts produce zero diagnostics" >:: well_formed_clean;
    "INSPECT TALLYING guard surfaces a CPS diagnostic" >:: cps_error_surfaced;
    "CBL-62 refusal is a ranged diagnostic" >:: cbl62_table_refusal_ranged;
  ]

let () = run_test_tt_main suite