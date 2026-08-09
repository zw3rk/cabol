(** Additive PasCard P5 compiler for the explicit located v2 production. *)

type flagship = Fc01 | Fc03

type parsed = {
  surface : Surface_ast.v2_program;
  typed : Pascore.v2_program;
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

val compile_source :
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

val flagship : Pascore.v2_program -> (flagship, string) result
