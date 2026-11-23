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

(** Efficient field position assignment *)
val assign_field_positions : data_entry node list -> (string * int) list

(** Lane 45: true iff [pic] is a numeric-storage picture — no
    alphanumeric position (checked first), with a 9 digit. Shared by
    [scalar_default] and its mirrors so the integer-vs-bytes decision
    cannot drift. *)
val pic_is_numeric_storage : string -> bool

(** Lane 86 r24 (review r22 B1): expand parenthesised picture repeats
    into literal characters ([9(3)] becomes [999]). *)
val pic_expand_repeats : string -> string

(** Lane 86 r24 (review r22 B1): digit positions contributed by
    floating insertion strings ([$$$], [---], [+++]). *)
val pic_float_digits : string -> int

(** Lane 86 r24 (review r22 B1/B2): true iff [pic] carries at least
    one digit position in the COBOL picture-editing sense. *)
val pic_has_digit_positions : string -> bool