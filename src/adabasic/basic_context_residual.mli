(** Structural CONTEXT validator lowering for FC05/FC06-style ports.

    Recognises the checked [With_as] / [Match_as] nest — not contract names —
    and composes [Cabol_backend.Residual_sc_fragment] legs bound to datum and
    redeemer fields. *)

type error = Syntax.error

val error_to_string : error -> string

val compile_source :
  filename:string ->
  source:string ->
  Basic_core.contract ->
  (Cabol_backend.Compile.compile_outcome, error) result

(** Like [compile_source], but stamps Source Map v3 top-level [file] with the
    exact UPLC publication path before backend compilation. *)
val compile_source_for_output :
  output_file:string ->
  filename:string ->
  source:string ->
  Basic_core.contract ->
  (Cabol_backend.Compile.compile_outcome, error) result
