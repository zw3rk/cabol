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
  
  (* Add linkage record names (01-level items from LINKAGE SECTION) *)
  (* These are stored separately and need to be added as symbols *)
  (* Try to find a better location by looking for their first child *)
  List.iter (fun name ->
    (* Find first child of this linkage record to get an approximate location *)
    let find_child_loc entries =
      List.find_opt (fun entry ->
        match entry.node with
        | DataDescription desc ->
            (* This is a child if it's not level 01 *)
            desc.level <> Level01
        | _ -> false
      ) entries
    in
    let loc = 
      (* Check which section this linkage record's children are in *)
      if List.mem name ["CONFIG-DATA"; "CONFIG"] && data_div.datum_record <> [] then
        match find_child_loc data_div.datum_record with
        | Some child -> 
            (* Use the parent's location (approximated from first child) *)
            { child.loc with 
              line_start = max 1 (child.loc.line_start - 1);
              line_end = max 1 (child.loc.line_start - 1);
              col_start = 0;
              col_end = String.length ("01 " ^ name ^ ".") 
            }
        | None -> dummy_loc
      else if List.mem name ["REQUEST-DATA"; "REQUEST"] && data_div.redeemer_record <> [] then
        match find_child_loc data_div.redeemer_record with
        | Some child -> 
            { child.loc with 
              line_start = max 1 (child.loc.line_start - 1);
              line_end = max 1 (child.loc.line_start - 1);
              col_start = 0;
              col_end = String.length ("01 " ^ name ^ ".") 
            }
        | None -> dummy_loc
      else if List.mem name ["TX-INFO"; "SCRIPT-CONTEXT"] && data_div.script_context_record <> [] then
        match find_child_loc data_div.script_context_record with
        | Some child -> 
            { child.loc with 
              line_start = max 1 (child.loc.line_start - 1);
              line_end = max 1 (child.loc.line_start - 1);
              col_start = 0;
              col_end = String.length ("01 " ^ name ^ ".") 
            }
        | None -> dummy_loc
      else
        dummy_loc
    in
    add_symbol name SymbolKind.Variable loc
  ) data_div.linkage_record_names;
  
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
  
  (* Build hierarchical data entries based on level numbers *)
  let build_data_hierarchy entries =
    (* First, convert all entries to symbols with their level info *)
    let entry_infos = List.filter_map (fun entry ->
      match entry.node with
      | DataDescription desc ->
          let range = Lsp_protocol.ast_loc_to_range entry.loc in
          let detail = 
            let parts = ref [] in
            (match desc.picture with
             | Some pic -> parts := (Printf.sprintf "PIC %s" pic) :: !parts
             | None -> ());
            (match desc.usage with
             | Some usage ->
                 let usage_str = match usage with
                   | Display -> "DISPLAY"
                   | Computational5 -> "COMP-5"
                   | Comp5 -> "COMP-5"
                   | Binary -> "BINARY"
                 in
                 parts := usage_str :: !parts
             | None -> ());
            (match desc.value with
             | Some v ->
                 let val_str = match v with
                   | OpLiteral lit -> Printf.sprintf "VALUE %s" lit
                   | OpInteger i -> Printf.sprintf "VALUE %d" i
                   | _ -> "VALUE ..."
                 in
                 parts := val_str :: !parts
             | None -> ());
            (match desc.occurs with
             | Some (n, indexed_by) -> 
                 let indexed = match indexed_by with
                   | Some idx -> Printf.sprintf " INDEXED BY %s" idx
                   | None -> ""
                 in
                 parts := (Printf.sprintf "OCCURS %d TIMES%s" n indexed) :: !parts
             | None -> ());
            match !parts with
            | [] -> None
            | _ -> Some (String.concat " " (List.rev !parts))
          in
          Some (desc.level, desc.name, SymbolKind.Variable, range, detail, entry.loc)
      | ConditionName cond ->
          let range = Lsp_protocol.ast_loc_to_range entry.loc in
          (* Condition names are level 88, we'll use Level77 + special flag in detail *)
          Some (Level77, cond.name, SymbolKind.Boolean, range, 
                Some (Printf.sprintf "88 VALUE %s" cond.value), entry.loc)
    ) entries in
    
    (* Helper to get numeric level for comparison *)
    let level_to_int = function
      | Level01 -> 1 | Level05 -> 5 | Level10 -> 10 
      | Level15 -> 15 | Level20 -> 20 | Level25 -> 25 | Level77 -> 77
    in
    
    (* Build tree structure *)
    let rec build_tree items =
      match items with
      | [] -> []
      | (level, name, kind, range, detail, loc) :: rest ->
          let level_num = level_to_int level in
          (* Special handling for condition names (88 level) *)
          let is_condition_name = match (kind, detail) with
            | (SymbolKind.Boolean, Some d) when String.starts_with ~prefix:"88 " d -> true
            | _ -> false
          in
          (* Find all children (items with higher level number before next same/lower level) *)
          let rec collect_children acc remaining =
            match remaining with
            | [] -> (List.rev acc, [])
            | (child_level, child_name, child_kind, _, child_detail, _) as child :: tail ->
                let child_level_num = level_to_int child_level in
                let is_child_condition = match (child_kind, child_detail) with
                  | (SymbolKind.Boolean, Some d) when String.starts_with ~prefix:"88 " d -> true
                  | _ -> false
                in
                if is_child_condition && not is_condition_name then
                  (* Condition names (88) are children of any non-condition item *)
                  collect_children (child :: acc) tail
                else if child_level_num <= level_num then
                  (* Found same or lower level, stop collecting *)
                  (List.rev acc, remaining)
                else
                  (* Higher level number = subordinate item *)
                  collect_children (child :: acc) tail
          in
          let (child_items, remaining) = collect_children [] rest in
          let children = build_tree child_items in
          let symbol = DocumentSymbol.create ()
            ~name
            ~kind
            ~range
            ~selectionRange:range
            ?detail
            ~children
          in
          symbol :: build_tree remaining
    in
    
    build_tree entry_infos
  in
  
  (* Build hierarchical structure for divisions *)
  let divisions = [] in
  
  (* IDENTIFICATION DIVISION *)
  let id_div = prog.identification in
  let id_range = Lsp_protocol.ast_loc_to_range id_div.loc in
  let id_children = 
    (* We don't have individual field locations, so estimate based on division location *)
    let make_id_field name value line_offset =
      match value with
      | None -> None
      | Some v ->
          let field_range = 
            if id_div.loc.line_start < id_div.loc.line_end then
              (* Multi-line division - offset from start *)
              let loc = { id_div.loc with 
                line_start = id_div.loc.line_start + line_offset; 
                line_end = id_div.loc.line_start + line_offset;
                col_start = 0;
                col_end = String.length name + String.length v + 3  (* name. value. *)
              } in
              Lsp_protocol.ast_loc_to_range loc
            else
              (* Single line division - use same range *)
              id_range
          in
          Some (make_symbol (Printf.sprintf "%s: %s" name v) 
            SymbolKind.Property field_range [])
    in
    let contract_id_range = 
      if id_div.loc.line_start < id_div.loc.line_end then
        let loc = { id_div.loc with 
          line_start = id_div.loc.line_start + 1; 
          line_end = id_div.loc.line_start + 1;
          col_start = 0;
          col_end = String.length "CONTRACT-ID." + String.length id_div.node.contract_id + 1
        } in
        Lsp_protocol.ast_loc_to_range loc
      else
        id_range
    in
    let fields = [
      Some (make_symbol (Printf.sprintf "CONTRACT-ID: %s" id_div.node.contract_id) 
        SymbolKind.Property contract_id_range []);
      make_id_field "AUTHOR" id_div.node.author 2;
      make_id_field "VERSION" id_div.node.version 3;
      make_id_field "DATE-WRITTEN" id_div.node.date_written 4;
    ] in
    List.filter_map (fun x -> x) fields
  in
  let id_symbol = make_symbol "IDENTIFICATION DIVISION" SymbolKind.Module id_range id_children in
  
  (* ENVIRONMENT DIVISION *)
  let env_div = prog.environment in
  let env_range = Lsp_protocol.ast_loc_to_range env_div.loc in
  let env_children = 
    let children = ref [] in
    (* Add reference scripts *)
    if env_div.node.reference_scripts <> [] then begin
      let scripts = List.mapi (fun i stmt ->
        match stmt with
        | SelectScript (name, hash) ->
            let stmt_range = env_range in  (* We don't have individual locations *)
            make_symbol (Printf.sprintf "REFERENCE-SCRIPT %s: %s" name hash) 
              SymbolKind.File stmt_range []
        | SelectUtxo (name, ref) ->
            let stmt_range = env_range in
            make_symbol (Printf.sprintf "REFERENCE-UTXO %s: %s" name ref) 
              SymbolKind.File stmt_range []
      ) env_div.node.reference_scripts in
      children := scripts @ !children
    end;
    (* Add reference inputs *)
    if env_div.node.reference_inputs <> [] then begin
      let inputs = List.mapi (fun i stmt ->
        match stmt with
        | SelectScript (name, hash) ->
            let stmt_range = env_range in
            make_symbol (Printf.sprintf "INPUT-SCRIPT %s: %s" name hash) 
              SymbolKind.File stmt_range []
        | SelectUtxo (name, ref) ->
            let stmt_range = env_range in
            make_symbol (Printf.sprintf "INPUT-UTXO %s: %s" name ref) 
              SymbolKind.File stmt_range []
      ) env_div.node.reference_inputs in
      children := inputs @ !children
    end;
    List.rev !children
  in
  let env_symbol = 
    if env_children <> [] then
      Some (make_symbol "ENVIRONMENT DIVISION" SymbolKind.Module env_range env_children)
    else None in
  
  (* DATA DIVISION *)
  let data_div = prog.data.node in
  let data_range = Lsp_protocol.ast_loc_to_range prog.data.loc in
  let data_children = ref [] in
  
  (* Helper to get a reasonable range for sections (use first item's location if available) *)
  let section_range items default_range =
    match items with
    | [] -> default_range
    | first :: _ -> Lsp_protocol.ast_loc_to_range first.loc
  in
  
  (* Add sections as children of DATA DIVISION *)
  if data_div.working_storage <> [] then begin
    let ws_children = build_data_hierarchy data_div.working_storage in
    let ws_range = section_range data_div.working_storage data_range in
    data_children := make_symbol "WORKING-STORAGE SECTION" SymbolKind.Namespace ws_range ws_children :: !data_children
  end;
  
  if data_div.datum_record <> [] then begin
    let datum_children = build_data_hierarchy data_div.datum_record in
    let datum_range = section_range data_div.datum_record data_range in
    data_children := make_symbol "DATUM-RECORD" SymbolKind.Namespace datum_range datum_children :: !data_children
  end;
  
  if data_div.redeemer_record <> [] then begin
    let redeemer_children = build_data_hierarchy data_div.redeemer_record in
    let redeemer_range = section_range data_div.redeemer_record data_range in
    data_children := make_symbol "REDEEMER-RECORD" SymbolKind.Namespace redeemer_range redeemer_children :: !data_children
  end;
  
  if data_div.script_context_record <> [] then begin
    let ctx_children = build_data_hierarchy data_div.script_context_record in
    let ctx_range = section_range data_div.script_context_record data_range in
    data_children := make_symbol "SCRIPT-CONTEXT-RECORD" SymbolKind.Namespace ctx_range ctx_children :: !data_children
  end;
  
  if data_div.transaction_section <> [] then begin
    let tx_children = build_data_hierarchy data_div.transaction_section in
    let tx_range = section_range data_div.transaction_section data_range in
    data_children := make_symbol "TRANSACTION SECTION" SymbolKind.Namespace tx_range tx_children :: !data_children
  end;
  
  let data_symbol = 
    if !data_children <> [] then
      Some (make_symbol "DATA DIVISION" SymbolKind.Module data_range (List.rev !data_children))
    else None in
  
  (* PROCEDURE DIVISION *)
  let proc_div = prog.procedure in
  let proc_range = Lsp_protocol.ast_loc_to_range proc_div.loc in
  let para_symbols = List.map (fun para ->
    let range = Lsp_protocol.ast_loc_to_range para.loc in
    make_symbol para.node.name SymbolKind.Function range []
  ) proc_div.node.paragraphs in
  let proc_symbol = make_symbol "PROCEDURE DIVISION" SymbolKind.Module proc_range para_symbols in
  
  (* Build final symbol list *)
  let all_symbols = ref [id_symbol] in
  (match env_symbol with Some s -> all_symbols := s :: !all_symbols | None -> ());
  (match data_symbol with Some s -> all_symbols := s :: !all_symbols | None -> ());
  all_symbols := proc_symbol :: !all_symbols;
  
  List.rev !all_symbols

(* Generate example value for PIC clause *)
let pic_clause_example pic =
  let rec parse_pic chars acc count =
    match chars with
    | [] -> List.rev acc
    | '(' :: rest ->
        (* Parse repeat count *)
        let rec get_count cs num =
          match cs with
          | ')' :: rest -> (int_of_string num, rest)
          | c :: rest when c >= '0' && c <= '9' -> get_count rest (num ^ String.make 1 c)
          | _ -> (1, cs)  (* Invalid, default to 1 *)
        in
        let (repeat, rest) = get_count rest "" in
        parse_pic rest acc repeat
    | '9' :: rest ->
        (* Numeric digit *)
        let digits = List.init count (fun _ -> '9') in
        parse_pic rest (List.rev_append digits acc) 1
    | 'X' :: rest | 'x' :: rest ->
        (* Alphanumeric *)
        let chars = List.init count (fun _ -> 'X') in
        parse_pic rest (List.rev_append chars acc) 1
    | 'A' :: rest | 'a' :: rest ->
        (* Alphabetic *)
        let chars = List.init count (fun _ -> 'A') in
        parse_pic rest (List.rev_append chars acc) 1
    | 'S' :: rest | 's' :: rest ->
        (* Sign *)
        parse_pic rest ('+' :: acc) 1
    | 'V' :: rest | 'v' :: rest ->
        (* Implied decimal point *)
        parse_pic rest ('.' :: acc) 1
    | '.' :: rest ->
        (* Actual decimal point *)
        parse_pic rest ('.' :: acc) 1
    | '-' :: rest ->
        (* Minus sign *)
        parse_pic rest ('-' :: acc) 1
    | 'Z' :: rest | 'z' :: rest ->
        (* Zero suppression *)
        let chars = List.init count (fun _ -> ' ') in
        parse_pic rest (List.rev_append chars acc) 1
    | c :: rest ->
        (* Other characters, skip *)
        parse_pic rest acc 1
  in
  
  let chars = parse_pic (String.to_seq pic |> List.of_seq) [] 1 in
  let example = String.of_seq (List.to_seq chars) in
  
  (* Generate actual example values *)
  let result = String.map (fun c ->
    match c with
    | '9' -> '1'
    | 'X' -> 'A'
    | 'A' -> 'B'
    | ' ' -> ' '
    | c -> c
  ) example in
  
  (* Clean up and format *)
  String.trim result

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