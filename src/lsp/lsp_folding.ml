(* CABOL LSP Folding Range Support *)

open Lsp.Types
open Cabol_common
open Ast

(* Create a folding range from location *)
let folding_range_of_location loc =
  FoldingRange.create
    ~startLine:(loc.line_start - 1) (* LSP uses 0-based lines *)
    ~endLine:(loc.line_end - 1)
    ?startCharacter:(Some loc.col_start)
    ?endCharacter:(Some loc.col_end) ()

(* Extract folding ranges from AST *)
let extract_folding_ranges (ast : program) =
  let ranges = ref [] in
  
  (* Add range if it spans multiple lines *)
  let add_range_if_multiline loc =
    if loc.line_start < loc.line_end then
      ranges := (folding_range_of_location loc) :: !ranges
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
  if data_div.linkage_record_names <> [] then (
    (* Find all entries that belong to linkage section *)
    let all_entries = List.concat [
      data_div.working_storage;
      data_div.datum_record;
      data_div.redeemer_record;
      data_div.script_context_record;
      data_div.transaction_section
    ] in
    
    (* Filter entries that are linkage items or their children *)
    let linkage_entries = List.filter (fun entry ->
      match entry.node with
      | DataDescription desc ->
          (* Check if it's a linkage item *)
          List.mem desc.name data_div.linkage_record_names
      | _ -> false
    ) all_entries in
    
    match linkage_entries with
    | first :: _ ->
        let last = List.hd (List.rev linkage_entries) in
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
  process_entries data_div.datum_record;
  process_entries data_div.redeemer_record;
  process_entries data_div.script_context_record;
  process_entries data_div.transaction_section;
  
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
    | IfStmt { condition; then_stmts; else_stmts } ->
        (* Fold the entire IF statement *)
        add_range_if_multiline stmt.loc;
        (* Process nested statements *)
        List.iter process_statement then_stmts;
        (match else_stmts with
         | Some else_stmts -> List.iter process_statement else_stmts
         | None -> ())
    | PerformStmt { varying; from; by; until; body } ->
        (* Only fold PERFORM with body (inline PERFORM) *)
        if stmt.loc.line_start < stmt.loc.line_end then
          add_range_if_multiline stmt.loc;
        (* Process nested statements in body *)
        List.iter process_statement body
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

(* Get folding ranges for a document *)
let get_folding_ranges content =
  try
    match Cabol_parser.Parse.parse_string ~filename:"" content with
    | Ok ast -> extract_folding_ranges ast
    | Error _ -> []
  with
  | _ -> []