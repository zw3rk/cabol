(** Internal, default-off elapsed instrumentation for the Cardano
    compile path. See [phase_timings.ml] for the contract. *)

type phase =
  | Parse
  | Validate
  | Transform
  | Field_analysis
  | Binding_locations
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

(** [with_pass ~round name body] times one optimizer pass when
    [CABOL_PHASE_TIMINGS=1]: it emits
    [cardano-pass <name> round=<round> wall=<s> cpu=<s>] after the body.
    [name] must be a fixed pass name from the compiler source. [cpu] is
    process CPU time ([Sys.time]), which stays comparable on a loaded host.
    Disabled: calls [body] with no clock or output work. *)
val with_pass : round:int -> string -> (unit -> 'a) -> 'a

(** [note_size ~round name nodes] emits
    [cardano-pass-size <name> round=<round> nodes=<nodes>] when enabled. *)
val note_size : round:int -> string -> int -> unit
