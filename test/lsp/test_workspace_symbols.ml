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

(* R2: workspace CABOL symbol ranges are UTF-16 code units. An
   astral character (2 UTF-16 units, 4 UTF-8 bytes) earlier on the
   symbol's line must shift its column by 2, not by 4. *)
let workspace_symbol_utf16 _ =
  let tmpdir =
    Filename.concat
      (match Sys.getenv_opt "TMPDIR" with Some d when d <> "" -> d | _ -> "/tmp")
      (Printf.sprintf "cabol-ws-utf16-%d" (Unix.getpid ()))
  in
  Unix.mkdir tmpdir 0o755;
  (* The paragraph [PARA2] follows a DISPLAY of an astral character
     on the SAME line: its parser byte column counts the emoji as
     4 bytes, its UTF-16 column must count 2 units. (Data entries
     are line-oriented in this dialect, so the astral-before-symbol
     shape is exercised on a paragraph name.) *)
  let line = "   DISPLAY \"\240\159\152\128\". PARA2." in
  let content =
    String.concat "\n"
      [
        "IDENTIFICATION DIVISION.";
        "CONTRACT-ID. ASTRALPROBE.";
        "SCRIPT-PURPOSE. SPENDING.";
        "ENVIRONMENT DIVISION.";
        "CONFIGURATION SECTION.";
        "COMPILER-TARGET. CARDANO-UPLC-V3.";
        "DATA DIVISION.";
        "WORKING-STORAGE SECTION.";
        "01 WS-A PIC X(8) VALUE \"Z\".";
        "LINKAGE SECTION.";
        "01 SCRIPT-CONTEXT.";
        "   05 FILLER PIC X(1).";
        "PROCEDURE DIVISION.";
        "MAIN-LOGIC.";
        line;
        "   GOBACK RETURNING WS-A.";
        "END CONTRACT ASTRALPROBE.";
        ""
      ]
  in
  let path = Filename.concat tmpdir "astralprobe.cabol" in
  let oc = open_out path in
  output_string oc content;
  close_out oc;
  Fun.protect ~finally:(fun () ->
    (try Sys.remove path with _ -> ());
    (try Unix.rmdir tmpdir with _ -> ())) (fun () ->
    Cabol_lsp.Lsp_workspace.clear_cache ();
    let syms =
      Cabol_lsp.Lsp_workspace.workspace_symbols ~root:(Some tmpdir)
        ~limit:64 "PARA2"
    in
    let matches =
      List.filter
        (fun (s : Lsp.Types.SymbolInformation.t) -> s.name = "PARA2")
        syms
    in
    assert_bool "PARA2 found in workspace symbols" (matches <> []);
    let expected =
      (* UTF-16 column of [PARA2] on its line *)
      let wpos =
        let rec find i =
          if i + 5 <= String.length line
             && String.sub line i 5 = "PARA2"
          then i
          else find (i + 1)
        in
        find 0
      in
      Cabol_lsp.Lsp_protocol.utf16_len_of_utf8 (String.sub line 0 wpos)
    in
    (match matches with
     | s :: _ ->
         assert_equal ~msg:"PARA2 range start is a UTF-16 column"
           expected s.location.range.start.character
     | [] -> assert_failure "PARA2 missing"))

let suite =
  "lsp_workspace" >::: [
    "workspace contains .cabol files" >:: workspace_has_cabol_files;
    "FORTUNA query matches the example contract" >:: find_fortuna;
    "no-such-name returns empty" >:: no_such_name;
    "empty query returns all symbols (capped at limit)"
    >:: empty_query_returns_some;
    "workspace CABOL symbol range is UTF-16 (astral) (R2)"
    >:: workspace_symbol_utf16;
  ]

let () = run_test_tt_main suite