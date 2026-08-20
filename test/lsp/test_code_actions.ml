let () = ignore Lsp_test_helper.ready
(** Regression test: [Lsp_code_actions.actions_for_document]
    returns the expected quick fixes for known inputs. *)

open OUnit2
open Lsp.Types

let mk_uri name = DocumentUri.t_of_yojson (`String ("file:///" ^ name))

let dummy_range =
  Range.create
    ~start:(Position.create ~line:0 ~character:0)
    ~end_:(Position.create ~line:0 ~character:0)

let action_titles actions =
  List.filter_map (function
    | `CodeAction (ca : CodeAction.t) -> Some ca.title
    | `Command _ -> None
  ) actions

let well_formed_no_actions _ =
  let text =
    "       IDENTIFICATION DIVISION.\n\
    \       CONTRACT-ID. FOO.\n\
    \       ENVIRONMENT DIVISION.\n\
    \       CONFIGURATION SECTION.\n\
    \       COMPILER-TARGET. CARDANO-UPLC-V3.\n\
    \       DATA DIVISION.\n\
    \       WORKING-STORAGE SECTION.\n\
    \       LINKAGE SECTION.\n\
    \       01 SCRIPT-CONTEXT.\n\
    \       05 D-TRANSACTION.\n\
    \          10 FILLER PIC X(1).\n\
    \       05 FILLER PIC X(1).\n\
    \       PROCEDURE DIVISION.\n\
    \       MAIN.\n\
    \           ACCEPT.\n\n\
    \       END CONTRACT FOO.\n"
  in
  match Cabol_parser.Parse.parse_string ~filename:"ok.cabol" text with
  | Error _ -> assert_failure "parse should succeed"
  | Ok prog ->
    let result =
      Cabol_lsp.Lsp_code_actions.actions_for_document
        ~uri:(mk_uri "ok.cabol") ~text ~range:dummy_range ~diagnostics:[]
        (Some prog)
    in
    assert_equal ~printer:(function None -> "None" | Some xs -> string_of_int (List.length xs))
      None result

let end_contract_mismatch_fix _ =
  let text =
    "       IDENTIFICATION DIVISION.\n\
    \       CONTRACT-ID. FOO.\n\
    \       ENVIRONMENT DIVISION.\n\
    \       CONFIGURATION SECTION.\n\
    \       COMPILER-TARGET. CARDANO-UPLC-V3.\n\
    \       DATA DIVISION.\n\
    \       WORKING-STORAGE SECTION.\n\
    \       LINKAGE SECTION.\n\
    \       01 SCRIPT-CONTEXT.\n\
    \       05 D-TRANSACTION.\n\
    \          10 FILLER PIC X(1).\n\
    \       05 FILLER PIC X(1).\n\
    \       PROCEDURE DIVISION.\n\
    \       MAIN.\n\
    \           ACCEPT.\n\n\
    \       END CONTRACT BAR.\n"
  in
  match Cabol_parser.Parse.parse_string ~filename:"mismatch.cabol" text with
  | Error _ -> assert_failure "parse should succeed"
  | Ok prog ->
    let result =
      Cabol_lsp.Lsp_code_actions.actions_for_document
        ~uri:(mk_uri "mismatch.cabol") ~text ~range:dummy_range
        ~diagnostics:[] (Some prog)
    in
    let titles = match result with
      | None -> []
      | Some actions -> action_titles actions
    in
    assert_equal ~printer:string_of_int ~msg:"1 action expected"
      1 (List.length titles);
    assert_bool ("title should mention 'FOO', got: " ^ String.concat "|" titles)
      (List.exists (fun t ->
         try let _ = Str.search_forward (Str.regexp_string "'FOO'") t 0 in true
         with Not_found -> false)
       titles)

let scope_terminator_fixes _ =
  let canned : Diagnostic.t =
    Diagnostic.create
      ~range:dummy_range
      ~severity:DiagnosticSeverity.Error
      ~source:"cabol"
      ~message:"Unexpected end of input\n\n\
        Possible issues:\n\
       \  - Incomplete statement\n\
       \  - Missing END-IF, END-EVALUATE, or END-PERFORM\n\
       \  - Missing END CONTRACT statement"
      ()
  in
  let result =
    Cabol_lsp.Lsp_code_actions.actions_for_document
      ~uri:(mk_uri "broken.cabol")
      ~text:"       PROCEDURE DIVISION.\n       MAIN.\n           IF X = 1\n\n       END CONTRACT FOO.\n"
      ~range:dummy_range
      ~diagnostics:[canned]
      None
  in
  let titles = match result with
    | None -> []
    | Some actions -> action_titles actions
  in
  assert_equal ~printer:string_of_int ~msg:"3 scope-terminator quick fixes"
    3 (List.length titles);
  List.iter (fun expected ->
    assert_bool ("expected title containing: " ^ expected)
      (List.exists (fun t ->
         try let _ = Str.search_forward (Str.regexp_string expected) t 0 in true
         with Not_found -> false)
       titles)
  ) ["END-IF"; "END-EVALUATE"; "END-PERFORM"]

let suite =
  "lsp_code_actions" >::: [
    "well-formed contract yields no actions" >:: well_formed_no_actions;
    "END-CONTRACT name mismatch surfaces a single fix"
    >:: end_contract_mismatch_fix;
    "Missing END-* diagnostic surfaces three scope-terminator fixes"
    >:: scope_terminator_fixes;
  ]

let () = run_test_tt_main suite
