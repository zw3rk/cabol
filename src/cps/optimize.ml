(** CPS optimization passes *)

open Cps_ast

(** Optimization statistics *)
type optimization_stats = {
  mutable substitutions: int;
  mutable dead_code_eliminated: int;
  mutable constants_folded: int;
  mutable field_accesses_optimized: int;
  mutable array_accesses_optimized: int;
}

let stats = {
  substitutions = 0;
  dead_code_eliminated = 0;
  constants_folded = 0;
  field_accesses_optimized = 0;
  array_accesses_optimized = 0;
}

let reset_stats () =
  stats.substitutions <- 0;
  stats.dead_code_eliminated <- 0;
  stats.constants_folded <- 0;
  stats.field_accesses_optimized <- 0;
  stats.array_accesses_optimized <- 0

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
      (* Recognize lambda builtin pattern: TApp(VBuiltin "lambda", [TVar param; body]).
         TVar param is a binder, not a reference — don't substitute it,
         and respect shadowing (if param = x, don't substitute in body). *)
      (match (f, args) with
       | TValue (VBuiltin "lambda"), [TVar param; body] ->
           if param = x then TApp (f, args)
           else TApp (f, [TVar param; substitute x replacement body])
       | _ ->
           TApp (substitute x replacement f,
                 List.map (substitute x replacement) args))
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

(** Field access optimization - merge consecutive field accesses *)
let rec optimize_field_accesses term =
  match term with
  | TLet (x1, TSelect (base1, field1), TLet (x2, TSelect (base2, field2), rest)) 
    when base1 = base2 ->
      (* Two consecutive accesses to the same base - keep going to find more *)
      let rec collect_accesses base acc = function
        | TLet (x, TSelect (b, f), rest) when b = base ->
            collect_accesses base ((x, f) :: acc) rest
        | rest -> (List.rev acc, rest)
      in
      let accesses = collect_accesses base1 [(x2, field2); (x1, field1)] rest in
      let (field_bindings, final_rest) = accesses in
      if List.length field_bindings > 2 then (
        stats.field_accesses_optimized <- stats.field_accesses_optimized + 1;
        (* Worth optimizing - bind base once and access fields *)
        let base_var = match base1 with TVar v -> v | _ -> "base_tmp" in
        List.fold_right (fun (x, field) acc ->
          TLet (x, TSelect (TVar base_var, field), acc)
        ) field_bindings (optimize_field_accesses final_rest)
      ) else
        (* Not worth it - keep original *)
        TLet (x1, TSelect (base1, field1), optimize_field_accesses (TLet (x2, TSelect (base2, field2), rest)))
  | TLet (x, t1, t2) ->
      TLet (x, optimize_field_accesses t1, optimize_field_accesses t2)
  | TLetCont (k, params, cont_body, body) ->
      TLetCont (k, params, optimize_field_accesses cont_body, optimize_field_accesses body)
  | TApp (f, args) -> 
      TApp (optimize_field_accesses f, List.map optimize_field_accesses args)
  | TContApp (k, args) -> 
      TContApp (k, List.map optimize_field_accesses args)
  | TPrimApp (op, args, k) -> 
      TPrimApp (op, List.map optimize_field_accesses args, k)
  | TIf (cond, t, e) ->
      TIf (optimize_field_accesses cond, optimize_field_accesses t, optimize_field_accesses e)
  | TRecord fields ->
      TRecord (List.map (fun (name, t) -> (name, optimize_field_accesses t)) fields)
  | TSelect (record, field) -> 
      TSelect (optimize_field_accesses record, field)
  | TCase (scrutinee, cases, default) ->
      TCase (optimize_field_accesses scrutinee,
             List.map (fun (pat, t) -> (pat, optimize_field_accesses t)) cases,
             Option.map optimize_field_accesses default)
  | THalt t -> THalt (optimize_field_accesses t)
  | (TValue _ | TVar _ | TError _) as t -> t

(** Array access optimization - optimize constant array indices *)
let rec optimize_array_accesses term =
  match term with
  | TPrimApp (PListNth, [arr; TValue (VInt idx)], k) when idx >= 0 ->
      (* Constant array index - generate direct tail/head sequence *)
      stats.array_accesses_optimized <- stats.array_accesses_optimized + 1;
      let rec generate_access n lst =
        if n = 0 then
          TPrimApp (PHeadList, [lst], k)
        else
          let k_tail = Printf.sprintf "tail_%d_k" n in
          let tail_var = Printf.sprintf "tail_%d" n in
          TLetCont (k_tail, [tail_var],
            generate_access (n - 1) (TVar tail_var),
            TPrimApp (PTailList, [lst], k_tail))
      in
      (* Adjust for 1-based COBOL indexing *)
      generate_access (idx - 1) arr
  | TLet (x, t1, t2) ->
      TLet (x, optimize_array_accesses t1, optimize_array_accesses t2)
  | TLetCont (k, params, cont_body, body) ->
      TLetCont (k, params, optimize_array_accesses cont_body, optimize_array_accesses body)
  | TApp (f, args) -> 
      TApp (optimize_array_accesses f, List.map optimize_array_accesses args)
  | TContApp (k, args) -> 
      TContApp (k, List.map optimize_array_accesses args)
  | TPrimApp (op, args, k) -> 
      TPrimApp (op, List.map optimize_array_accesses args, k)
  | TIf (cond, t, e) ->
      TIf (optimize_array_accesses cond, optimize_array_accesses t, optimize_array_accesses e)
  | TRecord fields ->
      TRecord (List.map (fun (name, t) -> (name, optimize_array_accesses t)) fields)
  | TSelect (record, field) -> 
      TSelect (optimize_array_accesses record, field)
  | TCase (scrutinee, cases, default) ->
      TCase (optimize_array_accesses scrutinee,
             List.map (fun (pat, t) -> (pat, optimize_array_accesses t)) cases,
             Option.map optimize_array_accesses default)
  | THalt t -> THalt (optimize_array_accesses t)
  | (TValue _ | TVar _ | TError _) as t -> t

(** Constant folding - evaluate operations on constants *)
let rec fold_constants term =
  match term with
  | TPrimApp (op, args, k) ->
      let args' = List.map fold_constants args in
      (match (op, args') with
       | (PAdd, [TValue (VInt n1); TValue (VInt n2)]) ->
           stats.constants_folded <- stats.constants_folded + 1;
           TContApp (k, [TValue (VInt (n1 + n2))])
       | (PSub, [TValue (VInt n1); TValue (VInt n2)]) ->
           stats.constants_folded <- stats.constants_folded + 1;
           TContApp (k, [TValue (VInt (n1 - n2))])
       | (PMul, [TValue (VInt n1); TValue (VInt n2)]) ->
           stats.constants_folded <- stats.constants_folded + 1;
           TContApp (k, [TValue (VInt (n1 * n2))])
       | (PDiv, [TValue (VInt n1); TValue (VInt n2)]) when n2 <> 0 ->
           stats.constants_folded <- stats.constants_folded + 1;
           TContApp (k, [TValue (VInt (n1 / n2))])
       | _ -> TPrimApp (op, args', k))
  | TLet (x, t1, t2) ->
      TLet (x, fold_constants t1, fold_constants t2)
  | TLetCont (k, params, cont_body, body) ->
      TLetCont (k, params, fold_constants cont_body, fold_constants body)
  | TApp (f, args) -> 
      TApp (fold_constants f, List.map fold_constants args)
  | TContApp (k, args) -> 
      TContApp (k, List.map fold_constants args)
  | TIf (cond, t, e) ->
      let cond' = fold_constants cond in
      (match cond' with
       | TValue (VBool true) -> fold_constants t
       | TValue (VBool false) -> fold_constants e
       | _ -> TIf (cond', fold_constants t, fold_constants e))
  | TRecord fields ->
      TRecord (List.map (fun (name, t) -> (name, fold_constants t)) fields)
  | TSelect (record, field) -> 
      TSelect (fold_constants record, field)
  | TCase (scrutinee, cases, default) ->
      TCase (fold_constants scrutinee,
             List.map (fun (pat, t) -> (pat, fold_constants t)) cases,
             Option.map fold_constants default)
  | THalt t -> THalt (fold_constants t)
  | (TValue _ | TVar _ | TError _) as t -> t

(** Main optimization pass *)
let rec optimize_term term =
  match term with
  | TValue _ | TVar _ | TError _ -> term
  | TLet (x, t1, t2) ->
      let t1' = optimize_term t1 in
      let t2' = optimize_term t2 in
      (* If t1 is a simple value, substitute it directly *)
      if is_simple_value t1' then (
        stats.substitutions <- stats.substitutions + 1;
        optimize_term (substitute x t1' t2')
      ) else TLet (x, t1', t2')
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

(** Run all optimization passes *)
let optimize_all_passes term =
  term
  |> optimize_term           (* Basic substitution *)
  |> fold_constants         (* Constant folding *)
  |> optimize_field_accesses (* Field access optimization *)
  |> optimize_array_accesses (* Array access optimization *)

(** Run multiple optimization passes until fixed point *)
let rec optimize_fixpoint term =
  let term' = optimize_all_passes term in
  if term = term' then term else optimize_fixpoint term'

let optimize_program_fixpoint prog =
  reset_stats ();
  let optimized = { prog with body = optimize_fixpoint prog.body } in
  if stats.substitutions > 0 || stats.constants_folded > 0 || 
     stats.field_accesses_optimized > 0 || stats.array_accesses_optimized > 0 then
    Printf.eprintf "CPS optimizations: %d substitutions, %d constants folded, %d field accesses, %d array accesses\n"
      stats.substitutions stats.constants_folded 
      stats.field_accesses_optimized stats.array_accesses_optimized;
  optimized

(** Apply optimizations based on level *)
let optimize_at_level level prog =
  match level with
  | Cabol_common.Optimization_level.O0 -> prog  (* No CPS optimizations *)
  | Cabol_common.Optimization_level.O1 -> 
      reset_stats ();
      let optimized = { prog with body = optimize_term prog.body } in
      if stats.substitutions > 0 then
        Printf.eprintf "CPS optimizations: %d substitutions\n" stats.substitutions;
      optimized
  | Cabol_common.Optimization_level.O2 -> optimize_program_fixpoint prog  (* All optimizations with fixpoint *)
