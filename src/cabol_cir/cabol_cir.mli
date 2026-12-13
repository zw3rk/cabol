(** CABOL lowering through the shared Cardano IR. Unsupported
    constructs produce located diagnostics without retrying another compiler. *)

(** Diagnostic code emitted for every unmapped construct. *)
val fallback_code : string

(** Lower a validated CABOL program to a [Cardano_ir.program].
    Unmapped constructs carry a located [CBL-CIR-FALLBACK]. Validation
    errors retain their original Cardano_ir diagnostics. *)
val lower_program :
  ?source_path:string ->
  Cabol_common.Ast.program ->
  (Cabol_backend.Cardano_ir.program, Cabol_backend.Diagnostic.t list) result

(** Lower and validate ([Cardano_ir.validate]); same fallback contract. *)
val lower_and_validate :
  ?source_path:string ->
  Cabol_common.Ast.program ->
  (Cabol_backend.Cardano_ir.program, Cabol_backend.Diagnostic.t list) result

(** CPS inspection and compilation share the same source and ledger checks. *)
val lower_cps :
  source_path:string -> policy:Cabol_common.Check_policy.t ->
  Cabol_common.Ast.program ->
  (Cabol_cps.Cps_ast.program, Cabol_backend.Diagnostic.t list) result

(** As [lower_cps], preserving typed source exceptions for callers
    that inspect them before diagnostic rendering. IR errors remain
    diagnostics. *)
val lower_cps_exn :
  source_path:string -> policy:Cabol_common.Check_policy.t ->
  Cabol_common.Ast.program ->
  (Cabol_cps.Cps_ast.program, Cabol_backend.Diagnostic.t list) result

val compile :
  source_path:string -> policy:Cabol_common.Check_policy.t ->
  Cabol_backend.Backend_config.t -> Cabol_common.Ast.program ->
  (Cabol_backend.Compile.compile_outcome, Cabol_backend.Diagnostic.t list) result
