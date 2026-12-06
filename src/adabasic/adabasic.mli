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

(** Lower the named (or only) validator to a [Cardano_ir.program]. *)
val to_program :
  ?validator:string ->
  filename:string ->
  string ->
  (Cabol_backend.Cardano_ir.program, Cabol_backend.Diagnostic.t list) result

(** Source → UPLC + Source Map v3 through [Cardano_ir_lower.compile]. *)
val compile :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?params:(string * Cabol_uplc.Uplc_ast.data) list ->
  ?debug_labels:bool ->
  ?validator:string ->
  filename:string ->
  string ->
  (Cabol_backend.Compile.compile_outcome, Cabol_backend.Diagnostic.t list) result
