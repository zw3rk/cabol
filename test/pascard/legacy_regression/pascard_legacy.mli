(** Test-only residual Parse + v1 compile. Not installed. *)

module Parse : sig
  val of_string : string -> (Cabol_pascard.Pascard.Ast.program, string) result
  val of_file : string -> (Cabol_pascard.Pascard.Ast.program, string) result
  val menhir_of_string :
    string -> (Cabol_pascard.Pascard.Ast.program, string) result
  val line_number_from_loc : string -> int option
end

val compile_source_v1 :
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?filename:string ->
  string ->
  Cabol_backend.Compile.compile_outcome

val compile_file_v1 :
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?output_file:string ->
  string ->
  Cabol_backend.Compile.compile_outcome

val compile_surface_claim_when :
  ?max_amount:int -> unit -> Cabol_backend.Compile.compile_outcome

val eval_surface_claim_when :
  ?max_amount:int ->
  ?surface_source:string ->
  Cabol_uplc.Uplc_ast.data ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t
