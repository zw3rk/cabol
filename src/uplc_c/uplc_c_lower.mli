(** Typed C statements and lexical locals lower to the shared compositional
    IR. Native targets are retained by the parser and refused here until the
    Foreign_ffi backend is integrated. *)
val lower_program :
  filename:string ->
  ?check_policy:Cabol_backend.Cardano_ir.check_policy ->
  Uplc_c_ast.program ->
  (Cabol_backend.Cardano_ir.program, Cabol_backend.Diagnostic.t) result
