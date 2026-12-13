(** Check CABOL references and LINKAGE writes before constructing IR.
    A MATCH arm, map iteration or SEARCH index shadows a declaration
    only inside the corresponding body. *)

open Cabol_common.Ast
open Transform_context
module Error = Transform_error

let same_ident = Source_cbl77.same_ident
let up s = String.uppercase_ascii s

type env = {
  decls : cbl77_decl list;
  prog : program;
  shadow : string list; (* case-folded SELECT/USING/index names *)
  locals : string list; (* exact lexical binder spellings *)
  linkage_records : (string * loc * data_entry node list) list;
  linkage_params : string list;
  redefines : (string * (string * Redefines_types.redefines_info)) list;
  stmt_loc : loc;
  paras : (string * loc) list;
  indexed : (string * loc) list;
  checked_paras : (string, unit) Hashtbl.t;
  direct_calls : bool;
}

let select_name = function
  | SelectScript (n, _) | SelectKeyHash (n, _) | SelectData (n, _)
  | SelectUtxo (n, _) | SelectReferenceInput (n, _, _) | SelectBytes (n, _, _)
  | SelectAddress (n, _, _) ->
      n

let indexed_by_names entries =
  let rec walk acc entries =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription d ->
            let acc =
              match d.occurs with
              | Some (_, Some idx) -> idx :: acc
              | _ -> acc
            in
            walk acc d.subordinates
        | ConditionName _ -> acc)
      acc entries
  in
  walk [] entries

let make_env decls prog =
  let selects =
    List.map select_name
      (prog.environment.node.reference_inputs
      @ prog.environment.node.reference_scripts)
  in
  let script_params = List.map fst prog.script_parameters in
  let proc = prog.procedure.node in
  let using =
    (match proc.procedure_using with Some n -> [ n ] | None -> [])
    @ List.concat_map (fun (ep : entry_point node) -> ep.node.entry_using)
        proc.entry_points
  in
  let indexed =
    indexed_by_names prog.data.node.working_storage
    @ List.concat_map (fun (_, _, e) -> indexed_by_names e)
        prog.data.node.linkage_records
  in
  let shadow = List.map up (selects @ script_params @ using @ indexed) in
  let indexed_decls =
    let rec walk acc entries =
      List.fold_left
        (fun acc (entry : data_entry node) ->
          match entry.node with
          | DataDescription d ->
              let acc =
                match d.occurs with
                | Some (_, Some idx) ->
                    let l =
                      match
                        Transform_utils.occ_loc_of prog.occ_identities idx
                      with
                      | Some l -> l
                      | None -> entry.loc
                    in
                    (idx, l) :: acc
                | _ -> acc
              in
              walk acc d.subordinates
          | ConditionName _ -> acc)
        acc entries
    in
    walk []
      (prog.data.node.working_storage
      @ List.concat_map (fun (_, _, e) -> e) prog.data.node.linkage_records)
  in
  {
    decls;
    prog;
    shadow; locals = [];
    linkage_records = prog.data.node.linkage_records;
    linkage_params =
      List.map (fun (n, _, _) -> n) prog.data.node.linkage_records;
    redefines =
      Redefines_utils.build_full_redefines_map prog.data.node.working_storage
      @ List.concat_map (fun (_, _, entries) ->
          Redefines_utils.build_full_redefines_map entries)
          prog.data.node.linkage_records;
    stmt_loc = prog.identification.loc;
    paras =
      List.map (fun (p : paragraph node) -> (p.node.name, p.loc))
        prog.procedure.node.paragraphs;
    indexed = indexed_decls;
    checked_paras = Hashtbl.create 16;
    direct_calls = false;
  }

let bind env names = { env with locals = names @ env.locals }

let rec indexed_table name entries =
  List.exists (fun entry -> match entry.node with
    | ConditionName _ -> false
    | DataDescription d ->
        (same_ident d.name name && match d.occurs with Some (_, Some _) -> true | _ -> false)
        || indexed_table name d.subordinates) entries
let is_shadow env name = List.mem name env.locals || List.mem (up name) env.shadow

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

let ref_loc env fallback name =
  match Transform_utils.occ_loc_of env.prog.occ_identities name with
  | Some l -> l
  | None ->
      let cands =
        List.filter_map
          (fun (s, _, l) -> if String.equal s name then Some l else None)
          env.prog.occ_identities
      in
      (match
         List.find_opt
           (fun l -> l.line_start = fallback.line_start)
           cands
       with
      | Some l -> l
      | None -> (
          match cands with [] -> fallback | l :: _ -> l))

let para_check env fallback name =
  if List.exists (fun (n, _) -> String.equal n name) env.paras then ()
  else
    match List.filter (fun (n, _) -> same_ident n name) env.paras with
    | (n, ploc) :: _ ->
        let loc = ref_loc env fallback name in
        Source_cbl77.refuse_case_mismatch loc name n
          (Source_cbl77.cbl84_decl_at loc.filename ploc)
    | [] -> ()

let index_check env loc name =
  if List.exists (fun (n, _) -> String.equal n name) env.indexed then ()
  else
    match List.filter (fun (n, _) -> same_ident n name) env.indexed with
    | [ (n, nloc) ] ->
        Source_cbl77.refuse_case_mismatch loc name n
          (Source_cbl77.cbl84_decl_at loc.filename nloc)
    | _ -> ()

(** Case-variant spellings of SELECT names, SCRIPT-PARAMETERS,
    PROCEDURE/entry USING names and INDEXED BY indexes denote no
    binding (those resolutions are exact), even though the shadow
    set folds case for data-declaration ambiguity. Refuse CBL-84
    naming the declared spelling at its declaration site. *)
let shadow_case_candidates env name =
  let selects =
    List.map
      (fun n -> (n, env.prog.environment.loc))
      (List.map select_name
         (env.prog.environment.node.reference_inputs
         @ env.prog.environment.node.reference_scripts))
  in
  let params = env.prog.script_parameters in
  let proc = env.prog.procedure.node in
  let using_names =
    (match proc.procedure_using with Some n -> [ n ] | None -> [])
    @ List.concat_map (fun (ep : entry_point node) -> ep.node.entry_using)
        proc.entry_points
  in
  let using =
    List.map
      (fun n ->
        let dloc =
          match
            List.find_opt
              (fun (d : cbl77_decl) -> d.c77_spelling = n)
              env.decls
          with
          | Some d -> d.c77_loc
          | None -> env.prog.procedure.loc
        in
        (n, dloc))
      using_names
  in
  let indexed = env.indexed in
  let ci =
    List.filter (fun (n, _) -> same_ident n name) (selects @ params @ using @ indexed)
  in
  let rec dedupe acc = function
    | [] -> List.rev acc
    | (n, l) :: rest ->
        if List.exists (fun (n2, l2) -> n2 = n && l2 = l) acc then dedupe acc rest
        else dedupe ((n, l) :: acc) rest
  in
  dedupe [] ci

let shadow_case_check env loc name =
  if List.mem name env.locals then ()
  else
    match shadow_case_candidates env name with
    | [ (spelling, sloc) ] when spelling <> name ->
        if
          not
            (List.exists
               (fun (d : cbl77_decl) ->
                 (not d.c77_cond) && d.c77_spelling = name)
               env.decls)
        then
          Source_cbl77.refuse_case_mismatch_at loc name
            { c77_spelling = spelling;
              c77_ws = false;
              c77_path = [];
              c77_parent = None;
              c77_cond = false;
              c77_loc = sloc;
              c77_alias = false;
              c77_group_leaf = false }
    | _ -> ()

let bare env loc name =
  shadow_case_check env loc name;
  if is_shadow env name then ()
  else (
    let cands = Source_cbl77.cbl77_data_named env.decls name in
    (match cands with
    | [ d ]
      when d.c77_alias && String.equal d.c77_spelling name ->
        (match List.assoc_opt name env.redefines with
        | Some (_, info) ->
            let bcands =
              Source_cbl77.cbl77_data_named env.decls info.base_field
            in
            if List.length bcands > 1 then
              Source_cbl77.refuse_ambiguous_at env.stmt_loc info.base_field
                bcands
        | None -> ())
    | _ -> ());
    Source_cbl77.refuse_ambiguous_at loc name cands)

let varying_intro env loc name =
  match Source_cbl77.cbl77_data_named env.decls name with
  | [ d ] when d.c77_spelling <> name ->
      Source_cbl77.refuse_case_mismatch_at loc name d
  | _ :: _ :: _ as cands ->
      Source_cbl77.refuse_ambiguous_at loc name cands
  | _ -> ()

let qualified env loc field records_ref =
  let records = records_ref in
    let spelling = field ^ " OF " ^ String.concat " OF " records in
    let qual = Source_cbl77.cbl77_qualified_multi env.decls field records in
    if List.length qual > 1 then
      Source_cbl77.refuse_ambiguous_at ~all:(Source_cbl77.cbl77_data_named env.decls field)
        loc spelling qual
    else if List.length qual = 1 then (
      let d = List.hd qual in
      let tok_span tok =
        match Transform_utils.occ_loc_of env.prog.occ_identities tok with
        | Some l -> l
        | None -> loc
      in
      if field <> d.c77_spelling then
        Source_cbl77.refuse_case_mismatch_at (tok_span field) field d
      else
        let rec first_inexact k = function
          | [] -> None
          | r :: rest ->
              if List.exists (fun a -> a = r) d.c77_path then first_inexact (k + 1) rest
              else Some k
        in
        match first_inexact 0 records with
        | None -> ()
        | Some k -> (
            match Source_cbl77.cbl84_consumed_indices d.c77_path records with
            | None -> ()
            | Some consumed -> (
                match (List.nth_opt records k, List.nth_opt consumed k) with
                | Some r, Some idx ->
                    Source_cbl77.refuse_case_mismatch_at (tok_span r) r
                      (Source_cbl77.cbl84_ancestor_decl env.decls d idx)
                | _ -> ())))
    else if
      Field_resolver.resolve_qualified_field env.linkage_records
        env.linkage_params field records
      <> None
    then ()
    else bare env loc field

let cond_check env loc cond var =
  let exact =
    if var = "" then Source_cbl77.cbl77_cond_named env.decls cond
    else Source_cbl77.cbl77_cond_qualified env.decls cond var
  in
  let spelling = if var = "" then cond else cond ^ " OF " ^ var in
  Source_cbl77.refuse_ambiguous_at loc spelling exact;
  if exact = [] && not (var <> "" && same_ident cond "OMITTED") then
    let ci =
      List.filter
        (fun (d : cbl77_decl) ->
          d.c77_cond && same_ident d.c77_spelling cond
          && (var = ""
              || (match d.c77_parent with
                  | Some p -> same_ident p var
                  | None -> false)))
        env.decls
    in
    match ci with
    | d :: _ -> Source_cbl77.refuse_case_mismatch_at loc spelling d
    | [] -> ()

let rec operand env loc op =
  match op with
  | OpIdentifier id -> bare env loc id
  | OpQualified (field, record) -> qualified env loc field [ record ]
  | OpQualifiedMulti (field, records) -> qualified env loc field records
  | OpArrayAccess (arr, idxs) ->
      bare env loc arr;
      List.iter (operand env loc) idxs
  | OpQualifiedArray (field, record, idxs) ->
      let ws_cands =
        List.filter
          (fun (d : cbl77_decl) -> d.c77_ws)
          (Source_cbl77.cbl77_data_named env.decls field)
      in
      if List.length ws_cands > 1 && not (is_shadow env field) then
        Source_cbl77.refuse_ambiguous_at loc field ws_cands;
      qualified env loc field [ record ];
      List.iter (operand env loc) idxs
  | OpFunctionCall (_, args) ->
      List.iter (fun a -> operand env (op_loc env loc a) a) args
  | OpLiteral _ | OpInteger _ | OpBool _ | OpDecimal _ -> ()

let rec arith env loc = function
  | AEOperand op -> operand env (op_loc env loc op) op
  | AEBinary (l, _, r) ->
      arith env l.loc l.node;
      arith env r.loc r.node
  | AELengthOf id -> bare env (id_loc env loc id) id

let rec cond env loc = function
  | CondCompare (l, _, r) ->
      arith env l.loc l.node;
      arith env r.loc r.node
  | CondIdentifier (c, v) -> cond_check env loc c v
  | CondQualified (_, _, r) -> bare env (id_loc env loc r) r
  | CondContains (a, b) ->
      bare env (id_loc env loc a) a;
      bare env (id_loc env loc b) b
  | CondContainsOp (a, o) ->
      bare env (id_loc env loc a) a;
      operand env (op_loc env loc o) o
  | CondIn (o, a) ->
      operand env (op_loc env loc o) o;
      bare env (id_loc env loc a) a
  | CondNot c -> cond env c.loc c.node
  | CondAnd (a, b) | CondOr (a, b) ->
      cond env a.loc a.node;
      cond env b.loc b.node
  | CondTrue | CondFalse -> ()

let voc env loc = function
  | ValueCond o -> operand env (op_loc env loc o) o
  | Condition c -> cond env c.loc c.node
  | RangeCond (a, b) ->
      operand env (op_loc env loc a) a;
      operand env (op_loc env loc b) b

let replace_field env loc source field =
  if is_shadow env field then ()
  else
    let cands = Source_cbl77.cbl77_scoped_replace_cands env.decls source field in
    Source_cbl77.refuse_ambiguous_at
      ~all:(Source_cbl77.cbl77_data_named env.decls field)
      loc field cands

let validate_walk env loc = function
  | ValidateSignature id -> bare env (id_loc env loc id) id
  | ValidateSignatureThreshold t ->
      List.iter (fun id -> bare env (id_loc env loc id) id) t.threshold_signers;
      Option.iter
        (fun ids -> List.iter (fun id -> bare env (id_loc env loc id) id) ids)
        t.threshold_present_flags;
      operand env (op_loc env loc t.threshold_at_least) t.threshold_at_least
  | ValidateTimeAfter id | ValidateTimeBefore id | ValidateRangeEndAfter id ->
      bare env (id_loc env loc id) id

let rec assert_walk env loc = function
  | AssertWithReason (a, _) -> assert_walk env loc a
  | AssertOutputHasValue (_, id) | AssertOutputAtScriptHash (_, id)
  | AssertOutputHasDatum (_, id) | AssertOutputMatches (_, id)
  | AssertMintedValue id | AssertTxInputAtScriptHash id ->
      bare env (id_loc env loc id) id
  | AssertOutputDatumConstr (_, _, ops) ->
      List.iter (fun o -> operand env (op_loc env loc o) o) ops
  | AssertOutputDatumFrom (_, datum_id, replacements) ->
      bare env (id_loc env loc datum_id) datum_id;
      List.iter
        (fun r ->
          replace_field env (id_loc env loc r.replace_field) datum_id
            r.replace_field;
          operand env (op_loc env loc r.replace_value) r.replace_value)
        replacements
  | AssertContinuingOutput (_, script_hash, clauses) ->
      bare env (id_loc env loc script_hash) script_hash;
      List.iter
        (function
          | ContinuingCount o -> operand env (op_loc env loc o) o
          | ContinuingDatumConstr (_, ops) ->
              List.iter (fun o -> operand env (op_loc env loc o) o) ops
          | ContinuingDatumFrom (datum_id, replacements) ->
              bare env (id_loc env loc datum_id) datum_id;
              List.iter
                (fun r ->
                  replace_field env (id_loc env loc r.replace_field) datum_id
                    r.replace_field;
                  operand env (op_loc env loc r.replace_value) r.replace_value)
                replacements
          | ContinuingValue (a, b, c) ->
              operand env (op_loc env loc a) a;
              operand env (op_loc env loc b) b;
              operand env (op_loc env loc c) c)
        clauses

let rec stmts env ss = List.iter (stmt env) ss

and stmt env st =
  let env = { env with stmt_loc = st.loc } in
  let sloc = st.loc in
  let oloc op = op_loc env sloc op in
  let iloc id = id_loc env sloc id in
  let wloc i = write_loc env st i in
  let opt_stmts = Option.iter (stmts env) in
  match st.node with
  | IfStmt { condition; then_stmts; else_stmts } ->
      cond env condition.loc condition.node;
      stmts env then_stmts;
      opt_stmts else_stmts
  | EvaluateStmt { expr; when_clauses; when_other } ->
      bare env (iloc expr) expr;
      List.iter (fun (voc_node, body) -> voc env voc_node.loc voc_node.node; stmts env body) when_clauses;
      opt_stmts when_other
  | EvaluateMatchingStmt { scrutinee; arms; when_other } ->
      bare env (iloc scrutinee) scrutinee;
      List.iter (fun arm -> stmts (bind env arm.arm_binds) arm.arm_stmts) arms;
      opt_stmts when_other
  | PerformStmt p -> perform env st p
  | MoveStmt (src, dest) ->
      operand env (oloc src.node) src.node;
      operand env (oloc dest) dest
  | MoveDisclosureStmt _ -> ()
  | MoveCorresponding (g1, g2, _) ->
      bare env (iloc g1) g1;
      bare env (iloc g2) g2
  | AddStmt { source; dest; on_size_error; not_on_size_error; _ }
  | SubtractStmt { source; dest; on_size_error; not_on_size_error; _ } ->
      operand env (oloc source.node) source.node;
      operand env (oloc dest) dest;
      opt_stmts on_size_error;
      opt_stmts not_on_size_error
  | ComputeStmt { dest; extra_dests; expr; on_size_error; not_on_size_error; _ } ->
      bare env (wloc 0) dest;
      List.iteri (fun i extra -> bare env (wloc (i + 1)) extra) extra_dests;
      arith env expr.loc expr.node;
      opt_stmts on_size_error;
      opt_stmts not_on_size_error
  | InspectStmt { target; tallying; for_what } ->
      bare env (iloc target) target;
      bare env (wloc 1) tallying;
      (match for_what with
      | InspectIdentifier id | InspectAnyAsset id | InspectAll id ->
          bare env (iloc id) id)
  | InspectReplacingStmt { target; search; replacement; _ } ->
      bare env (wloc 0) target;
      operand env (oloc search) search;
      operand env (oloc replacement) replacement
  | ValidateStmt v -> validate_walk env sloc v
  | AssertStmt a -> assert_walk env sloc a
  | RejectStmt _ | RejectTransactionStmt _ | AcceptStmt | ExitCircuitStmt
  | ExitPerformStmt | ExitPerformCycleStmt | ContinueStmt ->
      ()
  | DisplayStmt op -> operand env (oloc op) op
  | StringStmt s ->
      List.iter
        (fun (src, delim) ->
          operand env (oloc src) src;
          match delim with
          | Some (DelimitedBy d) -> operand env (oloc d) d
          | Some DelimitedSize | None -> ())
        s.sources;
      bare env (wloc 0) s.target;
      Option.iter (fun p -> bare env (wloc 1) p) s.string_pointer
  | UnstringStmt u ->
      operand env (oloc u.source) u.source;
      List.iter (fun d -> operand env (oloc d) d) u.delimiters;
      List.iteri (fun i t -> bare env (wloc i) t) u.targets;
      let n = List.length u.targets in
      Option.iter (fun p -> bare env (wloc n) p) u.unstring_pointer;
      let n2 = if u.unstring_pointer = None then n else n + 1 in
      Option.iter (fun t -> bare env (wloc n2) t) u.tallying
  | SetStmt (SetIndex (id, value)) ->
      index_check env (wloc 0) id;
      bare env (wloc 0) id;
      operand env (oloc value) value
  | SetStmt (SetCondition (id, _)) -> cond_check env (wloc 0) id ""
  | SearchStmt (SearchBasic { table_name; varying; at_end; when_clauses }) ->
      bare env (iloc table_name) table_name;
      let env = bind env (Option.to_list varying) in
      List.iter (fun (w, body) -> cond env w.loc w.node; stmts env body) when_clauses;
      stmts env at_end
  | SearchStmt (SearchAll { table_name; at_end; when_clause }) ->
      bare env (iloc table_name) table_name;
      let w, body = when_clause in
      cond env w.loc w.node;
      stmts env body;
      stmts env at_end
  | CallStmt c ->
      (match c.call_target with
      | CallLiteral _ -> ()
      | CallIdentifier id ->
          let loc = iloc id in
          if List.mem id env.locals then ()
          else if Source_cbl77.cbl77_data_named env.decls id <> [] then
            bare env loc id
          else if shadow_case_candidates env id <> [] then
            shadow_case_check env loc id
          else
            Error.raise
              (Error.Located
                 ( Some loc,
                   "Invalid CALL usage: Unknown function: " ^ id )));
      List.iter (fun op -> operand env (oloc op) op) c.using_params;
      Option.iter (fun r -> bare env (wloc 0) r) c.returning
  | GobackStmt ret -> Option.iter (operand env (oloc (Option.value ~default:(OpLiteral "") ret))) ret

and perform env st = function
  | PerformParagraph name ->
      para_check env st.loc name;
      if env.direct_calls then List.iter (fun (p : paragraph node) ->
        if p.node.name = name then check_paragraph env p)
        env.prog.procedure.node.paragraphs
  | PerformThru { from_para; to_para } ->
      para_check env st.loc from_para;
      para_check env st.loc to_para;
      let rec walk active = function
        | [] -> ()
        | (p : paragraph node) :: rest ->
            let active = active || p.node.name = from_para in
            if active then check_paragraph env p;
            if not (active && p.node.name = to_para) then walk active rest
      in
      if env.direct_calls then walk false env.prog.procedure.node.paragraphs
  | PerformVarying { varying; from; by; until; body } ->
      varying_intro env (write_loc env st 0) varying;
      operand env (op_loc env st.loc from.node) from.node;
      operand env (op_loc env st.loc by.node) by.node;
      cond env until.loc until.node;
      stmts env body
  | PerformUntil { until; body } ->
      cond env until.loc until.node;
      stmts env body
  | PerformVaryingMap { map_name; body; key_var; value_var } ->
      bare env (id_loc env st.loc map_name) map_name;
      stmts (bind env [key_var; value_var]) body
  | PerformTimes { count; body } ->
      operand env (op_loc env st.loc count.node) count.node;
      stmts env body
  | PerformTestAfter inner -> perform env st inner

(* Check declarations in first-use order. A callee's VARYING
   introduction can precede a read earlier in the source file. Check
   unreachable paragraphs too, once the entry walk has completed. *)
and check_paragraph env (p : paragraph node) =
  if not (Hashtbl.mem env.checked_paras p.node.name) then (
    Hashtbl.add env.checked_paras p.node.name ();
    let entry = match env.prog.procedure.node.paragraphs with
      | first :: _ -> first.node.name = p.node.name
      | [] -> false
    in
    let check (s : statement node) =
      let direct_calls = entry && match s.node with
        | PerformStmt (PerformParagraph _ | PerformThru _) -> true
        | _ -> false
      in
      stmt { env with locals = []; direct_calls } s
    in
    List.iter (List.iter check) p.node.sentences)

let check_program ~decls prog =
  let env = make_env decls prog in
  let proc = prog.procedure.node in
  List.iter (check_paragraph env) proc.paragraphs;
  List.iter
    (fun (ep : entry_point node) -> List.iter (stmts env) ep.node.entry_sentences)
    proc.entry_points

(** CBL-57: procedure writes to LINKAGE storage (read-only transaction
    input, Cardano target). WS-first classification, REDEFINES-following,
    mirroring the legacy [classify_write_target]. *)

let ws_exists env name =
  List.exists
    (fun (d : cbl77_decl) ->
      d.c77_ws && (not d.c77_cond) && same_ident d.c77_spelling name)
    env.decls

let linkage_exists env name =
  Field_resolver.find_field_hierarchical env.linkage_records
    env.linkage_params name
  <> None
  || Field_resolver.linkage_name_exists env.linkage_records
       env.linkage_params name

let linkage_refusal_message ~written ~linkage =
  if same_ident written linkage then
    Printf.sprintf
      "%s is a LINKAGE item (read-only transaction input); MOVE it into \
       a WORKING-STORAGE item and write that."
      written
  else
    Printf.sprintf
      "%s redefines LINKAGE item %s (read-only transaction input); MOVE \
       it into a WORKING-STORAGE item and write that."
      written linkage

let refuse_write loc written linkage =
  Error.raise
    (Error.LinkageWrite
       (loc, linkage_refusal_message ~written ~linkage))

let bare_write env loc name =
  if is_shadow env name then ()
  else
    let rec follow seen name =
      match List.assoc_opt name env.redefines with
      | Some (_, info) ->
          let base = info.Redefines_types.base_field in
          let upper = up base in
          if List.mem upper seen then None else follow (upper :: seen) base
      | None -> Some name
    in
    match follow [] name with
    | None -> ()
    | Some base ->
        if ws_exists env base then ()
        else if linkage_exists env base then refuse_write loc name base

let qualified_write env loc field records =
  match
      Field_resolver.resolve_qualified_field env.linkage_records
        env.linkage_params field records
    with
    | Some _ ->
        let spelling = field ^ " OF " ^ String.concat " OF " records in
        refuse_write loc spelling spelling
    | None -> ()

let operand_write env loc = function
  | OpIdentifier id -> bare_write env loc id
  | OpArrayAccess (arr, _) -> bare_write env loc arr
  | OpQualified (field, record) -> qualified_write env loc field [ record ]
  | OpQualifiedMulti (field, records) -> qualified_write env loc field records
  | OpQualifiedArray (field, record, _) ->
      qualified_write env loc field [ record ]
  | _ -> ()

(* PERFORM lowers its exit continuation first. Visit it first here
   as well to preserve which operand is diagnosed on multiple writes. *)
let rec wstms env = function
  | [] -> ()
  | ({node = PerformStmt _; _} as st) :: rest ->
      wstms env rest; wstmt env st
  | st :: rest -> wstmt env st; wstms env rest

and wstmt env st =
  let wloc i = write_loc env st i in
  let opt_stmts = Option.iter (wstms env) in
  match st.node with
  | IfStmt { then_stmts; else_stmts; _ } ->
      wstms env then_stmts;
      opt_stmts else_stmts
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.iter (fun (_, s) -> wstms env s) when_clauses;
      opt_stmts when_other
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      (* The parser records one write span per non-wildcard binder
         across all arms. Check the installation before it shadows
         any existing name in the body. *)
      List.concat_map (fun arm -> arm.arm_binds) arms
      |> List.filter (fun name -> name <> "_")
      |> List.iteri (fun i name -> bare_write env (wloc i) name);
      List.iter (fun arm -> wstms (bind env arm.arm_binds) arm.arm_stmts) arms;
      opt_stmts when_other
  | PerformStmt p -> wperform env st p
  | MoveStmt (_, dest) -> operand_write env (wloc 0) dest
  | MoveDisclosureStmt _ -> ()
  | MoveCorresponding (src, dst, _) ->
      if Source_tables.corresponding_writes env.prog src dst then
        bare_write env (wloc 0) dst
  | AddStmt { dest; on_size_error; not_on_size_error; _ }
  | SubtractStmt { dest; on_size_error; not_on_size_error; _ } ->
      operand_write env (wloc 0) dest;
      opt_stmts on_size_error;
      opt_stmts not_on_size_error
  | ComputeStmt { dest; extra_dests; on_size_error; not_on_size_error; _ } ->
      bare_write env (wloc 0) dest;
      List.iteri (fun i d -> bare_write env (wloc (i + 1)) d) extra_dests;
      opt_stmts on_size_error;
      opt_stmts not_on_size_error
  | InspectStmt { tallying; _ } -> bare_write env (wloc 1) tallying
  | InspectReplacingStmt { target; _ } -> bare_write env (wloc 0) target
  | StringStmt s ->
      bare_write env (wloc 0) s.target;
      Option.iter (fun p -> bare_write env (wloc 1) p) s.string_pointer
  | UnstringStmt u ->
      List.iteri (fun i t -> bare_write env (wloc i) t) u.targets;
      let n = List.length u.targets in
      Option.iter (fun p -> bare_write env (wloc n) p) u.unstring_pointer;
      let n2 = if u.unstring_pointer = None then n else n + 1 in
      Option.iter (fun t -> bare_write env (wloc n2) t) u.tallying
  | SetStmt (SetIndex (id, _)) -> bare_write env (wloc 0) id
  | SetStmt (SetCondition (id, _)) -> (
      match Source_cbl77.cbl77_cond_named env.decls id with
      | d :: _ -> (
          match d.c77_parent with
          | Some parent when not (ws_exists env parent) ->
              if linkage_exists env parent then
                Error.raise
                  (Error.LinkageWrite
                     ( wloc 0,
                       Printf.sprintf
                         "%s sets LINKAGE item %s (read-only transaction \
                          input); MOVE it into a WORKING-STORAGE item and \
                          write that."
                         id parent ))
          | _ -> ())
      | [] -> ())
  | SearchStmt (SearchBasic { varying; at_end; when_clauses; table_name }) ->
      if indexed_table table_name env.prog.data.node.working_storage then
        Option.iter (fun v -> bare_write env (wloc 0) v) varying;
      let env = bind env (Option.to_list varying) in
      wstms env at_end;
      List.iter (fun (_, s) -> wstms env s) when_clauses
  | SearchStmt (SearchAll { at_end; when_clause = (_, s); _ }) ->
      wstms env at_end;
      wstms env s
  | CallStmt c -> Option.iter (fun r -> bare_write env (wloc 0) r) c.returning
  | ValidateStmt _ | AssertStmt _ | RejectStmt _ | RejectTransactionStmt _
  | GobackStmt _ | DisplayStmt _ | AcceptStmt | ExitCircuitStmt
  | ExitPerformStmt | ExitPerformCycleStmt | ContinueStmt ->
      ()

and wperform env st = function
  | PerformVarying { varying; body; _ } ->
      bare_write env (write_loc env st 0) varying;
      wstms env body
  | PerformUntil { body; _ } | PerformTimes { body; _ } -> wstms env body
  | PerformVaryingMap { body; key_var; value_var; _ } ->
      wstms (bind env [key_var; value_var]) body
  | PerformTestAfter inner -> wperform env st inner
  | PerformParagraph _ | PerformThru _ -> ()

let check_linkage_writes ~decls prog =
  let env = make_env decls prog in
  let proc = prog.procedure.node in
  List.iter
    (fun (p : paragraph node) -> wstms env (List.concat p.node.sentences))
    proc.paragraphs;
  List.iter
    (fun (ep : entry_point node) -> wstms env (List.concat ep.node.entry_sentences))
    proc.entry_points
