(** Field position analysis for CABOL programs *)

open Cabol_common.Ast
open Cps_ast

(** Field path representing hierarchical structure *)
type field_path = string list

(** Field entry with full path and position *)
type field_entry = {
  path: field_path;        (* Full path from root, e.g., ["TX-INFO"; "TX-VALID-RANGE"; "VALID-FROM"] *)
  name: string;            (* Just the field name, e.g., "VALID-FROM" *)
  position: int;           (* Position within parent structure *)
  level: int;              (* COBOL level number *)
}

type field_info = {
  (* Map from record name to its hierarchical field structure *)
  linkage_fields : (string * field_entry list) list;
  (* Parameter names in order *)
  linkage_param_names : string list;
  (* Encoding for each variable — determines field access pattern in codegen *)
  var_encodings : (string * Cps_ast.value_encoding) list;
}
(** Field information for code generation *)

let empty_field_info =
  {
    linkage_fields = [];
    linkage_param_names = [];
    var_encodings = [];
  }

(** Get numeric level from level type *)
let level_to_int = function
  | Level01 -> 1
  | Level05 -> 5
  | Level10 -> 10
  | Level15 -> 15
  | Level20 -> 20
  | Level25 -> 25
  | Level77 -> 77
  | Level88 -> 88

(** Collect field declarations from DATA sections preserving hierarchy *)
let collect_field_info (program : Cabol_common.Ast.program) : field_info =
  let process_data_entries entries =
    let rec collect_fields parent_path position acc entries =
      match entries with
      | [] -> List.rev acc
      | entry :: rest -> (
          match entry.node with
          | DataDescription desc ->
              let current_level = level_to_int desc.level in
              if current_level = 88 then
                (* Skip condition names *)
                collect_fields parent_path position acc rest
              else
                (* Process this field *)
                let current_path = parent_path @ [desc.name] in
                (* A field is a "group item" only if it has non-88 subordinates
                   (actual data children). Fields with only level 88 condition
                   names are leaf fields — the condition names are just aliases
                   for specific values, not real data children. *)
                let has_data_children =
                  List.exists (fun e ->
                    match e.node with
                    | DataDescription d -> level_to_int d.level <> 88
                    | ConditionName _ -> false)
                    desc.subordinates
                in
                let nested_fields =
                  if has_data_children then
                    collect_fields current_path 0 [] desc.subordinates
                  else
                    []
                in
                let group_entry = {
                  path = current_path;
                  name = desc.name;
                  position = (match desc.field_index with
                              | Some idx -> idx
                              | None -> position);
                  level = current_level;
                } in
                let all_fields =
                  if has_data_children then
                    (* Include both the group item itself (needed for OCCURS
                       arrays accessed as a whole, e.g. via CONTAINS) and
                       its children (for individual field access). *)
                    group_entry :: acc @ nested_fields
                  else
                    group_entry :: acc
                in
                collect_fields parent_path (position + 1) all_fields rest
          | ConditionName _ ->
              (* Skip condition names *)
              collect_fields parent_path position acc rest)
    in
    (* Start with empty parent path *)
    collect_fields [] 0 [] entries
  in

  let data_div = program.data.node in
  let skip =
    List.filter_map
      (function
        | Cabol_common.Ast.SelectReferenceInput (n, _, _) -> Some n
        | _ -> None)
      program.environment.node.reference_inputs
  in
  let pieces =
    Cabol_common.Linkage_role.of_records ~skip data_div.linkage_records
  in
  let linkage_records =
    Cabol_common.Linkage_role.explode_field_roots data_div.linkage_records
      pieces
  in
  (* Process linkage records *)
  let linkage_fields = 
    List.map (fun (name, _, entries) ->
      let fields = process_data_entries entries in
      (name, fields)
    ) linkage_records
  in
  let linkage_param_names = List.map (fun (name, _, _) -> name) linkage_records in
  {
    linkage_fields;
    linkage_param_names;
    var_encodings = [];
  }

(** Analyze a CPS program to determine which fields are accessed *)
let rec analyze_field_access (term : term) : (string * field_path) list =
  (* Helper to extract the full field path from nested TSelect *)
  let rec extract_select_path term acc =
    match term with
    | TLocated (_, term) -> extract_select_path term acc
    | TSelect (inner, field) -> extract_select_path inner (field :: acc)
    | TVar record_name -> Some (record_name, acc)
    | _ -> None
  in
  (* Returns list of (record_name, field_path) pairs *)
  match term with
  | TLocated (_, term) -> analyze_field_access term
  | TSelect _ -> (
      (* Handle any TSelect by extracting the full path *)
      match extract_select_path term [] with
      | Some (record_name, path) -> [(record_name, path)]
      | None -> [])
  | TLet (_, t1, t2) -> analyze_field_access t1 @ analyze_field_access t2
  | TLetCont (_, _, cont_body, body) ->
      analyze_field_access cont_body @ analyze_field_access body
  | TApp (f, args) ->
      analyze_field_access f @ List.concat_map analyze_field_access args
  | TContApp (_, args) -> List.concat_map analyze_field_access args
  | TPrimApp (_, args, _) -> List.concat_map analyze_field_access args
  | TIf (cond, then_term, else_term) ->
      analyze_field_access cond
      @ analyze_field_access then_term
      @ analyze_field_access else_term
  | THalt t -> analyze_field_access t
  | TConstr (_, fields) -> List.concat_map analyze_field_access fields
  | TCase (s, branches) ->
      analyze_field_access s @ List.concat_map analyze_field_access branches
  | TValue _ | TVar _ | TError _ -> []

(** Check if a field is actually used in the program *)
let is_field_used _field_info accesses record_name field_entry =
  let rec is_prefix prefix path =
    match prefix, path with
    | [], _ -> true
    | p :: ps, x :: xs when p = x -> is_prefix ps xs
    | _ -> false
  in
  (* Nested PlutusData extraction needs the intermediate group positions too.
     If the CPS uses A.B.C, retain A and A.B as well as A.B.C so codegen can
     build the full UnConstrData/field-index chain. *)
  List.exists (fun (r, path) ->
    r = record_name && is_prefix field_entry.path path
  ) accesses

(** Filter field info to only include fields actually accessed *)
let filter_used_fields field_info accesses =
  let filter_record (record_name, fields) =
    let filtered_fields = List.filter
      (fun field_entry -> is_field_used field_info accesses record_name field_entry)
      fields
    in
    (record_name, filtered_fields)
  in
  {
    linkage_fields = List.map filter_record field_info.linkage_fields;
    linkage_param_names = field_info.linkage_param_names;
    var_encodings = field_info.var_encodings;
  }

(** Find a field entry by its hierarchical path *)
let find_field_by_path field_info record_name path =
  match List.assoc_opt record_name field_info.linkage_fields with
  | None -> None
  | Some fields ->
      List.find_opt (fun entry -> entry.path = path) fields

(** Get field position from a hierarchical path *)
let get_field_position field_info record_name path =
  match find_field_by_path field_info record_name path with
  | None -> None
  | Some entry -> Some entry.position

(** Get position chain for multi-level hierarchical field access.
    For each intermediate group + the leaf, looks up its position.
    Returns [group_pos; ...; leaf_pos] for chained UnConstrData destructuring.
    Single-level paths return a single-element list [pos].

    path does NOT include the record_name — it is the field_path portion
    from extract_field_path, e.g. ["SCR-MINTED-VALUE"; "SCR-MINTED-QUANTITY"]. *)
let get_field_position_chain field_info record_name path =
  match path with
  | [] -> None
  | [_] ->
      (* Single-level: same as get_field_position, wrapped in a list *)
      (match find_field_by_path field_info record_name path with
       | Some entry -> Some [entry.position]
       | None -> None)
  | _ ->
      (* Multi-level: build all prefixes and look up each one.
         For path [A; B; C], produces [[A]; [A;B]; [A;B;C]] *)
      let rec build_prefixes prefix remaining =
        match remaining with
        | [] -> []
        | [last] -> [prefix @ [last]]
        | hd :: rest -> (prefix @ [hd]) :: build_prefixes (prefix @ [hd]) rest
      in
      let prefixes = build_prefixes [] path in
      let positions = List.filter_map (fun p ->
        match find_field_by_path field_info record_name p with
        | Some entry -> Some entry.position
        | None -> None
      ) prefixes in
      if List.length positions = List.length prefixes then
        Some positions
      else
        None

(** Analyze a CABOL program and CPS term to get field information *)
let analyze_program (ast_program : Cabol_common.Ast.program)
    (cps_program : Cps_ast.program) : field_info =
  (* Collect all field declarations *)
  let all_fields = collect_field_info ast_program in
  (* Attach var_encodings from CPS program *)
  let all_fields = { all_fields with var_encodings = cps_program.var_encodings } in
  (* Find which fields are actually accessed *)
  let accessed_fields = analyze_field_access cps_program.body in
  (* Return only the fields that are used *)
  filter_used_fields all_fields accessed_fields
