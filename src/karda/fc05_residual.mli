(** FC05's bounded claim/cancel fixture residual bridge. *)

type output = {
  address : Cabol_kernel.Credential.address;
  value : Cabol_kernel.Value.t;
}

type fixture = {
  outputs : output list;
  signers : Cabol_kernel.Types.Pub_key_hash.t list;
  beneficiary : Cabol_kernel.Types.Pub_key_hash.t;
  custodian : Cabol_kernel.Types.Pub_key_hash.t;
  amount : Z.t;
  deadline : Z.t;
  validity_from : Z.t;
  action : string;
}

type checked_plan = Fc05.checked_plan
type error = Typed.error
type artifact

val lower_source :
  output_guard_id:string ->
  signer_guard_id:string ->
  output_source:string ->
  signer_source:string ->
  output_maximum:Z.t ->
  signer_maximum:Z.t ->
  string ->
  (checked_plan, error) result

val checked : artifact -> checked_plan
val array_plan : artifact -> Array_ir.plan
val source_span : artifact -> Syntax.span
val fixture : artifact -> fixture
val output_pairs : artifact -> (int * int) list
val signer_pairs : artifact -> (int * int) list
val action_tag : artifact -> int
val cps_program : artifact -> Cabol_cps.Cps_ast.program
val input : artifact -> Cabol_backend.Backend_input.t
val outcome : artifact -> Cabol_backend.Compile.compile_outcome
val string_of_error : error -> string

val checked_bound : checked_plan -> string -> Typed.bound
(** Bound declared for the named flagship array binding ("credentials" or
    "signers"). Any other name raises [Invalid_argument]: the FC05 plan
    always declares exactly these two, so a miss is a broken internal
    invariant, never a defaultable case (DEF-J-09 seam, exported for the
    lane's regression suite). *)

val eval_reference : checked_plan -> fixture ->
  (Reference.program_result, error) result
val eval_array_ir : checked_plan -> fixture ->
  (Reference.program_result, error) result

val compile :
  ?config:Cabol_backend.Backend_config.t ->
  path:string ->
  checked:checked_plan ->
  fixture ->
  (artifact, error) result

(** [compile] with an explicit optimization request for this call. *)
val compile_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  path:string ->
  checked:checked_plan ->
  fixture ->
  (artifact, error) result

val eval_residual : artifact ->
  (Cabol_backend.Eval_reference.t, error) result
