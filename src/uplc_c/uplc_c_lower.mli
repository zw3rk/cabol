(** Typed C statements and lexical locals lower to the shared compositional
    IR for [cardano-uplc-v3]. Uplcrane targets ([uplcrane-v1] /
    [uplcrane-v1-ext]) lower an [int main(void)] entry point directly to
    UPLC through [Ffi_program] / [Foreign_ffi] ([Main_zero]); extern
    declarations and uplcrane memory intrinsics are refused on the
    Cardano route with [FFI-E4001]. *)
val lower_program :
  filename:string ->
  ?check_policy:Cabol_backend.Cardano_ir.check_policy ->
  Uplc_c_ast.program ->
  (Cabol_backend.Cardano_ir.program, Cabol_backend.Diagnostic.t) result

val compile_ffi_program :
  filename:string ->
  target:Cabol_backend.Backend_config.target ->
  config:Cabol_backend.Backend_config.t ->
  Uplc_c_ast.program ->
  Cabol_backend.Compile.compile_outcome
(** Lower [ast] as an uplcrane [Main_zero] program: validates every
    [extern "<lib>"] declaration via [Ffi_program.check_decl] and
    finishes through [Ffi_program.finish] (reachability-filtered
    [ffiOpen]/[ffiSym] prologue, gated artifacts). *)
