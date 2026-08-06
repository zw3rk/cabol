(** AdaBasic frontend package — prototype track (Gate 4 / ABAS work packages).

    Host BasicIR → [Cps_builder] under [No_fields] → [Compile.compile_from_cps].
    Line-oriented [Surface] for teaching PROGRAM/DIM/REQUIRE/IF/ACCEPT.
    Not product-complete (PasCard is the product FE). *)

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

(** Default-ish [Backend_config.t] for AdaBasic smoke runs. *)
val default_config : unit -> Cabol_backend.Backend_config.t

(** Compile the smoke program via [Compile.compile_from_cps].

    Success means [artifacts = Some _] and no [Error] diagnostics
    (warnings are allowed). *)
val compile_smoke :
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** {1 Prototype modules} *)

module Basic_ir = Basic_ir
module Basic_types = Basic_types
module Residual = Residual
module Surface = Surface
