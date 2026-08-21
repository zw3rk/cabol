(** Canonical FC05 live claim/cancel teaching residual.

    The module retains the checked ordinary Karda plan, but the compiled
    residual is deliberately a small teaching ScriptContext specialization.
    It does not claim ledger-complete Address, Value, datum/redeemer, interval,
    or deployment semantics. *)

type specialization = {
  beneficiary : Cabol_kernel.Types.Pub_key_hash.t;
  custodian : Cabol_kernel.Types.Pub_key_hash.t;
  minimum : Z.t;
  deadline : Z.t;
}

type plan
type compiled
type error = Typed.error

val lower_source :
  path:string ->
  output_guard_id:string ->
  signer_guard_id:string ->
  ?output_maximum:Z.t ->
  ?signer_maximum:Z.t ->
  specialization:specialization ->
  string ->
  (plan, error) result

val array_plan : plan -> Array_ir.plan
val checked_program : plan -> Typed.checked_program
val specialization : plan -> specialization
val action_tags : plan -> (string * int) list
val source : plan -> string
val path : plan -> string
val output_guard_id : plan -> string
val signer_guard_id : plan -> string
val output_maximum : plan -> Z.t option
val signer_maximum : plan -> Z.t option

val compile : plan -> (compiled, error) result
val plan : compiled -> plan
val cps_program : compiled -> Cabol_cps.Cps_ast.program
val input : compiled -> Cabol_backend.Backend_input.t
val artifact : compiled -> Cabol_backend.Backend_artifacts.t
val evaluate : compiled -> Cabol_uplc.Uplc_ast.data -> Cabol_backend.Eval_reference.t
val string_of_error : error -> string
