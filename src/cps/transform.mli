(** CPS transformation for CABOL AST

    This module transforms the direct-style CABOL AST into continuation-passing
    style, making all control flow explicit for compilation to UPLC. *)

(** Transform a CABOL program to CPS form
    @param prog the parsed CABOL program
    @return CPS-transformed program ready for UPLC compilation *)
val transform_program : Cabol_common.Ast.program -> Cps_ast.program

(** Transform a CABOL program and atomically snapshot the locations assigned
    to synthetic CPS names. Source-map callers must consume this owned list
    instead of reading [Transform_utils.fresh_var_locs] after transformation,
    because another concurrent transform may reset the shared table. *)
val transform_program_with_locations :
  Cabol_common.Ast.program ->
  Cps_ast.program * (string * Cabol_common.Ast.loc) list
