(** uplC++: freestanding C++17 -> UPLC on the [uplcrane-v2] backend.

    Parsing/name resolution/template monomorphization/class layout and
    RAII lowering happen here; the resulting C99 text is parsed into
    [Uplc_c_v2_ast.program] and compiled with
    [Uplc_c_v2_backend.compile_program].  Only macro preprocessing is
    delegated to [clang++ -E] (via the CLI [--cpp] path). *)

val language_id : string
val language_version : string

(** Lower parsed sources [(filename, source, preprocessed)] to C99 text
    for the v2 backend.  [preprocessed] marks [clang++ -E] output. *)
val lower_sources_to_c :
  ?exports:string list ->
  ?include_dirs:string list ->
  ?defines:string list ->
  (string * string * bool) list ->
  (string, Cabol_backend.Diagnostic.t) result

(** Lower and compile to a [compile_outcome] on [uplcrane-v2]. *)
val compile_sources :
  ?exports:string list ->
  ?include_dirs:string list ->
  ?defines:string list ->
  (string * string * bool) list ->
  Cabol_backend.Compile.compile_outcome

(** Freestanding include directory shipped with the compiler
    (for [--cpp] runs); [None] when it cannot be located. *)
val freestanding_include_dir : unit -> string option
