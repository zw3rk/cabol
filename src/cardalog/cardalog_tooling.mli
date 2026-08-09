(** Private additive CLI tooling. *)

val run_plan : string list -> int

module For_test : sig
  type decoded = Cabol_backend.Source_map_v3.decoded

  val decode_source_map : string -> (decoded, string) result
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
