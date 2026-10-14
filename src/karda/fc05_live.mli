(** Canonical FC05 live claim/cancel teaching residual.

    The module retains the checked ordinary Karda plan, but the compiled
    residual is deliberately a small teaching ScriptContext specialization.
    It does not claim ledger-complete Address, Value, datum/redeemer, interval,
    or deployment semantics.

    The source reads [datum.beneficiary], [datum.custodian], [datum.amount]
    and [datum.deadline], and the residual reads those fields from the locked
    output's datum ([Constr 0 [B beneficiary; B custodian; I amount; I
    deadline]]) the same way -- none of them is baked from the CLI. Claim
    uses beneficiary/amount/deadline; Cancel uses custodian. The optional
    specialization is probe/compatibility only and is guarded by
    {!cross_validate_specialization}, which probes the compiled artifact
    against claim and cancel contexts whose datums carry the stated
    specialization and refuses (KARD-E2459) when the artifact would reject
    either. *)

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

(** [compile] with an explicit optimization request for this call. *)
val compile_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  plan -> (compiled, error) result
val plan : compiled -> plan
val cps_program : compiled -> Cabol_cps.Cps_ast.program
val input : compiled -> Cabol_backend.Backend_input.t
val artifact : compiled -> Cabol_backend.Backend_artifacts.t
val evaluate : compiled -> Cabol_uplc.Uplc_ast.data -> Cabol_backend.Eval_reference.t

(** The teaching Spending CLAIM context the compiled artifact is probed
    against: the stated specialization as the locked datum, the redeemer at
    the claim tag, one output paying the stated beneficiary exactly the
    stated minimum, the beneficiary among the signatories, and the validity
    lower bound at the stated deadline. *)
val probe_context : plan -> Cabol_uplc.Uplc_ast.data

(** The CANCEL counterpart: the redeemer at the cancel tag and the stated
    custodian among the signatories -- the cancel branch's only check. *)
val cancel_probe_context : plan -> Cabol_uplc.Uplc_ast.data

(** Refuse (located KARD-E2459) an artifact that rejects either the claim or
    the cancel probe built from [plan]'s specialization: the compile-time
    values and the program disagree, and shipping that artifact would bake a
    confidently wrong check. Every successful {!compile} runs this check;
    exporting it lets tests exercise the refusal path directly. *)
val cross_validate_specialization :
  plan -> Cabol_backend.Backend_artifacts.t -> (unit, error) result

val string_of_error : error -> string
