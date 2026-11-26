(* EP-F1 M2 — general lowering of locked modules to CPS.

   Every clause lowers to a boolean CPS term: a head pattern becomes
   decode-and-check (constructor indices from the declarations, a
   mismatch is false), a semidet goal a test, a goal over a bounded
   collection a membership test when its arguments are bound and a
   bounded search when they are not, and a helper call inlines (there is
   no recursion). Entry clauses disjoin; no entry clause is false
   (the CLG-17(b) reject-all posture).

   Goals the lowerer does not cover refuse with a located CLOG-E3103
   naming the first one; M3 covers the remaining relation families and
   M4 aggregates.

   EP-F1 M3: the shared layer moved to [Locked_lower_common]; the
   aggregate folds live in [Locked_fold]. *)

open Locked_lower_common

(* Re-exported for the tooling and tests, which read failure fields. *)
type error = Locked_lower_common.error = {
  code : string;
  span : Syntax.span;
  message : string;
}

(* A bounded walk over a Data-encoded list. The list kind is tested
   before [unListData]. [row] sees each element decoded to [elem_rep]
   and the recurse term; the walk is false past the end. A match
   returns without looking at later elements: a declared byte width
   uses [walk_width_list], which does not. *)
let walk_list scope ?(check_kind = true) ?(checked_elem = true) (span : Builder.span)
    elem_rep list_data row =
  let loop = fresh scope "loop" in
  let self = fresh scope "self" in
  let lst = fresh scope "rows" in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span lst ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span lst ] (fun head ->
              with_prim scope span C.PTailList [ Builder.var span lst ] (fun tail ->
                  let decode head k =
                    if checked_elem then decode_to scope span elem_rep head k
                    else decode_unchecked scope span elem_rep head k
                  in
                  decode head (fun element ->
                      row element (Builder.app span (C.TVar self) [ tail ]))))
        in
        Ok (Builder.if_ span is_null (false_term span) nonempty))
  in
  let enter () =
    with_prim scope span C.PUnListData [ list_data ] (fun converted ->
        Ok
          (Builder.let_ span loop
             (fix_app span (lambda self (lambda lst body)))
             (Builder.app span (Builder.var span loop) [ converted ])))
  in
  if check_kind then
    expect_data_tag scope ~fault:true span Bool list_data data_tag_list
      (fun converted ->
        Ok
          (Builder.let_ span loop
             (fix_app span (lambda self (lambda lst body)))
             (Builder.app span (Builder.var span loop) [ converted ])))
  else enter ()

(* Membership in a list of a declared-width byte scalar. Every element
   is decoded once, including elements after a match: a wrong kind or
   the wrong length is the script reject. The rest of the goal runs on
   the first success and is not run again while the tail is checked. *)
let walk_width_list scope (span : Builder.span) (loc : Syntax.span) bound
    elem_arg width list_data k =
  let loop = fresh scope "loop" in
  let self = fresh scope "self" in
  let lst = fresh scope "xs" in
  let sat = fresh scope "sat" in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span lst ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span lst ] (fun head ->
              with_prim scope span C.PTailList [ Builder.var span lst ] (fun tail ->
                  decode_to scope ~width span RBytes head (fun element ->
                      let continue satisfied =
                        Builder.app span (C.TVar self) [ tail; satisfied ]
                      in
                      let* search =
                        bind_or_test_member scope span loc bound elem_arg RBytes
                          element
                          ~fail:(continue (Builder.var span sat))
                          (fun bound' ->
                            let* rest = k bound' in
                            Ok
                              (Builder.if_ span rest
                                 (continue (true_term span))
                                 (continue (Builder.var span sat))))
                      in
                      Ok
                        (Builder.if_ span (Builder.var span sat)
                           (continue (Builder.var span sat))
                           search))))
        in
        Ok (Builder.if_ span is_null (Builder.var span sat) nonempty))
  in
  expect_data_tag scope ~fault:true span Bool list_data data_tag_list (fun converted ->
      Ok
        (Builder.let_ span loop
           (fix_app span (lambda self (lambda lst (lambda sat body))))
           (Builder.app span (Builder.var span loop)
              [ converted; false_term span ])))

(* Bind-or-test one member position inside a walk row: unbound
   variables bind, bound variables and literals test (a miss tries the
   next row), `_` skips. *)
let lower_list_member scope (span : Builder.span) (loc : Syntax.span) bound
    name args (signature : Locked_core.signature) k =
  match (args, signature.Locked_core.sargs) with
  | ( [ list_arg; elem_arg ],
      [ (_, Locked_core.LIn); (elem_typ, Locked_core.LOut) ] ) ->
      let* rep, list_term = arg_term scope span loc bound list_arg in
      if rep <> RData then
        lower_error loc
          (Printf.sprintf "cannot lower: `%s` walks a Data list" name)
      else
        let* width =
          match list_element_width scope.env name elem_typ with
          | Ok width -> Ok width
          | Error message -> lower_error loc message
        in
        let user = argument_user_data bound list_arg in
        (match width with
        | Some n
          when checks_ledger scope || not (String.equal name "signatories_member")
          ->
            walk_width_list scope span loc bound elem_arg n list_term k
        | Some _ ->
            (* Ledger-built signatories: still unwrap each hash so a
               well-formed list compares, and drop the list kind, the
               element kind, and the width. The null terminator stays,
               so membership still ends. *)
            walk_list scope ~check_kind:false ~checked_elem:false span RBytes
              list_term (fun element recurse ->
                bind_or_test_member scope span loc bound elem_arg RBytes element
                  ~fail:recurse (fun bound' ->
                    let* rest = k bound' in
                    Ok (Builder.if_ span rest (true_term span) recurse)))
        | None ->
            let elem_rep = rep_of_typ scope.env elem_typ in
            walk_list scope span elem_rep list_term (fun element recurse ->
                bind_or_test_member scope ~user_data:user span loc bound elem_arg
                  elem_rep element ~fail:recurse (fun bound' ->
                  let* rest = k bound' in
                  Ok (Builder.if_ span rest (true_term span) recurse))))
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/2` needs a (collection in, element out) signature"
           name)

(* A bounded walk over a Data-encoded map. The map Data converts to a
   real list of pairs first ([unMapData]); [row] sees each decoded
   key/value and the recurse term; the walk is false past the end. *)
let walk_map scope ?(user_data = false) (span : Builder.span) key_rep val_rep map_data
    row =
  let loop = fresh scope "loop" in
  let self = fresh scope "self" in
  let pairs = fresh scope "pairs" in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span pairs ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span pairs ] (fun head ->
              with_prim scope span C.PTailList [ Builder.var span pairs ] (fun tail ->
                  with_prim scope span C.PFstPair [ head ] (fun key_data ->
                      with_prim scope span C.PSndPair [ head ] (fun val_data ->
                          decode_to scope span key_rep key_data (fun key ->
                              decode_to scope span val_rep val_data (fun value ->
                                  row key value
                                    (Builder.app span (C.TVar self) [ tail ])))))))
        in
        Ok (Builder.if_ span is_null (false_term span) nonempty))
  in
  let start converted =
    Ok
      (Builder.let_ span loop
         (fix_app span (lambda self (lambda pairs body)))
         (Builder.app span (Builder.var span loop) [ converted ]))
  in
  let unwrap () = with_prim scope span C.PUnMapData [ map_data ] start in
  (* A map projected from datum or redeemer Data misses on the wrong
     kind. A ledger mint or value map keeps the bare unwrap. *)
  if user_data then expect_data_tag scope span Bool map_data data_tag_map (fun _ -> unwrap ())
  else unwrap ()

(* EP-F1 M3: the `map_member` builtin enumerates key/value pairs,
   testing the positions the caller bound. *)
let lower_map_member scope (span : Builder.span) (loc : Syntax.span) bound
    name args (signature : Locked_core.signature) k =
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
        walk_map scope ~user_data:user span key_rep val_rep map_term
          (fun key_term val_term recurse ->
            bind_or_test_member scope ~user_data:user span loc bound key_arg key_rep
              key_term ~fail:recurse (fun bound1 ->
              bind_or_test_member scope ~user_data:user span loc bound1 val_arg
                val_rep val_term ~fail:recurse (fun bound2 ->
                let* rest = k bound2 in
                Ok (Builder.if_ span rest (true_term span) recurse))))
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/3` needs a (map in, key out, value out) signature"
           name)
(* EP-F1 M3: the `map_lookup` builtin reads the bound key's value off
   a Data map. Map keys are unique, so the first match ends the walk. *)
let lower_map_lookup scope (span : Builder.span) (loc : Syntax.span) bound
    name args (signature : Locked_core.signature) k =
  let* map_term, key_rep, key_term, val_rep, val_arg =
    map_lookup_args scope span loc bound name args signature
  in
  let user =
    match args with map_arg :: _ -> argument_user_data bound map_arg | [] -> false
  in
  walk_map scope ~user_data:user span key_rep val_rep map_term
    (fun key_value val_value recurse ->
      let* then_ =
        out_unify scope ~user_data:user span loc bound val_arg val_rep val_value k
      in
      if_eq scope span key_rep key_value key_term ~then_ ~else_:recurse)

let lower_primitive scope (span : Builder.span) (loc : Syntax.span) bound
    (builtin : Locked_primitive.builtin) name arity args
    (signature : Locked_core.signature) k =
  match builtin with
  | Locked_primitive.List_member when arity = 2 ->
      lower_list_member scope span loc bound name args signature k
  | Locked_primitive.Int_add when arity = 3 ->
      lower_int_add scope span loc bound name args signature C.PAdd k
  | Locked_primitive.Int_sub when arity = 3 ->
      lower_int_add scope span loc bound name args signature C.PSub k
  | Locked_primitive.Current_context when arity = 1 ->
      lower_current_context scope span loc bound name args k
  | Locked_primitive.Data_constr_tag when arity = 2 ->
      lower_data_constr_tag scope span loc bound name args signature k
  | Locked_primitive.Map_member when arity = 3 ->
      lower_map_member scope span loc bound name args signature k
  | Locked_primitive.Bytes_is_empty when arity = 1 ->
      lower_bytes_is_empty scope span loc bound name args k
  | Locked_primitive.Bytes_identity when arity = 2 ->
      lower_bytes_identity scope span loc bound name args signature k
  | Locked_primitive.Sha256 when arity = 2 ->
      lower_sha256_eq scope span loc bound name args signature k
  | Locked_primitive.Redeemer_as_bytes when arity = 2 ->
      lower_redeemer_as_bytes scope span loc bound name args signature k
  | Locked_primitive.Datum_as_bytes when arity = 2 ->
      lower_datum_as_bytes scope span loc bound name args signature k
  | Locked_primitive.Input_authority_spent when arity = 3 ->
      lower_input_authority_spent scope span loc bound name args signature k
  | Locked_primitive.Mints_exactly_one when arity = 2 ->
      lower_mints_exactly_one scope span loc bound name args signature k
  | Locked_primitive.Map_lookup when arity = 3 ->
      lower_map_lookup scope span loc bound name args signature k
  | Locked_primitive.Data_constr_field when arity = 3 ->
      lower_data_constr_field scope span loc bound name args signature k
  | _ ->
      lower_error loc
        (Printf.sprintf "cannot lower: builtin `%s` lowers with its M3 family"
           (Locked_primitive.to_string builtin))
(* Two patterns after the call has substituted into both clauses.
   They agree when the constructor spine is the same and exactly one
   0-arity tag differs. A variable agrees with a variable of the same
   type, whatever its name. A literal agrees only with the same
   literal. A variable does not agree with a literal: that literal is
   one clause's own check, and the other clause's variable is still
   a binding. *)
type shape_diff =
  | Shape_equal
  | Shape_fork of int list
  | Shape_other

let same_binding_type left right =
  match (left, right) with
  | Some left_typ, Some right_typ -> left_typ = right_typ
  | _ -> false

let rec walk_shape left right path =
  match (left, right) with
  | T.P_ignore, T.P_ignore -> Shape_equal
  | T.P_var { typ = left_typ; _ }, T.P_var { typ = right_typ; _ }
    when same_binding_type left_typ right_typ ->
      Shape_equal
  | T.P_int { value = left_value; _ }, T.P_int { value = right_value; _ }
    when Z.equal left_value right_value ->
      Shape_equal
  | T.P_string { value = left_value; _ }, T.P_string { value = right_value; _ }
    when String.equal left_value right_value ->
      Shape_equal
  | T.P_pkh { value = left_value; _ }, T.P_pkh { value = right_value; _ }
    when String.equal left_value right_value ->
      Shape_equal
  | ( T.P_constr { fields = []; type_head; index; _ },
      T.P_constr { fields = []; type_head = right_head; index = right_index; _ } )
    when String.equal type_head right_head && index <> right_index ->
      Shape_fork (List.rev path)
  | ( T.P_constr { ctor; index; type_head; fields; _ },
      T.P_constr
        { ctor = right_ctor; index = right_index; type_head = right_head; fields = right_fields; _ }
    )
    when String.equal ctor right_ctor && index = right_index
         && String.equal type_head right_head
         && List.length fields = List.length right_fields ->
      walk_fields fields right_fields 0 path
  | _ -> Shape_other

and walk_fields left right index path =
  match (left, right) with
  | [], [] -> Shape_equal
  | left_field :: left_rest, right_field :: right_rest -> (
      match walk_shape left_field right_field (index :: path) with
      | Shape_other -> Shape_other
      | Shape_equal -> walk_fields left_rest right_rest (index + 1) path
      | Shape_fork fork ->
          if fields_equal left_rest right_rest then Shape_fork fork else Shape_other)
  | _ -> Shape_other

and fields_equal left right =
  match (left, right) with
  | [], [] -> true
  | left_field :: left_rest, right_field :: right_rest -> (
      match walk_shape left_field right_field [] with
      | Shape_equal -> fields_equal left_rest right_rest
      | _ -> false)
  | _ -> false

let rec pattern_at path pattern =
  match (path, pattern) with
  | [], _ -> Some pattern
  | index :: rest, T.P_constr { fields; _ } -> (
      match List.nth_opt fields index with
      | Some field -> pattern_at rest field
      | None -> None)
  | _ :: _, _ -> None

let zero_index pattern =
  match pattern with
  | T.P_constr { index; fields = []; _ } -> Some index
  | _ -> None

let zero_index_at path pattern =
  match pattern_at path pattern with Some found -> zero_index found | None -> None

let rec collect_vars acc path pattern =
  match pattern with
  | T.P_var { name; _ } -> (List.rev path, name) :: acc
  | T.P_constr { fields; _ } ->
      snd
        (List.fold_left
           (fun (index, acc) field -> (index + 1, collect_vars acc (index :: path) field))
           (0, acc) fields)
  | T.P_ignore | T.P_int _ | T.P_string _ | T.P_atom _ | T.P_pkh _ | T.P_unresolved _ -> acc

let rec edit_shared ~vars ~fork ~closure path pattern =
  match List.assoc_opt path vars with
  | Some name -> (
      match pattern with
      | T.P_var { typ; span; _ } -> T.P_var { name; typ; span }
      | other -> other)
  | None when path = fork -> (
      match pattern with
      | T.P_constr { fields = []; type_head; span; _ } ->
          T.P_var
            { name = closure; typ = Some (Locked_core.LNamed type_head); span }
      | other -> other)
  | None -> (
      match pattern with
      | T.P_constr { ctor; index; type_head; fields; span } ->
          T.P_constr
            { ctor;
              index;
              type_head;
              span;
              fields =
                List.mapi
                  (fun index field ->
                    edit_shared ~vars ~fork ~closure (path @ [ index ]) field)
                  fields;
            }
      | other -> other)

let sole_constructor (clause : T.clause) =
  let rec find seen index = function
    | [] -> seen
    | T.P_constr _ :: rest -> (
        match seen with
        | Some _ -> None
        | None -> find (Some index) (index + 1) rest)
    | (T.P_var _ | T.P_ignore) :: rest -> find seen (index + 1) rest
    | _ :: _ -> None
  in
  find None 0 clause.T.head

(* [Some path] when every pattern agrees with [first] at the same
   single 0-arity fork. [None] when they do not: the caller keeps the
   clause-by-clause lowering. *)
let agreed_fork first others =
  let fork =
    List.fold_left
      (fun found other ->
        match (found, walk_shape first other []) with
        | Some path, Shape_fork fork when path = fork -> Some path
        | None, Shape_fork fork -> Some fork
        | _ -> Some [ -1 ])
      None others
  in
  match fork with Some path when path <> [ -1 ] -> Some path | _ -> None

let shared_fork (clauses : T.clause list) =
  match clauses with
  | [] | [ _ ] -> None
  | first :: rest -> (
      match List.map sole_constructor clauses with
      | Some position :: positions when List.for_all (fun found -> found = Some position) positions
        -> (
          match List.nth_opt first.T.head position with
          | None -> None
          | Some first_pattern ->
              let others =
                List.filter_map
                  (fun (clause : T.clause) -> List.nth_opt clause.T.head position)
                  rest
              in
              if List.length others <> List.length rest then None
              else
                match agreed_fork first_pattern others with
                | Some path -> Some (position, path)
                | None -> None)
      | _ -> None)

let distinct_ints indexes =
  let rec go = function
    | [] -> true
    | index :: rest -> (not (List.mem index rest)) && go rest
  in
  go indexes

let binding_equal left right =
  match (left, right) with
  | Alias left_name, Alias right_name -> String.equal left_name right_name
  | ( Bound { term = left_term; rep = left_rep; user_data = left_user },
      Bound { term = right_term; rep = right_rep; user_data = right_user } ) ->
      left_rep = right_rep && left_term = right_term && left_user = right_user
  | Alias _, Bound _ | Bound _, Alias _ -> false

let bound_equal left right = StringMap.equal binding_equal left right

(* Head unification of a repeated formal, or of an output formal with a
   pattern variable, adds an alias or a binding on that clause's prefix.
   The caller's map has neither. Sharing keeps a prefix only when the
   two maps are the same; any added entry selects the ordinary
   clause-by-clause lowering, which is a verdict and not a refusal. *)
let prefix_adds_binding bound (prefix : inline_prefix) =
  not (bound_equal bound prefix.bound)

(* One constructor unwrap, then a tag test per alternative. A miss is
   the boolean failure, not a second unwrap. The last alternative's
   failure reaches the outer failure, so it inherits terminality; every
   earlier alternative can fall through to the next and is not terminal.
   [fatal] is set only for the closure Bool owned by the validity
   readers: the kind test is a boolean [chooseData] before that unwrap,
   the field list must be empty, and a tag outside the alternatives is
   the script error. Any other fork, including a user sum named closure,
   misses to false. With the ledger-context class off the closure Bool
   is a ledger-built shape (ruling 18): its kind test, its empty-field
   check and the unknown-tag error are dropped; the tag tests stay (they
   select the endpoint clause) and an unknown tag misses to false. *)
let branch_zero_ctor scope (span : Builder.span) scrutinee alts ~fatal =
  let miss = fail_term Bool span in
  let malformed = Builder.error span closure_not_bool in
  (* [owned] is the caller's indicator: the closure Bool owned by the
     validity readers. [fatal] adds the policy: with the ledger-context
     class off the owned closure is a ledger-built shape and its failure
     is an ordinary miss. Only the owned closure drops its empty-field
     check, and only with that class off. *)
  let owned = fatal in
  let fatal = owned && checks_ledger scope in
  let reject = if fatal then malformed else miss in
  let owned_open = owned && not (checks_ledger scope) in
  let after_kind pair =
    with_prim scope span C.PFstPair [ pair ] (fun tag ->
        with_prim scope span C.PSndPair [ pair ] (fun fields ->
                (* Take the field-check continuation names before the tag
                   selection lowers, in [with_prim]'s own order: whether or
                   not the check below is emitted, later fresh names - and
                   checked UPLC bytes - are unchanged. *)
                let check_k = fresh scope "k" in
                let check_r = fresh scope "r" in
                let* body =
                  let rec choose = function
                    | [] -> Ok reject
                    | (index, build) :: rest ->
                        let* no = choose rest in
                        (* The last alternative's failure reaches the
                           outer failure, so it inherits terminality;
                           every earlier one can fall through to the
                           next, so the alternative's own body and the
                           shared continuation keep their kind tests
                           there. *)
                        let terminal_here = rest = [] && !(scope.terminal) in
                        with_terminal scope terminal_here (fun () ->
                            with_prim scope span C.PEq
                              [ tag; Builder.int span index ]
                              (fun ok ->
                                let* yes = build scope () in
                                Ok (Builder.if_ span ok yes no)))
                  in
                  choose alts
                in
                (* The field list must be empty before the tag selects:
                   a tag outside the alternatives, and a field, is the
                   [reject]. The empty-field check is not a fault guard:
                   it stays for ordinary user forks and with the
                   ledger-context class on. Only the owned closure drops
                   it with that class off; its tag tests stay, and an
                   unknown tag still misses. *)
                if owned_open then Ok body
                else
                  Ok
                    (Builder.letcont span check_k [ check_r ]
                       (Builder.if_ span (Builder.var span check_r) body reject)
                       (Builder.prim span C.PNullList [ fields ] check_k))))
  in
  (* The tag tests are clause selection and stay. The kind test is a
     ledger shape check and a fault guard: either class off drops it.
     The fatal kind test drops only at a terminal point, where
     [unConstrData] follows on every path; the empty-field and
     unknown-tag checks are not fault guards. *)
  if fatal then
    (* D2 (user decision 2026-11-05): drop at default/O3 too — the
       terminal gate stays and [unConstrData] follows on every path. *)
    if
      !(scope.terminal)
      && (not (checks_fault scope) || CP.d2_on scope.policy)
    then with_prim scope span C.PUnConstrData [ scrutinee ] after_kind
    else
      with_prim scope span C.PChooseData
        [
          scrutinee;
          Builder.bool span true;
          Builder.bool span false;
          Builder.bool span false;
          Builder.bool span false;
          Builder.bool span false;
          Builder.bool span false;
        ]
        (fun is_constr ->
          let* yes = with_prim scope span C.PUnConstrData [ scrutinee ] after_kind in
          Ok (Builder.if_ span is_constr yes malformed))
  else if checks_ledger scope then
    expect_data_tag scope ~fault:true span Bool scrutinee data_tag_constr after_kind
  else with_prim scope span C.PUnConstrData [ scrutinee ] after_kind

(* Lane 94 r18 (ADDENDUM 11): the caller-sensitive late-grouped check
   runs here, where the goals after the aggregate/negation are in
   scope ([lower_goal] sees one goal at a time). *)
let grouping_check bound goal rest : (unit, error) result =
  match goal with
  | T.G_not { inner; var_spans; _ } ->
      check_grouping_bound bound ~kind:`Not ~inner ~var_spans ~rest
  | T.G_aggregate { aggregate; inner; var_spans; _ } -> (
      match aggregate with
      | "sum" -> check_grouping_bound bound ~kind:`Sum ~inner ~var_spans ~rest
      | "count" -> check_grouping_bound bound ~kind:`Count ~inner ~var_spans ~rest
      | _ -> Ok ())
  | _ -> Ok ()

let rec lower_goals scope (goals : T.goal list) bound k =
  match goals with
  | [] -> k bound
  | goal :: rest ->
      let* () = grouping_check bound goal rest in
      (* Lane 94 r20 (review r18 B1): the call-site half of the
         late-binding check runs here, where the goals after the call
         are in scope. *)
      let* () = check_call_order scope bound goal rest in
      lower_goal scope goal bound (fun bound' -> lower_goals scope rest bound' k)

and lower_goal scope (goal : T.goal) bound k =
  match goal with
  | T.G_compare { left; op; right; span } ->
      lower_compare scope (loc_of_span span) span bound left op right k
  | T.G_equal { left; right; span } ->
      lower_equal scope (loc_of_span span) span bound left right k
  | T.G_not { inner; span; _ } ->
      Locked_fold.lower_negation scope
        ~mode:Bool (loc_of_span span) span bound ~inner k
  | T.G_aggregate { aggregate = "sum"; inner; value; result; span; _ } ->
      Locked_fold.lower_sum scope
        (loc_of_span span) span bound ~inner ~value ~result k
  | T.G_aggregate { aggregate = "count"; inner; result; span; _ } ->
      Locked_fold.lower_count scope
        (loc_of_span span) span bound ~inner ~result k
  | T.G_aggregate { aggregate; span; _ } ->
      lower_error span
        (Printf.sprintf "cannot lower: unknown aggregate `%s`" aggregate)
  | T.G_call { name; arity; args; kind; span } -> (
      let loc = loc_of_span span in
      match kind with
      | T.K_imported signature ->
          lower_imported scope loc span bound name arity args signature k
      | T.K_param value_type -> (
          (* R4-P1 (CLG-28, lane 91 r9): the deployment value rides the
             program's leading binder of the same name. *)
          match List.find_opt (fun declared -> String.equal declared name) scope.params with
          | None ->
              lower_error span
                (Printf.sprintf
                   "cannot lower: deployment fact `%s` is not a declared program parameter"
                   name)
          | Some binder ->
              lower_param_call scope loc span bound name binder value_type args k)
      | T.K_declared _ | T.K_defined -> inline_call scope loc span bound name arity args k)

and lower_imported scope (span : Builder.span) (loc : Syntax.span) bound name arity
    args signature k =
  (* EP-F1 M3: an imported goal inlines the library's clauses when the
     relation has them, lowers a declared primitive, and otherwise falls
     back to the per-family arms below while the families move over. *)
  match List.assoc_opt (name, arity) scope.libraries with
  | Some clauses ->
      inline_clauses scope
        ~owned_reader:(owned_endpoint_reader name)
        span loc bound clauses args k
  | None -> (
      (* G7 (lane 91): program-level `:- primitive` wirings lower
         through their builtin. The check phase validated the builtin
         name and arity, so a missing builtin here is unreachable;
         refuse loudly anyway. *)
      match List.assoc_opt (name, arity) scope.user_primitives with
      | Some builtin -> (
          match Locked_primitive.of_string builtin with
          | Some primitive ->
              lower_primitive scope span loc bound primitive name arity args signature k
          | None ->
              lower_error loc
                (Printf.sprintf "cannot lower: unknown user builtin `%s`" builtin))
      | None -> (
          match Locked_schema.find_primitive scope.env name with
          | Some builtin -> lower_primitive scope span loc bound builtin name arity args signature k
          | None ->
              lower_error loc
                (Printf.sprintf "cannot lower: goal `%s/%d` lowers with its M3 family"
                   name arity)))

(* Inline a helper call: freshen the clause, unify the head with the
   actuals, lower the body, and disjoin over the helper's clauses.
   A helper with no clauses has no solutions (false). *)
and inline_call scope (span : Builder.span) (loc : Syntax.span) bound name arity
    actuals k =
  match List.assoc_opt (name, arity) scope.helpers with
  | None -> Ok (false_term span)
  | Some [] -> Ok (false_term span)
  | Some clauses -> inline_clauses scope span loc bound clauses actuals k

(* Share one checked decomposition when, after this call's
   substitution, every rewritten pattern has the same constructor
   spine and the patterns differ by one 0-arity tag. Common literals
   stay in that spine. Each clause keeps its own variable names (a
   repeated name is that clause's equality), prefix tests, body, and
   suffix, and the clauses run in source order. The original heads
   are only a candidate: the decision is [agreed_fork] on the
   rewritten patterns. A prefix that carries a head-unification alias
   or binding is not shared. Anything else, including a literal the
   others do not share or a variable the first pattern no longer has,
   returns [None] so the clause-by-clause lowering runs. Disagreement
   is not a compile refusal. *)
and share_record_alternatives scope ?(owned_reader = false) (span : Builder.span)
    (loc : Syntax.span) bound (clauses : T.clause list) actuals k =
  match shared_fork clauses with
  | None -> None
  | Some (_position, _) -> (
      let prefixes_result =
        List.fold_left
          (fun result clause ->
            let* collected = result in
            let* prefix = inline_prefix scope span loc bound clause actuals in
            Ok (prefix :: collected))
          (Ok []) clauses
      in
      match prefixes_result with
      | Error error -> Some (Error error)
      | Ok reversed -> (
          let prefixes = List.rev reversed in
          if List.exists (prefix_adds_binding bound) prefixes then None
          else
          let rewritten =
            List.filter_map
              (fun (prefix : inline_prefix) ->
                match prefix.patterns with
                | [ (formal, scrutinee, user) ] ->
                    Some
                      (rewrite_pattern prefix.rename formal, scrutinee, user, prefix)
                | _ -> None)
              prefixes
          in
          match rewritten with
          | (first_pattern, scrutinee, _, _) :: _
            when List.length rewritten = List.length clauses
                 && List.for_all
                      (fun (_, other, _, _) ->
                        match (term_var scrutinee, term_var other) with
                        | Some left, Some right -> String.equal left right
                        | _ -> false)
                      rewritten -> (
              let patterns = List.map (fun (pattern, _, _, _) -> pattern) rewritten in
              let user_data = List.exists (fun (_, _, user, _) -> user) rewritten in
              (* The fork and the field checks come from the substituted
                 patterns. The first clause's literals are common only
                 when [agreed_fork] says every clause has them. *)
              match agreed_fork first_pattern (List.tl patterns) with
              | None -> None
              | Some fork ->
              let indexes = List.filter_map (zero_index_at fork) patterns in
              let var_sites = List.rev (collect_vars [] [] first_pattern) in
              let shared_vars =
                List.map (fun (path, _) -> (path, fresh_src scope "shared")) var_sites
              in
              let clause_vars =
                List.map
                  (fun pattern ->
                    List.filter_map
                      (fun (path, _) ->
                        match pattern_at path pattern with
                        | Some (T.P_var { name; _ }) -> Some name
                        | _ -> None)
                      var_sites)
                  patterns
              in
              if
                List.length indexes <> List.length clauses
                || (not (distinct_ints indexes))
                || List.exists
                     (fun names -> List.length names <> List.length var_sites)
                     clause_vars
              then None
              else
                let closure_fork =
                  owned_reader
                  &&
                  match pattern_at fork first_pattern with
                  | Some pattern -> library_validity_closure scope pattern
                  | None -> false
                in
                let closure_name = fresh_src scope "closure" in
                let shared_pattern =
                  edit_shared ~vars:shared_vars ~fork ~closure:closure_name [] first_pattern
                in
                Some
                  (lower_pattern scope ~owned_reader ~user_data shared_pattern
                     ~scrutinee bound
                     (fun bound' ->
                       match resolve_binding bound' closure_name with
                       | None ->
                           lower_error loc
                             "cannot lower: the shared closure field was not bound"
                       | Some (_, closure_term) ->
                           let alts =
                             List.map2
                               (fun index (names, clause_prefix) ->
                                 (* The alias is a let, so it stays inside
                                    [unify_var]'s continuation. Returning the
                                    bound map here would not type-check, and
                                    would not put the clause name in scope.
                                    [scope] is the alternative's own: the
                                    branch passes each alternative its
                                    terminality. *)
                                 let build scope () =
                                   let rec alias bound_i pairs =
                                     match pairs with
                                     | [] ->
                                         let k' bound'' =
                                           apply_suffix scope span loc Bool clause_prefix.suffix k
                                             bound''
                                         in
                                         let* body =
                                           lower_goals scope clause_prefix.renamed bound_i k'
                                         in
                                         wrap_prefix scope span Bool clause_prefix.prefix body
                                     | (_path, shared, clause_name) :: rest ->
                                         if String.equal shared clause_name then alias bound_i rest
                                         else
                                           match resolve_binding bound_i shared with
                                           | None ->
                                               lower_error loc
                                                 (Printf.sprintf
                                                    "cannot lower: shared field `%s` is not bound"
                                                    shared)
                                           | Some (rep, term) ->
                                               unify_var scope ~mode:Bool span loc bound_i
                                                 clause_name rep term (fun bound_i ->
                                                   alias bound_i rest)
                                   in
                                   (* Field bindings from the shared decode
                                      overlay this clause's prefix map, so a
                                      head-unification entry on that map stays
                                      in the branch, the body, and the
                                      continuation. *)
                                   let branch_bound =
                                     StringMap.fold StringMap.add bound' clause_prefix.bound
                                   in
                                   alias branch_bound
                                     (List.map2
                                        (fun (path, shared) name -> (path, shared, name))
                                        shared_vars names)
                                 in
                                 (index, build))
                               indexes
                               (List.map2
                                  (fun names clause_prefix -> (names, clause_prefix))
                                  clause_vars prefixes)
                           in
                           branch_zero_ctor scope span closure_term alts ~fatal:closure_fork)))
          | _ -> None))

and inline_clauses scope ?(owned_reader = false) (span : Builder.span)
    (loc : Syntax.span) bound (clauses : T.clause list) actuals k =
  match
    share_record_alternatives scope ~owned_reader span loc bound clauses actuals k
  with
  | Some lowered -> lowered
  | None ->
  (* The fold below tries the last disjunct first, so the first clause is
     tried last: only it inherits terminality. A nonfinal disjunct runs
     with terminality off, and so does the shared continuation it is
     lowered with: the subsequent goals' failure can still select
     another solution of this helper. Clause order is unchanged. *)
  let* disjuncts =
    List.fold_left
      (fun result (idx, clause) ->
        let* collected = result in
        let terminal_here = idx = 0 && !(scope.terminal) in
        let* disjunct =
          with_terminal scope terminal_here (fun () ->
              inline_clause scope ~owned_reader span loc bound clause actuals k)
        in
        Ok (disjunct :: collected))
      (Ok []) (List.mapi (fun idx clause -> (idx, clause)) clauses)
  in
  (* A single-disjunct inline is already a Bool (clause bodies end in
     the caller's Bool continuation, true on success, false on miss),
     so the [if D True False] shell is an identity coercion the backend
     cannot see through (its condition is a whole-chain application of
     unknown static type): return it directly. The same holds for the
     innermost shell of a multi-disjunct chain. Trial order is
     unchanged: the last clause is still tried first. *)
  match List.rev disjuncts with
  | [] -> Ok (false_term span)
  | first :: rest ->
      Ok
        (List.fold_left
           (fun otherwise disjunct ->
             Builder.if_ span disjunct (true_term span) otherwise)
           first rest)

and inline_clause scope ?(owned_reader = false) (span : Builder.span)
    (loc : Syntax.span) bound (clause : T.clause) actuals k =
  let* prefix = inline_prefix scope span loc bound clause actuals in
  let k' bound' = apply_suffix scope span loc Bool prefix.suffix k bound' in
  (* Destructure the pattern formals outside-in; the body runs with
     every pattern variable bound. *)
  let rec wrap bound = function
    | [] -> lower_goals scope prefix.renamed bound k'
    | (formal, scrutinee, user) :: rest ->
        lower_pattern scope ~owned_reader ~user_data:user
          (rewrite_pattern prefix.rename formal) ~scrutinee bound
          (fun bound' -> wrap bound' rest)
  in
  let* body = wrap prefix.bound prefix.patterns in
  wrap_prefix scope span Bool prefix.prefix body

(* {1 Assembly} *)

(* Lower one entry clause to a boolean term over the context. *)
let lower_entry_clause scope ?(head_tx_check = false) (clause : T.clause) =
  let span = loc_of_span clause.T.span in
  match clause.T.head with
  | [ pattern ] ->
      lower_pattern scope ~head_tx_check ~head_si_check:true pattern
        ~scrutinee:(Builder.var span context_var)
        StringMap.empty (fun bound -> lower_goals scope clause.T.body bound (fun _ ->
            Ok (true_term span)))
  | _ -> lower_error clause.T.span "cannot lower: the entry takes one argument"

let backend_purpose (program : T.program) =
  let purposes =
    List.filter_map (fun (clause : T.clause) -> clause.T.purpose) program.T.entry_clauses
  in
  match purposes with
  | [] -> None
  | first :: rest
    when List.for_all
           (fun purpose -> Locked_schema.purpose_equal purpose first)
           rest -> (
      match first with
      | Locked_schema.Purpose_named "minting_script" ->
          Some Cabol_kernel.Script_context.Minting
      | Locked_schema.Purpose_named "spending_script" ->
          Some Cabol_kernel.Script_context.Spending
      | Locked_schema.Purpose_named "rewarding_script" ->
          Some Cabol_kernel.Script_context.Rewarding
      | Locked_schema.Purpose_named "certifying_script" ->
          Some Cabol_kernel.Script_context.Certifying
      | Locked_schema.Purpose_named "voting_script" ->
          Some Cabol_kernel.Script_context.Voting
      | Locked_schema.Purpose_named "proposing_script" ->
          Some Cabol_kernel.Script_context.Proposing
      | Locked_schema.Purpose_named _ | Locked_schema.Purpose_none | Locked_schema.Purpose_any ->
          None)
  | _ -> None

(* Lane 71 (DEBT-TXINFO-GATE-DUPLICATE-WALK recipe (b)): skip the gate's
   TxInfo envelope walk when every entry clause already proves it.
   An entry clause qualifies when its head is [script_context] with the
   transaction in field 0 and every accepting path through the clause
   decodes that same value through the gate's named-check readers under
   the effective policy:
   - the head binds field 0 to a plain variable (or matches the full
     [tx_info] envelope inline, which dominates the body), and
   - the body has a goal that fully decodes the variable (see the
     allow-list below), with no disqualifying goal in the clause.
   ALLOW-LIST (conservative by default: anything not listed here keeps
   the walk). A goal counts as a decode only if it runs in Decode (Bool)
   mode on every path to acceptance, which holds exactly for a
   top-level [G_call] conjunct: clause bodies lower in Bool mode, where
   a tag/arity/kind mismatch rejects (fail_term Bool is false), while
   goals under [G_not]/[G_aggregate] lower in Count/Fold mode
   (locked_fold.ml [lower_negation]/[lower_count]), where a malformed
   TxInfo is a skipped row or a raw-prim fault, not a reject. Hence:
   - DECODE: only a top-level [G_call] passing the tracked variable at
     a position whose callee decodes it in EVERY clause (a single
     non-decoding alternative keeps the walk), transitively through
     helpers and library clauses down to a [tx_info] head with tag 0
     and exactly 16 fields. Negated goals never count as decodes:
     [not(G)] succeeds exactly when [G] has no solutions, so a decode
     under negation turns a malformed TxInfo into success.
   - DISQUALIFY (checked on EVERY clause on the decode path, entry and
     callee alike): any [G_not], [G_aggregate] (count/sum/findall),
     [G_compare], or [G_equal] goal mentioning the tracked variable
     anywhere inside it (entry or any callee clause, transitively).
     Under negation or aggregation the variable is consumed in
     Count/Fold mode, and a comparison or equality constrains without
     proving the envelope; a Count-mode fault before the Bool decode
     would also move an -O0/-O1 named check to an evaluator fault (D2).
   - SIBLING CALLS (lane 71r3, review r2 B3): EVERY top-level [G_call]
     goal of the clause that passes the tracked variable at ANY argument
     position must decode that position recursively (every callee clause
     disqualification-free and decoding, in every alternative); a call
     that fails disqualifies the clause. A plain call never disqualifies
     on its own, but it still consumes the value: a sibling (or nested)
     call that negates or counts lowers in Count/Fold mode before the
     Bool decode runs, and the same actual passed twice binds two
     callee formals to one value, so each position is tracked under its
     own callee name. Matching is by variable name at each clause
     boundary (the call-site actual to the callee head variable).
     Comparisons are [>=]/[>]/[<=] only and aggregates bind a numeric
     result; the one equality goal ([G_equal]) disqualifies on any
     mention, so an equality-introduced second name for the tracked
     value keeps the walk and exact-name matching still covers every
     intra-body channel, including aggregate value/result binders and
     negation interiors at any depth; across the call boundary aliasing
     IS expressible (one actual at two positions), and the per-position
     rule above covers it. A callee with no clauses fails the decode
     check: the walk stays whenever unsure.
   - Every other goal form keeps the walk. The matches below are
     exhaustive over [T.goal], so a future goal constructor fails to
     compile here until its author places it on one side.
   The outer constructor must be [script_context]: the bound value is
   field 0 of the context only on paths where the head match succeeds,
   and only a [script_context] head accepts a ledger-shaped context.
   A mixed [Tx]/[_] program keeps the walk: one non-qualifying clause
   is enough to decline. The policy gate mirrors the reader's strength:
   the gate's TxInfo walk is active exactly when ledger-context and
   txinfo-arity are on, and the readers name the constr kind on every
   path exactly then (fault-guards off at -O1/-O2 on a non-terminal
   clause drops the reader's kind test while the gate keeps its own,
   so that combination keeps the walk; D2-off with kinds off drops the
   gate's kind test too, so the skip stays sound). *)
let txinfo_skip_tag = Cabol_common.Purpose_payload.txinfo_tag
let txinfo_skip_arity = Cabol_common.Purpose_payload.txinfo_arity

let txinfo_skip_full_pattern = function
  | T.P_constr { ctor; index; fields; _ } ->
      String.equal ctor "tx_info" && index = txinfo_skip_tag
      && List.length fields = txinfo_skip_arity
  | _ -> false

let txinfo_skip_plain_var name =
  (not (String.equal name "_"))
  && (String.length name = 0 || name.[0] <> '_')

let txinfo_skip_call_arg_vars arg acc =
  match arg with T.A_var name -> name :: acc | _ -> acc

let rec txinfo_skip_goal_vars (goal : T.goal) acc =
  match goal with
  | T.G_call { args; _ } ->
      List.fold_left
        (fun acc arg -> txinfo_skip_call_arg_vars arg acc)
        acc args
  | T.G_compare { left; right; _ } ->
      txinfo_skip_call_arg_vars left (txinfo_skip_call_arg_vars right acc)
  | T.G_equal { left; right; _ } ->
      txinfo_skip_call_arg_vars left (txinfo_skip_call_arg_vars right acc)
  | T.G_aggregate { inner; value; result; _ } ->
      let acc = txinfo_skip_goal_vars inner acc in
      let acc =
        match value with
        | Some arg -> txinfo_skip_call_arg_vars arg acc
        | None -> acc
      in
      result :: acc
  | T.G_not { inner; _ } -> txinfo_skip_goal_vars inner acc

(* A [G_not], [G_aggregate], or [G_compare] goal mentioning the tracked
   variable anywhere inside it disqualifies the clause: the variable is
   consumed in Count/Fold mode (a malformed TxInfo is a skipped row or
   a fault, not a reject) or constrained without proving the envelope.
   Plain [G_call] goals never disqualify on their own (they are checked
   by [txinfo_skip_calls_decode] below instead). *)
let txinfo_skip_goal_disqualifies var (goal : T.goal) =
  match goal with
  | T.G_call _ -> false
  | T.G_not _ | T.G_aggregate _ | T.G_compare _ | T.G_equal _ ->
      List.mem var (txinfo_skip_goal_vars goal [])

(* The argument positions at which one clause-body goal passes the
   tracked variable to a plain call. Only top-level [G_call] conjuncts
   appear here; a call nested under [G_not] or [G_aggregate] already
   disqualifies the clause through [txinfo_skip_goal_disqualifies]. *)
let txinfo_skip_call_tracked_positions var (goal : T.goal) =
  match goal with
  | T.G_call { name; arity; args; _ } ->
      List.filter_map
        (fun (index, arg) ->
          match arg with
          | T.A_var actual when String.equal actual var ->
              Some ((name, arity), index)
          | _ -> None)
        (List.mapi (fun index arg -> (index, arg)) args)
  | T.G_not _ | T.G_compare _ | T.G_equal _ | T.G_aggregate _ -> []

let txinfo_skip_callee_clauses (program : T.program) name arity =
  let from groups =
    List.concat
      (List.filter_map
         (fun ((group_name, group_arity), clauses) ->
           if String.equal group_name name && group_arity = arity then
             Some clauses
           else None)
         groups)
  in
  from program.T.helpers @ from program.T.libraries

let rec txinfo_skip_goal_decodes memo (program : T.program) var
    (goal : T.goal) seen =
  match goal with
  | T.G_call { name; arity; args; _ } ->
      List.exists
        (fun (index, arg) ->
          match arg with
          | T.A_var actual when String.equal actual var ->
              txinfo_skip_relation_decodes memo program (name, arity) index
                seen
          | _ -> false)
        (List.mapi (fun index arg -> (index, arg)) args)
  (* Negated goals never count as decodes: [not(G)] succeeds exactly
     when [G] has no solutions, so a decode under negation accepts a
     malformed TxInfo instead of rejecting it. *)
  | T.G_not _ | T.G_compare _ | T.G_equal _ | T.G_aggregate _ -> false

and txinfo_skip_calls_decode memo (program : T.program) var
    (body : T.goal list) seen =
  (* Lane 71r3 (review r2 B3): EVERY plain call in the clause that passes
     the tracked variable at any argument position must decode that
     position recursively. A sibling call that consumes the transaction
     under [not]/[count] lowers in Count/Fold mode before the Bool
     decode runs, moving an -O0/-O1 named check to an evaluator fault;
     the same actual passed twice is tracked under both callee names
     because every position is required. A callee with no clauses fails
     [txinfo_skip_relation_decodes]: the walk stays whenever unsure. *)
  List.for_all
    (fun ((callee_name, callee_arity), index) ->
      txinfo_skip_relation_decodes memo program (callee_name, callee_arity)
        index seen)
    (List.concat_map (txinfo_skip_call_tracked_positions var) body)

and txinfo_skip_relation_decodes memo (program : T.program)
    (name, arity) position seen =
  let key = ((name, arity), position) in
  if List.mem key seen then false
  else
    match Hashtbl.find_opt memo key with
    | Some decision -> decision
    | None -> (
        match txinfo_skip_callee_clauses program name arity with
        | [] ->
            Hashtbl.add memo key false;
            false
        | clauses ->
            let decision =
              List.for_all
                (fun (clause : T.clause) ->
                  match List.nth_opt clause.T.head position with
                  | Some pattern when txinfo_skip_full_pattern pattern -> true
                  | Some (T.P_var { name = head_var; _ }) ->
                      (* The disqualification rule holds for callee
                         clauses exactly as for the entry clause: any
                         goal of the clause that consumes the head
                         variable in Count/Fold mode (or constrains it
                         without decoding) means this clause does not
                         prove the envelope on every path. The sibling
                         rule holds too: every plain call passing the
                         head variable must decode its position. *)
                      (not
                         (List.exists
                            (txinfo_skip_goal_disqualifies head_var)
                            clause.T.body))
                      && List.exists
                           (fun goal ->
                             txinfo_skip_goal_decodes memo program head_var
                               goal (key :: seen))
                           clause.T.body
                      && txinfo_skip_calls_decode memo program head_var
                           clause.T.body (key :: seen)
                  | _ -> false)
                clauses
            in
            Hashtbl.add memo key decision;
            decision)

let txinfo_skip_entry_clause memo (program : T.program) (clause : T.clause) =
  match clause.T.head with
  | [ T.P_constr { ctor; index; fields = first :: _; _ } ]
    when String.equal ctor "script_context"
         && index = Cabol_common.Purpose_payload.script_context_tag -> (
      match first with
      | pattern when txinfo_skip_full_pattern pattern -> true
      | T.P_var { name; _ } when txinfo_skip_plain_var name ->
          (not
             (List.exists
                (txinfo_skip_goal_disqualifies name)
                clause.T.body))
          && List.exists
               (fun goal -> txinfo_skip_goal_decodes memo program name goal [])
               clause.T.body
          && txinfo_skip_calls_decode memo program name clause.T.body []
      | _ -> false)
  | _ -> false

(* [true] exactly when the gate's TxInfo walk is both active and
   redundant: the policy proves the envelope in the gate, and every
   entry clause proves it again through the named-check readers. With
   no entry clauses there is no gate at all, so the flag stays off. *)
let txinfo_envelope_skip (program : T.program) policy =
  let policy_proves =
    policy.CP.ledger_context && policy.CP.txinfo_arity
    && (policy.CP.fault_guards || CP.d2_on policy || not policy.CP.field_kinds)
  in
  match program.T.entry_clauses with
  | [] -> false
  | entry_clauses ->
      policy_proves
      &&
      let memo = Hashtbl.create 32 in
      List.for_all (txinfo_skip_entry_clause memo program) entry_clauses

(* The product compile sets this after it has warned, so lowering does
   not warn a second time. Library compiles leave it unset and warn
   here from the source directives. *)
let offered_policy : Cabol_common.Check_policy.t option ref = ref None

let with_policy policy f =
  let previous = !offered_policy in
  offered_policy := Some policy;
  Fun.protect ~finally:(fun () -> offered_policy := previous) f

let policy_of_program ~filename (program : T.program) =
  let source = Locked_surface.unchecked_directives ~filename program in
  Cabol_common.Check_policy.merge
    ~cli:Cabol_common.Check_policy.empty_cli ~source

let compile_program ~policy ~filename (program : T.program) =
  match program.T.missing_imports with
  | (name, span) :: _ ->
      Error
        { code = "CLOG-E3102";
          span;
          message =
            Printf.sprintf
              "cannot compile: import `%s` resolves to no file (`check` accepts it by inference, but `compile` needs its declarations)"
              name;
        }
  | [] -> (
      let* schema_env =
        match
          Locked_schema.load_env ~importing_file:filename program.T.imports
        with
        | Ok env -> Ok env
        | Error error ->
            Error
              { code = error.Locked_schema.code;
                span = error.Locked_schema.span;
                message = error.Locked_schema.message;
              }
      in
      let scope =
        { counter = ref 0;
          env = schema_env;
          helpers = program.T.helpers;
          libraries = program.T.libraries;
          sens =
            Locked_lower_common.compute_sensitivity program.T.helpers
              program.T.libraries;
          params = List.map fst program.T.params;
          user_primitives = program.T.user_primitives;
          filename;
          src_names = Hashtbl.create 16;
          decoded = Hashtbl.create 16;
          si_proven = Hashtbl.create 8;
          policy;
          terminal = ref false;
        }
      in
      (* Lane 77r6 (review r5 B1): the purpose gate (emitted below when
         every entry clause agrees on a named purpose) unwraps the
         entry parameter's ScriptInfo on every path before dispatch,
         rejecting a non-Constr there under every policy. Mark only
         that value — the entry parameter [context_var] — as proven;
         [unify_var] propagates the mark to the aliases the lowering
         establishes for that same value (whole-value entry variables,
         [context/1] results). Any other context value (datum-derived,
         or a [context/1] result that is not such an alias) starts
         unmarked and keeps its own check at its first match. *)
      (match backend_purpose program with
      | Some _ -> Hashtbl.add scope.si_proven context_var ()
      | None -> ());
      (* The assembly below tries the entries in source order: the fold
         above conses, so [clauses] is reverse source order, and folding
         that list nests the source-first clause outermost. The last entry
         clause is tried last: only its failure is the script reject, and
         only it lowers terminally. Earlier entries and their
         continuations stay recoverable, so a miss can still select a
         later entry. *)
      let entry_count = List.length program.T.entry_clauses in
      (* Lane 77r3 (user decision 2026-11-12; ruling 18): one skip-analysis
         memo for the whole program, shared by every entry clause exactly
         as [txinfo_envelope_skip] shares it. *)
      let tx_memo = Hashtbl.create 32 in
      let* clauses =
        List.fold_left
          (fun result (idx, clause) ->
            let* collected = result in
            (* An R2 (variable-head) [script_context] clause whose body
               never decodes the transaction proves the TxInfo envelope in
               the head itself (see [lower_tx] in locked_lower_common.ml).
               The flag is false exactly when the lane-71 skip analysis
               proves a body read decodes the transaction (then the
               body's own walk proves it and the two never double-walk),
               when the head already matches the envelope inline, and on
               every non-R2 clause: named heads in single-purpose programs
               keep the gate, and R1 ([main(_)]) has no context to check. *)
            let head_tx_check =
              match clause.T.head, clause.T.purpose with
              | [ T.P_constr { ctor; _ } ], Some Locked_schema.Purpose_any
                when String.equal ctor "script_context" ->
                  not (txinfo_skip_entry_clause tx_memo program clause)
              | _ -> false
            in
            let* lowered =
              with_terminal scope (idx = entry_count - 1) (fun () ->
                  lower_entry_clause scope ~head_tx_check clause)
            in
            Ok (lowered :: collected))
          (Ok [])
          (List.mapi (fun idx clause -> (idx, clause)) program.T.entry_clauses)
      in
      let span = Builder.synthetic_span ~filename () in
      (* [clauses] is reverse source order (the fold above conses).
         fold_left nests each new clause around the accumulator, so the
         last element is the outer test. Folding this reversed list tries
         the source-order first clause first. A later accepting clause
         must not hide a script error raised by an earlier clause. *)
      let body =
        List.fold_left
          (fun otherwise clause_term ->
            Builder.if_ span clause_term
              (Builder.halt span (Builder.value span C.VUnit))
              otherwise)
          (Builder.error span "rejected")
          clauses
      in
      (* Lane 61: when every entry clause agrees on a named purpose, prove
         the ScriptInfo payload shape the clauses may leave unread before
         dispatch runs. The policy-aware gate checks first-level Data
         kinds, TxOutRef / Credential / Maybe envelopes, TxCert / Voter /
         GovernanceAction tag bounds and the full ProposalProcedure shape;
         with ledger-context off only the purpose tag is checked, matching
         the family. Lane 67 (ruling 18): the gate also proves the TxInfo
         envelope (tag 0, exactly 16 Conway fields), which the locked
         unused routes left unchecked; TxInfo field contents stay readers'
         business. Datum contents inside Just stay readers' business, as
         do per-variant arities (the envelope-only law). Lane 71
         (DEBT-TXINFO-GATE-DUPLICATE-WALK recipe (b)): when every entry
         clause already decodes the full envelope through the gate's
         named-check readers under the effective policy, the gate walk is
         redundant and skipped. *)
      let skip_txinfo_envelope = txinfo_envelope_skip program scope.policy in
      let body =
        match backend_purpose program with
        | Some purpose ->
            Purpose_shape_gate.gate_term ~skip_txinfo_envelope
              ~policy:scope.policy ~purpose ~context_var
              ~reject:
                (Printf.sprintf
                   "%s: malformed ScriptContext or ScriptInfo"
                   program.T.module_name)
              ~body ~sp:span ()
        | None -> body
      in
      (* R4-P1 (CLG-28, lane 91 r9): deployment parameters are the
         leading binders, ahead of the script-context entry parameter —
         the family's parameter-application seam (binder-order law: the
         names equal the `:- param` declarations, in order). *)
      let entry_params = List.map fst program.T.params @ [ context_var ] in
      Ok (Builder.program ~name:program.T.module_name ~params:entry_params ~body ()))

(** Lane 48 (G3): when the module declares no entry clauses the
    product is the fail-closed always-reject stub. The message names the
    entry rule and states the consequence; it is printed once per
    compile and recorded on the compiled product for the map/blueprint. *)
let fail_closed_stub_message ~entry_name ~entry_arity =
  Printf.sprintf
    "CLG-17(b) fail-closed: validator %s/%d has no entry clauses; the script rejects every transaction"
    entry_name entry_arity

type compiled = {
  program : C.program;
  outcome : Backend.Compile.compile_outcome;
  policy : Cabol_common.Check_policy.t;
  fail_closed_stub : string option;
  (* ADDENDUM 13(6) (lane 94 r23): [Some] the first entry clause span when
     the compiled artifact accepts every transaction (R1); B5 (lane 94
     r27) extends the verdict per entry clause and to purpose-agnostic
     (R2) unconditional-accept scripts. The callers print the located
     [R1_warning] warning. [None] otherwise — including reject-all
     programs and programs that inspect their context. *)
  r1_warning : Syntax.span option;
}

(* B5 (lane 94 r27, review r25 B5 + controller ruling under ADDENDUM 15):
   per-entry-clause accept-everything.

   The whole-artifact classifier in [R1_warning] misses two shapes whose
   artifacts still accept every well-formed transaction:
   - a multi-clause entry with an unconditional clause ([go(_).] beside
     a purpose-gated clause): the gated clause keeps the context binder
     live, so the whole-term check fails at -O0/-O1 (and at every level
     when the unconditional clause comes second);
   - a purpose-agnostic (R2) clause whose head only destructures the
     script context ([go(script_context(_, _, _)).] and named variants)
     with a context-free body: the destructure itself mentions the
     binder, so the whole-term check fails at every level.

   Both are decided per clause, on the artifact, never on syntax: a
   clause qualifies only when its head constrains nothing beyond
   well-formedness ([_], a variable dead in the body, or the bare
   [script_context] destructure over such fields — never a purpose
   gate, datum shape, literal, or purpose-named clause). The module is
   then recompiled with that single clause under an erased head, at the
   same -O level and params. The erased program accepts a superset of
   what the clause accepts, so when the erased artifact accepts
   everything (the existing whole-term verdict), the clause — and
   hence the entry — accepts every well-formed transaction. A probe
   that fails to lower stays silent. Probes run only when the
   whole-term verdict is false and only for qualifying clauses. *)
let rec pattern_binds bound (pattern : T.pattern) : string list =
  match pattern with
  | T.P_ignore -> bound
  | T.P_var { name; _ } -> name :: bound
  | T.P_constr { fields; _ } -> List.fold_left pattern_binds bound fields
  | T.P_int _ | T.P_string _ | T.P_atom _ | T.P_pkh _ | T.P_unresolved _ ->
      bound

let rec head_unconstrained (pattern : T.pattern) : bool =
  match pattern with
  | T.P_ignore | T.P_var _ -> true
  | T.P_constr { ctor; fields; _ } ->
      String.equal ctor "script_context"
      && List.for_all head_unconstrained fields
  | T.P_int _ | T.P_string _ | T.P_atom _ | T.P_pkh _ | T.P_unresolved _ ->
      false

let rec goal_vars bound (goal : T.goal) : string list =
  match goal with
  | T.G_call { args; _ } -> List.fold_left arg_vars bound args
  | T.G_compare { left; right; _ } | T.G_equal { left; right; _ } ->
      arg_vars (arg_vars bound left) right
  | T.G_aggregate { inner; value; result; var_spans; _ } ->
      let bound = result :: bound in
      let bound =
        List.fold_left
          (fun names (span : T.var_span) -> span.current :: names)
          bound var_spans
      in
      let bound =
        match value with None -> bound | Some actual -> arg_vars bound actual
      in
      goal_vars bound inner
  | T.G_not { inner; var_spans; _ } ->
      let bound =
        List.fold_left
          (fun names (span : T.var_span) -> span.current :: names)
          bound var_spans
      in
      goal_vars bound inner

and arg_vars bound (actual : T.call_arg) : string list =
  match actual with T.A_var name -> name :: bound | _ -> bound

let lower_to_outcome ?requested_optimization ?output_file ~script_params
    ~filename
    ~(policy : Cabol_common.Check_policy.t)
    ~(source_content : string option) (typed : T.program) =
  let open Backend in
  let* program = compile_program ~policy ~filename typed in
  let config =
    { (Backend_config.default ()) with
      language_id = "cardalog";
      language_version = "0.0.0";
      compiler_version = "cardalog-locked-epf1";
      deterministic_seed = "cardalog-locked-epf1-v1";
      emit_source_map = true;
      residual_mode = Some Backend_artifacts.Residual;
      script_params;
    }
  in
  (* Parity with the older public route: when the caller knows the pretty
     output path, the map names it (Source Map v3 "file"); otherwise the
     backend keeps its "<input>.uplc" default. Mappings are unchanged. *)
  let source_map_locs =
    match output_file with
    | None -> None
    | Some output_file ->
        let open Backend.Backend_input in
        Some { loc_map = []; use_locs = []; use_site_names = []; output_file }
  in
  let input : Backend_input.t =
    { program;
      source_files = [ { path = filename; content = source_content } ];
      field_strategy = Backend_input.No_fields;
      language_id = "cardalog";
      language_version = "0.0.0";
      purpose = backend_purpose typed;
      source_map_locs;
    }
  in
  Ok (program, Compile.compile_from_cps ?requested_optimization config input)

let erased_clause_accepts_everything ?requested_optimization ~script_params
    ~filename
    ~(policy : Cabol_common.Check_policy.t) (program : T.program)
    (clause : T.clause) : bool =
  match clause.T.head with
  | [ head ] when head_unconstrained head -> (
      let bound = pattern_binds [] head in
      let used = List.fold_left goal_vars [] clause.T.body in
      (* A purpose-named clause keeps its gate outside the head pattern:
         erasing the head could drop the gate, so never probe those. *)
      let named_purpose =
        match clause.T.purpose with
        | Some (Locked_schema.Purpose_named _) -> true
        | _ -> false
      in
      if named_purpose || List.exists (fun name -> List.mem name used) bound
      then false
      else
        let erased = { clause with T.head = [ T.P_ignore ] } in
        let program' = { program with T.entry_clauses = [ erased ] } in
        match
          lower_to_outcome ?requested_optimization ~script_params ~filename
            ~policy ~source_content:None program'
        with
        | Error _ -> false
        | Ok (_program, outcome) -> (
            match outcome.Backend.Compile.artifacts with
            | None -> false
            | Some arts -> R1_warning.accepts_everything arts)
        | exception _ -> false)
  | _ -> false

let per_clause_accepts_everything ?requested_optimization ~script_params
    ~filename
    ~(policy : Cabol_common.Check_policy.t) (program : T.program) : bool =
  List.exists
    (erased_clause_accepts_everything ?requested_optimization ~script_params
       ~filename ~policy program)
    program.T.entry_clauses

let compile_checked ?requested_optimization ?output_file
    ~(quiet : bool)
    ~(script_params : Cabol_backend.Backend_config.script_param list)
    ~filename
    ~(policy : Cabol_common.Check_policy.t)
    ~(source_content : string option) (typed : T.program) =
  let* program, outcome =
    lower_to_outcome ?requested_optimization ?output_file ~script_params
      ~filename ~policy ~source_content typed
  in
  match outcome with
  | { Backend.Compile.artifacts = Some arts; _ } -> (
      let fail_closed_stub =
        match typed.T.entry_clauses with
        | [] ->
            let entry_name, entry_arity = typed.T.entry in
            Some (fail_closed_stub_message ~entry_name ~entry_arity)
        | _ :: _ -> None
      in
      (* ADDENDUM 13(6) (lane 94 r23): the R1 verdict is computed on the
         real backend term (spine-strip + free-variable check + unit-apply
         evaluation in [R1_warning]); the artifact is untouched. B5
         (lane 94 r27): when the whole-term verdict is false, each
         qualifying entry clause is probed under an erased head at the
         same -O level and params; the warning is located at the first
         entry clause (the validator header position, where a purpose
         would be declared). *)
      let r1_warning =
        match typed.T.entry_clauses with
        | first :: _ when R1_warning.accepts_everything arts ->
            Some first.T.span
        | first :: _ when per_clause_accepts_everything ?requested_optimization
                            ~script_params ~filename ~policy typed ->
            Some first.T.span
        | _ -> None
      in
      (match (quiet, fail_closed_stub) with
      | false, Some message ->
          prerr_endline (Printf.sprintf "cardalog compile: warning: %s" message)
      | _ -> ());
      (match (quiet, r1_warning) with
      | false, Some span ->
          prerr_endline (R1_warning.format ~command:"compile" span)
      | _ -> ());
      Ok { program; outcome; policy; fail_closed_stub; r1_warning })
  | { Backend.Compile.artifacts = None; diagnostics } ->
      (* Lane 94 r31: report the first error, not an incidental warning.
         Warning-first ordering buried the cause (locked-range:51 -O1
         reported a [pre-opt] unused-binding warning while the refusal
         was BE-UPLC-DEPTH). Falls back to the head diagnostic when
         there is no error. *)
      let message =
        match diagnostics with
        | [] -> "backend rejected the lowered program"
        | diagnostics ->
            let diagnostic =
              match
                List.find_opt
                  (fun d ->
                    d.Backend.Diagnostic.severity = Backend.Diagnostic.Error)
                  diagnostics
              with
              | Some error -> error
              | None -> List.hd diagnostics
            in
            Printf.sprintf "backend: %s" (Backend.Diagnostic.to_string diagnostic)
      in
      let span =
        { Syntax.start_pos = { filename; line = 1; column = 1 };
          end_pos = { filename; line = 1; column = 1 };
        }
      in
      Error { code = "CLOG-E3104"; span; message }

let compile_with ?requested_optimization ?output_file
    ?(quiet : bool = false)
    ?(script_params : Cabol_backend.Backend_config.script_param list = [])
    ~filename (source : string) =
  let* typed =
    match Locked_surface.check_program_typed ~filename source with
    | Ok typed -> Ok typed
    | Error error ->
        Error
          { code = error.Locked_core.code;
            span = error.Locked_core.span;
            message = error.Locked_core.message;
          }
  in
  let policy =
    match !offered_policy with
    | Some policy -> policy
    | None ->
        (* Lane 94 r31: key D2 off the effective level exactly as the CLI
           wrapper and [with_effective_policy] do (D2 user decision
           2026-11-05: kind probes drop at default/O3, -O0/-O1 keep them).
           A direct [LL.compile] caller otherwise lowers d2-off even at
           O3-effective, emitting a deeper term than the product route
           for the same source (locked-range:51 measured 1036 vs 960). *)
        let policy =
          policy_of_program ~filename typed
          |> Cabol_common.Check_policy.with_d2_for_level
               (Option.value requested_optimization
                  ~default:Cabol_common.Optimization_level.default)
        in
        Cabol_common.Check_policy.report policy;
        policy
  in
  (* R4-P1 (CLG-28, lane 91 r9, SUB-PARAM-1): deployment parameters ride
     the program's leading binders (the backend's binder-order law
     checks the names). A param-bearing program never compiles without
     its declaration: with no sidecar the program takes the
     declared-unvalued AUDIT form (curried, BE-PARAM-AUDIT, not
     deployable) — never a plain declaration-free artifact. *)
  let no_source_span =
    { Syntax.start_pos = { filename; line = 1; column = 1 };
      end_pos = { filename; line = 1; column = 1 };
    }
  in
  let* script_params =
    match (typed.T.params, script_params) with
    | [], [] -> Ok []
    | [], _supplied ->
        Error
          { code = "BE-PARAM-ARITY";
            span = no_source_span;
            message =
              "this module declares no deployment parameters; the sidecar supplies values for none of them (SUB-PARAM-1: values bind declared leading binders only)";
          }
    | declared, [] ->
        Ok
          (List.map
             (fun (name, _) ->
               { Cabol_backend.Backend_config.sp_name = name;
                 Cabol_backend.Backend_config.sp_data = None;
               })
             declared)
    | _, supplied -> Ok supplied
  in
  compile_checked ?requested_optimization ?output_file ~quiet ~script_params
    ~filename ~policy ~source_content:(Some source) typed

let compile ~filename __p1 =
  compile_with ~filename __p1

(* ADDENDUM 13(6) (lane 94 r23): the [check] route runs the lowering
   quietly (no artifact is published and no warning is printed here)
   and reports only whether the module is R1. [None] when the source
   does not check, does not lower, or is not accept-everything. *)
let r1_check_warning ~filename (source : string) : Syntax.span option =
  match Locked_surface.check_program_typed ~filename source with
  | Error _ -> None
  | Ok typed ->
      let policy =
        Cabol_common.Check_policy.with_d2_for_level
          Cabol_common.Optimization_level.default
          (policy_of_program ~filename typed)
      in
      with_policy policy (fun () ->
        match compile_with ~quiet:true ~filename source with
        | Ok compiled -> compiled.r1_warning
        | Error _ -> None)

