(** Code generator from CPS AST to UPLC AST *)

(** [generate cps_term] transforms a CPS term into a UPLC term.
    This function handles the translation from the CPS representation
    to the lower-level UPLC representation suitable for execution
    on the Cardano blockchain. *)
val generate : Cabol_cps.Cps_ast.term -> Uplc_ast.term

(** [generate_program cps_term] generates a complete UPLC program
    from a CPS term by wrapping it with appropriate version information. *)
val generate_program : Cabol_cps.Cps_ast.term -> Uplc_ast.program

(** [generate_validator_program params body] generates a UPLC validator program
    with the specified parameters. If params is empty, generates a parameterless
    script. *)
val generate_validator_program : string list -> Cabol_cps.Cps_ast.term -> Uplc_ast.program