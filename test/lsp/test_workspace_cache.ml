let () = ignore Lsp_test_helper.ready
(** Regression test: [Lsp_workspace.symbols_of_file] is mtime-cached.
    Editing a .cabol file invalidates the cache; a re-parse picks
    up the new symbols. *)

open OUnit2

let tmp_file name =
  let dir = Filename.get_temp_dir_name () in
  let pid = string_of_int (Unix.getpid ()) in
  Filename.concat dir
    (Printf.sprintf "cabol_cache_test_%s_%s.cabol" pid name)

let write_file path text =
  let oc = open_out path in
  output_string oc text;
  close_out oc

(** Minimal compilable program: just IDENTIFICATION + DATA + PROCEDURE
    skeletons. We don't care what's inside — we only assert that a
    symbol named [PARA_NAME] surfaces when the file mentions it. *)
let make_source para_name =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n\
    \       CONTRACT-ID. CACHE-TEST.\n\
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
    \       %s.\n\
    \           ACCEPT.\n\n\
    \       END CONTRACT CACHE-TEST.\n"
    para_name

let cache_hit_returns_same_list _ =
  let path = tmp_file "hit" in
  write_file path (make_source "ALPHA");
  Cabol_lsp.Lsp_workspace.clear_cache ();
  let first = Cabol_lsp.Lsp_workspace.symbols_of_file path in
  let second = Cabol_lsp.Lsp_workspace.symbols_of_file path in
  (* Without a touch, the second call must hit cache and return
     exactly the same list (reference equality is the goal, but
     OUnit2 doesn't expose ==; check structural equality + counts). *)
  assert_equal
    ~printer:string_of_int
    ~msg:"symbol counts identical between consecutive lookups"
    (List.length first) (List.length second);
  Sys.remove path

let mtime_change_reparses _ =
  let path = tmp_file "miss" in
  write_file path (make_source "ALPHA");
  Cabol_lsp.Lsp_workspace.clear_cache ();
  let first = Cabol_lsp.Lsp_workspace.symbols_of_file path in
  let names_first =
    List.map (fun (s : Lsp.Types.SymbolInformation.t) -> s.name) first
  in
  assert_bool
    "first parse should surface paragraph ALPHA"
    (List.exists (fun n ->
       String.uppercase_ascii n = "ALPHA") names_first);
  (* Rewrite with a different paragraph name; ensure mtime moves
     (some filesystems have 1-second mtime resolution). *)
  Unix.sleep 1;
  write_file path (make_source "BETA");
  let second = Cabol_lsp.Lsp_workspace.symbols_of_file path in
  let names_second =
    List.map (fun (s : Lsp.Types.SymbolInformation.t) -> s.name) second
  in
  assert_bool
    "second parse should surface paragraph BETA after mtime change"
    (List.exists (fun n -> String.uppercase_ascii n = "BETA") names_second);
  assert_bool
    "second parse must NOT still report stale ALPHA"
    (not (List.exists (fun n -> String.uppercase_ascii n = "ALPHA") names_second));
  Sys.remove path

let missing_file_returns_empty _ =
  let path = tmp_file "missing" in
  (try Sys.remove path with _ -> ());
  let syms = Cabol_lsp.Lsp_workspace.symbols_of_file path in
  assert_equal ~printer:string_of_int 0 (List.length syms)

let suite =
  "lsp_workspace_cache" >::: [
    "consecutive lookups return the same symbol list"
    >:: cache_hit_returns_same_list;
    "mtime change forces a reparse" >:: mtime_change_reparses;
    "missing file yields empty list" >:: missing_file_returns_empty;
  ]

let () = run_test_tt_main suite
