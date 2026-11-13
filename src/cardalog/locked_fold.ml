(* EP-F1 M3/M4 — aggregate folds over library relations.

   A `sum(Inner, Value, Result)` goal folds the inner goal's solutions:
   each solution contributes its value once (a seen-list of IData
   integers deduplicates repeat values, matching the older surface's
   Set semantics), and the total binds the result. Absent rows total
   zero: the fold starts from the empty seen-list.

   A `count(Inner, Result)` goal folds the same way but counts exactly
   the distinct satisfying bindings of its body under the clause's
   bindings (lane 94): an imported call with bound arguments constrains
   the count, and variables bound inside one clause do not leak into
   another. Walk rows carry ledger duplicates (the same signatory or
   output twice in one list), so each count walk keeps a walk-local
   seen-list of row values and skips rows it has already counted;
   equal row values under fixed outer bindings are equal bindings.
   Clause paths whose head tuple (the call actuals) is already counted
   are likewise skipped: equal head tuples under fixed outer bindings
   are equal bindings, matching the reference route's set semantics.
   A clause that never binds an actual keeps per-path counting.

   The fold spine mirrors the boolean spine with a fold continuation
   ([fk]) that carries the running accumulator: each clause path runs
   the continuation under its own bindings and threads the resulting
   accumulator into the remaining clauses, which start from the
   incoming bindings. A clause miss runs the remaining clauses with
   the accumulator unchanged, like the boolean spine's alternatives.
   A nested aggregate is a scalar: its own self-contained fold binds
   one value per outer row. *)

open Locked_lower_common

(* The fold continuation takes the current mode (with the running
   seen-list) and the extended bindings. *)
type fk = mode -> bound -> (C.term, error) result

(* A bounded list walk threading the accumulator and the walk-local
   distinct-row seen-list: [row] sees each decoded element, the current
   accumulator term, the current seen-list term, and a recurse-with
   function taking the updated accumulator and seen-list. The seen-list
   starts empty at every walk site: outer bindings are fixed for one
   walk execution, so equal row values are equal bindings. *)
let walk_list_fold scope ?(user_data = false) (span : Builder.span) mode elem_rep
    list_data ~init ~seen row =
  let loop = fresh scope "loop" in
  let self = fresh scope "self" in
  let pairs = fresh scope "rows" in
  let acc = fresh scope "seen" in
  let seen_var = fresh scope "count_seen" in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span pairs ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span pairs ] (fun head ->
              with_prim scope span C.PTailList [ Builder.var span pairs ] (fun tail ->
                  decode_to scope ~mode ~user_data span elem_rep head (fun element ->
                      row element (Builder.var span acc) (Builder.var span seen_var)
                        (fun acc' seen' ->
                          Builder.app span (C.TVar self) [ tail; acc'; seen' ]))))
        in
        Ok (Builder.if_ span is_null (Builder.var span acc) nonempty))
  in
  let start converted =
    Ok
      (Builder.let_ span loop
         (fix_app span (lambda self (lambda pairs (lambda acc (lambda seen_var body)))))
         (Builder.app span (Builder.var span loop) [ converted; init; seen ]))
  in
  let unwrap () = with_prim scope span C.PUnListData [ list_data ] start in
  (* A list projected from datum or redeemer Data misses on the wrong
     kind. A ledger output or signatory list keeps the bare unwrap. *)
  if user_data then expect_data_tag scope span mode list_data data_tag_list (fun _ -> unwrap ())
  else unwrap ()

(* A bounded map walk threading the accumulator and the walk-local
   distinct-row seen-list (see [walk_list_fold]). *)
let walk_map_fold scope ?(user_data = false) (span : Builder.span) mode key_rep val_rep
    map_data ~init ~seen row =
  let loop = fresh scope "loop" in
  let self = fresh scope "self" in
  let pairs = fresh scope "pairs" in
  let acc = fresh scope "seen" in
  let seen_var = fresh scope "count_seen" in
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
                                    (Builder.var span seen_var)
                                    (fun acc' seen' ->
                                      Builder.app span (C.TVar self)
                                        [ tail; acc'; seen' ])))))))
        in
        Ok (Builder.if_ span is_null (Builder.var span acc) nonempty))
  in
  let start converted =
    Ok
      (Builder.let_ span loop
         (fix_app span (lambda self (lambda pairs (lambda acc (lambda seen_var body)))))
         (Builder.app span (Builder.var span loop) [ converted; init; seen ]))
  in
  let unwrap () = with_prim scope span C.PUnMapData [ map_data ] start in
  if user_data then expect_data_tag scope span mode map_data data_tag_map (fun _ -> unwrap ())
  else unwrap ()

(* Encode one walk row value as Data for the walk-local distinct-row
   seen-list: integers via IData, byte strings via BData, Data as-is. *)
let encode_seen_key scope (span : Builder.span) rep term k =
  match rep with
  | RInt -> with_prim scope span C.PIData [ term ] k
  | RBytes -> with_prim scope span C.PBData [ term ] k
  | RData -> k term

(* Run [count] unless [key_data] is already in the walk-local seen-list
   [seen_in] (a Data list), in which case run [skip]: equal row values
   under fixed outer bindings are equal bindings, counted once. The
   walk itself still visits every row, so validation is unchanged. *)
let skip_seen_key scope (span : Builder.span) key_data seen_in ~skip ~count =
  let loop = fresh scope "seen_loop" in
  let self = fresh scope "seen_self" in
  let rest = fresh scope "seen_rest" in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span rest ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span rest ] (fun head ->
              with_prim scope span C.PTailList [ Builder.var span rest ] (fun tail ->
                  with_prim scope span C.PEqualsData [ head; key_data ] (fun same ->
                      Ok
                        (Builder.if_ span same skip
                           (Builder.app span (C.TVar self) [ tail ])))))
        in
        Ok (Builder.if_ span is_null count nonempty))
  in
  Ok
    (Builder.let_ span loop
       (fix_app span (lambda self (lambda rest body)))
       (Builder.app span (Builder.var span loop) [ seen_in ]))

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
        let* seen_nil =
          with_prim scope span C.PMkNilData [ Builder.unit span ] (fun nil -> Ok nil)
        in
        walk_list_fold scope ~user_data:user span mode elem_rep list_term ~init:acc0
          ~seen:seen_nil
          (fun element acc_in seen_in recurse_with ->
            bind_or_test_member scope ~user_data:user span loc bound elem_arg
              elem_rep element ~fail:(recurse_with acc_in seen_in) (fun bound1 ->
              match mode with
              | Fold _ ->
                  (* Sums dedup by value at the leaf (cons_value); every
                     matching row runs the continuation. *)
                  let* row_mode = with_acc loc mode acc_in in
                  let* rest = fk row_mode bound1 in
                  Ok (recurse_with rest seen_in)
              | Count _ ->
                  (* Counts tally distinct satisfying bindings: a row
                     whose value is already in the walk-local seen-list
                     is validated and skipped without counting again. *)
                  let* row_mode = with_acc loc mode acc_in in
                  encode_seen_key scope span elem_rep element (fun key_data ->
                      let* counted =
                        let* rest = fk row_mode bound1 in
                        with_prim scope span C.PMkCons [ key_data; seen_in ]
                          (fun seen' -> Ok (recurse_with rest seen'))
                      in
                      skip_seen_key scope span key_data seen_in
                        ~skip:(recurse_with acc_in seen_in)
                        ~count:counted)
              | Bool -> lower_error loc "cannot lower: fold walk outside a fold"))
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
        let* seen_nil =
          with_prim scope span C.PMkNilData [ Builder.unit span ] (fun nil -> Ok nil)
        in
        walk_map_fold scope ~user_data:user span mode key_rep val_rep map_term
          ~init:acc0 ~seen:seen_nil
          (fun key_term val_term acc_in seen_in recurse_with ->
            bind_or_test_member scope ~user_data:user span loc bound key_arg key_rep
              key_term ~fail:(recurse_with acc_in seen_in) (fun bound1 ->
              bind_or_test_member scope ~user_data:user span loc bound1 val_arg
                val_rep val_term ~fail:(recurse_with acc_in seen_in) (fun bound2 ->
                match mode with
                | Fold _ ->
                    let* row_mode = with_acc loc mode acc_in in
                    let* rest = fk row_mode bound2 in
                    Ok (recurse_with rest seen_in)
                | Count _ ->
                    (* The row identity is the decoded pair: equal pairs
                       under fixed outer bindings are equal bindings. *)
                    let* row_mode = with_acc loc mode acc_in in
                    encode_seen_key scope span key_rep key_term (fun key_data ->
                        encode_seen_key scope span val_rep val_term (fun val_data ->
                            with_prim scope span C.PMkPairData
                              [ key_data; val_data ] (fun pair_data ->
                                let* counted =
                                  let* rest = fk row_mode bound2 in
                                  with_prim scope span C.PMkCons
                                    [ pair_data; seen_in ]
                                    (fun seen' -> Ok (recurse_with rest seen'))
                                in
                                skip_seen_key scope span pair_data seen_in
                                  ~skip:(recurse_with acc_in seen_in)
                                  ~count:counted)))
                | Bool -> lower_error loc "cannot lower: fold walk outside a fold")))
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
  let* seen_nil =
    with_prim scope span C.PMkNilData [ Builder.unit span ] (fun nil -> Ok nil)
  in
  walk_map_fold scope ~user_data:user span mode key_rep val_rep map_term ~init:acc0
    ~seen:seen_nil
    (fun key_value val_value acc_in seen_in recurse_with ->
      let* row_mode = with_acc loc mode acc_in in
      let* then_ =
        out_unify scope ~mode:row_mode ~user_data:user span loc bound val_arg
          val_rep val_value
          (fun bound' -> fk row_mode bound')
      in
      if_eq scope span key_rep key_value key_term ~then_
        ~else_:(recurse_with acc_in seen_in))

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

(* A wildcard actual in a fold is a value the caller does not read but
   the fold must count: freshen it so the callee joins on a real
   variable instead of matching everything vacuously. Wildcards at In
   positions never reach lowering (the checker refuses them). *)
let freshen_wildcards scope (actuals : T.call_arg list) : T.call_arg list =
  List.map
    (function
      | T.A_var "_" -> T.A_var (fresh_src scope "wild")
      | actual -> actual)
    actuals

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
  let args = freshen_wildcards scope args in
  match List.assoc_opt (name, arity) scope.libraries with
  | Some clauses when owned_endpoint_reader name ->
      fold_or_clauses scope ~owned_reader:true span loc bound mode clauses args fk
  | Some clauses ->
      let* seen0 =
        with_prim scope span C.PMkNilData [ Builder.unit span ] (fun nil -> Ok nil)
      in
      fold_clauses scope span loc bound mode clauses args ~seen:seen0 fk
  | None -> (
      match Locked_schema.find_primitive scope.env name with
      | Some builtin ->
          fold_primitive scope span loc bound mode builtin name arity args
            signature fk
      | None ->
          lower_error loc
            (Printf.sprintf "cannot lower: goal `%s/%d` lowers with its M3 family"
               name arity))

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
  | Locked_primitive.Map_lookup when arity = 3 ->
      fold_map_lookup scope span loc bound mode name args signature fk
  | Locked_primitive.Data_constr_field when arity = 3 ->
      lower_data_constr_field scope ~mode span loc bound name args signature
        (fun bound' -> fk mode bound')
  | _ ->
      lower_error loc
        (Printf.sprintf "cannot lower: builtin `%s` lowers with its M3 family"
           (Locked_primitive.to_string builtin))

(* Encode one call actual under the post-body bindings as Data for
   the clause-level distinct-row seen-list. Returns None when the
   actual is a variable the clause never bound: that path keeps
   per-path counting. *)
and encode_actual_key scope (span : Builder.span) (loc : Syntax.span) bound
    (actual : T.call_arg) k =
  let* resolved =
    match actual with
    | T.A_var name -> (
        match resolve_binding bound name with
        | None -> Ok None
        | Some resolved -> Ok (Some resolved))
    | T.A_int _ | T.A_string _ | T.A_pkh _ -> (
        match term_of_literal scope span loc actual with
        | Ok resolved -> Ok (Some resolved)
        | Error _ as error -> error)
    | T.A_atom value ->
        lower_error loc
          (Printf.sprintf "cannot lower: atom `%s` has no on-chain meaning" value)
  in
  match resolved with
  | None -> k None
  | Some (arep, aterm) ->
      encode_seen_key scope span arep aterm (fun data -> k (Some data))

(* Encode the call actuals as one Data value (a Constr tuple) for the
   clause-level distinct-row seen-list: equal head tuples under fixed
   outer bindings are equal bindings. *)
and encode_actuals_key scope (span : Builder.span) (loc : Syntax.span) bound
    (actuals : T.call_arg list) k =
  let rec fields k' = function
    | [] ->
        with_prim scope span C.PMkNilData [ Builder.unit span ] (fun nil -> k' nil)
    | actual :: rest ->
        encode_actual_key scope span loc bound actual (function
          | None -> k None
          | Some data ->
              fields
                (fun rest_data ->
                  with_prim scope span C.PMkCons [ data; rest_data ]
                    (fun field_list -> k' field_list))
                rest)
  in
  fields
    (fun field_list ->
      with_prim scope span C.PConstrData
        [ Builder.integer span Z.zero; field_list ]
        (fun key -> k (Some key)))
    actuals

and fold_call scope (span : Builder.span) (loc : Syntax.span) bound mode name
    arity actuals (fk : fk) =
  let actuals = freshen_wildcards scope actuals in
  match List.assoc_opt (name, arity) scope.helpers with
  | None | Some [] -> Ok (fail_term mode span)
  | Some clauses ->
      let* seen0 =
        with_prim scope span C.PMkNilData [ Builder.unit span ] (fun nil -> Ok nil)
      in
      fold_clauses scope span loc bound mode clauses actuals ~seen:seen0 fk

and fold_clauses scope (span : Builder.span) (loc : Syntax.span) bound mode
    (clauses : T.clause list) actuals ~seen (fk : fk) =
  match clauses with
  | [] -> Ok (fail_term mode span)
  | [ clause ] -> (
      (* The last sibling checks too: its head tuple may duplicate an
         earlier sibling's. A lone clause starts from the empty
         seen-list, so the check always misses. *)
      match mode with
      | Bool -> lower_error loc "cannot lower: fold inline outside a fold"
      | (Fold _ | Count _) ->
          fold_clause scope span loc bound mode clause actuals
            (fun mode1 bound1 ->
              encode_actuals_key scope span loc bound1 actuals (function
                | None -> fk mode1 bound1
                | Some key_data ->
                    let* counted = fk mode1 bound1 in
                    let* acc_here = acc_of_mode loc mode1 in
                    skip_seen_key scope span key_data seen ~skip:acc_here
                      ~count:counted)))
  | clause :: rest -> (
      match mode with
      | Bool -> lower_error loc "cannot lower: fold inline outside a fold"
      | (Fold _ | Count _) as fold_mode ->
          (* Each clause path runs the continuation (the rest of the
             goals) under its own bindings; the resulting accumulator
             threads into the remaining clauses, which start from the
             incoming [bound] so bindings made inside one disjunct or
             clause do not leak into another. A clause miss runs the
             remaining clauses with the accumulator unchanged, like the
             boolean spine's alternatives. Paths whose head tuple is
             already in the clause-level seen-list are validated and
             skipped without counting again: equal head tuples under
             fixed outer bindings are equal bindings. The remaining
             clauses are a thunk over the accumulator and the seen-list
             so every miss and path shares one copy. *)
          let next_name = fresh scope "cl_next" in
          let acc_name = fresh scope "cl_acc" in
          let seen_name = fresh scope "cl_seen" in
          let* rest_mode = with_acc loc fold_mode (Builder.var span acc_name) in
          let* on_fail =
            fold_clauses scope span loc bound rest_mode rest actuals
              ~seen:(Builder.var span seen_name) fk
          in
          let delayed = lambda acc_name (lambda seen_name on_fail) in
          let* acc0 = acc_of_mode loc fold_mode in
          let next_app acc_term seen_term =
            Builder.app span (Builder.var span next_name) [ acc_term; seen_term ]
          in
          let mode_try = with_fail fold_mode (next_app acc0 seen) in
          let* tried =
            fold_clause scope span loc bound mode_try clause actuals
              (fun mode1 bound1 ->
                encode_actuals_key scope span loc bound1 actuals (function
                  | None ->
                      (* An actual the clause never bound: keep per-path
                         counting. *)
                      let* acc_after_path = fk mode1 bound1 in
                      Ok (next_app acc_after_path seen)
                  | Some key_data ->
                      let* counted =
                        let* acc_after_path = fk mode1 bound1 in
                        with_prim scope span C.PMkCons [ key_data; seen ]
                          (fun seen' -> Ok (next_app acc_after_path seen'))
                      in
                      let* acc_here = acc_of_mode loc mode1 in
                      skip_seen_key scope span key_data seen
                        ~skip:(next_app acc_here seen) ~count:counted))
          in
          Ok (Builder.let_ span next_name delayed tried))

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
