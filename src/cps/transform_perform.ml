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
    ctx ~rest_stmts varying from by until body =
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
  let rest_term =
    if rest_stmts = [] then mk_value VUnit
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
    ctx ~rest_stmts until body =
  let loop_var = fresh_var "loop" in
  (* DEF-B-09: freshen the fix-combinator self binder (see above). *)
  let self_v = fresh_var "self" in

  let mutated =
    collect_body_mutations ~condition_values:ctx.condition_values body
  in
  let inner_overrides =
    List.map (fun acc -> (acc, acc)) mutated @ ctx.local_overrides
  in
  let body_ctx_pre = {
    ctx with
    local_overrides = inner_overrides;
    current_loop_exit_flag = None;
  } in
  let rest_term =
    if rest_stmts = [] then mk_value VUnit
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
    ctx ~rest_stmts ~key_var ~value_var ~map_name body =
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
  let rest_term =
    if rest_stmts = [] then mk_value VUnit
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
