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

(** Like [compile], but threads source path / text for residual source-map
    sites (OX-E10). Additive. Pre-review public signature — span fallback
    is line 1; prefer [compile_with_source_located] when a parsed [plutus]
    primary is available. *)
val compile_with_source :
  purpose:Cabol_kernel.Script_context.purpose ->
  target:Ast.target_version ->
  redeemer:Ast.script_redeemer ->
  gated:bool ->
  signer:Lower.bound_operand ->
  validity:Lower.bound_operand ->
  filename:string ->
  output_file:string ->
  source:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** Additive located seam: refuse V1/V2 with [BE-E011] at the supplied
    parsed [plutus] primary (never rescanned from raw source). *)
val compile_with_source_located :
  purpose:Cabol_kernel.Script_context.purpose ->
  target:Ast.target_version ->
  redeemer:Ast.script_redeemer ->
  gated:bool ->
  signer:Lower.bound_operand ->
  validity:Lower.bound_operand ->
  filename:string ->
  output_file:string ->
  source:string ->
  plutus_primary:Cabol_backend.Diagnostic.loc ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** Build the residual fragment and report lowering diagnostics without
    backend emit. Additive. Pre-review public signature. *)
val check_with_source :
  purpose:Cabol_kernel.Script_context.purpose ->
  target:Ast.target_version ->
  redeemer:Ast.script_redeemer ->
  gated:bool ->
  signer:Lower.bound_operand ->
  validity:Lower.bound_operand ->
  filename:string ->
  output_file:string ->
  source:string ->
  unit ->
  Cabol_backend.Diagnostic.t list

(** Additive located check seam — same [plutus_primary] contract as
    [compile_with_source_located]. *)
val check_with_source_located :
  purpose:Cabol_kernel.Script_context.purpose ->
  target:Ast.target_version ->
  redeemer:Ast.script_redeemer ->
  gated:bool ->
  signer:Lower.bound_operand ->
  validity:Lower.bound_operand ->
  filename:string ->
  output_file:string ->
  source:string ->
  plutus_primary:Cabol_backend.Diagnostic.loc ->
  unit ->
  Cabol_backend.Diagnostic.t list
