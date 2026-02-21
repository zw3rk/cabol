(** Transform context — shared types and utilities for CPS transformation.

    The transformation context tracks variable bindings, LINKAGE field
    mappings, condition names, and REDEFINES information needed throughout
    the CPS pipeline. *)

open Cabol_common.Ast
open Cps_ast

(** Transformation context passed through all CPS transforms *)
type context = {
  vars : (identifier * var) list;
  (** Variable name mappings *)
  cont : cont option;
  (** Current continuation *)
  linkage_fields : (string * (identifier * int) list) list;
  (** Linkage record field mappings: record name -> (field name -> position) *)
  linkage_param_names : string list;
  (** Actual parameter names from LINKAGE SECTION in declaration order *)
  linkage_records : (string * loc * data_entry node list) list;
  (** Full linkage records for hierarchical field resolution *)
  condition_values : (string * (string * string) list) list;
  (** Condition name mappings: variable -> (condition name, value) list *)
  redefines : (string * (string * Redefines_types.redefines_info)) list;
  (** REDEFINES mappings: redefining field -> (base field, extraction info) *)
  paragraph_names : string list;
  (** Paragraph names in declaration order — needed for PERFORM THRU *)
  working_storage_entries : data_entry node list;
  (** Raw WORKING-STORAGE data entries — needed for MOVE CORRESPONDING *)
}

(** Empty context for initialization *)
let empty_context =
  {
    vars = [];
    cont = None;
    linkage_fields = [];
    linkage_param_names = [];
    linkage_records = [];
    condition_values = [];
    redefines = [];
    paragraph_names = [];
    working_storage_entries = [];
  }

(** {2 LINKAGE parameter role classification}

    LINKAGE SECTION parameters are classified by suffix convention:
    names ending with DATUM, REDEEMER, or CONTEXT map to the corresponding
    V3 ScriptContext components. *)

type linkage_role = LDatum | LRedeemer | LContext

let classify_linkage_param name =
  let upper = String.uppercase_ascii name in
  if String.ends_with ~suffix:"DATUM" upper then Some LDatum
  else if String.ends_with ~suffix:"REDEEMER" upper then Some LRedeemer
  else if String.ends_with ~suffix:"CONTEXT" upper then Some LContext
  else None

(** Look up a variable in context, falling back to the original name *)
let lookup_var ctx id =
  try List.assoc id ctx.vars
  with Not_found -> id
