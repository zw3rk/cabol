(** Hierarchical field resolution for CABOL programs *)

open Cabol_common.Ast
open Cps_ast

(** Field resolution result *)
type resolution_result = {
  param_name : string;      (* The parameter containing the field *)
  field_path : string list; (* Path to the field from the parameter *)
}

(** Check if a data entry contains a field (recursively) *)
let rec contains_field field_name entry =
  match entry.node with
  | DataDescription desc ->
      if desc.name = field_name then
        true
      else
        (* Check subordinates *)
        List.exists (contains_field field_name) desc.subordinates
  | ConditionName _ -> false

(** Find the path to a field within a data entry *)
let rec find_field_path field_name entry =
  match entry.node with
  | DataDescription desc ->
      if desc.name = field_name then
        Some [desc.name]
      else
        (* Search in subordinates *)
        let rec search_subs = function
          | [] -> None
          | sub :: rest ->
              match find_field_path field_name sub with
              | Some path -> Some (desc.name :: path)
              | None -> search_subs rest
        in
        search_subs desc.subordinates
  | ConditionName _ -> None

(** Find a field in linkage records with hierarchical support *)
let find_field_hierarchical linkage_records linkage_param_names field_name =
  let rec check_records records params =
    match (records, params) with
    | (_record_name, _, entries) :: rest_records, param_name :: rest_params ->
        (* Check if any entry contains this field *)
        let rec check_entries = function
          | [] -> None
          | entry :: rest ->
              if contains_field field_name entry then
                (* Found it - now get the path *)
                match find_field_path field_name entry with
                | Some path -> Some { param_name; field_path = path }
                | None -> check_entries rest
              else
                check_entries rest
        in
        (match check_entries entries with
         | Some result -> Some result
         | None -> check_records rest_records rest_params)
    | _ -> None
  in
  check_records linkage_records linkage_param_names

(** Build nested field access from a resolution result *)
let build_field_access_from_result result =
  let rec build acc = function
    | [] -> acc
    | fname :: rest -> build (TSelect (acc, fname)) rest
  in
  build (mk_var result.param_name) result.field_path

(** Resolve a qualified field (e.g., "TX-FEE OF TX-INFO OF SCRIPT-CTX") *)
let resolve_qualified_field linkage_records linkage_param_names field_name qualifiers =
  (* For "TX-FEE OF TX-INFO OF SCRIPT-CTX":
     - field_name = "TX-FEE"
     - qualifiers = ["TX-INFO", "SCRIPT-CTX"]
     
     We need to find SCRIPT-CTX first, then navigate down *)
  match List.rev qualifiers with
  | [] -> None
  | base_record :: path_rev ->
      (* Find the base record *)
      let rec find_base records params =
        match (records, params) with
        | (record_name, _, _) :: rest_records, param_name :: rest_params ->
            if record_name = base_record then
              Some param_name
            else
              find_base rest_records rest_params
        | _ -> None
      in
      match find_base linkage_records linkage_param_names with
      | None -> None
      | Some param_name ->
          (* Build the full path *)
          let full_path = List.rev path_rev @ [field_name] in
          Some { param_name; field_path = full_path }

(** Convert old-style flat field info to be used with hierarchical resolver *)
let flatten_linkage_fields linkage_records =
  let rec flatten_entries acc entries =
    List.fold_left (fun acc entry ->
      match entry.node with
      | DataDescription desc ->
          (* Add this field *)
          let acc' = (desc.name, 0) :: acc in  (* Position not used in hierarchical *)
          (* Recursively add subordinates *)
          flatten_entries acc' desc.subordinates
      | ConditionName _ -> acc
    ) acc entries
  in
  List.map (fun (name, _, entries) ->
    (name, flatten_entries [] entries)
  ) linkage_records