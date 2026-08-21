(** Canonical FC01 live teaching-ScriptContext residual.

    The datum values are explicit compile-time teaching specialization.  The
    output rows and validity lower bound are decoded from the supplied
    ScriptContext Data by the residual artifact at evaluation time. *)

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
val plan : compiled -> plan
val cps_program : compiled -> Cabol_cps.Cps_ast.program
val input : compiled -> Cabol_backend.Backend_input.t
val artifact : compiled -> Cabol_backend.Backend_artifacts.t
val evaluate : compiled -> Cabol_uplc.Uplc_ast.data -> Cabol_backend.Eval_reference.t

val string_of_error : Typed.error -> string
