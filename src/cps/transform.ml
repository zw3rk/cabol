(** CPS transformation for CABOL AST

    This module transforms the direct-style CABOL AST into continuation-passing
    style, making all control flow explicit for compilation to UPLC.

    Expression and condition transforms are in {!Transform_expr}.
    VALIDATE/ASSERT/INSPECT transforms are in {!Transform_validate}.
    Context types and helpers are in {!Transform_context}. *)

open Cabol_common.Ast
open Cps_ast
open Transform_context

module Error = Transform_error
module Utils = Transform_utils
module ListUpdate = Transform_utils.ListUpdate

(* Import commonly used functions *)
let fresh_var = Utils.fresh_var
let fresh_cont = Utils.fresh_cont
let mk_var = Utils.mk_var
let mk_value = Utils.mk_value

(** Bind a primop result to a variable via a fresh continuation.
    Generates: letcont k(result_var) = body in primop(args) -> k *)
let bind_primop op args result_var body =
  let k = fresh_cont "v3" in
  TLetCont (k, [result_var], body, TPrimApp (op, args, k))

(* {1 Loop accumulator helpers}

   The fix combinator only threads its lambda parameters across iterations.
   Variables mutated in the loop body (ADD TO, SUBTRACT FROM, etc.) must
   be threaded as additional parameters, or their updates are lost between
   iterations. *)

(** Re-export terminal-VUnit helpers from Transform_utils so the loop
    accumulator threading and the [sequence] combinator agree on the
    notion of "terminal VUnit". *)
let has_terminal_unit = Transform_utils.has_terminal_unit
let replace_terminal_unit = Transform_utils.replace_terminal_unit

(** Extend a loop body with the recursive call by replacing its terminal VUnit.
    Falls back to TLet wrapping if no terminal VUnit exists (e.g., body ends
    with THalt or a paragraph call). *)
let extend_body_with_recurse body_term recursive_call =
  if has_terminal_unit body_term then
    replace_terminal_unit body_term recursive_call
  else
    TLet (fresh_var "body_result", body_term, recursive_call)

(** {2 Paragraph reference markers}

    [PerformParagraph] and [PerformThru] emit sentinel terms that
    [transform_procedure] later replaces with the actual paragraph
    bodies once every paragraph has been transformed. The two-stage
    encoding (emit-then-substitute) is what lets paragraphs reference
    each other in either direction — a paragraph N can [PERFORM] a
    paragraph M whether M comes earlier or later in the source.

    The marker is [TVar "__cabol_perform_<name>"]. The
    double-underscore prefix is not a valid COBOL identifier so it
    can't collide with user names. *)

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
    [TLet (ignore, TVar marker, rest)] (which is how [sequence]
    wraps it when a paragraph PERFORM appears in the middle of a
    statement list), naively substituting [body] into the RHS slot
    confines the paragraph's TLet shadowings (ADD / MOVE etc.) to
    the RHS — they don't scope over [rest]. So mutations made by
    the paragraph don't survive the call.

    The fix: when we substitute in that position, splice the body
    via [replace_terminal_unit] so its terminal [VUnit] becomes
    [rest]. That puts the paragraph's TLet chain in the outer
    binding scope where it shadows over everything that follows —
    matching the inline-splice semantics the original (forward-only)
    transformation relied on.

    Returns [(term', changed)] — [changed] tracks whether at least
    one substitution actually happened, so the outer fixed-point
    loop can detect convergence without physical-equality on the
    rebuilt tree.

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
    (* Marker in sequence position: splice the body so its mutations
       scope over [rest]. *)
    | TLet (x, TVar v, rest) when perform_marker_name v <> None ->
        let name = Option.get (perform_marker_name v) in
        (match resolve_marker name with
         | Some body ->
             Transform_utils.replace_terminal_unit (sub body) (sub rest)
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
        (* If [e] resolves to a unit-terminated paragraph chain (the
           outer sequence wrap from [transform_stmts] for a PERFORM
           statement whose markers we've just expanded) and [x] is a
           sequence-introduced ignore name, splice instead of binding.
           Without this, mutations the paragraph performs (TLet
           shadows of WS variables) stay trapped inside [e'] and the
           IF / ACCEPT statements in [body'] see the OUTER (pre-call)
           values. *)
        if is_ignore_binding x
           && Transform_utils.has_terminal_unit e' then begin
          changed := true;
          Transform_utils.replace_terminal_unit e' body'
        end else
          TLet (x, e', body')
    | TLetCont (k, params, cont_body, arg) ->
        TLetCont (k, params, sub cont_body, sub arg)
    | TApp (f, args) -> TApp (sub f, List.map sub args)
    | TContApp (k, args) -> TContApp (k, List.map sub args)
    | TPrimApp (op, args, k) -> TPrimApp (op, List.map sub args, k)
    | TIf (c, th, el) -> TIf (sub c, sub th, sub el)
    | TRecord fields -> TRecord (List.map (fun (n, x) -> (n, sub x)) fields)
    | TSelect (rec_, f) -> TSelect (sub rec_, f)
    | TCase (s, cases, dflt) ->
        TCase (sub s, List.map (fun (p, x) -> (p, sub x)) cases,
          Option.map sub dflt)
    | THalt x -> THalt (sub x)
    | TError _ -> t
  in
  let result = sub term in
  (result, !changed)

(** Collect variables mutated in a statement list (AST level).
    Walks the body and returns unique variable names that are targets
    of ADD TO, SUBTRACT FROM, MOVE TO, or COMPUTE statements. Only
    considers direct statements — mutations inside called paragraphs
    are invisible to the loop's scope. *)
let collect_body_mutations stmts =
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
    | ComputeStmt { dest; _ } -> dest :: acc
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
    | _ -> acc
  in
  List.sort_uniq String.compare (List.fold_left collect [] stmts)

(* {1 Statement transforms}

   The mutual recursion group: all functions that directly or indirectly
   call [transform_stmts] are connected via [let rec ... and ...]. *)

(** Wrap arithmetic result with ON SIZE ERROR / NOT ON SIZE ERROR handlers.
    UPLC has unbounded integers, so overflow cannot occur natively. We always
    execute the main body followed by NOT ON SIZE ERROR (if present). The
    ON SIZE ERROR branch is compiled but never reached — it exists for forward
    compatibility with application-level range checking. *)
let rec wrap_size_error_handlers ctx body not_on_size_error _on_size_error =
  match not_on_size_error with
  | Some stmts ->
      (* Sequence: execute main body, then NOT ON SIZE ERROR handler *)
      let handler_body = transform_stmts ctx stmts in
      Utils.CpsPatterns.sequence [body; handler_body]
  | None -> body

(** Transform statement.

    Wrapped with [Utils.with_stmt_loc] so every fresh variable /
    continuation minted while transforming [stmt] is tagged with
    [stmt.loc] in [Utils.fresh_var_locs]. The sourcemap layer reads
    that side table to give structural CPS terms (the lambdas and
    fix combinators we synthesise for loops, INSPECT, SEARCH, etc.)
    the source position of the statement that produced them. *)
and transform_stmt ctx stmt =
  Utils.with_stmt_loc stmt.loc (fun () -> transform_stmt_body ctx stmt)

and transform_stmt_body ctx stmt =
  match stmt.node with
  | IfStmt { condition; then_stmts; else_stmts } ->
      let test = Transform_expr.transform_condition ctx condition in
      let then_branch = transform_stmts ctx then_stmts in
      let else_branch =
        match else_stmts with
        | Some stmts -> transform_stmts ctx stmts
        | None -> mk_value VUnit
      in
      TIf (test, then_branch, else_branch)
  | MoveStmt (src, dest) ->
      let src_term = Transform_expr.transform_operand ctx src.node in
      (* If the source is a Plutus Data integer (array element / LINKAGE
         field) and the destination is an ordinary WS scalar, unwrap via
         [unIData] so the destination holds a native integer. Otherwise
         subsequent arithmetic / comparisons on the WS scalar would have
         to introduce the unwrap dynamically, which we don't yet do. *)
      let src_needs_unwrap =
        match src.node with
        | OpArrayAccess _ -> true
        | OpIdentifier id ->
            Field_resolver.find_field_hierarchical
              ctx.linkage_records ctx.linkage_param_names id <> None
        | OpQualified (field, record) ->
            Field_resolver.resolve_qualified_field
              ctx.linkage_records ctx.linkage_param_names field [record] <> None
        | _ -> false
      in
      let bind_scalar id =
        if src_needs_unwrap then
          let unwrapped = Utils.fresh_var (id ^ "_int") in
          let k = Utils.fresh_cont (id ^ "_unwrap") in
          TLetCont (k, [unwrapped],
            TLet (id, TVar unwrapped, mk_value VUnit),
            TPrimApp (PUnIData, [src_term], k))
        else
          TLet (id, src_term, mk_value VUnit)
      in
      (* Handle different destination types *)
      (match dest with
       | OpIdentifier id ->
           bind_scalar id
       | OpArrayAccess (arr, indices) ->
           (match indices with
            | [idx] ->
                let arr_term = Transform_expr.transform_identifier ctx arr in
                let idx_term = Transform_expr.transform_operand ctx idx in
                (match idx with
                 | OpInteger n ->
                     ListUpdate.update_at_index arr_term n src_term arr
                       (mk_value VUnit)
                 | _ ->
                     ListUpdate.update_at_dynamic_index arr_term idx_term src_term arr
                       (mk_value VUnit))
            | _ ->
                Error.raise (UnsupportedPattern "Multi-dimensional array assignment not yet implemented"))
       | OpQualified (field, record) ->
           if String.contains record '(' then
             Error.raise (UnsupportedPattern
               (Printf.sprintf "Field access on array elements (like %s OF %s) is not yet supported. Consider using a temporary variable." field record))
           else
             Error.raise (UnsupportedPattern "Qualified field assignment in MOVE not yet implemented")
       | OpQualifiedArray (_field, _arr, _indices) ->
           Error.raise (UnsupportedPattern "Qualified array field assignment in MOVE not yet implemented")
       | _ ->
           Error.raise (UnsupportedPattern "Invalid destination in MOVE statement"))
  | MoveCorresponding (src_record, dest_record) ->
      transform_move_corresponding ctx src_record dest_record
  | AddStmt { source = src; dest; on_size_error; not_on_size_error } ->
      let add_body =
        match dest with
        | OpIdentifier id ->
            Utils.CpsPatterns.binary_op_assign PAdd
              (Transform_expr.transform_identifier ctx id)
              (Transform_expr.transform_operand ctx src.node)
              id "add"
        | OpArrayAccess (arr, indices) ->
            (match indices with
             | [idx] ->
                 let arr_term = Transform_expr.transform_identifier ctx arr in
                 let current_val = Transform_expr.transform_operand ctx (OpArrayAccess (arr, indices)) in
                 let k_add = fresh_cont "add_arr" in
                 let sum = fresh_var "sum" in
                 let src_val = Transform_expr.transform_operand ctx src.node in
                 let cont_body =
                   let idx_term = Transform_expr.transform_operand ctx idx in
                   match idx with
                   | OpInteger n ->
                       ListUpdate.update_at_index arr_term n (TVar sum) arr
                         (mk_value VUnit)
                   | _ ->
                       ListUpdate.update_at_dynamic_index arr_term idx_term (TVar sum) arr
                         (mk_value VUnit)
                 in
                 TLetCont (k_add, [sum], cont_body,
                   TPrimApp (PAdd, [current_val; src_val], k_add))
             | _ ->
                 Error.raise (UnsupportedPattern "Multi-dimensional array arithmetic not yet implemented"))
        | _ ->
            Error.raise (UnsupportedPattern "Complex destination in ADD not yet implemented")
      in
      (* UPLC has unbounded integers — ON SIZE ERROR can never trigger natively.
         We compile the normal path and the NOT ON SIZE ERROR handler. *)
      wrap_size_error_handlers ctx add_body not_on_size_error on_size_error
  | SubtractStmt { source = src; dest; on_size_error; not_on_size_error } ->
      let sub_body =
        match dest with
        | OpIdentifier id ->
            Utils.CpsPatterns.binary_op_assign PSub
              (Transform_expr.transform_identifier ctx id)
              (Transform_expr.transform_operand ctx src.node)
              id "sub"
        | OpArrayAccess (arr, indices) ->
            (match indices with
             | [idx] ->
                 let arr_term = Transform_expr.transform_identifier ctx arr in
                 let current_val = Transform_expr.transform_operand ctx (OpArrayAccess (arr, indices)) in
                 let k_sub = fresh_cont "sub_arr" in
                 let diff = fresh_var "diff" in
                 let src_val = Transform_expr.transform_operand ctx src.node in
                 let cont_body =
                   let idx_term = Transform_expr.transform_operand ctx idx in
                   match idx with
                   | OpInteger n ->
                       ListUpdate.update_at_index arr_term n (TVar diff) arr
                         (mk_value VUnit)
                   | _ ->
                       ListUpdate.update_at_dynamic_index arr_term idx_term (TVar diff) arr
                         (mk_value VUnit)
                 in
                 TLetCont (k_sub, [diff], cont_body,
                   TPrimApp (PSub, [current_val; src_val], k_sub))
             | _ ->
                 Error.raise (UnsupportedPattern "Multi-dimensional array arithmetic not yet implemented"))
        | _ ->
            Error.raise (UnsupportedPattern "Complex destination in SUBTRACT not yet implemented")
      in
      wrap_size_error_handlers ctx sub_body not_on_size_error on_size_error
  | ComputeStmt { dest; expr; on_size_error; not_on_size_error } ->
      let compute_body =
        TLet (dest, Transform_expr.transform_arith_expr ctx expr, mk_value VUnit)
      in
      wrap_size_error_handlers ctx compute_body not_on_size_error on_size_error
  | ValidateStmt vtype -> Transform_validate.transform_validate ctx vtype
  | AssertStmt atype -> Transform_validate.transform_assert ctx atype
  | RejectStmt reason ->
      let msg =
        match reason with Some r -> r | None -> "Transaction rejected"
      in
      TError msg
  | EvaluateStmt { expr; when_clauses; when_other } ->
      transform_evaluate ctx expr when_clauses when_other
  | PerformStmt perform ->
      transform_perform_stmt ctx perform
  | InspectStmt { target; tallying; for_what } ->
      Transform_validate.transform_inspect ctx target tallying for_what
  | InspectReplacingStmt { target; replacing; search; replacement } ->
      Transform_validate.transform_inspect_replacing ctx target replacing search replacement
  | GobackStmt ret -> (
      match ret with
      | Some op -> THalt (Transform_expr.transform_operand ctx op)
      | None -> THalt (mk_value VUnit))
  | AcceptStmt ->
      THalt (mk_value VUnit)
  | DisplayStmt op ->
      let value = Transform_expr.transform_operand ctx op in
      let k = fresh_cont "display" in
      let result = fresh_var "trace_result" in
      TLetCont
        ( k,
          [ result ],
          mk_value VUnit,
          TPrimApp (PTrace, [ value ], k) )
  | StringStmt s ->
      transform_string_stmt ctx s
  | UnstringStmt u ->
      transform_unstring_stmt ctx u
  | SetStmt s ->
      transform_set_stmt ctx s
  | SearchStmt s ->
      transform_search_stmt ctx s
  | CallStmt c ->
      transform_call_stmt ctx c

(** Transform STRING statement — concatenate sources into target *)
and transform_string_stmt ctx s =
  let concat_sources sources =
    match sources with
    | [] -> mk_value (VByteString Bytes.empty)
    | [(op, _delim)] ->
        Transform_expr.transform_operand ctx op
    | (first_op, _) :: rest ->
        List.fold_left (fun acc_term (op, _delim) ->
          let k = fresh_cont "concat_k" in
          let result = fresh_var "concat_result" in
          TLetCont (
            k,
            [result],
            TVar result,
            TPrimApp (PConcat, [acc_term; Transform_expr.transform_operand ctx op], k)
          )
        ) (Transform_expr.transform_operand ctx first_op) rest
  in
  let result_term = concat_sources s.sources in
  TLet (s.target, result_term, mk_value VUnit)

(** Transform UNSTRING statement.

    Splits a source ByteString by the first delimiter and assigns substrings to
    target variables in order. Uses a recursive delimiter-search function
    (via fix combinator) that scans byte-by-byte with SliceByteString/EqualsByteString. *)
and transform_unstring_stmt ctx u =
  match u.targets with
  | [] -> mk_value VUnit
  | _ ->
      let source_term = Transform_expr.transform_operand ctx u.source in
      let delim_term = match u.delimiters with
        | d :: _ -> Transform_expr.transform_operand ctx d
        | [] -> mk_value (VByteString (Bytes.of_string ","))
      in

      let src_var = fresh_var "unsrc" in
      let delim_var = fresh_var "undelim" in

      TLet (src_var, source_term,
        TLet (delim_var, delim_term,
          bind_primop PLengthOfByteString [TVar src_var] "unsrc_len" (
            bind_primop PLengthOfByteString [TVar delim_var] "undelim_len" (

              (* Recursive find-delimiter function:
                 fix(λself. λpos.
                   let end_pos = pos + delim_len in
                   if end_pos > src_len then -1
                   else let substr = sliceByteString(pos, delim_len, src) in
                        if equalsByteString(substr, delim) then pos
                        else self(pos + 1)) *)
              let find_fn = fresh_var "find_delim" in
              let self_name = "self" in
              let pos_param = fresh_var "pos" in

              let find_body =
                let end_pos = fresh_var "end_pos" in
                let k_add = fresh_cont "fadd" in
                let past_end = fresh_var "past_end" in
                let k_gt = fresh_cont "fgt" in
                let substr = fresh_var "substr" in
                let k_slice = fresh_cont "fslice" in
                let matches = fresh_var "matches" in
                let k_eq = fresh_cont "feq" in
                let next_pos = fresh_var "next_pos" in
                let k_inc = fresh_cont "finc" in

                TLetCont (k_add, [end_pos],
                  TLetCont (k_gt, [past_end],
                    TIf (TVar past_end,
                      mk_value (VInt (-1)),
                      TLetCont (k_slice, [substr],
                        TLetCont (k_eq, [matches],
                          TIf (TVar matches,
                            TVar pos_param,
                            TLetCont (k_inc, [next_pos],
                              TApp (TVar self_name, [TVar next_pos]),
                              TPrimApp (PAdd, [TVar pos_param; mk_value (VInt 1)], k_inc))),
                          TPrimApp (PEqualsByteString, [TVar substr; TVar delim_var], k_eq)),
                        TPrimApp (PSliceByteString,
                          [TVar pos_param; TVar "undelim_len"; TVar src_var], k_slice))),
                    TPrimApp (PLt, [TVar "unsrc_len"; TVar end_pos], k_gt)),
                  TPrimApp (PAdd, [TVar pos_param; TVar "undelim_len"], k_add))
              in

              let find_defn =
                TApp (mk_value (VBuiltin "fix"), [
                  TApp (mk_value (VBuiltin "lambda"), [mk_var self_name;
                    TApp (mk_value (VBuiltin "lambda"), [mk_var pos_param;
                      find_body])])])
              in

              (* Generate split logic for each target:
                 find delimiter, extract substring, advance position. *)
              let rec gen_splits pos_var targets =
                match targets with
                | [] -> mk_value VUnit
                | [last_target] ->
                    let rest_len = fresh_var "rest_len" in
                    let k_sub = fresh_cont "rsub" in
                    let rest_str = fresh_var "rest_str" in
                    let k_rslice = fresh_cont "rslice" in
                    TLetCont (k_sub, [rest_len],
                      TLetCont (k_rslice, [rest_str],
                        TLet (last_target, TVar rest_str, mk_value VUnit),
                        TPrimApp (PSliceByteString,
                          [TVar pos_var; TVar rest_len; TVar src_var], k_rslice)),
                      TPrimApp (PSub, [TVar "unsrc_len"; TVar pos_var], k_sub))
                | target :: rest ->
                    (* Compute the delimiter position and dispatch on
                       whether it ran off the end. Targeting k_neg
                       directly from the PLt primop avoids a stray
                       middleman continuation whose cont-body never
                       chained back, which was leaving the bool
                       hanging as the outer result. *)
                    let dp = fresh_var "dp" in
                    let dp_neg = fresh_var "dp_neg" in
                    let k_neg = fresh_cont "fneg" in
                    let part_len = fresh_var "plen" in
                    let k_plen = fresh_cont "fplen" in
                    let part_str = fresh_var "pstr" in
                    let k_pslice = fresh_cont "fpslice" in
                    let next_pos = fresh_var "npos" in
                    let k_npos = fresh_cont "fnpos" in

                    TLet (dp, TApp (TVar find_fn, [TVar pos_var]),
                      TLetCont (k_neg, [dp_neg],
                        TIf (TVar dp_neg,
                          gen_splits pos_var [target],
                          TLetCont (k_plen, [part_len],
                            TLetCont (k_pslice, [part_str],
                              TLet (target, TVar part_str,
                                TLetCont (k_npos, [next_pos],
                                  gen_splits next_pos rest,
                                  TPrimApp (PAdd, [TVar dp; TVar "undelim_len"], k_npos))),
                              TPrimApp (PSliceByteString,
                                [TVar pos_var; TVar part_len; TVar src_var], k_pslice)),
                            TPrimApp (PSub, [TVar dp; TVar pos_var], k_plen))),
                        TPrimApp (PLt, [TVar dp; mk_value (VInt 0)], k_neg)))
              in

              let pos0 = fresh_var "pos0" in
              TLet (find_fn, find_defn,
                TLet (pos0, mk_value (VInt 0),
                  gen_splits pos0 u.targets))))))

(** Transform SET statement *)
and transform_set_stmt ctx = function
  | SetIndex (id, value) ->
      let value_term = Transform_expr.transform_operand ctx value in
      TLet (id, value_term, mk_value VUnit)
  | SetCondition (id, bool_val) ->
      let rec find_condition = function
        | [] -> None
        | (var_name, conditions) :: rest ->
            match List.assoc_opt id conditions with
            | Some true_val -> Some (var_name, true_val)
            | None -> find_condition rest
      in
      match find_condition ctx.condition_values with
      | Some (var_name, true_val) ->
          if bool_val then
            TLet (var_name, mk_value (VString true_val), mk_value VUnit)
          else
            TLet (var_name, mk_value (VString ""), mk_value VUnit)
      | None ->
          let bool_term = if bool_val then mk_value (VBool true) else mk_value (VBool false) in
          TLet (id, bool_term, mk_value VUnit)

(** Transform SEARCH statement *)
and transform_search_stmt ctx = function
  | SearchBasic { table_name; varying; at_end; when_clauses } ->
      transform_search_unrolled ctx table_name varying when_clauses at_end
  | SearchAll { table_name; at_end; when_clause } ->
      (* Linear scan — the CABOL grammar carries no sort key so binary
         search isn't safe. Treat as a single-WHEN SearchBasic. *)
      transform_search_unrolled ctx table_name None [when_clause] at_end

(** SEARCH compiles into an unrolled TIf chain over the static OCCURS
    count of [table_name]. At each index position the WHEN conditions
    are tested in order with the index variable bound to the current
    integer literal via [local_overrides]. A match runs its stmts and
    short-circuits (subsequent positions aren't tested); a full scan
    with no match falls through to [at_end].

    Unrolling keeps SEARCH a pure sequence of statements — mutations
    (MOVE / ADD / etc.) flow forward through the surrounding sequence
    combinator's terminal-VUnit threading without needing fix-
    combinator accumulator plumbing. *)
and transform_search_unrolled ctx table_name varying when_clauses at_end =
  let index_var = match varying with
    | Some v -> v
    | None -> table_name ^ "_IDX"
  in
  let occurs_count = find_occurs_count ctx table_name in
  let inner_ctx =
    { ctx with
      local_overrides = (index_var, index_var) :: ctx.local_overrides }
  in
  let not_found_branch = transform_stmts inner_ctx at_end in
  let test_at index continue =
    (* Bind the index variable to a literal integer for this position
       and build a TIf-chain over the WHEN clauses, falling through
       to [continue] when nothing matches. *)
    let body_ctx = inner_ctx in
    let rec test_clauses = function
      | [] -> continue
      | (cond, stmts) :: rest ->
          let cond_term = Transform_expr.transform_condition body_ctx cond in
          let then_branch = transform_stmts body_ctx stmts in
          TIf (cond_term, then_branch, test_clauses rest)
    in
    TLet (index_var, mk_value (VInt index), test_clauses when_clauses)
  in
  let rec build i =
    if i > occurs_count then not_found_branch
    else test_at i (build (i + 1))
  in
  build 1

(** Look up the OCCURS count for a table identifier — first in
    working_storage_entries, then in linkage_records. Defaults to 0
    when not found (the caller will then emit only the at_end
    branch, which preserves the legacy "SEARCH compiles but does
    nothing for unknown tables" behaviour). *)
and find_occurs_count ctx table_name =
  let same n = String.uppercase_ascii n = String.uppercase_ascii table_name in
  let rec scan entries =
    List.find_map (fun (entry : data_entry node) ->
      match entry.node with
      | DataDescription d when same d.name ->
          (match d.occurs with Some (n, _) -> Some n | None -> Some 0)
      | DataDescription d -> scan d.subordinates
      | ConditionName _ -> None
    ) entries
  in
  match scan ctx.working_storage_entries with
  | Some n when n > 0 -> n
  | _ ->
      let from_linkage =
        List.find_map (fun (_, _, entries) -> scan entries) ctx.linkage_records
      in
      Option.value from_linkage ~default:0

(** Transform CALL statement — map CALL targets to UPLC operations *)
and transform_call_stmt ctx call =
  let target_term = match call.call_target with
    | CallLiteral name ->
        (match String.lowercase_ascii name with
         | "sha256" ->
             let k = fresh_cont "sha256_cont" in
             (match call.using_params, call.returning with
              | [input], Some result ->
                  let input_term = Transform_expr.transform_operand ctx input in
                  let hash_result = fresh_var "hash_result" in
                  TLetCont (
                    k,
                    [hash_result],
                    TLet (result, TVar hash_result, mk_value VUnit),
                    TPrimApp (PSha256, [input_term], k)
                  )
              | _ ->
                  Error.raise (InvalidCallUsage "sha256 requires one input and a return variable"))
         | "blake2b" ->
             let k = fresh_cont "blake2b_cont" in
             (match call.using_params, call.returning with
              | [input], Some result ->
                  let input_term = Transform_expr.transform_operand ctx input in
                  let hash_result = fresh_var "hash_result" in
                  TLetCont (
                    k,
                    [hash_result],
                    TLet (result, TVar hash_result, mk_value VUnit),
                    TPrimApp (PBlake2b_256, [input_term], k)
                  )
              | _ ->
                  Error.raise (InvalidCallUsage "blake2b requires one input and a return variable"))
         | "get-current-time" ->
             (match call.using_params, call.returning with
              | [], Some result ->
                  let time_term =
                    match Utils.FieldResolver.find_field_in_linkage
                      ctx.linkage_fields ctx.linkage_param_names
                      ["CURRENT-TIME"; "SCR-CURRENT-TIME"] with
                    | Some field_info ->
                        TSelect (mk_var field_info.param_name, field_info.field_name)
                    | None ->
                        Error.raise (FieldNotFound "CURRENT-TIME")
                  in
                  TLet (result, time_term, mk_value VUnit)
              | [], None ->
                  mk_value VUnit
              | _ ->
                  Error.raise (InvalidCallUsage "get-current-time takes no parameters"))
         | _ ->
             TError (Printf.sprintf "Unknown function: %s" name))
    | CallIdentifier id ->
        (* Dynamic CALL: compile-time dispatch via string comparison chain.
           The identifier variable holds a bytestring at runtime; we compare
           against each known builtin name and dispatch to the corresponding
           implementation, falling through to TError for unknown names. *)
        let id_term = Transform_expr.transform_identifier ctx id in
        let make_builtin_body name =
          match String.lowercase_ascii name with
          | "sha256" ->
              (match call.using_params, call.returning with
               | [input], Some result ->
                   let input_term = Transform_expr.transform_operand ctx input in
                   let k = fresh_cont "sha256_cont" in
                   let hash_result = fresh_var "hash_result" in
                   TLetCont (k, [hash_result],
                     TLet (result, TVar hash_result, mk_value VUnit),
                     TPrimApp (PSha256, [input_term], k))
               | _ -> TError "sha256 requires one input and a return variable")
          | "blake2b" ->
              (match call.using_params, call.returning with
               | [input], Some result ->
                   let input_term = Transform_expr.transform_operand ctx input in
                   let k = fresh_cont "blake2b_cont" in
                   let hash_result = fresh_var "hash_result" in
                   TLetCont (k, [hash_result],
                     TLet (result, TVar hash_result, mk_value VUnit),
                     TPrimApp (PBlake2b_256, [input_term], k))
               | _ -> TError "blake2b requires one input and a return variable")
          | _ -> TError (Printf.sprintf "Unknown function: %s" name)
        in
        (* Build nested if-chain: compare id against each known builtin *)
        let builtins = ["sha256"; "blake2b"] in
        List.fold_right (fun name fallback ->
          let k_eq = fresh_cont "call_eq" in
          let eq_result = fresh_var "call_match" in
          TLetCont (k_eq, [eq_result],
            TIf (TVar eq_result,
              make_builtin_body name,
              fallback),
            TPrimApp (PEqualsByteString,
              [id_term; mk_value (VString name)], k_eq))
        ) builtins (TError (Printf.sprintf "Unknown dynamic CALL target: %s" id))
  in
  target_term

(** Transform multiple statements into sequenced CPS *)
and transform_stmts ctx stmts =
  Utils.CpsPatterns.sequence (List.map (transform_stmt ctx) stmts)

(** Transform EVALUATE statement *)
and transform_evaluate ctx expr when_clauses when_other =
  if expr = "TRUE" then
    let default = match when_other with
      | Some stmts -> transform_stmts ctx stmts
      | None -> mk_value VUnit
    in
    let extract_cond vc = match vc.node with
      | Condition cond -> cond
      | ValueCond _ -> Error.raise InvalidEvaluateTrueValue
      | RangeCond _ -> Error.raise InvalidEvaluateTrueValue
    in
    let rec build_chain = function
      | [] -> default
      | (vc, stmts) :: rest ->
          TIf (
            Transform_expr.transform_condition ctx (extract_cond vc),
            transform_stmts ctx stmts,
            build_chain rest
          )
    in
    build_chain when_clauses
  else
    (* Resolve expr through transform_identifier so LINKAGE subordinate
       fields (e.g. SCORE OF TEST-DATUM) produce proper TSelect chains
       instead of unbound bare TVar references. *)
    let expr_term = Transform_expr.transform_identifier ctx expr in
    let cases =
      List.map
        (fun (value_or_cond, stmts) ->
          match value_or_cond.node with
          | ValueCond op ->
              let pattern =
                match op with
                | OpIdentifier id -> PVar (fresh_var id)
                | OpLiteral s -> PValue (VString s)
                | OpInteger n -> PValue (VInt n)
                | OpArrayAccess _ ->
                    Error.raise (UnsupportedPattern "Array access")
                | OpQualified _ ->
                    Error.raise (UnsupportedPattern "Qualified references")
                | OpQualifiedMulti _ ->
                    Error.raise (UnsupportedPattern "Multi-level qualified references")
                | OpQualifiedArray _ ->
                    Error.raise (UnsupportedPattern "Qualified array access")
                | OpFunctionCall _ ->
                    Error.raise (UnsupportedPattern "Function calls")
              in
              (pattern, transform_stmts ctx stmts)
          | Condition cond ->
              ( PWildcard,
                TIf
                  ( Transform_expr.transform_condition ctx cond,
                    transform_stmts ctx stmts,
                    mk_value VUnit ) )
          | RangeCond (low, high) ->
              let low_term = Transform_expr.transform_operand ctx low in
              let high_term = Transform_expr.transform_operand ctx high in
              let low_var = fresh_var "range_lo" in
              let high_var = fresh_var "range_hi" in
              let ge_var = fresh_var "ge_lo" in
              let le_var = fresh_var "le_hi" in
              let k_ge = fresh_cont "range_ge" in
              let k_le = fresh_cont "range_le" in
              (* Check if EVALUATE subject is a LINKAGE field needing UnIData.
                 LINKAGE fields are Data values; PLte requires native integers. *)
              let expr_needs_unwrap =
                Field_resolver.find_field_hierarchical
                  ctx.linkage_records ctx.linkage_param_names expr <> None
              in
              let subj_var = fresh_var "eval_subj" in
              ( PWildcard,
                TLet (subj_var, expr_term,
                  Transform_expr.maybe_unwrap_int expr_needs_unwrap subj_var
                    (fun subj_ref ->
                      TLet (low_var, low_term,
                        TLet (high_var, high_term,
                          TLetCont (k_ge, [ge_var],
                            TLetCont (k_le, [le_var],
                              TIf (TVar ge_var,
                                TIf (TVar le_var,
                                  transform_stmts ctx stmts,
                                  mk_value VUnit),
                                mk_value VUnit),
                              TPrimApp (PLte, [TVar subj_ref; TVar high_var], k_le)),
                            TPrimApp (PLte, [TVar low_var; TVar subj_ref], k_ge)))))) ))
        when_clauses
    in
    let default = Option.map (transform_stmts ctx) when_other in
    TCase (expr_term, cases, default)

(** Transform PERFORM statement *)
and transform_perform_stmt ctx = function
  | PerformParagraph para ->
      (* Emit a sentinel that [transform_procedure] will substitute
         with the paragraph's body after every paragraph has been
         transformed. Doing the substitution at the end (rather than
         splicing at transformation time as the original
         reverse-source-order pass did) lets paragraphs reference
         each other in either direction — forward refs to later
         paragraphs and backward refs to earlier ones both work. *)
      perform_marker para
  | PerformThru { from_para; to_para } ->
      transform_perform_thru ctx from_para to_para
  | PerformVarying { varying; from; by; until; body } ->
      transform_perform_varying ctx varying from by until body
  | PerformUntil { until; body } ->
      transform_perform_until ctx until body

(** Transform PERFORM para1 THRU para2: execute all paragraphs in
    declaration order from [from_para] through [to_para] inclusive. *)
and transform_perform_thru ctx from_para to_para =
  (* Find the range of paragraphs in declaration order *)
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
      (* Emit a sentinel marker for each paragraph in the range.
         transform_procedure substitutes them with actual bodies in
         a final fixed-point pass. *)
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

(** Transform MOVE CORRESPONDING src TO dest: move fields with matching names
    between two group items. Looks up both records in WORKING-STORAGE and
    LINKAGE entries, finds subordinate leaf fields with matching names, and
    generates individual MOVE assignments for each match. *)
and transform_move_corresponding ctx src_record dest_record =
  (* Collect leaf field names from a data entry list (group subordinates) *)
  let rec collect_leaf_names entries =
    List.concat_map (fun (entry : Cabol_common.Ast.data_entry Cabol_common.Ast.node) ->
      match entry.node with
      | Cabol_common.Ast.DataDescription desc ->
          if desc.subordinates = [] then [desc.name]
          else collect_leaf_names desc.subordinates
      | Cabol_common.Ast.ConditionName _ -> []
    ) entries
  in
  (* Find a group item's subordinates by name in a list of data entries *)
  let rec find_group_entries name entries =
    List.find_map (fun (entry : Cabol_common.Ast.data_entry Cabol_common.Ast.node) ->
      match entry.node with
      | Cabol_common.Ast.DataDescription desc ->
          if String.uppercase_ascii desc.name = String.uppercase_ascii name then
            Some desc.subordinates
          else
            find_group_entries name desc.subordinates
      | Cabol_common.Ast.ConditionName _ -> None
    ) entries
  in
  (* Search WS entries, then linkage records *)
  let find_group name =
    match find_group_entries name ctx.working_storage_entries with
    | Some subs -> Some subs
    | None ->
        List.find_map (fun (_rec_name, _loc, entries) ->
          find_group_entries name entries
        ) ctx.linkage_records
  in
  let src_subs = match find_group src_record with
    | Some subs -> subs
    | None -> Error.raise (UnsupportedPattern
        (Printf.sprintf "MOVE CORRESPONDING: group '%s' not found" src_record))
  in
  let dest_subs = match find_group dest_record with
    | Some subs -> subs
    | None -> Error.raise (UnsupportedPattern
        (Printf.sprintf "MOVE CORRESPONDING: group '%s' not found" dest_record))
  in
  let src_fields = collect_leaf_names src_subs in
  let dest_fields = collect_leaf_names dest_subs in
  (* Find matching field names (case-insensitive) *)
  let dest_upper = List.map (fun n -> (String.uppercase_ascii n, n)) dest_fields in
  let matching_fields =
    List.filter_map (fun src_name ->
      let upper = String.uppercase_ascii src_name in
      match List.assoc_opt upper dest_upper with
      | Some dest_name -> Some (src_name, dest_name)
      | None -> None
    ) src_fields
  in
  if matching_fields = [] then
    mk_value VUnit  (* No matching fields — MOVE CORRESPONDING is a no-op *)
  else
    let moves = List.map (fun (src_name, dest_name) ->
      (* Read source via its qualified WS binding so we don't
         accidentally pick up the destination's same-named field
         (which would have shadowed the source under bare-name
         resolution). Write to the destination's qualified binding
         for the symmetrical reason. *)
      let qsrc = Transform_perf.qualified_field_name src_record src_name in
      let qdst = Transform_perf.qualified_field_name dest_record dest_name in
      TLet (qdst, mk_var qsrc, mk_value VUnit)
    ) matching_fields in
    Utils.CpsPatterns.sequence moves

(** Transform PERFORM VARYING: counter-based loop.
    Identifies variables mutated in the body (ADD TO, SUBTRACT FROM, etc.)
    and threads them as additional fix combinator parameters alongside the
    counter, so their updates survive across loop iterations. *)
and transform_perform_varying ctx varying from by until body =
  let loop_var = fresh_var "loop" in
  let counter_var = lookup_var ctx varying in
  let from_term = Transform_expr.transform_operand ctx from.node in
  let by_term = Transform_expr.transform_operand ctx by.node in

  (* Collect variables mutated in the body — these must be threaded as
     additional fix combinator parameters across iterations. We resolve
     each accumulator against the OUTER context to compute its initial
     value (LINKAGE field unwrap if applicable), then enter the body
     with [local_overrides] mapping each name to itself, which shadows
     LINKAGE field resolution so the lambda binder is read instead. *)
  let mutated = collect_body_mutations body in
  let accumulators = List.filter (fun v -> v <> counter_var) mutated in

  let accumulator_inits =
    List.map (fun acc -> Transform_expr.transform_identifier ctx acc) accumulators
  in
  let inner_overrides =
    List.map (fun acc -> (acc, acc)) accumulators @ ctx.local_overrides
  in
  let body_ctx = { ctx with local_overrides = inner_overrides } in
  let until_cond = Transform_expr.transform_condition body_ctx until in
  let body_term = transform_stmts body_ctx body in

  (* Counter increment + recursive call passing all threaded variables.
     Accumulator names are bound by the surrounding lambdas; ADD/MOVE
     inside the body re-binds them via TLet shadow, so the final shadow
     is what flows into the tail call. *)
  let recursive_call =
    TLet (counter_var,
      TPrimApp (PAdd, [mk_var counter_var; by_term], fresh_cont "inc"),
      TApp (mk_var "self", mk_var counter_var :: List.map mk_var accumulators))
  in

  let body_with_recurse = extend_body_with_recurse body_term recursive_call in
  let loop_body = TIf (until_cond, mk_value VUnit, body_with_recurse) in

  (* Wrap in accumulator lambdas: λself → λcounter → λacc1 → ... → body *)
  let wrapped_body = List.fold_right (fun acc inner ->
    TApp (mk_value (VBuiltin "lambda"), [mk_var acc; inner])
  ) accumulators loop_body in

  TLet (loop_var,
    TApp (mk_value (VBuiltin "fix"), [
      TApp (mk_value (VBuiltin "lambda"), [
        mk_var "self";
        TApp (mk_value (VBuiltin "lambda"), [
          mk_var counter_var;
          wrapped_body
        ])
      ])
    ]),
    (* Initial call: loop from_term acc1_init acc2_init ... *)
    TApp (mk_var loop_var, from_term :: accumulator_inits))

(** Transform PERFORM UNTIL: condition-based loop (no counter).
    Like PERFORM VARYING, threads mutated variables through the fix
    combinator so updates survive across iterations. When no variables
    are mutated, uses a unit parameter for the recursive call. *)
and transform_perform_until ctx until body =
  let loop_var = fresh_var "loop" in

  let mutated = collect_body_mutations body in
  let accumulator_inits =
    List.map (fun acc -> Transform_expr.transform_identifier ctx acc) mutated
  in
  let inner_overrides =
    List.map (fun acc -> (acc, acc)) mutated @ ctx.local_overrides
  in
  let body_ctx = { ctx with local_overrides = inner_overrides } in
  let until_cond = Transform_expr.transform_condition body_ctx until in
  let body_term = transform_stmts body_ctx body in

  if mutated = [] then begin
    (* No accumulators — unit parameter for recursive call *)
    let unit_var = fresh_var "u" in
    let recursive_call = TApp (mk_var "self", [mk_value VUnit]) in
    let body_with_recurse = extend_body_with_recurse body_term recursive_call in
    let loop_body = TIf (until_cond, mk_value VUnit, body_with_recurse) in

    TLet (loop_var,
      TApp (mk_value (VBuiltin "fix"), [
        TApp (mk_value (VBuiltin "lambda"), [
          mk_var "self";
          TApp (mk_value (VBuiltin "lambda"), [
            mk_var unit_var;
            loop_body
          ])
        ])
      ]),
      TApp (mk_var loop_var, [mk_value VUnit]))
  end else begin
    (* Thread mutated variables as fix combinator parameters *)
    let recursive_call = TApp (mk_var "self", List.map mk_var mutated) in
    let body_with_recurse = extend_body_with_recurse body_term recursive_call in
    let loop_body = TIf (until_cond, mk_value VUnit, body_with_recurse) in

    let first_var = List.hd mutated in
    let rest_vars = List.tl mutated in
    let wrapped_body = List.fold_right (fun v inner ->
      TApp (mk_value (VBuiltin "lambda"), [mk_var v; inner])
    ) rest_vars loop_body in

    TLet (loop_var,
      TApp (mk_value (VBuiltin "fix"), [
        TApp (mk_value (VBuiltin "lambda"), [
          mk_var "self";
          TApp (mk_value (VBuiltin "lambda"), [
            mk_var first_var;
            wrapped_body
          ])
        ])
      ]),
      TApp (mk_var loop_var, accumulator_inits))
  end

(* {1 Data and program-level transforms} *)

(** Transform data division to context and initialization *)
let transform_data_division data_div =
  let process_entries_with_positions entries =
    Transform_perf.assign_field_positions entries
  in

  let collect_condition_names entries =
    Utils.ConditionNames.collect_from_entries "" [] entries
  in

  let build_redefines_for_entries entries =
    let field_map = Redefines_utils.build_field_map entries in
    Redefines_utils.build_redefines_map field_map
  in

  (* Process working storage entries to get variable names and initial values *)
  let ws_vars = Transform_perf.build_var_init_list data_div.node.working_storage in

  (* Process linkage records *)
  let linkage_fields =
    List.map
      (fun (name, _loc, entries) ->
        (name, process_entries_with_positions entries))
      data_div.node.linkage_records
  in
  let linkage_param_names = List.map (fun (name, _, _) -> name) data_div.node.linkage_records in

  (* Collect condition names from both working storage and linkage sections *)
  let ws_conditions = collect_condition_names data_div.node.working_storage in
  let linkage_conditions =
    List.fold_left
      (fun acc (_name, _loc, entries) ->
        let record_conditions = collect_condition_names entries in
        record_conditions @ acc
      )
      []
      data_div.node.linkage_records
  in

  let condition_values = Transform_perf.merge_condition_lists (ws_conditions @ linkage_conditions) in

  (* Collect REDEFINES mappings *)
  let ws_redefines = build_redefines_for_entries data_div.node.working_storage in
  let linkage_redefines =
    List.fold_left
      (fun acc (_name, _loc, entries) ->
        build_redefines_for_entries entries @ acc
      )
      []
      data_div.node.linkage_records
  in
  let redefines = ws_redefines @ linkage_redefines in

  let ctx =
    {
      empty_context with
      linkage_fields;
      linkage_param_names;
      linkage_records = data_div.node.linkage_records;
      condition_values;
      redefines;
      working_storage_entries = data_div.node.working_storage;
    }
  in

  (ctx, ws_vars)

(** Transform procedure division.

    The first paragraph (typically [MAIN-LOGIC]) is the entry point;
    its statements become the contract body. Every other paragraph
    has its body transformed into CPS once. PERFORM / PERFORM-THRU
    inside those bodies emit sentinel markers
    ([perform_marker name]) rather than splicing inline at that
    point — that lets paragraphs reference each other in any
    direction, including backward references that the previous
    REVERSE-source-order approach couldn't handle.

    Once all bodies are in hand a substitution pass replaces every
    marker with the actual body. Transitive references resolve in a
    single pass because each body in the map has itself already had
    its markers substituted.

    Inline splicing (not lambda application) is still necessary
    because COBOL paragraphs are imperative labels mutating shared
    state via TLet shadowing — encoding them as UPLC lambdas would
    require returning every mutated variable, which we don't yet
    thread. *)
let transform_procedure ctx proc_div =
  let paragraphs = proc_div.node.paragraphs in
  match paragraphs with
  | [] -> Utils.mk_value VUnit
  | first :: rest ->
      (* Stage 1: transform every non-entry paragraph body in
         source order. Each body may contain unresolved
         [perform_marker name] sentinels. *)
      let raw_bodies =
        List.map (fun (para : paragraph node) ->
          let stmts = List.concat para.node.sentences in
          (para.node.name, transform_stmts ctx stmts)
        ) rest
      in
      (* Stage 2: resolve markers within each paragraph body using
         the rest of the map. Iterate until no body changes — chains
         of backward references converge after at most N iterations
         where N is the number of paragraphs. Detects cycles via
         iteration cap. *)
      let max_iters = max 4 (4 * List.length raw_bodies) in
      let rec resolve_fixpoint iter bodies =
        if iter <= 0 then
          Error.raise (UnsupportedPattern
            "PERFORM paragraph reference does not converge \
             (possible cycle between paragraph definitions)")
        else
          let progressed = ref false in
          let next =
            List.map (fun (n, b) ->
              let b', ch = substitute_paragraph_markers bodies b in
              if ch then progressed := true;
              (n, b')
            ) bodies
          in
          if !progressed then resolve_fixpoint (iter - 1) next else next
      in
      let resolved_bodies = resolve_fixpoint max_iters raw_bodies in
      (* Stage 3: transform the entry paragraph and substitute its
         markers using the fully-resolved body map. *)
      let entry_stmts = List.concat first.node.sentences in
      let entry_body = transform_stmts ctx entry_stmts in
      let final_body, _ = substitute_paragraph_markers resolved_bodies entry_body in
      final_body

(** {2 Plutus V3 ScriptContext destructuring}

    Plutus V3 validators receive a single ScriptContext argument (as Data).
    The preamble destructures it into the LINKAGE parameter bindings that
    the contract body expects: datum (spending only), redeemer, and txInfo. *)

(** Generate V3 preamble that destructures the single ScriptContext Data
    parameter into LINKAGE bindings for the contract body.

    ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo]
    SpendingScript = Constr 1 [TxOutRef, Maybe Datum]
    MintingScript  = Constr 0 [CurrencySymbol]

    LINKAGE names are bound directly at extraction points (not via aliases)
    so that field_info lookups in codegen resolve correctly even after
    CPS optimization passes. *)
let generate_v3_preamble (purpose : script_purpose) linkage_param_names body =
  let assignments = assign_linkage_roles linkage_param_names in
  let ctx_var = find_role_name assignments LContext "v3txInfo" in
  let rdr_var = find_role_name assignments LRedeemer "v3redeemer" in
  let datum_var = find_role_name assignments LDatum "v3datum" in

  (* ScriptInfo destructuring (purpose-specific) *)
  let with_scriptinfo body =
    match purpose with
    | Spending ->
      (* SpendingScript = Constr 1 [TxOutRef(0), MaybeDatum(1)] *)
      bind_primop PUnConstrData [TVar "v3_scriptInfo"] "v3_si_pair" (
        bind_primop PSndPair [TVar "v3_si_pair"] "v3_si_fields" (
          bind_primop PTailList [TVar "v3_si_fields"] "v3_si_tail" (
            bind_primop PHeadList [TVar "v3_si_tail"] "v3_maybeDatum" (
              bind_primop PUnConstrData [TVar "v3_maybeDatum"] "v3_md_pair" (
                bind_primop PSndPair [TVar "v3_md_pair"] "v3_md_fields" (
                  bind_primop PHeadList [TVar "v3_md_fields"] datum_var
                    body
                )
              )
            )
          )
        )
      )
    | Minting ->
      (* MintingScript = Constr 0 [CurrencySymbol]
         Extract the minting script's own currency symbol and bind it
         to CURRENT-POLICY-ID so contracts can reference it directly. *)
      bind_primop PUnConstrData [TVar "v3_scriptInfo"] "v3_mint_pair" (
        bind_primop PSndPair [TVar "v3_mint_pair"] "v3_mint_fields" (
          bind_primop PHeadList [TVar "v3_mint_fields"] "CURRENT-POLICY-ID"
            body
        )
      )
  in

  (* Destructure ScriptContext = Constr 0 [TxInfo(0), Redeemer(1), ScriptInfo(2)] *)
  bind_primop PUnConstrData [TVar "ctx"] "v3_ctx_pair" (
    bind_primop PSndPair [TVar "v3_ctx_pair"] "v3_ctx_fields" (
      bind_primop PHeadList [TVar "v3_ctx_fields"] ctx_var (
        bind_primop PTailList [TVar "v3_ctx_fields"] "v3_ctx_tail1" (
          bind_primop PHeadList [TVar "v3_ctx_tail1"] rdr_var (
            bind_primop PTailList [TVar "v3_ctx_tail1"] "v3_ctx_tail2" (
              bind_primop PHeadList [TVar "v3_ctx_tail2"] "v3_scriptInfo" (
                with_scriptinfo body
              )
            )
          )
        )
      )
    )
  )

(** Parse hex string to raw bytes.
    Converts "ab01ff" → Bytes [0xab; 0x01; 0xff]. *)
let hex_to_bytes hex_str =
  let len = String.length hex_str in
  if len mod 2 <> 0 then
    failwith (Printf.sprintf "Invalid hex string (odd length): %s" hex_str);
  let result = Bytes.create (len / 2) in
  for i = 0 to (len / 2) - 1 do
    let hi = Char.code hex_str.[i * 2] and lo = Char.code hex_str.[i * 2 + 1] in
    let hex_val c =
      if c >= Char.code '0' && c <= Char.code '9' then c - Char.code '0'
      else if c >= Char.code 'a' && c <= Char.code 'f' then c - Char.code 'a' + 10
      else if c >= Char.code 'A' && c <= Char.code 'F' then c - Char.code 'A' + 10
      else failwith (Printf.sprintf "Invalid hex character: %c" (Char.chr c))
    in
    Bytes.set result i (Char.chr ((hex_val hi lsl 4) lor hex_val lo))
  done;
  result

(** Construct a TxOutRef Data constant from a UTXO reference string "hash#index".
    Generates CPS code: mkNilData () → mkCons (iData idx) nil → mkCons (bData hash) list
    → constrData 0 fields → var_name.

    Plutus V3 TxOutRef = Constr 0 [B txid_bytes, I output_index] *)
let bind_utxo_reference var_name utxo_ref_str body =
  (* Parse "hash#index" format *)
  let parts = String.split_on_char '#' utxo_ref_str in
  match parts with
  | [hash_hex; idx_str] ->
      let hash_bytes = hex_to_bytes hash_hex in
      let output_idx = int_of_string idx_str in
      let nil_var = fresh_var "nil" in
      let idx_data = fresh_var "idx_d" in
      let list1 = fresh_var "ref_list" in
      let hash_data = fresh_var "hash_d" in
      let list2 = fresh_var "ref_fields" in
      bind_primop PMkNilData [mk_value VUnit] nil_var (
        bind_primop PIData [mk_value (VInt output_idx)] idx_data (
          bind_primop PMkCons [TVar idx_data; TVar nil_var] list1 (
            bind_primop PBData [mk_value (VByteString hash_bytes)] hash_data (
              bind_primop PMkCons [TVar hash_data; TVar list1] list2 (
                bind_primop PConstrData [mk_value (VInt 0); TVar list2] var_name
                  body)))))
  | _ ->
      failwith (Printf.sprintf
        "Invalid UTXO reference format (expected hash#index): %s" utxo_ref_str)

(** Bind a script hash as a Data ByteString constant.

    The hash literal is parsed as 28-byte Plutus script hash and wrapped
    via PBData so the bound name carries a [Data] value usable directly
    in PEqualsData comparisons against script hashes pulled out of
    TxInInfo outputs / reference scripts / etc.

    Plutus uses Data-encoded ByteStrings (B bytes) for script hashes in
    on-chain contexts, so the Data wrapping matches the form CABOL
    contracts will compare against. *)
let bind_script_hash var_name hash_hex body =
  let hash_bytes = hex_to_bytes hash_hex in
  bind_primop PBData [mk_value (VByteString hash_bytes)] var_name body

(** Process SELECT statements from the ENVIRONMENT DIVISION.

    Wraps the body with bindings for each SELECT clause:
    * UTXO-REFERENCE → TxOutRef Data constant
      ([Constr 0 [B hash, I idx]])
    * SCRIPT-HASH → Data ByteString constant ([B hash]) *)
let wrap_select_stmts (select_stmts : Cabol_common.Ast.select_stmt list) body =
  List.fold_right (fun stmt acc ->
    match stmt with
    | Cabol_common.Ast.SelectUtxo (name, lit) ->
        bind_utxo_reference name lit acc
    | Cabol_common.Ast.SelectScript (name, hash) ->
        bind_script_hash name hash acc
  ) select_stmts body

(** Main transformation function *)
let transform_program (prog : Cabol_common.Ast.program) : Cps_ast.program =
  (* Reset fresh name generation *)
  reset_fresh_vars ();
  reset_fresh_conts ();

  (* Build initial context from data division and get working storage vars *)
  let ctx, ws_vars = transform_data_division prog.data in

  (* Collect paragraph names for PERFORM THRU resolution *)
  let paragraph_names =
    List.map
      (fun (p : Cabol_common.Ast.paragraph Cabol_common.Ast.node) -> p.node.name)
      prog.procedure.node.paragraphs
  in
  (* Collect identifiers bound by SELECT ... ASSIGN TO UTXO-REFERENCE.
     INSPECT TALLYING uses this set to know when its [for_what] operand is
     a TxOutRef Data constant, so list elements of FIELD-INDEX INPUTS
     (TxInInfo Constr) must be projected to field 0 before equality. *)
  let select_utxo_names =
    List.filter_map (function
      | Cabol_common.Ast.SelectUtxo (name, _) -> Some name
      | _ -> None)
      prog.environment.node.reference_inputs
  in
  let ctx = { ctx with paragraph_names; select_utxo_names } in

  (* Transform procedure division *)
  let body = transform_procedure ctx prog.procedure in

  (* Wrap body with working storage variable initialization *)
  let body_with_ws =
    List.fold_left
      (fun acc_body (var_name, init_val) -> TLet (var_name, init_val, acc_body))
      body ws_vars
  in

  (* Wrap with SELECT UTXO-REFERENCE bindings from ENVIRONMENT DIVISION *)
  let body_with_selects =
    let selects =
      prog.environment.node.reference_inputs @
      prog.environment.node.reference_scripts
    in
    wrap_select_stmts selects body_with_ws
  in

  (* Plutus V3: single "ctx" parameter with ScriptContext destructuring preamble *)
  let purpose = prog.identification.node.script_purpose in
  let v3_body = generate_v3_preamble purpose ctx.linkage_param_names body_with_selects in

  (* Build encoding map: LINKAGE params → PlutusData, WS vars → ChurchEncoded.
     The V3 preamble destructures "ctx" into the individual LINKAGE names,
     so we map each LINKAGE name to PlutusData. *)
  let var_encodings =
    let linkage_encodings =
      List.map (fun name -> (name, PlutusData)) ctx.linkage_param_names
    in
    let ws_encodings =
      List.map (fun (name, _) -> (name, ChurchEncoded)) ws_vars
    in
    linkage_encodings @ ws_encodings
  in

  {
    name = prog.identification.node.contract_id;
    params = ["ctx"];
    body = v3_body;
    var_encodings;
  }
