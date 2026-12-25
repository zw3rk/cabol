(* AST analysis utilities for LSP *)

open Cabol_common.Ast
(* open Lsp_state - removed to avoid circular dependency *)
open Lsp.Types

(* Extract symbols from AST *)
let extract_symbols_with_range range_of (prog : program) =
  let symbols = ref [] in
  
  (* Add a symbol to the list *)
  let add_symbol name kind loc =
    let sym : Lsp_types.symbol_info = {
      name;
      kind;
      definition_loc = Location.create ~uri:(DocumentUri.of_path loc.filename) 
        ~range:(range_of loc);
      references = [];
    } in
    symbols := sym :: !symbols
  in
  
  (* Extract from data entry *)
  let extract_data_entry entry =
    match entry.node with
    | DataDescription desc ->
        (* Distinguish between group items (no PIC) and elementary items (has PIC) *)
        let kind = match desc.picture with
          | None -> SymbolKind.Struct  (* Group item *)
          | Some _ -> SymbolKind.Variable  (* Elementary item *)
        in
        add_symbol desc.name kind entry.loc
    | ConditionName cond ->
        add_symbol cond.cn_name SymbolKind.Boolean entry.loc
  in
  
  (* Extract from paragraph *)
  let extract_paragraph para =
    add_symbol para.node.name SymbolKind.Function para.loc
  in
  
  (* DEF-F-12: select-statement symbols used to be registered at
     [dummy_loc], so every definition/reference/hover response for one
     leaked line = -1 and an empty URI (range_of_loc turns line_start 0
     into LSP line -1). The select AST carries no location to attach, so
     the symbols are omitted rather than fabricated. *)
  let extract_select_stmt _ = () in
  
  (* Extract from divisions *)
  let id_div = prog.identification in
  add_symbol id_div.node.contract_id SymbolKind.Module id_div.loc;
  
  (* Environment division *)
  List.iter extract_select_stmt prog.environment.node.reference_scripts;
  List.iter extract_select_stmt prog.environment.node.reference_inputs;
  
  (* Data division *)
  let data_div = prog.data.node in
  List.iter extract_data_entry data_div.working_storage;
  
  (* Process linkage records *)
  List.iter (fun (name, loc, entries) ->
    (* Add the record name as a struct symbol *)
    add_symbol name SymbolKind.Struct loc;
    (* Extract symbols from entries within the record *)
    List.iter extract_data_entry entries
  ) data_div.linkage_records;
  
  (* Procedure division *)
  List.iter extract_paragraph prog.procedure.node.paragraphs;
  
  List.rev !symbols

let extract_symbols prog =
  extract_symbols_with_range Lsp_protocol.ast_loc_to_range prog

let extract_symbols_in_content content prog =
  extract_symbols_with_range (Lsp_protocol.range_of_loc_in_content content) prog

(* Find all references to a symbol *)
let find_references (prog : program) (symbol_name : string) : Cabol_common.Ast.loc list =
  let refs = ref [] in
  
  (* Check if an identifier matches *)
  let check_identifier name loc =
    if name = symbol_name then
      refs := loc :: !refs
  in
  
  (* Check operand for references. Operands carry no location of their
     own in the AST, so the enclosing node's location is threaded in —
     H7: [dummy_loc] produced junk results (URI "", line -1) for every
     operand occurrence while the capability was advertised. *)
  let rec check_operand loc = function
    | OpIdentifier id -> check_identifier id loc
    | OpQualified (field, record) ->
        check_identifier field loc;
        check_identifier record loc
    | OpQualifiedMulti (field, groups) ->
        check_identifier field loc;
        List.iter (fun g -> check_identifier g loc) groups
    | OpArrayAccess (arr, indices) ->
        check_identifier arr loc;
        List.iter (check_operand loc) indices
    | OpQualifiedArray (field, record, indices) ->
        check_identifier field loc;
        check_identifier record loc;
        List.iter (check_operand loc) indices
    | OpFunctionCall (func, args) ->
        check_identifier func loc;
        List.iter (check_operand loc) args
    | OpLiteral _ | OpInteger _ | OpBool _ | OpDecimal _ -> ()
  in
  
  (* Check arithmetic expression - receives a node *)
  let rec check_arith_expr_node (expr_node : arithmetic_expr node) =
    match expr_node.node with
    | AEOperand op -> check_operand expr_node.loc op
    | AEBinary (left, _, right) ->
        check_arith_expr_node left;
        check_arith_expr_node right
    | AELengthOf id ->
        check_identifier id expr_node.loc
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
        check_operand cond.loc op
    | CondIn (op, arr) ->
        check_operand cond.loc op;
        check_identifier arr cond.loc
    | CondNot c -> check_condition c
    | CondAnd (c1, c2) | CondOr (c1, c2) ->
        check_condition c1;
        check_condition c2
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
           | ValueCond op -> check_operand value_cond.loc op
           | Condition c -> check_condition c
           | RangeCond (low, high) -> check_operand value_cond.loc low; check_operand value_cond.loc high);
          List.iter check_statement stmts
        ) when_clauses;
        Option.iter (List.iter check_statement) when_other
    | EvaluateMatchingStmt { scrutinee; arms; when_other } ->
        check_identifier scrutinee stmt.loc;
        List.iter (fun arm ->
          List.iter
            (fun id -> if id <> "_" then check_identifier id stmt.loc)
            arm.arm_binds;
          List.iter check_statement arm.arm_stmts
        ) arms;
        Option.iter (List.iter check_statement) when_other
    | PerformStmt perform -> (
        match perform with
        | PerformParagraph para ->
            check_identifier para stmt.loc
        | PerformThru { from_para; to_para } ->
            check_identifier from_para stmt.loc;
            check_identifier to_para stmt.loc
        | PerformVarying { varying; from; by; until; body } ->
            check_identifier varying stmt.loc;
            check_operand from.loc from.node;
            check_operand by.loc by.node;
            check_condition until;
            List.iter check_statement body
        | PerformUntil { until; body } ->
            check_condition until;
            List.iter check_statement body
        | PerformVaryingMap { key_var; value_var; map_name; body } ->
            check_identifier key_var stmt.loc;
            check_identifier value_var stmt.loc;
            check_identifier map_name stmt.loc;
            List.iter check_statement body
        | PerformTimes { count; body } ->
            (* Lane 44 r7 (G1): the count is a read (identifier) or a
               literal; the internal counter binds no source name. *)
            check_operand count.loc count.node;
            List.iter check_statement body
        | PerformTestAfter inner -> (
            (* Lane 44 r7 (G1): the wrapper is transparent. *)
            match inner with
            | PerformVarying { varying; from; by; until; body } ->
                check_identifier varying stmt.loc;
                check_operand from.loc from.node;
                check_operand by.loc by.node;
                check_condition until;
                List.iter check_statement body
            | PerformUntil { until; body } ->
                check_condition until;
                List.iter check_statement body
            | PerformVaryingMap { key_var; value_var; map_name; body } ->
                check_identifier key_var stmt.loc;
                check_identifier value_var stmt.loc;
                check_identifier map_name stmt.loc;
                List.iter check_statement body
            | PerformTimes { count; body } ->
                check_operand count.loc count.node;
                List.iter check_statement body
            | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> ()))
    (* PerformInline and PerformParagraph removed from AST *)
    | MoveCorresponding (src, dest, _disclosure) ->
        check_identifier src stmt.loc;
        check_identifier dest stmt.loc
    | MoveStmt (src, dst)
    | MoveDisclosureStmt (src, dst) ->
        check_operand src.loc src.node;
        check_operand stmt.loc dst
    | AddStmt { source; dest; on_size_error; not_on_size_error; _ } ->
        check_operand source.loc source.node;
        check_operand stmt.loc dest;
        Option.iter (List.iter check_statement) on_size_error;
        Option.iter (List.iter check_statement) not_on_size_error
    | SubtractStmt { source; dest; on_size_error; not_on_size_error; _ } ->
        check_operand source.loc source.node;
        check_operand stmt.loc dest;
        Option.iter (List.iter check_statement) on_size_error;
        Option.iter (List.iter check_statement) not_on_size_error
    | ComputeStmt { dest; extra_dests; expr; on_size_error; not_on_size_error; _ } ->
        check_identifier dest stmt.loc;
        List.iter (fun id -> check_identifier id stmt.loc) extra_dests;
        check_arith_expr_node expr;
        Option.iter (List.iter check_statement) on_size_error;
        Option.iter (List.iter check_statement) not_on_size_error
    | DisplayStmt op ->
        check_operand stmt.loc op
    | AcceptStmt -> ()
    | ValidateStmt vtype ->
        (match vtype with
         | ValidateSignature id
         | ValidateTimeAfter id
         | ValidateTimeBefore id
         | ValidateRangeEndAfter id ->
             check_identifier id stmt.loc
         | ValidateSignatureThreshold { threshold_signers; threshold_present_flags; threshold_at_least } ->
             List.iter (fun id -> check_identifier id stmt.loc) threshold_signers;
             Option.iter
               (List.iter (fun id -> check_identifier id stmt.loc))
               threshold_present_flags;
             check_operand stmt.loc threshold_at_least)
    | AssertStmt atype ->
        let rec check_assert = function
         | AssertWithReason (atype, _) -> check_assert atype
         | AssertOutputHasValue (_, id) | AssertOutputHasDatum (_, id)
         | AssertOutputMatches (_, id) | AssertOutputAtScriptHash (_, id)
         | AssertMintedValue id
         | AssertTxInputAtScriptHash id ->
             check_identifier id stmt.loc
         | AssertOutputDatumFrom (_, source, replacements) ->
             check_identifier source stmt.loc;
             List.iter (fun r ->
               check_identifier r.replace_field stmt.loc;
               check_operand stmt.loc r.replace_value)
               replacements
         | AssertOutputDatumConstr (_, _, ops) ->
             List.iter (check_operand stmt.loc) ops
         | AssertContinuingOutput (_, id, clauses) ->
             check_identifier id stmt.loc;
             List.iter (function
               | ContinuingCount op -> check_operand stmt.loc op
               | ContinuingDatumConstr (_, ops) -> List.iter (check_operand stmt.loc) ops
               | ContinuingDatumFrom (source, replacements) ->
                   check_identifier source stmt.loc;
                   List.iter
                     (fun r ->
                        check_identifier r.replace_field stmt.loc;
                        check_operand stmt.loc r.replace_value)
                     replacements
               | ContinuingValue (policy, name, expected) ->
                   List.iter (check_operand stmt.loc) [policy; name; expected])
               clauses
        in
        check_assert atype
    | InspectStmt { target; tallying; for_what } ->
        check_identifier target stmt.loc;
        check_identifier tallying stmt.loc;
        (match for_what with
         | InspectIdentifier id | InspectAnyAsset id | InspectAll id ->
             check_identifier id stmt.loc)
    | InspectReplacingStmt { target; search; replacement; _ } ->
        check_identifier target stmt.loc;
        check_operand stmt.loc search;
        check_operand stmt.loc replacement
    | RejectStmt _ -> ()
    | GobackStmt opt_op ->
        Option.iter (check_operand stmt.loc) opt_op
    | StringStmt s ->
        List.iter (fun (op, _) -> check_operand stmt.loc op) s.sources;
        check_identifier s.target stmt.loc
    | UnstringStmt u ->
        check_operand stmt.loc u.source;
        List.iter (fun id -> check_identifier id stmt.loc) u.targets
    | SetStmt s ->
        (match s with
         | SetIndex (id, op) ->
             check_identifier id stmt.loc;
             check_operand stmt.loc op
         | SetCondition (id, _) ->
             check_identifier id stmt.loc)
    | SearchStmt s ->
        (match s with
         | SearchBasic { table_name; varying; when_clauses; _ } ->
             check_identifier table_name stmt.loc;
             Option.iter (fun v -> check_identifier v stmt.loc) varying;
             List.iter (fun (cond, _) -> check_condition cond) when_clauses
         | SearchAll { table_name; when_clause = (cond, _); _ } ->
             check_identifier table_name stmt.loc;
             check_condition cond)
    | CallStmt c ->
        (match c.call_target with
         | CallIdentifier id -> check_identifier id stmt.loc
         | CallLiteral _ -> ());
        List.iter (check_operand stmt.loc) c.using_params;
        Option.iter (fun id -> check_identifier id stmt.loc) c.returning
    | RejectTransactionStmt _ | ExitCircuitStmt | ExitPerformStmt
    | ExitPerformCycleStmt | ContinueStmt ->
        ()
  in

  (* Check all paragraphs *)
  List.iter (fun para ->
    List.iter (fun sentence ->
      List.iter check_statement sentence
    ) para.node.sentences
  ) prog.procedure.node.paragraphs;
  
  List.rev !refs

(* Find symbol definition. The content-aware form converts the
   symbol's UTF-16 range back to parser byte columns against
   [content]; the legacy form is the exact inverse of the legacy
   byte-passthrough [range_of_loc] (lines +1 only — DEF-F-14). *)
let find_definition_with_col_of_range col_of_range symbols symbol_name =
  match List.find_opt (fun (sym : Lsp_types.symbol_info) -> sym.name = symbol_name) symbols with
  | Some sym ->
      (match sym.definition_loc with
       | Location.{ uri; range } ->
           Some {
             filename = DocumentUri.to_path uri;
             line_start = range.start.line + 1;
             line_end = range.end_.line + 1;
             col_start = col_of_range range.start.line range.start.character;
             col_end = col_of_range range.end_.line range.end_.character;
           })
  | None -> None

let find_definition (prog : program) (symbol_name : string) : Cabol_common.Ast.loc option =
  find_definition_with_col_of_range (fun _ c -> c)
    (extract_symbols prog) symbol_name

let find_definition_in_content content (prog : program) (symbol_name : string) =
  find_definition_with_col_of_range
    (fun line c ->
      Lsp_protocol.utf8_byte_col_of_utf16_col
        (Lsp_protocol.line_at content line) c)
    (extract_symbols_in_content content prog) symbol_name

(* Extract text at a given range from document content. Range
   [character] values are UTF-16 code units; convert each end to a
   UTF-8 byte column on its own line before slicing (never slice
   mid-codepoint: a column inside a surrogate pair clamps to the
   codepoint start, per [utf8_byte_col_of_utf16_col]). *)
let get_text_at_range content (range : Range.t) =
  let lines = String.split_on_char '\n' content in
  let start_line = range.start.line in
  let end_line = range.end_.line in
  if start_line < 0 || start_line >= List.length lines ||
     end_line < 0 || end_line >= List.length lines ||
     end_line < start_line then
    None
  else
    let lines_array = Array.of_list lines in
    let byte_col line_idx utf16_col =
      Lsp_protocol.utf8_byte_col_of_utf16_col
        lines_array.(line_idx) utf16_col
    in
    (* A column past the line's UTF-16 length is rejected, not clamped
       into a silent slice: only positions a client could have sent
       for this exact text are valid. *)
    let valid_col line_idx utf16_col =
      utf16_col >= 0
      && utf16_col <= Lsp_protocol.utf16_len_of_utf8 lines_array.(line_idx)
    in
    if not (valid_col start_line range.start.character
            && valid_col end_line range.end_.character) then None
    else
      let start_char = byte_col start_line range.start.character in
      let end_char = byte_col end_line range.end_.character in
      try
        if start_line = end_line then
          if end_char < start_char then None
          else
            Some (String.sub lines_array.(start_line) start_char
                    (end_char - start_char))
        else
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

(* Check if a position is within a location. Legacy byte-column
   comparison kept for content-less callers. *)
let position_in_loc (pos : Position.t) (loc : loc) =
  let line = pos.line + 1 in  (* Convert to 1-based *)
  let col = pos.character + 1 in
  (line > loc.line_start || (line = loc.line_start && col >= loc.col_start)) &&
  (line < loc.line_end || (line = loc.line_end && col <= loc.col_end))

(* Content-aware form: [loc]'s byte columns are converted to UTF-16
   code units against [content] before comparing with the LSP
   position. *)
let position_in_loc_in_content content (pos : Position.t) (loc : loc) =
  let range = Lsp_protocol.range_of_loc_in_content content loc in
  (pos.line > range.start.line
   || (pos.line = range.start.line && pos.character >= range.start.character))
  && (pos.line < range.end_.line
      || (pos.line = range.end_.line && pos.character <= range.end_.character))

(* Find identifier at position (legacy byte-range form) *)
let find_identifier_at_pos_with_range range_of (prog : program) (pos : Position.t) =
  let symbols = extract_symbols_with_range range_of prog in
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
        col_end =
          pos.character + Lsp_protocol.utf16_len_of_utf8 sym.name + 1;
      } in
      Some (sym.name, loc)
  | None -> None

let find_identifier_at_pos prog pos =
  find_identifier_at_pos_with_range Lsp_protocol.ast_loc_to_range prog pos

(* Content-aware form: symbol ranges are UTF-16, matching the LSP
   position units exactly. *)
let find_identifier_at_pos_in_content content prog pos =
  find_identifier_at_pos_with_range
    (Lsp_protocol.range_of_loc_in_content content) prog pos

(* Collect all symbol definitions *)
let collect_symbols_with_range range_of (prog : program) =
  let table = Hashtbl.create 50 in
  let symbols = extract_symbols_with_range range_of prog in
  Lsp_logger.log (Printf.sprintf "Collected %d symbols" (List.length symbols));
  List.iter (fun (sym : Lsp_types.symbol_info) ->
    Lsp_logger.log (Printf.sprintf "  Symbol: %s (kind: %s)" 
      sym.name 
      (match sym.kind with
       | SymbolKind.Variable -> "Variable"
       | SymbolKind.Function -> "Function"
       | SymbolKind.Struct -> "Struct"
       | _ -> "Other"));
    Hashtbl.replace table sym.name sym
  ) symbols;
  table

let collect_symbols prog =
  collect_symbols_with_range Lsp_protocol.ast_loc_to_range prog

let collect_symbols_in_content content prog =
  collect_symbols_with_range (Lsp_protocol.range_of_loc_in_content content) prog

(* Collect all references *)
let collect_references_with_range range_of (prog : program) (symbols : (string, Lsp_types.symbol_info) Hashtbl.t) =
  (* For each symbol, find all its references *)
  Hashtbl.iter (fun name (sym : Lsp_types.symbol_info) ->
    let refs = find_references prog name in
    let ref_locations = List.map (fun loc ->
      Location.create 
        ~uri:(DocumentUri.of_path loc.filename)
        ~range:(range_of loc)
    ) refs in
    sym.references <- ref_locations
  ) symbols

let collect_references prog symbols =
  collect_references_with_range Lsp_protocol.ast_loc_to_range prog symbols

let collect_references_in_content content prog symbols =
  collect_references_with_range
    (Lsp_protocol.range_of_loc_in_content content) prog symbols

(* Build document symbols *)
let build_document_symbols_with_range range_of (prog : program) =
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
          let range = range_of entry.loc in
          let detail = 
            let parts = ref [] in
            (* Indicate if it's a group item *)
            (match desc.picture with
             | Some pic -> parts := (Printf.sprintf "PIC %s" pic) :: !parts
             | None -> parts := "Group item" :: !parts);
            (match desc.usage with
             | Some usage ->
                 let usage_str = Cabol_common.Ast.string_of_usage usage in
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
          (* Distinguish between group items (no PIC) and elementary items (has PIC) *)
          let kind = match desc.picture with
            | None -> SymbolKind.Struct  (* Group item *)
            | Some _ -> SymbolKind.Variable  (* Elementary item *)
          in
          Some (desc.level, desc.name, kind, range, detail, entry.loc)
      | ConditionName cond ->
          let range = range_of entry.loc in
          (* Condition names are level 88, we'll use Level77 + special flag in detail *)
          Some (Level77, cond.cn_name, SymbolKind.Boolean, range, 
                Some (Printf.sprintf "88 VALUE %s" cond.cn_value), entry.loc)
    ) entries in
    
    (* Helper to get numeric level for comparison *)
    let level_to_int = function
      | Level01 -> 1 | Level05 -> 5 | Level10 -> 10 
      | Level15 -> 15 | Level20 -> 20 | Level25 -> 25 | Level77 -> 77
      | Level88 -> 88
    in
    
    (* Build tree structure *)
    let rec build_tree items =
      match items with
      | [] -> []
      | (level, name, kind, range, detail, _loc) :: rest ->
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
            | (child_level, _child_name, child_kind, _, child_detail, _) as child :: tail ->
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
  let _divisions = [] in
  
  (* IDENTIFICATION DIVISION *)
  let id_div = prog.identification in
  let id_range = range_of id_div.loc in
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
              range_of loc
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
        range_of loc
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
  let env_range = range_of env_div.loc in
  let env_children = 
    let children = ref [] in
    (* Add reference scripts *)
    if env_div.node.reference_scripts <> [] then begin
      let scripts = List.mapi (fun _i stmt ->
        match stmt with
        | SelectScript (name, hash) ->
            let stmt_range = env_range in  (* We don't have individual locations *)
            make_symbol (Printf.sprintf "REFERENCE-SCRIPT %s: %s" name hash)
              SymbolKind.File stmt_range []
        | SelectKeyHash (name, hash) ->
            let stmt_range = env_range in
            make_symbol (Printf.sprintf "REFERENCE-KEY %s: %s" name hash)
              SymbolKind.File stmt_range []
        | SelectBytes (name, kind, value) ->
            let stmt_range = env_range in
            let kind =
              match kind with
              | SelectPolicyId -> "POLICY-ID"
              | SelectAssetName -> "ASSET-NAME"
              | SelectDatumHash -> "DATUM-HASH"
            in
            make_symbol (Printf.sprintf "REFERENCE-%s %s: %s" kind name value)
              SymbolKind.File stmt_range []
        | SelectData (name, value) ->
            let stmt_range = env_range in
            make_symbol (Printf.sprintf "REFERENCE-DATUM %s: %s" name value)
              SymbolKind.File stmt_range []
        | SelectAddress (name, kind, hash) ->
            let stmt_range = env_range in
            let kind =
              match kind with
              | SelectScriptAddress -> "SCRIPT-HASH"
              | SelectKeyAddress -> "KEY-HASH"
            in
            make_symbol
              (Printf.sprintf "REFERENCE-ADDRESS %s @ %s: %s" name kind hash)
              SymbolKind.File stmt_range []
        | SelectUtxo (name, ref) ->
            let stmt_range = env_range in
            make_symbol (Printf.sprintf "REFERENCE-UTXO %s: %s" name ref)
              SymbolKind.File stmt_range []
        | SelectReferenceInput (name, hash, _) ->
            let stmt_range = env_range in
            make_symbol
              (Printf.sprintf "REFERENCE-INPUT %s @ SCRIPT %s" name
                 (match hash with
                  | ScriptHashLiteral h -> h
                  | ScriptHashBinding id -> id))
              SymbolKind.File stmt_range []
      ) env_div.node.reference_scripts in
      children := scripts @ !children
    end;
    (* Add reference inputs *)
    if env_div.node.reference_inputs <> [] then begin
      let inputs = List.mapi (fun _i stmt ->
        match stmt with
        | SelectScript (name, hash) ->
            let stmt_range = env_range in
            make_symbol (Printf.sprintf "INPUT-SCRIPT %s: %s" name hash)
              SymbolKind.File stmt_range []
        | SelectKeyHash (name, hash) ->
            let stmt_range = env_range in
            make_symbol (Printf.sprintf "INPUT-KEY %s: %s" name hash)
              SymbolKind.File stmt_range []
        | SelectBytes (name, kind, value) ->
            let stmt_range = env_range in
            let kind =
              match kind with
              | SelectPolicyId -> "POLICY-ID"
              | SelectAssetName -> "ASSET-NAME"
              | SelectDatumHash -> "DATUM-HASH"
            in
            make_symbol (Printf.sprintf "INPUT-%s %s: %s" kind name value)
              SymbolKind.File stmt_range []
        | SelectData (name, value) ->
            let stmt_range = env_range in
            make_symbol (Printf.sprintf "INPUT-DATUM %s: %s" name value)
              SymbolKind.File stmt_range []
        | SelectAddress (name, kind, hash) ->
            let stmt_range = env_range in
            let kind =
              match kind with
              | SelectScriptAddress -> "SCRIPT-HASH"
              | SelectKeyAddress -> "KEY-HASH"
            in
            make_symbol
              (Printf.sprintf "INPUT-ADDRESS %s @ %s: %s" name kind hash)
              SymbolKind.File stmt_range []
        | SelectUtxo (name, ref) ->
            let stmt_range = env_range in
            make_symbol (Printf.sprintf "INPUT-UTXO %s: %s" name ref)
              SymbolKind.File stmt_range []
        | SelectReferenceInput (name, hash, _) ->
            let stmt_range = env_range in
            make_symbol
              (Printf.sprintf "INPUT-REFERENCE %s @ SCRIPT %s" name
                 (match hash with
                  | ScriptHashLiteral h -> h
                  | ScriptHashBinding id -> id))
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
  let data_range = range_of prog.data.loc in
  let data_children = ref [] in
  
  (* Helper to get a reasonable range for sections (use first item's location if available) *)
  let section_range items default_range =
    match items with
    | [] -> default_range
    | first :: _ -> range_of first.loc
  in
  
  (* Add sections as children of DATA DIVISION *)
  if data_div.working_storage <> [] then begin
    let ws_children = build_data_hierarchy data_div.working_storage in
    let ws_range = section_range data_div.working_storage data_range in
    data_children := make_symbol "WORKING-STORAGE SECTION" SymbolKind.Namespace ws_range ws_children :: !data_children
  end;
  
  (* Check if we have LINKAGE SECTION items *)
  if data_div.linkage_records <> [] then begin
    (* Build LINKAGE SECTION with proper 01-level items *)
    let linkage_children = ref [] in
    
    (* Process each linkage record *)
    List.iter (fun (name, loc, entries) ->
      if entries <> [] then begin
        let children = build_data_hierarchy entries in
        (* Use just the first line of the location for the 01 item itself *)
        let range = range_of
          { loc with 
            line_end = loc.line_start;  (* Only the 01 line, not the whole record *)
            col_end = loc.col_end 
          } in
        linkage_children := make_symbol name SymbolKind.Struct range children :: !linkage_children
      end
    ) data_div.linkage_records;
    
    (* Create LINKAGE SECTION *)
    (* Try to get a better range for LINKAGE SECTION *)
    let linkage_range = 
      match data_div.linkage_records with
      | (_, first_loc, _) :: _ ->
          (* LINKAGE SECTION should be on the line before the first 01 item *)
          range_of
            { first_loc with 
              line_start = max 1 (first_loc.line_start - 1);
              line_end = max 1 (first_loc.line_start - 1);
              col_start = 0;
              col_end = String.length "LINKAGE SECTION."
            }
      | [] -> 
          (* Fallback to data division range *)
          data_range
    in
    data_children := make_symbol "LINKAGE SECTION" SymbolKind.Namespace linkage_range (List.rev !linkage_children) :: !data_children
  end;
  
  let data_symbol = 
    if !data_children <> [] then
      Some (make_symbol "DATA DIVISION" SymbolKind.Module data_range (List.rev !data_children))
    else None in
  
  (* PROCEDURE DIVISION *)
  let proc_div = prog.procedure in
  let proc_range = range_of proc_div.loc in
  let para_symbols = List.map (fun para ->
    let range = range_of para.loc in
    make_symbol para.node.name SymbolKind.Function range []
  ) proc_div.node.paragraphs in
  let proc_symbol = make_symbol "PROCEDURE DIVISION" SymbolKind.Module proc_range para_symbols in
  
  (* Build final symbol list *)
  let all_symbols = ref [id_symbol] in
  (match env_symbol with Some s -> all_symbols := s :: !all_symbols | None -> ());
  (match data_symbol with Some s -> all_symbols := s :: !all_symbols | None -> ());
  all_symbols := proc_symbol :: !all_symbols;
  
  List.rev !all_symbols

let build_document_symbols prog =
  build_document_symbols_with_range Lsp_protocol.ast_loc_to_range prog

let build_document_symbols_in_content content prog =
  build_document_symbols_with_range
    (Lsp_protocol.range_of_loc_in_content content) prog

(* Decode PIC clause into human-readable type description *)
let pic_clause_example pic =
  (* Parse the PIC clause to understand the type *)
  let has_sign = ref false in
  let digit_count = ref 0 in
  let decimal_places = ref 0 in
  let alpha_count = ref 0 in
  let alphanum_count = ref 0 in
  let counting_decimal = ref false in
  let has_zero_suppress = ref false in
  
  let rec parse_pic chars =
    match chars with
    | [] -> ()
    | '(' :: rest ->
        (* Parse repeat count *)
        let rec get_count cs num =
          match cs with
          | ')' :: rest -> (int_of_string num, rest)
          | c :: rest when c >= '0' && c <= '9' -> get_count rest (num ^ String.make 1 c)
          | _ -> (1, rest)  (* Invalid, default to 1 *)
        in
        let (repeat, rest) = get_count rest "" in
        (* Apply repeat to previous character *)
        if !counting_decimal then
          decimal_places := !decimal_places + repeat - 1
        else if !alpha_count > 0 then
          alpha_count := !alpha_count + repeat - 1
        else if !alphanum_count > 0 then
          alphanum_count := !alphanum_count + repeat - 1
        else
          digit_count := !digit_count + repeat - 1;
        parse_pic rest
    | '9' :: rest ->
        if !counting_decimal then
          incr decimal_places
        else
          incr digit_count;
        parse_pic rest
    | 'S' :: rest | 's' :: rest ->
        has_sign := true;
        parse_pic rest
    | 'V' :: rest | 'v' :: rest ->
        counting_decimal := true;
        parse_pic rest
    | '.' :: rest ->
        counting_decimal := true;
        parse_pic rest
    | 'X' :: rest | 'x' :: rest ->
        incr alphanum_count;
        parse_pic rest
    | 'A' :: rest | 'a' :: rest ->
        incr alpha_count;
        parse_pic rest
    | 'Z' :: rest | 'z' :: rest ->
        has_zero_suppress := true;
        if !counting_decimal then
          incr decimal_places
        else
          incr digit_count;
        parse_pic rest
    | '-' :: rest ->
        has_sign := true;
        parse_pic rest
    | _ :: rest ->
        parse_pic rest
  in
  
  parse_pic (String.to_seq pic |> List.of_seq);
  
  (* Build description *)
  if !alpha_count > 0 then
    Printf.sprintf "%d-character alphabetic field" !alpha_count
  else if !alphanum_count > 0 then
    Printf.sprintf "%d-character alphanumeric field" !alphanum_count
  else if !digit_count > 0 || !decimal_places > 0 then
    let sign_str = if !has_sign then "signed " else "" in
    let suppress_str = if !has_zero_suppress then " with zero suppression" else "" in
    if !decimal_places > 0 then
      Printf.sprintf "%s%d-digit number with %d decimal places%s" 
        sign_str !digit_count !decimal_places suppress_str
    else
      Printf.sprintf "%s%d-digit number%s" sign_str !digit_count suppress_str
  else
    "unknown type"

(* Get children of a data item for hover display *)
let get_data_item_children (prog : program) (item_name : string) =
  let data_div = prog.data.node in
  (* Helper to find children in a list of data entries *)
  let find_children_in_section entries =
    (* First find the parent item *)
    let rec find_parent idx = function
      | [] -> None
      | entry :: rest ->
          match entry.node with
          | DataDescription desc when desc.name = item_name ->
              (* Found parent, now collect its children *)
              let parent_level = match desc.level with
                | Level01 -> 1 | Level05 -> 5 | Level10 -> 10
                | Level15 -> 15 | Level20 -> 20 | Level25 -> 25 | Level77 -> 77
                | Level88 -> 88
              in
              let rec collect_children acc = function
                | [] -> List.rev acc
                | child_entry :: rest ->
                    match child_entry.node with
                    | DataDescription child_desc ->
                        let child_level = match child_desc.level with
                          | Level01 -> 1 | Level05 -> 5 | Level10 -> 10
                          | Level15 -> 15 | Level20 -> 20 | Level25 -> 25 | Level77 -> 77
                          | Level88 -> 88
                        in
                        if child_level > parent_level then
                          (* This is a child *)
                          collect_children (child_entry :: acc) rest
                        else
                          (* Same or lower level, stop collecting *)
                          List.rev acc
                    | ConditionName _ ->
                        (* Condition names are always children *)
                        collect_children (child_entry :: acc) rest
              in
              Some (collect_children [] rest)
          | _ -> find_parent (idx + 1) rest
    in
    find_parent 0 entries
  in
  
  (* For LINKAGE SECTION 01-level items, get children from the appropriate record *)
  let linkage_record_entries = 
    List.find_opt (fun (name, _, _) -> name = item_name) data_div.linkage_records 
  in
  match linkage_record_entries with
  | Some (_, _, entries) -> entries
  | None ->
    (* Search in all sections *)
    match find_children_in_section data_div.working_storage with
    | Some children -> children
    | None ->
        (* Search in linkage records *)
        let rec search_linkage_records = function
          | [] -> []
          | (_, _, entries) :: rest ->
              match find_children_in_section entries with
              | Some children -> children
              | None -> search_linkage_records rest
        in
        search_linkage_records data_div.linkage_records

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
