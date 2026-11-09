(** CPS transformation for CABOL AST

    This module transforms the direct-style CABOL AST into continuation-passing
    style, making all control flow explicit for compilation to UPLC. *)

(** Transform a CABOL program to CPS form
    @param prog the parsed CABOL program
    @param optimization the compilation's effective level, keys the D2
    reject-kind rule ([Some O3] drops D2-eligible kind probes; [None]
    keeps every check)
    @return CPS-transformed program ready for UPLC compilation *)
val transform_program :
  ?optimization:Cabol_common.Optimization_level.t option ->
  ?check_cli:Cabol_common.Check_policy.cli ->
  Cabol_common.Ast.program -> Cps_ast.program

(** Transform a CABOL program and snapshot its located CPS bindings. This
    owned list comes from the returned term, not the mutable compatibility
    table [Transform_utils.fresh_var_locs]. After optimization, derive a new
    snapshot with [Add_locations_enhanced.cps_binding_locations].
    [check_cli] merges with the program's CHECKING clauses. [optimization]
    keys the D2 reject-kind rule as above. *)
val transform_program_with_locations :
  ?optimization:Cabol_common.Optimization_level.t option ->
  ?check_cli:Cabol_common.Check_policy.cli ->
  Cabol_common.Ast.program ->
  Cps_ast.program * (string * Cabol_common.Ast.loc) list
