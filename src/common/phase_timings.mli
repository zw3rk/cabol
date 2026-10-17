(** Internal, default-off elapsed instrumentation for the Cardano
    compile path. See [phase_timings.ml] for the contract. *)

type phase =
  | Parse
  | Validate
  | Transform
  | Field_analysis
  | Cps_optimize
  | Cps_wf
  | Codegen
  | Uplc_pre_validate
  | Uplc_optimize
  | Uplc_post_validate
  | Semantic_validate
  | Print

val label : phase -> string
val enabled : unit -> bool
val with_phase : phase -> (unit -> 'a) -> 'a
