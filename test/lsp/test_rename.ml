(** Smoke test for [Lsp_rename.workspace_edit]. *)

open Lsp.Types

let () =
  let test name text old_n new_n expected_edits =
    let uri = DocumentUri.t_of_yojson (`String ("file:///" ^ name)) in
    let edit_opt =
      Cabol_lsp.Lsp_rename.workspace_edit
        ~uri ~text ~old_name:old_n ~new_name:new_n
    in
    match edit_opt with
    | None ->
      Printf.printf "%s: no edits (expected %d)\n" name expected_edits
    | Some edit ->
      let n =
        match edit.changes with
        | Some changes ->
          List.fold_left (fun acc (_, es) -> acc + List.length es) 0 changes
        | None -> 0
      in
      Printf.printf "%s: %d edits (expected %d)%s\n"
        name n expected_edits
        (if n = expected_edits then "" else "  ✗")
  in
  (* Simple case: one occurrence. *)
  test "single" "MOVE FOO TO BAR.\n" "FOO" "BAZ" 1;
  (* Multiple occurrences. *)
  test "multi"
    "MOVE WS-COUNT TO X.\nIF WS-COUNT > 0 THEN ADD 1 TO WS-COUNT END-IF.\n"
    "WS-COUNT" "TOTAL" 3;
  (* Word boundaries — WS-COUNT-2 must NOT match WS-COUNT. *)
  test "boundary"
    "MOVE WS-COUNT TO X.\nMOVE WS-COUNT-2 TO Y.\n"
    "WS-COUNT" "TOTAL" 1;
  (* No matches. *)
  test "none" "ACCEPT.\nGOBACK.\n" "MISSING" "X" 0
