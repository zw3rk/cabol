(** L-C2 bounded native authorization plan.

    Supported boundary: one nonrecursive, finite, set-semantics
    allow-minus-deny signer authorization family, completed lower-stratum
    ground NAF, specialized through the shared ScriptContext backend.  Eight
    is an example default planner bound, not a teaching overflow ceiling.
    This is not arbitrary Horn lowering,
    recursive fixpoints, general stratified Datalog, dynamic on-chain relation
    evaluation, aggregates, bag semantics, or arbitrary relation schemas. *)

(** Pre-candidate public error shape (code / span / message only). *)
type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

(** Phase ownership for structured CLI / tooling routes. Additive to [error];
    not part of the installed three-field public error record. *)
type phase =
  | Parse
  | Checked
  | Planner
  | Recursion
  | Specialization
  | Bounded_auth

type structured_error = {
  phase : phase;
  code : string;
  span : Syntax.span;
  message : string;
}

type bounds = { allow : Z.t; deny : Z.t; derived : Z.t; signatories : Z.t }

type spans = {
  finish : Syntax.span;
  allow : Syntax.span;
  deny : Syntax.span;
  naf : Syntax.span;
  signatory : Syntax.span;
  threshold : Syntax.span;
}

type t = {
  filename : string;
  source : string;
  source_fingerprint : string;
  checked_program : Checked.program;
  analysis : Cardano_relations.t;
  reference : Reference_executor.t;
  bounds : bounds;
  spans : spans;
  allow_declaration : Checked.declaration;
  deny_declaration : Checked.declaration;
  derived_declaration : Checked.declaration;
  tx_signatory : Checked.declaration;
  allow_facts : Checked.atom list;
  deny_facts : Checked.atom list;
  eligible_keys : bytes list;
  rule : Planner.rule_plan;
  scheduled_goals : Planner.scheduled_goal list;
  naf_goal : Planner.scheduled_goal;
  naf_proof : Reference_types.proof;
}

type candidate = t

val max_rows : Z.t
val max_signatories : Z.t

val error_of_structured : structured_error -> error

(** Public three-field error API (pre-candidate shape). *)
val build : ?filename:string -> string -> (candidate, error) result

(** Additive structured result carrying [phase] for Cardalog_tooling. *)
val build_structured :
  ?filename:string -> string -> (candidate, structured_error) result

module For_tooling : sig
  (** Build from one already parsed and checked authority. *)
  val build_checked_structured :
    filename:string -> source:string -> Checked.program ->
    (candidate, structured_error) result
end

val validate_candidate : candidate -> (unit, error) result
val validate : candidate -> (unit, error) result
val explain : candidate -> string
val format_error : error -> string
val string_of_error : error -> string
val format_structured_error : structured_error -> string
