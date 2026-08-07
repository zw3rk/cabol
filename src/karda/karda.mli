(** Karda frontend package — line-oriented surface + residual bulk algebra.

    The package has three layers, all compiling through the shared CPS path
    ([Compile.compile_from_cps] under [Backend_input.No_fields]):

    - [Smoke] — vertical smoke (hand-built always-accept CPS); proves the
      prototype track emits UPLC.
    - [Surface] — the {.karda} line-oriented surface: [TABLE]/[ROW]/
      [THRESHOLD] (see [src/karda/surface.ml]). The compiled residual walks
      the row lovelace amounts as an on-chain [List Data] fold
      ([addInteger] + [lessThanEqualsInteger]); the host only reads amounts.
      Example fixtures live under [examples/karda/] and compile via
      [make examples-karda].
    - [Array_core] — the bulk host algebra (map/filter/group/scan/join +
      recursive table-sum, constr-row recursive, multi-column/biloc rows).
      These are package APIs exercised by [make test-karda]; the richer
      recursive / multi-column residuals are NOT reachable from the
      [TABLE]/[ROW]/[THRESHOLD] surface.

    The earlier "No surface syntax" note is superseded: the [Surface] module
    is a real, documented entry point. *)

(** Language id stamped into [Backend_input] / [Backend_config]. *)
val language_id : string

(** Frontend version string for this track. *)
val language_version : string

(** Minimal always-accept CPS program used by the smoke path. *)
val smoke_program : unit -> Cabol_cps.Cps_ast.program

(** Build a [Backend_input.t] for smoke (defaults: [No_fields], purpose
    [Some Script_context.Spending]). *)
val make_input :
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  Cabol_cps.Cps_ast.program ->
  Cabol_backend.Backend_input.t

(** Default-ish [Backend_config.t] for Karda smoke runs. *)
val default_config : unit -> Cabol_backend.Backend_config.t

(** Compile the smoke program via [Compile.compile_from_cps].

    Success means [artifacts = Some _] and no [Error] diagnostics
    (warnings are allowed). *)
val compile_smoke :
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome
