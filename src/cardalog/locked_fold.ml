(* Count/Sum as ONE Set fold over the whole relation (lane 94 r2, r5
   uniform convention).

   UNIFORM INVARIANT (r5: one convention everywhere; covers F7, F8 and
   the dead rowkey lambda parameter):
   - Every lowered term in a fold denotes the UPDATED seen-set (or
     counter/sum state) of the current derivation, starting from the
     walk/clause entry state.
   - A walk's loop wraps its OWN continuation around the row body:
       self tail (<row body under repoint mode acc acc, leaf = clause_leaf>) rowkey
     The loop -- never a row leaf -- runs the rest of the walk. No leaf
     embeds recurse_with; no leaf re-runs an outer continuation.
   - bind_or_test_member misses to ~fail:seen_in (the row entry state);
     walk decode misses via mode_dec = repoint mode acc acc (the walk
     entry state); an empty walk returns acc.
   - Hence a miss anywhere (pattern, compare, helper n levels deep,
     inner walk with zero rows) yields the current state and the
     enclosing walk continues with it; a second matching inner row only
     updates the state once per outer row (dedup idempotent, counter
     folds use provably-distinct keys so no repeat is possible).
   - The single-clause repoint (repoint mode seen' seen' under the goals
     after the call) is right in every position under this invariant:
     inside a walk row it yields the row entry state, which the walk's
     own wrapper feeds back into the walk.
   - Marker folds (integer counter, no identity) set Count.no_rowkey and
     their walks drop the rowkey lambda parameter entirely.

   A `sum(Inner, Value, Result)` goal folds the inner call's derivations
   into a single threaded state, then totals the value field of each
   derivation. A `count(Inner, Result)` goal folds the same way and the
   state is the total itself. Absent rows total zero: the fold starts
   from the empty state.

   What one leaf conses per derivation depends on the counted call.
   A derived relation (K_declared/K_defined) keys by its head-projection
   tuple alone (the call actuals under the post-body bindings, minus
   actuals the caller bound before the fold, which are constant under
   it): equal head tuples are equal bindings, matching the reference
   route's Set semantics, while walk rows are provenance, not identity
   (two outputs to the same payee collapse). A direct imported ledger
   relation (tx_output, tx_output_value, tx_input_value, tx_mint, the
   Value map walks) counts every derivation: ledger rows are distinct by
   position (outputs by index, inputs by TxOutRef, mint and Value maps by
   unique keys), so the fold threads an integer counter for counts and a
   plain cons-list of values for sums, with no identity and no membership
   test (user decision 2026-11-14 "Every output counts": each ledger
   walk row is its own derivation, so outputs [20, 20] to P sum to 40
   and count(tx_output(_, _)) is 2). The value field rides inside the
   sum key of the remaining dedup paths, so
   the total never dedups by value alone. Where derivations are
   provably distinct for other reasons (a fact-only relation
   whose head tuples enumerate pairwise distinct, even filtered by an
   outer binding; ground negation, which is emptiness) the fold likewise
   threads an integer counter with no identity and no membership test:
   there is no seen-set. A call actual the
   clause never bound cannot dedup: count every path.

   Ledger walks validate every row they visit: a malformed row faults
   in the decoder exactly as before. Skipping happens only at the leaf,
   after a complete derivation, so validation is unchanged. A map row
   is keyed as Data (a Constr pair of its Data key and value) and
   compared with the Data equality: builtin pairs never enter a Data
   list.

   Clauses run in source order, each to exhaustion, threading the one
   seen-set: an empty walk contributes nothing and the remaining clauses
   still run. A multi-clause call lowers its join continuation ONCE as a
   let-bound lambda over the threaded state (seen and rowkey), applied
   at each alternative; clause bodies and walk loops likewise appear
   once. Generated code size is linear in source size. A join parameter
   no alternative binds stays unbound when nothing follows the call, so
   the leaf counts every path; binding it on some paths but not others
   is still refused.

   A count or sum over a finite fact-only relation (no walks, imports,
   builtins, negation, or nested aggregates anywhere in the transitive
   derivation space) evaluates at compile time to its distinct-set
   result, so BASE-correct finite shapes keep BASE cost. The static
   unifier gives each clause use its own environment (formals meeting
   bound values take fresh use-local names) and enforces
   repeated-formal equality, so the compile-time count agrees with the
   runtime fold.

   Direct ledger counts and sums (tx_output, tx_output_value,
   tx_input_value, tx_mint, the Value map walks) take no dedup path:
   every walk row is its own derivation (user decision 2026-11-14
   "Every output counts"), so counts thread the integer marker counter
   and sums cons every value with the plain Key_marker leaf. tx_signer
   keeps its 28-byte key dedup: signatories are a ledger-level set (a
   key signed or not), so duplicates — reachable only in a malformed
   list — denote the same derivation (pinned by r2_signer_validation
   and the sign-dup oracle cell). Ledger map rows key by the key alone
   (unique by construction); user-data map rows keep the (key, value)
   pair.

   A nested aggregate is a scalar: its own self-contained fold binds one
   value per outer row. Ground negation is emptiness: the inner goal
   folds with an integer counter and a holding inner goal fails the
   current path. *)

open Locked_lower_common

(* A leaf maps one complete derivation of the counted relation to the
   updated seen-set. *)
type leaf_k = bound -> C.term -> C.term -> (C.term, error) result

(* Key tags. The whole key compares by value; the sum and unbound tags
   keep sum keys and per-path keys apart in the one seen-set. *)
let sum_key_tag = Z.one
let unbound_key_tag = Z.of_int 2

(* A counting state that is not a failure: [repoint mode acc fail]
   keeps the mode's variant and value name. *)
let repoint mode acc fail =
  match mode with
  | Bool -> Bool
  | Fold fold -> Fold { fold with acc; fail }
  | Count count -> Count { count with acc; fail }

let mk_nil_data scope (span : Builder.span) =
  with_prim scope span C.PMkNilData [ Builder.unit span ] (fun nil -> Ok nil)

(* {1 Static evaluation over finite fact-only relations (B5)} *)

(* A ground value for static counting and summing. Byte strings compare
   by content, so hex-case variants of one key literal collapse exactly
   like PEqualsData compares them on chain. *)
type svalue =
  | SInt of Z.t
  | SBytes of bytes

let svalue_equal a b =
  match (a, b) with
  | SInt x, SInt y -> Z.equal x y
  | SBytes x, SBytes y -> Bytes.equal x y
  | _ -> false

let svalue_of_literal literal =
  match literal with
  | T.A_int value -> Some (SInt value)
  | T.A_string value -> Some (SBytes (Bytes.of_string value))
  | T.A_pkh value -> Option.map (fun bytes -> SBytes bytes) (hex_to_bytes value)
  | T.A_var _ | T.A_atom _ -> None

let svalue_of_pattern pattern =
  match pattern with
  | T.P_int { value; _ } -> Some (SInt value)
  | T.P_string { value; _ } -> Some (SBytes (Bytes.of_string value))
  | T.P_pkh { value; _ } -> Option.map (fun bytes -> SBytes bytes) (hex_to_bytes value)
  | _ -> None

(* Static evaluation bails (returning to the runtime fold) on anything
   outside the finite fact-only fragment. *)
exception Static_bail

type static_state = {
  mutable solutions : int;
  mutable fresh : int;
  budget : int;
}

let static_use_solution st =
  st.solutions <- st.solutions + 1;
  if st.solutions > st.budget then raise Static_bail

let static_fresh st stem =
  st.fresh <- st.fresh + 1;
  Printf.sprintf "_st%s_%d" stem st.fresh

(* Resolve one actual to a ground value under the current substitution.
   Unbound variables resolve to None; atoms and bad hex bail out. *)
let resolve_actual subst actual =
  match actual with
  | T.A_var name -> StringMap.find_opt name subst
  | (T.A_int _ | T.A_string _ | T.A_pkh _) as literal -> (
      match svalue_of_literal literal with
      | None -> raise Static_bail
      | Some value -> Some value)
  | T.A_atom _ -> raise Static_bail

(* Unify one head formal with one actual. Returns None when the clause
   does not match (skip the clause). Raises Static_bail when the shape
   needs the runtime fold. *)
(* Bind one name to a ground value. Returns None on conflict (the
   clause does not match). *)
let static_bind subst name value =
  match StringMap.find_opt name subst with
  | None -> Some (StringMap.add name value subst)
  | Some bound -> if svalue_equal value bound then Some subst else None

(* Unify one call's actuals with one clause head. Returns the extended
   substitution plus a rename of head formals to caller variables: a
   formal meeting an unbound caller variable takes the caller's name in
   the clause body, so later bindings land on it directly. A formal
   meeting a bound actual (or a literal) takes a fresh use-local name
   bound to that value instead of binding under its own name: each
   clause use gets its own environment, so a helper called twice in one
   derivation with different bound values keeps every derivation (F1).
   A repeated formal must meet equal values on every occurrence: the
   later occurrence is checked against (or bound to) the earlier
   occurrence's value (F2). Returns None when the clause does not match
   (skip the clause). Raises Static_bail when the shape needs the
   runtime fold. *)
let static_unify_heads st subst formals actuals =
  (* Enforce the equality of a repeated formal: [prev] is the variable
     name the earlier occurrence was renamed to (a caller variable or a
     use-local fresh name). The new actual must denote the same value;
     an unbound side takes the bound side's value. Two unbound sides
     need an alias the ground substitution cannot express: bail out to
     the runtime fold, which aliases them exactly. *)
  let unify_prev subst prev actual =
    match actual with
    | T.A_var other -> (
        match
          (resolve_actual subst (T.A_var other), resolve_actual subst (T.A_var prev))
        with
        | Some value, Some bound ->
            if svalue_equal value bound then Some subst else None
        | None, Some bound -> static_bind subst other bound
        | Some value, None -> static_bind subst prev value
        | None, None ->
            if String.equal prev other then Some subst else raise Static_bail)
    | (T.A_int _ | T.A_string _ | T.A_pkh _) as literal -> (
        match svalue_of_literal literal with
        | None -> raise Static_bail
        | Some value -> (
            match resolve_actual subst (T.A_var prev) with
            | Some bound ->
                if svalue_equal value bound then Some subst else None
            | None -> static_bind subst prev value))
    | T.A_atom _ -> raise Static_bail
  in
  let use_local subst name value ren =
    let fresh_name = static_fresh st "u" in
    match static_bind subst fresh_name value with
    | None -> None
    | Some subst -> Some (subst, StringMap.add name fresh_name ren)
  in
  let rec loop subst ren = function
    | [], [] -> Some (subst, ren)
    | formal :: formals, actual :: actuals -> (
        match (formal, actual) with
        | T.P_ignore, _ -> loop subst ren (formals, actuals)
        | _, T.A_var other when String.equal other "_" -> raise Static_bail
        | T.P_var { name; _ }, actual -> (
            match StringMap.find_opt name ren with
            | Some prev -> (
                match unify_prev subst prev actual with
                | None -> None
                | Some subst -> loop subst ren (formals, actuals))
            | None -> (
                match actual with
                | T.A_var other -> (
                    match resolve_actual subst (T.A_var other) with
                    | Some value -> (
                        match use_local subst name value ren with
                        | None -> None
                        | Some (subst, ren) -> loop subst ren (formals, actuals))
                    | None ->
                        loop subst (StringMap.add name other ren) (formals, actuals))
                | (T.A_int _ | T.A_string _ | T.A_pkh _) as literal -> (
                    match svalue_of_literal literal with
                    | None -> raise Static_bail
                    | Some value -> (
                        match use_local subst name value ren with
                        | None -> None
                        | Some (subst, ren) -> loop subst ren (formals, actuals)))
                | T.A_atom _ -> raise Static_bail))
        | (T.P_int _ | T.P_string _ | T.P_pkh _) as pattern, T.A_var other -> (
            match svalue_of_pattern pattern with
            | None -> raise Static_bail
            | Some expected -> (
                match static_bind subst other expected with
                | None -> None
                | Some subst -> loop subst ren (formals, actuals)))
        | ( (T.P_int _ | T.P_string _ | T.P_pkh _) as pattern,
            (T.A_int _ | T.A_string _ | T.A_pkh _ as literal) ) -> (
            match (svalue_of_pattern pattern, svalue_of_literal literal) with
            | Some expected, Some value ->
                if svalue_equal expected value then
                  loop subst ren (formals, actuals)
                else None
            | _ -> raise Static_bail)
        | _ -> raise Static_bail)
    | _ -> raise Static_bail
  in
  loop subst StringMap.empty (formals, actuals)

(* Freshen every clause-local variable (anything that is not a head
   formal) once per clause, so one static clause use cannot capture
   another's bindings while locals shared across body goals stay shared
   (F5): every occurrence of a local maps to one fresh name; only
   literal `_` gets a fresh name per occurrence, as [inline_prefix]
   does for the runtime fold. *)
let static_freshen st (clause : T.clause) =
  let formals =
    List.filter_map
      (function T.P_var { name; _ } -> Some name | _ -> None)
      clause.T.head
  in
  let table = ref StringMap.empty in
  let rename name =
    if List.mem name formals then name
    else if String.equal name "_" then static_fresh st "h"
    else (
      match StringMap.find_opt name !table with
      | Some fresh_name -> fresh_name
      | None ->
          let fresh_name = static_fresh st "h" in
          table := StringMap.add name fresh_name !table;
          fresh_name)
  in
  let rename_arg = function
    | T.A_var name -> T.A_var (rename name)
    | literal -> literal
  in
  let rec rename_goal = function
    | T.G_call call -> T.G_call { call with args = List.map rename_arg call.args }
    | T.G_compare compare ->
        T.G_compare
          {
            compare with
            left = rename_arg compare.left;
            right = rename_arg compare.right;
          }
    | T.G_equal equal ->
        T.G_equal
          {
            equal with
            left = rename_arg equal.left;
            right = rename_arg equal.right;
          }
    | T.G_not not -> T.G_not { not with inner = rename_goal not.inner }
    | T.G_aggregate aggregate ->
        T.G_aggregate
          {
            aggregate with
            inner = rename_goal aggregate.inner;
            value = Option.map rename_arg aggregate.value;
            result = rename aggregate.result;
          }
  in
  { clause with body = List.map rename_goal clause.T.body }

(* Apply a formal-to-caller rename to one clause body. *)
let static_apply_rename ren body =
  let rename_arg = function
    | T.A_var name -> (
        match StringMap.find_opt name ren with
        | None -> T.A_var name
        | Some other -> T.A_var other)
    | literal -> literal
  in
  let rec rename_goal = function
    | T.G_call call -> T.G_call { call with args = List.map rename_arg call.args }
    | T.G_compare compare ->
        T.G_compare
          {
            compare with
            left = rename_arg compare.left;
            right = rename_arg compare.right;
          }
    | T.G_equal equal ->
        T.G_equal
          {
            equal with
            left = rename_arg equal.left;
            right = rename_arg equal.right;
          }
    | T.G_not not -> T.G_not { not with inner = rename_goal not.inner }
    | T.G_aggregate aggregate ->
        T.G_aggregate
          {
            aggregate with
            inner = rename_goal aggregate.inner;
            value = Option.map rename_arg aggregate.value;
            result =
              (match StringMap.find_opt aggregate.result ren with
              | None -> aggregate.result
              | Some other -> other);
          }
  in
  List.map rename_goal body

let rec static_goals st scope subst goals =
  match goals with
  | [] ->
      static_use_solution st;
      [ subst ]
  | T.G_call { name; arity; args; kind; _ } :: rest -> (
      match kind with
      | T.K_imported _ | T.K_param _ -> raise Static_bail
      | T.K_declared _ | T.K_defined ->
          let solutions = static_call st scope subst name arity args in
          List.concat_map (fun subst -> static_goals st scope subst rest) solutions)
  | T.G_compare { left; op; right; _ } :: rest -> (
      match (resolve_goal_arg subst left, resolve_goal_arg subst right) with
      | Some (SInt left_value), Some (SInt right_value) ->
          let holds =
            match op with
            | `Ge -> Z.geq left_value right_value
            | `Gt -> Z.gt left_value right_value
            | `Le -> Z.leq left_value right_value
          in
          if holds then static_goals st scope subst rest else []
      | _ -> raise Static_bail)
  | _ :: _ -> raise Static_bail

and resolve_goal_arg subst actual =
  match actual with
  | T.A_var name -> StringMap.find_opt name subst
  | (T.A_int _ | T.A_string _ | T.A_pkh _) as literal -> svalue_of_literal literal
  | T.A_atom _ -> raise Static_bail

and static_call st scope subst name arity actuals =
  match List.assoc_opt (name, arity) scope.helpers with
  | None -> raise Static_bail
  | Some clauses ->
      List.concat_map
        (fun clause ->
          let clause = static_freshen st clause in
          match static_unify_heads st subst clause.T.head actuals with
          | None -> []
          | Some (subst, ren) ->
              static_goals st scope subst (static_apply_rename ren clause.T.body))
        clauses

(* Statically count or sum one aggregate over a finite fact-only
   relation. Returns None (run the runtime fold) on anything outside
   the fragment, including actuals that filter on outer bindings whose
   values are only known on chain. *)
let static_aggregate scope bound name arity actuals value =
  List.iter
    (function
      | T.A_var name -> (
          match resolve_binding bound name with
          | Some _ -> raise Static_bail
          | None -> ())
      | _ -> ())
    actuals;
  let st = { solutions = 0; fresh = 0; budget = 10000 } in
  let solutions = static_call st scope StringMap.empty name arity actuals in
  let tuples =
    List.map
      (fun subst ->
        List.map
          (fun actual ->
            match resolve_actual subst actual with
            | Some value -> value
            | None -> raise Static_bail)
          actuals)
      solutions
  in
  let distinct =
    List.sort_uniq
      (fun left right ->
        let rec compare_tuples left right =
          match (left, right) with
          | [], [] -> 0
          | left_value :: left_rest, right_value :: right_rest -> (
              match (left_value, right_value) with
              | SInt left_int, SInt right_int -> (
                  let order = Z.compare left_int right_int in
                  if order <> 0 then order else compare_tuples left_rest right_rest)
              | SBytes left_bytes, SBytes right_bytes -> (
                  let order = Bytes.compare left_bytes right_bytes in
                  if order <> 0 then order else compare_tuples left_rest right_rest)
              | SInt _, SBytes _ -> -1
              | SBytes _, SInt _ -> 1)
          | [], _ :: _ -> -1
          | _ :: _, [] -> 1
        in
        compare_tuples left right)
      tuples
  in
  match value with
  | None -> Z.of_int (List.length distinct)
  | Some position ->
      List.fold_left
        (fun total tuple ->
          match List.nth_opt tuple position with
          | Some (SInt amount) -> Z.add total amount
          | _ -> raise Static_bail)
        Z.zero distinct

(* Enumerate one aggregate's head tuples with every actual left free:
   unlike [static_aggregate] this does not bail on actuals the caller
   bound (In-mode values such as TxInfo), so a fact-only relation
   filtered by an outer binding still enumerates. Each solution tuple
   holds the ground values in head positions that resolve, or None
   where a head actual stays unbound. Raises Static_bail on anything
   outside the finite fact-only fragment. *)
let static_solution_tuples scope name arity actuals =
  let st = { solutions = 0; fresh = 0; budget = 10000 } in
  let solutions = static_call st scope StringMap.empty name arity actuals in
  List.map
    (fun subst ->
      List.map (fun actual -> resolve_actual subst actual) actuals)
    solutions

(* A runtime fold over these head tuples needs no dedup exactly when
   counting every derivation agrees with the Set count: the ground
   tuples are pairwise distinct, so two derivations never share a head
   tuple. Tuples with an unbound head actual take the per-path rule in
   both lowerings (counted once per derivation), so they never force
   the membership test either. *)
let tuples_need_no_dedup tuples =
  let ground =
    List.filter_map
      (fun tuple ->
        if List.for_all Option.is_some tuple then
          Some (List.filter_map Fun.id tuple)
        else None)
      tuples
  in
  let compare_values left right =
    match (left, right) with
    | SInt left_int, SInt right_int -> Z.compare left_int right_int
    | SBytes left_bytes, SBytes right_bytes -> Bytes.compare left_bytes right_bytes
    | SInt _, SBytes _ -> -1
    | SBytes _, SInt _ -> 1
  in
  let rec compare_tuples left right =
    match (left, right) with
    | [], [] -> 0
    | [], _ :: _ -> -1
    | _ :: _, [] -> 1
    | left_value :: left_rest, right_value :: right_rest ->
        let order = compare_values left_value right_value in
        if order <> 0 then order else compare_tuples left_rest right_rest
  in
  let sorted = List.sort_uniq compare_tuples ground in
  List.length sorted = List.length ground

(* {1 Walks threading the seen-set and the rowkey} *)

(* A bounded list walk threading the seen-set and the rowkey (uniform
   invariant): [row] sees each decoded element plus the current
   seen-set and rowkey and denotes the updated state of the current
   derivation; the loop wraps its OWN continuation around it. The
   seen-set and the rowkey start from the walk's entry state on every
   walk. An empty walk returns the entry seen-set without running the
   row continuation. A row whose body misses yields the row entry state
   and the loop continues with it: every row is visited and validated. *)
let mode_drops_rowkey = function
  | Count { no_rowkey = true; _ } -> true
  | Fold { no_rowkey = true; _ } -> true
  | _ -> false

let walk_list_fold scope ?(user_data = false) (span : Builder.span) mode elem_rep
    list_data ~seen ~rowkey row =
  let loop = fresh scope "loop" in
  let self = fresh scope "self" in
  let pairs = fresh scope "rows" in
  let acc = fresh scope "seen" in
  let rowkey_var = fresh scope "count_row" in
  let mode_dec acc_term =
    repoint mode acc_term acc_term
  in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span pairs ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span pairs ] (fun head ->
              with_prim scope span C.PTailList [ Builder.var span pairs ] (fun tail ->
                  let mode_dec = mode_dec (Builder.var span acc) in
                  decode_to scope ~mode:mode_dec ~user_data span elem_rep head
                    (fun element ->
                      if mode_drops_rowkey mode then
                        let* row_state =
                          row element (Builder.var span acc)
                            (Builder.unit span)
                        in
                        Ok
                          (Builder.app span (C.TVar self)
                             [ tail; row_state ])
                      else
                        let* row_state =
                          row element (Builder.var span acc)
                            (Builder.var span rowkey_var)
                        in
                        Ok
                          (Builder.app span (C.TVar self)
                             [ tail; row_state; Builder.var span rowkey_var ]))))
        in
        Ok (Builder.if_ span is_null (Builder.var span acc) nonempty))
  in
  let start converted =
    if mode_drops_rowkey mode then
      Ok
        (Builder.let_ span loop
           (fix_app span (lambda self (lambda pairs (lambda acc body))))
           (Builder.app span (Builder.var span loop) [ converted; seen ]))
    else
      Ok
        (Builder.let_ span loop
           (fix_app span
              (lambda self
                 (lambda pairs (lambda acc (lambda rowkey_var body)))))
           (Builder.app span (Builder.var span loop)
              [ converted; seen; rowkey ]))
  in
  let unwrap () = with_prim scope span C.PUnListData [ list_data ] start in
  (* A list projected from datum or redeemer Data misses on the wrong
     kind. A ledger output or signatory list keeps the bare unwrap. *)
  let mode_unwrap = repoint mode seen seen in
  if user_data then expect_data_tag scope span mode_unwrap list_data data_tag_list (fun _ -> unwrap ())
  else unwrap ()

(* A bounded map walk threading the seen-set and the rowkey (see
   [walk_list_fold]). The row identity is the decoded pair as Data, so
   builtin pairs never enter the Data seen-list. *)
let walk_map_fold scope ?(user_data = false) (span : Builder.span) mode key_rep val_rep
    map_data ~seen ~rowkey row =
  let loop = fresh scope "loop" in
  let self = fresh scope "self" in
  let pairs = fresh scope "pairs" in
  let acc = fresh scope "seen" in
  let rowkey_var = fresh scope "count_row" in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span pairs ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span pairs ] (fun head ->
              with_prim scope span C.PTailList [ Builder.var span pairs ] (fun tail ->
                  with_prim scope span C.PFstPair [ head ] (fun key_data ->
                      with_prim scope span C.PSndPair [ head ] (fun val_data ->
                          let mode_dec =
                            repoint mode (Builder.var span acc)
                              (Builder.var span acc)
                          in
                          decode_to scope ~mode:mode_dec ~user_data span key_rep
                            key_data (fun key ->
                              decode_to scope ~mode:mode_dec ~user_data span
                                val_rep val_data (fun value ->
                                  if mode_drops_rowkey mode then
                                    let* row_state =
                                      row key value (Builder.var span acc)
                                        (Builder.unit span)
                                    in
                                    Ok
                                      (Builder.app span (C.TVar self)
                                         [ tail; row_state ])
                                  else
                                    let* row_state =
                                      row key value (Builder.var span acc)
                                        (Builder.var span rowkey_var)
                                    in
                                    Ok
                                      (Builder.app span (C.TVar self)
                                         [
                                           tail;
                                           row_state;
                                           Builder.var span rowkey_var;
                                         ])))))))
        in
        Ok (Builder.if_ span is_null (Builder.var span acc) nonempty))
  in
  let start converted =
    if mode_drops_rowkey mode then
      Ok
        (Builder.let_ span loop
           (fix_app span (lambda self (lambda pairs (lambda acc body))))
           (Builder.app span (Builder.var span loop) [ converted; seen ]))
    else
      Ok
        (Builder.let_ span loop
           (fix_app span
              (lambda self
                 (lambda pairs (lambda acc (lambda rowkey_var body)))))
           (Builder.app span (Builder.var span loop)
              [ converted; seen; rowkey ]))
  in
  let unwrap () = with_prim scope span C.PUnMapData [ map_data ] start in
  let mode_unwrap = repoint mode seen seen in
  if user_data then expect_data_tag scope span mode_unwrap map_data data_tag_map (fun _ -> unwrap ())
  else unwrap ()

(* Encode one walk row value as Data for the rowkey: integers via
   IData, byte strings via BData, Data as-is. *)
let encode_seen_key scope (span : Builder.span) rep term k =
  match rep with
  | RInt -> with_prim scope span C.PIData [ term ] k
  | RBytes -> with_prim scope span C.PBData [ term ] k
  | RData -> k term

(* Run [count] unless the seen-set [seen_in] (a Data list) already holds
   the key, in which case run [skip]: [test] decides membership of one
   element. Equal full keys under fixed outer bindings are equal
   bindings, counted once. *)
let skip_seen_by scope (span : Builder.span) seen_in ~test ~skip ~count =
  let loop = fresh scope "seen_loop" in
  let self = fresh scope "seen_self" in
  let rest = fresh scope "seen_rest" in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span rest ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span rest ] (fun head ->
              with_prim scope span C.PTailList [ Builder.var span rest ] (fun tail ->
                  test head (fun same ->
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

(* The legacy membership test: [equalsData] over the whole key. *)
let skip_seen_key scope (span : Builder.span) key_data seen_in ~skip ~count =
  skip_seen_by scope span seen_in
    ~test:(fun head k ->
      with_prim scope span C.PEqualsData [ head; key_data ] k)
    ~skip ~count

(* Cheap membership (lane 94 r9 F10): [equalsByteString] on unwrapped
   key bytes. [key_bytes] is a bound variable holding the current
   derivation's key bytes; each seen head is a BData blob unwrapped
   per step. Far cheaper than [equalsData] on wrapped tuples. *)
let skip_seen_blob scope (span : Builder.span) key_bytes seen_in ~skip ~count =
  skip_seen_by scope span seen_in
    ~test:(fun head k ->
      with_prim scope span C.PUnBData [ head ] (fun hb ->
        with_prim scope span C.PEqualsByteString [ hb; key_bytes ] k))
    ~skip ~count

(* The `list_member` builtin in a fold row. *)
let fold_list_member scope (span : Builder.span) (loc : Syntax.span) bound
    mode name args (signature : Locked_core.signature) rest seen rowkey clause_leaf =
  match (args, signature.Locked_core.sargs) with
  | ( [ list_arg; elem_arg ],
      [ (_, Locked_core.LIn); (elem_typ, Locked_core.LOut) ] ) -> (
      let* rep, list_term = arg_term scope span loc bound list_arg in
      if rep <> RData then
        lower_error loc (Printf.sprintf "cannot lower: `%s` walks a Data list" name)
      else
        let elem_rep = rep_of_typ scope.env elem_typ in
        let user = argument_user_data bound list_arg in
        walk_list_fold scope ~user_data:user span mode elem_rep list_term ~seen
          ~rowkey
          (fun element seen_in rowkey_in ->
            bind_or_test_member scope ~user_data:user span loc bound elem_arg
              elem_rep element ~fail:seen_in (fun bound1 ->
                let mode_row = repoint mode seen_in seen_in in
                match mode with
                | Count { no_rowkey = true; _ }
                | Fold { no_rowkey = true; _ } ->
                    rest bound1 mode_row seen_in rowkey_in clause_leaf
                | _ ->
                    encode_seen_key scope span elem_rep element (fun row_data ->
                        with_prim scope span C.PMkCons
                          [ row_data; rowkey_in ]
                          (fun rowkey' ->
                            rest bound1 mode_row seen_in rowkey' clause_leaf)))))
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/2` needs a (collection in, element out) signature"
           name)

(* The `map_member` builtin in a fold row. *)
let fold_map_member scope (span : Builder.span) (loc : Syntax.span) bound
    mode name args (signature : Locked_core.signature) rest seen rowkey clause_leaf =
  match (args, signature.Locked_core.sargs) with
  | ( [ map_arg; key_arg; val_arg ],
      [ (_, Locked_core.LIn); (key_typ, Locked_core.LOut); (val_typ, Locked_core.LOut) ] )
    -> (
      let* rep, map_term = arg_term scope span loc bound map_arg in
      if rep <> RData then
        lower_error loc (Printf.sprintf "cannot lower: `%s` walks a Data map" name)
      else
        let key_rep = rep_of_typ scope.env key_typ in
        let val_rep = rep_of_typ scope.env val_typ in
        let user = argument_user_data bound map_arg in
        walk_map_fold scope ~user_data:user span mode key_rep val_rep map_term
          ~seen ~rowkey
          (fun key_term val_term seen_in rowkey_in ->
            bind_or_test_member scope ~user_data:user span loc bound key_arg
              key_rep key_term ~fail:seen_in (fun bound1 ->
                bind_or_test_member scope ~user_data:user span loc bound1 val_arg
                  val_rep val_term ~fail:seen_in (fun bound2 ->
                    let mode_row = repoint mode seen_in seen_in in
                    match mode with
                    | Count { no_rowkey = true; _ }
                    | Fold { no_rowkey = true; _ } ->
                        rest bound2 mode_row seen_in rowkey_in clause_leaf
                    | _ ->
                        (* F9 direction (2): a ledger map has unique keys
                           by construction, so the key alone identifies
                           the entry; consing the (key, value) pair only
                           grows every later equalsData. User-data maps
                           keep the pair: a non-canonical map can repeat
                           a key with different values. *)
                        if not user then
                          encode_seen_key scope span key_rep key_term
                            (fun key_data ->
                              with_prim scope span C.PMkCons
                                [ key_data; rowkey_in ]
                                (fun rowkey' ->
                                  rest bound2 mode_row seen_in rowkey'
                                    clause_leaf))
                        else
                          encode_seen_key scope span key_rep key_term
                            (fun key_data ->
                              encode_seen_key scope span val_rep val_term
                                (fun val_data ->
                                  with_prim scope span C.PMkNilData
                                    [ Builder.unit span ] (fun nil ->
                                      with_prim scope span C.PMkCons
                                        [ val_data; nil ] (fun tail ->
                                          with_prim scope span C.PMkCons
                                            [ key_data; tail ]
                                            (fun fields ->
                                              with_prim scope span C.PConstrData
                                                [
                                                  Builder.integer span Z.zero;
                                                  fields;
                                                ]
                                                (fun row_data ->
                                                  with_prim scope span C.PMkCons
                                                    [ row_data; rowkey_in ]
                                                    (fun rowkey' ->
                                                      rest bound2 mode_row
                                                        seen_in rowkey'
                                                          clause_leaf)))))))))))
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/3` needs a (map in, key out, value out) signature"
           name)

(* The `map_lookup` builtin in a fold row. Map keys are unique, so at
   most one entry matches; the walk still visits every entry (the loop
   wraps its own continuation) and a non-matching entry yields the row
   entry state. *)
let fold_map_lookup scope (span : Builder.span) (loc : Syntax.span) bound
    mode name args (signature : Locked_core.signature) rest seen rowkey clause_leaf =
  let* map_term, key_rep, key_term, val_rep, val_arg =
    map_lookup_args scope span loc bound name args signature
  in
  let user =
    match args with map_arg :: _ -> argument_user_data bound map_arg | [] -> false
  in
  walk_map_fold scope ~user_data:user span mode key_rep val_rep map_term ~seen ~rowkey
    (fun key_value val_value seen_in rowkey_in ->
      let mode_row = repoint mode seen_in seen_in in
      let* then_ =
        out_unify scope ~mode:mode_row ~user_data:user span loc bound val_arg
          val_rep val_value (fun bound' ->
            rest bound' mode_row seen_in rowkey_in clause_leaf)
      in
      if_eq scope span key_rep key_value key_term ~then_ ~else_:seen_in)

(* One Key_derived leaf's key shape, classified at compile time from the
   post-body bindings. Single-scalar heads normalize to byte-string
   blobs ([blob_of_single]); an empty head (every actual dropped as
   entry-bound) shares one constant blob ([blob_of_const]); anything
   else (multi-scalar heads, Data heads) serialises the legacy Constr
   key ([blob_of_data]). Unbound actuals keep per-path counting. *)
type derived_shape =
  | SH_single of rep * C.term
  | SH_fields of (rep * C.term) list
  | SH_data
  | SH_const

(* Encode one call actual under the post-body bindings as Data for the
   head-projection tuple. Returns None when the actual is a variable
   the clause never bound: that path keeps per-path counting. *)
let rec encode_actual_key scope (span : Builder.span) (loc : Syntax.span) bound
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
   head-projection tuple: equal head tuples under fixed outer bindings
   are equal bindings. *)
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

(* {1 Typed Key_derived membership (lane 94 r9: F10)} *)

(* Resolve one call actual to its unwrapped (rep, term) for the
   head-projection key. Returns None when the actual is a variable the
   clause never bound (that path keeps per-path counting). *)
and resolve_key_field scope (span : Builder.span) (loc : Syntax.span) bound
    (actual : T.call_arg) =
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

(* Resolve every call actual; None when any actual stays unbound. *)
and resolve_key_fields scope span loc bound actuals =
  let rec loop acc = function
    | [] -> Ok (Some (List.rev acc))
    | actual :: rest -> (
        match resolve_key_field scope span loc bound actual with
        | Error _ as error -> error
        | Ok None -> Ok None
        | Ok (Some field) -> loop (field :: acc) rest)
  in
  loop [] actuals

(* Classify resolved head fields: one scalar field compares raw, several
   scalar fields compare field by field, anything else keeps the legacy
   key. *)
and classify_key_fields fields =
  let is_scalar (rep, _) =
    match rep with RBytes | RInt -> true | RData -> false
  in
  match fields with
  | [] -> SH_const
  | [ (rep, raw) ] -> (
      match rep with RBytes | RInt -> SH_single (rep, raw) | RData -> SH_data)
  | _ when List.for_all is_scalar fields -> SH_fields fields
  | _ -> SH_data

(* Scalar heads normalize to byte-string blobs: raw bytes as-is;
   integers via [integerToByteString] in big-endian minimal width
   (flag true, width 0) with a leading sign byte (0x00 non-negative,
   0xFF negative over the magnitude), because the builtin takes
   (flag, width, value) and fails on negatives. The sign branch lets
   nest inside the taken side only (the walk-idiom [if_]: the dead
   side's prims never evaluate). The encoding is injective on all
   integers, hence equal heads have equal blobs. Multi-scalar heads
   hash (blake2b_256) the length-prefixed per-field concatenation
   (injective preimage, 32-byte elements, no serialiseData). Data
   heads and unbound per-path keys go via [serialiseData] of the
   legacy Constr key (canonical CBOR, injective on Data). Blobs order
   by [lessThanByteString] and match by [equalsByteString]; both
   finalizers bottom-up merge-sort ([pair_up], [merge_pairs] over the
   verified [merge_seen]) and count/total in the final merge
   ([merge_count]/[merge_total]) without materializing the sorted
   list. *)
and bytes_of_single scope span loc rep raw k =
  let i2b magnitude k' =
    with_prim scope span C.PIntegerToByteString
      [ Builder.bool span true; Builder.integer span Z.zero; magnitude ]
      k'
  in
  let tagged sign_byte magnitude k' =
    i2b magnitude (fun bs ->
        with_prim scope span C.PConsByteString
          [ Builder.integer span sign_byte; bs ]
          k')
  in
  match rep with
  | RBytes -> k raw
  | RInt ->
      with_prim scope span C.PLt
        [ raw; Builder.integer span Z.zero ]
        (fun is_neg ->
          let* neg_bytes =
            with_prim scope span C.PSub
              [ Builder.integer span Z.zero; raw ]
              (fun mag -> tagged (Z.of_int 255) mag (fun b -> Ok b))
          in
          let* pos_bytes = tagged Z.zero raw (fun b -> Ok b) in
          k (Builder.if_ span is_neg neg_bytes pos_bytes))
  | RData -> lower_error loc "cannot lower: Data head has no blob order"

and blob_of_single scope span loc rep raw k =
  bytes_of_single scope span loc rep raw (fun bs ->
      with_prim scope span C.PBData [ bs ] k)

(* Blob of a multi-scalar head: blake2b_256 of the length-prefixed
   concatenation of the per-field byte blobs (4-byte big-endian
   lengths). The preimage is injective: distinct field tuples differ in
   some field, whose length-prefixed encoding differs at a determinate
   offset; lengths are total (non-negative by construction, 4 bytes
   cover any UPLC value). Distinct heads therefore hash distinctly up
   to the 256-bit collision resistance of blake2b_256, while the
   sorted list and every comparison carry 32 bytes instead of the full
   key (lane 94 r10 F10: the sort's byte-linear comparisons dominate
   the 4-field rows). blake2b_256 is a native builtin on both the
   pinned pluc and the reference evaluator (which also runs every
   other encoding here: no [serialiseData] anywhere on the scalar
   paths). *)
and blob_of_fields scope span loc fields k =
  let zero = Builder.integer span Z.zero in
  let* empty =
    with_prim scope span C.PIntegerToByteString
      [ Builder.bool span true; zero; zero ]
      (fun bs -> Ok bs)
  in
  let rec loop acc = function
    | [] ->
        with_prim scope span C.PBlake2b_256 [ acc ] (fun digest ->
            with_prim scope span C.PBData [ digest ] k)
    | (rep, raw) :: rest ->
        bytes_of_single scope span loc rep raw (fun fb ->
            with_prim scope span C.PLengthOfByteString [ fb ] (fun len ->
                with_prim scope span C.PIntegerToByteString
                  [ Builder.bool span true; Builder.integer span (Z.of_int 4); len ]
                  (fun lb ->
                    with_prim scope span C.PAppendByteString [ lb; fb ]
                      (fun prefixed ->
                        with_prim scope span C.PAppendByteString
                          [ acc; prefixed ]
                          (fun acc' -> loop acc' rest)))))
  in
  loop empty fields

(* Blob of an empty head tuple: every derivation shares one head, so
   one constant blob. [integerToByteString] of zero at minimal width
   is the empty byte string (no [serialiseData], so the reference
   evaluator runs it too). *)
and blob_of_const scope span k =
  let zero = Builder.integer span Z.zero in
  with_prim scope span C.PIntegerToByteString
    [ Builder.bool span true; zero; zero ]
    (fun bs -> with_prim scope span C.PBData [ bs ] k)

(* Blob of one Data head: the legacy Constr key, serialised. *)
and blob_of_data scope span data k =
  with_prim scope span C.PSerialiseData [ data ] (fun serialised ->
      with_prim scope span C.PBData [ serialised ] k)

(* Split one Constr sum element ([blob; value] fields under
   [sum_key_tag]) into its blob head and integer value. *)
and sum_elem_parts scope span elem k =
  with_prim scope span C.PUnConstrData [ elem ] (fun pr ->
      with_prim scope span C.PSndPair [ pr ] (fun fields ->
          with_prim scope span C.PHeadList [ fields ] (fun blob ->
              with_prim scope span C.PTailList [ fields ] (fun tail ->
                  with_prim scope span C.PHeadList [ tail ] (fun value_data ->
                      decode_unchecked scope span RInt value_data (fun v ->
                          k blob v))))))

(* Order / equality of two blob head-materials, denoting the boolean. *)
and lt_blob scope span hm1 hm2 =
  with_prim scope span C.PUnBData [ hm1 ] (fun b1 ->
      with_prim scope span C.PUnBData [ hm2 ] (fun b2 ->
          with_prim scope span C.PLessThanByteString [ b1; b2 ] (fun less ->
              Ok less)))

and eq_blob scope span hm1 hm2 =
  with_prim scope span C.PUnBData [ hm1 ] (fun b1 ->
      with_prim scope span C.PUnBData [ hm2 ] (fun b2 ->
          with_prim scope span C.PEqualsByteString [ b1; b2 ] (fun same ->
              Ok same)))

(* {1 Sorted-input fast path (lane 94 r10: F10)} *)

(* Multi-field derived heads usually arrive in a monotonic order: the
   ledger walks visit outputs in index order and Value maps in
   canonical key order, and the collect prepends, so the collect is
   monotonic whenever the heads are. A monotonic collect needs no
   sort: one linear pass both verifies the order and dedups adjacent
   equals (equal keys are contiguous in a monotonic sequence, so the
   adjacent count is exact). The leaf therefore conses a structured
   key (the head field Datas as a Data list, positional and
   injective, no blobs, no hashes) and the assembly first tries the
   linear pass, returning the checked total directly when the order
   holds (no rehash, no sort) and falling back to hashing plus the
   bottom-up sort on an order violation. Unsorted inputs pay the old
   cost plus the linear check; sorted inputs skip the sort, the
   merges, the wraps, and every blob prim. Only multi-field shapes use
   this path: single/const/legacy keep their byte-identical codegen. *)
and structured_key_of_fields scope span fields k =
  let rec build = function
    | [] -> mk_nil_data scope span
    | (rep, raw) :: rest ->
        let* tail = build rest in
        let* data =
          match rep with
          | RBytes -> with_prim scope span C.PBData [ raw ] (fun d -> Ok d)
          | RInt -> with_prim scope span C.PIData [ raw ] (fun d -> Ok d)
          | RData -> Ok raw
        in
        with_prim scope span C.PMkCons [ data; tail ] (fun consed -> Ok consed)
  in
  let* list = build fields in
  with_prim scope span C.PListData [ list ] k

(* Order tag of two structured keys: 0 for equal heads, 1 for a
   strictly ascending pair, 2 for descending. The per-field compares
   double as the equality test (equal fields everywhere is an equal
   head, so no whole-key [equalsData] is needed), and deeper fields
   sit under the all-equal-so-far branch, which the codegen leaves
   lazy: a pair differing in an early field never unwraps or compares
   the later ones. *)
and cmp_sorted_lists scope span loc reps ul1 ul2 =
  let rec go l1 l2 = function
    | [] -> Ok (Builder.integer span Z.zero)
    | rep :: rest ->
        with_prim scope span C.PHeadList [ l1 ] (fun h1 ->
        with_prim scope span C.PTailList [ l1 ] (fun t1 ->
        with_prim scope span C.PHeadList [ l2 ] (fun h2 ->
        with_prim scope span C.PTailList [ l2 ] (fun t2 ->
          let* v1 =
            match rep with
            | RBytes -> with_prim scope span C.PUnBData [ h1 ] (fun v -> Ok v)
            | RInt -> with_prim scope span C.PUnIData [ h1 ] (fun v -> Ok v)
            | RData -> lower_error loc "cannot lower: Data head has no order"
          in
          let* v2 =
            match rep with
            | RBytes -> with_prim scope span C.PUnBData [ h2 ] (fun v -> Ok v)
            | RInt -> with_prim scope span C.PUnIData [ h2 ] (fun v -> Ok v)
            | RData -> lower_error loc "cannot lower: Data head has no order"
          in
          let* less =
            match rep with
            | RBytes ->
                with_prim scope span C.PLessThanByteString [ v1; v2 ]
                  (fun b -> Ok b)
            | RInt ->
                with_prim scope span C.PLt [ v1; v2 ] (fun b -> Ok b)
            | RData -> lower_error loc "cannot lower: Data head has no order"
          in
          let* same_rep =
            match rep with
            | RBytes ->
                with_prim scope span C.PEqualsByteString [ v1; v2 ]
                  (fun b -> Ok b)
            | RInt -> with_prim scope span C.PEq [ v1; v2 ] (fun b -> Ok b)
            | RData -> lower_error loc "cannot lower: Data head has no order"
          in
          let* deeper = go t1 t2 rest in
          Ok
            (Builder.if_ span less
               (Builder.integer span Z.one)
               (Builder.if_ span same_rep deeper
                  (Builder.integer span (Z.of_int 2))))))))
  in
  go ul1 ul2 reps

and cmp_sorted_pair scope span loc reps k1 k2 =
  let* ul1 = with_prim scope span C.PUnListData [ k1 ] (fun l -> Ok l) in
  let* ul2 = with_prim scope span C.PUnListData [ k2 ] (fun l -> Ok l) in
  cmp_sorted_lists scope span loc reps ul1 ul2

and ok_pair scope span ok total k =
  let* ok_data = with_prim scope span C.PIData [ ok ] (fun d -> Ok d) in
  let* total_data = with_prim scope span C.PIData [ total ] (fun d -> Ok d) in
  let* nil = mk_nil_data scope span in
  with_prim scope span C.PMkCons [ total_data; nil ] (fun t1 ->
  with_prim scope span C.PMkCons [ ok_data; t1 ] (fun fields ->
  with_prim scope span C.PConstrData
    [ Builder.integer span Z.zero; fields ]
    (fun p -> k p)))

(* Branch on a sorted-check pair: [then_] sees the checked total when
   the order held, [else_] runs (rebuilding nothing: the caller keeps
   the original collect let-bound and shares it with the fallback). *)
and if_ok_pair scope span pair ~then_ ~else_ =
  with_prim scope span C.PUnConstrData [ pair ] (fun pr ->
  with_prim scope span C.PSndPair [ pr ] (fun fields ->
  with_prim scope span C.PHeadList [ fields ] (fun ok_data ->
  with_prim scope span C.PTailList [ fields ] (fun tail ->
  with_prim scope span C.PHeadList [ tail ] (fun total_data ->
  with_prim scope span C.PUnIData [ ok_data ] (fun ok ->
  with_prim scope span C.PEq
    [ ok; Builder.integer span Z.one ]
    (fun b ->
      let* t = then_ total_data in
      let* e = else_ () in
      Ok (Builder.if_ span b t e))))))))

and dedup_count_sorted scope span loc reps lst k =
  (* General loop: runs only until the first ordered pair, then hands
     a lean established-direction loop the rest. Carries the previous
     key as Data. *)
  let loop = fresh scope "sorted_loop" in
  let self = fresh scope "sorted_self" in
  let prev = fresh scope "sorted_prev" in
  let acc = fresh scope "sorted_acc" in
  let rest = fresh scope "sorted_rest" in
  (* Established-direction loop: carries the previous key UNLISTED
     (one fewer unListData per step) and the forbidden tag (2 when
     ascending, 1 when descending), so each step is one compare, one
     tag test, and the bump. *)
  let ploop = fresh scope "sorted_ploop" in
  let pself = fresh scope "sorted_pself" in
  let pul = fresh scope "sorted_pul" in
  let prest = fresh scope "sorted_prest" in
  let pacc = fresh scope "sorted_pacc" in
  let bad = fresh scope "sorted_bad" in
  let* violated =
    ok_pair scope span (Builder.integer span Z.zero)
      (Builder.integer span Z.zero) (fun p -> Ok p)
  in
  let* pbody =
    with_prim scope span C.PNullList [ Builder.var span prest ]
      (fun is_null ->
      let* pdone =
        ok_pair scope span (Builder.integer span Z.one)
          (Builder.var span pacc) (fun p -> Ok p)
      in
      let* pstep =
        with_prim scope span C.PHeadList [ Builder.var span prest ] (fun h ->
        with_prim scope span C.PTailList [ Builder.var span prest ] (fun t ->
        let* bump =
          with_prim scope span C.PAdd
            [ Builder.var span pacc; Builder.integer span Z.one ]
            (fun b -> Ok b)
        in
        with_prim scope span C.PUnListData [ h ] (fun ulh ->
        let* tagterm =
          cmp_sorted_lists scope span loc reps (Builder.var span pul) ulh
        in
        let tagv = fresh scope "sort_ptag" in
        let* is_same =
          with_prim scope span C.PEq
            [ Builder.var span tagv; Builder.integer span Z.zero ]
            (fun b -> Ok b)
        in
        let* is_bad =
          with_prim scope span C.PEq
            [ Builder.var span tagv; Builder.var span bad ]
            (fun b -> Ok b)
        in
        let* go_same =
          Ok
            (Builder.app span (Builder.var span pself)
               [ ulh; t; Builder.var span pacc; Builder.var span bad ])
        in
        let* go =
          Ok
            (Builder.app span (Builder.var span pself)
               [ ulh; t; bump; Builder.var span bad ])
        in
        let* decided =
          Ok
            (Builder.if_ span is_same go_same
               (Builder.if_ span is_bad violated go))
        in
        Ok (Builder.let_ span tagv tagterm decided))))
      in
      Ok (Builder.if_ span is_null pdone pstep))
  in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span rest ] (fun is_null ->
    let* done_branch =
      ok_pair scope span (Builder.integer span Z.one) (Builder.var span acc)
        (fun p -> Ok p)
    in
    let* step_branch =
      with_prim scope span C.PHeadList [ Builder.var span rest ] (fun h ->
      with_prim scope span C.PTailList [ Builder.var span rest ] (fun t ->
      let* bump =
        with_prim scope span C.PAdd
          [ Builder.var span acc; Builder.integer span Z.one ]
          (fun b -> Ok b)
      in
      let* grecurse =
        Ok
          (Builder.app span (Builder.var span self)
             [ h; t; Builder.var span acc ])
      in
      let* enter_asc =
        with_prim scope span C.PUnListData [ h ] (fun ulh ->
          Ok
            (Builder.app span (Builder.var span ploop)
               [ ulh; t; bump; Builder.integer span (Z.of_int 2) ]))
      in
      let* enter_desc =
        with_prim scope span C.PUnListData [ h ] (fun ulh ->
          Ok
            (Builder.app span (Builder.var span ploop)
               [ ulh; t; bump; Builder.integer span Z.one ]))
      in
      let* tagterm =
        cmp_sorted_pair scope span loc reps (Builder.var span prev) h
      in
      let tagv = fresh scope "sort_gtag" in
      let* is_same =
        with_prim scope span C.PEq
          [ Builder.var span tagv; Builder.integer span Z.zero ]
          (fun b -> Ok b)
      in
      let* is_asc =
        with_prim scope span C.PEq
          [ Builder.var span tagv; Builder.integer span Z.one ]
          (fun b -> Ok b)
      in
      let* decided =
        Ok
          (Builder.if_ span is_same grecurse
             (Builder.if_ span is_asc enter_asc enter_desc))
      in
      Ok (Builder.let_ span tagv tagterm decided)))
    in
    Ok (Builder.if_ span is_null done_branch step_branch))
  in
  let* entry =
    with_prim scope span C.PNullList [ lst ] (fun is_null ->
    let* empty_branch =
      ok_pair scope span (Builder.integer span Z.one)
        (Builder.integer span Z.zero) (fun p -> Ok p)
    in
    let* nonempty_branch =
      with_prim scope span C.PHeadList [ lst ] (fun h0 ->
      with_prim scope span C.PTailList [ lst ] (fun t0 ->
        Ok
          (Builder.app span (Builder.var span loop)
             [ h0; t0; Builder.integer span Z.one ])))
    in
    Ok (Builder.if_ span is_null empty_branch nonempty_branch))
  in
  let* term =
    Ok
      (Builder.let_ span ploop
         (fix_app span
            (lambda pself
               (lambda pul
                  (lambda prest (lambda pacc (lambda bad pbody))))))
         (Builder.let_ span loop
            (fix_app span
               (lambda self
                  (lambda prev (lambda rest (lambda acc body)))))
            entry))
  in
  k term

and dedup_sum_sorted scope span loc reps lst k =
  let loop = fresh scope "sorted_sloop" in
  let self = fresh scope "sorted_sself" in
  let prev = fresh scope "sorted_sprev" in
  let acc = fresh scope "sorted_sacc" in
  let rest = fresh scope "sorted_srest" in
  let ploop = fresh scope "sorted_sploop" in
  let pself = fresh scope "sorted_spself" in
  let pul = fresh scope "sorted_spul" in
  let prest = fresh scope "sorted_sprest" in
  let pacc = fresh scope "sorted_spacc" in
  let bad = fresh scope "sorted_sbad" in
  let* violated =
    ok_pair scope span (Builder.integer span Z.zero)
      (Builder.integer span Z.zero) (fun p -> Ok p)
  in
  let elem_parts elem k' =
    with_prim scope span C.PUnListData [ elem ] (fun ul ->
    with_prim scope span C.PHeadList [ ul ] (fun key ->
    with_prim scope span C.PTailList [ ul ] (fun tl ->
    with_prim scope span C.PHeadList [ tl ] (fun value_data ->
    with_prim scope span C.PUnIData [ value_data ] (fun value ->
      k' key value)))))
  in
  let* pbody =
    with_prim scope span C.PNullList [ Builder.var span prest ]
      (fun is_null ->
      let* pdone =
        ok_pair scope span (Builder.integer span Z.one)
          (Builder.var span pacc) (fun p -> Ok p)
      in
      let* pstep =
        with_prim scope span C.PHeadList [ Builder.var span prest ] (fun h ->
        with_prim scope span C.PTailList [ Builder.var span prest ] (fun t ->
        elem_parts h (fun key value ->
        with_prim scope span C.PUnListData [ key ] (fun ukey ->
        let* bump =
          with_prim scope span C.PAdd
            [ Builder.var span pacc; value ]
            (fun b -> Ok b)
        in
        let* tagterm =
          cmp_sorted_lists scope span loc reps (Builder.var span pul) ukey
        in
        let stagv = fresh scope "sort_sptag" in
        let* is_same =
          with_prim scope span C.PEq
            [ Builder.var span stagv; Builder.integer span Z.zero ]
            (fun b -> Ok b)
        in
        let* is_bad =
          with_prim scope span C.PEq
            [ Builder.var span stagv; Builder.var span bad ]
            (fun b -> Ok b)
        in
        let* go_same =
          Ok
            (Builder.app span (Builder.var span pself)
               [ ukey; t; Builder.var span pacc; Builder.var span bad ])
        in
        let* go =
          Ok
            (Builder.app span (Builder.var span pself)
               [ ukey; t; bump; Builder.var span bad ])
        in
        let* decided =
          Ok
            (Builder.if_ span is_same go_same
               (Builder.if_ span is_bad violated go))
        in
        Ok (Builder.let_ span stagv tagterm decided)))))
      in
      Ok (Builder.if_ span is_null pdone pstep))
  in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span rest ]
      (fun is_null ->
      let* done_branch =
        ok_pair scope span (Builder.integer span Z.one)
          (Builder.var span acc) (fun p -> Ok p)
      in
      let* step_branch =
        with_prim scope span C.PHeadList [ Builder.var span rest ] (fun h ->
        with_prim scope span C.PTailList [ Builder.var span rest ] (fun t ->
        elem_parts h (fun key value ->
        let* bump =
          with_prim scope span C.PAdd
            [ Builder.var span acc; value ]
            (fun b -> Ok b)
        in
        let* grecurse =
          Ok
            (Builder.app span (Builder.var span self)
               [ key; t; Builder.var span acc ])
        in
        let* enter_asc =
          with_prim scope span C.PUnListData [ key ] (fun ukey ->
            Ok
              (Builder.app span (Builder.var span ploop)
                 [ ukey; t; bump; Builder.integer span (Z.of_int 2) ]))
        in
        let* enter_desc =
          with_prim scope span C.PUnListData [ key ] (fun ukey ->
            Ok
              (Builder.app span (Builder.var span ploop)
                 [ ukey; t; bump; Builder.integer span Z.one ]))
        in
        let* tagterm =
          cmp_sorted_pair scope span loc reps (Builder.var span prev) key
        in
        let tagv = fresh scope "sort_sgtag" in
        let* is_same =
          with_prim scope span C.PEq
            [ Builder.var span tagv; Builder.integer span Z.zero ]
            (fun b -> Ok b)
        in
        let* is_asc =
          with_prim scope span C.PEq
            [ Builder.var span tagv; Builder.integer span Z.one ]
            (fun b -> Ok b)
        in
        let* decided =
          Ok
            (Builder.if_ span is_same grecurse
               (Builder.if_ span is_asc enter_asc enter_desc))
        in
        Ok (Builder.let_ span tagv tagterm decided))))
      in
      Ok (Builder.if_ span is_null done_branch step_branch))
  in
  let* entry =
    with_prim scope span C.PNullList [ lst ] (fun is_null ->
    let* empty_branch =
      ok_pair scope span (Builder.integer span Z.one)
        (Builder.integer span Z.zero) (fun p -> Ok p)
    in
    let* nonempty_branch =
      with_prim scope span C.PHeadList [ lst ] (fun h0 ->
      with_prim scope span C.PTailList [ lst ] (fun t0 ->
      elem_parts h0 (fun key0 v0 ->
        Ok
          (Builder.app span (Builder.var span loop)
             [ key0; t0; v0 ]))))
    in
    Ok (Builder.if_ span is_null empty_branch nonempty_branch))
  in
  let* term =
    Ok
      (Builder.let_ span ploop
         (fix_app span
            (lambda pself
               (lambda pul
                  (lambda prest (lambda pacc (lambda bad pbody))))))
         (Builder.let_ span loop
            (fix_app span
               (lambda self
                  (lambda prev (lambda rest (lambda acc body)))))
            entry))
  in
  k term

(* Rehash a structured-key collect back to legacy blobs for the
   fallback path: navigate each key, unwrap its fields to natives,
   and run the established blob encoding. Only unsorted inputs pay
   this pass. *)
and reblob_count_fallback scope span loc reps lst k =
  let loop = fresh scope "reblob_loop" in
  let self = fresh scope "reblob_self" in
  let rest = fresh scope "reblob_rest" in
  let acc = fresh scope "reblob_acc" in
  let rec nav ul fields reps k =
    match reps with
    | [] -> k (List.rev fields)
    | rep :: rest_reps ->
        with_prim scope span C.PHeadList [ ul ] (fun h ->
        with_prim scope span C.PTailList [ ul ] (fun t ->
        let* native =
          match rep with
          | RBytes -> with_prim scope span C.PUnBData [ h ] (fun v -> Ok v)
          | RInt -> with_prim scope span C.PUnIData [ h ] (fun v -> Ok v)
          | RData -> Ok h
        in
        nav t ((rep, native) :: fields) rest_reps k))
  in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span rest ] (fun is_null ->
    let* step_branch =
      with_prim scope span C.PHeadList [ Builder.var span rest ] (fun h ->
      with_prim scope span C.PTailList [ Builder.var span rest ] (fun t ->
      with_prim scope span C.PUnListData [ h ] (fun ul ->
      nav ul [] reps (fun fields ->
          blob_of_fields scope span loc fields (fun blob ->
          with_prim scope span C.PMkCons
            [ blob; Builder.var span acc ]
            (fun consed ->
              Ok
                (Builder.app span (Builder.var span self)
                   [ t; consed ])))))))
    in
    Ok
      (Builder.if_ span is_null (Builder.var span acc) step_branch))
  in
  let* nil = mk_nil_data scope span in
  let* term =
    Ok
      (Builder.let_ span loop
         (fix_app span
            (lambda self (lambda rest (lambda acc body))))
         (Builder.app span (Builder.var span loop) [ lst; nil ]))
  in
  k term

(* Rehash a structured sum collect the same way, keeping each row's
   integer value alongside the rehashed blob in the established
   [sum_tag] element shape, so the fallback feeds the unchanged
   total path byte-identically. *)
and reblob_sum_fallback scope span loc reps lst k =
  let loop = fresh scope "reblob_sloop" in
  let self = fresh scope "reblob_sself" in
  let rest = fresh scope "reblob_srest" in
  let acc = fresh scope "reblob_sacc" in
  let rec nav ul fields reps k =
    match reps with
    | [] -> k (List.rev fields)
    | rep :: rest_reps ->
        with_prim scope span C.PHeadList [ ul ] (fun h ->
        with_prim scope span C.PTailList [ ul ] (fun t ->
        let* native =
          match rep with
          | RBytes -> with_prim scope span C.PUnBData [ h ] (fun v -> Ok v)
          | RInt -> with_prim scope span C.PUnIData [ h ] (fun v -> Ok v)
          | RData -> Ok h
        in
        nav t ((rep, native) :: fields) rest_reps k))
  in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span rest ] (fun is_null ->
    let* step_branch =
      with_prim scope span C.PHeadList [ Builder.var span rest ] (fun h ->
      with_prim scope span C.PTailList [ Builder.var span rest ] (fun t ->
      with_prim scope span C.PUnListData [ h ] (fun ul ->
      with_prim scope span C.PHeadList [ ul ] (fun key ->
      with_prim scope span C.PTailList [ ul ] (fun tl ->
      with_prim scope span C.PHeadList [ tl ] (fun value_data ->
      with_prim scope span C.PUnListData [ key ] (fun kul ->
      nav kul [] reps (fun fields ->
          blob_of_fields scope span loc fields (fun blob ->
          with_prim scope span C.PMkNilData [ Builder.unit span ]
            (fun nil ->
            with_prim scope span C.PMkCons [ value_data; nil ] (fun tail ->
            with_prim scope span C.PMkCons [ blob; tail ] (fun flds ->
            with_prim scope span C.PConstrData
              [ Builder.integer span sum_key_tag; flds ]
              (fun elem ->
                with_prim scope span C.PMkCons
                  [ elem; Builder.var span acc ]
                  (fun consed ->
                    Ok
                      (Builder.app span (Builder.var span self)
                         [ t; consed ])))))))))))))))
    in
    Ok
      (Builder.if_ span is_null (Builder.var span acc) step_branch))
  in
  let* nil = mk_nil_data scope span in
  let* term =
    Ok
      (Builder.let_ span loop
         (fix_app span
            (lambda self (lambda rest (lambda acc body))))
         (Builder.app span (Builder.var span loop) [ lst; nil ]))
  in
  k term

(* {1 Bottom-up Key_derived dedup (lane 94 r10: F10)} *)

(* Runs travel wrapped: a run is a [Data] list, but the queue holding
   runs is itself a [Data] list, whose elements must be Data (pluc
   checks [mkCons] element types). Each run is therefore one Constr
   Data cell ([constrData 0 run]); [unwrap_run] opens it with
   [unConstrData]/[sndPair] before merging or counting. The tag is
   never observed (wrapped runs never escape to Data positions). *)
and wrap_run scope span run k =
  with_prim scope span C.PConstrData
    [ Builder.integer span Z.zero; run ]
    (fun wrapped -> k wrapped)

and unwrap_run scope span wrapped k =
  with_prim scope span C.PUnConstrData [ wrapped ] (fun pr ->
      with_prim scope span C.PSndPair [ pr ] (fun run -> k run))

(* Order each adjacent pair of a Data list into runs:
   [x1;x2;x3;...] denotes [[y1;y1'];[y2;y2'];...] with y<=y' per pair
   by [lt] over [key_of] (an odd tail carries as a singleton run).
   This is the first merge level with no separate pass: pairing costs
   n/2 comparisons, and there is no split pass at all. The body holds
   one null test over the parameter; head and tail bind for the
   nonempty branch only (the walk-loop shape, which the backend keeps
   in the taken branch). *)
and pair_up scope span key_of lt seen k =
  let pair = fresh scope "pairup" in
  let (self, rest) = (fresh scope "pairup_self", fresh scope "pairup_rest") in
  let* nil = mk_nil_data scope span in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span rest ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span rest ] (fun h1 ->
              with_prim scope span C.PTailList [ Builder.var span rest ]
                (fun t1 ->
                  with_prim scope span C.PNullList [ t1 ] (fun t1_null ->
                      let* single =
                        with_prim scope span C.PMkCons [ h1; nil ] (fun one ->
                            wrap_run scope span one (fun wrapped ->
                                with_prim scope span C.PMkCons [ wrapped; nil ]
                                  (fun queued -> Ok queued)))
                      in
                      let* paired =
                        with_prim scope span C.PHeadList [ t1 ] (fun h2 ->
                            with_prim scope span C.PTailList [ t1 ] (fun t2 ->
                                let* k1 = key_of h1 in
                                let* k2 = key_of h2 in
                                let* less = lt k1 k2 in
                                let first = Builder.if_ span less h1 h2 in
                                let second = Builder.if_ span less h2 h1 in
                                with_prim scope span C.PMkCons [ second; nil ]
                                  (fun tail_one ->
                                    with_prim scope span C.PMkCons
                                      [ first; tail_one ] (fun pr ->
                                        wrap_run scope span pr
                                          (fun wrapped ->
                                            with_prim scope span C.PMkCons
                                              [ wrapped
                                              ; Builder.app span (C.TVar self)
                                                  [ t2 ] ]
                                              (fun c -> Ok c))))))
                      in
                      Ok (Builder.if_ span t1_null single paired))))
        in
        Ok (Builder.if_ span is_null nil nonempty))
  in
  k
    (Builder.let_ span pair
       (fix_app span (lambda self (lambda rest body)))
       (Builder.app span (Builder.var span pair) [ seen ]))

(* Merge adjacent pairs of sorted runs: [[a];[b];[c];...] denotes
   [merge a b; merge c d; ...] via the verified two-pointer
   [merge_seen] (an odd run carries unchanged). One bottom-up pass;
   no split and no per-node split closure. *)
and merge_pairs scope span key_of lt lists k =
  let pass = fresh scope "mergepairs" in
  let (self, rest) =
    (fresh scope "mergepairs_self", fresh scope "mergepairs_rest")
  in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span rest ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span rest ] (fun h1 ->
              with_prim scope span C.PTailList [ Builder.var span rest ]
                (fun t1 ->
                  with_prim scope span C.PNullList [ t1 ] (fun t1_null ->
                      let* carry = Ok (Builder.var span rest) in
                      let* merged =
                        with_prim scope span C.PHeadList [ t1 ] (fun h2 ->
                            with_prim scope span C.PTailList [ t1 ] (fun t2 ->
                                unwrap_run scope span h1 (fun u1 ->
                                    unwrap_run scope span h2 (fun u2 ->
                                        merge_seen scope span key_of lt u1 u2
                                          (fun m ->
                                            wrap_run scope span m
                                              (fun w ->
                                                with_prim scope span C.PMkCons
                                                  [ w
                                                  ; Builder.app span
                                                      (C.TVar self) [ t2 ] ]
                                                  (fun c -> Ok c)))))))
                      in
                      Ok (Builder.if_ span t1_null carry merged))))
        in
        Ok (Builder.if_ span is_null (Builder.var span rest) nonempty))
  in
  k
    (Builder.let_ span pass
       (fix_app span (lambda self (lambda rest body)))
       (Builder.app span (Builder.var span pass) [ lists ]))
(* Merge two blob-ordered Data lists, denoting the merged list.
   [key_of] extracts the compared blob of one element. *)
and merge_seen scope span key_of lt l1 l2 k =
  let merge = fresh scope "merge" in
  let (self, x, y) =
    (fresh scope "merge_self", fresh scope "merge_l", fresh scope "merge_r")
  in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span x ] (fun null1 ->
        let* right =
          with_prim scope span C.PNullList [ Builder.var span y ] (fun null2 ->
              let* merged =
                with_prim scope span C.PHeadList [ Builder.var span x ]
                  (fun h1 ->
                    with_prim scope span C.PTailList [ Builder.var span x ]
                      (fun t1 ->
                        with_prim scope span C.PHeadList [ Builder.var span y ]
                          (fun h2 ->
                            with_prim scope span C.PTailList
                              [ Builder.var span y ] (fun t2 ->
                                let* k1 = key_of h1 in
                                let* k2 = key_of h2 in
                                let* less = lt k1 k2 in
                                let sel =
                                  Builder.if_ span less h1 h2
                                in
                                let next_x =
                                  Builder.if_ span less t1
                                    (Builder.var span x)
                                in
                                let next_y =
                                  Builder.if_ span less
                                    (Builder.var span y) t2
                                in
                                with_prim scope span C.PMkCons
                                  [
                                    sel;
                                    Builder.app span (C.TVar self)
                                      [ next_x; next_y ];
                                  ]
                                  (fun c -> Ok c)))))
              in
              Ok (Builder.if_ span null2 (Builder.var span x) merged))
        in
        Ok (Builder.if_ span null1 (Builder.var span y) right))
  in
  k
    (Builder.let_ span merge
       (fix_app span (lambda self (lambda x (lambda y body))))
       (Builder.app span (Builder.var span merge) [ l1; l2 ]))

(* Repeat bottom-up passes until one or two runs remain: an empty
   input denotes zero; a single run is already sorted (the verified
   adjacent-run pass counts it); two runs merge with a run-counting
   final merge ([merge_count]) that never materializes the sorted
   list. Longer inputs narrow by one [merge_pairs] pass per step, so
   the number of runs at least halves per pass and the loop
   terminates. Counts compare blobs by [lt_blob]; the single-run
   landing reuses the verified [dedup_count]. *)
and narrow_count scope span eq lists k =
  let narrow = fresh scope "narrowcount" in
  let (self, rest) =
    (fresh scope "narrowcount_self", fresh scope "narrowcount_rest")
  in
  let* zero = Ok (Builder.integer span Z.zero) in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span rest ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span rest ] (fun h1 ->
              with_prim scope span C.PTailList [ Builder.var span rest ]
                (fun t1 ->
                  with_prim scope span C.PNullList [ t1 ] (fun t1_null ->
                      let* single =
                        unwrap_run scope span h1 (fun u ->
                            dedup_count scope span eq u (fun c -> Ok c))
                      in
                      let* two_or_more =
                        with_prim scope span C.PHeadList [ t1 ] (fun h2 ->
                            with_prim scope span C.PTailList [ t1 ] (fun t2 ->
                                with_prim scope span C.PNullList [ t2 ]
                                  (fun t2_null ->
                                    let* fused =
                                      unwrap_run scope span h1 (fun u1 ->
                                          unwrap_run scope span h2
                                            (fun u2 ->
                                              merge_count scope span u1 u2
                                                (fun c -> Ok c)))
                                    in
                                    let* stepped =
                                      merge_pairs scope span
                                        (fun elem -> Ok elem)
                                        (fun k1 k2 ->
                                          lt_blob scope span k1 k2)
                                        (Builder.var span rest)
                                        (fun more ->
                                          Ok
                                            (Builder.app span (C.TVar self)
                                               [ more ]))
                                    in
                                    Ok
                                      (Builder.if_ span t2_null fused
                                         stepped))))
                      in
                      Ok (Builder.if_ span t1_null single two_or_more))))
        in
        Ok (Builder.if_ span is_null zero nonempty))
  in
  k
    (Builder.let_ span narrow
       (fix_app span (lambda self (lambda rest body)))
       (Builder.app span (Builder.var span narrow) [ lists ]))

(* Repeat bottom-up passes until one or two runs remain: an empty
   input denotes zero; a single run is already sorted (the verified
   adjacent-run pass totals it); two runs merge with a run-totaling
   final merge ([merge_total]) that never materializes the sorted
   list. The single-run landing reuses the verified [dedup_sum]. *)
and narrow_sum scope span lists k =
  let narrow = fresh scope "narrowsum" in
  let (self, rest) =
    (fresh scope "narrowsum_self", fresh scope "narrowsum_rest")
  in
  let* zero = Ok (Builder.integer span Z.zero) in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span rest ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span rest ] (fun h1 ->
              with_prim scope span C.PTailList [ Builder.var span rest ]
                (fun t1 ->
                  with_prim scope span C.PNullList [ t1 ] (fun t1_null ->
                      let* single =
                        unwrap_run scope span h1 (fun u ->
                            dedup_sum scope span u (fun c -> Ok c))
                      in
                      let* two_or_more =
                        with_prim scope span C.PHeadList [ t1 ] (fun h2 ->
                            with_prim scope span C.PTailList [ t1 ] (fun t2 ->
                                with_prim scope span C.PNullList [ t2 ]
                                  (fun t2_null ->
                                    let* fused =
                                      unwrap_run scope span h1 (fun u1 ->
                                          unwrap_run scope span h2
                                            (fun u2 ->
                                              merge_total scope span u1 u2
                                                (fun c -> Ok c)))
                                    in
                                    let* stepped =
                                      merge_pairs scope span
                                        (fun elem ->
                                          sum_elem_parts scope span elem
                                            (fun blob _ -> Ok blob))
                                        (fun k1 k2 ->
                                          lt_blob scope span k1 k2)
                                        (Builder.var span rest)
                                        (fun more ->
                                          Ok
                                            (Builder.app span (C.TVar self)
                                               [ more ]))
                                    in
                                    Ok
                                      (Builder.if_ span t2_null fused
                                         stepped))))
                      in
                      Ok (Builder.if_ span t1_null single two_or_more))))
        in
        Ok (Builder.if_ span is_null zero nonempty))
  in
  k
    (Builder.let_ span narrow
       (fix_app span (lambda self (lambda rest body)))
       (Builder.app span (Builder.var span narrow) [ lists ]))

(* Count the runs of one sorted list continuing a previous blob: the
   single-list drain used when a fused merge exhausts one side. *)
and count_rest scope span eq prev rest acc k =
  let loop = fresh scope "countrest" in
  let (self, p, r, a) =
    ( fresh scope "countrest_self",
      fresh scope "countrest_prev",
      fresh scope "countrest_rest",
      fresh scope "countrest_acc" )
  in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span r ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span r ] (fun h ->
              with_prim scope span C.PTailList [ Builder.var span r ] (fun t ->
                  let* same = eq (Builder.var span p) h in
                  let* bumped =
                    with_prim scope span C.PAdd
                      [ Builder.integer span Z.one; Builder.var span a ]
                      (fun c -> Ok c)
                  in
                  let* acc' = Ok (Builder.if_ span same (Builder.var span a) bumped) in
                  Ok
                    (Builder.app span (C.TVar self)
                       [ h; t; acc' ])))
        in
        Ok (Builder.if_ span is_null (Builder.var span a) nonempty))
  in
  k
    (Builder.let_ span loop
       (fix_app span
          (lambda self (lambda p (lambda r (lambda a body)))))
       (Builder.app span (Builder.var span loop) [ prev; rest; acc ]))

(* Total the first-of-run values of one sorted [blob; value] list
   continuing a previous blob: the single-list drain used when a fused
   merge exhausts one side. *)
and total_rest scope span prev rest total k =
  let loop = fresh scope "totalrest" in
  let (self, p, r, tot) =
    ( fresh scope "totalrest_self",
      fresh scope "totalrest_prev",
      fresh scope "totalrest_rest",
      fresh scope "totalrest_total" )
  in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span r ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span r ] (fun h ->
              with_prim scope span C.PTailList [ Builder.var span r ] (fun t ->
                  sum_elem_parts scope span h (fun b1 v ->
                      let* same = eq_blob scope span (Builder.var span p) b1 in
                      let* added =
                        with_prim scope span C.PAdd
                          [ v; Builder.var span tot ]
                          (fun c -> Ok c)
                      in
                      let* total' =
                        Ok (Builder.if_ span same (Builder.var span tot) added)
                      in
                      Ok
                        (Builder.app span (C.TVar self) [ b1; t; total' ]))))
        in
        Ok (Builder.if_ span is_null (Builder.var span tot) nonempty))
  in
  k
    (Builder.let_ span loop
       (fix_app span
          (lambda self (lambda p (lambda r (lambda tot body)))))
       (Builder.app span (Builder.var span loop) [ prev; rest; total ]))

(* Fused final merge for counts: two sorted runs denote their
   distinct-blob count without materializing the merged list.
   Empty-safe: a wholly empty side falls back to the verified
   single-run pass (nothing emitted yet, so no run adjusts). Otherwise
   the first emission primes the loop: the smaller head opens the
   count at 1 (on equality either side emits once and both advance).
   The loop carries the previous blob; a new blob bumps the count.
   Equal heads advance both sides without bumping. *)
and merge_count scope span l1 l2 k =
  let loop = fresh scope "mergecount" in
  let (self, prev, r1, r2, acc) =
    ( fresh scope "mergecount_self",
      fresh scope "mergecount_prev",
      fresh scope "mergecount_r1",
      fresh scope "mergecount_r2",
      fresh scope "mergecount_acc" )
  in
  let* loop_body =
    with_prim scope span C.PNullList [ Builder.var span r1 ] (fun null1 ->
        let* drain1 =
          count_rest scope span
            (fun x y -> eq_blob scope span x y)
            (Builder.var span prev) (Builder.var span r2)
            (Builder.var span acc)
            (fun c -> Ok c)
        in
        let* live1 =
          with_prim scope span C.PNullList [ Builder.var span r2 ]
            (fun null2 ->
              let* drain2 =
                count_rest scope span
                  (fun x y -> eq_blob scope span x y)
                  (Builder.var span prev) (Builder.var span r1)
                  (Builder.var span acc)
                  (fun c -> Ok c)
              in
              let* step =
                with_prim scope span C.PHeadList [ Builder.var span r1 ]
                  (fun h1 ->
                    with_prim scope span C.PTailList [ Builder.var span r1 ]
                      (fun t1 ->
                        with_prim scope span C.PHeadList
                          [ Builder.var span r2 ] (fun h2 ->
                            with_prim scope span C.PTailList
                              [ Builder.var span r2 ] (fun t2 ->
                                let* less12 =
                                  lt_blob scope span h1 h2
                                in
                                let* take1 =
                                  let* same =
                                    eq_blob scope span
                                      (Builder.var span prev) h1
                                  in
                                  let* bumped =
                                    with_prim scope span C.PAdd
                                      [ Builder.integer span Z.one
                                      ; Builder.var span acc ]
                                      (fun c -> Ok c)
                                  in
                                  let* acc' =
                                    Ok
                                      (Builder.if_ span same
                                         (Builder.var span acc) bumped)
                                  in
                                  Ok
                                    (Builder.app span (C.TVar self)
                                       [ h1; t1; Builder.var span r2; acc' ])
                                in
                                let* take12 =
                                  let* less21 =
                                    lt_blob scope span h2 h1
                                  in
                                  let* take2 =
                                    let* same =
                                      eq_blob scope span
                                        (Builder.var span prev) h2
                                    in
                                    let* bumped =
                                      with_prim scope span C.PAdd
                                        [ Builder.integer span Z.one
                                        ; Builder.var span acc ]
                                        (fun c -> Ok c)
                                    in
                                    let* acc' =
                                      Ok
                                        (Builder.if_ span same
                                           (Builder.var span acc) bumped)
                                    in
                                    Ok
                                      (Builder.app span (C.TVar self)
                                         [ h2
                                         ; Builder.var span r1
                                         ; t2
                                         ; acc' ])
                                  in
                                  let* eq_take =
                                    let* same =
                                      eq_blob scope span
                                        (Builder.var span prev) h1
                                    in
                                    let* bumped =
                                      with_prim scope span C.PAdd
                                        [ Builder.integer span Z.one
                                        ; Builder.var span acc ]
                                        (fun c -> Ok c)
                                    in
                                    let* acc' =
                                      Ok
                                        (Builder.if_ span same
                                           (Builder.var span acc) bumped)
                                    in
                                    Ok
                                      (Builder.app span (C.TVar self)
                                         [ h1; t1; t2; acc' ])
                                  in
                                  Ok
                                    (Builder.if_ span less21 take2 eq_take)
                                in
                                Ok (Builder.if_ span less12 take1 take12)))))
              in
              Ok (Builder.if_ span null2 drain2 step))
        in
        Ok (Builder.if_ span null1 drain1 live1))
  in
  let* entry =
    with_prim scope span C.PNullList [ l1 ] (fun null1 ->
        let* empty1 =
          with_prim scope span C.PNullList [ l2 ] (fun null2 ->
              let* zero = Ok (Builder.integer span Z.zero) in
              let* side2 = dedup_count scope span
                (fun x y -> eq_blob scope span x y) l2 (fun c -> Ok c) in
              Ok (Builder.if_ span null2 zero side2))
        in
        let* live1 =
          with_prim scope span C.PNullList [ l2 ] (fun null2 ->
              let* side1 = dedup_count scope span
                (fun x y -> eq_blob scope span x y) l1 (fun c -> Ok c) in
              let* prime =
                with_prim scope span C.PHeadList [ l1 ] (fun h1 ->
                    with_prim scope span C.PTailList [ l1 ] (fun t1 ->
                        with_prim scope span C.PHeadList [ l2 ] (fun h2 ->
                            with_prim scope span C.PTailList [ l2 ]
                              (fun t2 ->
                                let* less12 = lt_blob scope span h1 h2 in
                                let* prime1 =
                                  Ok
                                    (Builder.app span (C.TVar loop)
                                       [ h1; t1; l2
                                       ; Builder.integer span Z.one ])
                                in
                                let* prime12 =
                                  let* less21 = lt_blob scope span h2 h1 in
                                  let* prime2 =
                                    Ok
                                      (Builder.app span (C.TVar loop)
                                         [ h2; l1; t2
                                         ; Builder.integer span Z.one ])
                                  in
                                  let* prime_eq =
                                    Ok
                                      (Builder.app span (C.TVar loop)
                                         [ h1; t1; t2
                                         ; Builder.integer span Z.one ])
                                  in
                                  Ok
                                    (Builder.if_ span less21 prime2 prime_eq)
                                in
                                Ok (Builder.if_ span less12 prime1 prime12)))))
              in
              Ok (Builder.if_ span null2 side1 prime))
        in
        Ok (Builder.if_ span null1 empty1 live1))
  in
  k
    (Builder.let_ span loop
       (fix_app span
          (lambda self
             (lambda prev
                (lambda r1 (lambda r2 (lambda acc loop_body))))))
       entry)

(* Fused final merge for sums: two sorted [blob; value] runs denote
   their first-of-run total without materializing the merged list.
   Empty-safe like [merge_count]. The first emission primes the total
   with its value (on equality either value: identical heads carry
   identical values, entry-bound sums a constant). A new blob adds its
   value; equal heads advance both sides without adding. *)
and merge_total scope span l1 l2 k =
  let loop = fresh scope "mergetotal" in
  let (self, prev, r1, r2, total) =
    ( fresh scope "mergetotal_self",
      fresh scope "mergetotal_prev",
      fresh scope "mergetotal_r1",
      fresh scope "mergetotal_r2",
      fresh scope "mergetotal_total" )
  in
  let* loop_body =
    with_prim scope span C.PNullList [ Builder.var span r1 ] (fun null1 ->
        let* drain1 =
          total_rest scope span (Builder.var span prev)
            (Builder.var span r2) (Builder.var span total) (fun c -> Ok c)
        in
        let* live1 =
          with_prim scope span C.PNullList [ Builder.var span r2 ]
            (fun null2 ->
              let* drain2 =
                total_rest scope span (Builder.var span prev)
                  (Builder.var span r1) (Builder.var span total)
                  (fun c -> Ok c)
              in
              let* step =
                with_prim scope span C.PHeadList [ Builder.var span r1 ]
                  (fun h1 ->
                    with_prim scope span C.PTailList [ Builder.var span r1 ]
                      (fun t1 ->
                        with_prim scope span C.PHeadList
                          [ Builder.var span r2 ] (fun h2 ->
                            with_prim scope span C.PTailList
                              [ Builder.var span r2 ] (fun t2 ->
                                sum_elem_parts scope span h1 (fun b1 v1 ->
                                    sum_elem_parts scope span h2
                                      (fun b2 v2 ->
                                        let* less12 =
                                          lt_blob scope span b1 b2
                                        in
                                        let* take1 =
                                          let* same =
                                            eq_blob scope span
                                              (Builder.var span prev) b1
                                          in
                                          let* added =
                                            with_prim scope span C.PAdd
                                              [ v1; Builder.var span total ]
                                              (fun c -> Ok c)
                                          in
                                          let* total' =
                                            Ok
                                              (Builder.if_ span same
                                                 (Builder.var span total)
                                                 added)
                                          in
                                          Ok
                                            (Builder.app span (C.TVar self)
                                               [ b1
                                               ; t1
                                               ; Builder.var span r2
                                               ; total' ])
                                        in
                                        let* take12 =
                                          let* less21 =
                                            lt_blob scope span b2 b1
                                          in
                                          let* take2 =
                                            let* same =
                                              eq_blob scope span
                                                (Builder.var span prev) b2
                                            in
                                            let* added =
                                              with_prim scope span C.PAdd
                                                [ v2; Builder.var span total ]
                                                (fun c -> Ok c)
                                            in
                                            let* total' =
                                              Ok
                                                (Builder.if_ span same
                                                   (Builder.var span total)
                                                   added)
                                            in
                                            Ok
                                              (Builder.app span (C.TVar self)
                                                 [ b2
                                                 ; Builder.var span r1
                                                 ; t2
                                                 ; total' ])
                                          in
                                          let* eq_take =
                                            let* same =
                                              eq_blob scope span
                                                (Builder.var span prev) b1
                                            in
                                            let* added =
                                              with_prim scope span C.PAdd
                                                [ v1; Builder.var span total ]
                                                (fun c -> Ok c)
                                            in
                                            let* total' =
                                              Ok
                                                (Builder.if_ span same
                                                   (Builder.var span total)
                                                   added)
                                            in
                                            Ok
                                              (Builder.app span (C.TVar self)
                                                 [ b1; t1; t2; total' ])
                                          in
                                          Ok
                                            (Builder.if_ span less21 take2
                                               eq_take)
                                        in
                                        Ok
                                          (Builder.if_ span less12 take1
                                             take12)))))))
              in
              Ok (Builder.if_ span null2 drain2 step))
        in
        Ok (Builder.if_ span null1 drain1 live1))
  in
  let* entry =
    with_prim scope span C.PNullList [ l1 ] (fun null1 ->
        let* empty1 =
          with_prim scope span C.PNullList [ l2 ] (fun null2 ->
              let* zero = Ok (Builder.integer span Z.zero) in
              let* side2 = dedup_sum scope span l2 (fun c -> Ok c) in
              Ok (Builder.if_ span null2 zero side2))
        in
        let* live1 =
          with_prim scope span C.PNullList [ l2 ] (fun null2 ->
              let* side1 = dedup_sum scope span l1 (fun c -> Ok c) in
              let* prime =
                with_prim scope span C.PHeadList [ l1 ] (fun h1 ->
                    with_prim scope span C.PTailList [ l1 ] (fun t1 ->
                        sum_elem_parts scope span h1 (fun b1 v1 ->
                            with_prim scope span C.PHeadList [ l2 ]
                              (fun h2 ->
                                with_prim scope span C.PTailList [ l2 ]
                                  (fun t2 ->
                                    sum_elem_parts scope span h2
                                      (fun b2 v2 ->
                                        let* less12 =
                                          lt_blob scope span b1 b2
                                        in
                                        let* prime1 =
                                          Ok
                                            (Builder.app span (C.TVar loop)
                                               [ b1; t1; l2; v1 ])
                                        in
                                        let* prime12 =
                                          let* less21 =
                                            lt_blob scope span b2 b1
                                          in
                                          let* prime2 =
                                            Ok
                                              (Builder.app span (C.TVar loop)
                                                 [ b2; l1; t2; v2 ])
                                          in
                                          let* prime_eq =
                                            Ok
                                              (Builder.app span (C.TVar loop)
                                                 [ b1; t1; t2; v1 ])
                                          in
                                          Ok
                                            (Builder.if_ span less21 prime2
                                               prime_eq)
                                        in
                                        Ok
                                          (Builder.if_ span less12 prime1
                                             prime12)))))))
              in
              Ok (Builder.if_ span null2 side1 prime))
        in
        Ok (Builder.if_ span null1 empty1 live1))
  in
  k
    (Builder.let_ span loop
       (fix_app span
          (lambda self
             (lambda prev
                (lambda r1 (lambda r2 (lambda total loop_body))))))
       entry)

(* Count distinct adjacent runs of a blob-ordered list. The loop
   carries the previous blob, so the body holds one null test and
   only looks at the head: equal neighbours keep the count, a new
   blob bumps it. Head and tail bind for the nonempty branch only
   (the walk-loop shape). *)
and dedup_count scope span eq sorted k =
  let loop = fresh scope "dedup_count" in
  let (self, prev, rest, acc) =
    ( fresh scope "dedup_count_self",
      fresh scope "dedup_count_prev",
      fresh scope "dedup_count_rest",
      fresh scope "dedup_count_acc" )
  in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span rest ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span rest ] (fun h ->
              with_prim scope span C.PTailList [ Builder.var span rest ]
                (fun t ->
                  let* same = eq (Builder.var span prev) h in
                  let* bumped =
                    with_prim scope span C.PAdd
                      [ Builder.integer span Z.one; Builder.var span acc ]
                      (fun c -> Ok c)
                  in
                  let* acc' =
                    Ok (Builder.if_ span same (Builder.var span acc) bumped)
                  in
                  Ok
                    (Builder.app span (C.TVar self)
                       [ h; t; acc' ])))
        in
        Ok (Builder.if_ span is_null (Builder.var span acc) nonempty))
  in
  let* one = Ok (Builder.integer span Z.one) in
  let* zero = Ok (Builder.integer span Z.zero) in
  let* counted =
    with_prim scope span C.PNullList [ sorted ] (fun empty ->
        let* nonempty =
          with_prim scope span C.PHeadList [ sorted ] (fun h0 ->
              with_prim scope span C.PTailList [ sorted ] (fun t0 ->
                  Ok
                    (Builder.app span (Builder.var span loop)
                       [ h0; t0; one ])))
        in
        Ok (Builder.if_ span empty zero nonempty))
  in
  k
    (Builder.let_ span loop
       (fix_app span
          (lambda self (lambda prev (lambda rest (lambda acc body)))))
       counted)

(* Total first-of-run values of a blob-ordered [blob; value] list.
   The loop carries the previous blob, so the body holds one null
   test and only looks at the head: equal neighbours keep the total,
   a new blob adds its value. Head and tail bind for the nonempty
   branch only (the walk-loop shape). *)
and dedup_sum scope span sorted k =
  let loop = fresh scope "dedup_sum" in
  let (self, prev, rest, total) =
    ( fresh scope "dedup_sum_self",
      fresh scope "dedup_sum_prev",
      fresh scope "dedup_sum_rest",
      fresh scope "dedup_sum_total" )
  in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span rest ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span rest ] (fun h ->
              with_prim scope span C.PTailList [ Builder.var span rest ]
                (fun t ->
                  sum_elem_parts scope span h (fun b1 v ->
                      let* same = eq_blob scope span (Builder.var span prev) b1 in
                      let* added =
                        with_prim scope span C.PAdd
                          [ v; Builder.var span total ]
                          (fun c -> Ok c)
                      in
                      let* total' =
                        Ok (Builder.if_ span same (Builder.var span total) added)
                      in
                      Ok
                        (Builder.app span (C.TVar self) [ b1; t; total' ]))))
        in
        Ok (Builder.if_ span is_null (Builder.var span total) nonempty))
  in
  let* zero = Ok (Builder.integer span Z.zero) in
  let* totalled =
    with_prim scope span C.PNullList [ sorted ] (fun empty ->
        let* nonempty =
          with_prim scope span C.PHeadList [ sorted ] (fun h0 ->
              with_prim scope span C.PTailList [ sorted ] (fun t0 ->
                  sum_elem_parts scope span h0 (fun b0 v0 ->
                      Ok
                        (Builder.app span (Builder.var span loop)
                           [ b0; t0; v0 ]))))
        in
        Ok (Builder.if_ span empty zero nonempty))
  in
  k
    (Builder.let_ span loop
       (fix_app span
          (lambda self (lambda prev (lambda rest (lambda total body)))))
       totalled)

(* Finish one Data list fold: count the seen-set elements. *)
and count_length scope (span : Builder.span) seen k =
  let loop = fresh scope "count_len" in
  let self = fresh scope "count_len_self" in
  let rest = fresh scope "count_len_rest" in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span rest ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PTailList [ Builder.var span rest ] (fun tail ->
              with_prim scope span C.PAdd
                [
                  Builder.integer span Z.one;
                  Builder.app span (C.TVar self) [ tail ];
                ]
                (fun total -> Ok total))
        in
        Ok (Builder.if_ span is_null (Builder.integer span Z.zero) nonempty))
  in
  k
    (Builder.let_ span loop
       (fix_app span (lambda self (lambda rest body)))
       (Builder.app span (Builder.var span loop) [ seen ]))

(* Finish one Data list fold: total the value field of each distinct
   sum key. Keys are homogeneous by construction, so the tag and the
   tail fields need no check. *)
and sum_keys scope (span : Builder.span) seen k =
  let loop = fresh scope "sum_keys" in
  let self = fresh scope "sum_self" in
  let rest = fresh scope "sum_rest" in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span rest ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span rest ] (fun head ->
              with_prim scope span C.PTailList [ Builder.var span rest ] (fun tail ->
                  with_prim scope span C.PUnConstrData [ head ] (fun pair ->
                      with_prim scope span C.PSndPair [ pair ] (fun fields ->
                          with_prim scope span C.PHeadList [ fields ]
                            (fun value_data ->
                              with_prim scope span C.PUnIData [ value_data ]
                                (fun amount ->
                                  with_prim scope span C.PAdd
                                    [
                                      amount;
                                      Builder.app span (C.TVar self) [ tail ];
                                    ]
                                    (fun total -> Ok total)))))))
        in
        Ok (Builder.if_ span is_null (Builder.integer span Z.zero) nonempty))
  in
  k
    (Builder.let_ span loop
       (fix_app span (lambda self (lambda rest body)))
       (Builder.app span (Builder.var span loop) [ seen ]))

(* {1 The single Set fold} *)

(* What one count/sum leaf keys by. A wildcard actual is a value the
   caller does not read but the callee must join on, instead of matching
   everything vacuously; [Locked_lower_common.freshen_wildcards]
   freshens it per call at the fold call sites below and inside
   [inline_prefix] itself, so every mode and inlining path joins the
   same way (ADDENDUM 13(2)). Wildcards at In positions never reach
   lowering (the checker refuses them). *)
(* Marker needs no identity: the fold
   threads an integer counter (there is no seen-set and no membership
   test) exactly when counting every derivation is the Set count, i.e.
   derivations are provably distinct (ledger-distinct input rows,
   provenance-free emptiness, or the static pairwise-distinct
   analysis). Otherwise the full key dedups: a derived relation
   (K_declared/K_defined) keys by its head tuple alone, matching the
   reference Set semantics (walk rows are provenance, not identity);
   the direct imported relation keys by its walk rows alone. *)
type leaf_key =
  | Key_marker
  | Key_derived
  | Key_direct

(* Actuals the caller bound before the fold (In-mode values such as
   TxInfo) are constant under it: they cannot distinguish derivations
   and stay out of the key, so the membership test never compares them
   (F4(d): CU-032's fee must not grow with unrelated outputs). *)
let drop_entry_consts entry_bound actuals =
  List.filter
    (function
      | T.A_var name -> Option.is_none (resolve_binding entry_bound name)
      | _ -> true)
    actuals

let rec enum_goals scope (goals : T.goal list) bound mode seen rowkey
    (leaf : leaf_k) : (C.term, error) result =
  match goals with
  | [] -> leaf bound seen rowkey
  | goal :: rest -> enum_goal scope goal rest bound mode seen rowkey leaf

and enum_goal scope (goal : T.goal) rest bound mode seen rowkey leaf =
  let cont bound' mode' seen' rowkey' =
    enum_goals scope rest bound' mode' seen' rowkey' leaf
  in
  match goal with
  | T.G_compare { left; op; right; span } ->
      lower_compare scope ~mode (loc_of_span span) span bound left op right
        (fun bound' -> cont bound' mode seen rowkey)
  | T.G_equal { left; right; span } ->
      lower_equal scope ~mode (loc_of_span span) span bound left right
        (fun bound' -> cont bound' mode seen rowkey)
  | T.G_not { inner; span; var_spans } ->
      let* () =
        check_grouping_bound bound ~kind:`Not ~inner ~var_spans ~rest
      in
      lower_negation scope ~mode (loc_of_span span) span bound
        ~inner
        (fun bound' -> cont bound' mode seen rowkey)
  | T.G_aggregate { aggregate = "sum"; inner; value; result; span; var_spans } ->
      let* () =
        check_grouping_bound bound ~kind:`Sum ~inner ~var_spans ~rest
      in
      lower_sum scope (loc_of_span span) span bound ~inner ~value
        ~result ~mode
        (fun bound' -> cont bound' mode seen rowkey)
  | T.G_aggregate { aggregate = "count"; inner; result; span; var_spans; _ } ->
      let* () =
        check_grouping_bound bound ~kind:`Count ~inner ~var_spans ~rest
      in
      lower_count scope (loc_of_span span) span bound ~inner ~result
        ~mode
        (fun bound' -> cont bound' mode seen rowkey)
  | T.G_aggregate { aggregate; span; _ } ->
      lower_error span
        (Printf.sprintf "cannot lower: unknown aggregate `%s`" aggregate)
  | T.G_call { name; arity; args; kind; span } -> (
      let builder_span = loc_of_span span in
      (* Lane 94 r20 (review r18 B1): the call-site half of the
         late-binding check runs here, where the goals after the call
         are in scope (on the original actuals: a freshened wildcard
         has no later binder). *)
      let* () = check_call_order scope bound goal rest in
      let args = freshen_wildcards scope span args in
      match kind with
      | T.K_imported signature ->
          enum_imported scope builder_span span bound mode name
            arity args signature rest seen rowkey leaf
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
              lower_param_call scope ~mode builder_span span bound name binder
                value_type args
                (fun bound' -> cont bound' mode seen rowkey))
      | T.K_declared _ | T.K_defined ->
          enum_helper scope builder_span span bound mode name arity
            args rest seen rowkey leaf)

and enum_imported scope (span : Builder.span) (loc : Syntax.span)
    bound mode name arity actuals (signature : Locked_core.signature) rest seen
    rowkey leaf =
  match List.assoc_opt (name, arity) scope.libraries with
  | Some clauses ->
      enum_call_clauses scope span loc bound mode
        ~owned_reader:(owned_endpoint_reader name)
        clauses actuals rest seen rowkey leaf
  | None -> (
      (* G7 (lane 91): program-level `:- primitive` wirings lower
         through their builtin, as in lower_imported. *)
      match List.assoc_opt (name, arity) scope.user_primitives with
      | Some builtin -> (
          match Locked_primitive.of_string builtin with
          | Some primitive ->
              enum_primitive scope span loc bound mode primitive name
                arity actuals signature rest seen rowkey leaf
          | None ->
              lower_error loc
                (Printf.sprintf "cannot lower: unknown user builtin `%s`" builtin))
      | None -> (
          match Locked_schema.find_primitive scope.env name with
          | Some builtin ->
              enum_primitive scope span loc bound mode builtin name
                arity actuals signature rest seen rowkey leaf
          | None ->
              lower_error loc
                (Printf.sprintf "cannot lower: goal `%s/%d` lowers with its M3 family"
                   name arity)))

and enum_helper scope (span : Builder.span) (loc : Syntax.span)
    bound mode name arity actuals rest seen rowkey leaf =
  match List.assoc_opt (name, arity) scope.helpers with
  | None | Some [] -> Ok seen
  | Some clauses ->
      enum_call_clauses scope span loc bound mode
        ~owned_reader:false clauses actuals rest seen rowkey leaf

(* Enumerate one call's clauses in source order, each to exhaustion,
   threading the one seen-set. A single clause runs straight through.
   A multi-clause call lowers the join continuation ONCE as a let-bound
   lambda over the threaded state, applied at each alternative, so the
   continuation appears once no matter how the alternatives nest. *)
and enum_call_clauses scope (span : Builder.span)
    (loc : Syntax.span) bound mode ~owned_reader (clauses : T.clause list)
    actuals rest seen rowkey leaf =
  match clauses with
  | [] -> Ok seen
  | [ clause ] ->
      (* F6: a failing test after a single-clause helper must skip the
         current derivation, not erase every derivation counted so far:
         lower the goals after the call under the threaded state (as the
         multi-clause arm repoints per alternative), so a miss yields the
         current seen-set and the enclosing walk continues with it. *)
      let alt_leaf bound' seen' rowkey' =
        enum_goals scope rest bound' (repoint mode seen' seen') seen' rowkey'
          leaf
      in
      enum_clause scope span loc bound mode ~owned_reader clause
        actuals seen rowkey alt_leaf
  | _ :: _ :: _ ->
      let seen_p = fresh scope "k_seen" in
      let row_p = fresh scope "k_row" in
      let k_name = fresh scope "k_join" in
      let param_names =
        List.sort_uniq String.compare
          (List.filter_map
             (function
               | T.A_var name when resolve_binding bound name = None -> Some name
               | _ -> None)
             actuals)
      in
      let fv_names =
        List.map (fun name -> (name, fresh scope "k_v")) param_names
      in
      let rep_table : (string * rep) list ref = ref [] in
      (* Join parameters left unbound by some alternative. A parameter
         never bound on any path stays unbound (N1): with no goals left
         after the call, nothing reads it, and the leaf counts every
         path. A parameter bound on some paths but not others keeps the
         refusal below. *)
      let unbound_seen : string list ref = ref [] in
      let note_reps bound' =
        List.iter
          (fun (name, _) ->
            match resolve_binding bound' name with
            | None -> ()
            | Some (rep, _) -> (
                match List.assoc_opt name !rep_table with
                | None -> rep_table := (name, rep) :: !rep_table
                | Some recorded ->
                    if recorded <> rep then
                      raise
                        (Failure
                           (Printf.sprintf
                              "cannot lower: `%s` changes representation across \
                               `%s/%d` alternatives"
                              name (List.hd clauses).T.head_name
                              (List.hd clauses).T.head_arity))))
          fv_names
      in
      let apply_k bound' seen' rowkey' =
        (try
           note_reps bound';
           Ok ()
         with Failure message -> lower_error loc message)
        |> fun noted ->
        let* () = noted in
        let* terms =
          List.fold_left
            (fun result (name, _) ->
              let* terms = result in
              match resolve_binding bound' name with
              | None ->
                  if rest <> [] then
                    lower_error loc
                      (Printf.sprintf
                         "cannot lower: `%s` is not bound on every path \
                          through the join"
                         name)
                  else (
                    if not (List.mem name !unbound_seen) then
                      unbound_seen := name :: !unbound_seen;
                    Ok (Builder.unit span :: terms))
              | Some (_, term) -> Ok (term :: terms))
            (Ok []) fv_names
        in
        Ok
          (Builder.app span (Builder.var span k_name)
             (seen' :: rowkey' :: List.rev terms))
      in
      let rec seq_alts state = function
        | [] -> Ok state
        | clause :: remaining ->
            let mode_alt = repoint mode state state in
            let* alt_term =
              enum_clause scope span loc bound mode_alt
                ~owned_reader clause actuals state rowkey apply_k
            in
            (match remaining with
            | [] -> Ok alt_term
            | _ ->
                let seq_var = fresh scope "seq" in
                let* tail = seq_alts (Builder.var span seq_var) remaining in
                Ok (Builder.let_ span seq_var alt_term tail))
      in
      let* seq_term = seq_alts seen clauses in
      let* bound_k =
        List.fold_left
          (fun result (name, fv) ->
            let* bound_k = result in
            match List.assoc_opt name !rep_table with
            | None ->
                (* Never bound on any path (N1): leave it unbound so the
                   leaf counts every path. *)
                Ok bound_k
            | Some rep ->
                if List.mem name !unbound_seen then
                  lower_error loc
                    (Printf.sprintf
                       "cannot lower: `%s` is not bound on every path \
                        through the join"
                       name)
                else Ok (bind_name bound_k name (Builder.var span fv) rep))
          (Ok bound) fv_names
      in
      let mode_k =
        repoint mode (Builder.var span seen_p) (Builder.var span seen_p)
      in
      let* rest_body =
        enum_goals scope rest bound_k mode_k
          (Builder.var span seen_p) (Builder.var span row_p) leaf
      in
      let params = seen_p :: row_p :: List.map snd fv_names in
      let k_def =
        List.fold_right (fun param body -> lambda param body) params rest_body
      in
      Ok (Builder.let_ span k_name k_def seq_term)

and enum_clause scope (span : Builder.span) (loc : Syntax.span)
    bound mode ~owned_reader (clause : T.clause) actuals seen rowkey leaf =
  let* prefix = inline_prefix scope span loc bound clause actuals in
  (* N1 (lane 94 r6): a literal substituted for an aggregate result
     (e.g. count(h(100)) over h(T) :- sum_output_asset(..., T)) leaves a
     suffix test on a fresh result variable. The boolean spine resolves
     it after the body because lower_goals threads the extended bound
     map back out; the fold spine cannot (a leaf denotes the updated
     state term and drops the map), so the clause-level test always
     refused with CLOG-E3103. Lower the literal result as tests against
     the fresh result variable AT the aggregate site instead: integer
     compares right after the aggregate goal that binds it. A mismatch
     fails with the enclosing mode (the derivation is skipped), exactly
     like the boolean spine's suffix test failing the clause. Goals
     whose aggregate is not found stay on the old path. *)
  let suffix_for wild =
    List.find_opt
      (fun (name, _) -> String.equal name wild)
      prefix.suffix
  in
  let* renamed_rev, used =
    List.fold_left
      (fun result goal ->
        let* renamed_rev, used = result in
        match goal with
        | T.G_aggregate aggregate -> (
            match suffix_for aggregate.result with
            | None -> Ok (goal :: renamed_rev, used)
            | Some (_, literal) -> (
                match literal with
                | T.A_int _ ->
                    let test op =
                      T.G_compare
                        {
                          left = T.A_var aggregate.result;
                          op;
                          right = literal;
                          span = aggregate.span;
                        }
                    in
                    Ok
                      ( test `Le :: test `Ge :: goal :: renamed_rev,
                        aggregate.result :: used )
                | _ -> Ok (goal :: renamed_rev, used)))
        | _ -> Ok (goal :: renamed_rev, used))
      (Ok ([], [])) prefix.renamed
  in
  let renamed = List.rev renamed_rev in
  let unplaced =
    List.filter
      (fun (name, _) -> not (List.mem name used))
      prefix.suffix
  in
  let body bound' =
    apply_suffix scope span loc mode unplaced
      (fun bound'' ->
        enum_goals scope renamed bound'' mode seen rowkey
          leaf)
      bound'
  in
  let rec wrap bound = function
    | [] -> body bound
    | (formal, scrutinee, user) :: rest ->
        lower_pattern scope ~mode ~owned_reader ~user_data:user
          (rewrite_pattern prefix.rename formal)
          ~scrutinee bound
          (fun bound' -> wrap bound' rest)
  in
  let* body_term = wrap prefix.bound prefix.patterns in
  wrap_prefix scope span mode prefix.prefix body_term

and enum_primitive scope (span : Builder.span) (loc : Syntax.span)
    bound mode (builtin : Locked_primitive.builtin) name arity args
    (signature : Locked_core.signature) rest seen rowkey leaf =
  let cont bound' mode' seen' rowkey' =
    enum_goals scope rest bound' mode' seen' rowkey' leaf
  in
  match builtin with
  | Locked_primitive.List_member when arity = 2 ->
      fold_list_member scope span loc bound mode name args signature
        (fun bound' mode' seen' rowkey' leaf ->
          enum_goals scope rest bound' mode' seen' rowkey' leaf)
        seen rowkey leaf
  | Locked_primitive.Map_member when arity = 3 ->
      fold_map_member scope span loc bound mode name args signature
        (fun bound' mode' seen' rowkey' leaf ->
          enum_goals scope rest bound' mode' seen' rowkey' leaf)
        seen rowkey leaf
  | Locked_primitive.Int_add when arity = 3 ->
      lower_int_add scope ~mode span loc bound name args signature C.PAdd
        (fun bound' -> cont bound' mode seen rowkey)
  | Locked_primitive.Int_sub when arity = 3 ->
      lower_int_add scope ~mode span loc bound name args signature C.PSub
        (fun bound' -> cont bound' mode seen rowkey)
  | Locked_primitive.Current_context when arity = 1 ->
      lower_current_context scope ~mode span loc bound name args (fun bound' ->
          cont bound' mode seen rowkey)
  | Locked_primitive.Data_constr_tag when arity = 2 ->
      lower_data_constr_tag scope ~mode span loc bound name args signature
        (fun bound' -> cont bound' mode seen rowkey)
  | Locked_primitive.Bytes_is_empty when arity = 1 ->
      lower_bytes_is_empty scope ~mode span loc bound name args (fun bound' ->
          cont bound' mode seen rowkey)
  | Locked_primitive.Bytes_identity when arity = 2 ->
      lower_bytes_identity scope ~mode span loc bound name args signature
        (fun bound' -> cont bound' mode seen rowkey)
  | Locked_primitive.Sha256 when arity = 2 ->
      lower_sha256_eq scope ~mode span loc bound name args signature
        (fun bound' -> cont bound' mode seen rowkey)
  | Locked_primitive.Redeemer_as_bytes when arity = 2 ->
      lower_redeemer_as_bytes scope ~mode span loc bound name args signature
        (fun bound' -> cont bound' mode seen rowkey)
  | Locked_primitive.Datum_as_bytes when arity = 2 ->
      lower_datum_as_bytes scope ~mode span loc bound name args signature
        (fun bound' -> cont bound' mode seen rowkey)
  | Locked_primitive.Input_authority_spent when arity = 3 ->
      lower_input_authority_spent scope ~mode span loc bound name args signature
        (fun bound' -> cont bound' mode seen rowkey)
  | Locked_primitive.Mints_exactly_one when arity = 2 ->
      lower_mints_exactly_one scope ~mode span loc bound name args signature
        (fun bound' -> cont bound' mode seen rowkey)
  | Locked_primitive.Map_lookup when arity = 3 ->
      fold_map_lookup scope span loc bound mode name args signature
        (fun bound' mode' seen' rowkey' leaf ->
          enum_goals scope rest bound' mode' seen' rowkey' leaf)
        seen rowkey leaf
  | Locked_primitive.Data_constr_field when arity = 3 ->
      lower_data_constr_field scope ~mode span loc bound name args signature
        (fun bound' -> cont bound' mode seen rowkey)
  | _ ->
      lower_error loc
        (Printf.sprintf "cannot lower: builtin `%s` lowers with its M3 family"
           (Locked_primitive.to_string builtin))

(* {1 Relation leaves and aggregate entries} *)

(* Count one complete derivation: cons its key unless it is already
   seen. The marker key needs no identity: the fold threads an integer
   counter (there is no seen-set and no membership test) and the leaf
   bumps it per derivation. A call actual the clause never bound cannot
   dedup: count every path. *)
and count_leaf scope (span : Builder.span) (loc : Syntax.span) entry_bound
    key actuals bound1 seen rowkey shape_sink =
  let cons_key key =
    with_prim scope span C.PMkCons [ key; seen ] (fun consed -> Ok consed)
  in
  match key with
  | Key_marker ->
      with_prim scope span C.PAdd
        [ seen; Builder.integer span Z.one ]
        (fun total -> Ok total)
  | Key_derived | Key_direct ->
      let actuals =
        match key with
        | Key_derived -> drop_entry_consts entry_bound actuals
        | _ -> actuals
      in
      let* shape =
        match key with
        | Key_derived -> (
            match resolve_key_fields scope span loc bound1 actuals with
            | Error _ as error -> error
            | Ok None -> Ok None
            | Ok (Some fields) -> Ok (Some (classify_key_fields fields)))
        | _ -> Ok None
      in
      let () = shape_sink shape in
      (* Lane 94 r10 F10: a Key_derived leaf whose shape is known
         needs no legacy Constr key: the blob encodings below denote
         the same head tuple (single/const/fields are injective), so
         building the Constr key too is per-derivation dead work
         (prims plus Data garbage). Only the unknown/Data shape and
         the unbound-actuals fallback still encode the legacy key. *)
      let cons_blob blob =
        with_prim scope span C.PMkCons [ blob; seen ] (fun consed ->
            Ok consed)
      in
      let legacy_keyed () =
        encode_actuals_key scope span loc bound1 actuals (function
          | None ->
              with_prim scope span C.PListData [ rowkey ] (fun rowkey_data ->
                  with_prim scope span C.PMkNilData [ Builder.unit span ]
                    (fun nil ->
                      with_prim scope span C.PMkCons [ rowkey_data; nil ]
                        (fun fields ->
                          with_prim scope span C.PConstrData
                            [ Builder.integer span unbound_key_tag; fields ]
                            (fun key ->
                              blob_of_data scope span key cons_blob))))
          | Some headkey -> (
              match key with
              | Key_derived -> blob_of_data scope span headkey cons_blob
              | Key_direct ->
                  with_prim scope span C.PListData [ rowkey ]
                    (fun rowkey_data ->
                      with_prim scope span C.PMkCons [ rowkey_data; seen ]
                        (fun consed ->
                          skip_seen_key scope span rowkey_data seen
                            ~skip:seen ~count:consed))
              | Key_marker -> cons_key headkey))
      in
      let legacy () =
        match (key, shape) with
        | Key_derived, Some (SH_single (rep, raw)) ->
            blob_of_single scope span loc rep raw cons_blob
        | Key_derived, Some SH_const ->
            blob_of_const scope span cons_blob
        | Key_derived, Some (SH_fields fields) ->
            structured_key_of_fields scope span fields cons_key
        | _ -> legacy_keyed ()
      in
      match key with
      | Key_direct | Key_derived -> legacy ()
      | Key_marker -> Ok seen

(* Sum one complete derivation: cons its key (value plus identity)
   unless it is already seen, so the total sums the value of each
   distinct binding once. *)
and sum_leaf scope (span : Builder.span) (loc : Syntax.span) entry_bound
    key value_name actuals bound1 seen rowkey shape_sink =
  let* value_term =
    match resolve_binding bound1 value_name with
    | Some (RInt, term) -> Ok term
    | _ ->
        lower_error loc
          (Printf.sprintf "cannot lower: sum value `%s` is not an integer"
             value_name)
  in
  let* value_data =
    with_prim scope span C.PIData [ value_term ] (fun data -> Ok data)
  in
  let cons_key key =
    with_prim scope span C.PMkCons [ key; seen ] (fun consed -> Ok consed)
  in
  match key with
  | Key_marker ->
      with_prim scope span C.PMkNilData [ Builder.unit span ] (fun nil ->
          with_prim scope span C.PMkCons [ value_data; nil ] (fun fields ->
              with_prim scope span C.PConstrData
                [ Builder.integer span sum_key_tag; fields ]
                cons_key))
  | Key_derived | Key_direct ->
      let actuals =
        match key with
        | Key_derived -> drop_entry_consts entry_bound actuals
        | _ -> actuals
      in
      let* shape =
        match key with
        | Key_derived -> (
            match resolve_key_fields scope span loc bound1 actuals with
            | Error _ as error -> error
            | Ok None -> Ok None
            | Ok (Some fields) -> Ok (Some (classify_key_fields fields)))
        | _ -> Ok None
      in
      let legacy () =
        encode_actuals_key scope span loc bound1 actuals (function
          | None ->
              with_prim scope span C.PListData [ rowkey ] (fun rowkey_data ->
                  with_prim scope span C.PMkNilData [ Builder.unit span ]
                    (fun nil ->
                      with_prim scope span C.PMkCons [ rowkey_data; nil ]
                        (fun tail ->
                          with_prim scope span C.PMkCons [ value_data; tail ]
                            (fun fields ->
                              with_prim scope span C.PConstrData
                                [ Builder.integer span unbound_key_tag; fields ]
                                cons_key))))
          | Some headkey -> (
              match key with
              | Key_derived ->
                  with_prim scope span C.PMkNilData [ Builder.unit span ]
                    (fun nil ->
                      with_prim scope span C.PMkCons [ headkey; nil ]
                        (fun tail ->
                          with_prim scope span C.PMkCons [ value_data; tail ]
                            (fun fields ->
                              with_prim scope span C.PConstrData
                                [ Builder.integer span sum_key_tag; fields ]
                                (fun key ->
                                  with_prim scope span C.PMkCons [ key; seen ]
                                    (fun consed ->
                                      skip_seen_key scope span key seen
                                        ~skip:seen ~count:consed)))))
            | Key_direct ->
                with_prim scope span C.PListData [ rowkey ]
                  (fun rowkey_data ->
                    with_prim scope span C.PMkNilData [ Builder.unit span ]
                      (fun nil ->
                        with_prim scope span C.PMkCons [ rowkey_data; nil ]
                          (fun tail ->
                            with_prim scope span C.PMkCons
                              [ value_data; tail ] (fun fields ->
                                with_prim scope span C.PConstrData
                                  [ Builder.integer span sum_key_tag; fields ]
                                  (fun key ->
                                    with_prim scope span C.PMkCons
                                      [ key; seen ] (fun consed ->
                                        skip_seen_key scope span key seen
                                          ~skip:seen ~count:consed))))))
            | Key_marker -> cons_key headkey))
      in
      let () = shape_sink shape in
      match key with
      | Key_direct -> legacy ()
      | Key_derived -> (
          match shape with
          | Some (SH_fields fields) ->
              structured_key_of_fields scope span fields (fun key ->
                  with_prim scope span C.PMkNilData [ Builder.unit span ]
                    (fun nil ->
                      with_prim scope span C.PMkCons [ value_data; nil ]
                        (fun tail ->
                          with_prim scope span C.PMkCons [ key; tail ]
                            (fun kv ->
                              with_prim scope span C.PListData [ kv ]
                                (fun elem ->
                                  with_prim scope span C.PMkCons
                                    [ elem; seen ] (fun consed ->
                                      Ok consed))))))
          | _ ->
              let* blob =
                match shape with
                | Some (SH_single (rep, raw)) ->
                    blob_of_single scope span loc rep raw (fun b -> Ok b)
                | Some SH_const -> blob_of_const scope span (fun b -> Ok b)
                | Some (SH_fields _) ->
                    lower_error loc
                      "internal: structured sum shape reached blob path"
                | _ ->
                    encode_actuals_key scope span loc bound1 actuals (function
                      | None ->
                          with_prim scope span C.PListData [ rowkey ]
                            (fun rowkey_data ->
                              with_prim scope span C.PMkNilData
                                [ Builder.unit span ] (fun nil ->
                                  with_prim scope span C.PMkCons
                                    [ value_data; nil ]
                                    (fun tail ->
                                      with_prim scope span C.PMkCons
                                        [ rowkey_data; tail ] (fun fields ->
                                          with_prim scope span C.PConstrData
                                            [ Builder.integer span
                                                unbound_key_tag;
                                              fields ]
                                            (fun key ->
                                              blob_of_data scope span key
                                                (fun b -> Ok b))))))
                      | Some headkey ->
                          blob_of_data scope span headkey (fun b -> Ok b))
              in
              with_prim scope span C.PMkNilData [ Builder.unit span ]
                (fun nil ->
                  with_prim scope span C.PMkCons [ value_data; nil ]
                    (fun tail ->
                      with_prim scope span C.PMkCons [ blob; tail ]
                        (fun fields ->
                          with_prim scope span C.PConstrData
                            [ Builder.integer span sum_key_tag; fields ]
                            (fun elem ->
                              with_prim scope span C.PMkCons [ elem; seen ]
                                (fun consed -> Ok consed))))))
      | Key_marker -> Ok seen

(* {1 Direct ledger walks take no dedup path} *)

(* User decision 2026-11-14 "Every output counts": each ledger walk row
   is its own derivation, so direct imported ledger relations use the
   marker counter (counts) and the plain Key_marker cons-list (sums)
   chosen by [choose_leaf_key] below. The per-output F9 dedup fold
   (lane 94 r6: raw output identity for counts, serialiseData digest
   for sums) is removed: no seen-set, no membership loop, no new
   builtins. Only tx_signer keeps Key_direct (ledger-level set), and
   derived relations keep Key_derived (head-tuple dedup). *)

(* Decide what one count/sum leaf keys by. Every direct imported ledger
   relation walks rows that are distinct by position (outputs by index,
   inputs by TxOutRef, mint and Value maps by unique keys), so
   membership can never hit: counts use the integer counter and sums
   cons every value with no membership test (user decision 2026-11-14
   "Every output counts"). The one exception is tx_signer: signatories
   are a ledger-level set (a key signed or not), so duplicates —
   reachable only in a malformed list — denote the same derivation and
   keep the 28-byte key dedup. A fact-only relation whose head tuples
   enumerate pairwise distinct needs no dedup either, even filtered by
   an outer binding. Otherwise the full key: the head tuple alone for
   a derived relation. *)
and choose_leaf_key scope kind name arity actuals =
  match kind with
  | T.K_imported _ when String.equal name "tx_signer" -> Key_direct
  | T.K_imported _ -> Key_marker
  | T.K_param _ ->
      (* R4-P1 (CLG-28, lane 91): a deployment-fact call yields at most
         one derivation (the deployment value unifies or the goal
         fails), so membership can never hit: no dedup test. *)
      Key_marker
  | T.K_declared _ | T.K_defined -> (
      try
        if
          tuples_need_no_dedup
            (static_solution_tuples scope name arity actuals)
        then Key_marker
        else Key_derived
      with Static_bail -> Key_derived)

and lower_count scope (span : Builder.span) (loc : Syntax.span)
    bound ~inner:(inner : T.goal) ~result:(result : string) ?(mode = Bool) k =
  match inner with
  | T.G_call { name; arity; args; kind; span = inner_span } -> begin
      let args = freshen_wildcards scope loc args in
      let static =
        match kind with
        | T.K_imported _ | T.K_param _ -> None
        | T.K_declared _ | T.K_defined -> (
            try Some (static_aggregate scope bound name arity args None)
            with Static_bail -> None)
      in
      match static with
      | Some count ->
          out_unify scope ~mode span loc bound (T.A_var result) RInt
            (Builder.integer span count)
            (fun bound' -> k bound')
      | None ->
          let key = choose_leaf_key scope kind name arity args in
          let leaf_shape : derived_shape option ref = ref None in
          let shape_sink shape = leaf_shape := shape in
          let* seen0 =
            match key with
            | Key_marker -> Ok (Builder.integer span Z.zero)
            | Key_derived | Key_direct -> mk_nil_data scope span
          in
          (* Marker folds never read the rowkey: thread a unit through
             instead of building row identities no leaf consumes. *)
          let no_rowkey =
            match key with Key_marker -> true | _ -> false
          in
          let* rowkey0 =
            if no_rowkey then Ok (Builder.unit span)
            else mk_nil_data scope span
          in
          let mode0 = Count { acc = seen0; fail = seen0; no_rowkey } in
          let leaf bound1 seen rowkey =
            count_leaf scope span loc bound key args bound1 seen rowkey
              shape_sink
          in
          let inner_goal =
            T.G_call { name; arity; args; kind; span = inner_span }
          in
          let* seen_final =
            enum_goals scope [ inner_goal ] bound mode0 seen0
              rowkey0 leaf
          in
          let* total =
            match key with
            | Key_marker -> Ok seen_final
            | Key_direct ->
                count_length scope span seen_final (fun total -> Ok total)
            | Key_derived -> (
                match !leaf_shape with
                | Some (SH_fields fields) ->
                    let reps = List.map fst fields in
                    let lst = fresh scope "sclist" in
                    let* checked =
                      dedup_count_sorted scope span loc reps
                        (Builder.var span lst)
                        (fun pair ->
                          if_ok_pair scope span pair
                            ~then_:(fun total_data ->
                              with_prim scope span C.PUnIData [ total_data ]
                                (fun total -> Ok total))
                            ~else_:(fun () ->
                              reblob_count_fallback scope span loc reps
                                (Builder.var span lst)
                                (fun hashed ->
                                  pair_up scope span
                                    (fun elem -> Ok elem)
                                    (fun k1 k2 -> lt_blob scope span k1 k2)
                                    hashed
                                    (fun lists ->
                                      narrow_count scope span
                                        (fun x y -> eq_blob scope span x y)
                                        lists
                                        (fun total -> Ok total)))))
                    in
                    Ok (Builder.let_ span lst seen_final checked)
                | _ ->
                    pair_up scope span
                      (fun elem -> Ok elem)
                      (fun k1 k2 -> lt_blob scope span k1 k2)
                      seen_final
                      (fun lists ->
                        narrow_count scope span
                          (fun x y -> eq_blob scope span x y)
                          lists
                          (fun total -> Ok total)))
          in
          out_unify scope ~mode span loc bound (T.A_var result) RInt
            total (fun bound' -> k bound')
      end
  | _ -> lower_error loc "cannot lower: the count target is not a call"

and lower_sum scope (span : Builder.span) (loc : Syntax.span) bound
    ~inner:(inner : T.goal) ~value:(value : T.call_arg option)
    ~result:(result : string) ?(mode = Bool) k =
  match (inner, value) with
  | T.G_call { name; arity; args; kind; span = inner_span }, Some (T.A_var value_name)
    when not (String.equal value_name "_") -> begin
      let args = freshen_wildcards scope loc args in
      let positions =
        List.filter_map
          (fun (index, arg) ->
            match arg with
            | T.A_var name when String.equal name value_name -> Some index
            | _ -> None)
          (List.mapi (fun index arg -> (index, arg)) args)
      in
      let static =
        match (kind, positions) with
        | (T.K_declared _ | T.K_defined), [ position ] -> (
            try
              Some
                (static_aggregate scope bound name arity args (Some position))
            with Static_bail -> None)
        | _ -> None
      in
      match static with
      | Some total ->
          out_unify scope ~mode span loc bound (T.A_var result) RInt
            (Builder.integer span total)
            (fun bound' -> k bound')
      | None ->
          let key = choose_leaf_key scope kind name arity args in
          let leaf_shape : derived_shape option ref = ref None in
          let shape_sink shape = leaf_shape := shape in
          (* Marker sums drop the rowkey: no leaf reads it. Only the
             marker leaf provably drops it; other keys keep the walk
             identities for the per-path rule. *)
          let no_rowkey = match key with Key_marker -> true | _ -> false in
          let* seen0 = mk_nil_data scope span in
          let* rowkey0 =
            if no_rowkey then Ok (Builder.unit span)
            else mk_nil_data scope span
          in
          let mode0 =
            Fold { acc = seen0; value = value_name; fail = seen0; no_rowkey }
          in
          let leaf bound1 seen rowkey =
            sum_leaf scope span loc bound key value_name args bound1
              seen rowkey shape_sink
          in
          let inner_goal =
            T.G_call { name; arity; args; kind; span = inner_span }
          in
          let* seen_final =
            enum_goals scope [ inner_goal ] bound mode0 seen0
              rowkey0 leaf
          in
          let* total =
            match key with
            | Key_derived -> (
                match !leaf_shape with
                | Some (SH_fields fields) ->
                    let reps = List.map fst fields in
                    let lst = fresh scope "slclist" in
                    let* checked =
                      dedup_sum_sorted scope span loc reps
                        (Builder.var span lst)
                        (fun pair ->
                          if_ok_pair scope span pair
                            ~then_:(fun total_data ->
                              with_prim scope span C.PUnIData [ total_data ]
                                (fun total -> Ok total))
                            ~else_:(fun () ->
                              reblob_sum_fallback scope span loc reps
                                (Builder.var span lst)
                                (fun hashed ->
                                  pair_up scope span
                                    (fun elem ->
                                      sum_elem_parts scope span elem
                                        (fun blob _ -> Ok blob))
                                    (fun k1 k2 -> lt_blob scope span k1 k2)
                                    hashed
                                    (fun lists ->
                                      narrow_sum scope span lists
                                        (fun total -> Ok total)))))
                    in
                    Ok (Builder.let_ span lst seen_final checked)
                | _ ->
                    pair_up scope span
                      (fun elem ->
                        sum_elem_parts scope span elem (fun blob _ -> Ok blob))
                      (fun k1 k2 -> lt_blob scope span k1 k2)
                      seen_final
                      (fun lists ->
                        narrow_sum scope span lists (fun total -> Ok total)))
            | Key_marker | Key_direct ->
                sum_keys scope span seen_final (fun total -> Ok total)
          in
          out_unify scope ~mode span loc bound (T.A_var result) RInt
            total (fun bound' -> k bound')
      end
  | _ -> lower_error loc "cannot lower: the sum value selector is not a variable"

(* Ground negation holds exactly when the inner goal has no solutions
   (EP-F1 M4.2: bag and set agree on emptiness). Emptiness never depends
   on multiplicity, so the fold conses a marker per derivation with no
   identity and no membership test; a finite fact-only inner goal still
   folds to a constant first. The walks keep the fold's miss behavior
   (M2 parcel regressions): a non-matching user walk misses instead of
   faulting, whatever the check policy. The inner goal is ground, so no
   binding escapes. *)
and lower_negation scope ~mode (span : Builder.span)
    (loc : Syntax.span) bound ~inner:(inner : T.goal) k =
  match inner with
  | T.G_call { name; arity; args; kind; span = inner_span } -> (
      let args = freshen_wildcards scope loc args in
      let static =
        match kind with
        | T.K_imported _ | T.K_param _ -> None
        | T.K_declared _ | T.K_defined -> (
            try Some (static_aggregate scope bound name arity args None)
            with Static_bail -> None)
      in
      let* total =
        match static with
        | Some count -> Ok (Builder.integer span count)
        | None ->
            let zero = Builder.integer span Z.zero in
            let mode0 = Count { acc = zero; fail = zero; no_rowkey = true } in
            let leaf _bound1 seen _rowkey =
              with_prim scope span C.PAdd
                [ seen; Builder.integer span Z.one ]
                (fun total -> Ok total)
            in
            let inner_goal =
              T.G_call { name; arity; args; kind; span = inner_span }
            in
            (* The emptiness counter never reads the rowkey. *)
            let rowkey0 = Builder.unit span in
            enum_goals scope [ inner_goal ] bound mode0 zero rowkey0 leaf
      in
      let n = fresh_src scope "neg" in
      out_unify scope span loc bound (T.A_var n) RInt total (fun bound' ->
          lower_compare scope ~mode span loc bound' (T.A_var n) `Le
            (T.A_int Z.zero) k))
  | _ -> lower_error loc "cannot lower: the negation target is not a call"
