(** Rewrite validated, typed IR before representation analysis. [mentions]
    tests free occurrences, respecting all IR binders. Excludes programs
    with EHalt. The flag proves every normal exit produces actual unit. *)
val specialize :
  mentions:(Cardano_ir.var -> Cardano_ir.expr -> bool) ->
  Cardano_ir.program -> Cardano_ir.program * bool
