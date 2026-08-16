(** Karda frontend package — line-oriented surface + residual bulk algebra.

    The package has three layers, all compiling through the shared CPS path
    ([Compile.compile_from_cps] under [Backend_input.No_fields]):

    - [Smoke] — vertical smoke (hand-built always-accept CPS); proves the
      prototype track emits UPLC.
    - [Surface] — the {.karda} line-oriented surface: legacy [TABLE]/[ROW]/
      [THRESHOLD] (see [src/karda/surface.ml]) plus the exact canonical FC03
      signer-vector public route. The legacy compiled residual walks the row
      lovelace amounts as an on-chain [List Data] fold
      ([addInteger] + [lessThanEqualsInteger]); the host only reads amounts.
      Example fixtures live under [examples/karda/] and compile via
      [make examples-karda].
    - [Array_core] — the bulk host algebra (map/filter/group/scan/join +
      recursive table-sum, constr-row recursive, multi-column/biloc rows).
      These are {e package APIs} exercised by [make test-karda]; the richer
      recursive / multi-column residuals are {e NOT} reachable from the
      [TABLE]/[ROW]/[THRESHOLD] surface. In particular:
      {ul {- **Constr-row recursive table-sum** ([Array_core.compile_table_sum_recursive_residual])
           and **biloc B+I (bytes+integer) multi-column rows** are package
           APIs, not surface syntax — there is no [.karda] keyword that
           selects them.}}
      {ul {- {e Anti-claim}: the surface is {e not} a SQL engine and does not
           offer a full table algebra. There is no [SELECT]/[JOIN]/[GROUP BY],
           and no unbounded recursion on the surface. The surface offers a
           bounded {e named-column} projection ([SCHEMA T = { … }] +
           [SUM(col)], W6-040) on top of the [TABLE]/[ROW]/[THRESHOLD] reader;
           beyond that one bounded column fold, the bulk algebra above is a
           library of residuals reached only through the package API (tests),
           not from a [.karda] file.}}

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

(** Additive canonical syntax.  [Surface.compile_auto] connects the exact
    FC03 signer-vector shape to its live teaching-[ScriptContext Data]
    residual, and connects the exact nine-statement FC01 vesting shape only
    when callers provide the explicitly named
    [~fc01_specialization : Fc01_live.specialization] argument.  The exact
    sixteen-statement FC05 claim/cancel shape is likewise connected only when
    callers provide [~fc05_specialization : Fc05_live.specialization]; its
    output and signer guards are each bounded at eight.  Other well-typed
    canonical programs, and an unconfigured FC01/FC05, fail closed with the
    located K1B unsupported diagnostic; malformed canonical ambiguity remains
    on the legacy fallback path. *)
module Syntax : module type of Syntax
module Typed : module type of Typed
module Table : module type of Table
module Migration : module type of Migration
module Array_core : module type of Array_core
module Residual_sc : module type of Residual_sc
module Surface : module type of Surface
module Output_mask : module type of Output_mask
module Output_mask_residual : module type of Output_mask_residual
module Reference : module type of Reference
module Compatibility : module type of Compatibility
module Array_ir : module type of Array_ir
module Fc01 : module type of Fc01
module Fc01_live : module type of Fc01_live
module Fc01_residual : module type of Fc01_residual
module Fc03_residual : module type of Fc03_residual
module Fc03_live : module type of Fc03_live
module Fc05 : module type of Fc05
module Fc05_live : module type of Fc05_live
module Fc05_residual : module type of Fc05_residual
module Flagship_envelope : module type of Flagship_envelope
module Audit_plan : module type of Audit_plan
module Karda_tooling : module type of Karda_tooling
