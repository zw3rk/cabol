(** Canonical FC03 live teaching-ScriptContext residual.

    The ordinary Karda source is parsed, checked, lowered to the canonical
    Array IR, and strictly extracted before the shared residual fragment is
    built.  The fragment decodes the live teaching ScriptContext; it does not
    represent ledger-complete credentials, addresses, datums, or redeemers. *)

type plan
type compiled

val lower_source :
  path:string -> guard_id:string -> ?maximum:Z.t -> string ->
  (plan, Typed.error) result

val array_plan : plan -> Array_ir.plan
val checked_program : plan -> Typed.checked_program
val authorized : plan -> string list
val threshold : plan -> Z.t
val require_message : plan -> string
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

val string_of_error : Typed.error -> string
