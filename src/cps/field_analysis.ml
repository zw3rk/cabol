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
}
(** Field information for code generation *)

let empty_field_info =
  {
    linkage_fields = [];
    linkage_param_names = [];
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
    let rec collect_fields parent_path parent_level position acc entries =
      match entries with
      | [] -> List.rev acc
      | entry :: rest -> (
          match entry.node with
          | DataDescription desc ->
              let current_level = level_to_int desc.level in
              if current_level = 88 then
                (* Skip condition names *)
                collect_fields parent_path parent_level position acc rest
              else if current_level <= parent_level then
                (* End of current group, backtrack *)
                List.rev acc
              else
                (* Process this field *)
                let current_path = parent_path @ [desc.name] in
                (* Check if this has subordinate fields *)
                let has_children = has_subordinate_fields current_level rest in
                (* Look for nested fields *)
                let nested_fields, remaining = 
                  if has_children then
                    let nested = collect_fields current_path current_level 0 [] rest in
                    let remaining = skip_subordinate_fields current_level rest in
                    (nested, remaining)
                  else
                    ([], rest)
                in
                (* Only add this as a field if it has no children (i.e., it's a leaf field) *)
                let all_fields = 
                  if has_children then
                    acc @ nested_fields  (* Group item - only include its children *)
                  else
                    let field_entry = {
                      path = current_path;
                      name = desc.name;
                      position = position;
                      level = current_level;
                    } in
                    field_entry :: acc @ nested_fields  (* Leaf field - include it *)
                in
                collect_fields parent_path parent_level (position + 1) all_fields remaining
          | ConditionName _ ->
              (* Skip condition names *)
              collect_fields parent_path parent_level position acc rest)
    and has_subordinate_fields parent_level entries =
      match entries with
      | [] -> false
      | entry :: _ -> (
          match entry.node with
          | DataDescription desc ->
              let level = level_to_int desc.level in
              level > parent_level && level <> 88
          | _ -> false)
    and skip_subordinate_fields parent_level entries =
      match entries with
      | [] -> []
      | entry :: rest -> (
          match entry.node with
          | DataDescription desc ->
              let level = level_to_int desc.level in
              if level > parent_level && level <> 88 then
                skip_subordinate_fields parent_level rest
              else
                entries
          | _ -> skip_subordinate_fields parent_level rest)
    in
    (* Start with level 0 to process all entries *)
    collect_fields [] 0 0 [] entries
  in

  let data_div = program.data.node in
  (* Process linkage records *)
  let linkage_fields = 
    List.map (fun (name, _, entries) ->
      let fields = process_data_entries entries in
      (name, fields)
    ) data_div.linkage_records
  in
  let linkage_param_names = List.map (fun (name, _, _) -> name) data_div.linkage_records in
  {
    linkage_fields;
    linkage_param_names;
  }

(** Analyze a CPS program to determine which fields are accessed *)
let rec analyze_field_access (term : term) : (string * field_path) list =
  (* Helper to extract the full field path from nested TSelect *)
  let rec extract_select_path term acc =
    match term with
    | TSelect (inner, field) -> extract_select_path inner (field :: acc)
    | TVar record_name -> Some (record_name, acc)
    | _ -> None
  in
  (* Returns list of (record_name, field_path) pairs *)
  match term with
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
  | TRecord fields ->
      List.concat_map (fun (_, t) -> analyze_field_access t) fields
  | TCase (scrutinee, cases, default) -> (
      analyze_field_access scrutinee
      @ List.concat_map (fun (_, t) -> analyze_field_access t) cases
      @ match default with None -> [] | Some t -> analyze_field_access t)
  | THalt t -> analyze_field_access t
  | TValue _ | TVar _ | TError _ -> []

(** Check if a field is actually used in the program *)
let is_field_used field_info accesses record_name field_entry =
  (* Check if any access matches this field's path *)
  List.exists (fun (r, path) -> 
    r = record_name && 
    (* Check if the accessed path matches this field's path *)
    path = field_entry.path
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

(** Analyze a CABOL program and CPS term to get field information *)
let analyze_program (ast_program : Cabol_common.Ast.program)
    (cps_program : Cps_ast.program) : field_info =
  (* Collect all field declarations *)
  let all_fields = collect_field_info ast_program in
  (* Find which fields are actually accessed *)
  let accessed_fields = analyze_field_access cps_program.body in
  (* Return only the fields that are used *)
  filter_used_fields all_fields accessed_fields
