(** Performance optimizations for CPS transformation *)

module StringMap = Map.Make(String)

(** Merge condition lists efficiently using a map *)
let merge_condition_lists lists =
  let map = 
    List.fold_left
      (fun acc_map (var, conds) ->
        StringMap.update var 
          (function
            | None -> Some conds
            | Some existing -> Some (conds @ existing))
          acc_map)
      StringMap.empty
      lists
  in
  StringMap.bindings map

(** Compute the default initial value for a data description based on
    its USAGE, VALUE, and PIC clauses. *)
let default_value_of_desc (desc : Cabol_common.Ast.data_description) =
  match desc.usage with
  | Some Cabol_common.Ast.Binary -> Transform_utils.mk_value (Cps_ast.VString "")
  | _ -> (
      match desc.value with
      | Some (Cabol_common.Ast.OpInteger n) -> Transform_utils.mk_value (Cps_ast.VInt n)
      | Some (Cabol_common.Ast.OpLiteral s) -> Transform_utils.mk_value (Cps_ast.VString s)
      | Some _ -> Transform_utils.mk_value (Cps_ast.VInt 0)
      | None -> (
          match desc.picture with
          | Some pic when String.contains pic '9' ->
              Transform_utils.mk_value (Cps_ast.VInt 0)
          | _ -> Transform_utils.mk_value (Cps_ast.VString "")))

(** Build variable initialization list, recursing into subordinates so
    that nested WS fields (e.g. level-10 items under level-05 groups)
    also get TLet bindings. Without this recursion, references to
    subordinate fields produce unbound variables in the generated UPLC. *)
let build_var_init_list entries =
  let rec collect acc entries =
    List.fold_left
      (fun acc entry ->
        match entry.Cabol_common.Ast.node with
        | Cabol_common.Ast.DataDescription desc ->
            let acc = (desc.name, default_value_of_desc desc) :: acc in
            (* Recurse into subordinates to initialize nested fields *)
            collect acc desc.subordinates
        | Cabol_common.Ast.ConditionName _ -> acc)
      acc entries
  in
  collect [] entries

(** Efficient field position assignment *)
let assign_field_positions entries =
  let rec aux pos acc = function
    | [] -> List.rev acc
    | entry :: rest -> (
        match entry.Cabol_common.Ast.node with
        | Cabol_common.Ast.DataDescription desc ->
            aux (pos + 1) ((desc.name, pos) :: acc) rest
        | Cabol_common.Ast.ConditionName _ ->
            aux pos acc rest)
  in
  aux 0 [] entries

(** Memoization table for field lookups (reserved for future use) *)
module FieldMemo = struct
  let table = Hashtbl.create 64

  let _clear () = Hashtbl.clear table

  let _find_or_compute key compute_fn =
    match Hashtbl.find_opt table key with
    | Some result -> result
    | None ->
        let result = compute_fn () in
        Hashtbl.add table key result;
        result
end