(** Pre-lowering C AST optimizations for the uplcrane-v2 backend:
    small-helper inlining, byte-loop idioms, dead-function elimination.
    See the module source for the exact preconditions. *)

val optimize_program : Uplc_c_v2_ast.program -> Uplc_c_v2_ast.program
