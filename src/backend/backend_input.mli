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

(** Precomputed name→loc tables for Source Map v3 emission.

    Built by the frontend after AST→CPS (CABOL uses
    [Add_locations_enhanced] + [Transform_utils.fresh_var_locs]). When
    [None], [emit_source_map] still produces a map with empty tables
    (CPS-span / unlocated). Callers must snapshot locs *before*
    [compile_from_cps] (which resets [fresh_var_locs]). *)
type source_map_locs = {
  loc_map : (string * Cabol_common.Ast.loc) list;
  use_locs : (string * Cabol_common.Ast.loc) list;
  (** Names treated as use-sites for span tagging (use_locs ∪ fresh vars). *)
  use_site_names : string list;
  (** Value of the Source Map v3 ["file"] field (output UPLC path). *)
  output_file : string;
}

type t = {
  program : Cabol_cps.Cps_ast.program;
  source_files : source_file list;
  field_strategy : field_strategy;
  language_id : string;
  language_version : string;
  (** Script purpose tag — kernel types (KERN-003).

      Prefer constructing the ADT directly
      ([Some Cabol_kernel.Script_context.Spending]). For CLI/config string
      edges use [Cabol_kernel.Script_context.purpose_of_string] (case-
      insensitive inverse of [purpose_to_string]; [None] on unknown).
      Pass-through metadata only today — [Compile.compile_from_cps] does
      not yet read this field. *)
  purpose : Cabol_kernel.Script_context.purpose option;
  source_map_locs : source_map_locs option;
}
