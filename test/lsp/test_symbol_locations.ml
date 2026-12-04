(* DEF-F-12 + DEF-F-14 — LSP symbol locations.

   DEF-F-12: select-statement symbols used to be registered at
   [dummy_loc]; [range_of_loc] maps its 0 line_start to LSP line -1, and
   that junk range (with an empty URI) flowed into definition,
   references, and hover responses. The symbols are now omitted at the
   source, and [Lsp_state.find_definition] never returns a negative-line
   location as a backstop.

   DEF-F-14: [Lsp_utils.find_definition] converts a stored LSP range
   back to an AST loc. [range_of_loc] subtracts 1 from lines only
   (CABOL columns are 0-based), so the inverse must add 1 to lines
   only — the old code added 1 to columns too, shifting every
   round-tripped column right by one. Also: [parse_symbols] used to
   build document URIs by raw string concat, emitting unencoded URIs
   for paths with spaces. *)

open OUnit2

let select_contract =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. LOC-TEST.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       ON-CHAIN-IO SECTION.
       REFERENCE-SCRIPT-CONTROL.
           SELECT REGISTRY-SCRIPT ASSIGN TO
               SCRIPT-HASH
               "ababababababababababababababababababababababcafe11111111".

DATA DIVISION.
WORKING-STORAGE SECTION.
01 W-TAG PIC X(1).

LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 TEST-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

END CONTRACT LOC-TEST.
|}

let good_contract =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. URI-PROBE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 TEST-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

END CONTRACT URI-PROBE.
|}

let parse contract =
  match Cabol_parser.Parse.parse_string ~filename:"loc-test.cabol" contract with
  | Ok prog -> prog
  | Error err ->
      assert_failure ("fixture failed to parse: " ^ Cabol_parser.Parse.format_error err)

let symbol_names prog =
  List.map
    (fun (s : Cabol_lsp.Lsp_types.symbol_info) -> s.name)
    (Cabol_lsp.Lsp_utils.extract_symbols prog)

(* DEF-F-12: no symbol may carry a fabricated (negative-line) range, and
   the select-statement names must be omitted rather than fabricated. *)
let test_select_symbols_not_fabricated _ =
  let prog = parse select_contract in
  let symbols = Cabol_lsp.Lsp_utils.extract_symbols prog in
  List.iter
    (fun (s : Cabol_lsp.Lsp_types.symbol_info) ->
      let line = s.definition_loc.range.start.line in
      assert_bool
        (Printf.sprintf "symbol %s carries a fabricated line (%d)" s.name
           line)
        (line >= 0))
    symbols;
  assert_bool "select symbol REGISTRY-SCRIPT must be omitted (DEF-F-12)"
    (not (List.mem "REGISTRY-SCRIPT" (symbol_names prog)))

(* DEF-F-14: the range->loc round trip must invert columns exactly. *)
let test_find_definition_column_round_trip _ =
  let prog = parse select_contract in
  let main_line =
    List.find
      (fun line ->
        let trimmed = String.trim line in
        String.length trimmed >= 5 && String.sub trimmed 0 5 = "MAIN.")
      (String.split_on_char '\n' select_contract)
  in
  let expected_col = String.index main_line 'M' in
  match Cabol_lsp.Lsp_utils.find_definition prog "MAIN" with
  | None -> assert_failure "find_definition must find the MAIN paragraph"
  | Some loc ->
      assert_equal ~msg:"column round trip must be exact (DEF-F-14)"
        expected_col loc.Cabol_common.Ast.col_start

(* DEF-F-12 backstop: the state-level lookup returns null (None) for a
   dummy location instead of surfacing line -1 to the client. *)
let test_state_find_definition_rejects_dummy _ =
  let open Lsp.Types in
  let state = Cabol_lsp.Lsp_state.create () in
  let uri = DocumentUri.of_path "/dummy/loc-test.cabol" in
  let dummy_range =
    Range.create
      ~start:(Position.create ~line:(-1) ~character:0)
      ~end_:(Position.create ~line:(-1) ~character:0)
  in
  let sym : Cabol_lsp.Lsp_types.symbol_info =
    { Cabol_lsp.Lsp_types.name = "JUNK";
      kind = SymbolKind.Variable;
      definition_loc =
        Location.create
          ~uri:(DocumentUri.of_path "")
          ~range:dummy_range;
      references = [] }
  in
  let table : (string, Cabol_lsp.Lsp_types.symbol_info) Hashtbl.t =
    Hashtbl.create 4
  in
  Hashtbl.replace table "JUNK" sym;
  Cabol_lsp.Lsp_state.update_symbols state uri table;
  assert_bool "dummy-loc definition must come back as null (DEF-F-12)"
    (Cabol_lsp.Lsp_state.find_definition state uri "JUNK" = None)

(* DEF-F-14: parse_symbols must emit an encoded document URI (spaces are
   invalid raw in a URI) that still round-trips to the original path. *)
let test_workspace_uri_encoding _ =
  let dir = "lsp-uri-probe.d" in
  let name = "probe file.cabol" in
  (* Absolute: [DocumentUri.of_path]/[to_path] round-trip semantics are
     cleanest for absolute paths. *)
  let path = Filename.concat (Sys.getcwd ()) (Filename.concat dir name) in
  let rec ensure_parent p =
    let d = Filename.dirname p in
    if d <> "." && not (Sys.file_exists d) then begin
      ensure_parent d;
      Unix.mkdir d 0o755
    end
  in
  let rec remove_tree p =
    (try
       Array.iter
         (fun e ->
            let q = Filename.concat p e in
            if Sys.is_directory q then remove_tree q
            else try Sys.remove q with Sys_error _ -> ())
         (Sys.readdir p)
     with Sys_error _ -> ());
    try Unix.rmdir p with Unix.Unix_error _ -> ()
  in
  remove_tree dir;
  ensure_parent path;
  let oc = open_out path in
  output_string oc good_contract;
  close_out oc;
  Fun.protect
    ~finally:(fun () -> remove_tree dir)
    (fun () ->
       match Cabol_lsp.Lsp_workspace.parse_symbols path with
       | [] -> assert_failure "parse_symbols must index the probe file"
       | sym :: _ ->
           let { Lsp.Types.SymbolInformation.location; _ } = sym in
           let Lsp.Types.Location.{ uri; _ } = location in
           let rendered = Lsp.Types.DocumentUri.to_string uri in
           assert_bool
             (Printf.sprintf
                 "document URI must percent-encode the space, got %S"
                 rendered)
             (String.contains rendered '%' && not (String.contains rendered ' '));
           assert_equal
             ~msg:"URI must round-trip to the original path"
             path (Lsp.Types.DocumentUri.to_path uri))

let suite =
  "lsp_symbol_locations (DEF-F-12 and F-14)" >::: [
    "select symbols omitted, none fabricated (DEF-F-12)"
    >:: test_select_symbols_not_fabricated;
    "find_definition column round trip exact (DEF-F-14)"
    >:: test_find_definition_column_round_trip;
    "state find_definition rejects dummy locs (DEF-F-12)"
    >:: test_state_find_definition_rejects_dummy;
    "workspace URIs are percent-encoded (DEF-F-14)"
    >:: test_workspace_uri_encoding;
  ]

let () = run_test_tt_main suite
