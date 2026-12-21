module IR = Cabol_backend.Cardano_ir

val program_of_checked : ?guards_on:bool -> Lamada_check.checked -> (IR.program, Cabol_backend.Diagnostic.t list) result

val compile_source :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?params_sidecar:string * string ->
  ?debug_labels:bool ->
  ?cabol_checks:Cabol_common.Check_policy.t ->
  path:string ->
  string ->
  (Cabol_backend.Compile.compile_outcome, Cabol_backend.Diagnostic.t list) result

val bind_sidecar :
  IR.program ->
  sidecar:string * string ->
  ((string * Cabol_uplc.Uplc_ast.data) list, Cabol_backend.Diagnostic.t list) result
