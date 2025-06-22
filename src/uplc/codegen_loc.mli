(** UPLC code generation with source location tracking *)

open Cabol_common

(** Generate UPLC code from CPS with source locations *)
val generate : Cps_ast.program -> Uplc_ast_loc.term * Source_map.t