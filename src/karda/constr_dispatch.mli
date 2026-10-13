(** Neutral Constr-redeemer dispatcher for typed checked plans.

    Parameterized by datum field order, Constr tags/arities, and per-arm
    operators. Callers supply a plan already validated from typed projections
    and declared record order — this module never inspects source text. *)

module F = Cabol_backend.Residual_sc_fragment

type site = F.site
type element = F.datum_element

type field = {
  index : int;
  element : element;
  site : site;
  reject : string;
}

(** The non-redeemer side of a {!Payload_eq}: another bound field (the datum
    side) or a compile-time literal. Built only by {!Constr_case_impl}, which
    has already checked element agreement — [Datum_field] matches the
    redeemer field's element, [Int_literal] only follows a [Datum_int]
    redeemer field, [Bytes_literal] only a [Datum_bytes] one. *)
type payload_operand =
  | Datum_field of field
  | Int_literal of int
  | Bytes_literal of bytes

type op =
  | Signer_bound of { field : field; site : site; reject : string }
  | Validity_ge of { field : field; site : site; reject : string }
  | Validity_gt of { field : field; site : site; reject : string }
  | Paid_bound of {
      beneficiary : field;
      minimum : field;
      site : site;
      reject : string;
    }
  | Sha256_eq of {
      preimage : field;
      digest : field;
      site : site;
      reject : string;
    }
  | Payload_eq of {
      redeemer : field;
          (** Exactly one side of the comparison is the redeemer payload
              bind; it is normalized into this slot. *)
      operand : payload_operand;
      site : site;
      reject : string;
    }

type arm = {
  constr_tag : int;
  constr_arity : int;
  constr_site : site;
  redeemer_fields : field list;
  ops : op list;
  terminal_site : site;
  validated_program : Syntax.program;
      (** Body that passed {!Narrowing.typecheck_program} before lowering.
          A Syntax.program, not {!Typed.checked_program}. *)
}

type plan = {
  context_var : string;
  scope_id : string;
  datum_constr_tag : int;
  datum_constr_arity : int;
  datum_guard_site : site;
  datum_guard_reject : string;
  projection_site : site;
  dispatch_site : site;
  reject : string;
  arms : arm list;
}

val build_fragment : plan -> (F.fragment, F.error) result

val compile_plan :
  path:string ->
  name:string ->
  plan ->
  Cabol_backend.Compile.compile_outcome

(** [compile_plan] with an explicit optimization request for this call. *)
val compile_plan_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  path:string ->
  name:string ->
  plan ->
  Cabol_backend.Compile.compile_outcome
