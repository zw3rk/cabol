(** Explicit compatibility interface for {!module:Optimize}. *)

type optimization_stats = {
  mutable substitutions : int;
  mutable dead_code_eliminated : int;
  mutable constants_folded : int;
  mutable field_accesses_optimized : int;
  mutable array_accesses_optimized : int;
}
val stats : optimization_stats
val reset_stats : unit -> unit
val is_simple_value : Cps_ast.term -> bool
module SSet :
  sig
    type elt = String.t
    type t = Set.Make(String).t
    val empty : t
    val add : elt -> t -> t
    val singleton : elt -> t
    val remove : elt -> t -> t
    val union : t -> t -> t
    val inter : t -> t -> t
    val disjoint : t -> t -> bool
    val diff : t -> t -> t
    val cardinal : t -> int
    val elements : t -> elt list
    val min_elt : t -> elt
    val min_elt_opt : t -> elt option
    val max_elt : t -> elt
    val max_elt_opt : t -> elt option
    val choose : t -> elt
    val choose_opt : t -> elt option
    val find : elt -> t -> elt
    val find_opt : elt -> t -> elt option
    val find_first : (elt -> bool) -> t -> elt
    val find_first_opt : (elt -> bool) -> t -> elt option
    val find_last : (elt -> bool) -> t -> elt
    val find_last_opt : (elt -> bool) -> t -> elt option
    val iter : (elt -> unit) -> t -> unit
    val fold : (elt -> 'acc -> 'acc) -> t -> 'acc -> 'acc
    val map : (elt -> elt) -> t -> t
    val filter : (elt -> bool) -> t -> t
    val filter_map : (elt -> elt option) -> t -> t
    val partition : (elt -> bool) -> t -> t * t
    val split : elt -> t -> t * bool * t
    val is_empty : t -> bool
    val mem : elt -> t -> bool
    val equal : t -> t -> bool
    val compare : t -> t -> int
    val subset : t -> t -> bool
    val for_all : (elt -> bool) -> t -> bool
    val exists : (elt -> bool) -> t -> bool
    val to_list : t -> elt list
    val of_list : elt list -> t
    val to_seq_from : elt -> t -> elt Seq.t
    val to_seq : t -> elt Seq.t
    val to_rev_seq : t -> elt Seq.t
    val add_seq : elt Seq.t -> t -> t
    val of_seq : elt Seq.t -> t
  end
val free_vars_cps : Cps_ast.term -> SSet.t
val would_capture :
  Cps_ast.var ->
  Cps_ast.term -> Cps_ast.term -> bool
val substitution_is_safe :
  Cps_ast.var ->
  Cps_ast.term -> Cps_ast.term -> bool
val substitute :
  Cps_ast.var ->
  Cps_ast.term -> Cps_ast.term -> Cps_ast.term
val optimize_field_accesses :
  Cps_ast.term -> Cps_ast.term
val optimize_array_accesses :
  Cps_ast.term -> Cps_ast.term
val add_no_overflow : int -> int -> int option
val sub_no_overflow : int -> int -> int option
val mul_no_overflow : int -> int -> int option
val fold_constants : Cps_ast.term -> Cps_ast.term
val optimize_term : Cps_ast.term -> Cps_ast.term
val optimize_program : Cps_ast.program -> Cps_ast.program
val optimize_all_passes : Cps_ast.term -> Cps_ast.term
val optimize_fixpoint : Cps_ast.term -> Cps_ast.term
val optimize_program_fixpoint :
  Cps_ast.program -> Cps_ast.program
val count_occurrences :
  Cps_ast.var -> Cps_ast.term -> int
val cps_contains_error : Cps_ast.term -> bool
val count_contapp_uses :
  Cps_ast.cont -> Cps_ast.term -> int
val count_primapp_uses :
  Cps_ast.cont -> Cps_ast.term -> int
val eliminate_not : Cps_ast.term -> Cps_ast.term
val find_contapp_args :
  Cps_ast.cont ->
  Cps_ast.term -> Cps_ast.term list option
val cont_inline_is_safe :
  Cps_ast.cont ->
  Cps_ast.var list ->
  Cps_ast.term -> Cps_ast.term -> bool
val shrink_term : Cps_ast.term -> Cps_ast.term
val substitute_cont_app :
  Cps_ast.cont -> Cps_ast.term -> Cps_ast.term
val inline_cont :
  Cps_ast.cont ->
  Cps_ast.var list ->
  Cps_ast.term -> Cps_ast.term -> Cps_ast.term
val shrink_fixpoint : Cps_ast.term -> Cps_ast.term
val optimize_at_level :
  Cabol_common.Optimization_level.t ->
  Cps_ast.program -> Cps_ast.program
