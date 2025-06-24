(** CPS optimization passes *)

open Cps_ast

(** Check if a term is a simple value that doesn't need binding *)
let is_simple_value = function
  | TValue _ -> true
  | TVar _ -> true
  | TSelect _ -> true (* Field selection is also a simple value *)
  | _ -> false

(** Beta reduction: eliminate immediately-applied lambdas Transform: TLet(x, v,
    body) where v is a value Into: body[x := v] *)
let rec substitute x replacement term =
  match term with
  | TValue _ -> term
  | TVar y -> if y = x then replacement else term
  | TLet (y, t1, t2) ->
      let t1' = substitute x replacement t1 in
      if y = x then
        (* x is shadowed, don't substitute in t2 *)
        TLet (y, t1', t2)
      else TLet (y, t1', substitute x replacement t2)
  | TLetCont (k, params, cont_body, body) ->
      let cont_body' =
        if List.mem x params then cont_body
        else substitute x replacement cont_body
      in
      TLetCont (k, params, cont_body', substitute x replacement body)
  | TApp (f, args) ->
      TApp (substitute x replacement f, List.map (substitute x replacement) args)
  | TContApp (k, args) -> TContApp (k, List.map (substitute x replacement) args)
  | TPrimApp (op, args, k) ->
      TPrimApp (op, List.map (substitute x replacement) args, k)
  | TIf (cond, t, e) ->
      TIf
        ( substitute x replacement cond,
          substitute x replacement t,
          substitute x replacement e )
  | TRecord fields ->
      TRecord
        (List.map (fun (name, t) -> (name, substitute x replacement t)) fields)
  | TSelect (record, field) -> TSelect (substitute x replacement record, field)
  | TCase (scrutinee, cases, default) ->
      let scrutinee' = substitute x replacement scrutinee in
      let cases' =
        List.map
          (fun (pat, t) ->
            (* Check if pattern binds x *)
            let binds_x = match pat with PVar y -> y = x | _ -> false in
            if binds_x then (pat, t) else (pat, substitute x replacement t))
          cases
      in
      let default' = Option.map (substitute x replacement) default in
      TCase (scrutinee', cases', default')
  | THalt t -> THalt (substitute x replacement t)
  | TError msg -> TError msg

(** Main optimization pass *)
let rec optimize_term term =
  match term with
  | TValue _ | TVar _ | TError _ -> term
  | TLet (x, t1, t2) ->
      let t1' = optimize_term t1 in
      let t2' = optimize_term t2 in
      (* If t1 is a simple value, substitute it directly *)
      if is_simple_value t1' then optimize_term (substitute x t1' t2')
      else TLet (x, t1', t2')
  | TLetCont (k, params, cont_body, body) ->
      TLetCont (k, params, optimize_term cont_body, optimize_term body)
  | TApp (f, args) -> TApp (optimize_term f, List.map optimize_term args)
  | TContApp (k, args) -> TContApp (k, List.map optimize_term args)
  | TPrimApp (op, args, k) -> TPrimApp (op, List.map optimize_term args, k)
  | TIf (cond, t, e) ->
      TIf (optimize_term cond, optimize_term t, optimize_term e)
  | TRecord fields ->
      TRecord (List.map (fun (name, t) -> (name, optimize_term t)) fields)
  | TSelect (record, field) -> TSelect (optimize_term record, field)
  | TCase (scrutinee, cases, default) ->
      TCase
        ( optimize_term scrutinee,
          List.map (fun (pat, t) -> (pat, optimize_term t)) cases,
          Option.map optimize_term default )
  | THalt t -> THalt (optimize_term t)

(** Optimize a complete program *)
let optimize_program prog = { prog with body = optimize_term prog.body }

(** Run multiple optimization passes until fixed point *)
let rec optimize_fixpoint term =
  let term' = optimize_term term in
  if term = term' then term else optimize_fixpoint term'

let optimize_program_fixpoint prog =
  { prog with body = optimize_fixpoint prog.body }

(** Apply optimizations based on level *)
let optimize_at_level level prog =
  match level with
  | Cabol_common.Optimization_level.O0 -> prog  (* No CPS optimizations *)
  | Cabol_common.Optimization_level.O1 -> optimize_program prog  (* Basic optimizations *)
  | Cabol_common.Optimization_level.O2 -> optimize_program_fixpoint prog  (* Aggressive with fixpoint *)
