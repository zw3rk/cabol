(** Shared test runner: compiles once (the caller supplies backend
    artifacts from the real pipeline), then evaluates every inline
    unit test and property against the actual compiled UPLC.

    Evaluation is in-tree [Eval_reference] by default, or external
    [pluc] with [config.pluc]. Properties draw cases from a
    splitmix64 PRNG seeded by [config.seed]; on the first failing
    case the integrated rose tree is shrunk greedily (first failing
    child wins) for at most [config.max_shrinks] evaluations, and
    the minimal counterexample is reported with the exact seed,
    case index and shrink-step count. *)

open Cabol_backend
open Test_spec

type config = {
  cases : int; (** property cases per property (default 100) *)
  seed : int64; (** deterministic PRNG seed *)
  max_shrinks : int; (** shrink evaluation budget (default 500) *)
  pluc : bool; (** evaluate through external pluc *)
}

val default_config : config

type verdict = {
  accepted : bool;
  unsupported : string option;
  (** [true] only when evaluation itself could not run (external
      [pluc] crashed / produced no verdict) — distinguished from a
      genuine validator [Reject] verdict (Wave P0). *)
  infra_failed : bool;
  cpu : int option;
  mem : int option;
  budget_source : string; (** "pluc" | "reference-steps" | "none" *)
}

type outcome =
  | Pass
  | Fail of {
      case_index : int option;
      shrunk_steps : int;
      counterexample : (string * literal) list;
      verdict : verdict;
      detail : string;
    }

type case_result = { name : string; outcome : outcome }

type result = {
  cases_passed : int;
  cases_failed : int;
  results : case_result list;
}

(** Defaults for fields a test does not mention: the datum
    beneficiary is the all-zero hash and also the default
    signatory, the deadline is [1000], validity is
    [[2000, 2_002_000)], one output pays [100] lovelace to the
    beneficiary, the redeemer is [I 0], and the fee is [0]. *)
val context_of_env : (string * literal) list -> Plutus_gen.script_context

val run : lang -> Backend_artifacts.t -> spec -> config -> result

val expect_met : expectation -> verdict -> bool
(** Whether a verdict satisfies an EXPECT. [Reject] passes only on a
    genuine rejection: step exhaustion / infrastructure failure never
    passes. *)

val pp_verdict : verdict -> string

val summary_lines : lang -> config -> result -> string list
(** Human report: one ok/not-ok line per test, with seed, case
    index, shrink count, minimal counterexample in source syntax,
    verdict and budget on failure. *)
