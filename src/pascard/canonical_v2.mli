(** Additive PasCard P5 compiler for the explicit located v2 production. *)

type flagship = Fc01 | Fc03

type parsed = {
  surface : Surface_ast.v2_program;
  typed : Pascore.v2_program;
  warnings : Surface_ast.diagnostic list;
}

val parse :
  ?filename:string -> string -> (parsed, Surface_bridge.error) result

val pretty : Surface_ast.v2_program -> string

val compile_typed :
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?filename:string ->
  ?output_file:string ->
  source:string ->
  Pascore.v2_program ->
  Cabol_backend.Compile.compile_outcome

(** [compile_typed] with an explicit optimization request for this call. *)
val compile_typed_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?filename:string ->
  ?output_file:string ->
  source:string ->
  Pascore.v2_program ->
  Cabol_backend.Compile.compile_outcome

val compile_source :
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?filename:string ->
  ?output_file:string ->
  string ->
  Cabol_backend.Compile.compile_outcome

(** [compile_source] with an explicit optimization request for this call. *)
val compile_source_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?filename:string ->
  ?output_file:string ->
  string ->
  Cabol_backend.Compile.compile_outcome

val compile_file :
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?output_file:string ->
  string ->
  Cabol_backend.Compile.compile_outcome

(** [compile_file] with an explicit optimization request for this call. *)
val compile_file_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?output_file:string ->
  string ->
  Cabol_backend.Compile.compile_outcome

(** Static admission / lowering check that mirrors [compile_typed] routing
    (flagship / FC05 / family / teaching), fragment construction, and
    source-map loc validation — without [Compile.compile_from_cps] or UPLC
    emit. Empty list means admitted. *)
val check_typed :
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?filename:string ->
  ?output_file:string ->
  source:string ->
  Pascore.v2_program ->
  Cabol_backend.Diagnostic.t list

(** Parse then [check_typed]. Surface failures reuse
    [failure_of_surface_error] (same construction as [compile_source]).
    Mirrors compile admission without UPLC emit. *)
val check_source :
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?filename:string ->
  ?output_file:string ->
  string ->
  Cabol_backend.Diagnostic.t list

val flagship : Pascore.v2_program -> (flagship, string) result
