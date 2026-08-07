(** Wave-6 residual SC predicates (observational BE-009). *)

val eval_validity_lower_ok :
  deadline:int ->
  Cabol_uplc.Uplc_ast.data ->
  Compile.compile_outcome * Eval_reference.t

val eval_vault_deadline_eq :
  deadline:int ->
  Cabol_uplc.Uplc_ast.data ->
  Compile.compile_outcome * Eval_reference.t

val eval_signer_head_eq :
  pkh:string ->
  Cabol_uplc.Uplc_ast.data ->
  Compile.compile_outcome * Eval_reference.t

val eval_first_out_paid_ge :
  addr:string ->
  need:int ->
  Cabol_uplc.Uplc_ast.data ->
  Compile.compile_outcome * Eval_reference.t
