(* Analysis Engine for CABOL LSP Server
   
   This module provides semantic analysis capabilities for CABOL programs.
   It integrates with the parser, builds symbol tables, and provides
   information for LSP features like go-to-definition and find-references.
*)

open Ast

(* Symbol information *)
type symbol_kind =
  | Variable
  | Function
  | Parameter
  | Field
  | Module

type symbol_info = {
  name : string;
  kind : symbol_kind;
  typ : string option; (* Type information - to be implemented *)
  definition_span : Span_final_complete.t;
  references : Span_final_complete.t list ref;
  scope : scope;
}

and scope = {
  parent : scope option;
  symbols : (string, symbol_info) Hashtbl.t;
  mutable children : scope list;
}

(* Analysis result for a program *)
type analysis_result = {
  program : program;
  global_scope : scope;
  diagnostics : Diagnostics.t list;
  symbol_at_position : (int * int, symbol_info) Hashtbl.t;  (* (line, col) -> symbol *)
}

(* Create a new scope *)
let create_scope parent =
  let scope = {
    parent;
    symbols = Hashtbl.create 16;
    children = [];
  } in
  (match parent with
   | Some p -> p.children <- scope :: p.children
   | None -> ());
  scope

(* Add a symbol to a scope *)
let add_symbol scope name kind typ span =
  let symbol = {
    name;
    kind;
    typ;
    definition_span = span;
    references = ref [];
    scope;
  } in
  Hashtbl.replace scope.symbols name symbol;
  symbol

(* Look up a symbol in scope chain *)
let rec lookup_symbol scope name =
  match Hashtbl.find_opt scope.symbols name with
  | Some sym -> Some sym
  | None ->
      match scope.parent with
      | Some parent -> lookup_symbol parent name
      | None -> None

(* Add a reference to a symbol *)
let add_reference symbol span =
  symbol.references := span :: !(symbol.references)

(* Analyze a type expression *)
let rec analyze_type scope = function
  | TInt _ | TBool _ | TString _ | TByteString _ | TUnit _ -> []
  | TList (t, _) -> analyze_type scope t
  | TFunction (params, ret, _) ->
      List.concat_map (analyze_type scope) params @ analyze_type scope ret
  | TTuple (types, _) ->
      List.concat_map (analyze_type scope) types
  | TRecord (fields, _) ->
      List.concat_map (fun (_, t, _) -> analyze_type scope t) fields
  | TVariant (variants, _) ->
      List.concat_map (fun (_, opt_t, _) ->
        match opt_t with
        | Some t -> analyze_type scope t
        | None -> []
      ) variants

(* Analyze a pattern and add bindings to scope *)
let rec analyze_pattern scope pattern =
  match pattern with
  | PVar (name, span) ->
      let sym = add_symbol scope name Variable None span in
      [sym]
  | PWildcard _ -> []
  | PTuple (patterns, _) ->
      List.concat_map (analyze_pattern scope) patterns
  | PConstructor (_, opt_pat, _) ->
      (match opt_pat with
       | Some pat -> analyze_pattern scope pat
       | None -> [])

(* Analyze an expression *)
let rec analyze_expr scope expr diagnostics =
  match expr with
  | EVar (name, span) ->
      (match lookup_symbol scope name with
       | Some sym ->
           add_reference sym span;
           diagnostics
       | None ->
           let diag = Diagnostics.undefined_variable name span in
           diag :: diagnostics)
  
  | EInt _ | EBool _ | EString _ | EByteString _ | EUnit _ ->
      diagnostics
  
  | EBinOp (left, _, right, _) ->
      let diagnostics = analyze_expr scope left diagnostics in
      analyze_expr scope right diagnostics
  
  | EUnOp (_, expr, _) ->
      analyze_expr scope expr diagnostics
  
  | EIf (cond, then_expr, else_expr, _) ->
      let diagnostics = analyze_expr scope cond diagnostics in
      let diagnostics = analyze_expr scope then_expr diagnostics in
      analyze_expr scope else_expr diagnostics
  
  | ELet (pattern, value, body, _) ->
      let diagnostics = analyze_expr scope value diagnostics in
      let let_scope = create_scope (Some scope) in
      let _ = analyze_pattern let_scope pattern in
      analyze_expr let_scope body diagnostics
  
  | ELambda (params, body, _) ->
      let lambda_scope = create_scope (Some scope) in
      List.iter (fun (name, typ_opt, span) ->
        add_symbol lambda_scope name Parameter typ_opt span |> ignore
      ) params;
      analyze_expr lambda_scope body diagnostics
  
  | EApp (func, args, _) ->
      let diagnostics = analyze_expr scope func diagnostics in
      List.fold_left (fun diags arg ->
        analyze_expr scope arg diags
      ) diagnostics args
  
  | ETuple (exprs, _) ->
      List.fold_left (fun diags expr ->
        analyze_expr scope expr diags
      ) diagnostics exprs
  
  | EList (exprs, _) ->
      List.fold_left (fun diags expr ->
        analyze_expr scope expr diags
      ) diagnostics exprs
  
  | ERecord (fields, _) ->
      List.fold_left (fun diags (_, expr, _) ->
        analyze_expr scope expr diags
      ) diagnostics fields
  
  | EFieldAccess (expr, _, _) ->
      analyze_expr scope expr diagnostics
  
  | EMatch (expr, cases, _) ->
      let diagnostics = analyze_expr scope expr diagnostics in
      List.fold_left (fun diags (pattern, guard_opt, body) ->
        let case_scope = create_scope (Some scope) in
        let _ = analyze_pattern case_scope pattern in
        let diags = match guard_opt with
          | Some guard -> analyze_expr case_scope guard diags
          | None -> diags
        in
        analyze_expr case_scope body diags
      ) diagnostics cases
  
  | ESequence (exprs, _) ->
      List.fold_left (fun diags expr ->
        analyze_expr scope expr diags
      ) diagnostics exprs
  
  | EError _ ->
      diagnostics

(* Analyze a statement *)
let rec analyze_stmt scope stmt diagnostics =
  match stmt with
  | SLet (name, params, typ_opt, body, span) ->
      let sym = add_symbol scope name Function typ_opt span in
      let func_scope = create_scope (Some scope) in
      List.iter (fun (param_name, param_typ, param_span) ->
        add_symbol func_scope param_name Parameter param_typ param_span |> ignore
      ) params;
      analyze_expr func_scope body diagnostics
  
  | SType (name, typ, span) ->
      add_symbol scope name Module None span |> ignore;
      analyze_type scope typ @ diagnostics
  
  | SOpen (_, _) ->
      (* TODO: Handle module imports *)
      diagnostics
  
  | SExternal (name, typ, _, span) ->
      add_symbol scope name Function (Some typ) span |> ignore;
      analyze_type scope typ @ diagnostics

(* Analyze a declaration *)
let analyze_decl scope decl diagnostics =
  match decl with
  | DStatement stmt -> analyze_stmt scope stmt diagnostics
  | DExpression expr -> analyze_expr scope expr diagnostics

(* Analyze a program *)
let analyze_program program =
  let global_scope = create_scope None in
  let diagnostics = [] in
  
  (* Add built-in functions to global scope *)
  let builtins = [
    ("trace", TFunction ([TString Unknown], TUnit Unknown, Unknown));
    ("error", TFunction ([TString Unknown], TUnit Unknown, Unknown));
    (* Add more built-ins as needed *)
  ] in
  
  List.iter (fun (name, typ) ->
    add_symbol global_scope name Function (Some typ) Span_final_complete.Unknown |> ignore
  ) builtins;
  
  (* Analyze all declarations *)
  let diagnostics = List.fold_left (fun diags decl ->
    analyze_decl global_scope decl diags
  ) diagnostics program.declarations in
  
  (* Build position map for quick symbol lookup *)
  let symbol_at_position = Hashtbl.create 256 in
  (* TODO: Populate symbol_at_position based on spans *)
  
  {
    program;
    global_scope;
    diagnostics;
    symbol_at_position;
  }

(* Find symbol at a given position *)
let find_symbol_at_position analysis_result doc position =
  match Document_manager.position_to_offset doc position with
  | Some offset ->
      (* TODO: Implement proper position-based symbol lookup using spans *)
      None
  | None -> None

(* Get all references to a symbol *)
let get_symbol_references symbol =
  symbol.definition_span :: !(symbol.references)

(* Get hover information for a symbol *)
let get_hover_info symbol =
  let kind_str = match symbol.kind with
    | Variable -> "variable"
    | Function -> "function"
    | Parameter -> "parameter"
    | Field -> "field"
    | Module -> "module"
  in
  let type_str = match symbol.typ with
    | Some t -> Printf.sprintf " : %s" (Ast_printer.string_of_type t)
    | None -> ""
  in
  Printf.sprintf "%s %s%s" kind_str symbol.name type_str