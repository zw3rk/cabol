(** Elaboration and lowering of one validator to the shared compositional
    IR (see [basic_lower.ml] for the SSA / join / fold / specialisation
    rules). Fails with located [ABAS-E22xx..E24xx] diagnostics. *)

val lower_validator :
  Basic_check.genv ->
  Basic_check.validator ->
  (Cabol_backend.Cardano_ir.program, Cabol_backend.Diagnostic.t list) result
