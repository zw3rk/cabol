(** Well-formedness validation for UPLC programs. *)

type validation_error =
  | FreeVariable of string * Uplc_ast.name
  | InvalidBuiltinArity of Uplc_ast.default_fun * int * int
  | InvalidConstant of string
  | InvalidProgramVersion of int * int * int
  | InvalidLambdaBody of string
  | InvalidApplicationStructure of string
  | UnboundDeBruijnIndex of int * int
  | MalformedData of string
  | InvalidForceTarget of string
  | InvalidDelayContent of string
  | DuplicateVariableBinding of Uplc_ast.name
  | DuplicateBinderUnique of
      Uplc_ast.unique * Uplc_ast.name * Uplc_ast.name
  | InvalidBooleanConstant of string
  | UplcraneFfiNotAllowed of Uplc_ast.default_fun

type validation_result = Valid | Invalid of validation_error list

val builtin_arity : Uplc_ast.default_fun -> int
val validate_binder_uniques : Uplc_ast.term -> validation_error list
val is_bound : Uplc_ast.name list -> Uplc_ast.name -> bool

val validate_term :
  Uplc_ast.name list ->
  Uplc_ast.debruijn_index ->
  Uplc_ast.term ->
  validation_error list

val validate_constant : Uplc_ast.constant -> validation_error list
val validate_data : Uplc_ast.data -> validation_error list
val validate_builtin_apps : Uplc_ast.term -> validation_error list

val count_builtin_args :
  Uplc_ast.term ->
  Uplc_ast.term list ->
  (Uplc_ast.default_fun * Uplc_ast.term list) option

val constant_matches_type :
  Uplc_ast.builtin_type -> Uplc_ast.constant -> bool

val validate_constant_types : Uplc_ast.term -> validation_error list
val validate_version : int * int * int -> validation_error list
val validate_program : Uplc_ast.program -> validation_result

val validate_program_gated :
  ?allow_uplcrane_v2:bool ->
  allow_uplcrane_ffi:bool -> allow_uplcrane_ext:bool ->
  Uplc_ast.program -> validation_result
(** [validate_program] with the uplcrane target gate (both false =
    Cardano fail-closed). *)

val find_uplcrane_violations :
  ?allow_uplcrane_v2:bool ->
  allow_uplcrane_ffi:bool -> allow_uplcrane_ext:bool ->
  Uplc_ast.term -> validation_error list
val string_of_validation_error : validation_error -> string
val string_of_validation_result : validation_result -> string
val validate_and_report : Uplc_ast.program -> bool
