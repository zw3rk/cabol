(** Karda frontend package — locked module language for Cardano.

    The {b product surface} is the locked module form (FAM-1): an
    [imports:] header, a policy lambda over checked values, the purpose
    combinator for the script's purpose, and a
    [PlutusV3.exportValidator] entry.  The older canonical array surface
    is retired (ADDENDUM 12(3)(7)): every installed flagship entry that
    ingests it ([Fc01_live] / [Fc03_live] / [Fc05_live] /
    [Fc01_residual] / [Fc03_residual] / [Fc05_residual] source
    ingestion, [Karda_tooling] [Plan]/[Audit_normalize] with
    [--flagship]) refuses with the located [KARD-SURFACE-RETIRED]
    diagnostic naming the locked forward surface and writes no
    artifact.

    {2 Tabular dialect retired}

    The line-oriented [TABLE] / [ROW] / [SCHEMA] dialect is gone.  Every
    public source route rejects it at the first significant tabular token with
    the stable located diagnostic [KARD-E1008] owned by {!Migration}.

    {2 Installed API}

    External callers see the smoke helpers, the {!Surface} compile route
    (guarded — no unguarded vector parser export), {!Syntax} / {!Typed} for
    tooling, {!Migration} for the retirement boundary, {!Compatibility} for
    immutable checked-program metadata, and {!Karda_tooling} for plan /
    audit-normalize.  Host algebra ([Array_core], internal FC builders, …)
    remains in the library for tests but is not part of this [.mli]. *)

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

module Syntax : module type of Syntax
module Typed : module type of Typed
module Migration : module type of Migration
module Surface : module type of Surface
module Compatibility : module type of Compatibility
module Karda_tooling : module type of Karda_tooling
