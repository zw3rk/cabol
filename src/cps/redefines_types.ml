(** Types for REDEFINES handling *)

type redefines_info = {
  base_field : string;
  base_pic : string option;
  redef_pic : string option;
  offset : int;  (* Position within the base field *)
  length : int;  (* Length of the redefining field *)
}