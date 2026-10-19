(** Semantics-preserving UPLC optimization passes. *)

val optimize_identity_applications : Uplc_ast.term -> Uplc_ast.term
val is_name_used : Uplc_ast.name -> Uplc_ast.term -> bool
val uplc_subst : string -> Uplc_ast.term -> Uplc_ast.term -> Uplc_ast.term
val uplc_subst_name :
  Uplc_ast.name -> Uplc_ast.term -> Uplc_ast.term -> Uplc_ast.term
val count_name_uses : Uplc_ast.name -> Uplc_ast.term -> int

module SSet : Set.S with type elt = String.t
module ExactNameSet : Set.S with type elt = Uplc_ast.name

val free_name_set : Uplc_ast.term -> ExactNameSet.t
val free_var_names : Uplc_ast.term -> SSet.t
val uplc_would_capture : string -> Uplc_ast.term -> Uplc_ast.term -> bool
val subst_is_safe : string -> Uplc_ast.term -> Uplc_ast.term -> bool
val uplc_would_capture_name :
  Uplc_ast.name -> Uplc_ast.term -> Uplc_ast.term -> bool
val subst_name_is_safe :
  Uplc_ast.name -> Uplc_ast.term -> Uplc_ast.term -> bool
val builtin_may_fail : Uplc_ast.default_fun -> bool
val is_total : Uplc_ast.term -> bool
val occurs_strict : string -> Uplc_ast.term -> bool
val occurs_strict_name : Uplc_ast.name -> Uplc_ast.term -> bool
val term_weight : Uplc_ast.term -> int
val is_inline_profitable : weight:int -> uses:int -> bool
val beta_reduce : Uplc_ast.term -> Uplc_ast.term
val contains_error : Uplc_ast.term -> bool
val eliminate_dead_bindings : Uplc_ast.term -> Uplc_ast.term
val eliminate_dead_bindings_fixpoint : Uplc_ast.term -> Uplc_ast.term
val eliminate_force_delay : Uplc_ast.term -> Uplc_ast.term
val eliminate_force_delay_fixpoint : Uplc_ast.term -> Uplc_ast.term
val constant_fold : Uplc_ast.term -> Uplc_ast.term

module NameSet : Set.S with type elt = Uplc_ast.name

val free_vars_set : Uplc_ast.term -> NameSet.t
val is_value : Uplc_ast.term -> bool
val eta_reduce : Uplc_ast.term -> Uplc_ast.term
val eta_reduce_fixpoint : Uplc_ast.term -> Uplc_ast.term
val is_z_combinator : Uplc_ast.term -> bool
val count_z_combinators : Uplc_ast.term -> int

val replace_z_combinator :
  Uplc_ast.name -> Uplc_ast.term -> Uplc_ast.term

val share_z_combinator : Uplc_ast.term -> Uplc_ast.term
val float_lets_inward : Uplc_ast.term -> Uplc_ast.term
val float_lets_inward_fixpoint : Uplc_ast.term -> Uplc_ast.term

module BuiltinMap : Map.S with type key = Uplc_ast.term

val collect_forced_builtins : Uplc_ast.term -> int BuiltinMap.t

val replace_forced_builtins :
  Uplc_ast.name BuiltinMap.t -> Uplc_ast.term -> Uplc_ast.term

val share_forced_builtins : Uplc_ast.term -> Uplc_ast.term

val ifthenelse_to_case : Uplc_ast.term -> Uplc_ast.term
(** PV11 O3-only: [(force (builtin ifThenElse)) c t e] (possibly under
    an outer force) becomes [(case c e t)] when the branches are values
    whose evaluation cannot fail or diverge and [c] is known to
    evaluate to a Bool. *)

val taillist_chain_to_droplist : Uplc_ast.term -> Uplc_ast.term
(** PV11 O3-only: k >= 3 directly nested tailList applications become
    one dropList plus the failure-preserving final tailList. *)

val optimize_at_level :
  Cabol_common.Optimization_level.t ->
  Uplc_ast.term ->
  Uplc_ast.term
