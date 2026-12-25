(* CABOL LSP Folding Range Support *)

open Lsp.Types
open Cabol_common
open Ast

(* Create a folding range from location. The content-aware form
   converts byte columns to UTF-16 code units; the legacy form
   passes byte columns through. *)
let folding_range_of_location_with col_of loc =
  FoldingRange.create
    ~startLine:(loc.line_start - 1) (* LSP uses 0-based lines *)
    ~endLine:(loc.line_end - 1)
    ?startCharacter:(Some (col_of (loc.line_start - 1) loc.col_start))
    ?endCharacter:(Some (col_of (loc.line_end - 1) loc.col_end)) ()

let folding_range_of_location loc =
  folding_range_of_location_with (fun _ c -> c) loc

let folding_range_of_location_in_content content loc =
  folding_range_of_location_with
    (fun line c ->
      Lsp_protocol.utf16_col_of_utf8_byte_col
        (Lsp_protocol.line_at content line) c)
    loc

(* Extract folding ranges from AST *)
let extract_folding_ranges_with_range col_of (ast : program) =
  let ranges = ref [] in
  
  (* Add range if it spans multiple lines *)
  let add_range_if_multiline loc =
    if loc.line_start < loc.line_end then
      ranges := (folding_range_of_location_with col_of loc) :: !ranges
  in
  
  (* Process identification division *)
  add_range_if_multiline ast.identification.loc;
  
  (* Process environment division *)
  add_range_if_multiline ast.environment.loc;
  
  (* Process data division *)
  add_range_if_multiline ast.data.loc;
  let data_div = ast.data.node in
  
  (* Working-storage section *)
  if data_div.working_storage <> [] then (
    (* Find the span from first to last entry *)
    match data_div.working_storage with
    | first :: _ ->
        let last = List.hd (List.rev data_div.working_storage) in
        let start_loc = first.loc in
        let end_loc = last.loc in
        if start_loc.line_start < end_loc.line_end then
          let range = FoldingRange.create
            ~startLine:(start_loc.line_start - 1)
            ~endLine:(end_loc.line_end - 1) ()
          in
          ranges := range :: !ranges
    | [] -> ()
  );
  
  (* Linkage section - if there are linkage records *)
  if data_div.linkage_records <> [] then (
    (* Process each linkage record *)
    List.iter (fun (_name, loc, entries) ->
      (* Add folding range for each linkage record if it spans multiple lines *)
      match entries with
      | _first :: _ ->
          let last = List.hd (List.rev entries) in
          if loc.line_start < last.loc.line_end then
            let range = FoldingRange.create
              ~startLine:(loc.line_start - 1)
              ~endLine:(last.loc.line_end - 1) ()
            in
            ranges := range :: !ranges
      | [] -> ()
    ) data_div.linkage_records
  );
  
  (* Process data entries - fold group items *)
  let process_entries entries =
    List.iter (fun entry ->
      match entry.node with
      | DataDescription desc ->
          (* Only fold group items (no picture clause) that span multiple lines *)
          if desc.picture = None && entry.loc.line_start < entry.loc.line_end then
            add_range_if_multiline entry.loc
      | _ -> ()
    ) entries
  in
  
  process_entries data_div.working_storage;
  (* Process entries in linkage records *)
  List.iter (fun (_, _, entries) -> process_entries entries) data_div.linkage_records;
  
  (* Process procedure division *)
  add_range_if_multiline ast.procedure.loc;
  
  (* Process paragraphs in procedure division *)
  List.iter (fun para ->
    if para.loc.line_start < para.loc.line_end then
      add_range_if_multiline para.loc
  ) ast.procedure.node.paragraphs;
  
  (* Process statements for control structures *)
  let rec process_statement stmt =
    match stmt.node with
    | IfStmt { then_stmts; else_stmts; _ } ->
        (* Fold the entire IF statement *)
        add_range_if_multiline stmt.loc;
        (* Process nested statements *)
        List.iter process_statement then_stmts;
        (match else_stmts with
         | Some else_stmts -> List.iter process_statement else_stmts
         | None -> ())
    | PerformStmt perform -> (
        match perform with
        | PerformParagraph _ | PerformThru _ ->
            (* Simple PERFORM / PERFORM THRU don't need folding *)
            ()
        | PerformVarying { body; _ }
        | PerformUntil { body; _ }
        | PerformVaryingMap { body; _ }
        | PerformTimes { body; _ } ->
            (* Fold PERFORM blocks with body *)
            if stmt.loc.line_start < stmt.loc.line_end then
              add_range_if_multiline stmt.loc;
            (* Process nested statements in body *)
            List.iter process_statement body
        | PerformTestAfter inner -> (
            (* Lane 44 r7 (G1): fold the wrapped loop's body. *)
            match inner with
            | PerformVarying { body; _ } | PerformUntil { body; _ }
            | PerformVaryingMap { body; _ } | PerformTimes { body; _ } ->
                if stmt.loc.line_start < stmt.loc.line_end then
                  add_range_if_multiline stmt.loc;
                List.iter process_statement body
            | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> ()))
    | _ -> ()
  in
  
  (* Process all statements in all paragraphs *)
  List.iter (fun para ->
    List.iter (fun sentence ->
      List.iter process_statement sentence
    ) para.node.sentences
  ) ast.procedure.node.paragraphs;
  
  (* Return the collected ranges *)
  List.rev !ranges

(* Get folding ranges for a document. L22: the caller holds the parsed
   AST in the document state; re-parsing here duplicated the work and
   could disagree with the AST-driven features. The AST-taking entry is
   primary; the content-taking variant remains for callers without a
   document (and preserves the old empty-on-parse-error behavior). *)
let extract_folding_ranges ast =
  extract_folding_ranges_with_range (fun _ c -> c) ast

let extract_folding_ranges_in_content content ast =
  extract_folding_ranges_with_range
    (fun line c ->
      Lsp_protocol.utf16_col_of_utf8_byte_col
        (Lsp_protocol.line_at content line) c)
    ast

let get_folding_ranges_ast ast = extract_folding_ranges ast

let get_folding_ranges_ast_in_content content ast =
  extract_folding_ranges_in_content content ast

let get_folding_ranges content =
  try
    match Cabol_parser.Parse.parse_string ~filename:"" content with
    | Ok ast -> extract_folding_ranges_in_content content ast
    | Error _ -> []
  with
  | _ -> []