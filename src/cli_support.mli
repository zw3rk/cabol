(** Shared CLI helpers for the [cabol] and [cabol batch] entry points
    (M10): one implementation for helpers that previously existed
    byte-identical — and had already diverged — in both front doors. *)

val chop_extension_or_identity : string -> string
(** [Filename.chop_extension] that returns the path unchanged when it has
    no extension. *)

val ensure_dir : string -> unit
(** [ensure_dir dir] creates [dir] and any missing parents (DEF-F-08).
    Fails with [Failure] when an existing path component is not a
    directory. *)

val print_type_error : Cabol_validation.Type_checker.warning -> unit
(** Print one type-checker warning to stderr as an error line. *)

val print_type_errors : Cabol_validation.Type_checker.warning list -> unit
(** Print every type-checker warning to stderr. *)

val print_validation_errors :
  string -> Cabol_validation.Validator.validation_error list -> bool
(** [print_validation_errors file errors] prints the validator diagnostics
    prefixed with [file]; returns [true] when at least one was an error. *)

val print_midnight_diagnostic : Cabol_midnight.Midnight_ir.diagnostic -> unit
(** Print one Midnight IR diagnostic to stderr, with location when the
    diagnostic carries a real one. *)

val load_midnight_official_serializer_pin :
  string option -> (Cabol_midnight.Direct_zkir_emit.official_serializer_pin option, string) result
(** Load and validate an official-serializer pin file, if requested. *)

val build_source_map_locs :
  program:Cabol_common.Ast.program ->
  synthetic_loc_map:(string * Cabol_common.Ast.loc) list ->
  output_file:string ->
  Cabol_backend.Backend_input.source_map_locs
(** Build the backend source-map declaration locations for a program. *)
