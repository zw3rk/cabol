(** Artifacts produced by a successful [Compile.compile_from_cps] call. *)

type structural_report = {
  pre_opt_ok : bool;
  post_opt_ok : bool;
  messages : string list;
}

type t = {
  uplc_program : Cabol_uplc.Uplc_ast.program;
  uplc_text : string;
  uplc_compact_text : string option;
  source_map_v3 : string option;
  structural_report : structural_report;
  build_fingerprint : string;
}
