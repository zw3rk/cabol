(** Test-only source-associated canonical FC05 recovery vault.

    This module is intentionally narrower than the general PasCard compiler:
    its only admission route is the strict Menhir-to-located-surface bridge,
    and its only backend route is the shared residual ScriptContext fragment. *)

type specialization = {
  beneficiary : Cabol_kernel.Types.Pub_key_hash.t;
  custodian : Cabol_kernel.Types.Pub_key_hash.t;
  deadline : Cabol_kernel.Types.Posix_time.t;
  minimum_payout : Cabol_kernel.Types.Lovelace.t;
}

type plan = private {
  path : string;
  source : string;
  typed : Pascore.program;
  specialization : specialization;
  action_tags : (string * int) list;
}

type artifact = private {
  backend : Cabol_backend.Backend_artifacts.t;
  pretty_uplc_bytes : int;
  compact_uplc_bytes : int option;
  source_map_locs : Cabol_backend.Backend_input.source_map_locs;
  source_map_bytes : int;
  fingerprint : string;
}

type compiled = private { plan : plan; artifact : artifact }

type source_site_status = Mapped | Retained_but_unemitted

type source_site = {
  stable_name : string;
  loc : Cabol_common.Ast.loc;
  status : source_site_status;
}

type byte_measurement =
  private Measured_bytes of int
  | Unavailable_bytes of string

type cost_measurement =
  private Measured_cost of { cpu : int; memory : int }
  | Unavailable_cost of string

type measurement_evidence = private {
  build_fingerprint : string;
  flat_bytes : byte_measurement;
  double_cbor_bytes : byte_measurement;
  claim_cost : cost_measurement;
  cancel_cost : cost_measurement;
}

val canonical_source : specialization -> (string, string) result
val build : ?path:string -> specialization -> (plan, string) result
val format : plan -> (string, string) result
val compile : ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?output_file:string -> plan -> (compiled, string) result
val compile_source : ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?path:string -> specialization -> (compiled, string) result
val compile_checked_source : ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?path:string -> string -> (compiled, string) result
val evaluate_artifact : artifact -> Cabol_uplc.Uplc_ast.data -> Cabol_backend.Eval_reference.t
val evaluate : compiled -> Cabol_uplc.Uplc_ast.data -> Cabol_backend.Eval_reference.t
val source_map_evidence : artifact -> (source_site list, string) result

(** Test-only pure source-map classification seam. *)
module For_test : sig
  val source_map_evidence :
    string ->
    (string * Cabol_common.Ast.loc) list ->
    (source_site list, string) result
end

val measure_artifact :
  ?command:string ->
  ?timeout_seconds:float ->
  artifact ->
  claim_data:Cabol_uplc.Uplc_ast.data ->
  cancel_data:Cabol_uplc.Uplc_ast.data -> measurement_evidence
val error_of_bridge : Surface_bridge.error -> string
