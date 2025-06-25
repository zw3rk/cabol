(* Diagnostic creation and management *)

open Lsp.Types

(* Convert parser error to diagnostics *)
let diagnostics_from_parse_error (error_msg : string) (loc : Cabol_common.Ast.loc) : Diagnostic.t =
  Lsp_protocol.diagnostic_of_error error_msg loc

(* Create diagnostics from parsing result *)
let create_diagnostics content =
  try
    let lexbuf = Lexing.from_string content in
    let _ = Cabol_parser.Parser.program Cabol_parser.Lexer.token lexbuf in
    [] (* No errors *)
  with
  | Cabol_parser.Lexer.Error (msg, loc) ->
      [diagnostics_from_parse_error msg loc]
  | Cabol_parser.Parser.Error ->
      let loc = Cabol_common.Ast.loc_of_lexbuf (Lexing.from_string content) in
      [diagnostics_from_parse_error "Syntax error" loc]
  | Failure msg ->
      (* Try to extract location from error message if possible *)
      let loc = Cabol_common.Ast.dummy_loc in
      [diagnostics_from_parse_error msg loc]

(* Semantic validation diagnostics *)
let validate_semantics (ast : Cabol_parser.Ast.program) : Diagnostic.t list =
  let diagnostics = ref [] in
  
  (* Check for duplicate symbols *)
  let symbols = Lsp_utils.extract_symbols ast in
  let symbol_table = Hashtbl.create 100 in
  
  List.iter (fun sym ->
    match Hashtbl.find_opt symbol_table sym.Lsp_state.name with
    | Some prev_loc ->
        let msg = Printf.sprintf "Duplicate definition of '%s'" sym.name in
        let diag = Lsp_protocol.diagnostic_of_error msg sym.loc in
        let diag = Diagnostic.set_severity diag DiagnosticSeverity.Error in
        diagnostics := diag :: !diagnostics
    | None ->
        Hashtbl.add symbol_table sym.name sym.loc
  ) symbols;
  
  (* Check for undefined references *)
  let check_undefined_ident ident =
    let name = match ident with
      | Cabol_parser.Ast.SimpleIdentifier (n, loc) -> Some (n, loc)
      | Cabol_parser.Ast.QualifiedIdentifier (field, _, loc) -> Some (field, loc)
    in
    match name with
    | Some (n, loc) when not (Hashtbl.mem symbol_table n) ->
        (* Check if it's a built-in or keyword *)
        let keywords = ["DATUM-RECORD"; "REDEEMER-RECORD"; "SCRIPT-CONTEXT-RECORD"] in
        if not (List.mem n keywords) then
          let msg = Printf.sprintf "Undefined identifier '%s'" n in
          let diag = Lsp_protocol.diagnostic_of_error msg loc in
          let diag = Diagnostic.set_severity diag DiagnosticSeverity.Warning in
          diagnostics := diag :: !diagnostics
    | _ -> ()
  in
  
  (* Walk the AST looking for identifier usage *)
  let rec check_expr expr =
    match expr with
    | Cabol_parser.Ast.Identifier ident -> check_undefined_ident ident
    | Cabol_parser.Ast.BinaryOp (_, e1, e2, _) -> check_expr e1; check_expr e2
    | Cabol_parser.Ast.UnaryOp (_, e, _) -> check_expr e
    | Cabol_parser.Ast.FunctionCall (_, args, _) -> List.iter check_expr args
    | _ -> ()
  in
  
  let rec check_stmt stmt =
    match stmt with
    | Cabol_parser.Ast.Move (src, dst, _) ->
        check_undefined_ident src; check_undefined_ident dst
    | Cabol_parser.Ast.Compute (dst, expr, _, _) ->
        check_undefined_ident dst; check_expr expr
    | Cabol_parser.Ast.If (_, then_stmts, else_stmts, _) ->
        List.iter check_stmt then_stmts;
        List.iter check_stmt else_stmts
    | _ -> () (* TODO: Add more statement checks *)
  in
  
  let check_paragraph para =
    List.iter check_stmt para.Cabol_parser.Ast.statements
  in
  
  let check_division div =
    match div with
    | Cabol_parser.Ast.ProcedureDivision paras ->
        List.iter check_paragraph paras
    | _ -> ()
  in
  
  List.iter check_division ast.divisions;
  !diagnostics

(* Create all diagnostics for a document *)
let analyze_document content =
  let parse_diagnostics = create_diagnostics content in
  match parse_diagnostics with
  | [] ->
      (* No parse errors, try semantic analysis *)
      (try
        let lexbuf = Lexing.from_string content in
        let ast = Cabol_parser.Parser.program Cabol_parser.Lexer.token lexbuf in
        let semantic_diagnostics = validate_semantics ast in
        (Some ast, semantic_diagnostics)
      with _ -> (None, []))
  | _ ->
      (* Parse errors present, skip semantic analysis *)
      (None, parse_diagnostics)