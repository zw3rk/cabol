(** C preprocessing with physical source provenance for each output character.
    [origins] includes one trailing EOF location. *)
type source = { text : string; origins : Uplc_c_ast.Loc.t array }
type result = { source : source; target : string; pragmas : Uplc_c_ast.pragma list }
val preprocess :
  filename:string -> ?include_dirs:string list -> string ->
  (result, Cabol_backend.Diagnostic.t) Stdlib.result
