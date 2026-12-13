(** CBL-62 static source check: unsubscripted table-field references
    at element-value positions. Receives the desugared program from
    [Source_checks.validate]; see the interface for the rule. The
    classification and diagnostics mirror the retired legacy lowering's
    CBL-62 checks: nearest OCCURS ancestor-or-self,
    single-binding exemption, whole-table/display/group/88 special
    positions, and operand-span locations with statement fallback. *)

open Cabol_common.Ast
module Error = Transform_error

let up s = String.uppercase_ascii s
let same_ident a b = up a = up b

type env = {
  prog : program;
  ws : data_entry node list;
  linkage_records : (string * loc * data_entry node list) list;
  linkage_params : string list;
  exempt : string list; (* uppercase multiply-bound names *)
  redefines : (string * (string * Redefines_types.redefines_info)) list;
  bound : string list;
      (* uppercase names bound by an enclosing EVALUATE MATCHING arm,
         SEARCH VARYING clause, or PERFORM VARYING MAP: a bare read of
         such a name reads the binder, never the declared item *)
}

let is_exempt env name = List.mem (up name) env.exempt

let is_bound env name = List.mem (up name) env.bound

(* ---------- locations (same carriers as Source_refs) ---------- *)

let op_loc env fallback op =
  let spans = env.prog.read_operand_spans in
  match List.find_opt (fun (stored, _) -> stored == op) spans with
  | Some (_, loc) -> loc
  | None -> (
      match op with
      | OpIdentifier s -> (
          match
            List.find_opt
              (fun (stored, _) ->
                match stored with OpIdentifier t -> t == s | _ -> false)
              spans
          with
          | Some (_, loc) -> loc
          | None -> fallback)
      | _ -> fallback)

let id_loc env fallback name =
  let spans = env.prog.read_operand_spans in
  match
    List.find_opt
      (fun (stored, _) ->
        match stored with OpIdentifier t -> t == name | _ -> false)
      spans
  with
  | Some (_, loc) -> loc
  | None -> (
      match Transform_utils.occ_loc_of env.prog.occ_identities name with
      | Some loc -> loc
      | None -> fallback)

let write_loc env stmt target =
  match List.find_opt (fun (n, _) -> n == stmt) env.prog.write_span_stmts with
  | Some (_, locs) -> (
      match List.nth_opt locs target with Some l -> l | None -> stmt.loc)
  | None -> stmt.loc

(* ---------- the diagnostic ---------- *)

let raise_cbl62 loc field = function
  | None -> ()
  | Some (occurs_name, count) -> (
      let msg =
        match count with
        | Some n ->
            Printf.sprintf
              "error: [CBL-62] %s is a table field (%s OCCURS %d); use %s(n)"
              field occurs_name n field
        | None ->
            Printf.sprintf
              "error: [CBL-62] %s is a variable-length table (%s OCCURS \
               DYNAMIC); use %s(n)"
              field occurs_name field
      in
      Error.raise (Error.Located (Some loc, msg)))

(* ---------- OCCURS marks over declaration chains ---------- *)

let mark_of_desc (d : data_description) =
  match d.occurs with
  | Some (n, _) when n > 0 -> Some (d.name, Some n)
  | _ when d.occurs_dynamic -> Some (d.name, None)
  | _ -> None

let classify_chain chain =
  List.fold_left
    (fun nearest desc ->
      match mark_of_desc desc with Some _ as found -> found | None -> nearest)
    None chain

let rec ws_last_match_chain entries name path acc =
  List.fold_left
    (fun acc entry ->
      match entry.node with
      | DataDescription desc ->
          let path' = path @ [ desc ] in
          let acc = if same_ident desc.name name then Some path' else acc in
          ws_last_match_chain desc.subordinates name path' acc
      | ConditionName _ -> acc)
    acc entries

let ws_matching_chains entries field records =
  let rec walk ancestors_names ancestors_descs acc entries =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription desc ->
            let chain_here = ancestors_descs @ [ desc ] in
            let acc =
              if
                same_ident desc.name field
                && Field_resolver.qualifiers_match ~ancestors:ancestors_names
                     records
              then chain_here :: acc
              else acc
            in
            walk
              (ancestors_names @ [ desc.name ])
              chain_here acc desc.subordinates
        | ConditionName _ -> acc)
      acc entries
  in
  List.rev (walk [] [] [] entries)

let linkage_entries_of_record env record_name =
  List.find_map
    (fun (record_name', _, entries) ->
      if same_ident record_name' record_name then Some entries else None)
    env.linkage_records

let linkage_record_own_chain env record_name =
  let rec search ancestors entries =
    List.find_map
      (fun entry ->
        match entry.node with
        | DataDescription desc when same_ident desc.name record_name ->
            Some (List.rev (desc :: ancestors))
        | DataDescription desc -> search (desc :: ancestors) desc.subordinates
        | ConditionName _ -> None)
      entries
  in
  List.find_map (fun (_, _, entries) -> search [] entries) env.linkage_records

let rec walk_linkage_names entries names acc =
  match names with
  | [] -> Some (List.rev acc)
  | name :: rest ->
      List.find_map
        (fun entry ->
          match entry.node with
          | DataDescription desc when same_ident desc.name name ->
              walk_linkage_names desc.subordinates rest (desc :: acc)
          | _ -> None)
        entries

let linkage_result_chain env field (result : Field_resolver.resolution_result) =
  if result.field_path = [] then linkage_record_own_chain env result.param_name
  else
    let same_path a b =
      List.length a = List.length b && List.for_all2 same_ident a b
    in
    let decls =
      Field_resolver.linkage_declarations env.linkage_records env.linkage_params
        field
    in
    List.find_map
      (fun (param_name, ancestors, path) ->
        if
          (not (same_ident param_name result.param_name))
          || not (same_path path result.field_path)
        then None
        else
          match ancestors with
          | [] -> None
          | outer :: rest_anc -> (
              match linkage_entries_of_record env outer with
              | None -> None
              | Some entries -> (
                  match List.rev path with
                  | [] -> None
                  | leaf :: _ -> walk_linkage_names entries (rest_anc @ [ leaf ]) [])))
      decls

let classify_linkage_result env field result =
  match linkage_result_chain env field result with
  | None -> None
  | Some chain -> classify_chain chain

(* ---------- bare / qualified classification ---------- *)

let redefines_window_is_whole (info : Redefines_types.redefines_info) =
  let total_len =
    match info.Redefines_types.base_pic with
    | Some pic -> Redefines_utils.pic_length pic
    | None -> info.Redefines_types.offset + info.Redefines_types.length
  in
  info.Redefines_types.offset <= 0
  && total_len - info.Redefines_types.offset - info.Redefines_types.length <= 0

let mark_of_bare_no_redefines env name =
  match
    Field_resolver.find_field_hierarchical env.linkage_records env.linkage_params
      name
  with
  | Some result -> classify_linkage_result env name result
  | None -> (
      match ws_last_match_chain env.ws name [] None with
      | Some chain -> classify_chain chain
      | None -> None)

let rec mark_of_bare env seen name =
  if is_exempt env name || is_bound env name then None
  else
    match List.assoc_opt name env.redefines with
    | Some (_, info) when not (List.mem (up name) seen) ->
        if redefines_window_is_whole info then
          mark_of_bare env (up name :: seen) info.Redefines_types.base_field
        else None
    | _ -> mark_of_bare_no_redefines env name

let chain_of_bare_no_redefines env name =
  match
    Field_resolver.find_field_hierarchical env.linkage_records env.linkage_params
      name
  with
  | Some result -> linkage_result_chain env name result
  | None -> ws_last_match_chain env.ws name [] None

let mark_of_qualified env field records =
  if is_exempt env field then None
  else
    match
      Field_resolver.resolve_qualified_field env.linkage_records
        env.linkage_params field records
    with
    | Some result -> classify_linkage_result env field result
    | None -> (
        match ws_matching_chains env.ws field records with
        | [] -> mark_of_bare env [] field
        | chains -> classify_chain (List.hd (List.rev chains)))

let refuse_bare env loc name = raise_cbl62 loc name (mark_of_bare env [] name)

let refuse_qualified env loc field records =
  raise_cbl62 loc field (mark_of_qualified env field records)

(* Check the exact declaration selected by the operand. A nested
   field consumes one subscript at each enclosing table, outermost
   first. A flat leaf still uses the normal element reader. *)
let check_descent env loc field qualifiers indices =
  let module R = Field_resolver in
  let fail msg = Error.raise_located (Some loc) ("error: [CBL-82] " ^ msg) in
  let descent = match qualifiers with
    | [] -> R.find_occurs_descent env.linkage_records env.linkage_params field
    | qs -> R.find_occurs_descent_qualified env.linkage_records env.linkage_params field qs
  in
  (match descent with
   | R.No_occurs_above -> ()
   | R.Unsupported message -> fail message
   | R.Supported info ->
       let outer = match List.rev info.group_result.field_path with
         | name :: _ -> name
         | [] -> info.group_result.param_name
       in
       let levels = outer :: List.filter_map
         (function R.Table name -> Some name | R.Field _ -> None) info.steps in
       let need = List.length levels and got = List.length indices in
       if need <> got then fail (Printf.sprintf
         "%s needs %d subscript%s (one per OCCURS level: %s); got %d"
         field need (if need = 1 then "" else "s") (String.concat ", " levels) got));
  List.iter (function
    | OpInteger i when i < 1 ->
        Error.raise_located (Some loc)
          (Printf.sprintf "%s index %d is not 1-based" field i)
    | _ -> ()) indices

let rec refuse_operand env fallback op =
  let loc = op_loc env fallback op in
  match op with
  | OpIdentifier id -> refuse_bare env loc id
  | OpQualified (field, record) -> refuse_qualified env loc field [ record ]
  | OpQualifiedMulti (field, records) -> refuse_qualified env loc field records
  | OpArrayAccess (name, indices) ->
      check_descent env loc name [] indices;
      List.iter (refuse_operand env loc) indices
  | OpQualifiedArray (name, parent, indices) ->
      check_descent env loc name [parent] indices;
      List.iter (refuse_operand env loc) indices
  | OpFunctionCall (fname, args) ->
      let whole =
        match
          Cabol_validation.Type_checker.function_list_positions fname
            (List.length args)
        with
        | None -> []
        | Some ps -> ps
      in
      List.iteri
        (fun i arg ->
          if List.mem i whole then () else refuse_operand env loc arg)
        args
  | OpLiteral _ | OpInteger _ | OpBool _ | OpDecimal _ -> ()

(* ---------- DISPLAY: subordinate table fields only ---------- *)

let refuse_display_chain env loc name chain_opt =
  if is_exempt env name then ()
  else
    match chain_opt with
    | None -> ()
    | Some chain -> (
        match classify_chain chain with
        | None -> ()
        | Some (occurs_name, count) -> (
            match List.rev chain with
            | item :: _ -> (
                match mark_of_desc item with
                | Some _ -> (* the OCCURS item itself: whole trace *)
                    ()
                | None -> raise_cbl62 loc name (Some (occurs_name, count)))
            | [] -> ()))

let display_chain_bare env name =
  if is_bound env name || List.mem_assoc name env.redefines then None
  else chain_of_bare_no_redefines env name

let refuse_display env fallback op =
  let loc = op_loc env fallback op in
  match op with
  | OpIdentifier id -> refuse_display_chain env loc id (display_chain_bare env id)
  | OpQualified (field, record) -> (
      match
        Field_resolver.resolve_qualified_field env.linkage_records
          env.linkage_params field [ record ]
      with
      | Some result ->
          refuse_display_chain env loc field (linkage_result_chain env field result)
      | None -> (
          match ws_matching_chains env.ws field [ record ] with
          | [] -> refuse_display_chain env loc field (display_chain_bare env field)
          | chains ->
              refuse_display_chain env loc field
                (Some (List.hd (List.rev chains)))))
  | OpQualifiedMulti (field, records) -> (
      match
        Field_resolver.resolve_qualified_field env.linkage_records
          env.linkage_params field records
      with
      | Some result ->
          refuse_display_chain env loc field (linkage_result_chain env field result)
      | None -> (
          match ws_matching_chains env.ws field records with
          | [] -> refuse_display_chain env loc field (display_chain_bare env field)
          | chains ->
              refuse_display_chain env loc field
                (Some (List.hd (List.rev chains)))))
  | _ -> ()

(* ---------- group operands (group MOVE) ---------- *)

let find_group_desc env group_name =
  let rec scan_ws_last entries acc =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription desc ->
            let acc =
              if same_ident desc.name group_name then Some desc else acc
            in
            scan_ws_last desc.subordinates acc
        | ConditionName _ -> acc)
      acc entries
  in
  let rec scan_linkage_first entries =
    match entries with
    | [] -> None
    | entry :: rest -> (
        match entry.node with
        | DataDescription desc when same_ident desc.name group_name -> Some desc
        | DataDescription desc -> (
            let rec scan_subs subs =
              match subs with
              | [] -> scan_linkage_first rest
              | sub :: subs_rest -> (
                  match sub.node with
                  | DataDescription _ -> (
                      match scan_linkage_first [ sub ] with
                      | Some _ as found -> found
                      | None -> scan_subs subs_rest)
                  | ConditionName _ -> scan_subs subs_rest)
            in
            scan_subs desc.subordinates)
        | ConditionName _ -> scan_linkage_first rest)
  in
  match scan_ws_last env.ws None with
  | Some _ as found -> found
  | None ->
      List.find_map
        (fun (_, _, entries) -> scan_linkage_first entries)
        env.linkage_records

let first_table_field_in_group env group_name =
  match find_group_desc env group_name with
  | None -> None
  | Some group ->
      let classify desc nearest =
        match mark_of_desc desc with
        | Some (item, count) -> Some (desc.name, item, count)
        | None -> (
            match nearest with
            | Some (g, n) -> Some (desc.name, g, n)
            | None -> None)
      in
      let nearest_below desc nearest =
        match mark_of_desc desc with
        | Some (item, count) -> Some (item, count)
        | None -> nearest
      in
      let rec first desc nearest =
        let below nearest =
          let nearest' = nearest_below desc nearest in
          List.find_map
            (fun entry ->
              match entry.node with
              | DataDescription sub -> first sub nearest'
              | ConditionName _ -> None)
            desc.subordinates
        in
        match classify desc nearest with
        | Some (name, _, _) when is_exempt env name -> below nearest
        | (Some _ as found) -> found
        | None -> below nearest
      in
      first group None

let refuse_group_operand env loc group_name =
  if is_exempt env group_name || is_bound env group_name then ()
  else
    match first_table_field_in_group env group_name with
    | None -> ()
    | Some (field, occurs_name, count) ->
        raise_cbl62 loc field (Some (occurs_name, count))

let table_field_under_group env group_name leaf_name =
  match find_group_desc env group_name with
  | None -> None
  | Some group ->
      let classify desc nearest =
        match mark_of_desc desc with
        | Some _ as found -> found
        | None -> nearest
      in
      let nearest_below desc nearest =
        match mark_of_desc desc with
        | Some _ as found -> found
        | None -> nearest
      in
      let rec scan entries nearest acc =
        List.fold_left
          (fun acc entry ->
            match entry.node with
            | DataDescription desc ->
                let acc =
                  if same_ident desc.name leaf_name then classify desc nearest
                  else acc
                in
                scan desc.subordinates (nearest_below desc nearest) acc
            | ConditionName _ -> acc)
          acc entries
      in
      scan group.subordinates (mark_of_desc group) None

(* ---------- 88-level condition names ---------- *)

let find_88_parent_chain entries cond_name =
  let rec scan ancestors entries =
    List.find_map
      (fun entry ->
        match entry.node with
        | DataDescription desc ->
            let here =
              List.exists
                (fun sub ->
                  match sub.node with
                  | ConditionName cn -> cn.cn_name = cond_name
                  | DataDescription _ -> false)
                desc.subordinates
            in
            if here then Some (ancestors @ [ desc ])
            else scan (ancestors @ [ desc ]) desc.subordinates
        | ConditionName _ -> None)
      entries
  in
  scan [] entries

let refuse_88 env loc cond_name var_name =
  if var_name <> "" && same_ident cond_name "OMITTED"
     && find_88_parent_chain env.ws cond_name = None then ()
  else if var_name <> "" then refuse_bare env loc var_name
  else
    let chain =
      match find_88_parent_chain env.ws cond_name with
      | Some _ as found -> found
      | None ->
          List.find_map
            (fun (_, _, entries) -> find_88_parent_chain entries cond_name)
            env.linkage_records
    in
    match chain with
    | None -> ()
    | Some chain -> (
        match List.rev chain with
        | last :: _ ->
            if is_exempt env last.name then ()
            else raise_cbl62 loc last.name (classify_chain chain)
        | [] -> ())

(* ---------- conditions and arithmetic ---------- *)

(* LENGTH OF the table itself is a count. A subordinate LINKAGE
   item needs a row before its value has a length. *)
let check_length env loc id =
  if not (is_exempt env id || is_bound env id) then
    match Field_resolver.find_field_hierarchical env.linkage_records
            env.linkage_params id with
    | None -> ()
    | Some result ->
        match Option.map List.rev (linkage_result_chain env id result) with
        | Some (leaf :: parents) when mark_of_desc leaf = None ->
            (match List.find_map mark_of_desc parents with
             | None -> ()
             | Some (name, count) ->
                 let table = match count with
                   | Some n -> Printf.sprintf "table %s (OCCURS %d TIMES)" name n
                   | None -> Printf.sprintf "variable-length table %s (OCCURS DYNAMIC)" name in
                 let rec pic_leaf children =
                   List.find_map (fun child -> match child.node with
                     | DataDescription d when d.picture <> None -> Some d.name
                     | DataDescription d -> pic_leaf d.subordinates
                     | ConditionName _ -> None) children in
                 let group, hint =
                   if List.exists (fun child -> match child.node with
                     | DataDescription _ -> true | ConditionName _ -> false) leaf.subordinates then
                     "a group", (match pic_leaf leaf.subordinates with
                       | Some field -> Printf.sprintf "use a subscripted PIC leaf, e.g. %s(1)" field
                       | None -> "subscript the table to a PIC leaf")
                   else "an", Printf.sprintf "use a subscript, e.g. %s(1)" id in
                 Error.raise (Error.StringRule (loc, "CBL-81",
                   Printf.sprintf "%s is %s element of the %s; %s" id group table hint)))
        | _ -> ()

let rec arith env loc = function
  | AEOperand op -> refuse_operand env loc op
  | AEBinary (l, _, r) ->
      arith env l.loc l.node;
      arith env r.loc r.node
  | AELengthOf id -> check_length env loc id

and cond env loc ~suppress88 = function
  | CondCompare (l, _, r) ->
      arith env l.loc l.node;
      arith env r.loc r.node
  | CondIdentifier (c, v) -> if suppress88 then () else refuse_88 env loc c v
  | CondQualified _ -> ()
  | CondContains _ -> ()
  | CondContainsOp (_, o) -> refuse_operand env (op_loc env loc o) o
  | CondIn (o, _) -> refuse_operand env (op_loc env loc o) o
  | CondNot c -> cond env c.loc ~suppress88 c.node
  | CondAnd (a, b) | CondOr (a, b) ->
      cond env a.loc ~suppress88 a.node;
      cond env b.loc ~suppress88 b.node
  | CondTrue | CondFalse -> ()

let voc env loc ~suppress88 = function
  | ValueCond o -> refuse_operand env (op_loc env loc o) o
  | Condition c -> cond env c.loc ~suppress88 c.node
  | RangeCond (a, b) ->
      refuse_operand env (op_loc env loc a) a;
      refuse_operand env (op_loc env loc b) b

(* ---------- MOVE CORRESPONDING pairing ---------- *)

let corr_find_group_subs (prog : program) name =
  let rec find_subs entries =
    List.find_map
      (fun entry ->
        match entry.node with
        | DataDescription d when same_ident d.name name -> Some d.subordinates
        | DataDescription d -> find_subs d.subordinates
        | ConditionName _ -> None)
      entries
  in
  match find_subs prog.data.node.working_storage with
  | Some _ as found -> found
  | None ->
      List.find_map
        (fun (_, _, entries) -> find_subs entries)
        prog.data.node.linkage_records

let corr_leaf_paths subs =
  let is_data = function
    | { node = DataDescription _; _ } -> true
    | _ -> false
  in
  let rec go prefix entries =
    List.concat_map
      (fun entry ->
        match entry.node with
        | DataDescription desc -> (
            let data_subs = List.filter is_data desc.subordinates in
            match data_subs with
            | [] -> [ (desc.name, prefix) ]
            | _ -> go (prefix @ [ desc.name ]) data_subs)
        | ConditionName _ -> [])
      entries
  in
  go [] subs

let corr_match_pairs src_leaves dst_leaves =
  let same_path p1 p2 =
    List.length p1 = List.length p2 && List.for_all2 same_ident p1 p2
  in
  List.filter_map
    (fun (src_name, src_path) ->
      match
        List.find_opt
          (fun (dest_name, dest_path) ->
            same_ident dest_name src_name && same_path src_path dest_path)
          dst_leaves
      with
      | Some (dest_name, dest_path) ->
          Some ((src_name, src_path), (dest_name, dest_path))
      | None -> None)
    src_leaves

let corresponding_pairs prog src_record dest_record =
  match corr_find_group_subs prog src_record, corr_find_group_subs prog dest_record with
  | Some src, Some dst ->
      corr_match_pairs (corr_leaf_paths src) (corr_leaf_paths dst)
  | _ -> []

let corresponding_writes prog src dst = corresponding_pairs prog src dst <> []

let refuse_corresponding env stmt src_record dest_record =
  let pairs = corresponding_pairs env.prog src_record dest_record in
  List.iter
    (fun ((src_name, _), (dest_name, _)) ->
      if is_exempt env src_name then ()
      else
        match table_field_under_group env src_record src_name with
        | Some mark ->
            raise_cbl62 (id_loc env stmt.loc src_record) src_name (Some mark)
        | None ->
            if is_exempt env dest_name then ()
            else
              match table_field_under_group env dest_record dest_name with
              | Some mark ->
                  raise_cbl62 (write_loc env stmt 0) dest_name (Some mark)
              | None -> ())
    pairs

(* ---------- statement walk ---------- *)

(* A written operand (MOVE/ADD/SUBTRACT destination): element check
   at the recorded write span; subscripted forms check indices. *)
let refuse_dest env stmt dest =
  let loc = write_loc env stmt 0 in
  match dest with
  | OpIdentifier id -> refuse_bare env loc id
  | OpQualified (field, record) -> refuse_qualified env loc field [ record ]
  | OpQualifiedMulti (field, records) -> refuse_qualified env loc field records
  | OpArrayAccess (_, indices) | OpQualifiedArray (_, _, indices) ->
      List.iter (refuse_operand env loc) indices
  | OpFunctionCall _ -> refuse_operand env loc dest
  | OpLiteral _ | OpInteger _ | OpBool _ | OpDecimal _ -> ()

let validate_walk env loc = function
  | ValidateSignature id -> refuse_bare env (id_loc env loc id) id
  | ValidateSignatureThreshold t ->
      List.iter
        (fun id -> refuse_bare env (id_loc env loc id) id)
        t.threshold_signers;
      Option.iter
        (fun ids ->
          List.iter (fun id -> refuse_bare env (id_loc env loc id) id) ids)
        t.threshold_present_flags;
      refuse_operand env loc t.threshold_at_least
  | ValidateTimeAfter id | ValidateTimeBefore id | ValidateRangeEndAfter id ->
      refuse_bare env (id_loc env loc id) id

let rec assert_walk env loc = function
  | AssertWithReason (a, _) -> assert_walk env loc a
  | AssertOutputHasValue (_, id) | AssertOutputAtScriptHash (_, id)
  | AssertOutputHasDatum (_, id) | AssertOutputMatches (_, id)
  | AssertMintedValue id | AssertTxInputAtScriptHash id ->
      refuse_bare env (id_loc env loc id) id
  | AssertOutputDatumConstr (_, _, ops) ->
      List.iter (fun o -> refuse_operand env loc o) ops
  | AssertOutputDatumFrom (_, _datum_id, replacements) ->
      List.iter (fun r -> refuse_operand env loc r.replace_value) replacements
  | AssertContinuingOutput (_, script_hash, clauses) ->
      refuse_bare env (id_loc env loc script_hash) script_hash;
      List.iter
        (function
          | ContinuingCount o -> refuse_operand env loc o
          | ContinuingDatumConstr (_, ops) ->
              List.iter (fun o -> refuse_operand env loc o) ops
          | ContinuingDatumFrom (_datum_id, replacements) ->
              List.iter
                (fun r -> refuse_operand env loc r.replace_value)
                replacements
          | ContinuingValue (a, b, c) ->
              refuse_operand env loc a;
              refuse_operand env loc b;
              refuse_operand env loc c)
        clauses

let rec stmts env ss = List.iter (stmt env) ss

and stmt env st =
  let sloc = st.loc in
  let oloc op = op_loc env sloc op in
  let iloc id = id_loc env sloc id in
  let wloc i = write_loc env st i in
  let opt_stmts = Option.iter (stmts env) in
  match st.node with
  | IfStmt { condition; then_stmts; else_stmts } ->
      cond env condition.loc ~suppress88:false condition.node;
      stmts env then_stmts;
      opt_stmts else_stmts
  | EvaluateStmt { expr; when_clauses; when_other } ->
      refuse_bare env (iloc expr) expr;
      List.iter
        (fun (voc_node, body) ->
          voc env voc_node.loc ~suppress88:true voc_node.node;
          stmts env body)
        when_clauses;
      opt_stmts when_other
  | EvaluateMatchingStmt { scrutinee; arms; when_other } ->
      refuse_bare env (iloc scrutinee) scrutinee;
      List.iter
        (fun arm ->
          let env' =
            {
              env with
              bound = List.map up arm.arm_binds @ env.bound;
            }
          in
          stmts env' arm.arm_stmts)
        arms;
      opt_stmts when_other
  | PerformStmt p -> perform env st p
  | MoveStmt (src, dest) ->
      refuse_operand env src.loc src.node;
      (match src.node with
      | OpIdentifier src_id -> refuse_group_operand env src.loc src_id
      | _ -> ());
      refuse_dest env st dest;
      (match dest with
      | OpIdentifier id -> refuse_group_operand env (wloc 0) id
      | _ -> ())
  | MoveDisclosureStmt _ -> ()
  | MoveCorresponding (g1, g2, _) -> refuse_corresponding env st g1 g2
  | AddStmt { source; dest; on_size_error; not_on_size_error; _ }
  | SubtractStmt { source; dest; on_size_error; not_on_size_error; _ } ->
      refuse_operand env source.loc source.node;
      refuse_dest env st dest;
      opt_stmts on_size_error;
      opt_stmts not_on_size_error
  | ComputeStmt { dest; extra_dests; expr; on_size_error; not_on_size_error; _ } ->
      refuse_bare env (wloc 0) dest;
      List.iteri (fun i extra -> refuse_bare env (wloc (i + 1)) extra) extra_dests;
      arith env expr.loc expr.node;
      opt_stmts on_size_error;
      opt_stmts not_on_size_error
  | InspectStmt { target = _; tallying; for_what } ->
      refuse_bare env (wloc 1) tallying;
      (match for_what with
      | InspectIdentifier id | InspectAnyAsset id | InspectAll id ->
          refuse_bare env (iloc id) id)
  | InspectReplacingStmt { target; search; replacement; _ } ->
      refuse_bare env (wloc 0) target;
      refuse_operand env (oloc search) search;
      refuse_operand env (oloc replacement) replacement
  | ValidateStmt v -> validate_walk env sloc v
  | AssertStmt a -> assert_walk env sloc a
  | RejectStmt _ | RejectTransactionStmt _ | AcceptStmt | ExitCircuitStmt
  | ExitPerformStmt | ExitPerformCycleStmt | ContinueStmt ->
      ()
  | DisplayStmt op -> refuse_display env sloc op
  | StringStmt s ->
      List.iter
        (fun (src, delim) ->
          refuse_operand env (oloc src) src;
          match delim with
          | Some (DelimitedBy d) -> refuse_operand env (oloc d) d
          | Some DelimitedSize | None -> ())
        s.sources;
      refuse_bare env (wloc 0) s.target;
      Option.iter (fun p -> refuse_bare env (wloc 1) p) s.string_pointer
  | UnstringStmt u ->
      refuse_operand env (oloc u.source) u.source;
      List.iter (fun d -> refuse_operand env (oloc d) d) u.delimiters;
      List.iteri (fun i t -> refuse_bare env (wloc i) t) u.targets;
      let n = List.length u.targets in
      Option.iter (fun p -> refuse_bare env (wloc n) p) u.unstring_pointer;
      let n2 = if u.unstring_pointer = None then n else n + 1 in
      Option.iter (fun t -> refuse_bare env (wloc n2) t) u.tallying
  | SetStmt (SetIndex (id, value)) ->
      refuse_bare env (wloc 0) id;
      refuse_operand env (oloc value) value
  | SetStmt (SetCondition (id, _)) -> refuse_88 env (wloc 0) id ""
  | SearchStmt (SearchBasic { varying; at_end; when_clauses; _ }) ->
      let env' =
        match varying with
        | Some v -> { env with bound = up v :: env.bound }
        | None -> env
      in
      List.iter
        (fun (w, body) ->
          cond env' w.loc ~suppress88:false w.node;
          stmts env' body)
        when_clauses;
      stmts env' at_end
  | SearchStmt (SearchAll { at_end; when_clause; _ }) ->
      let w, body = when_clause in
      cond env w.loc ~suppress88:false w.node;
      stmts env body;
      stmts env at_end
  | CallStmt c ->
      Option.iter (fun r -> refuse_bare env (wloc 0) r) c.returning;
      let call_whole =
        match c.call_target with
        | CallLiteral name -> (
            match
              Cabol_validation.Type_checker.function_list_positions name
                (List.length c.using_params)
            with
            | None -> []
            | Some ps -> ps)
        | CallIdentifier _ -> []
      in
      List.iteri
        (fun i op ->
          if List.mem i call_whole then () else refuse_operand env (oloc op) op)
        c.using_params;
      (match c.call_target with
      | CallIdentifier id -> refuse_bare env (iloc id) id
      | CallLiteral _ -> ())
  | GobackStmt ret ->
      Option.iter (fun op -> refuse_operand env (oloc op) op) ret

and perform env st = function
  | PerformParagraph _ | PerformThru _ -> ()
  | PerformVarying { varying; from; by; until; body } ->
      refuse_bare env (write_loc env st 0) varying;
      refuse_operand env from.loc from.node;
      refuse_operand env by.loc by.node;
      cond env until.loc ~suppress88:false until.node;
      stmts env body
  | PerformUntil { until; body } ->
      cond env until.loc ~suppress88:false until.node;
      stmts env body
  | PerformVaryingMap { key_var; value_var; body; _ } ->
      let env' =
        { env with bound = up key_var :: up value_var :: env.bound }
      in
      stmts env' body
  | PerformTimes { count; body } ->
      refuse_operand env count.loc count.node;
      stmts env body
  | PerformTestAfter inner -> perform env st inner

(* ---------- multiply-bound names (single-binding rule) ---------- *)

let first_indexed_by_name_entries ws linkage_records table_name =
  let rec scan entries =
    List.find_map
      (fun entry ->
        match entry.node with
        | DataDescription d when same_ident d.name table_name -> (
            match d.occurs with
            | Some (_, Some idx) -> Some (Some idx)
            | _ -> Some None)
        | DataDescription d -> scan d.subordinates
        | ConditionName _ -> None)
      entries
  in
  match scan ws with
  | Some found -> found
  | None -> (
      match
        List.find_map (fun (_, _, entries) -> scan entries) linkage_records
      with
      | Some found -> found
      | None -> None)

let search_stepped_indices_entries ws linkage_records table_name varying =
  let implicit = table_name ^ "_IDX" in
  let add_uniq acc name =
    if List.exists (fun u -> same_ident u name) acc then acc else acc @ [ name ]
  in
  match first_indexed_by_name_entries ws linkage_records table_name with
  | None -> (
      match varying with Some v -> [ v ] | None -> [ implicit ])
  | Some idx -> (
      let base = match varying with Some v -> [ v ] | None -> [ idx ] in
      let base =
        if List.exists (fun u -> same_ident u idx) base then base
        else base @ [ idx ]
      in
      add_uniq base implicit)

let compute_multiply_bound (prog : program) : string list =
  let counts : (string, int) Hashtbl.t = Hashtbl.create 256 in
  let bump name =
    if name <> "_" then (
      let k = up name in
      Hashtbl.replace counts k
        (1 + Option.value ~default:0 (Hashtbl.find_opt counts k)))
  in
  let rec add_entries entries =
    List.iter
      (fun (e : data_entry node) ->
        match e.node with
        | DataDescription d ->
            bump d.name;
            add_entries d.subordinates
        | ConditionName cn -> bump cn.cn_name)
      entries
  in
  let data = prog.data.node in
  add_entries data.working_storage;
  add_entries data.ledger_storage;
  add_entries data.witness_storage;
  List.iter
    (fun (rname, _, entries) ->
      bump rname;
      add_entries entries)
    data.linkage_records;
  let bump_select = function
    | SelectScript (n, _)
    | SelectKeyHash (n, _)
    | SelectData (n, _)
    | SelectUtxo (n, _)
    | SelectReferenceInput (n, _, _) -> bump n
    | SelectBytes (n, _, _) -> bump n
    | SelectAddress (n, _, _) -> bump n
  in
  let env_node = prog.environment.node in
  List.iter bump_select env_node.reference_inputs;
  List.iter bump_select env_node.reference_scripts;
  List.iter (fun (n, _) -> bump n) prog.script_parameters;
  let proc = prog.procedure.node in
  (match proc.procedure_using with Some n -> bump n | None -> ());
  List.iter
    (fun (ep : entry_point node) -> List.iter bump ep.node.entry_using)
    proc.entry_points;
  let rec walk_stmts stmts = List.iter walk_stmt stmts
  and walk_stmt (st : statement node) =
    match st.node with
    | IfStmt { then_stmts; else_stmts; _ } ->
        walk_stmts then_stmts;
        (match else_stmts with Some s -> walk_stmts s | None -> ())
    | EvaluateStmt { when_clauses; when_other; _ } ->
        List.iter (fun (_, s) -> walk_stmts s) when_clauses;
        (match when_other with Some s -> walk_stmts s | None -> ())
    | EvaluateMatchingStmt { arms; when_other; _ } ->
        List.iter
          (fun arm ->
            List.iter bump arm.arm_binds;
            walk_stmts arm.arm_stmts)
          arms;
        (match when_other with Some s -> walk_stmts s | None -> ())
    | PerformStmt p -> walk_perform p
    | AddStmt { on_size_error; not_on_size_error; _ }
    | SubtractStmt { on_size_error; not_on_size_error; _ }
    | ComputeStmt { on_size_error; not_on_size_error; _ } ->
        (match on_size_error with Some s -> walk_stmts s | None -> ());
        (match not_on_size_error with Some s -> walk_stmts s | None -> ())
    | SearchStmt (SearchBasic { varying; table_name; at_end; when_clauses }) ->
        List.iter bump
          (search_stepped_indices_entries data.working_storage
             data.linkage_records table_name varying);
        walk_stmts at_end;
        List.iter (fun (_, s) -> walk_stmts s) when_clauses
    | SearchStmt (SearchAll { table_name; at_end; when_clause }) ->
        List.iter bump
          (search_stepped_indices_entries data.working_storage
             data.linkage_records table_name None);
        walk_stmts at_end;
        walk_stmts (snd when_clause)
    | _ -> ()
  and walk_perform = function
    | PerformParagraph _ | PerformThru _ -> ()
    | PerformVarying { body; _ } -> walk_stmts body
    | PerformUntil { body; _ } -> walk_stmts body
    | PerformVaryingMap { key_var; value_var; body; _ } ->
        bump key_var;
        bump value_var;
        walk_stmts body
    | PerformTimes { body; _ } -> walk_stmts body
    | PerformTestAfter inner -> walk_perform inner
  in
  List.iter
    (fun (para : paragraph node) -> List.iter walk_stmts para.node.sentences)
    proc.paragraphs;
  List.iter
    (fun (ep : entry_point node) -> List.iter walk_stmts ep.node.entry_sentences)
    proc.entry_points;
  Hashtbl.fold (fun k n acc -> if n >= 2 then k :: acc else acc) counts []

(* ---------- entry point ---------- *)

let validate (prog : program) =
  if prog.environment.node.compiler_target <> CardanoUplcV3 then ()
  else
    let linkage_records = prog.data.node.linkage_records in
    let env =
      {
        prog;
        ws = prog.data.node.working_storage;
        linkage_records;
        linkage_params = List.map (fun (n, _, _) -> n) linkage_records;
        exempt = compute_multiply_bound prog;
        bound = [];
        redefines =
          Redefines_utils.build_full_redefines_map prog.data.node.working_storage;
      }
    in
    let proc = prog.procedure.node in
    List.iter
      (fun (p : paragraph node) -> List.iter (stmts env) p.node.sentences)
      proc.paragraphs;
    List.iter
      (fun (ep : entry_point node) -> List.iter (stmts env) ep.node.entry_sentences)
      proc.entry_points
