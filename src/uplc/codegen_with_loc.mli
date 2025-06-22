(** UPLC code generation with location tracking *)

open Cabol_cps

(** Generate UPLC with locations from CPS with locations *)
val generate : Cps_loc_ast.program -> Uplc_loc_ast.term