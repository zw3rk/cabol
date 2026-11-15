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
   into a single threaded seen-set of distinct full keys, then totals the
   value field of each distinct key once. A `count(Inner, Result)` goal
   folds the same way and takes the size of the seen-set. Absent rows
   total zero: the fold starts from the empty seen-set.

   What one leaf conses per derivation depends on the counted call.
   A derived relation (K_declared/K_defined) keys by its head-projection
   tuple alone (the call actuals under the post-body bindings, minus
   actuals the caller bound before the fold, which are constant under
   it): equal head tuples are equal bindings, matching the reference
   route's Set semantics, while walk rows are provenance, not identity
   (two outputs to the same payee with different datums collapse). The
   direct imported relation keys by its walk rows alone (the rowkey as
   ListData): byte-identical ledger rows collapse and rows that differ
   anywhere stay distinct (the whitelisted output relations take the
   per-output F9 path instead, with the same collapse rule). The value
   field rides inside the sum key, so
   the total never dedups by value alone. Where derivations are
   provably distinct (ledger-distinct input rows; a fact-only relation
   whose head tuples enumerate pairwise distinct, even filtered by an
   outer binding; ground negation, which is emptiness) the fold threads
   an integer counter with no identity and no membership test: there is
   no seen-set. A call actual the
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

   Direct output-relation counts and sums (F9: tx_output_value,
   tx_output) dedup per output, not per asset row: a ledger Value map
   has unique keys at both levels, so within one output every
   (currency, token) row is distinct. The fold walks the outputs once,
   keeps a set of output identities (the raw output Data: the
   serialiseData + blake2b_256 digest variant measured worse at every
   fee-table scale and every multi-asset scale, and the digest is the
   one builtin the in-tree reference evaluator cannot run, so the raw
   identity keeps both evaluators exact), and counts/sums each new
   output's inner rows with a self-contained marker fold.
   tx_mint is one canonical map (its rows are distinct by
   construction: pure marker, no dedup) and tx_signer keeps its 28-byte
   key dedup. Ledger map rows key by the key alone (unique by
   construction); user-data map rows keep the (key, value) pair.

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
      | T.K_imported _ -> raise Static_bail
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

(* Membership scan with the key as a loop parameter (F9): [key_term] is
   evaluated once at the call site (strict application) and the loop body
   only references the [key] parameter. A free-variable key would let the
   UPLC inliner substitute the per-row identity at its use inside the
   loop, re-evaluating it per comparison (quadratic). As an application
   argument to a non-lambda head the key computation cannot be pulled
   inside. *)
let skip_seen_key_lifted scope (span : Builder.span) key_term seen_in ~skip
    ~count =
  let loop = fresh scope "seen_loop" in
  let self = fresh scope "seen_self" in
  let key = fresh scope "seen_key" in
  let rest = fresh scope "seen_rest" in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span rest ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span rest ] (fun head ->
              with_prim scope span C.PTailList [ Builder.var span rest ]
                (fun tail ->
                  with_prim scope span C.PEqualsData
                    [ head; Builder.var span key ] (fun same ->
                      Ok
                        (Builder.if_ span same skip
                           (Builder.app span (C.TVar self)
                              [ Builder.var span key; tail ])))))
        in
        Ok (Builder.if_ span is_null count nonempty))
  in
  Ok
    (Builder.let_ span loop
       (fix_app span (lambda self (lambda key (lambda rest body))))
       (Builder.app span
          (Builder.app span (Builder.var span loop) [ key_term ])
          [ seen_in ]))

(* Run [count] unless [key_data] is already in the seen-set [seen_in]
   (a Data list), in which case run [skip]: equal full keys under fixed
   outer bindings are equal bindings, counted once. *)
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
                | Count { no_rowkey = true; _ } ->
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
                    | Count { no_rowkey = true; _ } ->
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

(* What one count/sum leaf keys by. Marker needs no identity: the fold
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
  | T.G_not { inner; span } ->
      lower_negation scope ~mode (loc_of_span span) span bound
        ~inner
        (fun bound' -> cont bound' mode seen rowkey)
  | T.G_aggregate { aggregate = "sum"; inner; value; result; span } ->
      lower_sum scope (loc_of_span span) span bound ~inner ~value
        ~result ~mode
        (fun bound' -> cont bound' mode seen rowkey)
  | T.G_aggregate { aggregate = "count"; inner; result; span; _ } ->
      lower_count scope (loc_of_span span) span bound ~inner ~result
        ~mode
        (fun bound' -> cont bound' mode seen rowkey)
  | T.G_aggregate { aggregate; span; _ } ->
      lower_error span
        (Printf.sprintf "cannot lower: unknown aggregate `%s`" aggregate)
  | T.G_call { name; arity; args; kind; span } -> (
      let builder_span = loc_of_span span in
      let args = freshen_wildcards scope args in
      match kind with
      | T.K_imported signature ->
          enum_imported scope builder_span span bound mode name
            arity args signature rest seen rowkey leaf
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
      match Locked_schema.find_primitive scope.env name with
      | Some builtin ->
          enum_primitive scope span loc bound mode builtin name
            arity actuals signature rest seen rowkey leaf
      | None ->
          lower_error loc
            (Printf.sprintf "cannot lower: goal `%s/%d` lowers with its M3 family"
               name arity))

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
    key actuals bound1 seen rowkey =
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
      encode_actuals_key scope span loc bound1 actuals (function
        | None ->
            with_prim scope span C.PListData [ rowkey ] (fun rowkey_data ->
                with_prim scope span C.PMkNilData [ Builder.unit span ]
                  (fun nil ->
                    with_prim scope span C.PMkCons [ rowkey_data; nil ]
                      (fun fields ->
                        with_prim scope span C.PConstrData
                          [ Builder.integer span unbound_key_tag; fields ]
                          cons_key)))
        | Some headkey -> (
            match key with
            | Key_derived ->
                with_prim scope span C.PMkCons [ headkey; seen ] (fun consed ->
                    skip_seen_key scope span headkey seen ~skip:seen
                      ~count:consed)
            | Key_direct ->
                with_prim scope span C.PListData [ rowkey ] (fun rowkey_data ->
                    with_prim scope span C.PMkCons [ rowkey_data; seen ]
                      (fun consed ->
                        skip_seen_key scope span rowkey_data seen ~skip:seen
                          ~count:consed))
            | Key_marker -> cons_key headkey))

(* Sum one complete derivation: cons its key (value plus identity)
   unless it is already seen, so the total sums the value of each
   distinct binding once. *)
and sum_leaf scope (span : Builder.span) (loc : Syntax.span) entry_bound
    key value_name actuals bound1 seen rowkey =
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

(* {1 Direct output-relation folds (F9, lane 94 r6)} *)

(* A ledger Value map has unique keys at both levels, so within one
   output every (currency, token) row is distinct; two tx_output_value
   rows are equal iff their outputs are byte-identical (B3). Keying
   every asset row by the whole output Data (consed again per map
   level, compared with equalsData per row) is therefore quadratic in
   the number of rows with a large constant. The relations below
   instead dedup the output rows once per output and count/sum the
   inner rows with the marker counter: O(outputs^2) 32-byte compares
   plus linear inner work. Anything outside the whitelist, or a clause
   that no longer matches its verified shape, keeps the general
   full-rowkey fold: correct at the old cost. *)
and scoped_output_relation name =
  String.equal name "tx_output_value" || String.equal name "tx_output"

(* The verified body of the output_value_at/5 helper: two ledger
   patterns and two canonical-map walks, no list walk anywhere, so a
   marker fold over its rows counts every inner row exactly once. *)
and output_value_at_shape_ok scope =
  match List.assoc_opt ("output_value_at", 5) scope.libraries with
  | Some [ clause ] -> (
      match clause.T.body with
      | [
       T.G_call { name = n1; _ };
       T.G_call { name = n2; _ };
       T.G_call { name = n3; _ };
       T.G_call { name = n4; _ };
      ] ->
          String.equal n1 "output_pubkey"
          && String.equal n2 "output_value"
          && String.equal n3 "currency_entry"
          && String.equal n4 "token_entry"
      | _ -> false)
  | _ -> false

(* Split one verified single-clause body into prefix goals, the
   outputs-list walk argument pair, and row goals. *)
and split_output_clause renamed =
  let rec split pre = function
    | [] -> None
    | T.G_call { name; arity = 2; args; kind = T.K_imported _; _ } :: post
      when String.equal name "outputs_member" ->
        Some (List.rev pre, args, post)
    | goal :: rest -> split (goal :: pre) rest
  in
  split [] renamed

(* Prefix goals are straight-line lookups: the verified shapes only
   project the context and the outputs list here. A list or map walk
   in the prefix would need its own dedup scope, so any [list_member]
   or [map_member] primitive rejects the dedicated path (the general
   fold stays correct). Kinds cannot tell walks apart: every library
   relation, helper or primitive, lowers as [K_imported]. *)
and output_pre_ok scope pre =
  List.for_all
    (function
      | T.G_call { name; _ } -> (
          match Locked_schema.find_primitive scope.env name with
          | Some
              (Locked_primitive.List_member | Locked_primitive.Map_member) ->
              false
          | _ -> true)
      | _ -> false)
    pre

(* The row goals after the outputs walk: exactly the verified
   output_value_at call, plus (for tx_output) the empty-currency test.
   Anything else falls back to the general fold. *)
and output_post_ok scope post =
  match post with
  | [ T.G_call { name = n1; arity = 5; _ } ]
    when String.equal n1 "output_value_at" ->
      output_value_at_shape_ok scope
  | [ T.G_call { name = n1; arity = 5; _ }; T.G_call { name = n2; _ } ]
    when String.equal n1 "output_value_at"
         && String.equal n2 "empty_currency_symbol" ->
      output_value_at_shape_ok scope
  | _ -> false

(* A list walk that dedups elements by identity (F9 direction (1)).
   [row element set total self tail] denotes the rest of the loop over
   the remaining rows: a repeat element skips its row body, a new
   element conses its identity and runs the row body (a self-contained
   marker fold over that element's inner rows). Ledger elements decode
   unchecked exactly like the generic walk, so malformed rows fault
   identically. *)
and walk_dedup_list scope (span : Builder.span) list_data ~set ~total row =
  let loop = fresh scope "dedup_loop" in
  let self = fresh scope "dedup_self" in
  let pairs = fresh scope "dedup_rows" in
  let set_p = fresh scope "dedup_set" in
  let total_p = fresh scope "dedup_total" in
  let* body =
    with_prim scope span C.PNullList
      [ Builder.var span pairs ]
      (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList
            [ Builder.var span pairs ]
            (fun head ->
              with_prim scope span C.PTailList
                [ Builder.var span pairs ]
                (fun tail ->
                  row head (Builder.var span set_p)
                    (Builder.var span total_p)
                    (Builder.var span self) tail))
        in
        Ok (Builder.if_ span is_null (Builder.var span total_p) nonempty))
  in
  let start converted =
    Ok
      (Builder.let_ span loop
         (fix_app span
            (lambda self
               (lambda pairs (lambda set_p (lambda total_p body)))))
         (Builder.app span (Builder.var span loop) [ converted; set; total ]))
  in
  with_prim scope span C.PUnListData [ list_data ] start

(* One output's dedup identity (F9 direction (2), lane 94 r6
   measure-first): the raw output Data. The serialiseData +
   blake2b_256 digest variant was measured too: it wins only at 32-64
   plain outputs (-13% at plain64) and loses at every fee-table scale,
   at 16 outputs (-32% plain, -34% multi) and at every multi-asset
   scale; it is also the one builtin the in-tree reference evaluator
   cannot run (lane 94 r6: Eval_reference reports serialiseData
   Unsupported, which fails the EP-F1 m4 count pins). The raw identity
   keeps both evaluators exact with no new builtins. *)
and output_identity _scope (_span : Builder.span) element k = k element

(* Marker count over one output's row goals: the inner rows are
   distinct by ledger construction, so the fold threads an integer
   counter with no identity and no membership test. *)
and marker_output_count scope (span : Builder.span) bound goals =
  let zero = Builder.integer span Z.zero in
  let mode0 = Count { acc = zero; fail = zero; no_rowkey = true } in
  let leaf _bound1 seen _rowkey =
    with_prim scope span C.PAdd
      [ seen; Builder.integer span Z.one ]
      (fun total -> Ok total)
  in
  enum_goals scope goals bound mode0 zero (Builder.unit span) leaf

(* Marker sum over one output's row goals: conses value keys with no
   membership test, then totals them. *)
and marker_output_sum scope (span : Builder.span) (loc : Syntax.span)
    bound value_name goals =
  let* nil = mk_nil_data scope span in
  let mode0 = Fold { acc = nil; value = value_name; fail = nil } in
  let leaf bound1 seen rowkey =
    sum_leaf scope span loc bound Key_marker value_name [] bound1 seen
      rowkey
  in
  let* seen_final = enum_goals scope goals bound mode0 nil nil leaf in
  sum_keys scope span seen_final (fun total -> Ok total)

(* Per-output total for a direct call to a whitelisted relation:
   [Some total] when the library clause still matches its verified
   shape, [None] (run the general fold) otherwise. [value_name] is
   [Some] for a sum (its value selector) and [None] for a count. *)
and dedicated_output_total scope (span : Builder.span)
    (loc : Syntax.span) bound ~value_name name args =
  if not (scoped_output_relation name) then Ok None
  else (
    match List.assoc_opt (name, List.length args) scope.libraries with
    | Some [ clause ] -> (
        let* prefix = inline_prefix scope span loc bound clause args in
        match prefix.suffix with
        | _ :: _ -> Ok None
        | [] -> (
            match split_output_clause prefix.renamed with
            | Some (pre, [ outs_arg; out_arg ], post) -> (
                match (outs_arg, out_arg) with
                | T.A_var outs_name, T.A_var out_name
                  when output_pre_ok scope pre && output_post_ok scope post ->
                    let zero = Builder.integer span Z.zero in
                    let mode_pre =
                      Count { acc = zero; fail = zero; no_rowkey = true }
                    in
                    let* set0 = mk_nil_data scope span in
                    let leaf_pre bound1 _seen _rowkey =
                      match resolve_binding bound1 outs_name with
                      | Some (RData, outs_term) ->
                          let row element set total self tail =
                            let bound2 =
                              bind_name bound1 out_name element RData
                            in
                            let* inner =
                              match value_name with
                              | None ->
                                  marker_output_count scope span bound2 post
                              | Some value ->
                                  marker_output_sum scope span loc bound2
                                    value post
                            in
                            output_identity scope span element (fun ident ->
                                let* set' =
                                  with_prim scope span C.PMkCons
                                    [ ident; set ] (fun consed -> Ok consed)
                                in
                                let* total' =
                                  with_prim scope span C.PAdd
                                    [ total; inner ] (fun sum -> Ok sum)
                                in
                                skip_seen_key_lifted scope span ident set
                                  ~skip:
                                    (Builder.app span self
                                       [ tail; set; total ])
                                  ~count:
                                    (Builder.app span self
                                       [ tail; set'; total' ]))
                          in
                          walk_dedup_list scope span outs_term ~set:set0
                            ~total:zero row
                      | _ ->
                          lower_error loc
                            "cannot lower: the outputs list is not data"
                    in
                    let body bound' =
                      enum_goals scope pre bound' mode_pre zero
                        (Builder.unit span) leaf_pre
                    in
                    let rec wrap bound = function
                      | [] -> body bound
                      | (formal, scrutinee, user) :: rest ->
                          lower_pattern scope ~mode:mode_pre ~owned_reader:false
                            ~user_data:user
                            (rewrite_pattern prefix.rename formal)
                            ~scrutinee bound
                            (fun bound' -> wrap bound' rest)
                    in
                    let* body_term = wrap prefix.bound prefix.patterns in
                    let* total =
                      wrap_prefix scope span mode_pre prefix.prefix body_term
                    in
                    Ok (Some total)
                | _ -> Ok None)
            | _ -> Ok None)
        )
    | _ -> Ok None)

(* Decide what one count/sum leaf keys by. Inputs walk ledger-distinct
   rows (distinct by TxOutRef), so membership can never hit: counts use
   the integer counter. A fact-only relation whose head tuples
   enumerate pairwise distinct needs no dedup either, even filtered by
   an outer binding. Otherwise the full key: the head tuple alone for
   a derived relation, the walk rows alone for a direct imported
   relation. *)
and choose_leaf_key scope kind name arity actuals =
  match kind with
  | T.K_imported _
    when String.equal name "tx_input_value" || String.equal name "tx_mint" ->
      Key_marker
  | T.K_imported _ -> Key_direct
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
  | T.G_call { name; arity; args; kind; span = inner_span } -> (
      let args = freshen_wildcards scope args in
      let static =
        match kind with
        | T.K_imported _ -> None
        | T.K_declared _ | T.K_defined -> (
            try Some (static_aggregate scope bound name arity args None)
            with Static_bail -> None)
      in
      match static with
      | Some count ->
          out_unify scope ~mode span loc bound (T.A_var result) RInt
            (Builder.integer span count)
            (fun bound' -> k bound')
      | None -> (
          let* dedicated =
            dedicated_output_total scope span loc bound ~value_name:None
              name args
          in
          match dedicated with
          | Some total ->
              out_unify scope ~mode span loc bound (T.A_var result) RInt
                total (fun bound' -> k bound')
          | None ->
              let key = choose_leaf_key scope kind name arity args in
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
                | Key_derived | Key_direct ->
                    count_length scope span seen_final (fun total -> Ok total)
              in
              out_unify scope ~mode span loc bound (T.A_var result) RInt
                total (fun bound' -> k bound')))
  | _ -> lower_error loc "cannot lower: the count target is not a call"

and lower_sum scope (span : Builder.span) (loc : Syntax.span) bound
    ~inner:(inner : T.goal) ~value:(value : T.call_arg option)
    ~result:(result : string) ?(mode = Bool) k =
  match (inner, value) with
  | T.G_call { name; arity; args; kind; span = inner_span }, Some (T.A_var value_name)
    when not (String.equal value_name "_") -> (
      let args = freshen_wildcards scope args in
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
      | None -> (
          let* dedicated =
            dedicated_output_total scope span loc bound
              ~value_name:(Some value_name) name args
          in
          match dedicated with
          | Some total ->
              out_unify scope ~mode span loc bound (T.A_var result) RInt
                total (fun bound' -> k bound')
          | None ->
              let key = choose_leaf_key scope kind name arity args in
              let* seen0 = mk_nil_data scope span in
              let* rowkey0 = mk_nil_data scope span in
              let mode0 =
                Fold { acc = seen0; value = value_name; fail = seen0 }
              in
              let leaf bound1 seen rowkey =
                sum_leaf scope span loc bound key value_name args bound1
                  seen rowkey
              in
              let inner_goal =
                T.G_call { name; arity; args; kind; span = inner_span }
              in
              let* seen_final =
                enum_goals scope [ inner_goal ] bound mode0 seen0
                  rowkey0 leaf
              in
              let* total =
                sum_keys scope span seen_final (fun total -> Ok total)
              in
              out_unify scope ~mode span loc bound (T.A_var result) RInt
                total (fun bound' -> k bound')))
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
      let args = freshen_wildcards scope args in
      let static =
        match kind with
        | T.K_imported _ -> None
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
