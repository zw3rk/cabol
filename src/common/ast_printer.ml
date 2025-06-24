(* AST Pretty Printer for CABOL
   
   This module provides functions to convert AST nodes to human-readable strings.
   It's used by the LSP server for hover information and other display purposes.
*)

open Ast

(* Convert a type to a string representation *)
let rec string_of_type = function
  | TInt _ -> "Int"
  | TBool _ -> "Bool"
  | TString _ -> "String"
  | TByteString _ -> "ByteString"
  | TUnit _ -> "Unit"
  | TList (t, _) -> Printf.sprintf "[%s]" (string_of_type t)
  | TFunction (params, ret, _) ->
      let param_strs = List.map string_of_type params in
      Printf.sprintf "(%s) -> %s" 
        (String.concat ", " param_strs) 
        (string_of_type ret)
  | TTuple (types, _) ->
      let type_strs = List.map string_of_type types in
      Printf.sprintf "(%s)" (String.concat ", " type_strs)
  | TRecord (fields, _) ->
      let field_strs = List.map (fun (name, t, _) ->
        Printf.sprintf "%s: %s" name (string_of_type t)
      ) fields in
      Printf.sprintf "{ %s }" (String.concat "; " field_strs)
  | TVariant (variants, _) ->
      let variant_strs = List.map (fun (name, opt_t, _) ->
        match opt_t with
        | Some t -> Printf.sprintf "%s(%s)" name (string_of_type t)
        | None -> name
      ) variants in
      String.concat " | " variant_strs

(* Convert a binary operator to a string *)
let string_of_binop = function
  | Add -> "+"
  | Sub -> "-"
  | Mul -> "*"
  | Div -> "/"
  | Mod -> "%"
  | Eq -> "=="
  | Neq -> "!="
  | Lt -> "<"
  | Gt -> ">"
  | Le -> "<="
  | Ge -> ">="
  | And -> "&&"
  | Or -> "||"
  | Append -> "++"

(* Convert a unary operator to a string *)
let string_of_unop = function
  | Not -> "!"
  | Neg -> "-"

(* Convert a pattern to a string *)
let rec string_of_pattern = function
  | PVar (name, _) -> name
  | PWildcard _ -> "_"
  | PTuple (patterns, _) ->
      let pat_strs = List.map string_of_pattern patterns in
      Printf.sprintf "(%s)" (String.concat ", " pat_strs)
  | PConstructor (name, opt_pat, _) ->
      match opt_pat with
      | Some pat -> Printf.sprintf "%s(%s)" name (string_of_pattern pat)
      | None -> name

(* Convert an expression to a string (simplified) *)
let rec string_of_expr = function
  | EVar (name, _) -> name
  | EInt (n, _) -> string_of_int n
  | EBool (b, _) -> string_of_bool b
  | EString (s, _) -> Printf.sprintf "\"%s\"" s
  | EByteString (bs, _) -> Printf.sprintf "#%s" bs
  | EUnit _ -> "()"
  | EBinOp (left, op, right, _) ->
      Printf.sprintf "(%s %s %s)"
        (string_of_expr left)
        (string_of_binop op)
        (string_of_expr right)
  | EUnOp (op, expr, _) ->
      Printf.sprintf "%s%s"
        (string_of_unop op)
        (string_of_expr expr)
  | EIf (cond, then_expr, else_expr, _) ->
      Printf.sprintf "if %s then %s else %s"
        (string_of_expr cond)
        (string_of_expr then_expr)
        (string_of_expr else_expr)
  | ELet (pattern, value, body, _) ->
      Printf.sprintf "let %s = %s in %s"
        (string_of_pattern pattern)
        (string_of_expr value)
        (string_of_expr body)
  | ELambda (params, body, _) ->
      let param_strs = List.map (fun (name, _, _) -> name) params in
      Printf.sprintf "\\%s -> %s"
        (String.concat " " param_strs)
        (string_of_expr body)
  | EApp (func, args, _) ->
      Printf.sprintf "%s(%s)"
        (string_of_expr func)
        (String.concat ", " (List.map string_of_expr args))
  | ETuple (exprs, _) ->
      Printf.sprintf "(%s)"
        (String.concat ", " (List.map string_of_expr exprs))
  | EList (exprs, _) ->
      Printf.sprintf "[%s]"
        (String.concat ", " (List.map string_of_expr exprs))
  | ERecord (fields, _) ->
      let field_strs = List.map (fun (name, expr, _) ->
        Printf.sprintf "%s = %s" name (string_of_expr expr)
      ) fields in
      Printf.sprintf "{ %s }" (String.concat "; " field_strs)
  | EFieldAccess (expr, field, _) ->
      Printf.sprintf "%s.%s" (string_of_expr expr) field
  | EMatch (expr, cases, _) ->
      Printf.sprintf "match %s with ..." (string_of_expr expr)
  | ESequence (exprs, _) ->
      String.concat "; " (List.map string_of_expr exprs)
  | EError (msg, _) ->
      Printf.sprintf "error(%s)" msg

(* Convert a statement to a string (simplified) *)
let string_of_stmt = function
  | SLet (name, params, typ_opt, body, _) ->
      let param_strs = List.map (fun (pname, _, _) -> pname) params in
      let type_str = match typ_opt with
        | Some t -> Printf.sprintf " : %s" (string_of_type t)
        | None -> ""
      in
      Printf.sprintf "let %s %s%s = %s"
        name
        (String.concat " " param_strs)
        type_str
        (string_of_expr body)
  | SType (name, typ, _) ->
      Printf.sprintf "type %s = %s" name (string_of_type typ)
  | SOpen (path, _) ->
      Printf.sprintf "open %s" (String.concat "." path)
  | SExternal (name, typ, impl, _) ->
      Printf.sprintf "external %s : %s = %s"
        name
        (string_of_type typ)
        impl

(* Convert a declaration to a string *)
let string_of_decl = function
  | DStatement stmt -> string_of_stmt stmt
  | DExpression expr -> string_of_expr expr

(* Convert a program to a string *)
let string_of_program prog =
  String.concat "\n" (List.map string_of_decl prog.declarations)