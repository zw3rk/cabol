(** Pure Cardano UPLC backend service entry point.

    Effect boundary: no external process, no costing, no evaluation,
    no filesystem. See PROGRAMME-PLAN §2.2 and
    [lode/language-family/m1/M1-BRIEF.md].

    Sequence: acquire the shared compiler-state lock → reset per-call counters
    → admit field strategy ([BE-E010] on [TSelect] under [No_fields]) → CPS
    optimize → CPS WF → UPLC codegen → structural pre-opt → UPLC
    optimize → structural post-opt → optional semantic validate →
    print → optional source maps → artifacts → release mutex.

    Concurrent safety (interim): name/span counters are still
    process-global. [compile_from_cps] and
    [Transform.transform_program_with_locations] use the same process-wide
    lock, so a backend reset cannot interleave with a source transform or
    another backend compile. True per-call supplies are not yet implemented;
    see
    [lode/language-family/m2/glm-wave3/NAME-SUPPLY-IMPL.md]. *)

type compile_outcome = {
  artifacts : Backend_artifacts.t option;
  diagnostics : Diagnostic.t list;
  (** Always populated; may contain warnings even when [artifacts] is [Some]. *)
}

(** Hard [BE-E010] diagnostic for a single [Cps_ast.TSelect] field under
    [Backend_input.No_fields] (ADR-039). *)
val error_be_e010 :
  ?language_id:string -> field:string -> unit -> Diagnostic.t

(** Compile a CPS program to UPLC artifacts.

    Invariant (BE-006): [artifacts = None] iff [diagnostics] contains at
    least one [Error]-severity entry; artifacts are never partial.

    Thread/domain safe via serialization: concurrent callers block on a
    shared compiler-state lock for the duration of one compile. This also
    excludes concurrent CABOL AST-to-CPS transformation. Sequential identical
    [(config, input)] remain byte-deterministic.

    [requested_optimization] (absent by default) is an explicit level for
    this call only: it selects the CPS and UPLC optimization level in place
    of [config.optimization] and, when present, replaces the [BE-OPT-FORCE]
    raise of map-less residual artifacts. Omitted, the config and the force
    rule apply exactly as before. There is no ambient request state. *)
val compile_from_cps :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  Backend_config.t -> Backend_input.t -> compile_outcome
