(** Track statement locations for debugging support *)

open Cabol_common.Ast

type stmt_loc = {
  kind : string;
  loc : loc;
  desc : string;
}

(** Generate a unique statement marker *)
let stmt_marker kind num = Printf.sprintf "@@stmt_%s_%d" kind num

let counter = ref 0

let reset_statement_counter () = counter := 0

let fresh_stmt_id kind =
  incr counter;
  stmt_marker kind !counter

(** Collect statement locations from AST *)
let rec collect_stmt_locs acc (stmt : Cabol_common.Ast.statement Cabol_common.Ast.node) =
  let loc = stmt.loc in
  match stmt.node with
  | ComputeStmt { dest = id; _ } ->
      let marker = fresh_stmt_id "compute" in
      let _desc = Printf.sprintf "COMPUTE %s" id in
      (marker, loc) :: acc
      
  | MoveCorresponding (src, dest) ->
      let marker = fresh_stmt_id "move_corr" in
      let _desc = Printf.sprintf "MOVE CORRESPONDING %s TO %s" src dest in
      (marker, loc) :: acc
  | MoveStmt (_src, dst) ->
      let marker = fresh_stmt_id "move" in
      let _desc = Printf.sprintf "MOVE to %s" (Cabol_common.Ast_pp.show_operand dst) in
      (marker, loc) :: acc
      
  | IfStmt { condition = _; then_stmts; else_stmts; _ } ->
      let marker = fresh_stmt_id "if" in
      let acc' = (marker, loc) :: acc in
      let acc'' = List.fold_left collect_stmt_locs acc' then_stmts in
      Option.fold ~none:acc'' ~some:(List.fold_left collect_stmt_locs acc'') else_stmts
      
  | PerformStmt perform -> (
      let marker = fresh_stmt_id "perform" in
      match perform with
      | PerformParagraph para ->
          let _desc = Printf.sprintf "PERFORM %s" para in
          (marker, loc) :: acc
      | PerformThru { from_para; to_para } ->
          let _desc = Printf.sprintf "PERFORM %s THRU %s" from_para to_para in
          (marker, loc) :: acc
      | PerformVarying { varying; body; _ } ->
          let _desc = Printf.sprintf "PERFORM VARYING %s" varying in
          let acc' = (marker, loc) :: acc in
          List.fold_left collect_stmt_locs acc' body
      | PerformUntil { body; _ } ->
          let acc' = (marker, loc) :: acc in
          List.fold_left collect_stmt_locs acc' body)
      
  | GobackStmt _ ->
      let marker = fresh_stmt_id "goback" in
      (marker, loc) :: acc
      
  | AcceptStmt ->
      let marker = fresh_stmt_id "accept" in
      (marker, loc) :: acc
      
  | RejectStmt _ ->
      let marker = fresh_stmt_id "reject" in
      (marker, loc) :: acc
      
  | ValidateStmt _ ->
      let marker = fresh_stmt_id "validate" in
      (marker, loc) :: acc
      
  | AssertStmt _ ->
      let marker = fresh_stmt_id "assert" in
      (marker, loc) :: acc
      
  | DisplayStmt _ ->
      let marker = fresh_stmt_id "display" in
      (marker, loc) :: acc
      
  | AddStmt _ ->
      let marker = fresh_stmt_id "add" in
      (marker, loc) :: acc
      
  | SubtractStmt _ ->
      let marker = fresh_stmt_id "subtract" in
      (marker, loc) :: acc
      
  | EvaluateStmt { when_clauses; when_other; _ } ->
      let marker = fresh_stmt_id "evaluate" in
      let acc' = (marker, loc) :: acc in
      let acc'' = List.fold_left (fun acc (_, stmts) ->
        List.fold_left collect_stmt_locs acc stmts
      ) acc' when_clauses in
      Option.fold ~none:acc'' ~some:(List.fold_left collect_stmt_locs acc'') when_other
      
  | InspectStmt _ | InspectReplacingStmt _ ->
      let marker = fresh_stmt_id "inspect" in
      (marker, loc) :: acc

  | StringStmt _ ->
      let marker = fresh_stmt_id "string" in
      (marker, loc) :: acc
      
  | UnstringStmt _ ->
      let marker = fresh_stmt_id "unstring" in
      (marker, loc) :: acc
      
  | SetStmt _ ->
      let marker = fresh_stmt_id "set" in
      (marker, loc) :: acc
      
  | SearchStmt _ ->
      let marker = fresh_stmt_id "search" in
      (marker, loc) :: acc
      
  | CallStmt _ ->
      let marker = fresh_stmt_id "call" in
      (marker, loc) :: acc

  | ExitPerformStmt ->
      let marker = fresh_stmt_id "exit_perform" in
      (marker, loc) :: acc

  | ContinueStmt ->
      let marker = fresh_stmt_id "continue" in
      (marker, loc) :: acc

let collect_statement_locations program =
  counter := 0;  (* Reset counter *)
  let proc = program.procedure.node in
  let stmt_locs = List.fold_left (fun acc para ->
    List.fold_left (fun acc' stmts ->
      List.fold_left collect_stmt_locs acc' stmts
    ) acc para.node.sentences
  ) [] proc.paragraphs in
  List.map (fun (marker, loc) ->
    let kind = 
      if String.contains marker '_' then
        let parts = String.split_on_char '_' marker in
        if List.length parts >= 2 then List.nth parts 1 else "stmt"
      else "stmt"
    in
    { kind; loc; desc = marker }
  ) stmt_locs

let collect_all_locations program =
  (* First get identifier locations using existing function *)
  let id_locs = Add_locations.build_loc_map program in
  
  (* Then get statement locations *)
  let stmt_locs = collect_statement_locations program in
  let stmt_locs_as_pairs = List.map (fun sl -> (sl.desc, sl.loc)) stmt_locs in
  
  (* Combine both *)
  id_locs @ stmt_locs_as_pairs