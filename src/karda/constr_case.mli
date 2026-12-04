(** Constr-case programs: declared Constr tags/arities + [on] arms on the
    Narrowing surface. The constr-case compile route is retired (ADDENDUM
    12): [owns] survives only as the retired-surface classifier. *)

val owns : Narrowing.split -> bool
