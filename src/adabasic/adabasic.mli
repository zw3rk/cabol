(** AdaBasic frontend (structured QuickBASIC / Classic VB) over the shared
    [Cardano_ir]. See [Basic_lower] for the lowering rules. *)

val language_id : string
val language_version : string

(** Parse a [CONTRACT] source (located [ABAS-E21xx]/[E23xx] diagnostics). *)
val parse :
  filename:string ->
  string ->
  (Basic_ast.contract, Cabol_backend.Diagnostic.t list) result

(** Parse and resolve declarations. *)
val check :
  filename:string ->
  string ->
  (Basic_check.genv, Cabol_backend.Diagnostic.t list) result

val validators : Basic_check.genv -> string list

(** Select a validator: the named one, or the only one. *)
val select :
  Basic_check.genv ->
  ?validator:string ->
  unit ->
  (Basic_check.validator, Cabol_backend.Diagnostic.t list) result

(** Lower the named (or only) validator to a [Cardano_ir.program]. *)
val to_program :
  ?validator:string ->
  filename:string ->
  string ->
  (Cabol_backend.Cardano_ir.program, Cabol_backend.Diagnostic.t list) result

(** [PRAGMA SUPPRESS …] directives carried by a checked environment. *)
val checks_of_genv :
  Basic_check.genv -> Cabol_common.Check_policy.source_directive list

(** Merge command-line classes with source directives. The second
    component is [Some] only when a class flag was named or a class is
    off, so an unflagged compile keeps the backend's default preamble
    bytes. *)
val resolve_check_policy :
  cli:Cabol_common.Check_policy.cli ->
  source:Cabol_common.Check_policy.source_directive list ->
  Cabol_common.Check_policy.t * Cabol_common.Check_policy.t option

(** Apply [Check_policy.with_d2_for_level] at the effective level
    (the requested level, else the default config's). *)
val cabol_checks_for_level :
  Cabol_common.Optimization_level.t option ->
  Cabol_common.Check_policy.t option ->
  Cabol_common.Check_policy.t option

(** Authentic foreign program probe: [Some] iff the source declares
    [DECLARE SUB/FUNCTION ... LIB ... ALIAS ...], compiling via the
    shared uplcrane FFI lowering ([FFI-E4001] on a Cardano target).
    [None] means the ordinary Cardano route applies. *)
val ffi_outcome :
  ?config:Cabol_backend.Backend_config.t ->
  filename:string ->
  string ->
  (Cabol_backend.Compile.compile_outcome, Cabol_backend.Diagnostic.t list)
  result option

(** Source → UPLC + Source Map v3 through [Cardano_ir_lower.compile].
    [?cabol_checks] is the run-time check-class policy; the FAM-2
    length policy stays the source's [OPTION LENIENT], independent of
    it. With no [?cabol_checks], source [PRAGMA SUPPRESS] directives
    are resolved and reported here. *)
val compile :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?params:(string * Cabol_uplc.Uplc_ast.data) list ->
  ?debug_labels:bool ->
  ?validator:string ->
  ?config:Cabol_backend.Backend_config.t ->
  ?cabol_checks:Cabol_common.Check_policy.t ->
  filename:string ->
  string ->
  (Cabol_backend.Compile.compile_outcome, Cabol_backend.Diagnostic.t list) result
