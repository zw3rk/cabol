(** CBL-88 fixed-width ledger-field checks over a desugared program:
    ADDENDUM 12(8) txid rule and ADDENDUM 12(1) fixed-width hash,
    policy and token-name slots. [validate] records every violation
    during the walk and raises [Transform_error.Error] (CBL-88
    [StringRule]) for the refusal with the smallest source position
    (line, then column; ties keep recording order), mirroring the
    legacy lowering's deferred raise. No-op off the Cardano target.
    [Source_checks.validate] runs this last. *)
val validate : Cabol_common.Ast.program -> unit
