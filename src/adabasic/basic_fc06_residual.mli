(** FC06 HTLC family residual compiler: checked CONTRACT envelope, frozen
    hashlock/refund policy injection, residual artifacts. *)

type validator = Claim | Refund
type error = Syntax.error
type compiled

val error_to_string : error -> string

(** [compile_claim_source] compiles the [FamilyHashlock] Claim validator:
    sha256(redeemer) = [digest] and [buyer] signed. The digest is the frozen
    hashlock (32 bytes); the hash is computed on chain. *)
val compile_claim_source :
  filename:string ->
  source:string ->
  buyer:bytes ->
  digest:bytes ->
  (compiled, error) result

(** [compile_claim_source] with an explicit optimization request for this call (None = as before). *)
val compile_claim_source_with :
  requested_optimization:Cabol_common.Optimization_level.t option ->
  filename:string ->
  source:string ->
  buyer:bytes ->
  digest:bytes ->
  (compiled, error) result

(** [compile_refund_source] compiles the [FamilyHashlockRefund] Refund
    validator: the validity lower bound must reach [deadline] and [seller]
    must have signed. *)
val compile_refund_source :
  filename:string ->
  source:string ->
  seller:bytes ->
  deadline:Z.t ->
  (compiled, error) result

(** [compile_refund_source] with an explicit optimization request for this call (None = as before). *)
val compile_refund_source_with :
  requested_optimization:Cabol_common.Optimization_level.t option ->
  filename:string ->
  source:string ->
  seller:bytes ->
  deadline:Z.t ->
  (compiled, error) result

val compile_outcome : compiled -> Cabol_backend.Compile.compile_outcome

val evaluate_data :
  compiled ->
  Cabol_uplc.Uplc_ast.data ->
  (Cabol_backend.Eval_reference.t, error) result
