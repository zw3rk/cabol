(** CPS program + metadata admitted by [Compile.compile_from_cps].

    Field strategy (ADR-039): new frontends use [No_fields]; CABOL supplies
    precomputed [Cabol_fields] so the backend never needs the surface AST. *)

(** How field selection ([Cps_ast.TSelect]) is admitted. *)
type field_strategy =
  | No_fields
  (** Any [TSelect] is a hard error diagnostic [BE-E010]. *)
  | Cabol_fields of Cabol_cps.Field_analysis.field_info
  (** CABOL field-analysis results; admits known hierarchical field paths. *)

(** Optional source file reference for maps and diagnostics. *)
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
  (** Script purpose tag as free-form metadata for now (kernel types later). *)
  purpose : string option;
}
