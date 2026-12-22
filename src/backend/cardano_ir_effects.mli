(** Rewrite validated, typed IR before representation analysis. [mentions]
    tests free occurrences, respecting all IR binders. Excludes programs
    with EHalt. The flag proves every normal exit produces actual unit. *)
val specialize :
  mentions:(Cardano_ir.var -> Cardano_ir.expr -> bool) ->
  Cardano_ir.program -> Cardano_ir.program * bool

(** Tail-position [ERequire] pushdown: [ERequire] of a conjunction,
    disjunction, conditional, let, variant/list match or dispatch
    becomes unit branches that trap at the leaves, preserving exact
    evaluation order and the [TUnit] result. Applied at [-O2] and
    above, before [specialize]. *)
val pushdown_requires : Cardano_ir.program -> Cardano_ir.program
