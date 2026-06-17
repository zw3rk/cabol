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

module SSet = Set.Make (String)

(** Free term variables of a CPS term. Continuation names live in a
    separate namespace and are not tracked here — [substitute] only
    moves term variables. The lambda-builtin pattern
    [TApp (VBuiltin "lambda", [TVar p; body])] treats [p] as a binder. *)
let rec free_vars_cps term =
  match term with
  | TValue _ -> SSet.empty
  | TVar x -> SSet.singleton x
  | TLet (y, t1, t2) ->
      SSet.union (free_vars_cps t1) (SSet.remove y (free_vars_cps t2))
  | TLetCont (_, _params, cont_body, body) ->
      SSet.union (free_vars_cps cont_body) (free_vars_cps body)
  | TApp (TValue (VBuiltin "lambda"), [ TVar p; body ]) ->
      SSet.remove p (free_vars_cps body)
  | TApp (f, args) ->
      List.fold_left
        (fun acc a -> SSet.union acc (free_vars_cps a))
        (free_vars_cps f) args
  | TContApp (_, args) ->
      List.fold_left (fun acc a -> SSet.union acc (free_vars_cps a)) SSet.empty args
  | TPrimApp (_, args, _) ->
      List.fold_left (fun acc a -> SSet.union acc (free_vars_cps a)) SSet.empty args
  | TIf (c, t, e) ->
      SSet.union (free_vars_cps c) (SSet.union (free_vars_cps t) (free_vars_cps e))
  | TRecord fields ->
      List.fold_left (fun acc (_, t) -> SSet.union acc (free_vars_cps t)) SSet.empty fields
  | TSelect (record, _) -> free_vars_cps record
  | TCase (scrutinee, cases, default) ->
      let acc = free_vars_cps scrutinee in
      let acc =
        List.fold_left
          (fun acc (pat, t) ->
            let ft = free_vars_cps t in
            let ft = match pat with PVar y -> SSet.remove y ft | _ -> ft in
            SSet.union acc ft)
          acc cases
      in
      (match default with Some d -> SSet.union acc (free_vars_cps d) | None -> acc)
  | THalt t -> free_vars_cps t
  | TError _ -> SSet.empty

(** Would substituting [replacement] for [x] in [term] capture a free
    variable of [replacement]? A capture happens only at a *free*
    occurrence of [x] that sits in the scope of a binder whose name is a
    free variable of [replacement]. This is scope-precise (not a blanket
    "any colliding binder anywhere"): occurrences of [x] where [x] is
    shadowed don't count, and colliding binders that don't enclose any
    [x] occurrence don't count — so it only declines genuine captures.
    [substitute] does not alpha-rename, so callers gate on this. *)
let would_capture x replacement term =
  let fv = free_vars_cps replacement in
  if SSet.is_empty fv then false
  else
    (* [under_fv] is true once we are inside the scope of some binder
       whose name is in [fv]; a free [x] reached there would be captured. *)
    let rec walk under_fv = function
      | TVar y -> y = x && under_fv
      | TValue _ | TError _ -> false
      | TLet (b, t1, t2) ->
          walk under_fv t1
          || (b <> x && walk (under_fv || SSet.mem b fv) t2)
      | TLetCont (_, params, cont_body, body) ->
          let under_fv' = under_fv || List.exists (fun p -> SSet.mem p fv) params in
          ((not (List.mem x params)) && walk under_fv' cont_body)
          || walk under_fv body
      | TApp (TValue (VBuiltin "lambda"), [ TVar p; body ]) ->
          p <> x && walk (under_fv || SSet.mem p fv) body
      | TApp (f, args) -> walk under_fv f || List.exists (walk under_fv) args
      | TContApp (_, args) -> List.exists (walk under_fv) args
      | TPrimApp (_, args, _) -> List.exists (walk under_fv) args
      | TIf (c, t, e) -> walk under_fv c || walk under_fv t || walk under_fv e
      | TRecord fields -> List.exists (fun (_, t) -> walk under_fv t) fields
      | TSelect (record, _) -> walk under_fv record
      | TCase (scrutinee, cases, default) ->
          walk under_fv scrutinee
          || List.exists
               (fun (pat, t) ->
                 match pat with
                 | PVar y -> y <> x && walk (under_fv || SSet.mem y fv) t
                 | _ -> walk under_fv t)
               cases
          || (match default with Some d -> walk under_fv d | None -> false)
      | THalt t -> walk under_fv t
    in
    walk false term

(** Capture-safe iff substituting [replacement] for [x] in [body] cannot
    capture a free variable of [replacement] under a binder in [body]. *)
let substitution_is_safe x replacement body =
  not (would_capture x replacement body)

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

(* Constant folding — evaluate operations on constants. *)

(** Overflow-safe arithmetic on native OCaml [int].

    UPLC integers are arbitrary-precision via Zarith; the runtime
    is fine. But [fold_constants] computes its result in native
    [int] (max ≈ 2^62 on a 63-bit OCaml). Wide-integer math at
    compile time (AMM-style x*y where both are S9(18)) overflows
    silently here and produces a wrong constant, then the contract
    bakes the bad value into the UPLC. Each helper returns [None]
    when the operation would overflow; the caller falls back to a
    runtime [TPrimApp] so the bigint multiply happens at evaluation
    time instead. *)
let add_no_overflow n1 n2 =
  let r = n1 + n2 in
  if (n2 > 0 && r < n1) || (n2 < 0 && r > n1) then None else Some r

let sub_no_overflow n1 n2 =
  let r = n1 - n2 in
  if (n2 > 0 && r > n1) || (n2 < 0 && r < n1) then None else Some r

let mul_no_overflow n1 n2 =
  if n1 = 0 || n2 = 0 then Some 0
  else
    let r = n1 * n2 in
    if r / n2 = n1 then Some r else None

let rec fold_constants term =
  match term with
  | TPrimApp (op, args, k) ->
      let args' = List.map fold_constants args in
      let fold_or_keep result =
        match result with
        | Some r ->
            stats.constants_folded <- stats.constants_folded + 1;
            TContApp (k, [TValue (VInt r)])
        | None ->
            (* Overflow at compile time — leave for runtime bigint. *)
            TPrimApp (op, args', k)
      in
      (match (op, args') with
       | (PAdd, [TValue (VInt n1); TValue (VInt n2)]) ->
           fold_or_keep (add_no_overflow n1 n2)
       | (PSub, [TValue (VInt n1); TValue (VInt n2)]) ->
           fold_or_keep (sub_no_overflow n1 n2)
       | (PMul, [TValue (VInt n1); TValue (VInt n2)]) ->
           fold_or_keep (mul_no_overflow n1 n2)
       | (PDiv, [TValue (VInt n1); TValue (VInt n2)]) when n2 <> 0 ->
           (* Division never overflows for the rounding-toward-zero
              semantics OCaml shares with UPLC's divideInteger. *)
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
      (* If t1 is a simple value, substitute it directly — but only when
         that cannot capture a free variable of t1' under a binder in
         t2' (substitute does not alpha-rename). *)
      if is_simple_value t1' && substitution_is_safe x t1' t2' then (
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

(** Count occurrences of a variable in a term *)
let rec count_occurrences x = function
  | TValue _ -> 0
  | TVar y -> if y = x then 1 else 0
  | TLet (y, t1, t2) ->
      count_occurrences x t1 + (if y = x then 0 else count_occurrences x t2)
  | TLetCont (_, params, t1, t2) ->
      (if List.mem x params then 0 else count_occurrences x t1) +
      count_occurrences x t2
  | TApp (f, args) ->
      (match (f, args) with
       | TValue (VBuiltin "lambda"), [TVar param; body] ->
           if param = x then 0 else count_occurrences x body
       | _ -> count_occurrences x f + List.fold_left (fun acc a -> acc + count_occurrences x a) 0 args)
  | TContApp (_, args) ->
      List.fold_left (fun acc a -> acc + count_occurrences x a) 0 args
  | TPrimApp (_, args, _) ->
      List.fold_left (fun acc a -> acc + count_occurrences x a) 0 args
  | TIf (cond, t, e) ->
      count_occurrences x cond + count_occurrences x t + count_occurrences x e
  | TRecord fields ->
      List.fold_left (fun acc (_, t) -> acc + count_occurrences x t) 0 fields
  | TSelect (record, _) -> count_occurrences x record
  | TCase (scrutinee, cases, default) ->
      count_occurrences x scrutinee +
      List.fold_left (fun acc (_, t) -> acc + count_occurrences x t) 0 cases +
      (match default with Some t -> count_occurrences x t | None -> 0)
  | THalt t -> count_occurrences x t
  | TError _ -> 0

(** Check if a CPS term contains TError *)
let rec cps_contains_error = function
  | TError _ -> true
  | TValue _ | TVar _ -> false
  | TLet (_, t1, t2) -> cps_contains_error t1 || cps_contains_error t2
  | TLetCont (_, _, t1, t2) -> cps_contains_error t1 || cps_contains_error t2
  | TApp (f, args) -> cps_contains_error f || List.exists cps_contains_error args
  | TContApp (_, args) -> List.exists cps_contains_error args
  | TPrimApp (_, args, _) -> List.exists cps_contains_error args
  | TIf (cond, t, e) -> cps_contains_error cond || cps_contains_error t || cps_contains_error e
  | TRecord fields -> List.exists (fun (_, t) -> cps_contains_error t) fields
  | TSelect (record, _) -> cps_contains_error record
  | TCase (scrutinee, cases, default) ->
      cps_contains_error scrutinee ||
      List.exists (fun (_, t) -> cps_contains_error t) cases ||
      (match default with Some t -> cps_contains_error t | None -> false)
  | THalt t -> cps_contains_error t

(** Count occurrences of a continuation in TContApp position (directly applied) *)
let rec count_contapp_uses k = function
  | TValue _ | TVar _ | TError _ -> 0
  | TLet (_, t1, t2) -> count_contapp_uses k t1 + count_contapp_uses k t2
  | TLetCont (_, _, t1, t2) -> count_contapp_uses k t1 + count_contapp_uses k t2
  | TApp (_, args) ->
      List.fold_left (fun acc a -> acc + count_contapp_uses k a) 0 args
  | TContApp (k', args) ->
      (if k' = k then 1 else 0) +
      List.fold_left (fun acc a -> acc + count_contapp_uses k a) 0 args
  | TPrimApp (_, args, _) ->
      List.fold_left (fun acc a -> acc + count_contapp_uses k a) 0 args
  | TIf (cond, t, e) ->
      count_contapp_uses k cond + count_contapp_uses k t + count_contapp_uses k e
  | TRecord fields ->
      List.fold_left (fun acc (_, t) -> acc + count_contapp_uses k t) 0 fields
  | TSelect (record, _) -> count_contapp_uses k record
  | TCase (scrutinee, cases, default) ->
      count_contapp_uses k scrutinee +
      List.fold_left (fun acc (_, t) -> acc + count_contapp_uses k t) 0 cases +
      (match default with Some t -> count_contapp_uses k t | None -> 0)
  | THalt t -> count_contapp_uses k t

(** Count occurrences of a continuation in TPrimApp position (as result cont) *)
let rec count_primapp_uses k = function
  | TValue _ | TVar _ | TError _ -> 0
  | TLet (_, t1, t2) -> count_primapp_uses k t1 + count_primapp_uses k t2
  | TLetCont (_, _, t1, t2) -> count_primapp_uses k t1 + count_primapp_uses k t2
  | TApp (_, args) ->
      List.fold_left (fun acc a -> acc + count_primapp_uses k a) 0 args
  | TContApp (_, args) ->
      List.fold_left (fun acc a -> acc + count_primapp_uses k a) 0 args
  | TPrimApp (_, args, k') ->
      (if k' = k then 1 else 0) +
      List.fold_left (fun acc a -> acc + count_primapp_uses k a) 0 args
  | TIf (cond, t, e) ->
      count_primapp_uses k cond + count_primapp_uses k t + count_primapp_uses k e
  | TRecord fields ->
      List.fold_left (fun acc (_, t) -> acc + count_primapp_uses k t) 0 fields
  | TSelect (record, _) -> count_primapp_uses k record
  | TCase (scrutinee, cases, default) ->
      count_primapp_uses k scrutinee +
      List.fold_left (fun acc (_, t) -> acc + count_primapp_uses k t) 0 cases +
      (match default with Some t -> count_primapp_uses k t | None -> 0)
  | THalt t -> count_primapp_uses k t

(** NOT elimination peephole.
    Detects the CPS pattern generated by CondNot where a negated boolean
    result feeds directly into a conditional, and eliminates the negation
    by swapping branches.

    Key pattern: TLet(not_r, TIf(cond, false, true), TIf(TVar not_r, then, else))
    → TIf(cond, else, then) — saves 6-8 UPLC nodes per NOT occurrence.

    Also handles the deeper nesting variant:
    TLet(r, <cond_expr>, TLet(nr, TIf(TVar r, false, true), TIf(TVar nr, t, e)))
    → TLet(r, <cond_expr>, TIf(TVar r, e, t)) *)
let rec eliminate_not term =
  match term with
  (* Direct pattern: let-bound NOT result used once as if-condition *)
  | TLet (not_r, TIf (cond, TValue (VBool false), TValue (VBool true)),
      TIf (TVar cond_ref, then_br, else_br))
    when not_r = cond_ref
      && count_occurrences not_r (TIf (TVar cond_ref, then_br, else_br)) = 1 ->
      TIf (eliminate_not cond, eliminate_not else_br, eliminate_not then_br)
  (* Deeper nesting: condition bound in outer let, NOT in inner let *)
  | TLet (neg_r, cond,
      TLet (not_r, TIf (TVar neg_ref, TValue (VBool false), TValue (VBool true)),
        TIf (TVar cond_ref, then_br, else_br)))
    when neg_r = neg_ref && not_r = cond_ref
      && count_occurrences neg_r (TLet (not_r,
           TIf (TVar neg_ref, TValue (VBool false), TValue (VBool true)),
           TIf (TVar cond_ref, then_br, else_br))) = 1
      && count_occurrences not_r (TIf (TVar cond_ref, then_br, else_br)) = 1 ->
      TLet (neg_r, eliminate_not cond,
        TIf (TVar neg_r, eliminate_not else_br, eliminate_not then_br))
  (* Standard recursive descent *)
  | TLet (x, t1, t2) -> TLet (x, eliminate_not t1, eliminate_not t2)
  | TLetCont (k, params, t1, t2) ->
      TLetCont (k, params, eliminate_not t1, eliminate_not t2)
  | TApp (f, args) -> TApp (eliminate_not f, List.map eliminate_not args)
  | TContApp (k, args) -> TContApp (k, List.map eliminate_not args)
  | TPrimApp (op, args, k) -> TPrimApp (op, List.map eliminate_not args, k)
  | TIf (cond, t, e) -> TIf (eliminate_not cond, eliminate_not t, eliminate_not e)
  | TRecord fields -> TRecord (List.map (fun (name, t) -> (name, eliminate_not t)) fields)
  | TSelect (record, field) -> TSelect (eliminate_not record, field)
  | TCase (scrutinee, cases, default) ->
      TCase (eliminate_not scrutinee,
             List.map (fun (pat, t) -> (pat, eliminate_not t)) cases,
             Option.map eliminate_not default)
  | THalt t -> THalt (eliminate_not t)
  | (TValue _ | TVar _ | TError _) as t -> t

(** Arguments at the first [TContApp k] occurrence, if any. Used to
    check the capture-safety of continuation inlining before dropping
    the binding. *)
let rec find_contapp_args k = function
  | TContApp (k', args) when k' = k -> Some args
  | TContApp (_, _) | TValue _ | TVar _ | TError _ -> None
  | TLet (_, t1, t2) ->
      (match find_contapp_args k t1 with Some a -> Some a | None -> find_contapp_args k t2)
  | TLetCont (_, _, t1, t2) ->
      (match find_contapp_args k t1 with Some a -> Some a | None -> find_contapp_args k t2)
  | TApp (f, args) ->
      List.fold_left
        (fun acc t -> match acc with Some _ -> acc | None -> find_contapp_args k t)
        (find_contapp_args k f) args
  | TPrimApp (_, args, _) ->
      List.fold_left
        (fun acc t -> match acc with Some _ -> acc | None -> find_contapp_args k t)
        None args
  | TIf (c, t, e) ->
      (match find_contapp_args k c with
       | Some a -> Some a
       | None -> (match find_contapp_args k t with Some a -> Some a | None -> find_contapp_args k e))
  | TRecord fields ->
      List.fold_left
        (fun acc (_, t) -> match acc with Some _ -> acc | None -> find_contapp_args k t)
        None fields
  | TSelect (record, _) -> find_contapp_args k record
  | TCase (scrutinee, cases, default) ->
      let from_cases =
        List.fold_left
          (fun acc (_, t) -> match acc with Some _ -> acc | None -> find_contapp_args k t)
          (find_contapp_args k scrutinee) cases
      in
      (match from_cases with
       | Some a -> Some a
       | None -> (match default with Some d -> find_contapp_args k d | None -> None))
  | THalt t -> find_contapp_args k t

(** Capture-safe iff inlining the continuation [k]'s body (binding
    [params]) at its call site cannot capture a free variable of any
    call-site argument under a binder in [cont_body]. *)
let cont_inline_is_safe k params cont_body body =
  match find_contapp_args k body with
  | Some args when List.length args = List.length params ->
      List.for_all2
        (fun param arg -> substitution_is_safe param arg cont_body)
        params args
  | Some _ -> false  (* arity mismatch — leave the binding intact *)
  | None -> true

(** O3 CPS shrinking reductions.
    These target administrative overhead from the CPS transform itself.

    IMPORTANT: Continuations used in TPrimApp position (as the result
    continuation of a primitive operation) cannot be inlined or removed,
    because TPrimApp invokes its continuation implicitly — the continuation
    name is structural, not a value that can be substituted. *)
let rec shrink_term term =
  match term with
  (* 2A: Identity continuation elimination.
     TLetCont(k, [x], TVar x, body) — continuation that just returns its argument.
     Replace TContApp(k, [arg]) with arg throughout body, then drop the TLetCont.
     Only safe when k has NO uses in TPrimApp position. *)
  | TLetCont (k, [x], TVar y, body) when x = y && count_primapp_uses k body = 0 ->
      let body' = shrink_term (substitute_cont_app k body) in
      body'
  (* 2B: Immediate continuation inlining.
     TLetCont(k, params, cont_body, body) where k is used exactly once in
     a TContApp position and NEVER in TPrimApp position. *)
  | TLetCont (k, params, cont_body, body) ->
      let contapp_uses = count_contapp_uses k body in
      let primapp_uses = count_primapp_uses k body in
      if contapp_uses = 1 && primapp_uses = 0
         && cont_inline_is_safe k params cont_body body then
        (* Inline: replace TContApp(k, args) with cont_body[params:=args].
           Guarded by cont_inline_is_safe so inlining cannot capture a
           call-site argument's free variable under a cont_body binder. *)
        let inlined = inline_cont k params cont_body body in
        shrink_term inlined
      else
        TLetCont (k, params, shrink_term cont_body, shrink_term body)
  (* 2C: Dead code after error/halt.
     TLet(x, TError msg, rest) — rest is unreachable, truncate. *)
  | TLet (_, TError msg, _) -> TError msg
  | TLet (_, THalt t, _) -> THalt (shrink_term t)
  (* 2D: Single-use let inlining.
     TLet(x, rhs, body) where x occurs exactly once and rhs has no error. *)
  | TLet (x, t1, t2) ->
      let t1' = shrink_term t1 in
      let t2' = shrink_term t2 in
      let uses = count_occurrences x t2' in
      if uses = 0 && not (cps_contains_error t1') then
        t2'  (* Dead binding, no error — safe to drop *)
      else if uses = 1 && not (cps_contains_error t1')
              && substitution_is_safe x t1' t2' then (
        (* Single-use inline, but only when capture-free (substitute does
           not alpha-rename — see substitution_is_safe). *)
        stats.substitutions <- stats.substitutions + 1;
        shrink_term (substitute x t1' t2')
      ) else
        TLet (x, t1', t2')
  (* Recursive descent for all other forms *)
  | TApp (f, args) -> TApp (shrink_term f, List.map shrink_term args)
  | TContApp (k, args) -> TContApp (k, List.map shrink_term args)
  | TPrimApp (op, args, k) -> TPrimApp (op, List.map shrink_term args, k)
  | TIf (cond, t, e) -> TIf (shrink_term cond, shrink_term t, shrink_term e)
  | TRecord fields -> TRecord (List.map (fun (name, t) -> (name, shrink_term t)) fields)
  | TSelect (record, field) -> TSelect (shrink_term record, field)
  | TCase (scrutinee, cases, default) ->
      TCase (shrink_term scrutinee,
             List.map (fun (pat, t) -> (pat, shrink_term t)) cases,
             Option.map shrink_term default)
  | THalt t -> THalt (shrink_term t)
  | (TValue _ | TVar _ | TError _) as t -> t

(** Replace TContApp(k, [arg]) with arg in term — for identity continuations *)
and substitute_cont_app k term =
  match term with
  | TContApp (k', [arg]) when k' = k -> arg
  | TContApp (k', args) when k' = k ->
      (* Multi-arg identity cont — shouldn't happen but handle gracefully *)
      (match args with [a] -> a | _ -> TContApp (k', args))
  | TLet (x, t1, t2) -> TLet (x, substitute_cont_app k t1, substitute_cont_app k t2)
  | TLetCont (k', params, t1, t2) ->
      TLetCont (k', params, substitute_cont_app k t1, substitute_cont_app k t2)
  | TApp (f, args) -> TApp (substitute_cont_app k f, List.map (substitute_cont_app k) args)
  | TContApp (k', args) -> TContApp (k', List.map (substitute_cont_app k) args)
  | TPrimApp (op, args, k') -> TPrimApp (op, List.map (substitute_cont_app k) args, k')
  | TIf (cond, t, e) -> TIf (substitute_cont_app k cond, substitute_cont_app k t, substitute_cont_app k e)
  | TRecord fields -> TRecord (List.map (fun (name, t) -> (name, substitute_cont_app k t)) fields)
  | TSelect (record, field) -> TSelect (substitute_cont_app k record, field)
  | TCase (scrutinee, cases, default) ->
      TCase (substitute_cont_app k scrutinee,
             List.map (fun (pat, t) -> (pat, substitute_cont_app k t)) cases,
             Option.map (substitute_cont_app k) default)
  | THalt t -> THalt (substitute_cont_app k t)
  | (TValue _ | TVar _ | TError _) as t -> t

(** Inline continuation k(params)=cont_body at its single TContApp use site.
    Precondition: k has exactly 1 TContApp use and 0 TPrimApp uses. *)
and inline_cont k params cont_body term =
  match term with
  | TContApp (k', args) when k' = k ->
      (* Found the use site — substitute params with args *)
      List.fold_left2 (fun body param arg -> substitute param arg body) cont_body params args
  | TLet (x, t1, t2) -> TLet (x, inline_cont k params cont_body t1, inline_cont k params cont_body t2)
  | TLetCont (k', ps, t1, t2) ->
      TLetCont (k', ps, inline_cont k params cont_body t1, inline_cont k params cont_body t2)
  | TApp (f, args) -> TApp (inline_cont k params cont_body f, List.map (inline_cont k params cont_body) args)
  | TContApp (k', args) -> TContApp (k', List.map (inline_cont k params cont_body) args)
  | TPrimApp (op, args, k') ->
      (* k should never appear here (guarded by primapp_uses = 0 check) *)
      TPrimApp (op, List.map (inline_cont k params cont_body) args, k')
  | TIf (cond, t, e) -> TIf (inline_cont k params cont_body cond, inline_cont k params cont_body t, inline_cont k params cont_body e)
  | TRecord fields -> TRecord (List.map (fun (name, t) -> (name, inline_cont k params cont_body t)) fields)
  | TSelect (record, field) -> TSelect (inline_cont k params cont_body record, field)
  | TCase (scrutinee, cases, default) ->
      TCase (inline_cont k params cont_body scrutinee,
             List.map (fun (pat, t) -> (pat, inline_cont k params cont_body t)) cases,
             Option.map (inline_cont k params cont_body) default)
  | THalt t -> THalt (inline_cont k params cont_body t)
  | (TValue _ | TVar _ | TError _) as t -> t

(** Run shrinking reductions to fixpoint *)
let shrink_fixpoint term =
  let rec go term =
    let term' = shrink_term term in
    if term = term' then term else go term'
  in
  go term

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
  | Cabol_common.Optimization_level.O3 ->
      (* O3: All O2 passes + NOT elimination + shrinking reductions *)
      reset_stats ();
      let body =
        prog.body
        |> optimize_fixpoint    (* O2 passes first *)
        |> eliminate_not        (* Eliminate NOT patterns before shrinking *)
        |> shrink_fixpoint      (* Then CPS shrinking reductions *)
        |> optimize_fixpoint    (* Re-run O2 to clean up after shrinking *)
      in
      let optimized = { prog with body } in
      if stats.substitutions > 0 || stats.constants_folded > 0 ||
         stats.field_accesses_optimized > 0 || stats.array_accesses_optimized > 0 then
        Printf.eprintf "CPS O3 optimizations: %d substitutions, %d constants folded, %d field accesses, %d array accesses\n"
          stats.substitutions stats.constants_folded
          stats.field_accesses_optimized stats.array_accesses_optimized;
      optimized
