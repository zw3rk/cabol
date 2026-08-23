(** Structural quality checks for generated UPLC. *)

type structural_issue =
  | UnusedBinding of Uplc_ast.name
  | FreeVariable of Uplc_ast.name
  | DuplicateBinderUnique of
      Uplc_ast.unique * Uplc_ast.name * Uplc_ast.name
  | RedundantForceDelay
  | InefficientPattern of string
  | MissingErrorHandler of string
  | DeepNesting of int * int
  | LargeConstant of string * int
  | UnguardedRecursion of string
  | InvalidScottEncoding of string
  | MissingDelayInRecursion
  | ExcessiveBuiltinApplications of int
  | UnreachableCode of string

type issue_severity = Warning | SevError

type structural_result = {
  errors : structural_issue list;
  warnings : structural_issue list;
}

val find_unused_bindings : Uplc_ast.term -> structural_issue list
val find_free_variables : Uplc_ast.term -> structural_issue list
val find_duplicate_binder_uniques : Uplc_ast.term -> structural_issue list
val find_redundant_force_delay : Uplc_ast.term -> structural_issue list
val check_nesting_depth : Uplc_ast.term -> structural_issue list
val check_large_constants : Uplc_ast.term -> structural_issue list
val validate_scott_booleans : Uplc_ast.term -> 'a list
val validate_recursion_patterns : Uplc_ast.term -> structural_issue list
val count_builtin_applications : Uplc_ast.term -> structural_issue list
val find_unreachable_code : Uplc_ast.term -> structural_issue list
val check_error_handling : Uplc_ast.term -> structural_issue list
val validate_structure : Uplc_ast.term -> structural_result
val string_of_structural_issue : structural_issue -> string
val string_of_structural_result : structural_result -> string
val validate_program_structure : Uplc_ast.program -> structural_result
