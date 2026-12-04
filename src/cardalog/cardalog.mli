(** CardaLog frontend package — prototype track (Gate 4 skeleton).

    Vertical smoke only: hand-built CPS via [Cabol_backend.Cps_builder] under
    [Backend_input.No_fields], then [Compile.compile_from_cps]. No surface
    syntax, no product semantics, no field selection. *)

(** Language id stamped into [Backend_input] / [Backend_config]. *)
val language_id : string

(** Frontend version string for this skeleton. *)
val language_version : string

(** Minimal always-accept CPS program used by the smoke path. *)
val smoke_program : unit -> Cabol_cps.Cps_ast.program

(** Build a [Backend_input.t] for smoke (defaults: [No_fields], purpose
    [Some Script_context.Spending]). *)
val make_input :
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  Cabol_cps.Cps_ast.program ->
  Cabol_backend.Backend_input.t

(** Default-ish [Backend_config.t] for CardaLog smoke runs. *)
val default_config : unit -> Cabol_backend.Backend_config.t

(** Compile the smoke program via [Compile.compile_from_cps].

    Success means [artifacts = Some _] and no [Error] diagnostics
    (warnings are allowed). *)
val compile_smoke :
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** Additive located Horn syntax. This module is intentionally not connected
    to [Surface] or the RelCore compilation paths. *)
module Syntax : module type of Syntax

(** L46 (defect campaign 2026-09-13): the facade's own header promises
    "smoke vertical path + ground fact store + RelCore + Surface", but these
    aliases were not exported by this interface — dead names inside the
    module. They are now exported honestly so the documented facade is the
    real one. *)

(** Ground fact store (W7): pure string-typed facts for host-side
    projections. *)
module Facts : module type of Facts

(** RelCore residual facts/compilation, including the L5 pluc cost
    measurement helpers. *)
module RelCore : module type of Relcore

(** The residual SC reference model (facts + W8/W11 surface model). *)
module Residual_sc : module type of Residual_sc

(** The typed family port portfolio. Exported (DEF-K-01, defect packet
    2026-09-27) so the lane regression tests can observe the helper-DAG
    unfold seam directly; its surface is fixed by [family_ports.mli]. *)
module Family_ports : module type of Family_ports

(** The W8…W11 line-oriented policy/explain surface the [cardalog] CLI
    drives (parse, cardano-policy legs, narrowing-header routing). *)
module Surface : module type of Surface

(** Non-goal registry: the refusal codes and messages for out-of-bounds
    programs (unbounded recursion, dynamic database, …). *)
module Nongoal : module type of Nongoal

(** Additive typed Horn IR. [Checked.check_program] retains source-order
    safety; [Checked.check_declarative_program] is the normal source-pipeline
    checker before [Planner.plan]. *)
module Checked : module type of Checked

(** Pure finite catalog of extensional ground facts. *)
module Fact_catalog : module type of Fact_catalog

(** Pure C3c finite dependency/stratification and mode planner. The normal
    source pipeline is [Syntax.parse] -> declarative [Checked] -> [Planner]. *)
module Planner : module type of Planner

(** C4a Cardano transaction relation registry and external ledger-origin
    fixture analysis. *)
module Cardano_relations : module type of Cardano_relations

(** C4b scheduled positive Set rules, provenance, lookup, and concrete observed-call determinism. *)
module Reference_executor : module type of Reference_executor
module Reference_types : module type of Reference_types

(** L-C2 finite authorization specialization.  It is intentionally bounded to
    one nonrecursive set-semantics allow-minus-deny family with completed
    lower-stratum ground NAF and max eight rows; it is not general Horn or
    Datalog lowering. *)
module Bounded_auth_plan : module type of Bounded_auth_plan
module Bounded_auth_cps : module type of Bounded_auth_cps

(** C4f exact FC03 fixture-residual plan and CPS/backend bridge. *)
module Fc03_fixture_plan : module type of Fc03_fixture_plan
module Fc03_fixture_cps : module type of Fc03_fixture_cps

(** C4i canonical FC01 typed-plan rebuild and attributed live ScriptContext residual. *)
module Fc01_live_plan : module type of Fc01_live_plan
module Fc01_live_cps : module type of Fc01_live_cps

(** C4j canonical native FC05 cancel authority and live signer residual. *)
module Fc05_cancel_plan : module type of Fc05_cancel_plan
module Fc05_cancel_cps : module type of Fc05_cancel_cps
(* C5 claim is a separate non-dispatch FC05 artifact; it is not composed
   with the cancel artifact and lowers through the shared live residual. *)
module Fc05_claim_plan : module type of Fc05_claim_plan
module Fc05_claim_cps : module type of Fc05_claim_cps
module Fc05_dispatch_plan : module type of Fc05_dispatch_plan
module Fc05_dispatch_cps : module type of Fc05_dispatch_cps

(** Additive C8 CLI entry point. [For_test] contains only pure validation and
    projection seams; it does not expose compiler routing or mutate state. *)
module Tooling : module type of Cardalog_tooling
