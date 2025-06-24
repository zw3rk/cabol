(** Utility functions for LSP operations *)

open Cabol_common.Ast
open Lsp.Types

(** Extract text at a given range from document content *)
let get_text_at_range content range =
  let lines = String.split_on_char '\n' content in
  let start_line = range.Range.start.line in
  let start_char = range.Range.start.character in
  let end_line = range.Range.end_.line in
  let end_char = range.Range.end_.character in
  
  if start_line = end_line then
    (* Single line *)
    match List.nth_opt lines start_line with
    | None -> None
    | Some line ->
        let len = String.length line in
        if start_char <= len && end_char <= len then
          Some (String.sub line start_char (end_char - start_char))
        else None
  else
    (* Multi-line - simplified for now *)
    None

(** Check if a position is within a location *)
let position_in_loc (pos : Position.t) (loc : loc) : bool =
  let line = pos.line + 1 in  (* Convert to 1-based *)
  let col = pos.character + 1 in
  line >= loc.line_start && line <= loc.line_end &&
  (if line = loc.line_start then col >= loc.col_start else true) &&
  (if line = loc.line_end then col <= loc.col_end else true)

(** Find identifier at position in AST *)
let rec find_identifier_at_pos ast pos : (string * loc) option =
  let check_operand op =
    match op with
    | OpIdentifier id -> Some (id, get_loc op)
    | OpQualified (field, record) -> 
        if position_in_loc pos (get_loc op) then
          Some (field, get_loc op)
        else None
    | _ -> None
  in
  
  let rec check_statement stmt =
    match stmt.node with
    | MoveStmt (src, dst) ->
        (match check_operand src.node with
        | Some _ as result -> result
        | None -> if position_in_loc pos stmt.loc then Some (dst, stmt.loc) else None)
    | ComputeStmt (dst, _) ->
        if position_in_loc pos stmt.loc then Some (dst, stmt.loc) else None
    | _ -> None
  in
  
  let check_paragraph para =
    if position_in_loc pos para.loc then
      Some (para.node.name, para.loc)
    else
      List.find_map check_statement (List.concat para.node.sentences)
  in
  
  (* Check paragraphs *)
  List.find_map check_paragraph ast.procedure.node.paragraphs

(** Collect all symbol definitions from AST *)
let collect_symbols (ast : program) : (string, symbol_info) Hashtbl.t =
  let symbols = Hashtbl.create 64 in
  let uri = DocumentUri.of_path ast.identification.loc.filename in
  
  (* Add data entries *)
  let add_data_entry entry =
    match entry.node with
    | DataDescription desc ->
        let loc = Location.create
          ~uri
          ~range:(Lsp_protocol.ast_loc_to_range entry.loc)
        in
        Hashtbl.replace symbols desc.name {
          name = desc.name;
          kind = SymbolKind.Variable;
          definition_loc = loc;
          references = [];
        }
    | ConditionName cond ->
        let loc = Location.create
          ~uri
          ~range:(Lsp_protocol.ast_loc_to_range entry.loc)
        in
        Hashtbl.replace symbols cond.name {
          name = cond.name;
          kind = SymbolKind.Boolean;
          definition_loc = loc;
          references = [];
        }
  in
  
  List.iter add_data_entry ast.data.node.working_storage;
  List.iter add_data_entry ast.data.node.datum_record;
  List.iter add_data_entry ast.data.node.redeemer_record;
  List.iter add_data_entry ast.data.node.script_context_record;
  
  (* Add paragraphs *)
  List.iter (fun para ->
    let loc = Location.create
      ~uri
      ~range:(Lsp_protocol.ast_loc_to_range para.loc)
    in
    Hashtbl.replace symbols para.node.name {
      name = para.node.name;
      kind = SymbolKind.Function;
      definition_loc = loc;
      references = [];
    }
  ) ast.procedure.node.paragraphs;
  
  symbols

(** Collect all references to symbols *)
let collect_references (ast : program) (symbols : (string, symbol_info) Hashtbl.t) : unit =
  let uri = DocumentUri.of_path ast.identification.loc.filename in
  
  let add_reference name loc =
    match Hashtbl.find_opt symbols name with
    | None -> ()
    | Some sym_info ->
        let ref_loc = Location.create ~uri ~range:(Lsp_protocol.ast_loc_to_range loc) in
        sym_info.references <- ref_loc :: sym_info.references
  in
  
  let rec process_operand loc = function
    | OpIdentifier id -> add_reference id loc
    | OpQualified (field, record) -> add_reference field loc
    | OpFunctionCall (name, args) ->
        add_reference name loc;
        List.iter (fun op -> process_operand (get_loc op) op) args
    | _ -> ()
  in
  
  let rec process_arithmetic_expr expr =
    match expr.node with
    | AEOperand op -> process_operand expr.loc op
    | AEBinary (left, _, right) ->
        process_arithmetic_expr left;
        process_arithmetic_expr right
  in
  
  let rec process_condition cond =
    match cond.node with
    | CondCompare (left, _, right) ->
        process_arithmetic_expr left;
        process_arithmetic_expr right
    | CondIdentifier (var, cond_name) ->
        add_reference var cond.loc;
        add_reference cond_name cond.loc
    | CondAnd (left, right) | CondOr (left, right) ->
        process_condition left;
        process_condition right
    | CondNot c -> process_condition c
    | _ -> ()
  in
  
  let process_statement stmt =
    match stmt.node with
    | MoveStmt (src, dst) ->
        process_operand stmt.loc src.node;
        add_reference dst stmt.loc
    | ComputeStmt (dst, expr) ->
        add_reference dst stmt.loc;
        process_arithmetic_expr expr
    | IfStmt { condition; then_stmts; else_stmts } ->
        process_condition condition;
        List.iter process_statement then_stmts;
        Option.iter (List.iter process_statement) else_stmts
    | PerformStmt { varying; from; by; until; body } ->
        add_reference varying stmt.loc;
        process_operand from.loc from.node;
        process_operand by.loc by.node;
        process_condition until;
        List.iter process_statement body
    | _ -> ()
  in
  
  List.iter (fun para ->
    List.iter (List.iter process_statement) para.node.sentences
  ) ast.procedure.node.paragraphs

(** Build document symbols hierarchy *)
let build_document_symbols (ast : program) : DocumentSymbol.t list =
  let filename = ast.identification.loc.filename in
  
  (* Helper to create a division symbol *)
  let make_division name loc children =
    DocumentSymbol.create
      ~name
      ~kind:SymbolKind.Namespace
      ~range:(Lsp_protocol.ast_loc_to_range loc)
      ~selectionRange:(Lsp_protocol.ast_loc_to_range loc)
      ~children
      ()
  in
  
  (* Data division symbols *)
  let data_symbols =
    let make_data_symbol entry =
      match entry.node with
      | DataDescription desc ->
          let detail = match desc.picture with
            | Some pic -> Printf.sprintf "PIC %s" pic
            | None -> ""
          in
          DocumentSymbol.create
            ~name:desc.name
            ~detail
            ~kind:SymbolKind.Variable
            ~range:(Lsp_protocol.ast_loc_to_range entry.loc)
            ~selectionRange:(Lsp_protocol.ast_loc_to_range entry.loc)
            ~children:[]
            ()
      | ConditionName cond ->
          DocumentSymbol.create
            ~name:cond.name
            ~detail:(Printf.sprintf "VALUE %s" cond.value)
            ~kind:SymbolKind.Boolean
            ~range:(Lsp_protocol.ast_loc_to_range entry.loc)
            ~selectionRange:(Lsp_protocol.ast_loc_to_range entry.loc)
            ~children:[]
            ()
    in
    
    let ws_symbols = List.map make_data_symbol ast.data.node.working_storage in
    let datum_symbols = List.map make_data_symbol ast.data.node.datum_record in
    let redeemer_symbols = List.map make_data_symbol ast.data.node.redeemer_record in
    let context_symbols = List.map make_data_symbol ast.data.node.script_context_record in
    
    ws_symbols @ datum_symbols @ redeemer_symbols @ context_symbols
  in
  
  (* Procedure division symbols *)
  let procedure_symbols =
    List.map (fun para ->
      DocumentSymbol.create
        ~name:para.node.name
        ~kind:SymbolKind.Function
        ~range:(Lsp_protocol.ast_loc_to_range para.loc)
        ~selectionRange:(Lsp_protocol.ast_loc_to_range para.loc)
        ~children:[]
        ()
    ) ast.procedure.node.paragraphs
  in
  
  [
    make_division "IDENTIFICATION DIVISION" ast.identification.loc [];
    make_division "DATA DIVISION" ast.data.loc data_symbols;
    make_division "PROCEDURE DIVISION" ast.procedure.loc procedure_symbols;
  ]

(** Format CABOL code *)
let format_document content =
  (* Simple formatting for now - just ensure consistent indentation *)
  let lines = String.split_on_char '\n' content in
  let formatted = List.map (fun line ->
    let trimmed = String.trim line in
    if trimmed = "" then ""
    else if String.length trimmed > 0 && trimmed.[0] = '*' then
      "      * " ^ String.sub trimmed 1 (String.length trimmed - 1)
    else if List.exists (fun kw -> String.starts_with ~prefix:kw (String.uppercase_ascii trimmed))
      ["IDENTIFICATION"; "ENVIRONMENT"; "DATA"; "PROCEDURE"; "END"] then
      "       " ^ trimmed
    else if List.exists (fun kw -> String.starts_with ~prefix:kw (String.uppercase_ascii trimmed))
      ["WORKING-STORAGE"; "LINKAGE"; "01 "; "77 "] then
      "       " ^ trimmed
    else if List.exists (fun kw -> String.starts_with ~prefix:kw (String.uppercase_ascii trimmed))
      ["05 "; "10 "; "15 "; "20 "; "88 "] then
      "           " ^ trimmed
    else
      "           " ^ trimmed
  ) lines in
  String.concat "\n" formatted