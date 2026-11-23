(** Constr-case classifier: declared Constr tags/arities + [on] arms on the
    Narrowing surface.

    FAM-1 RETIREMENT (ADDENDUM 12(3)(7), lane 90 r26): the constr-case compile
    route is deleted — analysis, lowering, and output live in the removed
    compile half. Only [owns] survives, as the retired-surface classifier
    read by {!Surface} to name the KARD-SURFACE-RETIRED refusal. *)

let owns (sp : Narrowing.split) = sp.constrs <> []
