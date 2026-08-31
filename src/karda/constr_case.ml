(** Constr-case programs: declared Constr tags/arities + [on] arms on the
    Narrowing surface.

    Semantics live in private {!Constr_case_impl}. Owning Source Map [file]
    stamping via [compile_for_output] is not part of the installed public API. *)

let owns = Constr_case_impl.owns
let try_compile = Constr_case_impl.try_compile
let compile = Constr_case_impl.compile
let outcome_of_error = Constr_case_impl.outcome_of_error
