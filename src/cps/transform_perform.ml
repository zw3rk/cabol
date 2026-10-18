(** PERFORM-statement CPS transforms.

    Extracted from {!Transform} so the main module stays under the
    1000-line guideline. Every function in this module takes a
    [transform_stmts] callback rather than calling into [Transform]
    directly — that's how we break the mutual recursion that used to
    pin all PERFORM logic to the [let rec ... and ...] group in
    [transform.ml].

    The callback signature is fixed by [transform_stmts_fn] below. *)

open Cabol_common.Ast
open Cps_ast
open Transform_context

module Utils = Transform_utils
module Error = Transform_error

let fresh_var = Utils.fresh_var
let fresh_cont = Utils.fresh_cont

(** Bind a primop result to a variable via a fresh identity
    continuation. Mirrors the helper of the same name in
    [transform.ml] / [transform_v3_helpers.ml]; replicated here so
    PERFORM transforms don't have to import transform.ml. *)
let bind_primop op args result_var body =
  let k = fresh_cont "perf" in
  TLetCont (k, [result_var], body, TPrimApp (op, args, k))
let mk_var = Utils.mk_var
let mk_value = Utils.mk_value

type transform_stmts_fn = context -> statement node list -> term

(* {1 Loop accumulator helpers}

   The fix combinator only threads its lambda parameters across
   iterations. Variables mutated in the loop body (ADD TO, SUBTRACT
   FROM, etc.) must be threaded as additional parameters, or their
   updates are lost between iterations. *)

let has_terminal_unit = Utils.has_terminal_unit
let replace_terminal_unit = Utils.replace_terminal_unit

(** Expand a PERFORM THRU range to paragraph names, mirroring
    [transform_perform_thru]'s index logic (including its
    case-sensitive comparison). Invalid ranges yield no sites here;
    the real transform raises on them as today. *)
let thru_range_names paragraph_names from_para to_para =
  let find_index name =
    let rec aux i = function
      | [] -> None
      | n :: _ when n = name -> Some i
      | _ :: rest -> aux (i + 1) rest
    in
    aux 0 paragraph_names
  in
  match (find_index from_para, find_index to_para) with
  | Some start_idx, Some end_idx when start_idx <= end_idx ->
      List.filteri (fun i _ -> i >= start_idx && i <= end_idx) paragraph_names
  | _ -> []

(** Count direct PERFORM sites per paragraph in a statement list
    (entry paragraph or error-handler bodies). Covers every statement
    form that can nest statements or PERFORMs. *)
let direct_sites_in_stmts paragraph_names stmts =
  let counts = Hashtbl.create 16 in
  let bump name =
    Hashtbl.replace counts name
      (1 + (match Hashtbl.find_opt counts name with Some n -> n | None -> 0))
  in
  let rec stmts_walk ss = List.iter stmt_walk ss
  and opt_walk = function Some ss -> stmts_walk ss | None -> ()
  and stmt_walk (s : statement node) =
    match s.node with
    | PerformStmt (PerformParagraph name) -> bump name
    | PerformStmt (PerformThru { from_para; to_para }) ->
        List.iter bump (thru_range_names paragraph_names from_para to_para)
    | PerformStmt
        (PerformVarying { body; _ } | PerformUntil { body; _ }
        | PerformVaryingMap { body; _ }) ->
        stmts_walk body
    | IfStmt { then_stmts; else_stmts; _ } ->
        stmts_walk then_stmts;
        opt_walk else_stmts
    | EvaluateStmt { when_clauses; when_other; _ } ->
        List.iter (fun (_, ss) -> stmts_walk ss) when_clauses;
        opt_walk when_other
    | EvaluateMatchingStmt { arms; when_other; _ } ->
        List.iter (fun arm -> stmts_walk arm.arm_stmts) arms;
        opt_walk when_other
    | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
        stmts_walk at_end;
        List.iter (fun (_, ss) -> stmts_walk ss) when_clauses
    | SearchStmt (SearchAll { at_end; when_clause = (_, ss); _ }) ->
        stmts_walk at_end;
        stmts_walk ss
    | AddStmt { on_size_error; not_on_size_error; _ }
    | SubtractStmt { on_size_error; not_on_size_error; _ }
    | ComputeStmt { on_size_error; not_on_size_error; _ } ->
        opt_walk on_size_error;
        opt_walk not_on_size_error
    | _ -> ()
  in
  stmts_walk stmts;
  counts

(** Direct callees of a statement list: PERFORM targets and THRU
    expansions at any depth. Derived from [direct_sites_in_stmts] so
    nesting coverage matches the site counter by construction. *)
let direct_callees paragraph_names stmts =
  let tbl = direct_sites_in_stmts paragraph_names stmts in
  Hashtbl.fold (fun name _ acc -> name :: acc) tbl []

(** Extra loop accumulators for function paragraphs PERFORMed in the
    loop body (transitively — through pasted paragraphs as well as
    directly): every WS variable those paragraphs write must be
    threaded, or updates are lost between iterations and UNTIL
    conditions read stale values. Only function paragraphs contribute
    — pasted paragraphs splice inline, so their TLets already scope
    over the recursive call. Empty on the default path, where the
    accumulator list is exactly [collect_body_mutations] as today. *)
let function_writes_in_body ctx body =
  let funcs = ctx.Transform_context.paragraph_function_writes in
  if funcs = [] then []
  else
    let paragraph_names = ctx.Transform_context.paragraph_names in
    let direct = direct_callees paragraph_names body in
    (* Transitive closure through pasted paragraphs: a loop that
       PERFORMs a pasted paragraph which PERFORMs a function must
       still thread the function's writes. *)
    let callees_of name =
      match
        List.assoc_opt name ctx.Transform_context.paragraph_callees
      with
      | Some cs -> cs
      | None -> []
    in
    let seen = Hashtbl.create 16 in
    let rec close names =
      List.iter
        (fun n ->
          if not (Hashtbl.mem seen n) then begin
            Hashtbl.replace seen n ();
            close (callees_of n)
          end)
        names
    in
    close direct;
    let reached =
      Hashtbl.fold (fun n _ acc -> n :: acc) seen []
    in
    List.concat_map
      (fun n ->
        match List.assoc_opt n funcs with
        | Some w -> w
        | None -> [])
      reached
    |> List.sort_uniq String.compare

(** Extend a loop body with the recursive call by replacing its
    terminal VUnit. Falls back to TLet wrapping if no terminal VUnit
    exists (e.g., body ends with THalt or a paragraph call). *)
let extend_body_with_recurse body_term recursive_call =
  if has_terminal_unit body_term then
    replace_terminal_unit body_term recursive_call
  else
    TLet (fresh_var "body_result", body_term, recursive_call)

(** {2 Paragraph reference markers}

    [PerformParagraph] and [PerformThru] emit sentinel terms that
    [Transform.transform_procedure] later replaces with the actual
    paragraph bodies once every paragraph has been transformed. The
    two-stage encoding (emit-then-substitute) is what lets paragraphs
    reference each other in either direction — a paragraph N can
    [PERFORM] a paragraph M whether M comes earlier or later in the
    source.

    The marker is [TVar "__cabol_perform_<name>"]. The double-
    underscore prefix is not a valid COBOL identifier so it can't
    collide with user names. *)

let perform_marker_prefix = "__cabol_perform_"

let perform_marker name = TVar (perform_marker_prefix ^ name)

(** True iff [v] is a paragraph-call sentinel; returns the paragraph
    name when so. *)
let perform_marker_name (v : string) =
  let p = perform_marker_prefix in
  let pl = String.length p in
  if String.length v > pl && String.sub v 0 pl = p
  then Some (String.sub v pl (String.length v - pl))
  else None

(** Walk a CPS term and replace [perform_marker name] occurrences with
    the corresponding entry in [bodies].

    Crucial detail: when a marker appears as the RHS of a
    [TLet (ignore, TVar marker, rest)] (which is how [sequence] wraps
    it when a paragraph PERFORM appears in the middle of a statement
    list), naively substituting [body] into the RHS slot confines the
    paragraph's TLet shadowings (ADD / MOVE etc.) to the RHS — they
    don't scope over [rest]. So mutations made by the paragraph don't
    survive the call.

    The fix: when we substitute in that position, splice the body via
    [replace_terminal_unit] so its terminal [VUnit] becomes [rest].
    That puts the paragraph's TLet chain in the outer binding scope
    where it shadows over everything that follows — matching the
    inline-splice semantics the original (forward-only) transformation
    relied on.

    Returns [(term', changed)] — [changed] tracks whether at least
    one substitution actually happened, so the outer fixed-point loop
    can detect convergence without physical-equality on the rebuilt
    tree.

    Markers whose target isn't in [bodies] are left alone — the
    structural validator catches the resulting free variable as a
    compiler bug, which matches the legacy behaviour. *)
let substitute_paragraph_markers bodies term =
  let changed = ref false in
  let resolve_marker name =
    match List.assoc_opt name bodies with
    | Some body -> changed := true; Some body
    | None -> None
  in
  let is_ignore_binding x =
    String.length x >= 7 && String.sub x 0 7 = "ignore_"
  in
  let rec sub t =
    match t with
    | TLocated (loc, term) -> TLocated (loc, sub term)
    | TLet (x, TVar v, rest) when perform_marker_name v <> None ->
        let name = Option.get (perform_marker_name v) in
        (match resolve_marker name with
         | Some body ->
             let body' = sub body in
             let rest' = sub rest in
             if Utils.has_terminal_unit body' then
               Utils.replace_terminal_unit body' rest'
             else
               (* DEF-B-01: the paragraph body ends in a term with no
                  terminal VUnit — a PERFORM VARYING/UNTIL loop
                  application (whose terminal is the TApp invocation,
                  transform_perform.ml), a paragraph transitively ending
                  in one, or a THalt. [replace_terminal_unit] returns
                  such a body unchanged, which silently discarded
                  [rest'] — every statement after [PERFORM P.] vanished
                  from the program. Keep the TLet wrapper instead: the
                  body still runs to completion, then [rest'] runs.
                  (Mutations made inside the body's own statement list
                  do not scope over [rest'] in this fallback — the same
                  shadowing rule as [CpsPatterns.sequence] and the
                  non-terminal statement wrapper in transform.ml.) *)
             TLet (x, body', rest')
         | None -> TLet (x, TVar v, sub rest))
    | TVar v ->
        (match perform_marker_name v with
         | Some name ->
             (match resolve_marker name with
              | Some body -> body
              | None -> t)
         | None -> t)
    | TValue _ -> t
    | TLet (x, e, body) ->
        let e' = sub e in
        let body' = sub body in
        if is_ignore_binding x
           && Utils.has_terminal_unit e' then begin
          changed := true;
          Utils.replace_terminal_unit e' body'
        end else
          TLet (x, e', body')
    | TLetCont (k, params, cont_body, arg) ->
        TLetCont (k, params, sub cont_body, sub arg)
    | TApp (f, args) -> TApp (sub f, List.map sub args)
    | TContApp (k, args) -> TContApp (k, List.map sub args)
    | TPrimApp (op, args, k) -> TPrimApp (op, List.map sub args, k)
    | TIf (c, th, el) -> TIf (sub c, sub th, sub el)
    | TSelect (rec_, f) -> TSelect (sub rec_, f)
    | THalt x -> THalt (sub x)
    | TError _ -> t
  in
  let result = sub term in
  (result, !changed)

(** True iff [stmts] contains an EXIT PERFORM at any depth in this
    loop's body — but NOT inside a nested PERFORM (whose own
    transform handles its own exit flag). Used by
    [transform_perform_*] to decide whether to allocate the
    synthetic exit_flag accumulator and rewrite the until-cond. *)
let rec body_has_exit_perform stmts =
  List.exists (fun (s : statement node) ->
    match s.node with
    | ExitPerformStmt -> true
    | IfStmt { then_stmts; else_stmts; _ } ->
        body_has_exit_perform then_stmts
        || (match else_stmts with
            | Some es -> body_has_exit_perform es
            | None -> false)
    | EvaluateStmt { when_clauses; when_other; _ } ->
        List.exists (fun (_, stmts) -> body_has_exit_perform stmts)
          when_clauses
        || (match when_other with
            | Some stmts -> body_has_exit_perform stmts
            | None -> false)
    | PerformStmt _ -> false  (* nested PERFORM scopes its own EXIT *)
    | _ -> false)
    stmts

(** Parent WS / LINKAGE name of an 88-level condition, same map as
    [Transform.transform_set_stmt]. [SET IS-OK TO TRUE] writes the
    parent flag, not the condition identifier. *)
let parent_of_condition condition_values id =
  let rec find = function
    | [] -> id
    | (var_name, conditions) :: rest ->
        if List.mem_assoc id conditions then var_name else find rest
  in
  find condition_values

(** Collect variables mutated in a statement list (AST level).
    Walks the body and returns unique variable names that are targets
    of ADD TO, SUBTRACT FROM, MOVE TO, COMPUTE, or SET (including
    SET <88> TO TRUE, which mutates the 88 parent). Only considers
    direct statements — mutations inside called paragraphs are
    invisible to the loop's scope. *)
let collect_body_mutations ?(condition_values = []) stmts =
  let dest_var = function
    | OpIdentifier id -> Some id
    | _ -> None
  in
  let rec collect acc (stmt : statement node) =
    match stmt.node with
    | AddStmt { dest; _ } ->
        (match dest_var dest with Some v -> v :: acc | None -> acc)
    | SubtractStmt { dest; _ } ->
        (match dest_var dest with Some v -> v :: acc | None -> acc)
    | ComputeStmt { dest; extra_dests; _ } ->
        dest :: extra_dests @ acc
    | MoveStmt (_, dest) ->
        (match dest_var dest with Some v -> v :: acc | None -> acc)
    | IfStmt { then_stmts; else_stmts; _ } ->
        let acc = List.fold_left collect acc then_stmts in
        (match else_stmts with
         | Some stmts -> List.fold_left collect acc stmts
         | None -> acc)
    | PerformStmt (PerformVarying { body; _ }) ->
        List.fold_left collect acc body
    | PerformStmt (PerformUntil { body; _ }) ->
        List.fold_left collect acc body
    | PerformStmt (PerformVaryingMap { body; _ }) ->
        List.fold_left collect acc body
    | EvaluateStmt { when_clauses; when_other; _ } ->
        let acc =
          List.fold_left
            (fun acc (_, stmts) -> List.fold_left collect acc stmts)
            acc when_clauses
        in
        (match when_other with
         | Some stmts -> List.fold_left collect acc stmts
         | None -> acc)
    | EvaluateMatchingStmt { arms; when_other; _ } ->
        let acc =
          List.fold_left
            (fun acc arm -> List.fold_left collect acc arm.arm_stmts)
            acc arms
        in
        (match when_other with
         | Some stmts -> List.fold_left collect acc stmts
         | None -> acc)
    | SetStmt (SetIndex (id, _)) -> id :: acc
    | SetStmt (SetCondition (id, _)) ->
        parent_of_condition condition_values id :: acc
    | StringStmt { target; _ } -> target :: acc
    | UnstringStmt { targets; _ } -> targets @ acc
    | InspectStmt { tallying; _ } -> tallying :: acc
    | InspectReplacingStmt { target; _ } -> target :: acc
    | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
        let acc = List.fold_left collect acc at_end in
        List.fold_left
          (fun acc (_, stmts) -> List.fold_left collect acc stmts)
          acc when_clauses
    | SearchStmt (SearchAll { at_end; when_clause = (_, stmts); _ }) ->
        let acc = List.fold_left collect acc at_end in
        List.fold_left collect acc stmts
    | CallStmt { returning; _ } ->
        (* DEF-B-07: a CALL's RETURNING variable is rebound inside the
           loop body; without threading it, post-loop reads (and UNTIL
           conditions) saw the stale pre-loop binding. *)
        (match returning with Some r -> r :: acc | None -> acc)
    | MoveCorresponding (_src_record, dest_record, _) ->
        (* DEF-B-07: MOVE CORRESPONDING writes every same-named
           subordinate of [dest_record]; the record name itself is the
           destination the loop must thread. *)
        dest_record :: acc
    | _ -> acc
  in
  List.sort_uniq String.compare (List.fold_left collect [] stmts)

(* {1 PERFORM transforms} *)

(** Transform PERFORM para1 THRU para2: execute all paragraphs in
    declaration order from [from_para] through [to_para] inclusive. *)
let transform_perform_thru ctx from_para to_para =
  let names = ctx.paragraph_names in
  let find_index name =
    let rec aux i = function
      | [] -> None
      | n :: _ when n = name -> Some i
      | _ :: rest -> aux (i + 1) rest
    in
    aux 0 names
  in
  match (find_index from_para, find_index to_para) with
  | Some start_idx, Some end_idx when start_idx <= end_idx ->
      let range_names =
        List.filteri (fun i _ -> i >= start_idx && i <= end_idx) names
      in
      Utils.CpsPatterns.sequence (List.map perform_marker range_names)
  | Some _, Some _ ->
      Error.raise (UnsupportedPattern
        (Printf.sprintf "PERFORM %s THRU %s: start paragraph must come before end paragraph"
           from_para to_para))
  | None, _ ->
      Error.raise (UnsupportedPattern
        (Printf.sprintf "PERFORM THRU: paragraph '%s' not found" from_para))
  | _, None ->
      Error.raise (UnsupportedPattern
        (Printf.sprintf "PERFORM THRU: paragraph '%s' not found" to_para))

(** Build the initial value passed to a fix-combinator accumulator
    lambda parameter (#160). When the accumulator name is a LINKAGE
    field, transform_identifier returns the Data field-access chain
    — but the lambda body uses the parameter as Integer (for
    ADD/SUB/COMPUTE) or ByteString (for MOVE/STRING/INSPECT) via
    the local_overrides redirect. UnIData / UnBData the initial
    value here so the lambda parameter's type matches what the
    body code expects. PIC type drives the unwrap choice; non-
    LINKAGE accumulators (WS variables) pass through unchanged. *)
let make_accumulator_init ctx acc =
  let raw = Transform_expr.transform_identifier ctx acc in
  let is_local = List.mem_assoc acc ctx.local_overrides in
  let is_linkage =
    not is_local
    && Field_resolver.find_field_hierarchical
         ctx.linkage_records ctx.linkage_param_names acc <> None
  in
  if not is_linkage then raw
  else
    let pic = Transform_expr.find_pic ctx acc in
    let is_bytestring =
      match pic with
      | Some p ->
          let has c = String.contains p c in
          has 'X' || has 'x' || has 'A' || has 'a'
      | None -> false
    in
    let unwrap_op = if is_bytestring then PUnBData else PUnIData in
    let unwrapped = fresh_var (acc ^ "_init_unwrap") in
    Transform_v3_helpers.bind_primop unwrap_op [raw] unwrapped (TVar unwrapped)

(** Build the optional EXIT-PERFORM short-circuit check for a loop.
    Returns a (maybe-extra-accumulator, body-wrapper-fn) pair:
    - When the body contains EXIT PERFORM, allocates a fresh
      exit_flag accumulator, returns the var + a wrapper that
      prepends `if exit_flag = 1 then on_exit else <body>` to the
      loop body. [on_exit] is the term to evaluate on early
      termination — usually [rest_term] so accumulator parameters
      stay in scope for code that runs after the loop.
    - Otherwise returns no extra accumulator and the identity
      wrapper. *)
let prepare_exit_flag ~on_exit body =
  if body_has_exit_perform body then
    let flag = fresh_var "exit_flag" in
    let wrap_loop_body inner =
      let k_eq = fresh_cont "exit_eq" in
      let eq_result = fresh_var "exit_check" in
      let exit_check =
        TLetCont (k_eq, [eq_result], TVar eq_result,
          TPrimApp (PEq,
            [mk_var flag; mk_value (VInt 1)], k_eq))
      in
      TIf (exit_check, on_exit, inner)
    in
    (Some flag, wrap_loop_body)
  else
    (None, fun inner -> inner)

(** Transform PERFORM VARYING: counter-based loop.
    Identifies variables mutated in the body (ADD TO, SUBTRACT FROM,
    etc.) and threads them as additional fix combinator parameters
    alongside the counter, so their updates survive across loop
    iterations.

    Post-loop persistence (#157): [rest_stmts] are the statements
    that follow the PERFORM in the enclosing statement list. They
    are transformed inside [body_ctx] (with the loop's local
    overrides in scope) and spliced into BOTH the until-cond branch
    and the exit-flag branch — so the lambda's accumulator parameters
    (which hold the loop's final mutated values) shadow the outer
    WS / LINKAGE bindings for any reference to those names in
    [rest_stmts]. Without this splicing, code after the PERFORM sees
    the initial WS / LINKAGE values regardless of what the loop did.

    When the body contains EXIT PERFORM, an extra exit_flag
    accumulator is threaded as well. EXIT PERFORM shadows it to 1;
    the next iteration's check short-circuits to [rest_term] and the
    loop exits. NB: any statements AFTER EXIT PERFORM within the SAME
    iteration still execute — the break takes effect at the next
    iteration boundary. For the canonical "EXIT PERFORM is the last
    statement in an IF block" pattern (e.g. multisig contracts) this
    matches COBOL semantics; for code that places work after EXIT
    PERFORM, the user should restructure with an outer IF. *)
let transform_perform_varying (transform_stmts : transform_stmts_fn)
    ctx ~rest_stmts ?cps_rest varying from by until body =
  let loop_var = fresh_var "loop" in
  (* DEF-B-09: fix-combinator self-applications used the literal binder
     "self", capturable by an exact-case user variable of that name. *)
  let self_v = fresh_var "self" in
  let counter_var = lookup_var ctx varying in
  let from_term = Transform_expr.transform_operand ctx from.node in
  let by_term = Transform_expr.transform_operand ctx by.node in

  let mutated =
    collect_body_mutations ~condition_values:ctx.condition_values body
  in
  (* DEBT-D9 hybrid: also thread what function paragraphs PERFORMed
     in the body write (transitively). Empty on the default path. *)
  let mutated =
    List.sort_uniq String.compare
      (mutated @ function_writes_in_body ctx body)
  in
  (* DEF-B-10: COBOL names are case-insensitive; the lexer preserves
     case, so `PERFORM VARYING ws-i` must still exclude the `WS-I`
     accumulator by spelling-insensitive comparison. *)
  let same_name = String.uppercase_ascii in
  let accumulators =
    List.filter (fun v -> same_name v <> same_name counter_var) mutated in

  let inner_overrides =
    List.map (fun acc -> (acc, acc)) accumulators @ ctx.local_overrides
  in
  let body_ctx_pre = {
    ctx with
    local_overrides = inner_overrides;
    current_loop_exit_flag = None;  (* tentative; filled below *)
  } in
  (* Transform rest_stmts in body_ctx so references to loop-mutated
     names resolve via the override to the lambda parameter. Empty
     list yields VUnit, matching the pre-#157 behaviour for PERFORMs
     that are the last statement of their enclosing list. *)
  (* DEBT-D9 hybrid: a function-body tail loop exits through the
     caller's return application instead of VUnit. Only the top tail
     loop of a function body passes [cps_rest]; every nested list
     uses the default, so mid-function exits keep sequencing. *)
  let rest_term =
    if rest_stmts = [] then
      match cps_rest with Some t -> t | None -> mk_value VUnit
    else transform_stmts body_ctx_pre rest_stmts
  in

  let (exit_flag_opt, wrap_with_exit_check) =
    prepare_exit_flag ~on_exit:rest_term body
  in
  let extra_accs = match exit_flag_opt with
    | Some f -> [f]
    | None -> []
  in
  let all_accumulators = accumulators @ extra_accs in

  let accumulator_inits =
    List.map (make_accumulator_init ctx) accumulators
    @ List.map (fun _ -> mk_value (VInt 0)) extra_accs
  in
  let body_ctx = { body_ctx_pre with current_loop_exit_flag = exit_flag_opt } in
  let until_cond = Transform_expr.transform_condition body_ctx until in
  let body_term = transform_stmts body_ctx body in

  let recursive_call =
    let k_inc = fresh_cont "inc" in
    let inc_result = fresh_var "inc_result" in
    TLet (counter_var,
      TLetCont (k_inc, [inc_result], TVar inc_result,
        TPrimApp (PAdd, [mk_var counter_var; by_term], k_inc)),
      TApp (mk_var self_v,
        mk_var counter_var :: List.map mk_var all_accumulators))
  in

  let body_with_recurse = extend_body_with_recurse body_term recursive_call in
  let core_body = TIf (until_cond, rest_term, body_with_recurse) in
  let loop_body = wrap_with_exit_check core_body in

  let wrapped_body = List.fold_right (fun acc inner ->
    TApp (mk_value (VBuiltin "lambda"), [mk_var acc; inner])
  ) all_accumulators loop_body in

  TLet (loop_var,
    TApp (mk_value (VBuiltin "fix"), [
      TApp (mk_value (VBuiltin "lambda"), [
        mk_var self_v;
        TApp (mk_value (VBuiltin "lambda"), [
          mk_var counter_var;
          wrapped_body
        ])
      ])
    ]),
    TApp (mk_var loop_var, from_term :: accumulator_inits))

(** Transform PERFORM UNTIL: condition-based loop (no counter).
    Like PERFORM VARYING, threads mutated variables through the fix
    combinator so updates survive across iterations. When no variables
    are mutated, uses a unit parameter for the recursive call.
    EXIT PERFORM is threaded via the same exit_flag mechanism.

    [rest_stmts] follow the same scheme as transform_perform_varying:
    transformed inside [body_ctx] so accumulator lambda parameters
    shadow outer WS / LINKAGE bindings for any reference in
    [rest_stmts]. (#157) *)
let transform_perform_until (transform_stmts : transform_stmts_fn)
    ctx ~rest_stmts ?cps_rest until body =
  let loop_var = fresh_var "loop" in
  (* DEF-B-09: freshen the fix-combinator self binder (see above). *)
  let self_v = fresh_var "self" in

  let mutated =
    collect_body_mutations ~condition_values:ctx.condition_values body
  in
  (* DEBT-D9 hybrid: also thread what function paragraphs PERFORMed
     in the body write (transitively). Empty on the default path. *)
  let mutated =
    List.sort_uniq String.compare
      (mutated @ function_writes_in_body ctx body)
  in
  let inner_overrides =
    List.map (fun acc -> (acc, acc)) mutated @ ctx.local_overrides
  in
  let body_ctx_pre = {
    ctx with
    local_overrides = inner_overrides;
    current_loop_exit_flag = None;
  } in
  (* DEBT-D9 hybrid: function-body tail loop exits (see above). *)
  let rest_term =
    if rest_stmts = [] then
      match cps_rest with Some t -> t | None -> mk_value VUnit
    else transform_stmts body_ctx_pre rest_stmts
  in

  let (exit_flag_opt, wrap_with_exit_check) =
    prepare_exit_flag ~on_exit:rest_term body
  in
  let extra_accs = match exit_flag_opt with
    | Some f -> [f]
    | None -> []
  in
  let all_accumulators = mutated @ extra_accs in

  let accumulator_inits =
    List.map (make_accumulator_init ctx) mutated
    @ List.map (fun _ -> mk_value (VInt 0)) extra_accs
  in
  let body_ctx = { body_ctx_pre with current_loop_exit_flag = exit_flag_opt } in
  let until_cond = Transform_expr.transform_condition body_ctx until in
  let body_term = transform_stmts body_ctx body in

  if all_accumulators = [] then begin
    let unit_var = fresh_var "u" in
    let recursive_call = TApp (mk_var self_v, [mk_value VUnit]) in
    let body_with_recurse = extend_body_with_recurse body_term recursive_call in
    let core_body = TIf (until_cond, rest_term, body_with_recurse) in
    let loop_body = wrap_with_exit_check core_body in

    TLet (loop_var,
      TApp (mk_value (VBuiltin "fix"), [
        TApp (mk_value (VBuiltin "lambda"), [
          mk_var self_v;
          TApp (mk_value (VBuiltin "lambda"), [
            mk_var unit_var;
            loop_body
          ])
        ])
      ]),
      TApp (mk_var loop_var, [mk_value VUnit]))
  end else begin
    let recursive_call =
      TApp (mk_var self_v, List.map mk_var all_accumulators) in
    let body_with_recurse = extend_body_with_recurse body_term recursive_call in
    let core_body = TIf (until_cond, rest_term, body_with_recurse) in
    let loop_body = wrap_with_exit_check core_body in

    let first_var = List.hd all_accumulators in
    let rest_vars = List.tl all_accumulators in
    let wrapped_body = List.fold_right (fun v inner ->
      TApp (mk_value (VBuiltin "lambda"), [mk_var v; inner])
    ) rest_vars loop_body in

    TLet (loop_var,
      TApp (mk_value (VBuiltin "fix"), [
        TApp (mk_value (VBuiltin "lambda"), [
          mk_var self_v;
          TApp (mk_value (VBuiltin "lambda"), [
            mk_var first_var;
            wrapped_body
          ])
        ])
      ]),
      TApp (mk_var loop_var, accumulator_inits))
  end

(** [transform_perform_varying_map] — iterate the entries of a
    Plutus Map. The map name must be declared with MAP-OF;
    [ctx.map_fields] supplies the key/value types so the per-
    iteration bindings of [key_var] and [value_var] can be
    unwrapped at the right type (raw bytestring for BYTESTRING,
    raw int for INTEGER, raw Data otherwise — registered via
    [Utils.mark_data_bound] in the DATA case so subsequent
    references skip the re-lift).

    Loop-accumulator threading mirrors [transform_perform_varying]:
    mutated WS variables are detected via
    [collect_body_mutations], shadowed in [local_overrides], and
    threaded through the fix combinator as additional lambda
    parameters so updates persist across iterations. *)
let transform_perform_varying_map (transform_stmts : transform_stmts_fn)
    ctx ~rest_stmts ?cps_rest ~key_var ~value_var ~map_name body =
  let map_decl =
    match List.assoc_opt map_name ctx.map_fields with
    | Some md -> md
    | None ->
        Error.raise (UnsupportedPattern
          (Printf.sprintf
            "PERFORM VARYING %s, %s IN %s — %s must be declared \
             MAP-OF KEY TO VALUE"
            key_var value_var map_name map_name))
  in
  (* Resolve the map identifier to its raw Data term BEFORE we
     install the local_overrides for key_var/value_var, otherwise
     a map_name colliding with a body-mutated accumulator would
     resolve to the lambda param. *)
  let map_term = Transform_expr.transform_identifier ctx map_name in

  let mutated =
    collect_body_mutations ~condition_values:ctx.condition_values body
  in
  (* DEBT-D9 hybrid: also thread what function paragraphs PERFORMed
     in the body write (transitively). Empty on the default path. *)
  let mutated =
    List.sort_uniq String.compare
      (mutated @ function_writes_in_body ctx body)
  in
  let accumulators =
    List.filter
      (fun v ->
         let u = String.uppercase_ascii v in
         u <> String.uppercase_ascii key_var
         && u <> String.uppercase_ascii value_var)
      mutated in
  let inner_overrides =
    (key_var, key_var)
    :: (value_var, value_var)
    :: List.map (fun acc -> (acc, acc)) accumulators
    @ ctx.local_overrides
  in
  (* Mark key_var / value_var as Data-bound when the declaration
     types them as DATA, so a downstream CALL "data-constr-tag"
     etc. on them skips the PIData re-lift. *)
  (match map_decl.key_type with
   | MapData -> Utils.mark_data_bound key_var
   | _ -> ());
  (match map_decl.value_type with
   | MapData -> Utils.mark_data_bound value_var
   | _ -> ());

  let body_ctx = {
    ctx with
    local_overrides = inner_overrides;
    current_loop_exit_flag = None;  (* EXIT PERFORM unsupported in v1 *)
  } in
  (* DEBT-D9 hybrid: function-body tail loop exits (see above). *)
  let rest_term =
    if rest_stmts = [] then
      match cps_rest with Some t -> t | None -> mk_value VUnit
    else transform_stmts body_ctx rest_stmts
  in
  let accumulator_inits =
    List.map (make_accumulator_init ctx) accumulators
  in
  let body_term = transform_stmts body_ctx body in

  let loop_var = fresh_var "mloop"   in
  let lst_var  = fresh_var "mlst"    in
  let entries_var = fresh_var "mentries" in

  let unwrap_op_for = function
    | MapBytestring -> Some PUnBData
    | MapInteger -> Some PUnIData
    | MapData -> None
  in
  let bind_key raw_k body =
    match unwrap_op_for map_decl.key_type with
    | None -> TLet (key_var, TVar raw_k, body)
    | Some op -> bind_primop op [TVar raw_k] key_var body
  in
  let bind_val raw_v body =
    match unwrap_op_for map_decl.value_type with
    | None -> TLet (value_var, TVar raw_v, body)
    | Some op -> bind_primop op [TVar raw_v] value_var body
  in

  (* DEF-B-09: freshen the fix-combinator self binder. *)
  let self_v = fresh_var "self" in
  let recursive_call =
    TApp (mk_var self_v,
      TVar "mtail" :: List.map mk_var accumulators)
  in
  let body_with_recurse = extend_body_with_recurse body_term recursive_call in

  let head_var = fresh_var "mhead" in
  let raw_k    = fresh_var "mraw_k" in
  let raw_v    = fresh_var "mraw_v" in
  let is_empty = fresh_var "mempty" in
  let is_zero  = fresh_var "miszero" in

  let iter_body =
    bind_primop PListLength [TVar lst_var] is_empty (
      TLet ("mzero", mk_value (VInt 0),
        bind_primop PEq [TVar is_empty; TVar "mzero"] is_zero (
          TIf (TVar is_zero,
            rest_term,
            bind_primop PHeadList [TVar lst_var] head_var (
              bind_primop PFstPair [TVar head_var] raw_k (
                bind_primop PSndPair [TVar head_var] raw_v (
                  bind_key raw_k (
                    bind_val raw_v (
                      bind_primop PTailList [TVar lst_var] "mtail"
                        body_with_recurse)))))))))
  in
  let wrapped_body = List.fold_right (fun acc inner ->
    TApp (mk_value (VBuiltin "lambda"), [mk_var acc; inner])
  ) accumulators iter_body in

  let fix_term =
    TApp (mk_value (VBuiltin "fix"), [
      TApp (mk_value (VBuiltin "lambda"), [
        mk_var self_v;
        TApp (mk_value (VBuiltin "lambda"), [
          mk_var lst_var;
          wrapped_body
        ])
      ])
    ])
  in
  TLet (loop_var, fix_term,
    bind_primop PUnMapData [map_term] entries_var (
      TApp (mk_var loop_var, TVar entries_var :: accumulator_inits)))

(** Top-level PERFORM dispatcher (no rest threading — used when the
    PERFORM is the only / final statement of its enclosing list). *)
let transform_perform_stmt (transform_stmts : transform_stmts_fn)
    ctx = function
  | PerformParagraph para ->
      perform_marker para
  | PerformThru { from_para; to_para } ->
      transform_perform_thru ctx from_para to_para
  | PerformVarying { varying; from; by; until; body } ->
      transform_perform_varying transform_stmts ctx ~rest_stmts:[] varying from by until body
  | PerformUntil { until; body } ->
      transform_perform_until transform_stmts ctx ~rest_stmts:[] until body
  | PerformVaryingMap { key_var; value_var; map_name; body } ->
      transform_perform_varying_map transform_stmts ctx ~rest_stmts:[]
        ~key_var ~value_var ~map_name body

(* {1 Pasted-size measurement (DEBT-D9 step 1)}

    Default-off diagnostic ([CABOL_DEBUG_PERFORM_SIZES=1] prints one
    line per paragraph to stderr). For every non-entry paragraph it
    reports:

    - [sites]: how many PERFORM sites reach it. The entry paragraph
      counts as one site; a site inside paragraph B counts
      [sites(B)] times, since B itself is pasted at each of its own
      sites. So [sites] is the number of copies of the paragraph in
      the fully pasted program.
    - [own_size]: CPS node count of its own body (markers count 1).
    - [pasted_size]: own body plus the pasted sizes of everything it
      PERFORMs, transitively — the number of CPS nodes this paragraph
      contributes to the final program when fully pasted.

    Pure arithmetic over the stage-1 bodies: it mints no fresh names
    and reorders nothing, so default output is unchanged. Runs before
    the substitution fixed point, so it also reports on programs
    whose expansion never finishes. Call graphs with PERFORM cycles
    do not converge; their numbers saturate and are flagged cyclic
    (the main pipeline still rejects them as today). *)

(** CPS node count. [TLocated] is transparent so source maps do not
    move the budget; every other node counts 1 plus its children. *)
let rec cps_node_count term =
  let sum counts = List.fold_left ( + ) 0 counts in
  match term with
  | TLocated (_, t) -> cps_node_count t
  | TValue _ | TVar _ | TError _ -> 1
  | TLet (_, e, b) -> 1 + cps_node_count e + cps_node_count b
  | TLetCont (_, _, c, a) -> 1 + cps_node_count c + cps_node_count a
  | TApp (f, args) -> 1 + cps_node_count f + sum (List.map cps_node_count args)
  | TContApp (_, args) -> 1 + sum (List.map cps_node_count args)
  | TPrimApp (_, args, _) -> 1 + sum (List.map cps_node_count args)
  | TIf (c, t, e) -> 1 + cps_node_count c + cps_node_count t + cps_node_count e
  | TSelect (e, _) -> 1 + cps_node_count e
  | THalt t -> 1 + cps_node_count t

(** Count paragraph-marker occurrences in a stage-1 body. Counts in
    every position, matching [substitute_paragraph_markers] which
    resolves markers wherever they occur. *)
let marker_occurrences term =
  let counts = Hashtbl.create 16 in
  let bump name =
    Hashtbl.replace counts name
      (1 + (match Hashtbl.find_opt counts name with Some n -> n | None -> 0))
  in
  let rec walk t =
    match t with
    | TLocated (_, t) -> walk t
    | TVar v -> (
        match perform_marker_name v with
        | Some name -> bump name
        | None -> ())
    | TValue _ | TError _ -> ()
    | TLet (_, e, b) ->
        walk e;
        walk b
    | TLetCont (_, _, c, a) ->
        walk c;
        walk a
    | TApp (f, args) ->
        walk f;
        List.iter walk args
    | TContApp (_, args) -> List.iter walk args
    | TPrimApp (_, args, _) -> List.iter walk args
    | TIf (c, t, e) ->
        walk c;
        walk t;
        walk e
    | TSelect (e, _) -> walk e
    | THalt t -> walk t
  in
  walk term;
  counts

(** Saturating arithmetic: expansions routinely exceed [max_int]
    terms, and the diagnostic must never raise. *)
let sat_cap = 1_000_000_000

let sat_add a b = min sat_cap (a + b)

let sat_mul a b = if a = 0 || b = 0 then 0 else min sat_cap (a * b)

type para_stat = { sites : int; own_size : int; pasted_size : int }

(** [paragraph_stats paragraph_names raw_bodies entry_stmts] computes
    per-paragraph [sites] and [pasted_size] over the stage-1 bodies.
    Returns the stats in paragraph order plus a [converged] flag
    (false when a PERFORM cycle kept the fixed point moving past its
    iteration cap — the pipeline still rejects such programs). *)
let paragraph_stats paragraph_names raw_bodies entry_stmts =
  let names = List.map fst raw_bodies in
  let n = List.length names in
  let occ_of name =
    match List.assoc_opt name raw_bodies with
    | Some body -> marker_occurrences body
    | None -> Hashtbl.create 0
  in
  let occ_tables = List.map (fun name -> (name, occ_of name)) names in
  let occ_in name target =
    match Hashtbl.find_opt (List.assoc name occ_tables) target with
    | Some c -> c
    | None -> 0
  in
  let entry_occs = direct_sites_in_stmts paragraph_names entry_stmts in
  let entry_occ target =
    match Hashtbl.find_opt entry_occs target with
    | Some c -> c
    | None -> 0
  in
  let own name =
    match List.assoc_opt name raw_bodies with
    | Some body -> cps_node_count body
    | None -> 0
  in
  (* Fixed point over both equations at once. DAG call graphs converge
     to the exact counts; cycles keep growing and are cut off by the
     same iteration budget shape the substitution loop uses. *)
  let max_iters = max 4 (4 * n) in
  let sites = Hashtbl.create (max 16 n) in
  let pasted = Hashtbl.create (max 16 n) in
  List.iter
    (fun name ->
      Hashtbl.replace sites name 0;
      Hashtbl.replace pasted name (own name))
    names;
  let converged = ref true in
  let iter = ref 0 in
  let changed = ref true in
  while !changed && !iter < max_iters do
    changed := false;
    incr iter;
    List.iter
      (fun name ->
        let s =
          List.fold_left
            (fun acc caller ->
              sat_add acc
                (sat_mul
                   (Hashtbl.find sites caller)
                   (occ_in caller name)))
            (entry_occ name) names
        in
        if s <> Hashtbl.find sites name then begin
          Hashtbl.replace sites name s;
          changed := true
        end;
        let p =
          List.fold_left
            (fun acc callee ->
              sat_add acc
                (sat_mul (occ_in name callee) (Hashtbl.find pasted callee)))
            (own name) names
        in
        if p <> Hashtbl.find pasted name then begin
          Hashtbl.replace pasted name p;
          changed := true
        end)
      names
  done;
  if !changed then converged := false;
  let stats =
    List.map
      (fun name ->
        ( name,
          {
            sites = Hashtbl.find sites name;
            own_size = own name;
            pasted_size = Hashtbl.find pasted name;
          } ))
      names
  in
  (stats, !converged)

(** Print one stderr line per paragraph when
    [CABOL_DEBUG_PERFORM_SIZES=1]. No output otherwise. *)
let maybe_report_paragraph_sizes ~paragraph_names ~raw_bodies ~entry_stmts =
  match Sys.getenv_opt "CABOL_DEBUG_PERFORM_SIZES" with
  | Some "1" -> (
      try
        let stats, converged =
          paragraph_stats paragraph_names raw_bodies entry_stmts
        in
        List.iter
          (fun (name, st) ->
            Printf.eprintf
              "cabol-perform-size para=%s sites=%d own=%d pasted=%d%s\n%!"
              name st.sites st.own_size st.pasted_size
              (if converged then "" else " cyclic"))
          stats
      with _ -> ())
  | _ -> ()

(** PERFORM dispatcher WITH rest threading (#157). [rest_stmts] are
    the statements that follow the PERFORM in the enclosing list.
    PerformVarying / PerformUntil splice [rest_stmts] inside their
    fix-combinator lambda so accumulator parameters shadow outer
    bindings. PerformParagraph / PerformThru fall back to the
    no-rest path — paragraph splicing already preserves mutations
    via [substitute_paragraph_markers]'s use of
    [replace_terminal_unit]. *)
let transform_perform_stmt_with_rest (transform_stmts : transform_stmts_fn)
    ctx ~rest_stmts = function
  | PerformParagraph para ->
      (* Mutations inside the paragraph splice through
         [replace_terminal_unit] when the marker is resolved. So
         sequencing the marker with the rest preserves persistence. *)
      let rest_term =
        if rest_stmts = [] then mk_value VUnit
        else transform_stmts ctx rest_stmts
      in
      Utils.CpsPatterns.sequence [perform_marker para; rest_term]
  | PerformThru { from_para; to_para } ->
      let thru_term = transform_perform_thru ctx from_para to_para in
      let rest_term =
        if rest_stmts = [] then mk_value VUnit
        else transform_stmts ctx rest_stmts
      in
      Utils.CpsPatterns.sequence [thru_term; rest_term]
  | PerformVarying { varying; from; by; until; body } ->
      transform_perform_varying transform_stmts ctx ~rest_stmts
        varying from by until body
  | PerformUntil { until; body } ->
      transform_perform_until transform_stmts ctx ~rest_stmts until body
  | PerformVaryingMap { key_var; value_var; map_name; body } ->
      transform_perform_varying_map transform_stmts ctx ~rest_stmts
        ~key_var ~value_var ~map_name body

(* {1 Shared-function hybrid (DEBT-D9 step 2)}

    A paragraph becomes ONE shared function iff it is reached from at
    least two PERFORM sites AND its fully pasted size exceeds
    [default_call_budget] CPS nodes. Every other paragraph is pasted
    exactly as today, through the same code path, so programs under
    the budget keep byte-identical UPLC.

    A function paragraph takes every WORKING-STORAGE variable it reads
    or writes (transitively) as value parameters — same-name lambda
    binders, so the proven loop-accumulator shadowing applies — and
    returns every variable it writes (transitively) through its return
    continuation, rebound at the call site to the same names. A
    closure never reads a WS variable from its definition site:
    references that would resolve to outer bindings are shadowed by
    the parameters.

    Test-only override [CABOL_DEBUG_PERFORM_CALL_BUDGET=<n>] replaces
    the budget (n=0: every paragraph reached from two or more sites
    becomes a function). Like [CABOL_DEBUG_UPLC_DISABLE]
    (src/uplc/optimize.ml) it is default-off and must not change
    default output. *)

(** Hybrid PERFORM budget in CPS nodes (measurement: lode/DEBT.md
    DEBT-D9; S=7000 sits 35% above the largest multi-site pasted
    paragraph of any program that compiles today (CU-044, 5185 nodes)
    and 26% below the smallest CU-229 paragraph that must be shared
    (FOLD-SPARSE-16, 9413 nodes)). *)
let default_call_budget = 7000

let call_budget () =
  match Sys.getenv_opt "CABOL_DEBUG_PERFORM_CALL_BUDGET" with
  | None -> default_call_budget
  | Some s -> (
      match int_of_string_opt (String.trim s) with
      | Some n when n >= 0 -> n
      | _ -> default_call_budget)

(** Transitive WORKING-STORAGE writes per paragraph: direct writes
    ([collect_body_mutations], which already maps SET 88 names to
    their parents) plus everything the paragraph's callees write.
    Iterated to a fixpoint; cyclic paragraphs are excluded from
    function compilation before this map is consulted. *)
let transitive_writes paragraph_names para_stmts condition_values =
  let direct name =
    match List.assoc_opt name para_stmts with
    | Some stmts -> collect_body_mutations ~condition_values stmts
    | None -> []
  in
  let names = List.map fst para_stmts in
  let callees name =
    match List.assoc_opt name para_stmts with
    | Some stmts -> direct_callees paragraph_names stmts
    | None -> []
  in
  let writes = Hashtbl.create (max 16 (List.length names)) in
  List.iter (fun n -> Hashtbl.replace writes n (direct n)) names;
  let max_iters = max 4 (4 * List.length names) in
  let iter = ref 0 in
  let changed = ref true in
  while !changed && !iter < max_iters do
    changed := false;
    incr iter;
    List.iter
      (fun name ->
        let cur = Hashtbl.find writes name in
        let add =
          List.concat_map
            (fun c ->
              match Hashtbl.find_opt writes c with
              | Some w -> w
              | None -> [])
            (callees name)
        in
        let merged = List.sort_uniq String.compare (cur @ add) in
        if merged <> cur then begin
          Hashtbl.replace writes name merged;
          changed := true
        end)
      names
  done;
  writes

(** Paragraphs that can reach themselves through PERFORM edges. These
    keep today's behaviour: pasted, so the substitution fixed point
    still rejects true cycles exactly as today. *)
let cyclic_paragraphs paragraph_names para_stmts =
  let callees name =
    match List.assoc_opt name para_stmts with
    | Some stmts -> direct_callees paragraph_names stmts
    | None -> []
  in
  let reaches_self start =
    let rec visit seen name =
      if name = start && seen <> [] then true
      else if List.mem name seen then false
      else
        List.exists (visit (name :: seen)) (callees name)
    in
    List.exists (visit []) (callees start)
  in
  List.filter reaches_self (List.map fst para_stmts)

(** All identifiers declared anywhere in the LINKAGE SECTION (field
    names at any level, condition names, and the linkage parameter
    names). Reads of these resolve through preamble-bound field
    chains — immutable and visible inside a function — so they must
    never become value parameters; writes to them cannot be returned
    through a continuation and disqualify the paragraph. *)
let linkage_declared_names ctx =
  let rec entry_names acc entries =
    List.fold_left
      (fun acc entry ->
        match entry.Cabol_common.Ast.node with
        | Cabol_common.Ast.DataDescription desc ->
            entry_names (desc.name :: acc) desc.subordinates
        | Cabol_common.Ast.ConditionName cn -> cn.cn_name :: acc)
      acc entries
  in
  let fields =
    List.concat_map
      (fun (_, _, entries) -> entry_names [] entries)
      ctx.Transform_context.linkage_records
  in
  fields @ ctx.Transform_context.linkage_param_names

(** 88 condition-name spellings (mapped to their parent variable by
    the transform, so the spelling itself must never become a
    parameter). *)
let condition_spellings ctx =
  List.concat_map
    (fun (_, conds) -> List.map fst conds)
    ctx.Transform_context.condition_values

(** Lambda-aware free variables of a body. Binder handling mirrors
    [Cps_validator.free_vars]: [TApp (VBuiltin "lambda", [TVar p; b])]
    binds [p], as do [TLet] and [TLetCont]. *)
let body_free_vars term =
  let module S = Set.Make (String) in
  let rec fv bound = function
    | TLocated (_, t) -> fv bound t
    | TValue _ -> S.empty
    | TVar x -> if S.mem x bound then S.empty else S.singleton x
    | TLet (x, e, b) -> S.union (fv bound e) (fv (S.add x bound) b)
    | TLetCont (_, ps, c, a) ->
        let inner = List.fold_left (fun s p -> S.add p s) bound ps in
        S.union (fv inner c) (fv bound a)
    | TApp (TValue (VBuiltin "lambda"), [ TVar p; b ]) ->
        fv (S.add p bound) b
    | TApp (f, args) ->
        List.fold_left
          (fun s t -> S.union s (fv bound t))
          (fv bound f) args
    | TContApp (_, args) ->
        List.fold_left (fun s t -> S.union s (fv bound t)) S.empty args
    | TPrimApp (_, args, _) ->
        List.fold_left (fun s t -> S.union s (fv bound t)) S.empty args
    | TIf (c, t, e) ->
        S.union (fv bound c) (S.union (fv bound t) (fv bound e))
    | TSelect (e, _) -> fv bound e
    | THalt t -> fv bound t
    | TError _ -> S.empty
  in
  fv S.empty term

(** Sorted free-variable list (for the interface; sets do not cross
    it). *)
let body_free_vars_list term =
  let module S = Set.Make (String) in
  S.elements (body_free_vars term)

(** True iff [v] occurs free in [term] (binder-aware, as above). *)
let uses_var v term =
  let module S = Set.Make (String) in
  S.mem v (body_free_vars term)

(** Parameters of a function paragraph: every name its raw body reads
    free (these resolve to definition-site or outer bindings, so they
    must be shadowed by parameters bound to call-site values) plus
    every variable it writes transitively (written names are bound
    inside the body, so a pure free-variables pass would miss
    write-only names — yet the call must pass their current values
    and the continuation must return them).

    Excluded: perform markers (not values), LINKAGE names (field
    chains stay valid inside the function), REDEFINES spellings
    (computed by extraction over their base, which is a parameter),
    and 88 spellings (mapped to their parent). Locally-bound names —
    fresh temporaries, match binds, SEARCH indexes bound inside the
    paragraph — are not free in the raw body, so they never enter;
    names bound at a call site but outside the paragraph (a caller's
    SEARCH index) are free and correctly become parameters. *)
let function_params ~ctx ~trans_writes ~raw_body =
  let module S = Set.Make (String) in
  let free = body_free_vars raw_body in
  let free =
    S.filter (fun v -> perform_marker_name v = None) free
  in
  let linkage = linkage_declared_names ctx in
  let conds = condition_spellings ctx in
  let redefs = List.map fst ctx.Transform_context.redefines in
  let excluded v =
    List.mem v linkage || List.mem v conds || List.mem v redefs
  in
  let from_free = S.filter (fun v -> not (excluded v)) free in
  let from_writes =
    List.filter (fun v -> not (excluded v)) trans_writes
  in
  List.sort_uniq String.compare
    (S.elements from_free @ from_writes)

(** A shared-function candidate that passed every guard. *)
type func_spec = {
  pname : string;  (** source paragraph name *)
  fname : string;  (** TLet-bound shared function name *)
  kname : string;  (** return-continuation binder *)
  params : string list;  (** value parameters (WS names) *)
  results : string list;  (** variables returned through [kname] *)
}

(** Selection result: function specs in topological order (callees
    before callers) plus paste reasons for candidates that failed a
    guard. *)
type selection = {
  funcs : func_spec list;
  punts : (string * string) list;
}

(** Select function paragraphs: reached from at least two PERFORM
    sites AND fully pasted size above the budget, minus the guards
    below. Paragraphs that fail a guard are pasted exactly as today.
    Guards: PERFORM cycles (today's rejection preserved); transitive
    LINKAGE writes (field chains cannot be returned); mixed-case
    spellings of one variable in the parameter set (shadowing would
    split by spelling). *)
let select_functions ~ctx ~para_stmts ~raw_bodies ~entry_stmts =
  let paragraph_names = ctx.Transform_context.paragraph_names in
  let budget = call_budget () in
  let stats, _ = paragraph_stats paragraph_names raw_bodies entry_stmts in
  let trans = transitive_writes paragraph_names para_stmts
      ctx.Transform_context.condition_values in
  let trans_writes_of name =
    match Hashtbl.find_opt trans name with Some w -> w | None -> []
  in
  let cyclic = cyclic_paragraphs paragraph_names para_stmts in
  let linkage = linkage_declared_names ctx in
  let punts = ref [] in
  let punt name reason = punts := (name, reason) :: !punts in
  let candidates =
    List.filter_map
      (fun (name, st) ->
        if st.sites < 2 then None
        else if st.pasted_size <= budget then None
        else if List.mem name cyclic then begin
          punt name "PERFORM cycle reaches itself (rejected as today)";
          None
        end
        else
          let writes = trans_writes_of name in
          match List.find_opt (fun w -> List.mem w linkage) writes with
          | Some w ->
              punt name
                (Printf.sprintf
                   "transitively writes LINKAGE variable %s" w);
              None
          | None -> (
              match List.assoc_opt name raw_bodies with
              | None -> None
              | Some raw_body ->
                  let params =
                    function_params ~ctx ~trans_writes:writes
                      ~raw_body
                  in
                  let uppers = List.map String.uppercase_ascii params in
                  let uniq =
                    List.sort_uniq String.compare uppers
                  in
                  if List.length uniq <> List.length uppers then begin
                    punt name
                      "mixed-case spellings of one variable in parameters";
                    None
                  end
                  else
                    Some
                      {
                        pname = name;
                        (* Emitted names start with a letter (UPLC text
                           names, as checked by [pluc --parse-only],
                           reject leading underscores) and contain
                           underscores (illegal in COBOL identifiers,
                           so user code cannot collide). *)
                        fname =
                          fresh_var ("cabol_perf_fn_" ^ name);
                        kname = fresh_var "cabol_perf_ret";
                        params;
                        results =
                          List.sort_uniq String.compare writes;
                      }))
      stats
  in
  (* Topological order, callees before callers; names sorted for
     determinism. Cycles were punted above, so this terminates. *)
  let cand_names = List.map (fun c -> c.pname) candidates in
  let callees_of name =
    match List.assoc_opt name para_stmts with
    | Some stmts ->
        List.filter
          (fun c -> List.mem c cand_names)
          (direct_callees paragraph_names stmts)
    | None -> []
  in
  let ordered = ref [] in
  let visited = Hashtbl.create 16 in
  let rec visit name =
    if not (Hashtbl.mem visited name) then begin
      Hashtbl.replace visited name ();
      List.iter visit
        (List.sort String.compare (callees_of name));
      ordered := name :: !ordered
    end
  in
  List.iter visit (List.sort String.compare cand_names);
  (* [ordered] is callers-before-callees (post-order cons); reverse
     so callees define first (outermost TLet). *)
  let by_name n = List.find (fun c -> c.pname = n) candidates in
  let funcs = List.map by_name (List.rev !ordered) in
  { funcs; punts = List.rev !punts }

(* {2 Call construction and resolution} *)

(** Nest single-param value lambdas: [lambda v1 (lambda v2 ... body)],
    the same encoding the fix-combinator loops use. *)
let nest_lambdas vars body =
  List.fold_right
    (fun v inner -> TApp (mk_value (VBuiltin "lambda"), [ mk_var v; inner ]))
    vars body

(** The return application: [k result1 ... resultN]. *)
let return_app k results = TApp (mk_var k, List.map mk_var results)

(** Build a call site for [spec] with continuation [rest]: [TLet (kc,
    \results.rest, f params kc)]. The outer TLet that held the marker
    is dropped as dead: the call never falls through to it (the
    function returns through [kc], aborts, or diverges — exactly the
    conditions under which the pasted body would not reach it
    either). [results] rebound to the same names shadows outer
    bindings for [rest], so statements after the PERFORM see the new
    values exactly as the pasted form does. *)
let build_call spec rest =
  let kc = fresh_var "cabol_perf_ret" in
  let app =
    TApp (mk_var spec.fname, List.map mk_var spec.params @ [ mk_var kc ])
  in
  TLet (kc, nest_lambdas spec.results rest, app)

(** True iff some loop in [stmts] (at any depth) has a function
    paragraph in its transitive callee set. Such paragraphs must be
    re-transformed with the function-write map so their loops thread
    function writes; all other pasted paragraphs keep their stage-1
    bodies byte-identical. *)
let paragraph_needs_retransform ~paragraph_names ~func_names ~para_callees
    stmts =
  let callees_of name =
    match List.assoc_opt name para_callees with
    | Some cs -> cs
    | None -> []
  in
  let rec closes seen names =
    List.exists
      (fun n ->
        List.mem n func_names
        || (not (List.mem n seen) && closes (n :: seen) (callees_of n)))
      names
  in
  let rec walk_loops ss =
    List.exists
      (fun (s : statement node) ->
        match s.node with
        | PerformStmt
            (PerformVarying { body; _ } | PerformUntil { body; _ }
            | PerformVaryingMap { body; _ }) ->
            closes [] (direct_callees paragraph_names body)
            || walk_loops body
        | IfStmt { then_stmts; else_stmts; _ } ->
            walk_loops then_stmts
            || (match else_stmts with
               | Some es -> walk_loops es
               | None -> false)
        | EvaluateStmt { when_clauses; when_other; _ } ->
            List.exists (fun (_, ss) -> walk_loops ss) when_clauses
            || (match when_other with
               | Some ss -> walk_loops ss
               | None -> false)
        | EvaluateMatchingStmt { arms; when_other; _ } ->
            List.exists (fun arm -> walk_loops arm.arm_stmts) arms
            || (match when_other with
               | Some ss -> walk_loops ss
               | None -> false)
        | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
            walk_loops at_end
            || List.exists (fun (_, ss) -> walk_loops ss) when_clauses
        | SearchStmt (SearchAll { at_end; when_clause = (_, ss); _ }) ->
            walk_loops at_end || walk_loops ss
        | AddStmt { on_size_error; not_on_size_error; _ }
        | SubtractStmt { on_size_error; not_on_size_error; _ }
        | ComputeStmt { on_size_error; not_on_size_error; _ } ->
            let opt = function
              | Some ss -> walk_loops ss
              | None -> false
            in
            opt on_size_error || opt not_on_size_error
        | _ -> false)
      ss
  in
  walk_loops stmts

(** A function entry for resolution: the spec plus its fully pasted
    expansion (raw body with pasted paragraphs spliced) used to
    splice per-site where a call cannot be built (bare markers in
    branch/arm positions, whose continuations cannot join). *)
type func_entry = {
  spec : func_spec;
  splice_body : term;
}

(** Resolve markers targeting [funcs] to calls. Markers to pasted
    paragraphs must already be gone (Phase A); unknown markers are
    left alone (today's validator error).

    [top_hole] is the continuation for bare markers in tail position
    of the top-level term: [VUnit] for the entry paragraph (program
    end — results discarded), the function's own return application
    for a function body. Every other bare marker (branch arms, SEARCH
    arms, error handlers, markers nested in spliced pasted bodies) is
    spliced per-site with the paragraph's pasted expansion — today's
    exact splice semantics — because a call there cannot join with
    the untaken path. Markers in [TLet] RHS position always carry
    their explicit rest and become calls. *)
let resolve_function_markers ~funcs ~top_hole term =
  let find name =
    List.find_opt (fun e -> e.spec.pname = name) funcs
  in
  let marker_func v =
    match perform_marker_name v with
    | Some name -> find name
    | None -> None
  in
  let rec res_tail t hole =
    match t with
    | TLocated (loc, t) -> TLocated (loc, res_tail t hole)
    | TLet (x, e, body) ->
        let body' = res_tail body hole in
        (match e with
        | TVar v -> (
            match marker_func v with
            | Some f when not (uses_var x body') -> build_call f.spec body'
            | Some f ->
                (* [x] is used: splice the pasted expansion with
                   today's exact splice semantics, then resolve
                   nested function markers inside it. *)
                let s', _ =
                  substitute_paragraph_markers
                    [ (f.spec.pname, f.splice_body) ]
                    (TLet (x, TVar v, body'))
                in
                res_nohole s'
            | None -> TLet (x, res_nohole e, body'))
        | _ -> TLet (x, res_nohole e, body'))
    | TVar v -> (
        match marker_func v with
        | Some f -> (
            match hole with
            | Some h -> build_call f.spec h
            | None ->
                let s', _ =
                  substitute_paragraph_markers
                    [ (f.spec.pname, f.splice_body) ]
                    (TVar v)
                in
                res_nohole s')
        | None -> t)
    | TIf (c, th, el) ->
        TIf (res_nohole c, res_tail th hole, res_tail el hole)
    | TLetCont (k, ps, c, a) ->
        TLetCont (k, ps, res_nohole c, res_nohole a)
    | TApp (f, args) -> TApp (res_nohole f, List.map res_nohole args)
    | TContApp (k, args) ->
        TContApp (k, List.map res_nohole args)
    | TPrimApp (op, args, k) ->
        TPrimApp (op, List.map res_nohole args, k)
    | TSelect (e, fld) -> TSelect (res_nohole e, fld)
    | THalt t -> THalt (res_nohole t)
    | (TValue _ | TError _) -> t
  and res_nohole t = res_tail t None in
  res_tail term top_hole
