(** CPS transformation for CABOL AST

    This module transforms the direct-style CABOL AST into continuation-passing
    style, making all control flow explicit for compilation to UPLC. *)

(** Transform a CABOL program to CPS form
    @param prog the parsed CABOL program
    @return CPS-transformed program ready for UPLC compilation *)
val transform_program : Cabol_common.Ast.program -> Cps_ast.program

(** Transform a CABOL program and snapshot its located CPS bindings. This
    owned list comes from the returned term, not the mutable compatibility
    table [Transform_utils.fresh_var_locs]. After optimization, derive a new
    snapshot with [Add_locations_enhanced.cps_binding_locations]. *)
val transform_program_with_locations :
  Cabol_common.Ast.program ->
  Cps_ast.program * (string * Cabol_common.Ast.loc) list
