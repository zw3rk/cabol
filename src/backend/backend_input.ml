(** CPS program + metadata admitted by [Compile.compile_from_cps]. *)

type field_strategy =
  | No_fields
  | Cabol_fields of Cabol_cps.Field_analysis.field_info

type source_file = {
  path : string;
  content : string option;
}

type source_map_locs = {
  loc_map : (string * Cabol_common.Ast.loc) list;
  use_locs : (string * Cabol_common.Ast.loc) list;
  use_site_names : string list;
  output_file : string;
}

type t = {
  program : Cabol_cps.Cps_ast.program;
  source_files : source_file list;
  field_strategy : field_strategy;
  language_id : string;
  language_version : string;
  purpose : Cabol_kernel.Script_context.purpose option;
  source_map_locs : source_map_locs option;
}
