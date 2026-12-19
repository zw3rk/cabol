(** Karda frontend package: pure Arthur Whitney K3/K4 vector and dictionary
    algebra over [Cardano_ir] (Wave 2d).

    Pipeline: [Karda_lex] -> [Karda_parse] -> [Karda_check] (shapes, ranks,
    static Struct-of-Arrays fusion) -> [Karda_lower] (purpose combinators,
    script parameters) -> [Cabol_backend.Cardano_ir_lower.compile].

    The OCaml library is internal and unsupported; use the [karda]
    executable. *)

val language_id : string
val language_version : string

module Ast = Karda_ast
module Lex = Karda_lex
module Parse = Karda_parse
module Check = Karda_check
module Lower = Karda_lower

(** Source -> validated [Cardano_ir.program]. *)
val program_of_source :
  ?check_policy:Cabol_backend.Cardano_ir.check_policy ->
  path:string ->
  string ->
  (Cabol_backend.Cardano_ir.program, Cabol_backend.Diagnostic.t list) result

(** Source -> UPLC artifacts (single lowering path, default level per
    [requested_optimization]). [?check_policy] is the FAM-2 length
    policy ([--lenient-lengths]); [?cabol_checks] is the run-time
    check-class policy ([--unchecked]/[--checked]), keyed to the
    effective level's D2 bit. The two are independent and compose. *)
val compile_source :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?params_sidecar:string * string ->
  ?debug_labels:bool ->
  ?config:Cabol_backend.Backend_config.t ->
  ?check_policy:Cabol_backend.Cardano_ir.check_policy ->
  ?cabol_checks:Cabol_common.Check_policy.t ->
  path:string ->
  string ->
  ( Cabol_backend.Compile.compile_outcome,
    Cabol_backend.Diagnostic.t list )
  result

(** Parse + check: diagnostics (and warnings) without a backend run. *)
val check_source :
  ?check_policy:Cabol_backend.Cardano_ir.check_policy ->
  path:string ->
  string ->
  Cabol_backend.Diagnostic.t list
