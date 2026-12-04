(** AdaBasic frontend package (Cardano language-family programme, ABA lane).

    Canonical [CONTRACT … END CONTRACT] surface → [Syntax_parser] +
    [Basic_check] → typed BasicCore → [Cps_builder] →
    [Compile.compile_from_cps] (UPLC + Source Map v3, all six Plutus V3
    script purposes). The legacy [PROGRAM] surface is retired (2026-08-27):
    it is refused with an [ABAS-CLI-LEGACY-RETIRE] migration diagnostic, and
    its samples are archived under examples/adabasic/legacy/. Family
    flagship ports (FC01/FC03/FC05) live under examples/adabasic/identity/
    and compile through [adabasic_contract_cli]. *)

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

(** {1 A5: CIP-57-shaped blueprint path} *)

(** Escape a string for JSON double-quoted contexts (minimal). *)
val json_escape : string -> string

(** Flat-encode UPLC text via [pluc] (real [compiledCode] hex when pluc is
    on PATH). Returns [Error] when pluc is missing or conversion fails. *)
val pluc_flat_encode : string -> (bytes, string) result

(** CIP-57-shaped blueprint JSON for a successful compile.

    AdaBasic emits a native minimal stub mirroring the PasCard blueprint.
    [None] when compile produced no artifacts ([out.artifacts = None]).
    [compiledCode] is the real double-CBOR hex via [pluc] flat-encode when
    pluc is present; [adabasicStub] is [false] then. Without pluc,
    [compiledCode] is empty and [adabasicStub] is [true]. *)
val blueprint_stub_json :
  title:string -> Cabol_backend.Compile.compile_outcome -> string option

(** Alias for [blueprint_stub_json]. Same implementation; the stub flag
    ([adabasicStub]) is [false] when [pluc] produces a real [compiledCode]. *)
val blueprint_json :
  title:string -> Cabol_backend.Compile.compile_outcome -> string option

(** {1 Prototype modules} *)

module Basic_ir = Basic_ir
module Basic_types = Basic_types
module Basic_core = Basic_core
module Basic_check = Basic_check
module Basic_fc05_residual = Basic_fc05_residual
module Basic_context_residual = Basic_context_residual
module Basic_fc03_residual = Basic_fc03_residual
module Basic_fc01_residual = Basic_fc01_residual
module Adabasic_contract_install = Adabasic_contract_install
module Adabasic_canonical_cli = Adabasic_canonical_cli
module Residual = Residual
module Surface = Surface
module Syntax = Syntax
module Syntax_ast = Syntax_ast
module Syntax_parser = Syntax_parser
module Syntax_format = Syntax_format
