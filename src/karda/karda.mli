(** Karda frontend package — an APL/K/q-inspired on-chain array language.

    The package has three layers, all compiling through the shared CPS path
    ([Compile.compile_from_cps] under [Backend_input.No_fields]):

    - [Smoke] — vertical smoke (hand-built always-accept CPS); proves the
      prototype track emits UPLC.
    - [Surface] — the public {.karda} source route: residual-vector legs
      ([ASSERT … IN SIGNERS], [SIGNER], [SIGNER-COUNT], [VALID-LOWER],
      [PAID-TO], [REDEEMER-IS], [REDEEMER-SHA256], [MINT-ONE], [AUTHORITY],
      and the empty and-reduction [&/ ()]), plus the canonical FC01/FC03/FC05
      routes. Example fixtures live under [examples/karda/] and compile via
      [make examples-karda].
    - [Array_core] — the bulk host algebra (map/filter/group/scan/join and the
      recursive and multi-column residual kernels). These are {e package APIs}
      exercised by [make test-karda], not surface syntax: no [.karda] keyword
      selects them.

    {2 The tabular dialect is retired}

    The line-oriented [TABLE] / [ROW] / [SCHEMA] / [THRESHOLD] / [CONSTRAINT]
    dialect is retired. It is {e unreachable}, not deleted: [src/karda/table.ml]
    is still tracked in git as dormant migration material, but it is absent
    from the [(modules ...)] list in [src/karda/dune], so nothing links it and
    no [Table] artifact is installed. This paragraph previously said the
    parser and compiler "no longer exist", which overstated it (independent
    review, 2026-08-18).

    Every source-consuming public route rejects the dialect with the located
    [KARD-E1008] owned by [Migration]: [Surface.compile_auto], the library leg
    parser [Surface.parse_vector_sc_legs], and the CLI's [compile] (with and
    without [--flagship]), [eval], [cost], [plan] and [audit-normalize].

    {e Known gap}: [Surface.parse_vector_sc_legs_unguarded] and
    [Fc03_live.lower_source] are reachable from this package and do not run
    the check. Neither accepts tabular input -- each fails with its own
    downstream error -- but neither reports [KARD-E1008], so a caller that
    bypasses the guarded entry points gets a worse diagnostic. Closing this
    needs an [.mli] for [Surface] that stops exporting the unguarded leg.

    A SQL-like CardaSQL is separate future work in its own package.

    {e Anti-claim}: Karda is not a SQL engine and offers no table algebra.
    There is no [SELECT], [JOIN], or [GROUP BY], and no unbounded recursion on
    the surface. *)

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
