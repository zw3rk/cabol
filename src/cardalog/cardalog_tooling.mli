(** Private additive CLI tooling. *)

type flagship = Fc01 | Fc03 | Fc05
type native = Bounded_auth

type compile_options = {
  input_file : string;
  output_file : string option;
  source_map : bool;
  flagship : flagship option;
  native : native option;
}

type compile_artifact = {
  uplc_text : string;
  compact_uplc : string;
  source_map : string;
  build_fingerprint : string;
  residual_mode : Cabol_backend.Backend_artifacts.residual_mode option;
}

val parse_compile_args : string list -> (compile_options, string) result
val compile_flagship : input_file:string -> flagship -> (compile_artifact, string) result
val compile_bounded_auth : input_file:string -> (compile_artifact, string) result
val run_plan : string list -> int

module For_test : sig
  type decoded = Cabol_backend.Source_map_v3.decoded

  val decode_source_map : string -> (decoded, string) result
  (* Test seam for the validated public source-map provenance rewrite. *)
  val rewrite_source_map_provenance :
    canonical_sources:string list -> actual_source:string -> string -> (string, string) result
  (* Match stable name, exact source filename, and exact source coordinate.
     [original_line + 1] is compared with [Ast.loc.line_start]; columns are
     compared directly. Repeated leading [./] path components are removed
     from both filenames before the exact source comparison; empty filenames
     and invalid one-based line/zero-based column coordinates do not match. *)
  val source_map_site_status : decoded -> string -> Cabol_common.Ast.loc -> string
  val semantic_checked_program : Checked.program -> string
  val require_source_map_locs : flagship:string -> 'a option -> ('a, string) result
  val reference_json : Reference_executor.t -> Yojson.Safe.t
end
