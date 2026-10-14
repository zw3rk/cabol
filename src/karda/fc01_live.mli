(** Canonical FC01 live teaching-ScriptContext residual.

    The source reads [datum.beneficiary], [datum.amount] and
    [datum.deadline], and the residual reads the DEADLINE from the locked
    output's datum ([Constr 0 [B beneficiary; I amount; I deadline]]) the
    same way -- none of them is baked from the CLI.  The output rows and
    validity lower bound are decoded from the supplied ScriptContext Data by
    the residual artifact at evaluation time.  The optional specialization is
    probe/compatibility only and is guarded by
    {!cross_validate_specialization}, which probes the compiled artifact
    against a context whose datum carries the stated specialization and
    refuses (KARD-E2429) when the artifact would reject it. *)

type specialization = {
  beneficiary : Cabol_kernel.Types.Pub_key_hash.t;
  minimum : Z.t;
  deadline : Z.t;
}

type plan
type compiled

val lower_source :
  path:string -> guard_id:string -> ?maximum:Z.t ->
  specialization:specialization -> string -> (plan, Typed.error) result

val array_plan : plan -> Array_ir.plan
val checked_program : plan -> Typed.checked_program
val specialization : plan -> specialization
val source : plan -> string
val path : plan -> string
val guard_id : plan -> string
val maximum : plan -> Z.t option

val compile : plan -> (compiled, Typed.error) result

(** [compile] with an explicit optimization request for this call. *)
val compile_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  plan -> (compiled, Typed.error) result
val plan : compiled -> plan
val cps_program : compiled -> Cabol_cps.Cps_ast.program
val input : compiled -> Cabol_backend.Backend_input.t
val artifact : compiled -> Cabol_backend.Backend_artifacts.t
val evaluate : compiled -> Cabol_uplc.Uplc_ast.data -> Cabol_backend.Eval_reference.t

(** The teaching Spending context the compiled artifact is probed against:
    the stated specialization as the locked datum, one output paying the
    stated beneficiary exactly the stated minimum, and the validity lower
    bound at the stated deadline. Exposed so the guard itself is testable
    against deliberately mismatched specializations. *)
val probe_context : plan -> Cabol_uplc.Uplc_ast.data

(** Refuse (located KARD-E2429) an artifact that does not accept the probe
    context built from [plan]'s specialization: the compile-time values and
    the program disagree, and shipping that artifact would bake a
    confidently wrong check. Every successful {!compile} runs this check;
    exporting it lets tests exercise the refusal path directly. *)
val cross_validate_specialization :
  plan -> Cabol_backend.Backend_artifacts.t -> (unit, Typed.error) result

val string_of_error : Typed.error -> string
