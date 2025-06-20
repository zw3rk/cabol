(** CPS transformation for CABOL AST
    
    This module transforms the direct-style CABOL AST into continuation-passing style,
    making all control flow explicit for compilation to UPLC. *)

(** Transform a CABOL program to CPS form
    @param prog the parsed CABOL program
    @return CPS-transformed program ready for UPLC compilation *)
val transform_program : Cabol_common.Ast.program -> Cps_ast.program