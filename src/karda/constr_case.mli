(** Constr-case programs: declared Constr tags/arities + [on] arms on the
    Narrowing surface. *)

val owns : Narrowing.split -> bool

val compile :
  path:string ->
  ?output_file:string ->
  Narrowing.split ->
  Cabol_backend.Compile.compile_outcome

val try_compile :
  path:string ->
  ?output_file:string ->
  Narrowing.split ->
  Cabol_backend.Compile.compile_outcome option

val outcome_of_error :
  string -> Typed.error -> Cabol_backend.Compile.compile_outcome
