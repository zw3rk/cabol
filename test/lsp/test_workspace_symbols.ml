(** Smoke test: workspace symbol provider walks .cabol files
    under a given root and surfaces matching names. *)

let () =
  let root = Sys.getcwd () in
  Printf.printf "Workspace root: %s\n" root;
  let files = Cabol_lsp.Lsp_workspace.find_cabol_files root in
  Printf.printf "Found %d .cabol files\n" (List.length files);

  let test query =
    let syms =
      Cabol_lsp.Lsp_workspace.workspace_symbols
        ~root:(Some root) ~limit:5 query
    in
    Printf.printf "query=%-15s → %d match(es)\n"
      (Printf.sprintf "%S" query) (List.length syms);
    List.iter (fun (s : Lsp.Types.SymbolInformation.t) ->
      let path = Lsp.Types.DocumentUri.to_path s.location.uri in
      let base = Filename.basename path in
      Printf.printf "  %s   (%s:%d)\n" s.name base
        (s.location.range.start.line + 1)
    ) syms
  in
  test "MAIN";
  test "FORTUNA";
  test "PRICE";
  test "no-such-name-anywhere"
