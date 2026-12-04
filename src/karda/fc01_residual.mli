(** Bounded, fixture-only FC01 residual bridge.

    [validity_from] is a finite, already-normalized scalar.  The convention
    is inclusive lower-bound unlock: [datum.deadline <= validity_from]
    accepts equality and later lower bounds.  Optional/unbounded intervals,
    live ScriptContext decoding, and full multiasset Value conservation are
    outside this slice. *)

type output = {
  address : Cabol_kernel.Credential.address;
  value : Cabol_kernel.Value.t;
}

type fixture = {
  outputs : output list;
  datum_amount : Z.t;
  datum_deadline : Z.t;
  validity_from : Z.t;
}

type checked_plan
type error = Typed.error

type artifact

val string_of_error : error -> string
val checked_program : checked_plan -> Typed.checked_program
val array_plan : checked_plan -> Array_ir.plan
val source_span : checked_plan -> Syntax.span
val checked : artifact -> checked_plan
val target : artifact -> Cabol_kernel.Types.Pub_key_hash.t
val pairs : artifact -> (int * int) list
val fixture : artifact -> fixture
val cps_program : artifact -> Cabol_cps.Cps_ast.program
val input : artifact -> Cabol_backend.Backend_input.t
val outcome : artifact -> Cabol_backend.Compile.compile_outcome

val lower_source :
  guard_id:string -> source_guard:string -> maximum:Z.t -> string ->
  (checked_plan, error) result

val eval_reference :
  checked_plan ->
  target:Cabol_kernel.Types.Pub_key_hash.t ->
  fixture ->
  (Reference.program_result, error) result

val eval_array_ir :
  checked_plan ->
  target:Cabol_kernel.Types.Pub_key_hash.t ->
  fixture ->
  (Reference.program_result, error) result

val compile :
  ?config:Cabol_backend.Backend_config.t ->
  path:string ->
  checked:checked_plan ->
  target:Cabol_kernel.Types.Pub_key_hash.t ->
  fixture ->
  (artifact, error) result

(** [compile] with an explicit optimization request for this call. *)
val compile_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  path:string ->
  checked:checked_plan ->
  target:Cabol_kernel.Types.Pub_key_hash.t ->
  fixture ->
  (artifact, error) result

val eval_residual :
  artifact -> (Cabol_backend.Eval_reference.t, error) result
