(** Post-factor UPLC sharing (lane 43, option D).

    Runs last in the O3 pipeline, after [Optimize.factor_repeated_subtrees]:
    shares repeated UPLC subterms the factoring CEK guard strands, deciding
    on final flat bytes with an ancestor-bounded multiplicity. See the lane
    43 report (U1 design note) for the analysis. *)

(** O3-only post-factor sharing. [CABOL_DEBUG_UPLC_DISABLE=postshare]
    disables it (output then equals the pre-lane-43 bytes). O0/O1/O2
    output is unchanged. [~is_z] recognizes the Z fixpoint combinator
    (the sanctioned loop form); argument-position lambdas under any
    other call head refuse.

    Precondition: binders are globally unique (no complete name bound
    twice), as [Structural_validator] guarantees pre-opt in the
    pipeline. Terms violating it — including any inner lambda
    rebinding an outer or prelude name — are returned unchanged. *)

val share_post_factor : is_z:(Uplc_ast.term -> bool) -> Uplc_ast.term -> Uplc_ast.term
