(** Add location information to CPS terms *)

open Cabol_common
open Ast

type loc_map = (string * loc) list

(** Collect locations from arithmetic expressions *)
let rec collect_arith_locs acc expr =
  match expr.node with
  | AEOperand _op -> acc  (* Operands in arithmetic expressions don't have locations *)
  | AEBinary (left, _, right) ->
      let acc' = collect_arith_locs acc left in
      collect_arith_locs acc' right

(** Collect locations from statements *)
let rec collect_stmt_locs acc stmt =
  match stmt.node with
  | ComputeStmt { dest = id; expr; _ } ->
      (* Track the destination variable and the compute operation *)
      let acc' = (id, stmt.loc) :: acc in
      (* Track the arithmetic operation location - using builtin names *)
      let acc'' = match expr.node with
        | AEBinary (_, op, _) ->
            let builtin_name = match op with
              | Add -> "addInteger"
              | Subtract -> "subtractInteger"
              | Multiply -> "multiplyInteger"
              | Divide -> "divideInteger"
            in
            (* Also track the continuation that will be generated *)
            let cont_markers = [
              (builtin_name, stmt.loc);
              ("_compute_cont", stmt.loc);  (* Mark where continuations come from *)
            ] in
            cont_markers @ acc'
        | _ -> acc'
      in
      collect_arith_locs acc'' expr
  | MoveCorresponding (src, dest) ->
      (* Track both group identifiers *)
      (src, stmt.loc) :: (dest, stmt.loc) :: acc
  | MoveStmt (src, dst) ->
      (* Track the destination if it's a simple identifier *)
      let acc' = match dst with
        | OpIdentifier id -> (id, stmt.loc) :: acc
        | _ -> acc  (* Skip complex destinations for now *)
      in
      (* Track constants from MOVE statements *)
      let acc'' = match src.node with
        | OpInteger n ->
            (* Map the integer constant to this MOVE statement *)
            (Printf.sprintf "const_%d" n, stmt.loc) :: acc'
        | OpLiteral s ->
            (* Map string constants *)
            (Printf.sprintf "const_str_%s" s, stmt.loc) :: acc'
        | _ -> acc'
      in
      acc''
  | IfStmt { condition; then_stmts; else_stmts; _ } ->
      let acc' = collect_condition_locs acc condition in
      let acc'' = List.fold_left collect_stmt_locs acc' then_stmts in
      Option.fold ~none:acc'' ~some:(List.fold_left collect_stmt_locs acc'') else_stmts
  | EvaluateStmt { when_clauses; when_other; _ } ->
      let acc' = List.fold_left (fun acc (_, stmts) ->
        List.fold_left collect_stmt_locs acc stmts) acc when_clauses in
      Option.fold ~none:acc' ~some:(List.fold_left collect_stmt_locs acc') when_other
  | PerformStmt perform -> (
      match perform with
      | PerformParagraph para ->
          (para, stmt.loc) :: acc
      | PerformThru { from_para; to_para } ->
          (from_para, stmt.loc) :: (to_para, stmt.loc) :: acc
      | PerformVarying { varying; until; body; _ } ->
          let acc' = (varying, stmt.loc) :: acc in
          let acc'' = collect_condition_locs acc' until in
          List.fold_left collect_stmt_locs acc'' body
      | PerformUntil { until; body } ->
          let acc' = collect_condition_locs acc until in
          List.fold_left collect_stmt_locs acc' body)
  | DisplayStmt _op -> 
      acc  (* Display operands don't have location info *)
  | GobackStmt (Some return_val) ->
      (* Track the return value location for GOBACK RETURNING *)
      (match return_val with
       | OpIdentifier id -> (id, stmt.loc) :: acc
       | _ -> acc)
  | _ -> acc

and collect_condition_locs acc cond =
  match cond.node with
  | CondCompare (left, _, right) ->
      let acc' = collect_arith_locs acc left in
      collect_arith_locs acc' right
  | CondIdentifier (id, cond_name) ->
      (id, cond.loc) :: (cond_name, cond.loc) :: acc
  | CondQualified (cond_name, field, record) ->
      (cond_name, cond.loc) :: (field, cond.loc) :: (record, cond.loc) :: acc
  | CondContains (list, item) ->
      (list, cond.loc) :: (item, cond.loc) :: acc
  | CondContainsOp (list, _item) ->
      (list, cond.loc) :: acc
  | CondIn (_item, array) ->
      (array, cond.loc) :: acc
  | CondAnd (left, right) | CondOr (left, right) ->
      let acc' = collect_condition_locs acc left in
      collect_condition_locs acc' right
  | CondNot c -> collect_condition_locs acc c
  | _ -> acc

(** Collect locations from data entries *)
let collect_data_entry_locs acc entry =
  match entry.node with
  | DataDescription { name; _ } -> (name, entry.loc) :: acc
  | ConditionName { cn_name; _ } -> (cn_name, entry.loc) :: acc

(** Build location map from program *)
let build_loc_map program =
  (* Collect from data division *)
  let data_locs = 
    let dd = program.data.node in
    let ws_locs = List.fold_left collect_data_entry_locs [] dd.working_storage in
    let linkage_locs = List.fold_left (fun acc (_, _, entries) ->
      List.fold_left collect_data_entry_locs acc entries
    ) [] dd.linkage_records in
    ws_locs @ linkage_locs
  in
  
  (* Collect from procedure division *)
  let proc = program.procedure.node in
  let proc_locs = List.fold_left (fun acc para ->
    List.fold_left (fun acc' stmts ->
      List.fold_left collect_stmt_locs acc' stmts
    ) acc para.node.sentences
  ) [] proc.paragraphs in
  
  data_locs @ proc_locs

(** Find location for an identifier *)
let find_loc loc_map id =
  try Some (List.assoc id loc_map)
  with Not_found -> None

(** Add locations to CPS term *)
let rec add_locs_to_term loc_map term =
  let open Cps_loc_ast in
  match term with
  | Cps_ast.TVar v -> 
      with_loc ?loc:(find_loc loc_map v) (TVar v)
  | Cps_ast.TValue v -> 
      with_loc (TValue v)
  | Cps_ast.TLet (x, e1, e2) ->
      let loc = find_loc loc_map x in
      with_loc ?loc (TLet (x, add_locs_to_term loc_map e1, add_locs_to_term loc_map e2))
  | Cps_ast.TLetCont (k, params, body, rest) ->
      with_loc (TLetCont (k, params, 
                          add_locs_to_term loc_map body,
                          add_locs_to_term loc_map rest))
  | Cps_ast.TApp (f, args) ->
      with_loc (TApp (add_locs_to_term loc_map f,
                      List.map (add_locs_to_term loc_map) args))
  | Cps_ast.TContApp (k, args) ->
      with_loc (TContApp (k, List.map (add_locs_to_term loc_map) args))
  | Cps_ast.TPrimApp (op, args, k) ->
      with_loc (TPrimApp (op, List.map (add_locs_to_term loc_map) args, k))
  | Cps_ast.TIf (c, t, e) ->
      with_loc (TIf (add_locs_to_term loc_map c,
                     add_locs_to_term loc_map t,
                     add_locs_to_term loc_map e))
  | Cps_ast.TRecord fields ->
      with_loc (TRecord (List.map (fun (l, t) -> (l, add_locs_to_term loc_map t)) fields))
  | Cps_ast.TSelect (t, f) ->
      with_loc (TSelect (add_locs_to_term loc_map t, f))
  | Cps_ast.TCase (t, cases, default) ->
      with_loc (TCase (add_locs_to_term loc_map t,
                       List.map (fun (p, t) -> (p, add_locs_to_term loc_map t)) cases,
                       Option.map (add_locs_to_term loc_map) default))
  | Cps_ast.THalt t ->
      with_loc (THalt (add_locs_to_term loc_map t))
  | Cps_ast.TError msg ->
      with_loc (TError msg)

(** Add locations to a CPS program *)
let add_locations loc_map prog =
  Cps_loc_ast.{
    name = prog.Cps_ast.name;
    params = prog.Cps_ast.params;
    body = add_locs_to_term loc_map prog.Cps_ast.body;
  }