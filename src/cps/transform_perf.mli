(** Performance optimizations for CPS transformation *)

open Cabol_common.Ast
open Cps_ast

(** Merge condition lists efficiently using a map instead of repeated list operations *)
val merge_condition_lists : (string * (string * string) list) list -> (string * (string * string) list) list

(** Build variable initialization list efficiently *)
val build_var_init_list : data_entry node list -> (string * term) list

(** Internal qualified name for a WS subordinate:
    [qualified_field_name "WS-DST" "ALPHA" = "WS-DST_q_ALPHA"].
    Routed through name sanitisation at UPLC codegen, the literal
    [_q_] survives and produces a valid identifier. *)
val qualified_field_name : string -> string -> string

(** Efficient field position assignment *)
val assign_field_positions : data_entry node list -> (string * int) list