(** Generic Array-IR → Residual_sc_fragment fusion for minting idioms. *)

type plan
type compiled

(** Lower without inventing an Input/Asset walk bound. Omit [maximum] unless
    the source itself declares one (unbounded fragment walks). *)
val lower_source :
  path:string ->
  guard_id:string ->
  ?maximum:Z.t ->
  string ->
  (plan, Typed.error) result

val compile : plan -> (compiled, Typed.error) result

(** [compile] with an explicit optimization request for this call. *)
val compile_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  plan -> (compiled, Typed.error) result

val array_plan : plan -> Array_ir.plan
val checked_program : plan -> Typed.checked_program
val source : plan -> string
val path : plan -> string
val artifact : compiled -> Cabol_backend.Backend_artifacts.t
val plan : compiled -> plan

val string_of_error : Typed.error -> string

(** [true] when minting-array schema check, {!Array_ir.lower_program}, and
    idiom fuse all succeed for [program]. Used for Surface ownership of
    authority-only (and other fusible) programs that do not mention
    minting-only projections. *)
val recognises_program :
  ?guard_id:string -> ?maximum:Z.t -> Syntax.program -> bool

(** [true] when {!Family_policy.recognise} declines the source. *)
val family_policy_declines : string -> bool
