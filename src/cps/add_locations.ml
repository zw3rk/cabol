(** Add location information to CPS terms *)

open Cabol_common
open Ast

type loc_map = (string * loc) list

(** Collect locations from statements *)
let rec collect_stmt_locs acc stmt =
  match stmt.node with
  | ComputeStmt (id, _) -> (id, stmt.loc) :: acc
  | MoveStmt (_, dst) -> (dst, stmt.loc) :: acc  
  | IfStmt { then_stmts; else_stmts; _ } ->
      let acc' = List.fold_left collect_stmt_locs acc then_stmts in
      Option.fold ~none:acc' ~some:(List.fold_left collect_stmt_locs acc') else_stmts
  | EvaluateStmt { when_clauses; when_other; _ } ->
      let acc' = List.fold_left (fun acc (_, stmts) ->
        List.fold_left collect_stmt_locs acc stmts) acc when_clauses in
      Option.fold ~none:acc' ~some:(List.fold_left collect_stmt_locs acc') when_other
  | PerformStmt { body; _ } ->
      List.fold_left collect_stmt_locs acc body
  | _ -> acc

(** Build location map from program *)
let build_loc_map program =
  let proc = program.procedure.node in
  let result = List.fold_left (fun acc para ->
    List.fold_left (fun acc' stmts ->
      List.fold_left collect_stmt_locs acc' stmts
    ) acc para.node.sentences
  ) [] proc.paragraphs in
  Printf.eprintf "Location map has %d entries\n" (List.length result);
  List.iter (fun (name, loc) ->
    Printf.eprintf "  %s -> %s:%d:%d\n" name loc.filename loc.line_start loc.col_start
  ) result;
  result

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