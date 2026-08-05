(** Artifacts produced by a successful [Compile.compile_from_cps] call.

    Cost reports and pluc evaluation results are intentionally absent —
    those are separate services over this record (PROGRAMME-PLAN §2.2). *)

type structural_report = {
  pre_opt_ok : bool;
  post_opt_ok : bool;
  messages : string list;
}

type t = {
  uplc_program : Cabol_uplc.Uplc_ast.program;
  uplc_text : string;
  uplc_compact_text : string option;
  (** Serialized source-map v3 JSON when requested; [None] if not emitted. *)
  source_map_v3 : string option;
  structural_report : structural_report;
  build_fingerprint : string;
}
