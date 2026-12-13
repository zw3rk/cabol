(** Enhanced location tracking for accurate source mapping *)

open Cabol_common
open Ast

type loc_map = (string * loc) list

let collect_binding_locations term =
  let seen = Hashtbl.create 128 in
  let add location names facts =
    match location with
    | None -> facts
    | Some loc -> List.fold_left (fun facts name ->
        if Hashtbl.mem seen name then facts
        else begin
          Hashtbl.add seen name ();
          (name, loc) :: facts
        end) facts names
  in
  let rec walk location facts = function
    | Cps_ast.TLocated (loc, body) -> walk (Some loc) facts body
    | Cps_ast.TValue _ | Cps_ast.TVar _ | Cps_ast.TError _ -> facts
    | Cps_ast.TLet (name, value, body) ->
        walk location (walk location (add location [name] facts) value) body
    | Cps_ast.TLetCont (name, params, body, rest) ->
        walk location (walk location (add location (name :: params) facts) body) rest
    | Cps_ast.TApp (Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                    [Cps_ast.TVar param; body]) ->
        (* Case continuations bind fields as lambda parameters. *)
        walk location (add location [param] facts) body
    | Cps_ast.TApp (fn, args) ->
        List.fold_left (walk location) (walk location facts fn) args
    | Cps_ast.TContApp (_, args) | Cps_ast.TPrimApp (_, args, _) ->
        List.fold_left (walk location) facts args
    | Cps_ast.TIf (condition, yes, no) ->
        walk location (walk location (walk location facts condition) yes) no
    | Cps_ast.TConstr (_, fields) ->
        List.fold_left (walk location) facts fields
    | Cps_ast.TCase (s, branches) ->
        List.fold_left (walk location) (walk location facts s) branches
    | Cps_ast.TSelect (body, _) | Cps_ast.THalt body -> walk location facts body
  in
  List.rev (walk None [] term)

let cps_binding_locations term =
  Phase_timings.with_phase Phase_timings.Binding_locations (fun () ->
    collect_binding_locations term)

(** Markers for special contexts *)
let compute_expr_marker id = Printf.sprintf "_compute_expr_%s" id
let goback_return_marker id = Printf.sprintf "_goback_return_%s" id

(** Extract operator location from binary expression *)
let get_operator_loc expr _op =
  (* The operator is between the operands, so we estimate its position *)
  match expr.node with
  | AEBinary (left, _, right) ->
      (* Create a location for the operator between left and right *)
      { filename = expr.loc.filename;
        line_start = expr.loc.line_start;
        line_end = expr.loc.line_end;
        col_start = left.loc.col_end + 1;  (* After left operand *)
        col_end = right.loc.col_start - 1;  (* Before right operand *)
      }
  | _ -> expr.loc

(** Collect locations from arithmetic expressions with value mapping *)
let rec collect_arith_locs value_map acc expr =
  match expr.node with
  | AEOperand op -> 
      (* Track operand identifiers and constants *)
      (match op with
       | OpIdentifier id -> 
           (* Track the identifier *)
           let base = (id, expr.loc) :: acc in
           (* Also track its constant value if known *)
           (match List.assoc_opt id value_map with
            | Some n -> (Printf.sprintf "const_%d" n, expr.loc) :: base
            | None -> base)
       | OpInteger n -> 
           (Printf.sprintf "const_%d" n, expr.loc) :: acc
       | OpLiteral s ->
           (Printf.sprintf "const_str_%s" s, expr.loc) :: acc
       | _ -> acc)
  | AEBinary (left, op, right) ->
      let builtin_name = match op with
        | Add -> "addInteger"
        | Subtract -> "subtractInteger"
        | Multiply -> "multiplyInteger"
        | Divide -> "divideInteger"
      in
      (* Add operator location *)
      let op_loc = get_operator_loc expr op in
      let acc' = (builtin_name, op_loc) :: acc in
      (* Process operands *)
      let acc'' = collect_arith_locs value_map acc' left in
      collect_arith_locs value_map acc'' right
  | AELengthOf id ->
      (* Track the identifier whose list-length is taken plus the
         lengthOfList builtin marker at the expression location. *)
      (id, expr.loc) :: ("lengthOfList", expr.loc) :: acc

(** Collect locations from statements *)
let rec collect_stmt_locs value_map acc stmt =
  match stmt.node with
  | ComputeStmt { dest = id; expr; _ } ->
      (* Track the destination variable *)
      let acc' = (id, stmt.loc) :: acc in
      (* Track the entire COMPUTE expression *)
      let acc'' = (compute_expr_marker id, stmt.loc) :: acc' in
      (* Track arithmetic operations within *)
      collect_arith_locs value_map acc'' expr
      
  | MoveCorresponding (src, dest, _disclosure) ->
      (* Track both group identifiers *)
      (src, stmt.loc) :: (dest, stmt.loc) :: acc
  | MoveStmt (src, dst)
  | MoveDisclosureStmt (src, dst) ->
      (* Track the destination if it's a simple identifier *)
      let acc' = match dst with
        | OpIdentifier id -> (id, stmt.loc) :: acc
        | _ -> acc  (* Skip complex destinations for now *)
      in
      (* Track constants from MOVE statements *)
      let acc'' = match src.node with
        | OpInteger n ->
            (Printf.sprintf "const_%d" n, stmt.loc) :: acc'
        | OpLiteral s ->
            (Printf.sprintf "const_str_%s" s, stmt.loc) :: acc'
        | OpIdentifier id ->
            (* Track source identifier *)
            (id, stmt.loc) :: acc'
        | _ -> acc'
      in
      acc''
      
  | GobackStmt (Some return_val) ->
      (* Track GOBACK RETURNING as a composite span *)
      let goback_returning_loc = stmt.loc in
      let acc' = ("GOBACK RETURNING", goback_returning_loc) :: acc in
      (* Also track the return value *)
      (match return_val with
       | OpIdentifier id -> 
           (id, stmt.loc) :: 
           (* Keep the marker for internal use *)
           (goback_return_marker id, stmt.loc) :: acc'
       | _ -> acc')
       
  | IfStmt { condition; then_stmts; else_stmts; _ } ->
      let acc' = collect_condition_locs value_map acc condition in
      let acc'' = List.fold_left (collect_stmt_locs value_map) acc' then_stmts in
      Option.fold ~none:acc'' ~some:(List.fold_left (collect_stmt_locs value_map) acc'') else_stmts
      
  | EvaluateStmt { when_clauses; when_other; _ } ->
      let acc' = List.fold_left (fun acc (_, stmts) ->
        List.fold_left (collect_stmt_locs value_map) acc stmts) acc when_clauses in
      Option.fold ~none:acc' ~some:(List.fold_left (collect_stmt_locs value_map) acc') when_other

  | EvaluateMatchingStmt { scrutinee; arms; when_other } ->
      let acc' = (scrutinee, stmt.loc) :: acc in
      let acc'' = List.fold_left (fun acc arm ->
        let acc_binds = List.fold_left
          (fun a id -> if id = "_" then a else (id, stmt.loc) :: a)
          acc arm.arm_binds
        in
        List.fold_left (collect_stmt_locs value_map) acc_binds arm.arm_stmts
      ) acc' arms in
      Option.fold ~none:acc'' ~some:(List.fold_left (collect_stmt_locs value_map) acc'') when_other
      
  | PerformStmt perform -> (
      match perform with
      | PerformParagraph para ->
          (para, stmt.loc) :: acc
      | PerformThru { from_para; to_para } ->
          (from_para, stmt.loc) :: (to_para, stmt.loc) :: acc
      | PerformVarying { varying; until; body; _ } ->
          let acc' = (varying, stmt.loc) :: acc in
          let acc'' = collect_condition_locs value_map acc' until in
          List.fold_left (collect_stmt_locs value_map) acc'' body
      | PerformUntil { until; body } ->
          let acc' = collect_condition_locs value_map acc until in
          List.fold_left (collect_stmt_locs value_map) acc' body
      | PerformVaryingMap { key_var; value_var; map_name; body } ->
          let acc' =
            (key_var, stmt.loc)
            :: (value_var, stmt.loc)
            :: (map_name, stmt.loc)
            :: acc
          in
          List.fold_left (collect_stmt_locs value_map) acc' body
      | PerformTimes { count; body } ->
          (* Lane 44 r7 (G1): the count is a read (identifier) or a
             literal; the internal counter binds no source name. *)
          let acc' =
            match count.node with
            | OpIdentifier id -> (id, stmt.loc) :: acc
            | _ -> acc
          in
          List.fold_left (collect_stmt_locs value_map) acc' body
      | PerformTestAfter inner -> (
          match inner with
          | PerformVarying { varying; until; body; _ } ->
              let acc' = (varying, stmt.loc) :: acc in
              let acc'' = collect_condition_locs value_map acc' until in
              List.fold_left (collect_stmt_locs value_map) acc'' body
          | PerformUntil { until; body } ->
              let acc' = collect_condition_locs value_map acc until in
              List.fold_left (collect_stmt_locs value_map) acc' body
          | PerformVaryingMap { key_var; value_var; map_name; body } ->
              let acc' =
                (key_var, stmt.loc)
                :: (value_var, stmt.loc)
                :: (map_name, stmt.loc)
                :: acc
              in
              List.fold_left (collect_stmt_locs value_map) acc' body
          | PerformTimes { count; body } ->
              let acc' =
                match count.node with
                | OpIdentifier id -> (id, stmt.loc) :: acc
                | _ -> acc
              in
              List.fold_left (collect_stmt_locs value_map) acc' body
          | PerformTestAfter _ | PerformParagraph _ | PerformThru _ ->
              acc))
      
  | DisplayStmt op ->
      (* Track display operands *)
      (match op with
       | OpIdentifier id -> (id, stmt.loc) :: acc
       | _ -> acc)
  | AddStmt { source; dest; _ } | SubtractStmt { source; dest; _ } ->
      (* ADD/SUBTRACT: both source and destination references attribute
         to the statement, so the source map points the reader at the
         arithmetic site rather than the level-01 declaration. *)
      let acc' = match source.node with
        | OpIdentifier id -> (id, stmt.loc) :: acc
        | _ -> acc
      in
      (match dest with
       | OpIdentifier id -> (id, stmt.loc) :: acc'
       | _ -> acc')
  | InspectStmt { target; tallying; for_what } ->
      let acc' = (target, stmt.loc) :: (tallying, stmt.loc) :: acc in
      (match for_what with
       | InspectIdentifier id | InspectAnyAsset id | InspectAll id ->
           (id, stmt.loc) :: acc')
  | InspectReplacingStmt { target; search; replacement; _ } ->
      let acc' = (target, stmt.loc) :: acc in
      let acc'' = match search with
        | OpIdentifier id -> (id, stmt.loc) :: acc'
        | _ -> acc'
      in
      (match replacement with
       | OpIdentifier id -> (id, stmt.loc) :: acc''
       | _ -> acc'')
  | ValidateStmt vtype ->
      let ids = match vtype with
        | ValidateSignature id
        | ValidateTimeAfter id
        | ValidateTimeBefore id
        | ValidateRangeEndAfter id ->
            [id]
        | ValidateSignatureThreshold { threshold_signers; threshold_present_flags; threshold_at_least } ->
            let present =
              match threshold_present_flags with Some flags -> flags | None -> []
            in
            let threshold_ids =
              match threshold_at_least with
              | OpIdentifier id -> [id]
              | _ -> []
            in
            threshold_signers @ present @ threshold_ids
      in
      List.fold_left (fun acc id -> (id, stmt.loc) :: acc) acc ids
  | AssertStmt atype ->
      let rec collect acc = function
        | AssertWithReason (atype, _) -> collect acc atype
        | AssertOutputHasValue (_, id)
        | AssertOutputAtScriptHash (_, id)
        | AssertOutputHasDatum (_, id)
        | AssertOutputMatches (_, id)
        | AssertMintedValue id
        | AssertTxInputAtScriptHash id -> (id, stmt.loc) :: acc
        | AssertOutputDatumFrom (_, source, replacements) ->
            let acc = (source, stmt.loc) :: acc in
            List.fold_left (fun acc r ->
              let acc = (r.replace_field, stmt.loc) :: acc in
              match r.replace_value with
              | OpIdentifier id -> (id, stmt.loc) :: acc
              | _ -> acc)
              acc replacements
        | AssertContinuingOutput (_, id, clauses) ->
            let acc = (id, stmt.loc) :: acc in
            List.fold_left (fun acc clause ->
              match clause with
              | ContinuingCount op ->
                  (match op with OpIdentifier id -> (id, stmt.loc) :: acc | _ -> acc)
              | ContinuingDatumConstr (_, ops) ->
                  List.fold_left (fun acc op ->
                    match op with
                    | OpIdentifier id -> (id, stmt.loc) :: acc
                    | _ -> acc) acc ops
              | ContinuingDatumFrom (source, replacements) ->
                  let acc = (source, stmt.loc) :: acc in
                  List.fold_left (fun acc r ->
                    let acc = (r.replace_field, stmt.loc) :: acc in
                    match r.replace_value with
                    | OpIdentifier id -> (id, stmt.loc) :: acc
                    | _ -> acc)
                    acc replacements
              | ContinuingValue (policy, name, expected) ->
                  List.fold_left (fun acc op ->
                    match op with
                    | OpIdentifier id -> (id, stmt.loc) :: acc
                    | _ -> acc) acc [policy; name; expected]
            ) acc clauses
        | AssertOutputDatumConstr (_, _, ops) ->
            (* Variadic Constr datum uses operands rather than a
               single named identifier. Collect identifiers from
               each operand so LSP "find references" finds them. *)
            List.fold_left (fun acc op ->
              match op with
              | OpIdentifier id -> (id, stmt.loc) :: acc
              | _ -> acc) acc ops
      in
      collect acc atype
  | StringStmt { sources; target; _ } ->
      let acc' = (target, stmt.loc) :: acc in
      List.fold_left (fun a (op, _) ->
        match op with
        | OpIdentifier id -> (id, stmt.loc) :: a
        | _ -> a
      ) acc' sources
  | UnstringStmt { source; targets; _ } ->
      let acc' = match source with
        | OpIdentifier id -> (id, stmt.loc) :: acc
        | _ -> acc
      in
      List.fold_left (fun a tgt -> (tgt, stmt.loc) :: a) acc' targets
  | SetStmt s -> (
      match s with
      | SetIndex (id, _) -> (id, stmt.loc) :: acc
      | SetCondition (id, _) -> (id, stmt.loc) :: acc)
  | SearchStmt s -> (
      match s with
      | SearchBasic { table_name; varying; at_end; when_clauses } ->
          let acc' = (table_name, stmt.loc) :: acc in
          let acc'' = match varying with
            | Some id -> (id, stmt.loc) :: acc'
            | None -> acc'
          in
          let acc''' = List.fold_left (collect_stmt_locs value_map) acc'' at_end in
          List.fold_left (fun a (cond, stmts) ->
            let a' = collect_condition_locs value_map a cond in
            List.fold_left (collect_stmt_locs value_map) a' stmts
          ) acc''' when_clauses
      | SearchAll { table_name; at_end; when_clause = (cond, stmts) } ->
          let acc' = (table_name, stmt.loc) :: acc in
          let acc'' = List.fold_left (collect_stmt_locs value_map) acc' at_end in
          let acc''' = collect_condition_locs value_map acc'' cond in
          List.fold_left (collect_stmt_locs value_map) acc''' stmts)
  | CallStmt { using_params; returning; _ } ->
      let acc' = match returning with
        | Some id -> (id, stmt.loc) :: acc
        | None -> acc
      in
      List.fold_left (fun a op ->
        match op with
        | OpIdentifier id -> (id, stmt.loc) :: a
        | _ -> a
      ) acc' using_params
  | RejectStmt _
  | RejectTransactionStmt _
  | AcceptStmt
  | GobackStmt _   (* The Some-case is handled separately above. *)
  | ExitCircuitStmt
  | ExitPerformStmt
  | ExitPerformCycleStmt
  | ContinueStmt -> acc

and collect_condition_locs value_map acc cond =
  match cond.node with
  | CondCompare (left, _, right) ->
      let acc' = collect_arith_locs value_map acc left in
      collect_arith_locs value_map acc' right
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
      let acc' = collect_condition_locs value_map acc left in
      collect_condition_locs value_map acc' right
  | CondNot c -> collect_condition_locs value_map acc c
  | _ -> acc

(** Collect locations from data entries *)
let collect_data_entry_locs acc entry =
  match entry.node with
  | DataDescription { name; value; _ } -> 
      let base = (name, entry.loc) :: acc in
      (* Also map the initial value to support constant folding *)
      (match value with
       | Some (OpInteger n) -> 
           (Printf.sprintf "const_%d" n, entry.loc) :: base
       | _ -> base)
  | ConditionName { cn_name; _ } -> (cn_name, entry.loc) :: acc

(** Build enhanced location map from program *)
let build_enhanced_loc_map program =
  (* Add program-level location from IDENTIFICATION DIVISION *)
  let program_locs = [
    (program.identification.node.contract_id, program.identification.loc);
    ("_program", program.identification.loc);  (* Special marker for overall program location *)
  ] in
  
  (* Collect from data division and build a value map *)
  let dd = program.data.node in
  
  (* Build a map of variable names to their initial values *)
  let value_map = List.fold_left (fun acc entry ->
    match entry.node with
    | DataDescription { name; value = Some (OpInteger n); _ } ->
        (name, n) :: acc
    | _ -> acc
  ) [] dd.working_storage in
  
  (* Collect from data division. Each linkage record's level-01
     name (e.g. VESTING-DATUM, VESTING-TRANSACTION) is added alongside
     the subordinates so [span_final_complete.find_loc] can resolve
     LINKAGE parameters in the V3 preamble back to the LINKAGE
     SECTION line they were declared on. Without this the level-01
     names fall through to the program-level loc and every
     [Variable(VESTING_TRANSACTION)] span in the UPLC degenerates to the
     IDENTIFICATION DIVISION position. *)
  let data_locs =
    let ws_locs = List.fold_left collect_data_entry_locs [] dd.working_storage in
    let linkage_locs = List.fold_left (fun acc (name, loc, entries) ->
      let acc' = (name, loc) :: acc in
      List.fold_left collect_data_entry_locs acc' entries
    ) [] dd.linkage_records in
    ws_locs @ linkage_locs
  in
  
  (* Collect from procedure division *)
  let proc = program.procedure.node in
  let proc_locs = List.fold_left (fun acc para ->
    List.fold_left (fun acc' stmts ->
      List.fold_left (collect_stmt_locs value_map) acc' stmts
    ) acc para.node.sentences
  ) [] proc.paragraphs in

  program_locs @ data_locs @ List.rev proc_locs

(** Split version: returns (decl_locs, use_locs).
    decl_locs covers program-level + data-division entries (the
    binder/declaration site of every named identifier).
    use_locs covers procedure-division references (the
    actual use site of each identifier in code).
    The source-map layer can then prefer use_locs over decl_locs
    when both exist for the same name. *)
let build_split_loc_map program =
  let program_locs = [
    (program.identification.node.contract_id, program.identification.loc);
    ("_program", program.identification.loc);
  ] in
  let dd = program.data.node in
  let value_map = List.fold_left (fun acc entry ->
    match entry.node with
    | DataDescription { name; value = Some (OpInteger n); _ } ->
        (name, n) :: acc
    | _ -> acc
  ) [] dd.working_storage in
  let data_locs =
    let ws_locs = List.fold_left collect_data_entry_locs [] dd.working_storage in
    let linkage_locs = List.fold_left (fun acc (name, loc, entries) ->
      let acc' = (name, loc) :: acc in
      List.fold_left collect_data_entry_locs acc' entries
    ) [] dd.linkage_records in
    ws_locs @ linkage_locs
  in
  let proc = program.procedure.node in
  let proc_locs = List.fold_left (fun acc para ->
    List.fold_left (fun acc' stmts ->
      List.fold_left (collect_stmt_locs value_map) acc' stmts
    ) acc para.node.sentences
  ) [] proc.paragraphs in
  (program_locs @ data_locs, List.rev proc_locs)
