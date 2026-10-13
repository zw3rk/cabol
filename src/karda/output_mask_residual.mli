(** Fixture-only K3c output-mask residual bridge.

    This is not live ScriptContext/CPS route integration, full FC01, value
    conservation, or a cost claim. The host preserves every fixture row and
    projects only lovelace into tagged residual pairs. K3c Reference sums full
    [Value.t] values; differential acceptance intentionally compares only the
    summed lovelace projection with the threshold, so non-ADA assets do not
    affect the decision. *)

type output = {
  address : Cabol_kernel.Credential.address;
  value : Cabol_kernel.Value.t;
}

type fixture = output list

type checked_plan

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

type artifact = {
  checked : checked_plan;
  pairs : (int * int) list;
  cps_program : Cabol_cps.Cps_ast.program;
  input : Cabol_backend.Backend_input.t;
  outcome : Cabol_backend.Compile.compile_outcome;
}

val lower_source :
  guard_id:string ->
  source_guard:string ->
  maximum:Z.t ->
  string ->
  (checked_plan, error) result

val checked_program : checked_plan -> Typed.checked_program
val array_plan : checked_plan -> Array_ir.plan
val source_span : checked_plan -> Syntax.span
val max_bulk_residual_n : int

val prepare_pairs :
  checked_plan ->
  target:Cabol_kernel.Types.Pub_key_hash.t ->
  fixture ->
  ((int * int) list, error) result

(** Evaluate the exact K3c Array IR and retain its full [Value.t] result. *)
val eval_plan :
  checked_plan ->
  target:Cabol_kernel.Types.Pub_key_hash.t ->
  fixture ->
  (Reference.program_result, error) result

(** Compare the lovelace projection of the full reference [paid] Value with
    the non-negative, host-[int]-representable fixture threshold. *)
val eval_reference :
  checked_plan ->
  target:Cabol_kernel.Types.Pub_key_hash.t ->
  threshold:Z.t ->
  fixture ->
  (bool, error) result

val compile :
  ?config:Cabol_backend.Backend_config.t ->
  path:string ->
  checked:checked_plan ->
  target:Cabol_kernel.Types.Pub_key_hash.t ->
  threshold:Z.t ->
  fixture ->
  reject_message:string ->
  (artifact, error) result

(** [compile] with an explicit optimization request for this call. *)
val compile_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  path:string ->
  checked:checked_plan ->
  target:Cabol_kernel.Types.Pub_key_hash.t ->
  threshold:Z.t ->
  fixture ->
  reject_message:string ->
  (artifact, error) result

(** Evaluate the compiled fixture residual with the uncosted BE-009 evaluator. *)
val eval_residual :
  artifact ->
  (Cabol_backend.Eval_reference.t, error) result

val string_of_error : error -> string
