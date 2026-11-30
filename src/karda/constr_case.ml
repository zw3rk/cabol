(** Constr-case programs: declared Constr tags/arities + [on] arms on the
    Narrowing surface.

    Semantics live in private {!Constr_case_impl}. Owning Source Map [file]
    stamping via [compile_for_output] is not part of the installed public API. *)

let owns = Constr_case_impl.owns
