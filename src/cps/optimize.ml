(** CPS optimization passes *)

open Cps_ast

(** Debug-only pass bisection: [CABOL_DEBUG_CPS_DISABLE] names O3 passes to
    skip, comma-separated, from: notelim, shrink. Unset (or empty) disables
    nothing; normal builds are unaffected. Used to attribute a miscompile
    to one pass. Read from the environment on every query (never cached)
    so one test process can compile the same term with a pass enabled
    and disabled when bisecting optimizer behavior. *)
let disabled_passes () =
  match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_CPS_DISABLE" with
  | None -> []
  | Some value ->
      List.filter_map
        (fun name ->
          let name = String.trim name in
          if name = "" then None else Some name)
        (String.split_on_char ',' value)

let pass_enabled name = not (List.mem name (disabled_passes ()))
let gate name pass term = if pass_enabled name then pass term else term

(** Default-off continuation statistics (lane 42 W1): with
    [CABOL_DEBUG_CONT_STATS=1], the fixpoint loops below report one
    [cont-stats cps-pass ...] line per round with the CPS node count.
    Normal builds (flag unset) only pay one environment lookup per
    round. *)
let cont_stats_enabled () =
  Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_CONT_STATS" = Some "1"

let note_cps_pass tag round term =
  if cont_stats_enabled () then
    Printf.eprintf "cont-stats cps-pass %s round=%d nodes=%d\n%!" tag round
      (Cps_sweep.cps_node_count term)

(** Optimization statistics (DEAD-2: the [dead_code_eliminated] field
    is gone — it was written once by [reset_stats] and never updated
    or read anywhere in [src/] or [test/]). *)
type optimization_stats = {
  mutable substitutions: int;
  mutable constants_folded: int;
  mutable field_accesses_optimized: int;
  mutable array_accesses_optimized: int;
}

let stats = {
  substitutions = 0;
  constants_folded = 0;
  field_accesses_optimized = 0;
  array_accesses_optimized = 0;
}

let reset_stats () =
  stats.substitutions <- 0;
  stats.constants_folded <- 0;
  stats.field_accesses_optimized <- 0;
  stats.array_accesses_optimized <- 0

(** Inspect semantic CPS shape while retaining the original term for any
    reconstruction. Only leading location wrappers are removed. *)
let rec view = function TLocated (_, term) -> view term | term -> term

(** Reapply every leading location wrapper from [source] around [term]. *)
let rec inherit_locations source term =
  match source with
  | TLocated (loc, inner) -> TLocated (loc, inherit_locations inner term)
  | _ -> term

let lambda_parts fn args =
  match (view fn, args) with
  | TValue (VBuiltin "lambda"), [ param; body ] -> (
      match view param with TVar name -> Some (name, param, body) | _ -> None)
  | _ -> None

(** Check if a term is a simple value that doesn't need binding *)
let is_simple_value term =
  match view term with
  | TValue _ -> true
  | TVar _ -> true
  (* [TSelect] may lower to Plutus Data destructuring
     (unConstrData/headList/tailList), so substituting it can duplicate
     expensive decoders and move a failing decode under a branch. *)
  | _ -> false

module SSet = Set.Make (String)
module VarMap = Map.Make (String)

(** Free term variables of a CPS term. Continuation names live in a
    separate namespace and are not tracked here — [substitute] only
    moves term variables. The lambda-builtin pattern
    [TApp (VBuiltin "lambda", [TVar p; body])] treats [p] as a binder. *)
let rec free_vars_cps term =
  match term with
  | TLocated (_, term) -> free_vars_cps term
  | TValue _ -> SSet.empty
  | TVar x -> SSet.singleton x
  | TLet (y, t1, t2) ->
      SSet.union (free_vars_cps t1) (SSet.remove y (free_vars_cps t2))
  | TLetCont (_, params, cont_body, body) ->
      let bound =
        List.fold_left
          (fun acc param -> SSet.remove param acc)
          (free_vars_cps cont_body) params
      in
      SSet.union bound (free_vars_cps body)
  | TApp (f, args) ->
      (match lambda_parts f args with
      | Some (param, _, body) -> SSet.remove param (free_vars_cps body)
      | None ->
          List.fold_left
            (fun acc a -> SSet.union acc (free_vars_cps a))
            (free_vars_cps f) args)
  | TContApp (_, args) ->
      List.fold_left (fun acc a -> SSet.union acc (free_vars_cps a)) SSet.empty args
  | TPrimApp (_, args, _) ->
      List.fold_left (fun acc a -> SSet.union acc (free_vars_cps a)) SSet.empty args
  | TIf (c, t, e) ->
      SSet.union (free_vars_cps c) (SSet.union (free_vars_cps t) (free_vars_cps e))
  | TSelect (record, _) -> free_vars_cps record
  | TConstr (_, fields) ->
      List.fold_left
        (fun acc a -> SSet.union acc (free_vars_cps a))
        SSet.empty fields
  | TCase (scrutinee, branches) ->
      List.fold_left
        (fun acc a -> SSet.union acc (free_vars_cps a))
        (free_vars_cps scrutinee) branches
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
      | TLocated (_, term) -> walk under_fv term
      | TVar y -> y = x && under_fv
      | TValue _ | TError _ -> false
      | TLet (b, t1, t2) ->
          walk under_fv t1
          || (b <> x && walk (under_fv || SSet.mem b fv) t2)
      | TLetCont (_, params, cont_body, body) ->
          let under_fv' = under_fv || List.exists (fun p -> SSet.mem p fv) params in
          ((not (List.mem x params)) && walk under_fv' cont_body)
          || walk under_fv body
      | TApp (f, args) -> (
          match lambda_parts f args with
          | Some (param, _, body) ->
              param <> x && walk (under_fv || SSet.mem param fv) body
          | None -> walk under_fv f || List.exists (walk under_fv) args)
      | TContApp (_, args) -> List.exists (walk under_fv) args
      | TPrimApp (_, args, _) -> List.exists (walk under_fv) args
      | TIf (c, t, e) -> walk under_fv c || walk under_fv t || walk under_fv e
      | TSelect (record, _) -> walk under_fv record
      | TConstr (_, fields) -> List.exists (walk under_fv) fields
      | TCase (s, branches) ->
          walk under_fv s || List.exists (walk under_fv) branches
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
  | TLocated (loc, term) -> TLocated (loc, substitute x replacement term)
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
      (match lambda_parts f args with
       | Some (param, param_term, body) ->
           if param = x then TApp (f, args)
           else TApp (f, [param_term; substitute x replacement body])
       | None ->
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
  | TSelect (record, field) -> TSelect (substitute x replacement record, field)
  | TConstr (tag, fields) ->
      TConstr (tag, List.map (substitute x replacement) fields)
  | TCase (scrutinee, branches) ->
      TCase
        ( substitute x replacement scrutinee,
          List.map (substitute x replacement) branches )
  | THalt t -> THalt (substitute x replacement t)
  | TError msg -> TError msg

(** Field access optimization - merge consecutive field accesses *)
let rec optimize_field_accesses term =
  match term with
  | TLocated (loc, term) -> TLocated (loc, optimize_field_accesses term)
  | TLet (x, t1, t2) ->
      (* Two or more consecutive field bindings are recognized through
         location wrappers. Rebuilt binding/select nodes inherit their exact
         leading locations. *)
      (match view t1 with
      | TSelect (base, field) ->
          let rec collect_accesses base acc current =
            match view current with
            | TLet (name, selected, rest) -> (
                match view selected with
                | TSelect (candidate, candidate_field)
                  when semantic_equal candidate base ->
                    collect_accesses base
                      ((name, candidate_field, selected, current) :: acc)
                      rest
                | _ -> (List.rev acc, current))
            | _ -> (List.rev acc, current)
          in
          let bindings, final_rest =
            collect_accesses base [ (x, field, t1, term) ] t2
          in
          (* R2 Shared: the merge rewrites every select's base to
             [TVar base_var]. That is only sound when the base already
             is that variable (a non-variable base such as a nested
             [TSelect] chain from [field_resolver] must be left alone —
             inventing a [base_tmp] free variable silently captured or
             dangled), and when no collected binder shadows
             [base_var] (later selects sit under earlier binders). *)
          let merge_base_var =
            match view base with
            | TVar name
              when not (List.exists (fun (n, _, _, _) -> n = name) bindings) ->
                Some name
            | _ -> None
          in
          if List.length bindings > 2 then (
            match merge_base_var with
            | Some base_var -> (
                stats.field_accesses_optimized <-
                  stats.field_accesses_optimized + 1;
                List.fold_right
                  (fun (name, selected_field, selected_source, binding_source) acc ->
                    let selected =
                      inherit_locations selected_source
                        (TSelect (TVar base_var, selected_field))
                    in
                    inherit_locations binding_source (TLet (name, selected, acc)))
                  bindings (optimize_field_accesses final_rest))
            | None ->
                TLet
                  ( x,
                    optimize_field_accesses t1,
                    optimize_field_accesses t2 ))
          else
            TLet
              ( x,
                optimize_field_accesses t1,
                optimize_field_accesses t2 )
      | _ ->
          TLet
            (x, optimize_field_accesses t1, optimize_field_accesses t2))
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
  | TSelect (record, field) ->
      TSelect (optimize_field_accesses record, field)
  | TConstr (tag, fields) ->
      TConstr (tag, List.map optimize_field_accesses fields)
  | TCase (scrutinee, branches) ->
      TCase
        ( optimize_field_accesses scrutinee,
          List.map optimize_field_accesses branches )
  | THalt t -> THalt (optimize_field_accesses t)
  | (TValue _ | TVar _ | TError _) as t -> t

(** Every name occurring anywhere in [term] — term variables (bound and
    free), continuation names (bound uses: [TLetCont] binders and
    parameters; free uses: [TContApp]/[TPrimApp] targets), and
    lambda-builtin parameters (which appear as [TVar] nodes, so the
    generic [TVar] case collects them). Over-approximation is safe: a
    needlessly skipped spelling only costs a higher counter suffix. *)
let rec all_names_cps term =
  match term with
  | TLocated (_, term) -> all_names_cps term
  | TValue _ | TError _ -> SSet.empty
  | TVar x -> SSet.singleton x
  | TLet (y, t1, t2) ->
      SSet.add y (SSet.union (all_names_cps t1) (all_names_cps t2))
  | TLetCont (k, params, cont_body, body) ->
      List.fold_right SSet.add (k :: params)
        (SSet.union (all_names_cps cont_body) (all_names_cps body))
  | TApp (f, args) ->
      List.fold_left
        (fun acc a -> SSet.union acc (all_names_cps a))
        (all_names_cps f) args
  | TContApp (k, args) ->
      List.fold_left
        (fun acc a -> SSet.union acc (all_names_cps a))
        (SSet.singleton k) args
  | TPrimApp (_, args, k) ->
      List.fold_left
        (fun acc a -> SSet.union acc (all_names_cps a))
        (SSet.singleton k) args
  | TIf (c, t, e) ->
      SSet.union (all_names_cps c)
        (SSet.union (all_names_cps t) (all_names_cps e))
  | TSelect (record, _) -> all_names_cps record
  | TConstr (_, fields) ->
      List.fold_left
        (fun acc a -> SSet.union acc (all_names_cps a))
        SSet.empty fields
  | TCase (scrutinee, branches) ->
      List.fold_left
        (fun acc a -> SSet.union acc (all_names_cps a))
        (all_names_cps scrutinee) branches
  | THalt t -> all_names_cps t

(** A [fresh_var]/[fresh_cont] supply that can never rebind a name
    already in the rewritten term (R3-array): [make_avoid_namer term]
    snapshots every name in [term], and each draw skips candidates
    already taken, recording the minted name for later draws. Without
    a collision the first draw keeps the historical spelling, so real
    compiler outputs stay byte-identical. *)
let make_avoid_namer term =
  let taken = ref (all_names_cps term) in
  let draw mint prefix =
    let rec go () =
      let name = mint prefix in
      if SSet.mem name !taken then go ()
      else (taken := SSet.add name !taken; name)
    in
    go ()
  in
  (draw Transform_utils.fresh_var, draw Transform_utils.fresh_cont)

(** Array access optimization - optimize constant array indices *)
let optimize_array_accesses term =
  (* R3-array: draw every generated binder from one avoid-set over the
     input term, so a new [TLetCont] can neither capture a continuation
     the moved array expression jumps to nor shadow a term variable it
     reads. Historical spellings are kept when nothing collides. *)
  let fresh_var, fresh_cont = make_avoid_namer term in
  let rec loop term =
    match term with
    | TLocated (loc, inner) -> TLocated (loc, loop inner)
    | TPrimApp (PListNth, [ arr; index ], k) -> (
        match view index with
        | (* DEF-B-05: idx 0 sent [generate_access (idx-1)] into unbounded
             recursion; expand only non-negative *1-based* results. *)
        TValue (VInt idx) when idx >= 1 ->
            (* Constant array index - generate direct tail/head sequence *)
            stats.array_accesses_optimized <- stats.array_accesses_optimized + 1;
            let rec generate_access n lst =
              if n = 0 then TPrimApp (PHeadList, [ lst ], k)
              else
                (* L8: the generated names were non-fresh, so two array
                   accesses lowered in the same term collided on
                   tail_<n>_k. Freshen per expansion — through the
                   avoid-set, so they also avoid the term's own names. *)
                let k_tail = fresh_cont (Printf.sprintf "tail_%d_k" n) in
                let tail_var = fresh_var (Printf.sprintf "tail_%d" n) in
                TLetCont
                  ( k_tail,
                    [ tail_var ],
                    generate_access (n - 1) (TVar tail_var),
                    TPrimApp (PTailList, [ lst ], k_tail) )
            in
            (* Adjust for 1-based COBOL indexing. *)
            generate_access (idx - 1) arr
        | _ ->
            TPrimApp
              ( PListNth,
                List.map loop [ arr; index ],
                k ))
    | TLet (x, t1, t2) ->
        TLet (x, loop t1, loop t2)
    | TLetCont (k, params, cont_body, body) ->
        TLetCont (k, params, loop cont_body, loop body)
    | TApp (f, args) ->
        TApp (loop f, List.map loop args)
    | TContApp (k, args) ->
        TContApp (k, List.map loop args)
    | TPrimApp (op, args, k) ->
        TPrimApp (op, List.map loop args, k)
    | TIf (cond, t, e) ->
        TIf (loop cond, loop t, loop e)
    | TSelect (record, field) ->
        TSelect (loop record, field)
    | TConstr (tag, fields) -> TConstr (tag, List.map loop fields)
    | TCase (scrutinee, branches) ->
        TCase (loop scrutinee, List.map loop branches)
    | THalt t -> THalt (loop t)
    | (TValue _ | TVar _ | TError _) as t -> t
  in
  loop term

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

(* DEF-B-11: [min_int * -1] wraps back to [min_int] and the quotient
   check below divides by -1 again — which also wraps — so the check
   spuriously passes and the fold bakes a wrong constant (on some
   targets [min_int / -1] raises instead). Identity operands keep
   folding; every other [min_int] product defers to the runtime
   bigint primop. *)
let mul_no_overflow n1 n2 =
  if n1 = 0 || n2 = 0 then Some 0
  else if n1 = 1 then Some n2
  else if n2 = 1 then Some n1
  else if n1 = min_int || n2 = min_int then None
  else
    let r = n1 * n2 in
    if r / n2 = n1 then Some r else None

let rec fold_constants term =
  match term with
  | TLocated (loc, term) -> TLocated (loc, fold_constants term)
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
      (match (op, List.map view args') with
       | (PAdd, [TValue (VInt n1); TValue (VInt n2)]) ->
           fold_or_keep (add_no_overflow n1 n2)
       | (PSub, [TValue (VInt n1); TValue (VInt n2)]) ->
           fold_or_keep (sub_no_overflow n1 n2)
       | (PMul, [TValue (VInt n1); TValue (VInt n2)]) ->
           fold_or_keep (mul_no_overflow n1 n2)
       | (PDiv, [TValue (VInt n1); TValue (VInt n2)]) when n2 <> 0 ->
           (* DEF-A-01 / decision D-1(a): COBOL [DIVIDE] truncates toward
              zero, and [PDiv] lowers to UPLC's [quotientInteger], which
              truncates the same way (Haskell [quot], OCaml [/]). The old
              comment claiming UPLC's [divideInteger] shares this rounding
              was wrong — [divideInteger] floors — which is exactly why
              [PDiv] no longer lowers to it. *)
           (* DEF-B-11: [min_int / -1] overflows native [int] (wrap or
              hardware trap depending on target); leave it to the
              runtime bigint. *)
           if n1 = min_int && n2 = -1 then TPrimApp (op, args', k)
           else begin
             stats.constants_folded <- stats.constants_folded + 1;
             TContApp (k, [TValue (VInt (n1 / n2))])
           end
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
      (match view cond' with
       | TValue (VBool true) -> fold_constants t
       | TValue (VBool false) -> fold_constants e
       | _ -> TIf (cond', fold_constants t, fold_constants e))
  | TSelect (record, field) ->
      TSelect (fold_constants record, field)
  | TConstr (tag, fields) ->
      TConstr (tag, List.map fold_constants fields)
  | TCase (scrutinee, branches) ->
      TCase (fold_constants scrutinee, List.map fold_constants branches)
  | THalt t -> THalt (fold_constants t)
  | (TValue _ | TVar _ | TError _) as t -> t

(** Pin a scalar reference to its authored use, or its binding's producer
    where no authored use exists. A located binding owns its RHS; its appended
    continuation does not become a use of that binding's source statement.
    Run before optimizing the continuation, while those binding boundaries
    still exist. Explicit expression/statement uses keep their old policy. *)
let scalar_substitution_uses x producer term =
  let rec walk use_origin term =
    (* Keep the context outside the entire wrapper chain separate from the
       nearest authored location inside it. Wrapping a binding twice must
       not turn its appended continuation into a use of that statement. *)
    let rec located origin = function
      | TLocated (loc, inner) ->
          let origin = if loc.Cabol_common.Ast.filename = "" then origin else Some loc in
          TLocated (loc, located origin inner)
      | inner -> node origin inner
    and node origin = function
      | TLet (y, rhs, body) ->
          TLet (y, walk origin rhs,
            if y = x then body else walk use_origin body)
      | TLetCont (k, params, cont_body, body) ->
          (* The continuation can contain subsequent statements; only the
             invoking computation inherits this statement's authored use. *)
          TLetCont (k, params,
            (if List.mem x params then cont_body else walk use_origin cont_body),
            walk origin body)
      | inner -> walk_node origin inner
    in
    located use_origin term
  and walk_node use_origin term =
    match term with
    | TVar y when y = x ->
        TLocated (Option.value use_origin ~default:producer, term)
    | TValue _ | TVar _ | TError _ -> term
    | TLocated _ | TLet _ | TLetCont _ -> walk use_origin term
    | TApp (f, args) ->
        (match lambda_parts f args with
        | Some (param, param_term, body) ->
            if param = x then term
            else TApp (f, [param_term; walk use_origin body])
        | None -> TApp (walk use_origin f, List.map (walk use_origin) args))
    | TContApp (k, args) -> TContApp (k, List.map (walk use_origin) args)
    | TPrimApp (op, args, k) -> TPrimApp (op, List.map (walk use_origin) args, k)
    | TIf (c, t, e) -> TIf (walk use_origin c, walk use_origin t, walk use_origin e)
    | TSelect (record, field) -> TSelect (walk use_origin record, field)
    | TConstr (tag, fields) ->
        TConstr (tag, List.map (walk use_origin) fields)
    | TCase (scrutinee, branches) ->
        TCase (walk use_origin scrutinee, List.map (walk use_origin) branches)
    | THalt value -> THalt (walk use_origin value)
  in
  walk None term

(** Main optimization pass. The inherited origin is a fallback for raw
    scalar RHS values; already located replacements and variable aliases
    retain their existing substitution behavior. *)
let optimize_term term =
  (* Lane 86 r32 (review r30 B4): environment for closed simple values.
     A [TLet] whose value optimizes to a closed value ([TValue], or a
     [TVar] alias resolving through [env] to one) is bound in [env]
     instead of being substituted afterwards: uses resolve in place
     during the single traversal, so a chain of N simple lets costs
     one pass instead of N substitute walks plus N re-optimizations.
     Decisions are unchanged: closed values always pass
     [substitution_is_safe] ([would_capture] is vacuous for them), the
     stats count one firing per binding exactly as the eager inline
     did, and shadowing (term lets, cont params, lambda binders)
     mirrors [substitute] by removing the rebound name. Aliases to
     free variables keep the eager path (capture needs the whole-body
     check). *)
  let rec resolve env = function
    | TValue _ as v -> Some v
    | TVar y -> (
        try resolve env (VarMap.find y env) with Not_found -> None)
    | _ -> None
  in
  let rec optimize origin env term =
  match term with
  | TLocated (loc, term) ->
      let origin = if loc.Cabol_common.Ast.filename = "" then origin else Some loc in
      TLocated (loc, optimize origin env term)
  | TValue _ | TError _ -> term
  | TVar x as var -> (try VarMap.find x env with Not_found -> var)
  | TLet (x, t1, t2) ->
      let t1' = optimize origin env t1 in
      let t2 = match origin, t1' with
        | Some loc, TValue (VInt _ | VInteger _ | VString _ | VByteString _ | VBool _ | VUnit)
          when loc.Cabol_common.Ast.filename <> "" -> scalar_substitution_uses x loc t2
        | _ -> t2
      in
      (match resolve env t1' with
       | Some v ->
           stats.substitutions <- stats.substitutions + 1;
           optimize origin (VarMap.add x v env) t2
       | None ->
           let env' = VarMap.remove x env in
           let t2' = optimize origin env' t2 in
           (* If t1 is a simple value, substitute it directly — but only when
              that cannot capture a free variable of t1' under a binder in
              t2' (substitute does not alpha-rename). *)
           if is_simple_value t1' && substitution_is_safe x t1' t2' then (
             stats.substitutions <- stats.substitutions + 1;
             optimize origin env' (substitute x t1' t2')
           ) else TLet (x, t1', t2'))
  | TLetCont (k, params, cont_body, body) ->
      let env_cb =
        List.fold_left (fun e p -> VarMap.remove p e) env params
      in
      TLetCont (k, params, optimize origin env_cb cont_body, optimize origin env body)
  | TApp (f, args) -> (
      match lambda_parts f args with
      | Some (param, param_term, body) ->
          TApp
            ( optimize origin env f,
              [ param_term; optimize origin (VarMap.remove param env) body ] )
      | None -> TApp (optimize origin env f, List.map (optimize origin env) args))
  | TContApp (k, args) -> TContApp (k, List.map (optimize origin env) args)
  | TPrimApp (op, args, k) -> TPrimApp (op, List.map (optimize origin env) args, k)
  | TIf (cond, t, e) ->
      TIf (optimize origin env cond, optimize origin env t, optimize origin env e)
  | TSelect (record, field) -> TSelect (optimize origin env record, field)
  | TConstr (tag, fields) ->
      TConstr (tag, List.map (optimize origin env) fields)
  | TCase (scrutinee, branches) ->
      TCase (optimize origin env scrutinee, List.map (optimize origin env) branches)
  | THalt t -> THalt (optimize origin env t)
  in
  optimize None VarMap.empty term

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

let optimize_fixpoint ?(tag = "fixpoint") term =
  let rec go round term =
    note_cps_pass tag round term;
    let term' = optimize_all_passes term in
    if semantic_equal term term' then term' else go (round + 1) term'
  in
  go 0 term

let optimize_program_fixpoint prog =
  reset_stats ();
  let optimized = { prog with body = optimize_fixpoint ~tag:"o2" prog.body } in
  if stats.substitutions > 0 || stats.constants_folded > 0 || 
     stats.field_accesses_optimized > 0 || stats.array_accesses_optimized > 0 then
    Printf.eprintf "CPS optimizations: %d substitutions, %d constants folded, %d field accesses, %d array accesses\n"
      stats.substitutions stats.constants_folded 
      stats.field_accesses_optimized stats.array_accesses_optimized;
  optimized

(** Count occurrences of a variable in a term *)
let rec count_occurrences x = function
  | TLocated (_, term) -> count_occurrences x term
  | TValue _ -> 0
  | TVar y -> if y = x then 1 else 0
  | TLet (y, t1, t2) ->
      count_occurrences x t1 + (if y = x then 0 else count_occurrences x t2)
  | TLetCont (_, params, t1, t2) ->
      (if List.mem x params then 0 else count_occurrences x t1) +
      count_occurrences x t2
  | TApp (f, args) ->
      (match lambda_parts f args with
       | Some (param, _, body) ->
           if param = x then 0 else count_occurrences x body
       | None -> count_occurrences x f + List.fold_left (fun acc a -> acc + count_occurrences x a) 0 args)
  | TContApp (_, args) ->
      List.fold_left (fun acc a -> acc + count_occurrences x a) 0 args
  | TPrimApp (_, args, _) ->
      List.fold_left (fun acc a -> acc + count_occurrences x a) 0 args
  | TIf (cond, t, e) ->
      count_occurrences x cond + count_occurrences x t + count_occurrences x e
  | TSelect (record, _) -> count_occurrences x record
  | TConstr (_, fields) ->
      List.fold_left (fun acc a -> acc + count_occurrences x a) 0 fields
  | TCase (scrutinee, branches) ->
      count_occurrences x scrutinee
      + List.fold_left (fun acc a -> acc + count_occurrences x a) 0 branches
  | THalt t -> count_occurrences x t
  | TError _ -> 0

(** Check if a CPS term contains TError *)
let rec cps_contains_error = function
  | TLocated (_, term) -> cps_contains_error term
  | TError _ -> true
  | TValue _ | TVar _ -> false
  | TLet (_, t1, t2) -> cps_contains_error t1 || cps_contains_error t2
  | TLetCont (_, _, t1, t2) -> cps_contains_error t1 || cps_contains_error t2
  | TApp (f, args) -> cps_contains_error f || List.exists cps_contains_error args
  | TContApp (_, args) -> List.exists cps_contains_error args
  | TPrimApp (_, args, _) -> List.exists cps_contains_error args
  | TIf (cond, t, e) -> cps_contains_error cond || cps_contains_error t || cps_contains_error e
  | TSelect (record, _) -> cps_contains_error record
  | TConstr (_, fields) -> List.exists cps_contains_error fields
  | TCase (scrutinee, branches) ->
      cps_contains_error scrutinee || List.exists cps_contains_error branches
  | THalt t -> cps_contains_error t

(** Count occurrences of a continuation in TContApp position (directly applied).
    Lowering is nonrecursive ([codegen_textual.ml]): a same-named inner
    [TLetCont] binds only in its rest, so its definition still sees the
    outer [k] and is counted, while its rest belongs to the inner binding
    and is skipped. *)
let rec count_contapp_uses k = function
  | TLocated (_, term) -> count_contapp_uses k term
  | TValue _ | TVar _ | TError _ -> 0
  | TLet (_, t1, t2) -> count_contapp_uses k t1 + count_contapp_uses k t2
  | TLetCont (k', _, t1, _) when k' = k -> count_contapp_uses k t1
  | TLetCont (_, _, t1, t2) -> count_contapp_uses k t1 + count_contapp_uses k t2
  | TApp (f, args) ->
      count_contapp_uses k f
      + List.fold_left (fun acc a -> acc + count_contapp_uses k a) 0 args
  | TContApp (k', args) ->
      (if k' = k then 1 else 0) +
      List.fold_left (fun acc a -> acc + count_contapp_uses k a) 0 args
  | TPrimApp (_, args, _) ->
      List.fold_left (fun acc a -> acc + count_contapp_uses k a) 0 args
  | TIf (cond, t, e) ->
      count_contapp_uses k cond + count_contapp_uses k t + count_contapp_uses k e
  | TSelect (record, _) -> count_contapp_uses k record
  | TConstr (_, fields) ->
      List.fold_left (fun acc a -> acc + count_contapp_uses k a) 0 fields
  | TCase (scrutinee, branches) ->
      count_contapp_uses k scrutinee
      + List.fold_left (fun acc a -> acc + count_contapp_uses k a) 0 branches
  | THalt t -> count_contapp_uses k t

(** Count occurrences of a continuation in TPrimApp position (as result cont).
    Same nonrecursive scope as [count_contapp_uses]: a same-named inner
    [TLetCont]'s definition still sees the outer [k] and is counted,
    while its rest belongs to the inner binding and is skipped. *)
let rec count_primapp_uses k = function
  | TLocated (_, term) -> count_primapp_uses k term
  | TValue _ | TVar _ | TError _ -> 0
  | TLet (_, t1, t2) -> count_primapp_uses k t1 + count_primapp_uses k t2
  | TLetCont (k', _, t1, _) when k' = k -> count_primapp_uses k t1
  | TLetCont (_, _, t1, t2) -> count_primapp_uses k t1 + count_primapp_uses k t2
  | TApp (f, args) ->
      count_primapp_uses k f
      + List.fold_left (fun acc a -> acc + count_primapp_uses k a) 0 args
  | TContApp (_, args) ->
      List.fold_left (fun acc a -> acc + count_primapp_uses k a) 0 args
  | TPrimApp (_, args, k') ->
      (if k' = k then 1 else 0) +
      List.fold_left (fun acc a -> acc + count_primapp_uses k a) 0 args
  | TIf (cond, t, e) ->
      count_primapp_uses k cond + count_primapp_uses k t + count_primapp_uses k e
  | TSelect (record, _) -> count_primapp_uses k record
  | TConstr (_, fields) ->
      List.fold_left (fun acc a -> acc + count_primapp_uses k a) 0 fields
  | TCase (scrutinee, branches) ->
      count_primapp_uses k scrutinee
      + List.fold_left (fun acc a -> acc + count_primapp_uses k a) 0 branches
  | THalt t -> count_primapp_uses k t

(** Capped use counters (lane 86 r32 B4): exact 0/1/Many verdicts with
    early exit. Order-independent (addition commutes); shadowing skips are
    structural, so stopping after the 2nd hit returns the same verdict the
    full walk would for every [= 0], [= 1] and [> 0] test. *)
exception Many_uses
let rec count_contapp_capped k found = function
  | TLocated (_, term) -> count_contapp_capped k found term
  | TValue _ | TVar _ | TError _ -> found
  | TLet (_, t1, t2) ->
      let f = count_contapp_capped k found t1 in
      if f >= 2 then raise Many_uses else count_contapp_capped k f t2
  | TLetCont (k', _, t1, _) when k' = k -> count_contapp_capped k found t1
  | TLetCont (_, _, t1, t2) ->
      let f = count_contapp_capped k found t1 in
      if f >= 2 then raise Many_uses else count_contapp_capped k f t2
  | TApp (f, args) ->
      let fnd = count_contapp_capped k found f in
      if fnd >= 2 then raise Many_uses
      else
        List.fold_left
          (fun acc a ->
            if acc >= 2 then raise Many_uses
            else count_contapp_capped k acc a)
          fnd args
  | TContApp (k', args) ->
      let fnd = found + (if k' = k then 1 else 0) in
      if fnd >= 2 then raise Many_uses
      else
        List.fold_left
          (fun acc a ->
            if acc >= 2 then raise Many_uses
            else count_contapp_capped k acc a)
          fnd args
  | TPrimApp (_, args, _) ->
      List.fold_left
        (fun acc a ->
          if acc >= 2 then raise Many_uses
          else count_contapp_capped k acc a)
        found args
  | TIf (cond, t, e) ->
      let f = count_contapp_capped k found cond in
      if f >= 2 then raise Many_uses
      else
        let f = count_contapp_capped k f t in
        if f >= 2 then raise Many_uses else count_contapp_capped k f e
  | TSelect (record, _) -> count_contapp_capped k found record
  | TConstr (_, fields) ->
      List.fold_left
        (fun acc a ->
          if acc >= 2 then raise Many_uses
          else count_contapp_capped k acc a)
        found fields
  | TCase (scrutinee, branches) ->
      let f = count_contapp_capped k found scrutinee in
      List.fold_left
        (fun acc a ->
          if acc >= 2 then raise Many_uses
          else count_contapp_capped k acc a)
        f branches
  | THalt t -> count_contapp_capped k found t

let count_contapp_01 k body =
  try
    let n = count_contapp_capped k 0 body in
    if n >= 2 then `Many else if n = 1 then `One else `Zero
  with Many_uses -> `Many

let rec count_occ_capped x found = function
  | TLocated (_, term) -> count_occ_capped x found term
  | TValue _ -> found
  | TVar y -> if y = x then (if found >= 1 then raise Many_uses else 1) else found
  | TLet (y, t1, t2) ->
      let f = count_occ_capped x found t1 in
      if y = x then f else count_occ_capped x f t2
  | TLetCont (_, params, t1, t2) ->
      let f = (if List.mem x params then found else count_occ_capped x found t1) in
      count_occ_capped x f t2
  | TApp (f, args) -> (
      match lambda_parts f args with
      | Some (param, _, body) ->
          if param = x then found else count_occ_capped x found body
      | None ->
          let fnd = count_occ_capped x found f in
          List.fold_left
            (fun acc a ->
              if acc >= 2 then raise Many_uses
              else count_occ_capped x acc a)
            fnd args)
  | TContApp (_, args) ->
      List.fold_left
        (fun acc a ->
          if acc >= 2 then raise Many_uses
          else count_occ_capped x acc a)
        found args
  | TPrimApp (_, args, _) ->
      List.fold_left
        (fun acc a ->
          if acc >= 2 then raise Many_uses
          else count_occ_capped x acc a)
        found args
  | TIf (c, t, e) ->
      let f = count_occ_capped x found c in
      let f = count_occ_capped x f t in
      count_occ_capped x f e
  | TSelect (record, _) -> count_occ_capped x found record
  | TConstr (_, fields) ->
      List.fold_left
        (fun acc a ->
          if acc >= 2 then raise Many_uses
          else count_occ_capped x acc a)
        found fields
  | TCase (scrutinee, branches) ->
      let f = count_occ_capped x found scrutinee in
      List.fold_left
        (fun acc a ->
          if acc >= 2 then raise Many_uses
          else count_occ_capped x acc a)
        f branches
  | THalt t -> count_occ_capped x found t
  | TError _ -> found

let count_occ_01 x body =
  try
    let n = count_occ_capped x 0 body in
    if n >= 2 then `Many else if n = 1 then `One else `Zero
  with Many_uses -> `Many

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
  | TLocated (loc, term) -> TLocated (loc, eliminate_not term)
  | TLet (name, value, body) ->
      let is_bool expected term =
        match view term with
        | TValue (VBool actual) -> actual = expected
        | _ -> false
      in
      let as_var term =
        match view term with TVar var -> Some var | _ -> None
      in
      (* Direct pattern: let-bound NOT result used once as if-condition. *)
      (match (view value, view body) with
      | TIf (condition, when_false, when_true),
        TIf (condition_ref, then_branch, else_branch)
        when is_bool false when_false && is_bool true when_true
             && as_var condition_ref = Some name
             && count_occurrences name body = 1 ->
          inherit_locations value
            (inherit_locations body
               (TIf
                  ( eliminate_not condition,
                    eliminate_not else_branch,
                    eliminate_not then_branch )))
      | _ -> (
          (* Deeper pattern: a condition binding contains the direct NOT
             binding. Inspect through wrappers but retain those wrappers on
             the rebuilt inner conditional. *)
          match view body with
          | TLet (not_name, not_value, not_body) -> (
              match (view not_value, view not_body) with
              | TIf (condition_ref, when_false, when_true),
                TIf (not_ref, then_branch, else_branch)
                when is_bool false when_false && is_bool true when_true
                     && as_var condition_ref = Some name
                     && as_var not_ref = Some not_name
                     && count_occurrences name body = 1
                     && count_occurrences not_name not_body = 1 ->
                  TLet
                    ( name,
                      eliminate_not value,
                      inherit_locations body
                        (inherit_locations not_value
                           (inherit_locations not_body
                              (TIf
                                 ( TVar name,
                                   eliminate_not else_branch,
                                   eliminate_not then_branch )))) )
              | _ ->
                  TLet (name, eliminate_not value, eliminate_not body))
          | _ -> TLet (name, eliminate_not value, eliminate_not body)))
  (* Standard recursive descent. *)
  | TLetCont (k, params, t1, t2) ->
      TLetCont (k, params, eliminate_not t1, eliminate_not t2)
  | TApp (f, args) -> TApp (eliminate_not f, List.map eliminate_not args)
  | TContApp (k, args) -> TContApp (k, List.map eliminate_not args)
  | TPrimApp (op, args, k) -> TPrimApp (op, List.map eliminate_not args, k)
  | TIf (cond, t, e) -> TIf (eliminate_not cond, eliminate_not t, eliminate_not e)
  | TSelect (record, field) -> TSelect (eliminate_not record, field)
  | TConstr (tag, fields) -> TConstr (tag, List.map eliminate_not fields)
  | TCase (scrutinee, branches) ->
      TCase (eliminate_not scrutinee, List.map eliminate_not branches)
  | THalt t -> THalt (eliminate_not t)
  | (TValue _ | TVar _ | TError _) as t -> t

(** Arguments at the first [TContApp k] occurrence, if any. Used to
    check the capture-safety of continuation inlining before dropping
    the binding. Same nonrecursive scope as the use counters: a
    same-named inner [TLetCont]'s definition still sees the outer [k]
    and is searched, while its rest belongs to the inner binding — a
    use there is not the outer's, so the search ends undecided. *)
let rec find_contapp_args k = function
  | TLocated (_, term) -> find_contapp_args k term
  | TContApp (k', args) when k' = k -> Some args
  | TContApp (_, _) | TValue _ | TVar _ | TError _ -> None
  | TLet (_, t1, t2) ->
      (match find_contapp_args k t1 with Some a -> Some a | None -> find_contapp_args k t2)
  | TLetCont (k', _, t1, _) when k' = k -> find_contapp_args k t1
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
  | TSelect (record, _) -> find_contapp_args k record
  | TConstr (_, fields) ->
      List.fold_left
        (fun acc t -> match acc with Some _ -> acc | None -> find_contapp_args k t)
        None fields
  | TCase (scrutinee, branches) ->
      (match find_contapp_args k scrutinee with
       | Some _ as found -> found
       | None ->
           List.fold_left
             (fun acc t ->
               match acc with Some _ -> acc | None -> find_contapp_args k t)
             None branches)
  | THalt t -> find_contapp_args k t

(** Term-variable binders enclosing the single visible [TContApp k] use in
    [body], or [None] when the use cannot be located. The path starts at
    [body] (the inlined continuation's scope), so binders above the
    [TLetCont] node itself — which dominate the body both before and
    after the move — are excluded. Same nonrecursive scope as the use
    counters: a same-named inner [TLetCont]'s definition still sits
    under the outer binding, so it is visited with its params on the
    path; its rest belongs to the inner binding, so the search ends
    undecided there (which declines the inline). *)
let rec use_site_binders k term path =
  match term with
  | TLocated (_, t) -> use_site_binders k t path
  | TContApp (k', _) when k' = k -> Some path
  | TContApp _ | TValue _ | TVar _ | TError _ -> None
  | TLet (y, t1, t2) -> (
      match use_site_binders k t1 path with
      | Some _ as found -> found
      | None -> use_site_binders k t2 (y :: path))
  | TLetCont (k', params, t1, _) when k' = k ->
      use_site_binders k t1 (params @ path)
  | TLetCont (_, params, t1, t2) -> (
      match use_site_binders k t1 (params @ path) with
      | Some _ as found -> found
      | None -> use_site_binders k t2 path)
  | TApp (f, args) -> (
      match lambda_parts f args with
      | Some (param, _, body) -> (
          match use_site_binders k f path with
          | Some _ as found -> found
          | None -> use_site_binders k body (param :: path))
      | None ->
          List.fold_left
            (fun acc t ->
              match acc with
              | Some _ -> acc
              | None -> use_site_binders k t path)
            (use_site_binders k f path)
            args)
  | TPrimApp (_, args, _) ->
      List.fold_left
        (fun acc t ->
          match acc with
          | Some _ -> acc
          | None -> use_site_binders k t path)
        None args
  | TIf (c, t, e) -> (
      match use_site_binders k c path with
      | Some _ as found -> found
      | None -> (
          match use_site_binders k t path with
          | Some _ as found -> found
          | None -> use_site_binders k e path))
  | TSelect (record, _) -> use_site_binders k record path
  | TConstr (_, fields) ->
      List.fold_left
        (fun acc t ->
          match acc with
          | Some _ -> acc
          | None -> use_site_binders k t path)
        None fields
  | TCase (scrutinee, branches) -> (
      match use_site_binders k scrutinee path with
      | Some _ as found -> found
      | None ->
          List.fold_left
            (fun acc t ->
              match acc with
              | Some _ -> acc
              | None -> use_site_binders k t path)
            None branches)
  | THalt t -> use_site_binders k t path

(** No free variable of the inlined [cont_body] (other than [params],
    which are substituted away) may be captured by a binder enclosing
    the use site when the body moves there. This is the dual of
    [substitution_is_safe]: that guard covers the call-site arguments
    moving into the body; this one covers the body moving to the call
    site. Either direction captures silently — the FC03 fixture residual
    nested two same-named list builders and an earlier inline's
    substituted cell variable was recaptured at the second inline's
    site, flipping a reject to accept. *)
let body_vars_safe_at_use_site k params cont_body body =
  let bound =
    List.fold_left (fun acc param -> SSet.add param acc) SSet.empty params
  in
  let free = SSet.diff (free_vars_cps cont_body) bound in
  if SSet.is_empty free then true
  else
    match use_site_binders k body [] with
    | None -> false (* cannot locate the single use: decline *)
    | Some binders -> not (List.exists (fun b -> SSet.mem b free) binders)

(** Free continuation names of a CPS term, in both [TContApp] and
    [TPrimApp] result positions. Term and continuation namespaces are
    apart: term binders never bind continuations. Production lowering is
    nonrecursive ([codegen_textual.ml]): a [TLetCont]'s name binds only
    in its rest — its definition still sees the outer binding. *)
let rec free_conts_cps term =
  match term with
  | TLocated (_, term) -> free_conts_cps term
  | TValue _ | TVar _ | TError _ -> SSet.empty
  | TLet (_, t1, t2) -> SSet.union (free_conts_cps t1) (free_conts_cps t2)
  | TLetCont (k, _, t1, t2) ->
      SSet.union (free_conts_cps t1) (SSet.remove k (free_conts_cps t2))
  | TApp (f, args) -> (
      match lambda_parts f args with
      | Some (_, _, body) -> free_conts_cps body
      | None ->
          List.fold_left
            (fun acc a -> SSet.union acc (free_conts_cps a))
            (free_conts_cps f) args)
  | TContApp (k, args) ->
      List.fold_left
        (fun acc a -> SSet.union acc (free_conts_cps a))
        (SSet.singleton k) args
  | TPrimApp (_, args, k) ->
      List.fold_left
        (fun acc a -> SSet.union acc (free_conts_cps a))
        (SSet.singleton k) args
  | TIf (c, t, e) ->
      SSet.union (free_conts_cps c)
        (SSet.union (free_conts_cps t) (free_conts_cps e))
  | TSelect (record, _) -> free_conts_cps record
  | TConstr (_, fields) ->
      List.fold_left
        (fun acc a -> SSet.union acc (free_conts_cps a))
        SSet.empty fields
  | TCase (scrutinee, branches) ->
      List.fold_left
        (fun acc a -> SSet.union acc (free_conts_cps a))
        (free_conts_cps scrutinee) branches
  | THalt t -> free_conts_cps t

(** Continuation binders enclosing the single visible [TContApp k] use in
    [body], or [None] when the use cannot be located. The continuation
    counterpart of [use_site_binders]: term binders ([TLet], [TLetCont]
    params, [lambda]) never bind continuations and contribute nothing. A
    [TLetCont] name binds only in its rest (nonrecursive scope), so the
    definition is visited without it and the rest with it; a same-named
    inner [TLetCont]'s definition still sits under the outer binding, so
    its name counts there too, while its rest belongs to the inner one
    and ends the search. *)
let rec use_site_cont_binders k term path =
  match term with
  | TLocated (_, t) -> use_site_cont_binders k t path
  | TContApp (k', _) when k' = k -> Some path
  | TContApp _ | TValue _ | TVar _ | TError _ -> None
  | TLet (_, t1, t2) -> (
      match use_site_cont_binders k t1 path with
      | Some _ as found -> found
      | None -> use_site_cont_binders k t2 path)
  | TLetCont (k', _, t1, _) when k' = k -> (
      match use_site_cont_binders k t1 (k' :: path) with
      | Some _ as found -> found
      | None -> None)
  | TLetCont (k', _, t1, t2) -> (
      match use_site_cont_binders k t1 path with
      | Some _ as found -> found
      | None -> use_site_cont_binders k t2 (k' :: path))
  | TApp (f, args) -> (
      match lambda_parts f args with
      | Some (_, _, body) -> (
          match use_site_cont_binders k f path with
          | Some _ as found -> found
          | None -> use_site_cont_binders k body path)
      | None ->
          List.fold_left
            (fun acc t ->
              match acc with
              | Some _ -> acc
              | None -> use_site_cont_binders k t path)
            (use_site_cont_binders k f path)
            args)
  | TPrimApp (_, args, _) ->
      List.fold_left
        (fun acc t ->
          match acc with
          | Some _ -> acc
          | None -> use_site_cont_binders k t path)
        None args
  | TIf (c, t, e) -> (
      match use_site_cont_binders k c path with
      | Some _ as found -> found
      | None -> (
          match use_site_cont_binders k t path with
          | Some _ as found -> found
          | None -> use_site_cont_binders k e path))
  | TSelect (record, _) -> use_site_cont_binders k record path
  | TConstr (_, fields) ->
      List.fold_left
        (fun acc t ->
          match acc with
          | Some _ -> acc
          | None -> use_site_cont_binders k t path)
        None fields
  | TCase (scrutinee, branches) -> (
      match use_site_cont_binders k scrutinee path with
      | Some _ as found -> found
      | None ->
          List.fold_left
            (fun acc t ->
              match acc with
              | Some _ -> acc
              | None -> use_site_cont_binders k t path)
            None branches)
  | THalt t -> use_site_cont_binders k t path

(** No free continuation name of the inlined [cont_body] may be captured
    by a continuation binder enclosing the use site when the body moves
    there. This is the namespace dual of [body_vars_safe_at_use_site]:
    a [TPrimApp ... h] or [TContApp h] in the moved body must still
    invoke the same [h] after the move — moving [k]'s body beneath a
    different [TLetCont h] silently retargets it. [k] itself is included:
    the binding is dropped, so a self-reference in the moved body would
    dangle. *)
let cont_names_safe_at_use_site k cont_body body =
  let free = free_conts_cps cont_body in
  if SSet.is_empty free then true
  else
    match use_site_cont_binders k body [] with
    | None -> false (* cannot locate the single use: decline *)
    | Some binders ->
        (not (SSet.mem k free))
        && not (List.exists (fun b -> SSet.mem b free) binders)

(** The inliner substitutes parameters sequentially
    ([inline_cont] folds [substitute] left to right), while the
    per-argument check above inspects each substitution against the
    original body. A later parameter substitution can therefore rewrite
    a free variable introduced by an earlier one ([x := ctx] then
    [ctx := false] flips the caller's condition). Decline the call when
    any argument's free variables intersect the continuation's
    parameter names. Conservative: shadowing inside [cont_body] could
    make some of these calls safe, but declining never changes
    semantics. *)
let args_avoid_params params args =
  let bound =
    List.fold_left (fun acc param -> SSet.add param acc) SSet.empty params
  in
  List.for_all
    (fun arg -> SSet.is_empty (SSet.inter (free_vars_cps arg) bound))
    args

(** A free continuation name of a call-site argument is captured when
    the argument is substituted into [cont_body] and a free occurrence
    of [param] sits under a [TLetCont] binder naming that continuation:
    the use is retargeted to the inner binding. Term and continuation
    namespaces are apart — term binders never bind continuations — but
    term-variable shadowing still decides which [param] occurrences are
    free, and [TLetCont] scope is nonrecursive (its name binds only in
    its rest, so the definition is walked without it and the rest with
    it). [substitute] does not alpha-rename, so any such site is
    reported. *)
let arg_cont_captured_in_body param arg cont_body =
  let fc = free_conts_cps arg in
  if SSet.is_empty fc then false
  else
    let rec walk under shadowed = function
      | TLocated (_, term) -> walk under shadowed term
      | TVar y -> y = param && (not shadowed) && under
      | TValue _ | TError _ -> false
      | TLet (y, t1, t2) ->
          walk under shadowed t1
          || walk under (shadowed || y = param) t2
      | TLetCont (h, params, defn, rest) ->
          walk under (shadowed || List.mem param params) defn
          || walk (under || SSet.mem h fc) shadowed rest
      | TApp (f, args) -> (
          match lambda_parts f args with
          | Some (p, _, body) ->
              p <> param && walk under shadowed body
          | None ->
              walk under shadowed f
              || List.exists (walk under shadowed) args)
      | TContApp (_, args) -> List.exists (walk under shadowed) args
      | TPrimApp (_, args, _) -> List.exists (walk under shadowed) args
      | TIf (c, tt, e) ->
          walk under shadowed c || walk under shadowed tt
          || walk under shadowed e
      | TSelect (record, _) -> walk under shadowed record
      | TConstr (_, fields) -> List.exists (walk under shadowed) fields
      | TCase (s, branches) ->
          walk under shadowed s || List.exists (walk under shadowed) branches
      | THalt tt -> walk under shadowed tt
    in
    walk false false cont_body

(** Capture-safe iff no call-site argument's free continuation names can
    be captured by a continuation binder in [cont_body] at a free
    occurrence of the substituted parameter. This is the argumentward
    dual of [cont_names_safe_at_use_site]: that guard covers the body
    moving to the use site; this one covers the arguments moving into
    the body. Sequential substitution needs no extra clause here:
    [args_avoid_params] already keeps one argument's free variables
    from naming another parameter. *)
let args_conts_safe_in_body params args cont_body =
  List.for_all2
    (fun param arg -> not (arg_cont_captured_in_body param arg cont_body))
    params args

(** Conservative "cannot be safely dropped" analysis: true when evaluating
    [term] can abort the script, diverge, or jump somewhere the let body
    never runs, or produce a value whose evaluation can do any of these.
    [cps_contains_error] only sees literal [TError] nodes, so rule 2D
    happily deleted mid-sequence statements whose [TIf] wrapped a [THalt]
    branch or a mutating loop (DEF-B-02). Like [uplc/optimize.ml]'s
    [is_total], a false positive only declines a rewrite — it never
    changes program semantics. Rule 2B reuses it below (seed 860). Arm
    by arm ([Cps_ast.mli] term type, [cps_ast.mli:135-153]):
    - [TLocated]: transparent wrapper; recurse (locations never change
      evaluation, so the answer is exactly the inner term's).
    - [TError]: abort is failure — true. [THalt]: evaluating it
      evaluates its value, which can fail — true (a sound
      over-approximation; it only ever declines a rewrite).
    - [TContApp]/[TPrimApp]: a jump — the [TLet] body after one is
      unreachable, so dropping or duplicating it is unsound — true.
      (A primop also fails out-of-domain: division by zero, malformed
      Data, non-unit [PChooseUnit] scrutinee, and more.)
    - [TSelect]: lowers to UnConstrData / list projections under the
      CABOL field strategy — out-of-domain failure on malformed
      Data — true.
    - [TApp]: UPLC [Apply] is strict — it evaluates the head and every
      argument before the call — so every head except a syntactic
      lambda value counts as may-fail (round-1 review finding 1): a
      variable (potentially fix-bound recursion, the calling shape of
      every fix-combinator loop — divergence), a [TIf]/[TLet]/[TApp]
      (its evaluation can fail or diverge before the call), a
      [TContApp]/[TPrimApp] (a jump, never a callable value), a
      projection (out-of-domain decoding before the call), a non-lambda
      builtin value, and a malformed lambda application all abort,
      diverge, or jump on some input. Two total shapes:
      lambda-value formation ([lambda_parts] matches: codegen
      [codegen_textual.ml:304-323] emits a UPLC [Lambda] without
      evaluating the body) is total — false; and a beta-redex whose
      head is a syntactic lambda value through locations, applied to
      exactly its parameter count (one), is total iff the body and
      every argument are ([UPLC beta-reduction substitutes total
      values into a total body, which stays total]).
    - [TLet]/[TLetCont]: call-by-value evaluates [t1] then [t2]; either
      side failing fails the whole — the disjunction is sound. For
      [TLetCont] the disjunction is conservative, not evidence that
      both bodies execute eagerly (round-2 review qualification): the
      definition forms a lambda — a value whose body runs only when
      the continuation is jumped to — so a failing definition need not
      fail the whole term. Over-approximating it as may-fail only ever
      declines a rewrite, never changes semantics.
    - [TIf]: the condition is evaluated, then exactly one branch; any
      of the three failing fails the whole — the disjunction is sound.
      Kept exception (not a defect): a condition that is total but not
      a Bool at runtime still fails ([eval_reference.ml:535-539]
      ["ifThenElse: non-bool condition"], pluc [Type mismatch]); the
      compiler front-ends produce Bool conditions, so this stays under
      the documented well-typed assumption — see
      DEBT-UPLC-TOTALITY-WELL-TYPED-ASSUMPTION, which now records the
      CPS side with the seed-860 M3 output as the example.
    - [TValue]/[TVar]: values and (well-scoped) variable references
      never fail — false. *)
let rec cps_may_fail term =
  match term with
  | TLocated (_, term) -> cps_may_fail term
  | TError _ | THalt _ -> true
  | TContApp _ | TPrimApp _ -> true
  (* [TSelect] lowers to UnConstrData / list projections under the CABOL
     field strategy — out-of-domain failure on malformed Data. *)
  | TSelect _ -> true
  | TConstr (tag, fields) -> tag < 0 || List.exists cps_may_fail fields
  (* [TCase] can fail on out-of-range tags, empty-list 1-arm traps and
     arity mismatches, and [lam_wrap] branches are lambda values whose
     bodies (e.g. [TError]) are invisible to the scrutinee/branch walk
     below — so a [TCase] is never total (matches [TSelect]). *)
  | TCase _ -> true
  | TApp (f, args) -> (
      match lambda_parts f args with
      | Some _ -> false  (* lambda-value formation: the body is not evaluated *)
      | None -> (
          match view f with
          | TApp (g, gargs) -> (
              match lambda_parts g gargs with
              | Some (_, _, body) when List.length args = 1 ->
                  (* Beta-redex of a syntactic lambda value: total iff the
                     body and the argument are. *)
                  cps_may_fail body || List.exists cps_may_fail args
              | _ -> true)
          | _ -> true))
  | TLet (_, t1, t2) | TLetCont (_, _, t1, t2) ->
      cps_may_fail t1 || cps_may_fail t2
  | TIf (c, t, e) ->
      cps_may_fail c || cps_may_fail t || cps_may_fail e
  | TValue _ | TVar _ -> false

(** Totality guard for rule 2B call-site arguments: every argument that
    can fail or jump ([cps_may_fail]) must still be evaluated first
    on-shrink. The CPS the compiler implements is call-by-value:
    codegen emits [Apply (cont, arg)] for [TContApp], and both the
    reference evaluator and pluc evaluate every argument before the
    jump. Substituting [params := args] into [cont_body] must therefore
    not drop a failing argument (an unused parameter, seed 860: a
    rejecting script became accepting) nor move one into a branch the
    inputs skip (the conditional-move variant). A false positive only
    declines a rewrite — it never changes program semantics. The narrow
    exception keeps one obviously sound shape: a failing argument whose
    parameter occurs exactly once, as the halted value itself
    ([cont_body] is [THalt (TVar param)] through locations). Sound
    under the established non-tail halt semantics (round-1 review
    finding 2): [THalt v] means [v] everywhere — codegen lowers it to
    just [v] ([codegen_textual.ml:492-494]) and the halted value is
    evaluated strictly first — so replacing [jump k(arg)] with
    [THalt (arg)] evaluates [arg] exactly once, first, on both sides:
    nothing else in [cont_body] can fail or jump before or after it
    (the body is exactly the halt of the parameter), and a jump inside
    [arg] itself transfers identically on both sides. The failure is
    therefore preserved on both sides, including when the use site sits
    in a [TLet] RHS whose rest still runs afterwards on both sides. *)
let args_total_or_strict_halt_use params args cont_body =
  List.for_all2
    (fun param arg ->
      (not (cps_may_fail arg))
      || (count_occurrences param cont_body = 1
         && (match view cont_body with
            | THalt halted -> (
                match view halted with TVar q -> q = param | _ -> false)
            | _ -> false)))
    params args

(** Capture-safe and totality-safe iff inlining the continuation [k]'s
    body (binding [params]) at its call site preserves semantics: no
    call-site argument's free variable or continuation name is captured
    under a binder in [cont_body], and no failing argument is dropped
    or moved across a branch (see [args_total_or_strict_halt_use]). *)
let cont_inline_is_safe k params cont_body body =
  match find_contapp_args k body with
  | Some args when List.length args = List.length params ->
      args_avoid_params params args
      && List.for_all2
           (fun param arg -> substitution_is_safe param arg cont_body)
           params args
      && args_conts_safe_in_body params args cont_body
      && args_total_or_strict_halt_use params args cont_body
      && body_vars_safe_at_use_site k params cont_body body
      && cont_names_safe_at_use_site k cont_body body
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
  | TLocated (loc, term) -> TLocated (loc, shrink_term term)
  (* 2A: Identity continuation elimination.
     TLetCont(k, [x], TVar x, body) — continuation that just returns its argument.
     Replace TContApp(k, [arg]) with arg throughout body, then drop the TLetCont.
     Only safe when k has NO uses in TPrimApp position. *)
  | TLetCont (k, [x], cont_body, body)
    when (match view cont_body with TVar y -> x = y | _ -> false)
         && count_primapp_uses k body = 0 ->
      let body' = shrink_term (substitute_cont_app k body) in
      inherit_locations cont_body body'
  (* 2B: Immediate continuation inlining.
     TLetCont(k, params, cont_body, body) where k is used exactly once in
     a TContApp position and NEVER in TPrimApp position.
     Soundness (seed 860): the compiler's CPS is call-by-value — every
     TContApp argument is evaluated before the jump — so the inline must
     not drop a failing argument (unused parameter) or move one into a
     branch the inputs skip. [cont_inline_is_safe] therefore declines
     the inline when any call-site argument can fail or jump
     ([cps_may_fail], shared with rule 2D), except the single sound
     shape of a failing argument used exactly once as the halted value
     itself (see [args_total_or_strict_halt_use]). *)
  | TLetCont (k, params, cont_body, body) -> (
      match count_contapp_01 k body with
      | `Many | `Zero ->
          TLetCont (k, params, shrink_term cont_body, shrink_term body)
      | `One ->
          let primapp_uses = count_primapp_uses k body in
          if primapp_uses = 0
             && cont_inline_is_safe k params cont_body body then (
            let inlined = inline_cont k params cont_body body in
            shrink_term inlined)
          else TLetCont (k, params, shrink_term cont_body, shrink_term body))
  (* 2C: Dead code after error.
     TLet(x, TError msg, rest) — rest is unreachable, truncate. Sound:
     codegen [codegen_textual.ml:278-285] lowers the [TLet] to
     [Apply (Lambda (x, rest), Error)], and strict UPLC [Apply]
     evaluates the argument first, so the script fails before [rest]
     ever runs. A non-tail [THalt] RHS is NOT truncated (round-1
     review finding 2): codegen lowers [THalt v] to just [v]
     [codegen_textual.ml:492-494], so [TLet (x, THalt v, rest)] means
     [let x = v in rest] — [rest] still runs — and deleting it turns a
     rejection into an acceptance. Such bindings fall through to the
     general arm below, which keeps them: [cps_may_fail (THalt _)] is
     true, so a halt RHS is never dropped or inlined as dead. *)
  (* 2D: Single-use let inlining.
     TLet(x, rhs, body) where x occurs exactly once and rhs cannot
     abort, diverge, or move a failure across a branch. DEF-B-02: the
     old gate was [not (cps_contains_error rhs)], which is blind to
     [THalt], out-of-domain primops, and fix-combinator loops — so a
     mid-sequence [TLet (ignore, TIf (c, THalt, loop), rest)] was
     deleted wholesale at O3, changing accept/reject behavior. *)
  | TLet (x, t1, t2) ->
      (match view t1 with
      | TError msg -> inherit_locations t1 (TError msg)
      | _ ->
          let t1' = shrink_term t1 in
          let t2' = shrink_term t2 in
          (* Lane 86 r32 B4: capped count first — a 2+-use binding keeps
             its TLet without the may_fail/safety walks below. *)
          (match count_occ_01 x t2' with
          | `Many -> TLet (x, t1', t2')
          | (`Zero | `One) as occ ->
          let uses = (match occ with `Zero -> 0 | `One -> 1 | `Many -> 2) in
          let droppable = not (cps_may_fail t1') in
          if uses = 0 && droppable then
            t2'  (* Dead binding, provably total — safe to drop *)
          else if uses = 1 && droppable
                  && substitution_is_safe x t1' t2'
                  && not (arg_cont_captured_in_body x t1' t2') then (
            (* Single-use inline, but only when capture-free in both
               namespaces (substitute does not alpha-rename — see
               substitution_is_safe). Totality does not imply
               continuation-closed: a lambda formation is total but its
               body can name a continuation, so moving [t1'] below a
               [TLetCont] that rebinds one of its free continuation names
               would retarget the jump (R2 capture probe). The
               argumentward guard is [arg_cont_captured_in_body], shared
               with rule 2B's [args_conts_safe_in_body]. *)
            stats.substitutions <- stats.substitutions + 1;
            shrink_term (substitute x t1' t2')
          ) else
            TLet (x, t1', t2')))
  (* Recursive descent for all other forms *)
  | TApp (f, args) -> TApp (shrink_term f, List.map shrink_term args)
  | TContApp (k, args) -> TContApp (k, List.map shrink_term args)
  | TPrimApp (op, args, k) -> TPrimApp (op, List.map shrink_term args, k)
  | TIf (cond, t, e) -> TIf (shrink_term cond, shrink_term t, shrink_term e)
  | TSelect (record, field) -> TSelect (shrink_term record, field)
  | TConstr (tag, fields) -> TConstr (tag, List.map shrink_term fields)
  | TCase (scrutinee, branches) ->
      TCase (shrink_term scrutinee, List.map shrink_term branches)
  | THalt t -> THalt (shrink_term t)
  | (TValue _ | TVar _ | TError _) as t -> t

(** Replace TContApp(k, [arg]) with arg in term — for identity continuations.
    CORRECTNESS-3: the argument itself is rewritten — a use nested in
    [arg] names the same [k] (no shadowing binder sits between the two
    calls), so returning [arg] unchanged would leave a call to a binder
    that rule 2A is about to drop. Shadowing inside [arg] is still
    honored by the [TLetCont] arms below. *)
and substitute_cont_app k term =
  match term with
  | TLocated (loc, term) -> TLocated (loc, substitute_cont_app k term)
  | TContApp (k', [arg]) when k' = k -> substitute_cont_app k arg
  | TContApp (k', args) when k' = k ->
      (* Multi-arg identity cont — shouldn't happen but handle gracefully *)
      (match args with [a] -> a | _ -> TContApp (k', args))
  | TLet (x, t1, t2) -> TLet (x, substitute_cont_app k t1, substitute_cont_app k t2)
  (* Nonrecursive scope: a same-named inner binding covers only its rest;
     its definition still sees the outer [k] and is rewritten, while its
     rest belongs to the inner [k] and is left alone. *)
  | TLetCont (k', params, t1, t2) when k' = k ->
      TLetCont (k', params, substitute_cont_app k t1, t2)
  | TLetCont (k', params, t1, t2) ->
      TLetCont (k', params, substitute_cont_app k t1, substitute_cont_app k t2)
  | TApp (f, args) -> TApp (substitute_cont_app k f, List.map (substitute_cont_app k) args)
  | TContApp (k', args) -> TContApp (k', List.map (substitute_cont_app k) args)
  | TPrimApp (op, args, k') -> TPrimApp (op, List.map (substitute_cont_app k) args, k')
  | TIf (cond, t, e) -> TIf (substitute_cont_app k cond, substitute_cont_app k t, substitute_cont_app k e)
  | TSelect (record, field) -> TSelect (substitute_cont_app k record, field)
  | TConstr (tag, fields) ->
      TConstr (tag, List.map (substitute_cont_app k) fields)
  | TCase (scrutinee, branches) ->
      TCase (substitute_cont_app k scrutinee, List.map (substitute_cont_app k) branches)
  | THalt t -> THalt (substitute_cont_app k t)
  | (TValue _ | TVar _ | TError _) as t -> t

(** Inline continuation k(params)=cont_body at its single TContApp use site.
    Precondition: k has exactly 1 TContApp use and 0 TPrimApp uses. *)
and inline_cont k params cont_body term =
  match term with
  | TLocated (loc, term) ->
      TLocated (loc, inline_cont k params cont_body term)
  | TContApp (k', args) when k' = k ->
      (* Found the use site — substitute params with args *)
      List.fold_left2 (fun body param arg -> substitute param arg body) cont_body params args
  | TLet (x, t1, t2) -> TLet (x, inline_cont k params cont_body t1, inline_cont k params cont_body t2)
  (* Nonrecursive scope: a same-named inner binding covers only its rest;
     a [TContApp k] in its definition is the outer's and is inlined there
     (the [cont_inline_is_safe] guard already declined any body that a
     binder on that path could capture), while its rest belongs to the
     inner [k] and is left alone. *)
  | TLetCont (k', ps, t1, t2) when k' = k ->
      TLetCont (k', ps, inline_cont k params cont_body t1, t2)
  | TLetCont (k', ps, t1, t2) ->
      TLetCont (k', ps, inline_cont k params cont_body t1, inline_cont k params cont_body t2)
  | TApp (f, args) -> TApp (inline_cont k params cont_body f, List.map (inline_cont k params cont_body) args)
  | TContApp (k', args) -> TContApp (k', List.map (inline_cont k params cont_body) args)
  | TPrimApp (op, args, k') ->
      (* k should never appear here (guarded by primapp_uses = 0 check) *)
      TPrimApp (op, List.map (inline_cont k params cont_body) args, k')
  | TIf (cond, t, e) -> TIf (inline_cont k params cont_body cond, inline_cont k params cont_body t, inline_cont k params cont_body e)
  | TSelect (record, field) -> TSelect (inline_cont k params cont_body record, field)
  | TConstr (tag, fields) ->
      TConstr (tag, List.map (inline_cont k params cont_body) fields)
  | TCase (scrutinee, branches) ->
      TCase
        ( inline_cont k params cont_body scrutinee,
          List.map (inline_cont k params cont_body) branches )
  | THalt t -> THalt (inline_cont k params cont_body t)
  | (TValue _ | TVar _ | TError _) as t -> t

(** Run shrinking reductions to fixpoint *)
let shrink_fixpoint ?(tag = "shrink") term =
  let rec go round term =
    note_cps_pass tag round term;
    let term' = shrink_term term in
    if semantic_equal term term' then term' else go (round + 1) term'
  in
  go 0 term

(** Serializes whole-level optimization (RESOURCE-1). [stats] is one
    process-global record and every level resets it before its passes
    increment the counters, so two overlapping O1/O2 compiles used to
    interleave [reset_stats] with the increments and the published
    [stats] value (and the O1/O2 log line) mixed both runs' counters.
    The rewrite result never branches on the counters, but the
    published value is observable. Holding this mutex across
    reset→passes→report makes one call's counters atomic, so the
    global counter never exceeds what a single call can produce and a
    snapshot taken between calls is exactly the last call's.
    Locking order: [Compile.compile_from_cps] holds the compiler-state
    mutex ([Transform_utils.with_compiler_state_lock]) across the
    optimizer call, so the order here is always compiler-state mutex
    first, then [optimize_mutex]. Nothing under this lock acquires a
    second one ([Parse.with_parse_lock] wraps only the parse itself,
    outside this path), so there is no reverse acquisition. *)
let optimize_mutex = Mutex.create ()

let with_optimize_lock f =
  Mutex.lock optimize_mutex;
  Fun.protect ~finally:(fun () -> Mutex.unlock optimize_mutex) f

(** Lane-42 continuation-sharing depth cap (sub-O3 levels only):
    without the O3 float, top-hoisted shares add ~2 UPLC text levels
    each, and pluc refuses terms nested past 1024 (CU-059 sits at 956
    under L41). Cap CPS depth at 940/2.2 = 427, where 940 is the
    UPLC-text safety line and 2.2 conservatively bounds the observed
    O1/O2 codegen depth expansion (max 2.13 on corpus). Programs
    already at the cap keep lane-41 bytes, which flat-encode. *)
let sweep_depth_cap = 427

(** Lane-42 sub-O3 sweep floor (lane 42 W5): O1/O2 share only giant
    groups. The O1/O2 outputs carry cross-lane byte-identity and
    inline-count pins (CBL62 matrix O1, CBL37-unknown O1, backend
    producer seams at O1): measured pin-breaking sweep groups are
    34 nodes (matrix search cells), 49 (seams index conversion),
    109/264 (seams datum replacements), 113 (CBL37 search loop), so
    the sub-O3 floor sits above all of them. O1/O2 programs with only
    small duplicated exits keep lane-41 bytes exactly (pins hold);
    giants still share (the O1/O2 wins on large programs persist).
    O3 keeps the [Cps_sweep.min_share_nodes] floor (user
    decision 2026-11-02, option B): only groups large enough that no
    tracked program grows are shared, so default-level small-group
    wins the O3 pipeline keeps (e.g. CU-163/CU-230) are intentionally
    given up — a precise post-factor UPLC sharing pass (option D) is
    the follow-up lane that recovers them. *)
let sweep_sub_o3_floor = 300

(** Lane-42 continuation sharing (runs first, at the optimizer
    entry, once all threading/substitution/functions/chunks are
    complete): O3 shares groups above [Cps_sweep.min_share_nodes]
    (the optimizer compresses depth far below the pluc limit, so no
    depth cap is needed); O1/O2 share giants within [sweep_depth_cap]
    and above [sweep_sub_o3_floor]; O0 (no CPS optimizations) does
    not share.

    Lane-42 r6 (merge with lane 41 MAINX): the sweep runs at the
    optimizer entry, i.e. AFTER lane 41's always-on
    [Cps_sweep.assert_no_halt_erase] at the end of the CPS
    transform. The sweep's output must therefore still satisfy the
    guard invariant, so the guard is re-run on the sweep output here
    (always on, like the transform guard): any violation is a loud
    refusal, never a silent erasure. The re-check is sound for
    transform-produced trees (never fires on guard-passing input):
    the sweep creates no [TLet]
    (shares bind via [TLetCont], call sites become [TContApp] over
    variable operands, and [TContApp] operands are walked out of tail
    but hold no halt), and moves no [THalt] into a stricter position
    (hoisted bodies sit in [TLetCont] continuation position, which the
    guard walks in tail position; replaced occurrences become
    [TContApp], with [may_halt] false). A tree that passed the
    transform guard still passes after the sweep. Front ends that
    build CPS directly (CardaLog FC03 via [Cps_builder]) never pass
    the transform guard; the re-check reads their loop bindings
    through [TLocated] (lane 42 r10, F1), so genuine located-wrapped
    loop tails are not misread as halt-erasures. *)
let sweep_at_level level body =
  let checked swept =
    Cps_sweep.assert_no_halt_erase swept;
    swept
  in
  (* Lane-42 R7: reset the share count on every entry so readers never
     see a stale count (O0 and suppressed runs share nothing). *)
  Cps_sweep.sweep_last_shared := 0;
  match level with
  | Cabol_common.Optimization_level.O0 -> body
  | Cabol_common.Optimization_level.O1 | Cabol_common.Optimization_level.O2
    ->
      checked
        (Cps_sweep.sweep_shared_continuations
           ~depth_cap:(Some sweep_depth_cap)
           ~min_nodes:(Some sweep_sub_o3_floor) body)
  | Cabol_common.Optimization_level.O3 ->
      checked (Cps_sweep.sweep_shared_continuations body)

(** Apply optimizations based on level *)
let optimize_at_level level prog =
  with_optimize_lock (fun () ->
  match level with
  | Cabol_common.Optimization_level.O0 -> prog  (* No CPS optimizations *)
  | Cabol_common.Optimization_level.O1 ->
      reset_stats ();
      let optimized =
        { prog with body = optimize_term (sweep_at_level level prog.body) }
      in
      if stats.substitutions > 0 then
        Printf.eprintf "CPS optimizations: %d substitutions\n" stats.substitutions;
      optimized
  | Cabol_common.Optimization_level.O2 ->
      optimize_program_fixpoint
        { prog with body = sweep_at_level level prog.body }
      (* All optimizations with fixpoint *)
  | Cabol_common.Optimization_level.O3 ->
      (* O3: All O2 passes + NOT elimination + shrinking reductions *)
      (* Ruling 25 (C16): successful O3 compiles are silent; the O3
         statistics note broke that contract, so it no longer prints.
         No verbose switch reaches the optimizer to keep it behind.
         (COMMENT-2: the old wording claimed silence for every level,
         but the O1/O2 arms above still report their counters on
         stderr by design — the A1b cost tests pin that diagnostic —
         so the silence contract covers O3 only.) *)
      reset_stats ();
      let body =
        sweep_at_level level prog.body
        |> optimize_fixpoint ~tag:"o3-pre"    (* O2 passes first *)
        |> gate "notelim" eliminate_not (* Eliminate NOT patterns before shrinking *)
        |> gate "shrink" shrink_fixpoint (* Then CPS shrinking reductions *)
        |> optimize_fixpoint ~tag:"o3-post"    (* Re-run O2 to clean up after shrinking *)

      in
      { prog with body })
