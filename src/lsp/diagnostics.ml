(* Diagnostic creation and management *)

open Lsp.Types
open Cabol_common

(* Convert parser error to diagnostics *)
let diagnostics_from_parse_error (error : Cabol_parser.Parse.parse_error) : Diagnostic.t =
  let loc = {
    Ast.filename = error.filename;
    line_start = error.line;
    line_end = error.line;
    col_start = error.column;
    col_end = error.column + 1;  (* Assume single character for now *)
  } in
  let range = Lsp_protocol.ast_loc_to_range loc in
  let severity = DiagnosticSeverity.Error in
  Diagnostic.create ()
    ~range
    ~severity
    ~source:"cabol"
    ~message:error.message

(* Create diagnostics from parsing result *)
let create_diagnostics ~filename content =
  try
    match Cabol_parser.Parse.parse_string ~filename content with
    | Ok _prog -> []  (* No parse errors *)
    | Error err -> [diagnostics_from_parse_error err]
  with
  | Cabol_parser.Parse.ParseError err ->
      [diagnostics_from_parse_error err]
  | e ->
      (* Generic error *)
      let loc = {
        Ast.filename = filename;
        line_start = 1;
        line_end = 1;
        col_start = 1;
        col_end = 1;
      } in
      let range = Lsp_protocol.ast_loc_to_range loc in
      [Diagnostic.create ()
        ~range
        ~severity:DiagnosticSeverity.Error
        ~source:"cabol"
        ~message:(Printexc.to_string e)]

(* Semantic validation diagnostics *)
let validate_semantics (prog : Ast.program) : Diagnostic.t list =
  let diagnostics = ref [] in
  
  (* Helper to add a diagnostic *)
  let add_diagnostic severity loc message =
    let range = Lsp_protocol.ast_loc_to_range loc in
    let diag = Diagnostic.create ()
      ~range
      ~severity
      ~source:"cabol"
      ~message
    in
    diagnostics := diag :: !diagnostics
  in
  
  (* Check for duplicate symbols *)
  let symbols = Lsp_utils.extract_symbols prog in
  let symbol_table = Hashtbl.create 100 in
  
  List.iter (fun (sym : Lsp_types.symbol_info) ->
    match Hashtbl.find_opt symbol_table sym.name with
    | Some _prev_sym ->
        (* Extract location from the new symbol *)
        let Location.{ range; _ } = sym.definition_loc in
        let loc = {
          Ast.filename = "";
          line_start = range.start.line + 1;
          line_end = range.end_.line + 1;
          col_start = range.start.character + 1;
          col_end = range.end_.character + 1;
        } in
        add_diagnostic DiagnosticSeverity.Error loc 
          (Printf.sprintf "Duplicate definition of '%s'" sym.name)
    | None ->
        Hashtbl.add symbol_table sym.name sym
  ) symbols;
  
  (* Check for undefined references *)
  let check_undefined_ident name loc =
    if not (Hashtbl.mem symbol_table name) then
      (* Check if it's a built-in or keyword *)
      let builtins = [
        "DATUM-RECORD"; "REDEEMER-RECORD"; "SCRIPT-CONTEXT-RECORD";
        "TRUE"; "FALSE"; "SPACES"; "ZEROS"; "ZEROES"; "LOW-VALUES"; "HIGH-VALUES"
      ] in
      if not (List.mem name builtins) then
        add_diagnostic DiagnosticSeverity.Warning loc
          (Printf.sprintf "Undefined identifier '%s'" name)
  in
  
  (* Check operand for undefined references *)
  let rec check_operand loc = function
    | Ast.OpIdentifier id -> check_undefined_ident id loc
    | Ast.OpQualified (field, _record) -> check_undefined_ident field loc
    | Ast.OpQualifiedMulti (field, _groups) -> check_undefined_ident field loc
    | Ast.OpArrayAccess (arr, indices) -> 
        check_undefined_ident arr loc;
        List.iter (check_operand loc) indices
    | Ast.OpQualifiedArray (field, _record, indices) ->
        check_undefined_ident field loc;
        List.iter (check_operand loc) indices
    | Ast.OpFunctionCall (func, args) ->
        check_undefined_ident func loc;
        List.iter (check_operand loc) args
    | Ast.OpLiteral _ | Ast.OpInteger _ -> ()
  in
  
  (* Check arithmetic expression - receives a node *)
  let rec check_arith_expr_node (expr_node : Ast.arithmetic_expr Ast.node) =
    match expr_node.Ast.node with
    | Ast.AEOperand op -> check_operand expr_node.Ast.loc op
    | Ast.AEBinary (left, _, right) ->
        check_arith_expr_node left;
        check_arith_expr_node right
  in
  
  (* Check condition *)
  let rec check_condition (cond : Ast.condition Ast.node) =
    match cond.Ast.node with
    | Ast.CondCompare (left, _, right) ->
        check_arith_expr_node left;
        check_arith_expr_node right
    | Ast.CondIdentifier (id, _cond_name) ->
        check_undefined_ident id cond.Ast.loc
    | Ast.CondQualified (_cond_name, field, _record) ->
        check_undefined_ident field cond.Ast.loc
    | Ast.CondContains (list, item) ->
        check_undefined_ident list cond.Ast.loc;
        check_undefined_ident item cond.Ast.loc
    | Ast.CondContainsOp (list, op) ->
        check_undefined_ident list cond.Ast.loc;
        check_operand cond.Ast.loc op
    | Ast.CondIn (op, arr) ->
        check_operand cond.Ast.loc op;
        check_undefined_ident arr cond.Ast.loc
    | Ast.CondNot c -> check_condition c
    | Ast.CondAnd (c1, c2) | Ast.CondOr (c1, c2) ->
        check_condition c1;
        check_condition c2
    | Ast.CondTrue | Ast.CondFalse -> ()
  in
  
  (* Check statement *)
  let rec check_statement (stmt : Ast.statement Ast.node) =
    match stmt.Ast.node with
    | Ast.IfStmt { condition; then_stmts; else_stmts } ->
        check_condition condition;
        List.iter check_statement then_stmts;
        Option.iter (List.iter check_statement) else_stmts
    | Ast.EvaluateStmt { expr; when_clauses; when_other } ->
        check_undefined_ident expr stmt.Ast.loc;
        List.iter (fun (value_cond, stmts) ->
          (match value_cond.Ast.node with
           | Ast.ValueCond op -> check_operand value_cond.Ast.loc op
           | Ast.Condition c -> check_condition c
           | Ast.RangeCond (low, high) ->
               check_operand value_cond.Ast.loc low;
               check_operand value_cond.Ast.loc high);
          List.iter check_statement stmts
        ) when_clauses;
        Option.iter (List.iter check_statement) when_other
    | Ast.PerformStmt perform -> (
        match perform with
        | Ast.PerformParagraph para ->
            check_undefined_ident para stmt.Ast.loc
        | Ast.PerformThru { from_para; to_para } ->
            check_undefined_ident from_para stmt.Ast.loc;
            check_undefined_ident to_para stmt.Ast.loc
        | Ast.PerformVarying { varying; from; by; until; body } ->
            check_undefined_ident varying stmt.Ast.loc;
            check_operand from.loc from.node;
            check_operand by.loc by.node;
            check_condition until;
            List.iter check_statement body
        | Ast.PerformUntil { until; body } ->
            check_condition until;
            List.iter check_statement body)
    (* PerformInline and PerformParagraph removed from AST *)
    | Ast.MoveCorresponding (src, dest) ->
        check_undefined_ident src stmt.Ast.loc;
        check_undefined_ident dest stmt.Ast.loc
    | Ast.MoveStmt (src, dst) ->
        check_operand src.loc src.node;
        check_operand stmt.Ast.loc dst
    | Ast.AddStmt { source; dest; on_size_error; not_on_size_error } ->
        check_operand source.loc source.node;
        check_operand stmt.Ast.loc dest;
        Option.iter (List.iter check_statement) on_size_error;
        Option.iter (List.iter check_statement) not_on_size_error
    | Ast.SubtractStmt { source; dest; on_size_error; not_on_size_error } ->
        check_operand source.loc source.node;
        check_operand stmt.Ast.loc dest;
        Option.iter (List.iter check_statement) on_size_error;
        Option.iter (List.iter check_statement) not_on_size_error
    | Ast.ComputeStmt { dest; expr; on_size_error; not_on_size_error } ->
        check_undefined_ident dest stmt.Ast.loc;
        check_arith_expr_node expr;
        Option.iter (List.iter check_statement) on_size_error;
        Option.iter (List.iter check_statement) not_on_size_error
    | Ast.DisplayStmt op ->
        check_operand stmt.Ast.loc op
    | Ast.AcceptStmt -> ()
    | Ast.ValidateStmt vtype ->
        (match vtype with
         | Ast.ValidateSignature id | Ast.ValidateTimeAfter id | Ast.ValidateTimeBefore id -> 
             check_undefined_ident id stmt.Ast.loc)
    | Ast.AssertStmt atype ->
        (match atype with
         | Ast.AssertOutputHasValue (_, id) | Ast.AssertOutputHasDatum (_, id) 
         | Ast.AssertOutputMatches (_, id) | Ast.AssertMintedValue id -> 
             check_undefined_ident id stmt.Ast.loc)
    | Ast.InspectStmt { target; tallying; for_what } ->
        check_undefined_ident target stmt.Ast.loc;
        check_undefined_ident tallying stmt.Ast.loc;
        (match for_what with
         | Ast.InspectIdentifier id | Ast.InspectAnyAsset id | Ast.InspectAll id ->
             check_undefined_ident id stmt.Ast.loc)
    | Ast.InspectReplacingStmt { target; search; replacement; _ } ->
        check_undefined_ident target stmt.Ast.loc;
        check_operand stmt.Ast.loc search;
        check_operand stmt.Ast.loc replacement
    | Ast.RejectStmt _ -> ()
    | Ast.GobackStmt opt_op ->
        Option.iter (fun op -> check_operand stmt.Ast.loc op) opt_op
    | Ast.StringStmt s ->
        List.iter (fun (op, _) -> check_operand stmt.Ast.loc op) s.sources;
        check_undefined_ident s.target stmt.Ast.loc
    | Ast.UnstringStmt u ->
        check_operand stmt.Ast.loc u.source;
        List.iter (fun op -> check_operand stmt.Ast.loc op) u.delimiters;
        List.iter (fun id -> check_undefined_ident id stmt.Ast.loc) u.targets
    | Ast.SetStmt s ->
        (match s with
         | Ast.SetIndex (id, op) ->
             check_undefined_ident id stmt.Ast.loc;
             check_operand stmt.Ast.loc op
         | Ast.SetCondition (id, _) ->
             check_undefined_ident id stmt.Ast.loc)
    | Ast.SearchStmt s ->
        (match s with
         | Ast.SearchBasic { table_name; varying; when_clauses; _ } ->
             check_undefined_ident table_name stmt.Ast.loc;
             Option.iter (fun v -> check_undefined_ident v stmt.Ast.loc) varying;
             List.iter (fun (cond, _) -> check_condition cond) when_clauses
         | Ast.SearchAll { table_name; when_clause = (cond, _); _ } ->
             check_undefined_ident table_name stmt.Ast.loc;
             check_condition cond)
    | Ast.CallStmt c ->
        (match c.call_target with
         | Ast.CallIdentifier id -> check_undefined_ident id stmt.Ast.loc
         | Ast.CallLiteral _ -> ());
        List.iter (check_operand stmt.Ast.loc) c.using_params;
        Option.iter (fun id -> check_undefined_ident id stmt.Ast.loc) c.returning
    | Ast.ExitPerformStmt | Ast.ContinueStmt -> ()
  in
  
  (* Check all paragraphs *)
  List.iter (fun (para : Ast.paragraph Ast.node) ->
    List.iter (fun sentence ->
      List.iter check_statement sentence
    ) para.Ast.node.sentences
  ) prog.procedure.Ast.node.paragraphs;
  
  (* Add contract-specific validations *)
  
  (* Check that END CONTRACT name matches CONTRACT-ID. We don't yet
     carry a dedicated location for END CONTRACT in the AST, so
     attribute the diagnostic to the CONTRACT-ID line — that's
     where the user named the contract and is the easiest place to
     reconcile. Better than the previous [Ast.dummy_loc] which
     pointed at 0:0. *)
  if prog.end_contract_name <> prog.identification.Ast.node.contract_id then
    add_diagnostic DiagnosticSeverity.Error prog.identification.Ast.loc
      (Printf.sprintf "END CONTRACT name '%s' does not match CONTRACT-ID '%s'"
        prog.end_contract_name prog.identification.Ast.node.contract_id);
  
  (* Check that the procedure division has at least one paragraph.
     We do NOT require the entry paragraph to be named "MAIN" — the
     CPS transform treats the FIRST paragraph as the entry point
     regardless of name, and contracts in this repo use MAIN-LOGIC,
     VALIDATE-MINING, etc. The earlier "MAIN literal required"
     check produced a false-positive on every well-formed
     contract. *)
  if prog.procedure.Ast.node.paragraphs = [] then
    add_diagnostic DiagnosticSeverity.Error prog.procedure.Ast.loc
      "PROCEDURE DIVISION must contain at least one paragraph";

  List.rev !diagnostics

(* Create all diagnostics for a document *)
let analyze_document ~filename content =
  let parse_diagnostics = create_diagnostics ~filename content in
  match parse_diagnostics with
  | [] ->
      (* No parse errors, try semantic analysis *)
      (try
        match Cabol_parser.Parse.parse_string ~filename content with
        | Ok prog ->
            let semantic_diagnostics = validate_semantics prog in
            (Some prog, semantic_diagnostics)
        | Error _ -> (None, [])
      with _ -> (None, []))
  | _ ->
      (* Parse errors present, skip semantic analysis *)
      (None, parse_diagnostics)