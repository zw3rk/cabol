(** Hierarchical field resolution for CABOL programs *)

open Cabol_common.Ast
open Cps_ast

(** Field resolution result *)
type resolution_result = {
  param_name : string;      (* The parameter containing the field *)
  field_path : string list; (* Path to the field from the parameter *)
}

let same_ident a b =
  String.uppercase_ascii a = String.uppercase_ascii b

(** Check if a data entry contains a field (recursively) *)
let rec contains_field field_name entry =
  match entry.node with
  | DataDescription desc ->
      if same_ident desc.name field_name then
        true
      else
        (* Check subordinates *)
        List.exists (contains_field field_name) desc.subordinates
  | ConditionName _ -> false

(** Find the path to a field within a data entry *)
let rec find_field_path field_name entry =
  match entry.node with
  | DataDescription desc ->
      if same_ident desc.name field_name then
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
    | (record_name, _, entries) :: rest_records, param_name :: rest_params ->
        if same_ident record_name field_name then
          Some { param_name; field_path = [] }
        else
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

let position_chain_for_result linkage_records linkage_param_names result =
  let rec find_entries records params =
    match records, params with
    | (_record_name, _, entries) :: rest_records, param_name :: rest_params ->
        if same_ident param_name result.param_name then
          Some entries
        else
          find_entries rest_records rest_params
    | _ -> None
  in
  let rec position_in_entries path entries =
    match path with
    | [] -> Some []
    | field :: rest ->
        let rec scan pos = function
          | [] -> None
          | entry :: tail -> (
              match entry.node with
              | DataDescription desc ->
                  if same_ident desc.name field then
                    let field_pos =
                      Option.value desc.field_index ~default:pos
                    in
                    (match position_in_entries rest desc.subordinates with
                     | Some sub_chain -> Some (field_pos :: sub_chain)
                     | None -> None)
                  else
                    scan (pos + 1) tail
              | ConditionName _ -> scan pos tail)
        in
        scan 0 entries
  in
  match find_entries linkage_records linkage_param_names with
  | Some entries -> position_in_entries result.field_path entries
  | None -> None

(** DEF-B-12: does [path] name a real subordinate chain under [entries]?
    resolve_qualified_field used to build a path unconditionally, so a
    typo'd leaf surfaced later as a confusing free-variable/access
    failure instead of an unknown-field diagnostic. *)
let rec path_exists path entries =
  match path with
  | [] -> true
  | step :: rest ->
      List.exists
        (fun entry ->
           match entry.node with
           | DataDescription desc when same_ident desc.name step ->
               path_exists rest desc.subordinates
           | _ -> false)
        entries

(** True when [record] names a top-level LINKAGE record (used by callers
    that need to distinguish "unknown record — try another route" from
    "record exists but the field does not"). *)
let base_record_exists linkage_records linkage_param_names record =
  let rec go records params =
    match (records, params) with
    | (record_name, _, _) :: rest_records, _ :: rest_params ->
        if same_ident record_name record then true
        else go rest_records rest_params
    | _ -> false
  in
  go linkage_records linkage_param_names

(** Resolve a qualified field (e.g., "TX-FEE OF TX-INFO OF SCRIPT-CTX") *)
let resolve_qualified_field linkage_records linkage_param_names field_name qualifiers =
  (* For "TX-FEE OF TX-INFO OF SCRIPT-CTX":
     - field_name = "TX-FEE"
     - qualifiers = ["TX-INFO", "SCRIPT-CTX"]
     
     We need to find SCRIPT-CTX first, then navigate down *)
  match List.rev qualifiers with
  | [] -> None
  | base_record :: path_rev ->
      (* Find the base record (keeping its entries for the existence
         check) *)
      let rec find_base records params =
        match (records, params) with
        | (record_name, _, entries) :: rest_records, param_name :: rest_params ->
            if same_ident record_name base_record then
              Some (param_name, entries)
            else
              find_base rest_records rest_params
        | _ -> None
      in
      match find_base linkage_records linkage_param_names with
      | None -> None
      | Some (param_name, entries) ->
          (* Build the full path *)
          let full_path = List.rev path_rev @ [field_name] in
          if path_exists full_path entries then
            Some { param_name; field_path = full_path }
          else
            (* DEF-B-12: the record exists but the field chain does not. *)
            None

(** Info about a field that is a direct child of an OCCURS group *)
type occurs_parent_info = {
  group_result : resolution_result;  (** Resolution to the OCCURS group *)
  sub_field_position : int;          (** Leaf's 0-based position within group *)
}

(** Find if a field is a direct child of an OCCURS group.
    Searches linkage records for a group with occurs <> None that contains
    field_name as a subordinate. Returns the group resolution and child position. *)
let find_occurs_parent linkage_records linkage_param_names field_name =
  let rec search_entries entries parent_path param_name =
    List.fold_left (fun acc entry ->
      match acc with
      | Some _ -> acc
      | None ->
        match entry.node with
        | DataDescription desc ->
            if desc.occurs <> None then
              (* Check if field_name is a subordinate of this OCCURS group *)
              let found = ref None in
              let pos = ref 0 in
              List.iter (fun sub ->
                match sub.node with
                | DataDescription sub_desc ->
                    if sub_desc.name = field_name then
                      found := Some !pos;
                    incr pos
                | ConditionName _ -> ()
              ) desc.subordinates;
              (match !found with
               | Some p ->
                   let group_path = parent_path @ [desc.name] in
                   Some { group_result = { param_name; field_path = group_path };
                          sub_field_position = p }
               | None ->
                   (* Recurse into subordinates *)
                   search_entries desc.subordinates
                     (parent_path @ [desc.name]) param_name)
            else
              search_entries desc.subordinates
                (parent_path @ [desc.name]) param_name
        | ConditionName _ -> None
    ) None entries
  in
  let rec check_records records params =
    match records, params with
    | (_record_name, _, entries) :: rest_records, param_name :: rest_params ->
        (* Start with empty parent_path — field_analysis.collect_field_info also
           uses [] as the initial parent_path, so paths must be consistent. *)
        (match search_entries entries [] param_name with
         | Some info -> Some info
         | None -> check_records rest_records rest_params)
    | _ -> None
  in
  check_records linkage_records linkage_param_names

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
