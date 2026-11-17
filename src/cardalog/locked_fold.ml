(* EP-F1 M3/M4 — aggregate folds over library relations.

   A `sum(Inner, Value, Result)` goal folds the inner goal's solutions:
   each solution contributes its value once (a seen-list of IData
   integers deduplicates repeat values, matching the older surface's
   Set semantics), and the total binds the result. Absent rows total
   zero: the fold starts from the empty seen-list.

   A `count(Inner, Result)` goal folds the same way but counts every
   solution path once (bag semantics, as in mainstream Datalog: row
   identities do not exist on chain, so fully-identical tuples count
   once per derivation, unlike the reference's table-set counting).

   The fold spine mirrors the boolean spine with a fold continuation
   ([fk]) that carries the running accumulator: tests fail to it,
   walks thread it through an accumulator lambda, and single clauses
   run straight through. A multi-clause inline folds one clause per
   path and runs the rest after each — correct for sums because the
   dedup collapses repeats (every library sum is single-clause, so no
   run repeats), and for counts because each path counts once. A
   nested aggregate is a scalar: its own self-contained fold binds one
   value per outer row. *)

open Locked_lower_common

(* The fold continuation takes the current mode (with the running
   seen-list) and the extended bindings. *)
type fk = mode -> bound -> (C.term, error) result

(* A bounded list walk threading the seen-list: [row] sees each
   decoded element, the current seen term, and a recurse-with function
   taking the updated seen-list. *)
let walk_list_fold scope ?(user_data = false) (span : Builder.span) mode elem_rep
    list_data ~init row =
  let loop = fresh scope "loop" in
  let self = fresh scope "self" in
  let pairs = fresh scope "rows" in
  let acc = fresh scope "seen" in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span pairs ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span pairs ] (fun head ->
              with_prim scope span C.PTailList [ Builder.var span pairs ] (fun tail ->
                  decode_to scope ~mode ~user_data span elem_rep head (fun element ->
                      row element (Builder.var span acc) (fun seen' ->
                          Builder.app span (C.TVar self) [ tail; seen' ]))))
        in
        Ok (Builder.if_ span is_null (Builder.var span acc) nonempty))
  in
  let start converted =
    Ok
      (Builder.let_ span loop
         (fix_app span (lambda self (lambda pairs (lambda acc body))))
         (Builder.app span (Builder.var span loop) [ converted; init ]))
  in
  let unwrap () = with_prim scope span C.PUnListData [ list_data ] start in
  (* A list projected from datum or redeemer Data misses on the wrong
     kind. A ledger output or signatory list keeps the bare unwrap. *)
  if user_data then expect_data_tag scope span mode list_data data_tag_list (fun _ -> unwrap ())
  else unwrap ()

(* A bounded map walk threading the seen-list. *)
let walk_map_fold scope ?(user_data = false) (span : Builder.span) mode key_rep val_rep
    map_data ~init row =
  let loop = fresh scope "loop" in
  let self = fresh scope "self" in
  let pairs = fresh scope "pairs" in
  let acc = fresh scope "seen" in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span pairs ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span pairs ] (fun head ->
              with_prim scope span C.PTailList [ Builder.var span pairs ] (fun tail ->
                  with_prim scope span C.PFstPair [ head ] (fun key_data ->
                      with_prim scope span C.PSndPair [ head ] (fun val_data ->
                          decode_to scope ~mode ~user_data span key_rep key_data (fun key ->
                              decode_to scope ~mode ~user_data span val_rep val_data
                                (fun value ->
                                  row key value (Builder.var span acc)
                                    (fun seen' ->
                                      Builder.app span (C.TVar self)
                                        [ tail; seen' ])))))))
        in
        Ok (Builder.if_ span is_null (Builder.var span acc) nonempty))
  in
  let start converted =
    Ok
      (Builder.let_ span loop
         (fix_app span (lambda self (lambda pairs (lambda acc body))))
         (Builder.app span (Builder.var span loop) [ converted; init ]))
  in
  let unwrap () = with_prim scope span C.PUnMapData [ map_data ] start in
  if user_data then expect_data_tag scope span mode map_data data_tag_map (fun _ -> unwrap ())
  else unwrap ()

(* The `list_member` builtin in a fold row. *)
let fold_list_member scope (span : Builder.span) (loc : Syntax.span) bound
    mode name args (signature : Locked_core.signature) (fk : fk) =
  let* acc0 = acc_of_mode loc mode in
  match (args, signature.Locked_core.sargs) with
  | ( [ list_arg; elem_arg ],
      [ (_, Locked_core.LIn); (elem_typ, Locked_core.LOut) ] ) ->
      let* rep, list_term = arg_term scope span loc bound list_arg in
      if rep <> RData then
        lower_error loc (Printf.sprintf "cannot lower: `%s` walks a Data list" name)
      else
        let elem_rep = rep_of_typ scope.env elem_typ in
        let user = argument_user_data bound list_arg in
        walk_list_fold scope ~user_data:user span mode elem_rep list_term ~init:acc0
          (fun element acc_in recurse_with ->
            bind_or_test_member scope ~user_data:user span loc bound elem_arg
              elem_rep element ~fail:(recurse_with acc_in) (fun bound1 ->
              let* row_mode = with_acc loc mode acc_in in
              let* rest = fk row_mode bound1 in
              Ok (recurse_with rest)))
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/2` needs a (collection in, element out) signature"
           name)

(* The `map_member` builtin in a fold row. *)
let fold_map_member scope (span : Builder.span) (loc : Syntax.span) bound
    mode name args (signature : Locked_core.signature) (fk : fk) =
  let* acc0 = acc_of_mode loc mode in
  match (args, signature.Locked_core.sargs) with
  | ( [ map_arg; key_arg; val_arg ],
      [ (_, Locked_core.LIn); (key_typ, Locked_core.LOut); (val_typ, Locked_core.LOut) ] )
    ->
      let* rep, map_term = arg_term scope span loc bound map_arg in
      if rep <> RData then
        lower_error loc (Printf.sprintf "cannot lower: `%s` walks a Data map" name)
      else
        let key_rep = rep_of_typ scope.env key_typ in
        let val_rep = rep_of_typ scope.env val_typ in
        let user = argument_user_data bound map_arg in
        walk_map_fold scope ~user_data:user span mode key_rep val_rep map_term
          ~init:acc0
          (fun key_term val_term acc_in recurse_with ->
            bind_or_test_member scope ~user_data:user span loc bound key_arg key_rep
              key_term ~fail:(recurse_with acc_in) (fun bound1 ->
              bind_or_test_member scope ~user_data:user span loc bound1 val_arg
                val_rep val_term ~fail:(recurse_with acc_in) (fun bound2 ->
                let* row_mode = with_acc loc mode acc_in in
                let* rest = fk row_mode bound2 in
                Ok (recurse_with rest))))
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/3` needs a (map in, key out, value out) signature"
           name)

(* The `map_lookup` builtin in a fold row. Map keys are unique, so
   the first match ends the walk. *)
let fold_map_lookup scope (span : Builder.span) (loc : Syntax.span) bound
    mode name args (signature : Locked_core.signature) (fk : fk) =
  let* acc0 = acc_of_mode loc mode in
  let* map_term, key_rep, key_term, val_rep, val_arg =
    map_lookup_args scope span loc bound name args signature
  in
  let user =
    match args with map_arg :: _ -> argument_user_data bound map_arg | [] -> false
  in
  walk_map_fold scope ~user_data:user span mode key_rep val_rep map_term ~init:acc0
    (fun key_value val_value acc_in recurse_with ->
      let* row_mode = with_acc loc mode acc_in in
      let* then_ =
        out_unify scope ~mode:row_mode ~user_data:user span loc bound val_arg
          val_rep val_value
          (fun bound' -> fk row_mode bound')
      in
      if_eq scope span key_rep key_value key_term ~then_
        ~else_:(recurse_with acc_in))

(* Cons this row's value onto the seen-list unless it is already
   there (a PEqualsData walk over the IData integers). *)
(* Count this row: one plus the running count. *)
let cons_one scope (span : Builder.span) (loc : Syntax.span) mode :
    (C.term, error) result =
  match mode with
  | Count { acc; _ } ->
      with_prim scope span C.PAdd
        [ acc; Builder.integer span Z.one ]
        (fun total -> Ok total)
  | Bool | Fold _ -> lower_error loc "cannot lower: count cons outside a count fold"

let cons_value scope (span : Builder.span) (loc : Syntax.span) mode bound :
    (C.term, error) result =
  match mode with
  | Bool | Count _ -> lower_error loc "cannot lower: sum cons outside a sum fold"
  | Fold { acc; value; _ } -> (
      match resolve_binding bound value with
      | Some (RInt, value_term) ->
          with_prim scope span C.PIData [ value_term ] (fun value_data ->
              with_prim scope span C.PMkCons [ value_data; acc ] (fun consed ->
                  let loop = fresh scope "loop" in
                  let self = fresh scope "self" in
                  let rest = fresh scope "rest" in
                  let* body =
                    with_prim scope span C.PNullList [ Builder.var span rest ]
                      (fun is_null ->
                        let* nonempty =
                          with_prim scope span C.PHeadList [ Builder.var span rest ]
                            (fun head ->
                              with_prim scope span C.PTailList
                                [ Builder.var span rest ] (fun tail ->
                                with_prim scope span C.PEqualsData
                                  [ head; value_data ] (fun same ->
                                  Ok
                                    (Builder.if_ span same acc
                                       (Builder.app span (C.TVar self)
                                          [ tail ])))))
                        in
                        Ok (Builder.if_ span is_null consed nonempty))
                  in
                  Ok
                    (Builder.let_ span loop
                       (fix_app span (lambda self (lambda rest body)))
                       (Builder.app span (Builder.var span loop) [ acc ]))))
      | _ ->
          lower_error loc
            (Printf.sprintf "cannot lower: sum value `%s` is not an integer" value))

(* After one solution path, extend the accumulator for the next: a sum
   row conses its value, a count row adds one. *)
let cons_row scope (span : Builder.span) (loc : Syntax.span) mode bound =
  match mode with
  | Fold _ -> cons_value scope span loc mode bound
  | Count _ -> cons_one scope span loc mode
  | Bool -> lower_error loc "cannot lower: fold cons outside a fold"

(* Sum a seen-list of IData integers. *)
let sum_seen scope (span : Builder.span) seen k =
  let loop = fresh scope "loop" in
  let self = fresh scope "self" in
  let rest = fresh scope "rest" in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span rest ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span rest ] (fun head ->
              with_prim scope span C.PTailList [ Builder.var span rest ] (fun tail ->
                  with_prim scope span C.PUnIData [ head ] (fun amount ->
                      with_prim scope span C.PAdd
                        [ amount; Builder.app span (C.TVar self) [ tail ] ]
                        (fun total -> Ok total))))
        in
        Ok (Builder.if_ span is_null (Builder.integer span Z.zero) nonempty))
  in
  k
    (Builder.let_ span loop
       (fix_app span (lambda self (lambda rest body)))
       (Builder.app span (Builder.var span loop) [ seen ]))

let rec fold_goals scope (goals : T.goal list) bound mode (fk : fk) :
    (C.term, error) result =
  match goals with
  | [] -> fk mode bound
  | goal :: rest ->
      fold_goal scope goal bound mode (fun mode' bound' ->
          fold_goals scope rest bound' mode' fk)

and fold_goal scope (goal : T.goal) bound mode (fk : fk) : (C.term, error) result =
  match goal with
  | T.G_compare { left; op; right; span } ->
      lower_compare scope ~mode (loc_of_span span) span bound left op right
        (fun bound' -> fk mode bound')
  | T.G_equal { left; right; span } ->
      lower_equal scope ~mode (loc_of_span span) span bound left right
        (fun bound' -> fk mode bound')
  | T.G_not { inner; span } ->
      lower_negation scope ~mode (loc_of_span span) span bound ~inner
        (fun bound' -> fk mode bound')
  | T.G_aggregate { aggregate = "sum"; inner; value; result; span } ->
      (* A nested aggregate is a scalar: its own self-contained fold
         binds one value per outer row. *)
      lower_sum scope (loc_of_span span) span bound ~inner ~value ~result
        (fun bound' -> fk mode bound')
  | T.G_aggregate { aggregate = "count"; inner; result; span; _ } ->
      lower_count scope (loc_of_span span) span bound ~inner ~result
        (fun bound' -> fk mode bound')
  | T.G_aggregate { aggregate; span; _ } ->
      lower_error span
        (Printf.sprintf "cannot lower: unknown aggregate `%s`" aggregate)
  | T.G_call { name; arity; args; kind; span } -> (
      let loc = loc_of_span span in
      match kind with
      | T.K_imported signature ->
          fold_imported scope loc span bound mode name arity args signature fk
      | T.K_param value_type -> (
          (* R4-P1 (CLG-28, lane 91 r9): the deployment value rides the
             program's leading binder of the same name (shared helper with
             the Bool spine). *)
          match List.find_opt (fun declared -> String.equal declared name) scope.params with
          | None ->
              lower_error span
                (Printf.sprintf
                   "cannot lower: deployment fact `%s` is not a declared program parameter"
                   name)
          | Some binder ->
              lower_param_call scope ~mode loc span bound name binder value_type args
                (fun bound' -> fk mode bound'))
      | T.K_declared _ | T.K_defined ->
          fold_call scope loc span bound mode name arity args fk)

(* The two validity readers are alternatives on the closure tag, not
   two solutions to add. A well-formed miss of one clause applies the
   next clause once; either success calls [fk] once. The next clause
   is a thunk so each miss site shares it. A malformed closure is an
   error inside the clause, and the thunk does not run. Other
   multi-clause folds keep the success-only chain in [fold_clauses]. *)
and fold_or_clauses scope ?(owned_reader = false) (span : Builder.span)
    (loc : Syntax.span) bound mode (clauses : T.clause list) actuals (fk : fk) =
  match clauses with
  | [] -> Ok (fail_term mode span)
  | [ clause ] ->
      fold_clause scope ~owned_reader span loc bound mode clause actuals fk
  | clause :: rest ->
      let next_name = fresh scope "ep_next" in
      let unit_name = fresh scope "ep_unit" in
      let* on_fail =
        fold_or_clauses scope ~owned_reader span loc bound mode rest actuals fk
      in
      let delayed = lambda unit_name on_fail in
      let mode_try =
        with_fail mode
          (Builder.app span (Builder.var span next_name) [ Builder.unit span ])
      in
      let* tried =
        fold_clause scope ~owned_reader span loc bound mode_try clause actuals fk
      in
      Ok (Builder.let_ span next_name delayed tried)

and fold_imported scope (span : Builder.span) (loc : Syntax.span) bound mode
    name arity args (signature : Locked_core.signature) (fk : fk) =
  match List.assoc_opt (name, arity) scope.libraries with
  | Some clauses when owned_endpoint_reader name ->
      fold_or_clauses scope ~owned_reader:true span loc bound mode clauses args fk
  | Some clauses -> fold_clauses scope span loc bound mode clauses args fk
  | None -> (
      (* G7 (lane 91): program-level `:- primitive` wirings lower
         through their builtin, as in lower_imported. *)
      match List.assoc_opt (name, arity) scope.user_primitives with
      | Some builtin -> (
          match Locked_primitive.of_string builtin with
          | Some primitive ->
              fold_primitive scope span loc bound mode primitive name arity args
                signature fk
          | None ->
              lower_error loc
                (Printf.sprintf "cannot lower: unknown user builtin `%s`" builtin))
      | None -> (
          match Locked_schema.find_primitive scope.env name with
          | Some builtin ->
              fold_primitive scope span loc bound mode builtin name arity args
                signature fk
          | None ->
              lower_error loc
                (Printf.sprintf "cannot lower: goal `%s/%d` lowers with its M3 family"
                   name arity)))

and fold_primitive scope (span : Builder.span) (loc : Syntax.span) bound
    mode (builtin : Locked_primitive.builtin) name arity args
    (signature : Locked_core.signature) (fk : fk) =
  match builtin with
  | Locked_primitive.List_member when arity = 2 ->
      fold_list_member scope span loc bound mode name args signature fk
  | Locked_primitive.Map_member when arity = 3 ->
      fold_map_member scope span loc bound mode name args signature fk
  | Locked_primitive.Int_add when arity = 3 ->
      lower_int_add scope ~mode span loc bound name args signature C.PAdd
        (fun bound' -> fk mode bound')
  | Locked_primitive.Int_sub when arity = 3 ->
      lower_int_add scope ~mode span loc bound name args signature C.PSub
        (fun bound' -> fk mode bound')
  | Locked_primitive.Current_context when arity = 1 ->
      lower_current_context scope ~mode span loc bound name args (fun bound' ->
          fk mode bound')
  | Locked_primitive.Data_constr_tag when arity = 2 ->
      lower_data_constr_tag scope ~mode span loc bound name args signature
        (fun bound' -> fk mode bound')
  | Locked_primitive.Bytes_is_empty when arity = 1 ->
      lower_bytes_is_empty scope ~mode span loc bound name args (fun bound' ->
          fk mode bound')
  | Locked_primitive.Bytes_identity when arity = 2 ->
      lower_bytes_identity scope ~mode span loc bound name args signature
        (fun bound' -> fk mode bound')
  | Locked_primitive.Sha256 when arity = 2 ->
      lower_sha256_eq scope ~mode span loc bound name args signature
        (fun bound' -> fk mode bound')
  | Locked_primitive.Redeemer_as_bytes when arity = 2 ->
      lower_redeemer_as_bytes scope ~mode span loc bound name args signature
        (fun bound' -> fk mode bound')
  | Locked_primitive.Input_authority_spent when arity = 3 ->
      lower_input_authority_spent scope ~mode span loc bound name args signature
        (fun bound' -> fk mode bound')
  | Locked_primitive.Mints_exactly_one when arity = 2 ->
      lower_mints_exactly_one scope ~mode span loc bound name args signature
        (fun bound' -> fk mode bound')
  | Locked_primitive.Map_lookup when arity = 3 ->
      fold_map_lookup scope span loc bound mode name args signature fk
  | Locked_primitive.Data_constr_field when arity = 3 ->
      lower_data_constr_field scope ~mode span loc bound name args signature
        (fun bound' -> fk mode bound')
  | _ ->
      lower_error loc
        (Printf.sprintf "cannot lower: builtin `%s` lowers with its M3 family"
           (Locked_primitive.to_string builtin))

and fold_call scope (span : Builder.span) (loc : Syntax.span) bound mode name
    arity actuals (fk : fk) =
  match List.assoc_opt (name, arity) scope.helpers with
  | None | Some [] -> Ok (fail_term mode span)
  | Some clauses -> fold_clauses scope span loc bound mode clauses actuals fk

and fold_clauses scope (span : Builder.span) (loc : Syntax.span) bound mode
    (clauses : T.clause list) actuals (fk : fk) =
  match clauses with
  | [] -> Ok (fail_term mode span)
  | [ clause ] -> fold_clause scope span loc bound mode clause actuals fk
  | clause :: rest -> (
      match mode with
      | Bool -> lower_error loc "cannot lower: fold inline outside a fold"
      | (Fold _ | Count _) as fold_mode ->
          (* After each path of this clause, fold the rest: every path
             contributes once (a sum row conses, a count row adds one;
             sum repeats collapse in the dedup). *)
          fold_clause scope span loc bound fold_mode clause actuals
            (fun mode1 bound1 ->
              let* acc_after_this = cons_row scope span loc mode1 bound1 in
              let seen_var = fresh scope "seen" in
              let* rest_mode =
                with_acc loc mode1 (Builder.var span seen_var)
              in
              let* rest_term =
                fold_clauses scope span loc bound1 rest_mode rest actuals fk
              in
              Ok (Builder.let_ span seen_var acc_after_this rest_term)))

and fold_clause scope ?(owned_reader = false) (span : Builder.span)
    (loc : Syntax.span) bound mode (clause : T.clause) actuals (fk : fk) =
  let* prefix = inline_prefix scope span loc bound clause actuals in
  let k' mode' bound' =
    apply_suffix scope span loc mode' prefix.suffix
      (fun bound'' -> fk mode' bound'')
      bound'
  in
  let rec wrap bound mode = function
    | [] -> fold_goals scope prefix.renamed bound mode k'
    | (formal, scrutinee, user) :: rest ->
        lower_pattern scope ~mode ~owned_reader ~user_data:user
          (rewrite_pattern prefix.rename formal) ~scrutinee bound
          (fun bound' -> wrap bound' mode rest)
  in
  let* body = wrap prefix.bound mode prefix.patterns in
  wrap_prefix scope span mode prefix.prefix body

and lower_sum scope (span : Builder.span) (loc : Syntax.span) bound
    ~inner:(inner : T.goal) ~value:(value : T.call_arg option)
    ~result:(result : string) k =
  match value with
  | Some (T.A_var value_name) when not (String.equal value_name "_") ->
      with_prim scope span C.PMkNilData [ Builder.unit span ] (fun init ->
          let* seen =
            fold_goals scope [ inner ] bound
              (Fold { acc = init; value = value_name; fail = init })
              (fun mode bound' -> cons_value scope span loc mode bound')
          in
          sum_seen scope span seen (fun total ->
              out_unify scope span loc bound (T.A_var result) RInt total k))
  | _ -> lower_error loc "cannot lower: the sum value selector is not a variable"

and lower_count scope (span : Builder.span) (loc : Syntax.span) bound
    ~inner:(inner : T.goal) ~result:(result : string) k =
  let* counted =
    fold_goals scope [ inner ] bound
      (Count { acc = Builder.integer span Z.zero; fail = Builder.integer span Z.zero })
      (fun mode _bound -> cons_one scope span loc mode)
  in
  out_unify scope span loc bound (T.A_var result) RInt counted k

(* EP-F1 M4: ground negation holds exactly when the inner goal has no
   solutions: count them (bag and set agree on emptiness) and test for
   zero. The inner goal is ground, so no binding escapes. *)
and lower_negation scope ~mode (span : Builder.span) (loc : Syntax.span) bound
    ~inner:(inner : T.goal) k =
  let n = fresh_src scope "neg" in
  lower_count scope span loc bound ~inner ~result:n (fun bound' ->
      lower_compare scope ~mode span loc bound' (T.A_var n) `Le
        (T.A_int Z.zero) k)
