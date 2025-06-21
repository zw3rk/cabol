(** Field position analysis for CABOL programs *)

open Cabol_common.Ast
open Cps_ast

(** Field information for code generation *)
type field_info = {
  datum_fields: (string * int) list;
  redeemer_fields: (string * int) list;
  context_fields: (string * int) list;
  (* Store the actual parameter names from LINKAGE SECTION *)
  datum_param_name: string option;
  redeemer_param_name: string option;
  context_param_name: string option;
}

let empty_field_info = {
  datum_fields = [];
  redeemer_fields = [];
  context_fields = [];
  datum_param_name = None;
  redeemer_param_name = None;
  context_param_name = None;
}

(** Collect field declarations from DATA sections *)
let collect_field_info (program: Cabol_common.Ast.program) : field_info =
  let process_data_entries entries =
    let rec collect_fields acc entries =
      match entries with
      | [] -> List.rev acc
      | entry :: rest ->
          match entry.node with
          | DataDescription desc when desc.level <> Level01 ->
              (* Only collect fields (not level 01 group headers) *)
              collect_fields (desc.name :: acc) rest
          | DataDescription _ ->
              (* Skip level 01 group headers *)
              collect_fields acc rest
          | ConditionName _ ->
              (* Skip condition names (88 level) *)
              collect_fields acc rest
    in
    let fields = collect_fields [] entries in
    List.mapi (fun i field -> (field, i)) fields
  in
  
  let data_div = program.data.node in
  (* Get the actual parameter names from linkage_record_names *)
  let (datum_param, redeemer_param, context_param) = 
    match data_div.linkage_record_names with
    | [] -> (None, None, None)
    | [p1] -> (Some p1, None, None)
    | [p1; p2] -> (Some p1, Some p2, None)
    | p1 :: p2 :: p3 :: _ -> (Some p1, Some p2, Some p3)
  in
  {
    datum_fields = process_data_entries data_div.datum_record;
    redeemer_fields = process_data_entries data_div.redeemer_record;
    context_fields = process_data_entries data_div.script_context_record;
    datum_param_name = datum_param;
    redeemer_param_name = redeemer_param;
    context_param_name = context_param;
  }

(** Analyze a CPS program to determine which fields are accessed *)
let rec analyze_field_access (term: term) : (string * string) list =
  (* Returns list of (record_name, field_name) pairs *)
  match term with
  | TSelect (TVar record_name, field_name) ->
      [(record_name, field_name)]
  | TSelect _ ->
      []  (* More complex selections not analyzed *)
  | TLet (_, t1, t2) ->
      analyze_field_access t1 @ analyze_field_access t2
  | TLetCont (_, _, cont_body, body) ->
      analyze_field_access cont_body @ analyze_field_access body
  | TApp (f, args) ->
      analyze_field_access f @ 
      List.concat_map analyze_field_access args
  | TContApp (_, args) ->
      List.concat_map analyze_field_access args
  | TPrimApp (_, args, _) ->
      List.concat_map analyze_field_access args
  | TIf (cond, then_term, else_term) ->
      analyze_field_access cond @
      analyze_field_access then_term @
      analyze_field_access else_term
  | TRecord fields ->
      List.concat_map (fun (_, t) -> analyze_field_access t) fields
  | TCase (scrutinee, cases, default) ->
      analyze_field_access scrutinee @
      List.concat_map (fun (_, t) -> analyze_field_access t) cases @
      (match default with None -> [] | Some t -> analyze_field_access t)
  | THalt t ->
      analyze_field_access t
  | TValue _ | TVar _ | TError _ ->
      []

(** Check if a field is actually used in the program *)
let is_field_used field_info accesses record_name field_name =
  (* Check if field is accessed using the actual parameter name *)
  let actual_record_name = 
    if record_name = "datum" && field_info.datum_param_name <> None then
      Option.get field_info.datum_param_name
    else if record_name = "redeemer" && field_info.redeemer_param_name <> None then
      Option.get field_info.redeemer_param_name
    else if record_name = "scriptContext" && field_info.context_param_name <> None then
      Option.get field_info.context_param_name
    else
      record_name
  in
  List.exists (fun (r, f) -> r = actual_record_name && f = field_name) accesses

(** Filter field info to only include fields actually accessed *)
let filter_used_fields field_info accesses =
  let filter_fields record_name fields =
    List.filter (fun (field, _) -> 
      is_field_used field_info accesses record_name field
    ) fields
  in
  {
    datum_fields = filter_fields "datum" field_info.datum_fields;
    redeemer_fields = filter_fields "redeemer" field_info.redeemer_fields;
    context_fields = filter_fields "scriptContext" field_info.context_fields;
    datum_param_name = field_info.datum_param_name;
    redeemer_param_name = field_info.redeemer_param_name;
    context_param_name = field_info.context_param_name;
  }

(** Analyze a CABOL program and CPS term to get field information *)
let analyze_program (ast_program: Cabol_common.Ast.program) (cps_program: Cps_ast.program) : field_info =
  (* Collect all field declarations *)
  let all_fields = collect_field_info ast_program in
  (* Find which fields are actually accessed *)
  let accessed_fields = analyze_field_access cps_program.body in
  (* Return only the fields that are used *)
  filter_used_fields all_fields accessed_fields