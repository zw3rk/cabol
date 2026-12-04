(** Bounded external measurement operations.  This module performs no work
    unless one of its explicit measurement functions is called. *)

type pluc_cost =
  | Measured_cost of { cpu : int; memory : int }
  | Uncosted of string

val parse_cost_line : string -> (int * int) option

val flat_encode :
  ?command:string -> ?timeout_seconds:float -> string -> (bytes, string) result

val flat_encode_validated :
  ?command:string -> ?timeout_seconds:float -> string -> (bytes, string) result

val cost_with_data :
  ?command:string -> ?timeout_seconds:float -> data:string -> string -> pluc_cost
