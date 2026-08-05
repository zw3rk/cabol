(** CPS program + metadata admitted by [Compile.compile_from_cps]. *)

type field_strategy =
  | No_fields
  | Cabol_fields of Cabol_cps.Field_analysis.field_info

type source_file = {
  path : string;
  content : string option;
}

type t = {
  program : Cabol_cps.Cps_ast.program;
  source_files : source_file list;
  field_strategy : field_strategy;
  language_id : string;
  language_version : string;
  purpose : string option;
}
