(** CPS AST with location tracking *)

open Loc_wrapper

type term = term_desc with_loc
and term_desc =
  | TValue of Cps_ast.value
  | TVar of Cps_ast.var
  | TLet of Cps_ast.var * term * term
  | TLetCont of Cps_ast.cont * Cps_ast.var list * term * term
  | TApp of term * term list
  | TContApp of Cps_ast.cont * term list
  | TPrimApp of Cps_ast.primop * term list * Cps_ast.cont
  | TIf of term * term * term
  | TRecord of (string * term) list
  | TSelect of term * string
  | TCase of term * (Cps_ast.pattern * term) list * term option
  | THalt of term
  | TError of string

type program = {
  name : string;
  params : Cps_ast.var list;
  body : term;
}

let with_loc ?loc desc = Loc_wrapper.with_loc ?loc desc

let rec from_cps term =
  let desc = match term with
    | Cps_ast.TValue v -> TValue v
    | Cps_ast.TVar v -> TVar v
    | Cps_ast.TLet (x, e1, e2) -> TLet (x, from_cps e1, from_cps e2)
    | Cps_ast.TLetCont (k, params, body, rest) ->
        TLetCont (k, params, from_cps body, from_cps rest)
    | Cps_ast.TApp (f, args) -> TApp (from_cps f, List.map from_cps args)
    | Cps_ast.TContApp (k, args) -> TContApp (k, List.map from_cps args)
    | Cps_ast.TPrimApp (op, args, k) -> TPrimApp (op, List.map from_cps args, k)
    | Cps_ast.TIf (c, t, e) -> TIf (from_cps c, from_cps t, from_cps e)
    | Cps_ast.TRecord fields -> TRecord (List.map (fun (l, t) -> (l, from_cps t)) fields)
    | Cps_ast.TSelect (t, f) -> TSelect (from_cps t, f)
    | Cps_ast.TCase (t, cases, default) ->
        TCase (from_cps t, 
               List.map (fun (p, t) -> (p, from_cps t)) cases,
               Option.map from_cps default)
    | Cps_ast.THalt t -> THalt (from_cps t)
    | Cps_ast.TError msg -> TError msg
  in
  with_loc desc

let rec to_cps term =
  match value_of term with
  | TValue v -> Cps_ast.TValue v
  | TVar v -> Cps_ast.TVar v
  | TLet (x, e1, e2) -> Cps_ast.TLet (x, to_cps e1, to_cps e2)
  | TLetCont (k, params, body, rest) ->
      Cps_ast.TLetCont (k, params, to_cps body, to_cps rest)
  | TApp (f, args) -> Cps_ast.TApp (to_cps f, List.map to_cps args)
  | TContApp (k, args) -> Cps_ast.TContApp (k, List.map to_cps args)
  | TPrimApp (op, args, k) -> Cps_ast.TPrimApp (op, List.map to_cps args, k)
  | TIf (c, t, e) -> Cps_ast.TIf (to_cps c, to_cps t, to_cps e)
  | TRecord fields -> Cps_ast.TRecord (List.map (fun (l, t) -> (l, to_cps t)) fields)
  | TSelect (t, f) -> Cps_ast.TSelect (to_cps t, f)
  | TCase (t, cases, default) ->
      Cps_ast.TCase (to_cps t,
                     List.map (fun (p, t) -> (p, to_cps t)) cases,
                     Option.map to_cps default)
  | THalt t -> Cps_ast.THalt (to_cps t)
  | TError msg -> Cps_ast.TError msg