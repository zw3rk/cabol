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

(** Additive: stamp Source Map v3 [file] to [output_file] instead of
    [path ^ ".uplc"]. *)
val compile_plan_for_output :
  path:string ->
  output_file:string ->
  name:string ->
  plan ->
  Cabol_backend.Compile.compile_outcome
