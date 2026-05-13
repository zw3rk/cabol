(** Utility functions for CPS transformation
    
    This module contains common utility functions extracted from the main
    transform module to reduce code duplication. *)

open Cabol_common.Ast
open Cps_ast

(** Generate fresh variable names *)
let var_counter = ref 0

let fresh_var prefix =
  incr var_counter;
  Printf.sprintf "%s_%d" prefix !var_counter

let reset_var_counter () = var_counter := 0

let fresh_cont prefix = fresh_var (prefix ^ "_k")

(** Create basic CPS terms *)
let mk_var v = TVar v
let mk_value v = TValue v

(** True iff [term] reaches a [TValue VUnit] leaf along some continuation
    path. Only walks continuation positions (TLet body, TLetCont cont_body,
    TIf branches) — never argument positions. *)
let rec has_terminal_unit term =
  match term with
  | TValue VUnit -> true
  | TLet (_, _, body) -> has_terminal_unit body
  | TLetCont (_, _, cont_body, _) -> has_terminal_unit cont_body
  | TIf (_, then_br, else_br) ->
      has_terminal_unit then_br || has_terminal_unit else_br
  | _ -> false

(** Replace every [TValue VUnit] leaf reachable along continuation paths
    with [replacement]. Mirrors has_terminal_unit's traversal — leaves
    THalt/TError/TVar/TPrimApp/TApp untouched so error/halt short-circuits
    are preserved. *)
let rec replace_terminal_unit term replacement =
  match term with
  | TValue VUnit -> replacement
  | TLet (x, e, body) ->
      TLet (x, e, replace_terminal_unit body replacement)
  | TLetCont (k, params, cont_body, arg) ->
      TLetCont (k, params, replace_terminal_unit cont_body replacement, arg)
  | TIf (cond, then_br, else_br) ->
      TIf (cond,
        replace_terminal_unit then_br replacement,
        replace_terminal_unit else_br replacement)
  | _ -> term

(** Field resolution utilities *)
module FieldResolver = struct
  type field_info = {
    record_name : string;
    field_name : string;
    param_name : string;
  }

  (** Find a field in linkage records *)
  let find_field_in_linkage linkage_fields linkage_param_names field_names =
    let rec check_records records params =
      match (records, params) with
      | (record_name, fields) :: rest_records, param_name :: rest_params -> (
          let rec check_fields fnames =
            match fnames with
            | [] -> None
            | fname :: rest -> (
                try
                  let _ = List.assoc fname fields in
                  Some { record_name; field_name = fname; param_name }
                with Not_found -> check_fields rest)
          in
          match check_fields field_names with
          | Some info -> Some info
          | None -> check_records rest_records rest_params)
      | _ -> None
    in
    check_records linkage_fields linkage_param_names

  (** Build nested field access *)
  let build_field_access param_name field_names =
    let rec build acc = function
      | [] -> acc
      | fname :: rest -> build (TSelect (acc, fname)) rest
    in
    build (mk_var param_name) field_names
end

(** List operation utilities *)
module ListOps = struct
  (** Map with index *)
  let mapi f list =
    let rec aux i = function
      | [] -> []
      | x :: xs -> f i x :: aux (i + 1) xs
    in
    aux 0 list

  (** Fold with early termination *)
  let fold_until f init list =
    let rec aux acc = function
      | [] -> (acc, None)
      | x :: xs -> (
          match f acc x with
          | `Continue acc' -> aux acc' xs
          | `Stop result -> (acc, Some result))
    in
    aux init list

  (** Find first matching element with mapping *)
  let find_map f list =
    let rec aux = function
      | [] -> None
      | x :: xs -> (
          match f x with
          | Some y -> Some y
          | None -> aux xs)
    in
    aux list
end

(** Condition name utilities *)
module ConditionNames = struct
  (** Collect condition names from data entries *)
  let rec collect_from_entries current_var acc entries =
    match entries with
    | [] -> acc
    | entry :: rest -> (
        match entry.node with
        | ConditionName { cn_name; cn_value; _ } ->
            let updated_acc =
              match List.assoc_opt current_var acc with
              | Some conditions -> 
                  (current_var, (cn_name, cn_value) :: conditions) :: 
                  List.remove_assoc current_var acc
              | None -> 
                  (current_var, [(cn_name, cn_value)]) :: acc
            in
            collect_from_entries current_var updated_acc rest
        | DataDescription { name; subordinates; _ } ->
            (* New variable context *)
            (* First process any subordinate condition names *)
            let acc_with_subordinates = collect_from_entries name acc subordinates in
            (* Then continue with the rest *)
            collect_from_entries name acc_with_subordinates rest)

  (** Lookup condition value *)
  let lookup_value condition_values var_name cond_name =
    match List.assoc_opt var_name condition_values with
    | Some conditions -> List.assoc_opt cond_name conditions
    | None -> None
end

(** Common CPS patterns *)
module CpsPatterns = struct
  (** Binary operation with continuation and assignment *)
  let binary_op_assign op left right dest cont_prefix =
    let k = fresh_cont cont_prefix in
    let result = fresh_var (cont_prefix ^ "_result") in
    TLetCont
      ( k,
        [ result ],
        TLet (dest, TVar result, mk_value VUnit),
        TPrimApp (op, [ left; right ], k) )

  (** Unary operation with continuation *)
  let unary_op op arg cont_prefix =
    let k = fresh_cont cont_prefix in
    let result = fresh_var (cont_prefix ^ "_result") in
    TLetCont
      ( k,
        [ result ],
        TVar result,
        TPrimApp (op, [ arg ], k) )

  (** Sequential composition of CPS terms.

      Statements terminate with [TValue VUnit] at the bottom of their
      continuation chain (after any nested TLet / TLetCont / TIf
      bindings introduced by the transform). We replace that terminal
      leaf with the sequenced rest so any bindings introduced along the
      way — tally counters, mutation re-bindings, local fix functions —
      stay in scope. Errors short-circuit; tail terms with no VUnit
      leaf (loop calls, halts) get evaluated and discarded via a fresh
      ignore binding. *)
  let rec sequence terms =
    match terms with
    | [] -> mk_value VUnit
    | [ t ] -> t
    | t :: rest ->
        let rest_term = sequence rest in
        match t with
        | TError _ -> t
        | _ when has_terminal_unit t -> replace_terminal_unit t rest_term
        | _ -> TLet (fresh_var "ignore", t, rest_term)

  (** Build if-then-else chain from conditions *)
  let rec build_if_chain build_test build_body clauses default =
    match clauses with
    | [] -> default
    | (cond, body) :: rest ->
        TIf (
          build_test cond,
          build_body body,
          build_if_chain build_test build_body rest default
        )
end

(** List update utilities *)
module ListUpdate = struct
  (* Simplified approach: for now, just fail with error *)
  let update_at_index _list_term _index _new_value =
    TError "Array assignment not yet implemented in UPLC backend"

  let update_at_dynamic_index _list_term _index_term _new_value =
    TError "Array assignment not yet implemented in UPLC backend"
end