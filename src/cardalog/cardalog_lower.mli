(** CardaLog lowering: a checked program to [Cabol_backend.Cardano_ir.program].

    The lowering is compositional over the Horn-clause structure; no policy
    shape is recognised. The decisions it takes:

    - [:- data] functors become [TRecord] / [TVariant] values; head
      patterns and [=] destructure them (variant arms via
      [EMatchVariant], records via [EProject]) or compare structurally.
    - A body in a {e committed} position (the entry clause and the clauses
      of a called predicate whose clauses are exclusive by head pattern)
      is a sequence of [ERequire]s, so a reject names the goal that failed
      (located [CIR] debug labels). Elsewhere (disjunction, negation,
      predicates with overlapping clauses) a goal is a [TBool] test and a
      predicate is a [TBool] helper function: a predicate holds when any of
      its clauses holds.
    - A predicate with one output argument is a det helper function
      returning it.
    - [sum_all/3] and [count_all/3] are single-pass [EFold]s over a ledger
      collection. The generator's index argument is the 0-based fold index,
      so two byte-identical outputs are two elements.
    - [count_all(_, (tx_output(Tx, _, O), F...), 1)] immediately followed by
      the same selection as an existential is one [EFindUnique].
    - Any other generator used as a goal is an existential: an [EFold]
      that holds when some element satisfies the rest of the clause. *)

val to_program :
  ?check_policy:Cabol_backend.Cardano_ir.check_policy ->
  Cardalog_check.analysis ->
  (Cabol_backend.Cardano_ir.program, Cabol_backend.Diagnostic.t list) result
