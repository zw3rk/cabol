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

let cir_fallback_surfaced _ =
  (* Fixture under test/lsp/fixtures/ trips the Cardano-IR lowering
     refusal (INSPECT FOR ALL on a non-FIELD-INDEX'd OCCURS-leaf).
     The validator chain must surface a located [CBL-CIR-FALLBACK]
     diagnostic for it. *)
  let ds = diags "test/lsp/fixtures/inspect_all_occurs_leaf.cabol" in
  assert_bool "occurs-leaf fixture should produce diagnostics"
    (List.length ds > 0);
  assert_bool "occurs-leaf fixture should produce a CBL-CIR-FALLBACK diagnostic"
    (List.exists
       (fun (d : Lsp.Types.Diagnostic.t) ->
         d.code = Some (`String "CBL-CIR-FALLBACK"))
       ds)

let cir_table_refusal_ranged _ =
  (* The unsubscripted table-field reference refuses on the Cardano-IR
     route with a located [CBL-CIR-FALLBACK] whose range covers the
     reference itself (1-based line 21, column 10 in the fixture →
     0-based line 20, character 10), matching the CLI location. *)
  let ds = diags "test/lsp/fixtures/cbl62_unindexed_table.cabol" in
  assert_count ~msg:"cbl62 fixture diagnostics" 1 ds;
  let d = List.hd ds in
  let diag = (d : Lsp.Types.Diagnostic.t) in
  assert_equal ~msg:"cbl62 diagnostic code"
    (Some (`String "CBL-CIR-FALLBACK")) diag.code;
  let needle = "CBL-CIR-FALLBACK: non-integer operand" in
  assert_bool ("expected CBL-62 mention in message, got: " ^ diag.message)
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
    "INSPECT TALLYING guard surfaces a CIR fallback diagnostic" >:: cir_fallback_surfaced;
    "CIR table-field refusal is a ranged diagnostic" >:: cir_table_refusal_ranged;
  ]

let () = run_test_tt_main suite