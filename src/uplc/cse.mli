(** Common-subexpression elimination over UPLC terms. *)

module NameSet : Set.S with type elt = Uplc_ast.name

val free_vars : Uplc_ast.term -> NameSet.t
val compare_term : Uplc_ast.term -> Uplc_ast.term -> int

module TermMap : Map.S with type key = Uplc_ast.term

val is_trivial : Uplc_ast.term -> bool
val is_pure : Uplc_ast.term -> bool
val builtin_may_fail : Uplc_ast.default_fun -> bool
val is_total : Uplc_ast.term -> bool

module TermSet : Set.S with type elt = Uplc_ast.term

val weight : Uplc_ast.term -> int
val min_cse_weight : int
val has_subterm : Uplc_ast.term -> Uplc_ast.term -> bool
val normalize_term : Uplc_ast.term -> Uplc_ast.term
val spine_norms : Uplc_ast.term -> TermSet.t
val apply_cse : Uplc_ast.term -> Uplc_ast.term
