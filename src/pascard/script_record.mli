(** The script argument as a record — residual compile route. See
    [Script_record] in {!Lower} for the plan this serves and
    [Cabol_backend.Residual_sc_fragment] for the composable legs. Serves
    both the m7 record surface and the m8 narrowing surface; [gated]
    selects the latter's [declare_purpose] wrap, which makes the narrowed
    variant the S-02 gate. *)

val compile :
  purpose:Cabol_kernel.Script_context.purpose ->
  target:Ast.target_version ->
  redeemer:Ast.script_redeemer ->
  gated:bool ->
  signer:Lower.bound_operand ->
  validity:Lower.bound_operand ->
  unit ->
  Cabol_backend.Compile.compile_outcome
