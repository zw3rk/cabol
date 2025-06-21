(** Field position analysis for CABOL programs *)

open Cabol_common.Ast
open Cps_ast

(** Field information for code generation *)
type field_info = {
  datum_fields: (string * int) list;
  redeemer_fields: (string * int) list;
  context_fields: (string * int) list;
}

let empty_field_info = {
  datum_fields = [];
  redeemer_fields = [];
  context_fields = [];
}

(** Collect field declarations from DATA sections *)
let collect_field_info (program: contract) : field_info =
  let process_data_section acc section =
    match section.node with
    | DataSection (name, items) ->
        let fields = List.filter_map (fun item ->
          match item.node with
          | DataItem (field_name, _typ, _occurs) -> Some field_name
          | DataGroup _ -> None  (* Skip groups for now *)
        ) items in
        let indexed_fields = List.mapi (fun i field -> (field, i)) fields in
        begin match name with
        | "datum" -> { acc with datum_fields = indexed_fields }
        | "redeemer" -> { acc with redeemer_fields = indexed_fields }
        | "scriptContext" | "script-context" -> 
            { acc with context_fields = indexed_fields }
        | _ -> acc  (* Ignore other data sections *)
        end
    | _ -> acc
  in
  List.fold_left process_data_section empty_field_info program.data_sections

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
  List.exists (fun (r, f) -> r = record_name && f = field_name) accesses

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
  }

(** Analyze a CABOL program and CPS term to get field information *)
let analyze_program (ast_program: contract) (cps_program: program) : field_info =
  (* Collect all field declarations *)
  let all_fields = collect_field_info ast_program in
  (* Find which fields are actually accessed *)
  let accessed_fields = analyze_field_access cps_program.body in
  (* Return only the fields that are used *)
  filter_used_fields all_fields accessed_fields