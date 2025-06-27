(** Field position analysis for CABOL programs *)

open Cabol_common.Ast
open Cps_ast

type field_info = {
  (* Map from record name to its fields and positions *)
  linkage_fields : (string * (string * int) list) list;
  (* Parameter names in order *)
  linkage_param_names : string list;
}
(** Field information for code generation *)

let empty_field_info =
  {
    linkage_fields = [];
    linkage_param_names = [];
  }

(** Collect field declarations from DATA sections *)
let collect_field_info (program : Cabol_common.Ast.program) : field_info =
  let process_data_entries entries =
    let rec collect_fields acc entries =
      match entries with
      | [] -> List.rev acc
      | entry :: rest -> (
          match entry.node with
          | DataDescription desc when desc.level <> Level01 ->
              (* Only collect fields (not level 01 group headers) *)
              collect_fields (desc.name :: acc) rest
          | DataDescription _ ->
              (* Skip level 01 group headers *)
              collect_fields acc rest
          | ConditionName _ ->
              (* Skip condition names (88 level) *)
              collect_fields acc rest)
    in
    let fields = collect_fields [] entries in
    List.mapi (fun i field -> (field, i)) fields
  in

  let data_div = program.data.node in
  (* Process linkage records *)
  let linkage_fields = 
    List.map (fun (name, _, entries) ->
      (name, process_data_entries entries)
    ) data_div.linkage_records
  in
  let linkage_param_names = List.map (fun (name, _, _) -> name) data_div.linkage_records in
  {
    linkage_fields;
    linkage_param_names;
  }

(** Analyze a CPS program to determine which fields are accessed *)
let rec analyze_field_access (term : term) : (string * string) list =
  (* Returns list of (record_name, field_name) pairs *)
  match term with
  | TSelect (TVar record_name, field_name) -> [ (record_name, field_name) ]
  | TSelect _ -> [] (* More complex selections not analyzed *)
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
let is_field_used field_info accesses record_name field_name =
  (* For the new structure, record_name is already the actual parameter name *)
  List.exists (fun (r, f) -> r = record_name && f = field_name) accesses

(** Filter field info to only include fields actually accessed *)
let filter_used_fields field_info accesses =
  let filter_record (record_name, fields) =
    let filtered_fields = List.filter
      (fun (field, _) -> is_field_used field_info accesses record_name field)
      fields
    in
    (record_name, filtered_fields)
  in
  {
    linkage_fields = List.map filter_record field_info.linkage_fields;
    linkage_param_names = field_info.linkage_param_names;
  }

(** Analyze a CABOL program and CPS term to get field information *)
let analyze_program (ast_program : Cabol_common.Ast.program)
    (cps_program : Cps_ast.program) : field_info =
  (* Collect all field declarations *)
  let all_fields = collect_field_info ast_program in
  (* Find which fields are actually accessed *)
  let accessed_fields = analyze_field_access cps_program.body in
  (* Return only the fields that are used *)
  filter_used_fields all_fields accessed_fields
