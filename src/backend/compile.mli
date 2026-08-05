(** Pure Cardano UPLC backend service entry point.

    Effect boundary: no external process, no costing, no evaluation.
    See PROGRAMME-PLAN §2.2 and [lode/language-family/m1/M1-BRIEF.md]. *)

type compile_outcome = {
  artifacts : Backend_artifacts.t option;
  diagnostics : Diagnostic.t list;
  (** Always populated; may contain warnings even when [artifacts] is [Some]. *)
}

(** Compile a CPS program to UPLC artifacts.

    Invariant (BE-006): [artifacts = None] iff [diagnostics] contains at
    least one [Error]-severity entry; artifacts are never partial. *)
val compile_from_cps :
  Backend_config.t -> Backend_input.t -> compile_outcome
