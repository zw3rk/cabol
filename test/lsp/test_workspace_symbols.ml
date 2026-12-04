let () = ignore Lsp_test_helper.ready
(** Regression test: workspace symbol search walks .cabol files
    under the workspace root and returns matching symbols. *)

open OUnit2

let root = Sys.getcwd ()

let query q =
  Cabol_lsp.Lsp_workspace.workspace_symbols ~root:(Some root) ~limit:64 q

let workspace_has_cabol_files _ =
  let files = Cabol_lsp.Lsp_workspace.find_cabol_files root in
  assert_bool
    (Printf.sprintf "expected many .cabol files under %s, got %d"
       root (List.length files))
    (List.length files > 20)

let find_fortuna _ =
  let syms = query "FORTUNA" in
  assert_bool "FORTUNA query should match at least the contract name"
    (List.length syms > 0)

let no_such_name _ =
  let syms = query "no-such-name-anywhere-in-corpus-XYZ" in
  assert_equal ~printer:string_of_int 0 (List.length syms)

let empty_query_returns_some _ =
  let syms = query "" in
  assert_bool "empty query should return at least one symbol"
    (List.length syms > 0)

let suite =
  "lsp_workspace" >::: [
    "workspace contains .cabol files" >:: workspace_has_cabol_files;
    "FORTUNA query matches the example contract" >:: find_fortuna;
    "no-such-name returns empty" >:: no_such_name;
    "empty query returns all symbols (capped at limit)"
    >:: empty_query_returns_some;
  ]

let () = run_test_tt_main suite