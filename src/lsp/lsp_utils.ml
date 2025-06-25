(* AST analysis utilities for LSP *)

open Cabol_parser.Ast
open Lsp_state

(* Extract symbols from AST *)
let extract_symbols (prog : program) : symbol_info list =
  let symbols = ref [] in
  
  (* Add a symbol *)
  let add_symbol name kind loc detail =
    symbols := { name; kind = Lsp_protocol.symbol_kind_of_ast_node kind; loc; detail } :: !symbols
  in
  
  (* Extract from data description *)
  let rec extract_data_desc desc =
    match desc with
    | DataItem { level; name; picture; occurs; loc; _ } ->
        let detail = 
          match picture with
          | Some pic -> Some (Printf.sprintf "PIC %s" pic)
          | None -> None
        in
        add_symbol name `DataItem loc detail;
        (* TODO: Handle nested items *)
        ()
    | ConditionItem { level; name; values; loc } ->
        let detail = Some (Printf.sprintf "Condition with %d values" (List.length values)) in
        add_symbol name `Condition loc detail
    | FillerItem _ -> ()
  in
  
  (* Extract from statement *)
  let rec extract_stmt stmt =
    match stmt with
    | Move _ | Add _ | Subtract _ | Multiply _ | Divide _ | Compute _ 
    | Display _ | Accept _ | Perform _ | If _ | Evaluate _ | GoBack _ 
    | RejectTransaction _ | ValidateSignature _ -> ()
    (* Statements don't define symbols, only use them *)
  in
  
  (* Extract from paragraph *)
  let extract_paragraph para =
    add_symbol para.name `Paragraph para.loc None;
    List.iter extract_stmt para.statements
  in
  
  (* Extract from section *)
  let extract_section sec =
    match sec with
    | WorkingStorageSection items ->
        List.iter extract_data_desc items
    | LinkageSection items ->
        List.iter extract_data_desc items
    | _ -> ()
  in
  
  (* Extract from division *)
  let extract_division div =
    match div with
    | IdentificationDivision { contract_id; author; version; loc } ->
        add_symbol contract_id `Contract loc 
          (Some (match author, version with
                 | Some a, Some v -> Printf.sprintf "Author: %s, Version: %s" a v
                 | Some a, None -> Printf.sprintf "Author: %s" a
                 | None, Some v -> Printf.sprintf "Version: %s" v
                 | None, None -> ""))
    | EnvironmentDivision _ -> ()
    | DataDivision sections ->
        List.iter extract_section sections
    | ProcedureDivision paras ->
        List.iter extract_paragraph paras
  in
  
  (* Process the program *)
  List.iter extract_division prog.divisions;
  List.rev !symbols

(* Find all references to a symbol *)
let find_references (prog : program) (symbol_name : string) : Cabol_common.Ast.loc list =
  let refs = ref [] in
  
  (* Check identifier usage *)
  let check_ident ident =
    match ident with
    | SimpleIdentifier (name, loc) when name = symbol_name ->
        refs := loc :: !refs
    | QualifiedIdentifier (field, record, loc) when field = symbol_name || record = symbol_name ->
        refs := loc :: !refs
    | _ -> ()
  in
  
  (* Check expression for identifiers *)
  let rec check_expr expr =
    match expr with
    | Identifier ident -> check_ident ident
    | Literal _ -> ()
    | BinaryOp (_, e1, e2, _) -> check_expr e1; check_expr e2
    | UnaryOp (_, e, _) -> check_expr e
    | FunctionCall (_, args, _) -> List.iter check_expr args
  in
  
  (* Check statement for identifiers *)
  let rec check_stmt stmt =
    match stmt with
    | Move (src, dst, _) ->
        check_ident src; check_ident dst
    | Add (items, dst, _, _) ->
        List.iter check_ident items;
        (match dst with Some id -> check_ident id | None -> ())
    | Subtract (items, dst, _, _) ->
        List.iter check_ident items;
        (match dst with Some id -> check_ident id | None -> ())
    | Multiply (i1, i2, dst, _, _) ->
        check_ident i1; check_ident i2;
        (match dst with Some id -> check_ident id | None -> ())
    | Divide (i1, i2, dst, _, _, _) ->
        check_ident i1; check_ident i2;
        (match dst with Some id -> check_ident id | None -> ())
    | Compute (dst, expr, _, _) ->
        check_ident dst; check_expr expr
    | Display (items, _) ->
        List.iter check_ident items
    | Accept (dst, _) ->
        check_ident dst
    | Perform (Paragraph (name, loc)) when name = symbol_name ->
        refs := loc :: !refs
    | Perform (Loop { statements; _ }) ->
        List.iter check_stmt statements
    | If (cond, then_stmts, else_stmts, _) ->
        check_condition cond;
        List.iter check_stmt then_stmts;
        List.iter check_stmt else_stmts
    | Evaluate (subj, whens, _) ->
        check_ident subj;
        List.iter (fun (_, stmts) -> List.iter check_stmt stmts) whens
    | GoBack (ret, _) ->
        (match ret with Some id -> check_ident id | None -> ())
    | RejectTransaction _ -> ()
    | ValidateSignature (ident, _) ->
        check_ident ident
  
  and check_condition cond =
    match cond with
    | Comparison (i1, _, i2, _) ->
        check_ident i1; check_ident i2
    | Not (c, _) -> check_condition c
    | And (c1, c2, _) | Or (c1, c2, _) ->
        check_condition c1; check_condition c2
  in
  
  (* Check paragraph *)
  let check_paragraph para =
    if para.name = symbol_name then
      refs := para.loc :: !refs;
    List.iter check_stmt para.statements
  in
  
  (* Check data description *)
  let rec check_data_desc desc =
    match desc with
    | DataItem { name; loc; _ } when name = symbol_name ->
        refs := loc :: !refs
    | ConditionItem { name; loc; _ } when name = symbol_name ->
        refs := loc :: !refs
    | _ -> ()
  in
  
  (* Check section *)
  let check_section sec =
    match sec with
    | WorkingStorageSection items | LinkageSection items ->
        List.iter check_data_desc items
    | _ -> ()
  in
  
  (* Check division *)
  let check_division div =
    match div with
    | DataDivision sections ->
        List.iter check_section sections
    | ProcedureDivision paras ->
        List.iter check_paragraph paras
    | _ -> ()
  in
  
  (* Process the program *)
  List.iter check_division prog.divisions;
  List.rev !refs

(* Find symbol definition *)
let find_definition (prog : program) (symbol_name : string) : Cabol_common.Ast.loc option =
  let symbols = extract_symbols prog in
  match List.find_opt (fun s -> s.name = symbol_name) symbols with
  | Some sym -> Some sym.loc
  | None -> None