(** The script argument as a record — residual compile route. See
    [Script_record] in {!Lower} for the plan this serves and
    [Cabol_backend.Residual_sc_fragment] for the composable legs. *)

val compile :
  purpose:Cabol_kernel.Script_context.purpose ->
  target:Ast.target_version ->
  redeemer:Ast.script_redeemer ->
  signer:Lower.bound_operand ->
  validity:Lower.bound_operand ->
  unit ->
  Cabol_backend.Compile.compile_outcome
