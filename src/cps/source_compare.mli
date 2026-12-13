(** CBL-66/CBL-67 condition-type refusals over the desugared source
    program (Cardano target only): a non-Bool definite-kind operand in
    a Bool condition position (CBL-66), a proven alphanumeric/numeric
    or Data mixed comparison (CBL-67), a Bool/UTXO-reference comparison
    against a non-matching kind (CBL-67 extension), and a condition
    name whose parent kind mismatches its VALUE kind (CBL-67). Raises
    [Transform_error.Error] ([StringRule]) with the legacy lowering's
    exact diagnostics and locations. Unproven ([Unknown]) operands
    stay lenient. *)
val validate : Cabol_common.Ast.program -> unit
