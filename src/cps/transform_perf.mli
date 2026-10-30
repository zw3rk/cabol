(** Performance optimizations for CPS transformation *)

open Cabol_common.Ast
open Cps_ast

(** Merge condition lists efficiently using a map instead of repeated list operations *)
val merge_condition_lists : (string * (string * string) list) list -> (string * (string * string) list) list

(** Build variable initialization list efficiently.
    [~exempt] holds uppercase multiply-bound names (CBL-62
    single-binding rule): they bind as at base (no G1 inherited
    subordinate list; their own OCCURS still lists). Default keeps
    the G1 lowering for every name. *)
val build_var_init_list :
  ?exempt:string list -> data_entry node list -> (string * term) list

(** Internal qualified name for a WS subordinate:
    [qualified_field_name "WS-DST" "ALPHA" = "WS-DST_q_ALPHA"].
    Routed through name sanitisation at UPLC codegen, the literal
    [_q_] survives and produces a valid identifier. *)
val qualified_field_name : string -> string -> string

(** Lane 39 E1: full declaration-path binding ([G;A;N] -> [G_q_A_q_N]).
    For depth-2 items this equals [qualified_field_name]. *)
val full_qualified_name : string list -> string -> string

(** Efficient field position assignment *)
val assign_field_positions : data_entry node list -> (string * int) list