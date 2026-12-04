(** Explicit compatibility interface for {!module:Redefines_types}. *)

type redefines_info = {
  base_field : string;
  base_pic : string option;
  redef_pic : string option;
  offset : int;
  length : int;
  redef_occurs : int option;
  redef_occurs_dynamic : bool;
}
