(* AST analysis utilities for LSP *)

open Cabol_common.Ast
(* open Lsp_state - removed to avoid circular dependency *)
open Lsp.Types

(* Extract symbols from AST *)
let extract_symbols (prog : program) =
  let symbols = ref [] in
  
  (* Add a symbol to the list *)
  let add_symbol name kind loc =
    let sym : Lsp_types.symbol_info = {
      name;
      kind;
      definition_loc = Location.create ~uri:(DocumentUri.of_path loc.filename) 
        ~range:(Lsp_protocol.ast_loc_to_range loc);
      references = [];
    } in
    symbols := sym :: !symbols
  in
  
  (* Extract from data entry *)
  let extract_data_entry entry =
    match entry.node with
    | DataDescription desc ->
        add_symbol desc.name SymbolKind.Variable entry.loc
    | ConditionName cond ->
        add_symbol cond.name SymbolKind.Boolean entry.loc
  in
  
  (* Extract from paragraph *)
  let extract_paragraph para =
    add_symbol para.node.name SymbolKind.Function para.loc
  in
  
  (* Extract from select statement *)
  let extract_select_stmt = function
    | SelectScript (name, _) -> add_symbol name SymbolKind.Variable (dummy_loc)
    | SelectUtxo (name, _) -> add_symbol name SymbolKind.Variable (dummy_loc)
  in
  
  (* Extract from divisions *)
  let id_div = prog.identification in
  add_symbol id_div.node.contract_id SymbolKind.Module id_div.loc;
  
  (* Environment division *)
  List.iter extract_select_stmt prog.environment.node.reference_scripts;
  List.iter extract_select_stmt prog.environment.node.reference_inputs;
  
  (* Data division *)
  let data_div = prog.data.node in
  List.iter extract_data_entry data_div.working_storage;
  List.iter extract_data_entry data_div.datum_record;
  List.iter extract_data_entry data_div.redeemer_record;
  List.iter extract_data_entry data_div.script_context_record;
  List.iter extract_data_entry data_div.transaction_section;
  
  (* Procedure division *)
  List.iter extract_paragraph prog.procedure.node.paragraphs;
  
  List.rev !symbols

(* Find all references to a symbol *)
let find_references (prog : program) (symbol_name : string) : Cabol_common.Ast.loc list =
  let refs = ref [] in
  
  (* Check if an identifier matches *)
  let check_identifier name loc =
    if name = symbol_name then
      refs := loc :: !refs
  in
  
  (* Check operand for references *)
  let rec check_operand = function
    | OpIdentifier id -> check_identifier id dummy_loc
    | OpQualified (field, record) ->
        check_identifier field dummy_loc;
        check_identifier record dummy_loc
    | OpQualifiedMulti (field, groups) ->
        check_identifier field dummy_loc;
        List.iter (fun g -> check_identifier g dummy_loc) groups
    | OpArrayAccess (arr, indices) ->
        check_identifier arr dummy_loc;
        List.iter check_operand indices
    | OpQualifiedArray (field, record, indices) ->
        check_identifier field dummy_loc;
        check_identifier record dummy_loc;
        List.iter check_operand indices
    | OpFunctionCall (func, args) ->
        check_identifier func dummy_loc;
        List.iter check_operand args
    | OpLiteral _ | OpInteger _ -> ()
  in
  
  (* Check arithmetic expression - receives a node *)
  let rec check_arith_expr_node (expr_node : arithmetic_expr node) =
    match expr_node.node with
    | AEOperand op -> check_operand op
    | AEBinary (left, _, right) ->
        check_arith_expr_node left;
        check_arith_expr_node right
  in
  
  (* Check condition *)
  let rec check_condition (cond : condition node) =
    match cond.node with
    | CondCompare (left, _, right) ->
        check_arith_expr_node left;
        check_arith_expr_node right
    | CondIdentifier (id, cond_name) ->
        check_identifier id cond.loc;
        check_identifier cond_name cond.loc
    | CondQualified (cond_name, field, record) ->
        check_identifier cond_name cond.loc;
        check_identifier field cond.loc;
        check_identifier record cond.loc
    | CondContains (list, item) ->
        check_identifier list cond.loc;
        check_identifier item cond.loc
    | CondContainsOp (list, op) ->
        check_identifier list cond.loc;
        check_operand op
    | CondIn (op, arr) ->
        check_operand op;
        check_identifier arr cond.loc
    | CondNot c -> check_condition c
    | CondAnd (c1, c2) | CondOr (c1, c2) ->
        check_condition c1;
        check_condition c2
    | CondFunction (func, args) ->
        check_identifier func cond.loc;
        List.iter check_operand args
    | CondTrue | CondFalse -> ()
  in
  
  (* Check statement *)
  let rec check_statement (stmt : statement node) =
    match stmt.node with
    | IfStmt { condition; then_stmts; else_stmts } ->
        check_condition condition;
        List.iter check_statement then_stmts;
        Option.iter (List.iter check_statement) else_stmts
    | EvaluateStmt { expr; when_clauses; when_other } ->
        check_identifier expr stmt.loc;
        List.iter (fun (value_cond, stmts) ->
          (match value_cond.node with
           | ValueCond op -> check_operand op
           | Condition c -> check_condition c);
          List.iter check_statement stmts
        ) when_clauses;
        Option.iter (List.iter check_statement) when_other
    | PerformStmt { varying; from; by; until; body } ->
        check_identifier varying stmt.loc;
        check_operand from.node;
        check_operand by.node;
        check_condition until;
        List.iter check_statement body
    (* PerformInline and PerformParagraph removed from AST *)
    | MoveStmt (src, dst) ->
        check_operand src.node;
        check_identifier dst stmt.loc
    | AddStmt (op, id) ->
        check_operand op.node;
        check_identifier id stmt.loc
    | SubtractStmt (op, id) ->
        check_operand op.node;
        check_identifier id stmt.loc
    | ComputeStmt (dst, expr) ->
        check_identifier dst stmt.loc;
        check_arith_expr_node expr
    | DisplayStmt op ->
        check_operand op
    | AcceptStmt -> ()
    | ValidateStmt vtype ->
        (match vtype with
         | ValidateSignature id | ValidateTimeAfter id | ValidateTimeBefore id -> 
             check_identifier id stmt.loc)
    | AssertStmt atype ->
        (match atype with
         | AssertOutputHasValue (_, id) | AssertOutputHasDatum (_, id) 
         | AssertOutputMatches (_, id) | AssertMintedValue id -> 
             check_identifier id stmt.loc)
    | InspectStmt { target; tallying; for_what } ->
        check_identifier target stmt.loc;
        check_identifier tallying stmt.loc;
        (match for_what with
         | InspectIdentifier id | InspectAnyAsset id -> 
             check_identifier id stmt.loc)
    | RejectStmt _ -> ()
    | GobackStmt opt_op ->
        Option.iter check_operand opt_op
  in
  
  (* Check all paragraphs *)
  List.iter (fun para ->
    List.iter (fun sentence ->
      List.iter check_statement sentence
    ) para.node.sentences
  ) prog.procedure.node.paragraphs;
  
  List.rev !refs

(* Find symbol definition *)
let find_definition (prog : program) (symbol_name : string) : Cabol_common.Ast.loc option =
  let symbol_list = extract_symbols prog in
  match List.find_opt (fun (sym : Lsp_types.symbol_info) -> sym.name = symbol_name) symbol_list with
  | Some sym ->
      (match sym.definition_loc with
       | Location.{ uri; range } ->
           (* Convert back to AST loc - this is a bit hacky *)
           Some { 
             filename = DocumentUri.to_path uri;
             line_start = range.start.line + 1;
             line_end = range.end_.line + 1;
             col_start = range.start.character + 1;
             col_end = range.end_.character + 1;
           })
  | None -> None

(* Extract text at a given range from document content *)
let get_text_at_range content (range : Range.t) =
  let lines = String.split_on_char '\n' content in
  let start_line = range.start.line in
  let end_line = range.end_.line in
  let start_char = range.start.character in
  let end_char = range.end_.character in
  
  if start_line < 0 || start_line >= List.length lines ||
     end_line < 0 || end_line >= List.length lines then
    None
  else
    try
      if start_line = end_line then
        let line = List.nth lines start_line in
        Some (String.sub line start_char (end_char - start_char))
      else
        (* Multi-line range *)
        let lines_array = Array.of_list lines in
        let first_line = String.sub lines_array.(start_line) start_char 
          (String.length lines_array.(start_line) - start_char) in
        let last_line = String.sub lines_array.(end_line) 0 end_char in
        let middle_lines = 
          if end_line - start_line > 1 then
            Array.sub lines_array (start_line + 1) (end_line - start_line - 1)
            |> Array.to_list
          else []
        in
        Some (String.concat "\n" (first_line :: middle_lines @ [last_line]))
    with _ -> None

(* Check if a position is within a location *)
let position_in_loc (pos : Position.t) (loc : loc) =
  let line = pos.line + 1 in  (* Convert to 1-based *)
  let col = pos.character + 1 in
  (line > loc.line_start || (line = loc.line_start && col >= loc.col_start)) &&
  (line < loc.line_end || (line = loc.line_end && col <= loc.col_end))

(* Find identifier at position *)
let find_identifier_at_pos (prog : program) (pos : Position.t) =
  let symbols = extract_symbols prog in
  (* Find first symbol whose location contains the position *)
  match List.find_opt (fun (sym : Lsp_types.symbol_info) ->
    match sym.definition_loc with
    | Location.{ range; _ } ->
        let start_line = range.start.line in
        let end_line = range.end_.line in
        let start_char = range.start.character in
        let end_char = range.end_.character in
        (pos.line > start_line || (pos.line = start_line && pos.character >= start_char)) &&
        (pos.line < end_line || (pos.line = end_line && pos.character <= end_char))
  ) symbols with
  | Some sym -> 
      let loc = {
        filename = "";  (* Not ideal, but we don't have the filename here *)
        line_start = pos.line + 1;
        line_end = pos.line + 1;
        col_start = pos.character + 1;
        col_end = pos.character + String.length sym.name + 1;
      } in
      Some (sym.name, loc)
  | None -> None

(* Collect all symbol definitions *)
let collect_symbols (prog : program) =
  let table = Hashtbl.create 50 in
  let symbols = extract_symbols prog in
  List.iter (fun (sym : Lsp_types.symbol_info) ->
    Hashtbl.replace table sym.name sym
  ) symbols;
  table

(* Collect all references *)
let collect_references (prog : program) (symbols : (string, Lsp_types.symbol_info) Hashtbl.t) =
  (* For each symbol, find all its references *)
  Hashtbl.iter (fun name (sym : Lsp_types.symbol_info) ->
    let refs = find_references prog name in
    let ref_locations = List.map (fun loc ->
      Location.create 
        ~uri:(DocumentUri.of_path loc.filename)
        ~range:(Lsp_protocol.ast_loc_to_range loc)
    ) refs in
    sym.references <- ref_locations
  ) symbols

(* Build document symbols *)
let build_document_symbols (prog : program) =
  let symbols = ref [] in
  
  (* Helper to create a document symbol *)
  let make_symbol name kind range children =
    (* Validate range has valid values *)
    if range.Range.start.Position.line >= 0 && 
       range.Range.start.Position.character >= 0 &&
       range.Range.end_.Position.line >= 0 &&
       range.Range.end_.Position.character >= 0 then
      DocumentSymbol.create ()
        ~name
        ~kind
        ~range
        ~selectionRange:range
        ~children
    else
      (* Create a default range if invalid *)
      let default_range = Range.create 
        ~start:(Position.create ~line:0 ~character:0)
        ~end_:(Position.create ~line:0 ~character:0) in
      DocumentSymbol.create ()
        ~name
        ~kind
        ~range:default_range
        ~selectionRange:default_range
        ~children
  in
  
  (* Extract data entries as symbols *)
  let extract_data_entries entries =
    List.filter_map (fun entry ->
      match entry.node with
      | DataDescription desc ->
          let range = Lsp_protocol.ast_loc_to_range entry.loc in
          let detail = match desc.picture with
            | Some pic -> Some (Printf.sprintf "PIC %s" pic)
            | None -> None
          in
          Some (make_symbol desc.name SymbolKind.Variable range [])
      | ConditionName cond ->
          let range = Lsp_protocol.ast_loc_to_range entry.loc in
          Some (make_symbol cond.name SymbolKind.Boolean range [])
    ) entries
  in
  
  (* Contract ID *)
  let id_range = Lsp_protocol.ast_loc_to_range prog.identification.loc in
  symbols := make_symbol prog.identification.node.contract_id SymbolKind.Module id_range [] :: !symbols;
  
  (* Data Division sections *)
  let data_div = prog.data.node in
  if data_div.working_storage <> [] then begin
    let ws_range = Lsp_protocol.ast_loc_to_range prog.data.loc in
    let ws_children = extract_data_entries data_div.working_storage in
    symbols := make_symbol "WORKING-STORAGE" SymbolKind.Namespace ws_range ws_children :: !symbols
  end;
  
  (* Procedure Division paragraphs *)
  let para_symbols = List.map (fun para ->
    let range = Lsp_protocol.ast_loc_to_range para.loc in
    make_symbol para.node.name SymbolKind.Function range []
  ) prog.procedure.node.paragraphs in
  
  symbols := para_symbols @ !symbols;
  
  List.rev !symbols

(* Format document *)
let format_document content =
  (* Simple COBOL formatting rules *)
  let lines = String.split_on_char '\n' content in
  let formatted_lines = List.map (fun line ->
    let trimmed = String.trim line in
    if trimmed = "" then ""
    else if String.ends_with ~suffix:"DIVISION." trimmed then
      trimmed  (* No indent for divisions *)
    else if String.ends_with ~suffix:"SECTION." trimmed then
      "  " ^ trimmed  (* 2 spaces for sections *)
    else if List.exists (fun prefix -> 
      try String.sub trimmed 0 (String.length prefix) = prefix 
      with _ -> false) ["01 "; "05 "; "10 "; "15 "; "77 "] then
      "  " ^ trimmed  (* 2 spaces for data items *)
    else if String.ends_with ~suffix:"." trimmed && 
            List.exists (fun kw -> String.starts_with ~prefix:kw trimmed)
              ["MAIN"; "VALIDATE"; "INITIALIZE"] then
      trimmed  (* No indent for paragraph names *)
    else
      "    " ^ trimmed  (* 4 spaces for statements *)
  ) lines in
  String.concat "\n" formatted_lines