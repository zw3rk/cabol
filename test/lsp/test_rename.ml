let () = ignore Lsp_test_helper.ready
(** Regression test for [Lsp_rename.workspace_edit]: word-boundary
    scan must find exactly N edits for known fixtures. *)

open OUnit2
open Lsp.Types

let mk_uri name = DocumentUri.t_of_yojson (`String ("file:///" ^ name))

let count_edits = function
  | None -> 0
  | Some (e : WorkspaceEdit.t) ->
    match e.changes with
    | Some changes ->
      List.fold_left (fun acc (_, edits) -> acc + List.length edits) 0 changes
    | None -> 0

let case ~name ~text ~old_name ~new_name ~expected ctx =
  let _ = ctx in
  let uri = mk_uri name in
  let edit =
    Cabol_lsp.Lsp_rename.workspace_edit ~uri ~text ~old_name ~new_name
  in
  assert_equal ~printer:string_of_int ~msg:name expected (count_edits edit)

let suite =
  "lsp_rename" >::: [
    "single occurrence"
    >:: case ~name:"single" ~text:"MOVE FOO TO BAR.\n"
        ~old_name:"FOO" ~new_name:"BAZ" ~expected:1;

    "multiple occurrences"
    >:: case ~name:"multi"
        ~text:"MOVE WS-COUNT TO X.\n\
               IF WS-COUNT > 0 THEN ADD 1 TO WS-COUNT END-IF.\n"
        ~old_name:"WS-COUNT" ~new_name:"TOTAL" ~expected:3;

    (* WS-COUNT-2 must NOT match WS-COUNT — the word-boundary
       check ([is_ident_char]) treats '-' as part of an
       identifier. *)
    "word boundary respected"
    >:: case ~name:"boundary"
        ~text:"MOVE WS-COUNT TO X.\nMOVE WS-COUNT-2 TO Y.\n"
        ~old_name:"WS-COUNT" ~new_name:"TOTAL" ~expected:1;

    "no matches"
    >:: case ~name:"none" ~text:"ACCEPT.\nGOBACK.\n"
        ~old_name:"MISSING" ~new_name:"X" ~expected:0;
  ]

let () = run_test_tt_main suite