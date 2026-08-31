(** Constr-case programs: declared Constr tags/arities + [on] arms on the
    Narrowing surface. *)

val owns : Narrowing.split -> bool

val try_compile :
  path:string ->
  Narrowing.split ->
  Cabol_backend.Compile.compile_outcome option

val compile :
  path:string ->
  Narrowing.split ->
  Cabol_backend.Compile.compile_outcome

(** Additive: stamp Source Map v3 [file] to [output_file]. *)
val compile_for_output :
  path:string ->
  output_file:string ->
  Narrowing.split ->
  Cabol_backend.Compile.compile_outcome

val outcome_of_error :
  string -> Typed.error -> Cabol_backend.Compile.compile_outcome
